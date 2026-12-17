// 蜂窝 · 网络配置（W6.12）：网络偏好（3G/4G/5G 多选）+ 频段锁定（预检 → 快照 →
// 读回 → 90 秒确认 / 健康检查自动回滚；qmodem 上游负责多厂商方言）+ 高级（USB
// 拨号模式标注为危险，与网页端同源字段）。
//
// 数据面：快照 `settings`（概览级）；写入前用页面级读条目取当前值（`qmodem.lockband`
// / `qmodem.network_prefer` / `qmodem.current_band_capabilities`）。语义（读上游源码
// 核实）：`set_network_prefer` 收**数组**；`set_lockband` 收 `{band_class, lock_band}`；
// `set_mode` 是 **USB 拨号模式**。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/cellular.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import '../actions/actions.dart';
import 'cellular_lock_guard.dart';
import 'lock_safety.dart';
import 'qmodem_client.dart';

class CellularNetworkPage extends ConsumerStatefulWidget {
  const CellularNetworkPage({super.key, required this.section});

  final String section;

  @override
  ConsumerState<CellularNetworkPage> createState() =>
      _CellularNetworkPageState();
}

class _CellularNetworkPageState extends ConsumerState<CellularNetworkPage> {
  static const _rats = ['3G', '4G', '5G'];

  Set<String> _prefer = {};
  Map<String, BandClassState> _lockClasses = const {};
  bool _lockLoaded = false;
  String? _capVendor;
  String? _capMethod;
  bool? _capSupported;
  bool _loaded = false;
  bool _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// 页面级读：当前网络偏好 + 频段锁定能力/状态 + 当前小区能力。
  Future<void> _load() async {
    final client = ref.read(qmodemClientProvider);
    if (client == null) return;
    final r = await client.call(
      'qmodem.network_prefer',
      section: widget.section,
    );
    final prefer = <String>{};
    if (r.ok) {
      final m = r.map;
      final flags = m['network_prefer'];
      if (flags is Map) {
        for (final k in _rats) {
          final v = flags[k];
          if (v == '1' || v == 1 || v == true) prefer.add(k);
        }
      } else if (m['prefer'] is String) {
        final p = (m['prefer'] as String).toUpperCase();
        for (final k in _rats) {
          if (p.contains(k)) prefer.add(k);
        }
      }
    }
    final lb = await client.call('qmodem.lockband', section: widget.section);
    final classes = parseLockband(lb);
    final caps = await client.call(
      'qmodem.current_band_capabilities',
      section: widget.section,
    );
    bool? capSupported;
    String? capVendor;
    String? capMethod;
    if (caps.ok) {
      final raw = caps.map['current_band_capabilities'];
      final m = raw is Map ? raw : caps.map;
      capSupported = m['supported'] == true || m['supported'] == 1;
      capVendor = '${m['vendor'] ?? ''}'.trim();
      capMethod = '${m['method'] ?? ''}'.trim();
    }
    if (!mounted) return;
    setState(() {
      _loaded = true;
      if (r.ok) _prefer = prefer;
      _error = r.ok ? '' : r.message;
      _lockClasses = classes;
      _lockLoaded = lb.ok;
      _capSupported = capSupported;
      _capVendor = capVendor;
      _capMethod = capMethod;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final snap = ref.watch(snapshotProvider).data?.cellular;
    CellularModem? modem;
    for (final m in snap?.modems ?? const <CellularModem>[]) {
      if (m.id == widget.section) modem = m;
    }
    final anyBands = _lockClasses.values.any((c) => c.available.isNotEmpty);
    final lockedAll = <String>[];
    for (final c in _lockClasses.values) {
      for (final b in c.locked) {
        lockedAll.add('${c.bandClass} $b');
      }
    }

    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          l10n.cellularEntryNetwork,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (!_loaded)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: QzSpinner(size: 22)),
            )
          else ...[
            if (_error.isNotEmpty)
              InfoBanner(
                title: l10n.actionFailed(_error),
                body: l10n.cellularSettingsHint,
              ),
            QuartzCard(
              title: l10n.cellularNetworkPrefer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final r in _rats)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              r,
                              style: QuartzType.bodyStrong.copyWith(
                                color: t.text,
                              ),
                            ),
                          ),
                          QzToggle(
                            value: _prefer.contains(r),
                            semanticLabel: r,
                            onChanged: _busy
                                ? null
                                : (v) => setState(
                                    () =>
                                        v ? _prefer.add(r) : _prefer.remove(r),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.cellularNetworkPreferHint,
                    style: QuartzType.caption.copyWith(color: t.muted),
                  ),
                  const SizedBox(height: 10),
                  _applyButton(
                    l10n,
                    enabled: _prefer.isNotEmpty && !_busy,
                    onTap: () => _applyPrefer(),
                  ),
                ],
              ),
            ),
            QuartzCard(
              title: l10n.cellularLockband,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_lockLoaded || !anyBands)
                    Text(
                      l10n.cellularLockbandNotSupported,
                      style: QuartzType.caption.copyWith(
                        color: t.muted,
                        height: 1.5,
                      ),
                    )
                  else if (lockedAll.isEmpty)
                    Text(
                      l10n.cellularLockbandUnlocked,
                      style: TextStyle(fontSize: 13, color: t.text),
                    )
                  else
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final b in lockedAll)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: t.accent.withValues(alpha: .16),
                              border: Border.all(
                                color: t.accent.withValues(alpha: .45),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              b,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.cellularLockbandHint,
                    style: QuartzType.caption.copyWith(
                      color: t.muted,
                      height: 1.5,
                    ),
                  ),
                  if (_capSupported != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        [
                          if ((_capVendor ?? '').isNotEmpty) _capVendor!,
                          if ((_capMethod ?? '').isNotEmpty) _capMethod!,
                          if (_capSupported == false) 'unsupported',
                        ].join(' · '),
                        style: QuartzType.caption.copyWith(
                          color: t.faint,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  if (anyBands && _lockLoaded) ...[
                    const SizedBox(height: 10),
                    _applyButton(
                      l10n,
                      label: l10n.cellularLockbandManage,
                      enabled: !_busy,
                      onTap: _openBandLockSheet,
                    ),
                  ],
                ],
              ),
            ),
            QuartzCard(
              title: l10n.cellularAdvanced,
              child: Column(
                children: [
                  KvRow(
                    l10n.cellularUsbMode,
                    modem?.settings?.usbMode ?? l10n.unknownValue,
                    first: true,
                  ),
                  KvRow(
                    l10n.cellularTemp,
                    modem?.tempC == null
                        ? l10n.unknownValue
                        : '${modem!.tempC!.toStringAsFixed(1)} °C',
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _bandNames(BandClassState? state, Iterable<String> ids) {
    if (state == null || ids.isEmpty) return '';
    final names = <String>{};
    for (final id in sortedBandIds(ids)) {
      String name = id;
      for (final o in state.available) {
        if (o.id == id) {
          name = o.name;
          break;
        }
      }
      names.add(name);
    }
    return names.join(', ');
  }

  Future<void> _openBandLockSheet() async {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final classes = [
      for (final k in const ['NR', 'LTE', 'UMTS'])
        if (_lockClasses[k]?.available.isNotEmpty == true) k,
    ];
    if (classes.isEmpty) {
      showQzToast(context, l10n.cellularLockbandNotSupported);
      return;
    }
    var selClass = classes.first;
    for (final k in classes) {
      if (_lockClasses[k]!.isLocked) {
        selClass = k;
        break;
      }
    }
    var selected = <String>{...?_lockClasses[selClass]?.locked};
    await showQzSheet<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final state = _lockClasses[selClass]!;
          final changed = !bandLockMatches(state, selected);
          final after = selected.isEmpty
              ? l10n.cellularLockbandNoneSelected
              : l10n.cellularLockbandAfterLock(_bandNames(state, selected));
          return ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 620),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.cellularLockband,
                      textAlign: TextAlign.center,
                      style: QuartzType.heroTitle.copyWith(color: t.text),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.cellularLockbandHint,
                      textAlign: TextAlign.center,
                      style: QuartzType.caption.copyWith(
                        color: t.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.cellularLockbandSelectClass,
                      style: QuartzType.label.copyWith(color: t.muted),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final k in classes)
                          QzChoiceChip(
                            label: k,
                            selected: k == selClass,
                            onTap: () => setSheet(() {
                              selClass = k;
                              selected = {...?_lockClasses[k]?.locked};
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.cellularLockbandAvailable,
                      style: QuartzType.label.copyWith(color: t.muted),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final o in state.available)
                          QzChoiceChip(
                            label: o.name,
                            selected: selected.contains(o.id),
                            onTap: () => setSheet(() {
                              if (selected.contains(o.id)) {
                                selected.remove(o.id);
                              } else {
                                selected.add(o.id);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      after,
                      style: QuartzType.caption.copyWith(
                        color: t.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    QzButton(
                      label: l10n.cellularLockbandLock,
                      expand: true,
                      onPressed: selected.isEmpty || !changed
                          ? null
                          : () {
                              final target = sortedBandIds(selected);
                              Navigator.of(ctx).pop();
                              _applyBandLock(selClass, target);
                            },
                    ),
                    if (state.isLocked) ...[
                      const SizedBox(height: 8),
                      QzButton(
                        label: l10n.cellularLockbandUnlock,
                        kind: QzButtonKind.danger,
                        expand: true,
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _applyBandLock(selClass, const []);
                        },
                      ),
                    ],
                    const SizedBox(height: 8),
                    QzButton(
                      label: l10n.cancel,
                      kind: QzButtonKind.plain,
                      expand: true,
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _applyBandLock(String bandClass, List<String> target) async {
    if (_busy) return;
    final client = ref.read(qmodemClientProvider);
    if (client == null) return;
    final l10n = AppL10n.of(context);
    setState(() => _busy = true);

    // 预检：重读当前锁定状态与能力（防止页面数据过期）。
    final pre = await client.call('qmodem.lockband', section: widget.section);
    if (!mounted) return;
    if (!pre.ok) {
      setState(() => _busy = false);
      showQzToast(
        context,
        l10n.actionFailed(pre.message),
        kind: QzToastKind.err,
      );
      return;
    }
    final classes = parseLockband(pre);
    final state = classes[bandClass];
    if (state == null || state.available.isEmpty) {
      setState(() {
        _busy = false;
        _lockClasses = classes;
        _lockLoaded = pre.ok;
      });
      showQzToast(
        context,
        l10n.cellularLockbandNotSupported,
        kind: QzToastKind.err,
      );
      return;
    }
    final ids = state.available.map((e) => e.id).toSet();
    if (target.any((b) => !ids.contains(b))) {
      setState(() {
        _busy = false;
        _lockClasses = classes;
      });
      showQzToast(context, l10n.cellularSettingsHint, kind: QzToastKind.err);
      return;
    }
    final original = List<String>.from(state.locked);
    setState(() {
      _busy = false;
      _lockClasses = classes;
      _lockLoaded = true;
    });

    final currentLabel = original.isEmpty
        ? l10n.lockUnlocked
        : _bandNames(state, original);
    final targetLabel = target.isEmpty
        ? l10n.lockUnlocked
        : _bandNames(state, target);
    final t = QuartzTokens.of(context);
    final ok = await showQzSheet<bool>(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.lockPreflightTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 8),
            QzListRow(
              first: true,
              title: l10n.lockPreflightCurrent,
              subtitle: '$bandClass · $currentLabel',
              showChevron: false,
            ),
            QzListRow(
              title: l10n.lockPreflightTarget,
              subtitle: '$bandClass · $targetLabel',
              showChevron: false,
            ),
            const SizedBox(height: 10),
            InfoBanner(
              title: l10n.cellularLockband,
              body: l10n.lockPreflightWarning,
              kind: DotKind.warn,
            ),
            Row(
              children: [
                Expanded(
                  child: QzButton(
                    label: l10n.cancel,
                    kind: QzButtonKind.plain,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: QzButton(
                    label: l10n.confirm,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    final r = await client.call(
      'qmodem.set_lockband',
      section: widget.section,
      args: {'params': bandLockParamsJson(bandClass, target)},
    );
    if (!mounted) return;
    if (!r.ok) {
      setState(() => _busy = false);
      showQzToast(context, l10n.actionFailed(r.message), kind: QzToastKind.err);
      return;
    }

    // 读回校验（最多 5 次 × 800ms；部分模组重新搜网需要时间）。
    var matched = false;
    var latest = classes;
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      final rr = await client.call('qmodem.lockband', section: widget.section);
      if (rr.ok) {
        latest = parseLockband(rr);
        if (bandLockMatches(latest[bandClass], target)) {
          matched = true;
          break;
        }
      }
    }
    if (!mounted) return;
    if (!matched) {
      await client.call(
        'qmodem.set_lockband',
        section: widget.section,
        args: {'params': bandLockParamsJson(bandClass, original)},
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _lockClasses = latest;
      });
      showQzToast(
        context,
        l10n.cellularLockReadbackFailed,
        kind: QzToastKind.err,
      );
      await _load();
      ref.read(snapshotProvider.notifier).refreshNow();
      return;
    }
    setState(() {
      _busy = false;
      _lockClasses = latest;
    });
    await ref.read(snapshotProvider.notifier).refreshNow();
    if (!mounted) return;

    // 90 秒确认 + 蜂窝健康检查；超时/失联自动回滚。
    final outcome = await showCellularLockGuard(
      context,
      rollback: () async {
        await client.call(
          'qmodem.set_lockband',
          section: widget.section,
          args: {'params': bandLockParamsJson(bandClass, original)},
        );
        await ref.read(snapshotProvider.notifier).refreshNow();
      },
      refreshHealth: () => ref.read(snapshotProvider.notifier).refreshNow(),
      healthy: () =>
          cellularHealthy(ref.read(snapshotProvider).data, widget.section),
      timeoutSeconds: 90,
    );
    if (!mounted) return;
    switch (outcome) {
      case CellularLockOutcome.confirmed:
        showQzToast(context, l10n.lockGuardKept, kind: QzToastKind.ok);
      case CellularLockOutcome.rolledBack:
        showQzToast(context, l10n.lockGuardRolledBack, kind: QzToastKind.warn);
      case CellularLockOutcome.autoRolledBack:
        showQzToast(
          context,
          l10n.lockGuardRollbackTimeout,
          kind: QzToastKind.warn,
        );
      case CellularLockOutcome.healthRolledBack:
        showQzToast(
          context,
          l10n.lockGuardRollbackHealth,
          kind: QzToastKind.err,
        );
    }
    await _load();
    ref.read(snapshotProvider.notifier).refreshNow();
  }

  Widget _applyButton(
    AppL10n l10n, {
    String? label,
    required bool enabled,
    bool danger = false,
    required VoidCallback onTap,
  }) {
    return QzButton(
      label: label ?? l10n.cellularApplyPrefer,
      kind: danger ? QzButtonKind.danger : QzButtonKind.primary,
      expand: true,
      onPressed: enabled ? onTap : null,
    );
  }

  /// 网络偏好：数组下发（`params` 为 JSON 字符串，app-api 侧结构校验）。
  Future<void> _applyPrefer() async {
    final order = ['3G', '4G', '5G'];
    final arr = order.where(_prefer.contains).toList();
    await _send(
      'qmodem.set_network_prefer',
      params: '[${arr.map((e) => '"$e"').join(',')}]',
      label: AppL10n.of(context).cellularApplyPrefer,
      danger: false,
    );
  }

  Future<void> _send(
    String actionId, {
    required String params,
    required String label,
    required bool danger,
  }) async {
    final l10n = AppL10n.of(context);
    final tm = ref.read(tokenManagerProvider);
    if (tm == null) return;
    if (danger) {
      final ok = await showConfirmSheet(
        context,
        title: label,
        body: l10n.cellularDangerWarning,
        confirmLabel: l10n.confirm,
        cancelLabel: l10n.cancel,
      );
      if (!ok) return;
    }
    setState(() => _busy = true);
    final spec = ActionSpec(
      id: actionId,
      label: label,
      danger: danger,
      argsOf: () => {'config_section': widget.section, 'params': params},
    );
    final r = await runAction(tm, spec);
    if (!mounted) return;
    setState(() => _busy = false);
    showQzToast(
      context,
      r.ok ? l10n.actionDone : l10n.actionFailed(r.message),
      kind: r.ok ? QzToastKind.ok : QzToastKind.err,
    );
    if (r.ok) {
      await _load();
      ref.read(snapshotProvider.notifier).refreshNow();
    }
  }
}
