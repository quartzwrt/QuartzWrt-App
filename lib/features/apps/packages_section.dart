// 软件包管理子段（UI-DESIGN ⑤b，定案）：可升级 / 已安装 / 全部（搜索）。
//
// 数据面 = WP-5 `packages` 方法（分页，scope=upgradable|installed|available）；
// 动作 = `packages.refresh`（刷新索引）/ `packages.upgrade`（单包/全部）/
// `packages.remove`（卸载，危险动作 → 底部确认层）。安装新包 v1 后置。
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/envelope.dart';
import '../../api/packages.dart';
import '../../core/theme.dart';
import '../../format.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import 'package_policy.dart';

enum PkgView { upgradable, installed, all }

class PackagesSection extends ConsumerStatefulWidget {
  const PackagesSection({super.key});

  @override
  ConsumerState<PackagesSection> createState() => _PackagesSectionState();
}

class _PackagesSectionState extends ConsumerState<PackagesSection> {
  PkgView _view = PkgView.upgradable;
  final _searchCtl = TextEditingController();
  Timer? _debounce;

  PackagesPage? _data;
  bool _busy = false; // 首屏 / 换视图加载
  bool _loadingMore = false; // 追加下一页
  bool _acting = false; // 动作执行中（刷新/升级/卸载）
  String? _error; // 非「API 缺失」类错误
  bool _apiMissing = false; // 路由器未提供 packages 方法（降级说明卡）
  String _query = '';
  final _dirSearch = TextEditingController();
  bool _dirOpen = false;
  bool _dirLoading = false;
  String? _dirError;
  Map<String, PackageItem?> _dirResults = const {};
  CuratedCategory? _dirCategory;
  int _upgradableTotal = 0;
  List<PackageItem> _upgradableAll = const [];
  bool _upgrading = false;
  int _upTotal = 0;
  int _upDone = 0;
  String _upCurrent = '';
  List<({String name, bool ok, String error})> _upResults = const [];

  static const _perPage = 24;

  String get _scope => switch (_view) {
    PkgView.upgradable => 'upgradable',
    PkgView.installed => 'installed',
    PkgView.all => 'available',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtl.dispose();
    _dirSearch.dispose();
    super.dispose();
  }

  /// 一次取全量可升级列表（per_page 上限 100），用于分层计数与安全更新批。
  Future<void> _fetchAllUpgradable() async {
    final tm = ref.read(tokenManagerProvider);
    if (tm == null) {
      if (mounted) {
        setState(() {
          _apiMissing = true;
          _busy = false;
        });
      }
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final all = <PackageItem>[];
    var total = 0;
    var page = 1;
    while (page <= 10) {
      final r = await tm.call('packages', {
        'scope': 'upgradable',
        'page': page,
        'per_page': 100,
      });
      if (!mounted) return;
      if (!r.ok) {
        setState(() {
          _busy = false;
          if (r.error?.code == 'bad_request') {
            _apiMissing = true;
            _data = null;
            _upgradableAll = const [];
            _upgradableTotal = 0;
          } else {
            _error = r.error?.detail?.isNotEmpty == true
                ? r.error!.detail!
                : (r.error?.message ?? '');
          }
        });
        return;
      }
      final pg = PackagesPage.fromPayload(r.data);
      total = pg.total;
      all.addAll(pg.items);
      if (!pg.hasMore) break;
      page++;
    }
    if (!mounted) return;
    setState(() {
      _upgradableAll = all;
      _upgradableTotal = total;
      _apiMissing = false;
      _busy = false;
    });
  }

  Future<void> _load({bool more = false}) async {
    if (_view == PkgView.upgradable) {
      await _fetchAllUpgradable();
      return;
    }
    final tm = ref.read(tokenManagerProvider);
    if (tm == null) {
      setState(() => _apiMissing = true);
      return;
    }
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _busy = true;
        _error = null;
      }
    });
    final page = more ? (_data?.page ?? 0) + 1 : 1;
    final r = await tm.call('packages', {
      'scope': _scope,
      if (_view == PkgView.all && _query.isNotEmpty) 'query': _query,
      'page': page,
      'per_page': _perPage,
    });
    if (!mounted) return;
    setState(() {
      _busy = false;
      _loadingMore = false;
      if (r.ok) {
        _apiMissing = false;
        final pg = PackagesPage.fromPayload(r.data);
        _data = more ? (_data ?? pg).appended(pg) : pg;
      } else if (r.error?.code == 'bad_request') {
        _apiMissing = true; // 方法不存在（旧固件）
        _data = null;
      } else {
        _error = r.error?.detail?.isNotEmpty == true
            ? r.error!.detail!
            : (r.error?.message ?? '');
      }
    });
  }

  void _switchView(PkgView v) {
    if (v == _view) return;
    setState(() {
      _view = v;
      _data = null;
      _error = null;
      _busy = v == PkgView.upgradable;
    });
    if (v != PkgView.all || _query.isNotEmpty) _load();
  }

  void _onSearchChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _query = q.trim();
      setState(() => _data = null);
      if (_query.isEmpty) {
        setState(() {}); // 空查询 → 提示词，不加载
        return;
      }
      _load();
    });
  }

  // ---- 动作 ----

  Future<void> _runAction(String action, {String? name}) async {
    final tm = ref.read(tokenManagerProvider);
    if (tm == null || _acting || _upgrading) return;
    setState(() => _acting = true);
    final r = await tm.call('action', {
      'action': action,
      'args': {'name': ?name},
    });
    if (!mounted) return;
    final l10n = AppL10n.of(context);
    var msg = r.ok ? l10n.actionDone : l10n.actionFailed(_errText(r));
    if (r.ok && action == 'packages.refresh') {
      final ms = (r.data['result'] as Map?)?['duration_ms'];
      msg = l10n.pkgRefreshDone(((ms as num?)?.toInt() ?? 0) ~/ 1000);
    }
    if (r.ok && action == 'packages.upgrade' && name != null) {
      msg = l10n.pkgUpgraded(name);
    }
    if (r.ok && action == 'packages.remove') msg = l10n.pkgRemoved(name ?? '');
    if (r.ok && action == 'packages.install' && name != null) {
      msg = l10n.pkgInstalled(name);
    }
    showQzToast(context, msg);
    setState(() => _acting = false);
    if (_view == PkgView.upgradable) {
      await _fetchAllUpgradable();
    } else {
      await _load();
    }
    if (r.ok && _dirOpen) await _loadDirectory();
  }

  String _errText(ApiResult r) {
    final e = r.error;
    if (e == null) return '';
    return e.detail?.isNotEmpty == true ? e.detail! : e.message;
  }

  Future<void> _refreshIndex() => _runAction('packages.refresh');

  Future<void> _upgradeSafe() async {
    final l10n = AppL10n.of(context);
    final apps = _updatableApps;
    if (apps.isEmpty) return;
    final bytes = apps.fold<int>(
      0,
      (n, p) => n + (p.fileSize > 0 ? p.fileSize : 0),
    );
    final ok = await showConfirmSheet(
      context,
      title: l10n.pkgSafeConfirmTitle,
      body: l10n.pkgSafeConfirmBody(apps.length, formatBytes(bytes)),
      confirmLabel: l10n.confirm,
      cancelLabel: l10n.cancel,
    );
    if (!ok || !mounted) return;
    await _runUpgradeBatch(apps);
  }

  Future<void> _upgradeDrivers() async {
    final l10n = AppL10n.of(context);
    final drivers = _updatableDrivers;
    if (drivers.isEmpty) return;
    final ok = await showConfirmSheet(
      context,
      title: l10n.pkgUpgradeDrivers(drivers.length),
      body: l10n.pkgDriverConfirmBody(drivers.length),
      confirmLabel: l10n.confirm,
      cancelLabel: l10n.cancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    await _runUpgradeBatch(drivers);
  }

  List<PackageItem> get _updatableApps => [
    for (final p in _upgradableAll)
      if (packageKindOf(p.name) == PackageKind.app) p,
  ];

  List<PackageItem> get _updatableDrivers => [
    for (final p in _upgradableAll)
      if (packageKindOf(p.name) == PackageKind.driver) p,
  ];

  List<PackageItem> get _updatableSystems => [
    for (final p in _upgradableAll)
      if (packageKindOf(p.name) == PackageKind.system) p,
  ];

  Future<void> _runUpgradeBatch(List<PackageItem> items) async {
    if (items.isEmpty || _upgrading) return;
    final tm = ref.read(tokenManagerProvider);
    if (tm == null) return;
    setState(() {
      _upgrading = true;
      _upTotal = items.length;
      _upDone = 0;
      _upCurrent = items.first.name;
      _upResults = const [];
    });
    final results = <({String name, bool ok, String error})>[];
    for (var i = 0; i < items.length; i++) {
      if (!mounted) return;
      final p = items[i];
      setState(() => _upCurrent = p.name);
      final r = await tm.call('action', {
        'action': 'packages.upgrade',
        'args': {'name': p.name},
      });
      if (!mounted) return;
      results.add((name: p.name, ok: r.ok, error: r.ok ? '' : _errText(r)));
      setState(() {
        _upDone = i + 1;
        _upResults = List.unmodifiable(results);
      });
    }
    if (!mounted) return;
    setState(() {
      _upgrading = false;
      _upCurrent = '';
    });
    await _fetchAllUpgradable();
    if (!mounted) return;
    final ok = results.where((x) => x.ok).length;
    final fail = results.length - ok;
    showQzToast(
      context,
      AppL10n.of(context).pkgJobDone(ok, fail),
      kind: fail == 0 ? QzToastKind.ok : QzToastKind.warn,
    );
  }

  Future<void> _retryFailed() async {
    final failed = [
      for (final r in _upResults)
        if (!r.ok) r.name,
    ];
    if (failed.isEmpty) return;
    final items = <PackageItem>[];
    for (final name in failed) {
      PackageItem? found;
      for (final p in _upgradableAll) {
        if (p.name == name) found = p;
      }
      items.add(found ?? PackageItem(name: name, version: ''));
    }
    await _runUpgradeBatch(items);
  }

  void _showSystemSheet(List<PackageItem> systems) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    showQzSheet<void>(
      context,
      builder: (ctx) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 560),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.pkgSystemSheetTitle,
                  textAlign: TextAlign.center,
                  style: QuartzType.heroTitle.copyWith(color: t.text),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.pkgSystemSheetHint,
                  textAlign: TextAlign.center,
                  style: QuartzType.caption.copyWith(
                    color: t.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                for (final (i, p) in systems.indexed)
                  QzListRow(
                    first: i == 0,
                    title: p.name,
                    subtitle: [
                      packageVersionDiff(p.installedVersion, p.version),
                      if (p.fileSize > 0) formatBytes(p.fileSize),
                    ].join(' · '),
                    showChevron: false,
                  ),
                const SizedBox(height: 10),
                QzButton(
                  label: l10n.pkgGoFirmware,
                  expand: true,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.push('/settings/firmware');
                  },
                ),
                const SizedBox(height: 8),
                QzButton(
                  label: l10n.close,
                  kind: QzButtonKind.plain,
                  expand: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _sourceLabel(AppL10n l10n, PackageSource s) => switch (s) {
    PackageSource.official => l10n.pkgSourceOfficial,
    PackageSource.quartz => l10n.pkgSourceQuartz,
    PackageSource.thirdparty => l10n.pkgSourceThirdparty,
    PackageSource.local => l10n.pkgSourceLocal,
    PackageSource.unknown => l10n.pkgSourceUnknown,
  };

  String _trustLabel(AppL10n l10n, PackageSource s) {
    if (packageSourceIndexVerified(s)) return l10n.pkgTrustOfficial;
    if (s == PackageSource.thirdparty) return l10n.pkgTrustThirdparty;
    return l10n.pkgTrustUnknown;
  }

  Future<void> _openDirectory() async {
    setState(() => _dirOpen = true);
    await _loadDirectory();
  }

  Future<void> _loadDirectory() async {
    final tm = ref.read(tokenManagerProvider);
    if (tm == null) return;
    setState(() {
      _dirLoading = true;
      _dirError = null;
    });
    Future<({String id, PackageItem? item})> lookup(CuratedApp app) async {
      for (final name in app.packages) {
        final r = await tm.call('packages', {
          'scope': 'available',
          'query': name,
          'page': 1,
          'per_page': 5,
        });
        if (!r.ok) continue;
        final pg = PackagesPage.fromPayload(r.data);
        for (final it in pg.items) {
          if (it.name == name) return (id: app.id, item: it);
        }
      }
      return (id: app.id, item: null);
    }

    try {
      final res = await Future.wait([
        for (final app in curatedApps) lookup(app),
      ]);
      if (!mounted) return;
      setState(() {
        _dirLoading = false;
        _dirResults = {for (final x in res) x.id: x.item};
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _dirLoading = false;
        _dirError = e.toString();
      });
    }
  }

  Widget _directoryView(AppL10n l10n) {
    final t = QuartzTokens.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final apps = filterCuratedApps(
      query: _dirSearch.text,
      category: _dirCategory,
    );
    final cats = <(CuratedCategory?, String)>[
      (null, l10n.pkgDirectoryCatAll),
      (CuratedCategory.privacy, l10n.pkgDirectoryCatPrivacy),
      (CuratedCategory.remote, l10n.pkgDirectoryCatRemote),
      (CuratedCategory.network, l10n.pkgDirectoryCatNetwork),
      (CuratedCategory.storage, l10n.pkgDirectoryCatStorage),
      (CuratedCategory.tools, l10n.pkgDirectoryCatTools),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: Row(
            children: [
              QzLegacyButton(
                kind: QzButtonKind.plain,
                onPressed: () => setState(() => _dirOpen = false),
                child: Text(l10n.pkgDirectoryBack),
              ),
              const Spacer(),
              QzIconButton(
                icon: QzIcons.refresh,
                tooltip: l10n.refresh,
                onTap: _dirLoading ? null : _loadDirectory,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.pkgDirectoryTitle,
                style: QuartzType.bodyStrong.copyWith(
                  color: t.text,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.pkgDirectoryIntro,
                style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
              ),
              const SizedBox(height: 8),
              QzField(
                controller: _dirSearch,
                hint: l10n.pkgDirectorySearchHint,
                prefix: const QzIcon(QzIcons.search, size: 18),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final (cat, label) in cats)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: QzChoiceChip(
                    label: label,
                    selected: _dirCategory == cat,
                    onTap: () => setState(() => _dirCategory = cat),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _dirLoading && _dirResults.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const QzSpinner(size: 22),
                      const SizedBox(height: 8),
                      Text(
                        l10n.pkgDirectoryLoading,
                        style: QuartzType.caption.copyWith(color: t.faint),
                      ),
                    ],
                  ),
                )
              : _dirError != null
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    InfoBanner(
                      title: l10n.unavailable,
                      body: _dirError!,
                      kind: DotKind.err,
                    ),
                    QzButton(
                      label: l10n.retry,
                      kind: QzButtonKind.plain,
                      expand: true,
                      onPressed: _loadDirectory,
                    ),
                  ],
                )
              : apps.isEmpty
              ? _hint(l10n.pkgSearchNone)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    for (final app in apps)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _directoryRow(l10n, t, lang, app),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _directoryRow(
    AppL10n l10n,
    QuartzTokens t,
    String lang,
    CuratedApp app,
  ) {
    final item = _dirResults[app.id];
    final installed = item?.installed == true;
    final src = packageSourceOf(item?.origin ?? '');
    final statusChip = item == null
        ? QzChip(l10n.pkgDirectoryUnavailable, kind: QzChipKind.muted)
        : installed
        ? QzChip(l10n.pkgDirectoryInstalled, kind: QzChipKind.native)
        : QzChip(l10n.pkgDirectoryAvailable, kind: QzChipKind.generic);
    return QuartzCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: QzPressable(
        highlight: true,
        borderRadius: BorderRadius.circular(QuartzRadii.sm),
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          if (item != null) {
            _showPackageDetail(item);
          } else {
            _showDirectoryNotFound(app);
          }
        },
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: t.well,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: t.border),
              ),
              child: Center(
                child: Text(
                  app.name.isEmpty ? '?' : app.name[0].toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: t.accent,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    app.descFor(lang),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: QuartzType.caption.copyWith(
                      color: t.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      app.packages.first,
                      if (item != null && item.version.isNotEmpty) item.version,
                      if (item != null && item.fileSize > 0)
                        formatBytes(item.fileSize),
                      if (item != null && item.origin.isNotEmpty)
                        _sourceLabel(l10n, src),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: QuartzType.caption.copyWith(
                      color: t.faint,
                      fontSize: 11.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            statusChip,
            const SizedBox(width: 4),
            QzIcon(QzIcons.chevronRight, size: 16, color: t.faint),
          ],
        ),
      ),
    );
  }

  void _showDirectoryNotFound(CuratedApp app) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    showQzSheet<void>(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.pkgDirectoryNotFoundTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.pkgDirectoryNotFoundBody(app.packages.first),
              textAlign: TextAlign.center,
              style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
            ),
            const SizedBox(height: 12),
            QzButton(
              label: l10n.close,
              kind: QzButtonKind.plain,
              expand: true,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _showPackageDetail(PackageItem p) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final friendly = packageDisplayName(p.name);
    showQzSheet<void>(
      context,
      builder: (ctx) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 580),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  friendly,
                  textAlign: TextAlign.center,
                  style: QuartzType.heroTitle.copyWith(color: t.text),
                ),
                if (friendly != p.name) ...[
                  const SizedBox(height: 2),
                  Text(
                    p.name,
                    textAlign: TextAlign.center,
                    style: QuartzType.caption.copyWith(color: t.muted),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    QzChip(
                      _sourceLabel(l10n, packageSourceOf(p.origin)),
                      kind:
                          packageSourceOf(p.origin) == PackageSource.thirdparty
                          ? QzChipKind.warn
                          : QzChipKind.generic,
                    ),
                    QzChip(
                      _trustLabel(l10n, packageSourceOf(p.origin)),
                      kind:
                          packageSourceIndexVerified(packageSourceOf(p.origin))
                          ? QzChipKind.native
                          : packageSourceOf(p.origin) ==
                                PackageSource.thirdparty
                          ? QzChipKind.warn
                          : QzChipKind.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (p.description.isNotEmpty) ...[
                  Text(
                    p.description,
                    textAlign: TextAlign.center,
                    style: QuartzType.sub.copyWith(color: t.muted, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                ],
                KvRow(
                  l10n.pkgDetailVersion,
                  packageVersionDiff(p.installedVersion, p.version),
                  first: true,
                ),
                if (p.installedVersion.isNotEmpty || p.version.isNotEmpty)
                  KvRow(
                    l10n.pkgDetailRawVersion,
                    '${p.installedVersion} → ${p.version}',
                  ),
                if (p.fileSize > 0)
                  KvRow(l10n.pkgDetailSize, formatBytes(p.fileSize)),
                if (p.installedSize > 0)
                  KvRow(
                    l10n.pkgDetailInstalledSize,
                    '${formatBytes(p.installedSize)}'
                    '${p.installed ? ' · ${l10n.pkgBadgeInstalled}' : ''}',
                  ),
                if (p.license.isNotEmpty)
                  KvRow(l10n.pkgDetailLicense, p.license),
                if (p.arch.isNotEmpty) KvRow(l10n.pkgDetailArch, p.arch),
                if (p.origin.isNotEmpty) KvRow(l10n.pkgDetailOrigin, p.origin),
                const SizedBox(height: 12),
                if (p.upgradable)
                  QzButton(
                    label: l10n.pkgUpgrade,
                    expand: true,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _upgradeOne(p.name);
                    },
                  ),
                if (p.installed) ...[
                  const SizedBox(height: 8),
                  QzButton(
                    label: l10n.pkgRemove,
                    kind: QzButtonKind.danger,
                    expand: true,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _remove(p.name);
                    },
                  ),
                ],
                if (!p.installed) ...[
                  const SizedBox(height: 8),
                  QzButton(
                    label: l10n.pkgInstall,
                    kind: QzButtonKind.plain,
                    expand: true,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _install(p);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                QzButton(
                  label: l10n.close,
                  kind: QzButtonKind.plain,
                  expand: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _upgradeOne(String name) =>
      _runAction('packages.upgrade', name: name);

  Future<void> _install(PackageItem p) async {
    final l10n = AppL10n.of(context);
    final ok = await showConfirmSheet(
      context,
      title: l10n.pkgInstallConfirmTitle(p.name),
      body: l10n.pkgInstallConfirmBody(p.name, formatBytes(p.fileSize)),
      confirmLabel: l10n.pkgInstall,
      cancelLabel: l10n.cancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    await _runAction('packages.install', name: p.name);
  }

  Future<void> _remove(String name) async {
    final l10n = AppL10n.of(context);
    final ok = await showConfirmSheet(
      context,
      title: l10n.pkgRemoveConfirmTitle(name),
      body: l10n.pkgRemoveConfirmBody,
      confirmLabel: l10n.pkgRemove,
      cancelLabel: l10n.cancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    await _runAction('packages.remove', name: name);
  }

  // ---- 渲染 ----

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    if (_apiMissing) return _missingApi(l10n);
    if (_dirOpen) return _directoryView(l10n);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: QzTabs<PkgView>(
            values: const [PkgView.upgradable, PkgView.installed, PkgView.all],
            selected: _view,
            labelOf: (v) => switch (v) {
              PkgView.upgradable =>
                _upgradableTotal > 0
                    ? l10n.pkgViewUpgradableN(_upgradableTotal)
                    : l10n.pkgViewUpgradable,
              PkgView.installed => l10n.pkgViewInstalled,
              PkgView.all => l10n.pkgViewAll,
            },
            onChanged: _switchView,
            margin: const EdgeInsets.only(bottom: 8),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              QzLegacyButton(
                kind: QzButtonKind.ghost,
                onPressed: _acting || _upgrading ? null : _openDirectory,
                child: Text(l10n.pkgDirectoryOpen),
              ),
              const Spacer(),
              QzLegacyButton.icon(
                kind: QzButtonKind.ghost,
                onPressed: _acting || _upgrading ? null : _refreshIndex,
                icon: _acting
                    ? const _MiniSpinner()
                    : const Icon(Icons.refresh, size: 18),
                label: Text(l10n.opReindex),
              ),
            ],
          ),
        ),
        if (_view == PkgView.all)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: QzField(
              controller: _searchCtl,
              hint: l10n.pkgSearchHint,
              prefix: const QzIcon(QzIcons.search, size: 18),
              onChanged: _onSearchChanged,
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: QuartzCard(
              title: l10n.unavailable,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_error!, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  QzLegacyButton(
                    kind: QzButtonKind.plain,
                    onPressed: () => _load(),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
        Expanded(child: _list(l10n)),
      ],
    );
  }

  Widget _missingApi(AppL10n l10n) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        QuartzCard(
          title: l10n.packagesApiMissingTitle,
          child: Text(
            l10n.packagesApiMissingBody,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: .55),
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 8),
        QzLegacyButton(
          kind: QzButtonKind.plain,
          onPressed: () => _load(),
          child: Text(l10n.retry),
        ),
      ],
    );
  }

  Widget _list(AppL10n l10n) {
    if (_view == PkgView.upgradable) return _upgradableList(l10n);
    if (_view == PkgView.all && _query.isEmpty) {
      return _hint(l10n.pkgSearchPrompt);
    }
    if (_busy && _data == null) {
      return const Center(child: QzSpinner(size: 22));
    }
    final items = _data?.items ?? const <PackageItem>[];
    if (items.isEmpty) {
      return _hint(switch (_view) {
        PkgView.upgradable => l10n.pkgEmptyUpgradable,
        PkgView.installed => l10n.pkgEmptyInstalled,
        PkgView.all => l10n.pkgSearchNone,
      });
    }
    final data = _data!;
    return QzRefresh(
      onRefresh: () => _load(),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        itemCount: items.length + 1,
        itemBuilder: (context, i) {
          if (i == items.length) return _footer(l10n, data, items.length);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _row(l10n, items[i]),
          );
        },
      ),
    );
  }

  Widget _upgradableList(AppL10n l10n) {
    if (_busy && _upgradableAll.isEmpty) {
      return const Center(child: QzSpinner(size: 22));
    }
    if (_upgradableAll.isEmpty) return _hint(l10n.pkgEmptyUpgradable);
    final apps = _updatableApps;
    final drivers = _updatableDrivers;
    final systems = _updatableSystems;
    final t = QuartzTokens.of(context);
    return QzRefresh(
      onRefresh: _fetchAllUpgradable,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          _safetyCard(l10n, apps, drivers, systems),
          if (_upgrading || _upResults.isNotEmpty) _upgradeTaskCard(l10n),
          if (apps.isNotEmpty) ...[
            QzSectionLabel(l10n.pkgGroupApps(apps.length)),
            for (final p in apps)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _upgradableRow(l10n, p),
              ),
          ],
          if (drivers.isNotEmpty) ...[
            QzSectionLabel(l10n.pkgGroupDrivers(drivers.length)),
            QuartzCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.pkgDriverWarning,
                    style: QuartzType.caption.copyWith(
                      color: t.warn,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  QzButton(
                    label: l10n.pkgUpgradeDrivers(drivers.length),
                    kind: QzButtonKind.plain,
                    expand: true,
                    onPressed: _acting || _upgrading ? null : _upgradeDrivers,
                  ),
                ],
              ),
            ),
            for (final p in drivers)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _upgradableRow(l10n, p),
              ),
          ],
          if (systems.isNotEmpty) ...[
            QzSectionLabel(l10n.pkgGroupSystem),
            QuartzCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.pkgSystemReadonlyBody(systems.length),
                    style: QuartzType.caption.copyWith(
                      color: t.muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  QzButton(
                    label: l10n.pkgViewSystem(systems.length),
                    kind: QzButtonKind.plain,
                    expand: true,
                    onPressed: () => _showSystemSheet(systems),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _safetyCard(
    AppL10n l10n,
    List<PackageItem> apps,
    List<PackageItem> drivers,
    List<PackageItem> systems,
  ) {
    final t = QuartzTokens.of(context);
    final bytes = apps.fold<int>(
      0,
      (n, p) => n + (p.fileSize > 0 ? p.fileSize : 0),
    );
    return QuartzCard(
      title: l10n.pkgSafetyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.pkgSafeCount(apps.length),
            style: QuartzType.bodyStrong.copyWith(color: t.text, fontSize: 16),
          ),
          if (systems.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              l10n.pkgSystemHint(systems.length),
              style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            l10n.pkgSafeMeta(formatBytes(bytes), drivers.length),
            style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
          ),
          const SizedBox(height: 10),
          QzButton(
            label: _upgrading
                ? l10n.pkgUpgrading
                : l10n.pkgUpgradeSafe(apps.length),
            expand: true,
            onPressed: _acting || _upgrading || apps.isEmpty
                ? null
                : _upgradeSafe,
          ),
        ],
      ),
    );
  }

  Widget _upgradeTaskCard(AppL10n l10n) {
    final t = QuartzTokens.of(context);
    final results = _upResults;
    final ok = results.where((x) => x.ok).length;
    final fail = results.length - ok;
    final shown = _upDone < _upTotal ? _upDone + 1 : _upTotal;
    return QuartzCard(
      title: l10n.pkgJobTitle,
      child: _upgrading
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QzBar(
                  pct: _upTotal == 0 ? 0 : _upDone / _upTotal,
                  color: t.accent,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.pkgJobCurrent(shown, _upTotal, _upCurrent),
                  style: QuartzType.body.copyWith(color: t.text),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.pkgJobDone(ok, fail),
                  style: QuartzType.bodyStrong.copyWith(color: t.text),
                ),
                for (final r in results.where((x) => !x.ok))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      r.name,
                      style: QuartzType.caption.copyWith(color: t.err),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (fail > 0) ...[
                      Expanded(
                        child: QzButton(
                          label: l10n.pkgJobRetryFailed,
                          kind: QzButtonKind.plain,
                          expand: true,
                          onPressed: _acting || _upgrading
                              ? null
                              : _retryFailed,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: QzButton(
                        label: l10n.pkgJobClose,
                        kind: QzButtonKind.ghost,
                        expand: true,
                        onPressed: () => setState(() => _upResults = const []),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _upgradableRow(AppL10n l10n, PackageItem p) {
    final theme = Theme.of(context);
    final friendly = packageDisplayName(p.name);
    final sub = [
      if (friendly != p.name) p.name,
      packageVersionDiff(p.installedVersion, p.version),
      if (p.fileSize > 0) formatBytes(p.fileSize),
    ].where((s) => s.isNotEmpty).join(' · ');
    return QuartzCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  friendly,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: .55),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          QzInlineIconButton(
            icon: QzIcons.info,
            tooltip: friendly,
            onTap: () => _showPackageDetail(p),
          ),
          QzLegacyButton(
            kind: QzButtonKind.ghost,
            onPressed: _acting || _upgrading ? null : () => _upgradeOne(p.name),
            child: Text(l10n.pkgUpgrade),
          ),
        ],
      ),
    );
  }

  Widget _hint(String text) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(24),
    children: [
      Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurface
                .withValues(alpha: .55),
            height: 1.6,
          ),
        ),
      ),
    ],
  );

  Widget _footer(AppL10n l10n, PackagesPage data, int shown) {
    if (!data.hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Text(
            l10n.pkgShownOf(shown, data.total),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: .4),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Center(
        child: _loadingMore
            ? const _MiniSpinner()
            : QzLegacyButton(
                kind: QzButtonKind.plain,
                onPressed: () => _load(more: true),
                child: Text(l10n.pkgLoadMore(shown, data.total)),
              ),
      ),
    );
  }

  Widget _row(AppL10n l10n, PackageItem p) {
    final theme = Theme.of(context);
    final sub = switch (_view) {
      PkgView.upgradable => [
        '${p.installedVersion} → ${p.version}',
        if (p.fileSize > 0) formatBytes(p.fileSize),
      ].join(' · '),
      PkgView.installed => [
        p.version,
        if (p.installedSize > 0) formatBytes(p.installedSize),
      ].join(' · '),
      PkgView.all => [
        p.version,
        if (p.fileSize > 0) formatBytes(p.fileSize),
      ].join(' · '),
    };
    return QuartzCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        p.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (_view == PkgView.all && p.installed) ...[
                      const SizedBox(width: 6),
                      _chip(
                        l10n.pkgBadgeInstalled,
                        p.upgradable ? QuartzColors.warn : QuartzColors.ok,
                      ),
                    ],
                    if (_view == PkgView.installed && p.upgradable) ...[
                      const SizedBox(width: 6),
                      _chip(l10n.pkgBadgeUpgrade, QuartzColors.warn),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: .55),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (_view == PkgView.upgradable)
            QzLegacyButton(
              kind: QzButtonKind.ghost,
              onPressed: _acting || _upgrading
                  ? null
                  : () => _upgradeOne(p.name),
              child: Text(l10n.pkgUpgrade),
            )
          else
            QzLegacyIconButton(
              icon: const QzIcon(QzIcons.chevronRight, size: 18),
              onPressed: () => _showPackageDetail(p),
            ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: .4)),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
    ),
  );
}

class _MiniSpinner extends StatelessWidget {
  const _MiniSpinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 16,
    height: 16,
    child: QzSpinner(size: 16, stroke: 2),
  );
}
