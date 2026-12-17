// 设备选择入口（冷启动）：局域网 mDNS + 已配对设备 + 内嵌 Tailscale 远程设备。
//
// 设计稿 design/device-select-preview.html 的 Flutter 落点：
// - 顶部分段「局域网 / 远程」；
// - 已配对设备一键进入；未配对走配对 sheet（密码 + pin）；
// - 远程先登录内嵌 tsnet，再列出同一 tailnet 内运行 QuartzWrt 的设备；
// - 冷启动只到这里，后台回前台保持当前会话（路由只在进程启动时重算）。
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/models.dart';
import '../../auth/pairing.dart';
import '../../core/theme.dart';
import '../../core/version.dart';
import '../../discovery/mdns.dart';
import '../../l10n/app_localizations.dart';
import '../../native/tailnet.dart';
import '../../remote/tailnet_scan.dart';
import '../../state/app_state.dart';
import '../../state/tailnet_state.dart';
import '../../widgets/quartz.dart';
import 'pair_sheet.dart';

enum _DevicesTab { lan, remote }

/// 远程扫描函数（可注入——widget 测试用固定设备列表覆盖）。
typedef TailnetScan = Future<List<TailnetDevice>> Function({
  required List<TailnetPeer> peers,
  required String proxyAddr,
  required List<PairedRouter> paired,
});

final tailnetScanProvider = Provider<TailnetScan>((_) => scanTailnetDevices);

class DeviceSelectPage extends ConsumerStatefulWidget {
  const DeviceSelectPage({super.key});

  @override
  ConsumerState<DeviceSelectPage> createState() => _DeviceSelectPageState();
}

class _DeviceSelectPageState extends ConsumerState<DeviceSelectPage> {
  var _tab = _DevicesTab.lan;
  final _lanKey = GlobalKey<_LanTabState>();
  final _remoteKey = GlobalKey<_RemoteTabState>();

  void _refresh() {
    if (_tab == _DevicesTab.lan) {
      _lanKey.currentState?.refresh();
    } else {
      _remoteKey.currentState?.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return QzScreen(
      titleText: l10n.devicesTitle,
      actions: [
        QzIconButton(
          icon: QzIcons.refresh,
          tooltip: l10n.refresh,
          onTap: _refresh,
        ),
      ],
      child: Column(
        children: [
          QzSegmented<_DevicesTab>(
            values: _DevicesTab.values,
            selected: _tab,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            labelOf: (v) =>
                v == _DevicesTab.lan ? l10n.devicesLan : l10n.devicesRemote,
            onChanged: (v) => setState(() => _tab = v),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab.index,
              children: [
                _LanTab(key: _lanKey, active: _tab == _DevicesTab.lan),
                _RemoteTab(key: _remoteKey, active: _tab == _DevicesTab.remote),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================ 局域网

enum _ProbeState { online, offline, needRepair, unknown }

class _LanTab extends ConsumerStatefulWidget {
  const _LanTab({super.key, required this.active});

  final bool active;

  @override
  ConsumerState<_LanTab> createState() => _LanTabState();
}

class _LanTabState extends ConsumerState<_LanTab> {
  var _scanning = true;
  var _failed = false;
  List<DiscoveredRouter> _found = const [];
  final Map<String, _ProbeState> _status = {};

  @override
  void initState() {
    super.initState();
    unawaited(_scan());
  }

  Future<void> refresh() => _scan();

  Future<void> _scan() async {
    if (mounted) {
      setState(() {
        _scanning = true;
        _failed = false;
      });
    }
    final paired = ref.read(registryProvider).list();
    final proxy = proxyOf(ref.read(tailnetProvider));
    final statusFuture = Future.wait(paired.map((r) => _probe(r, proxy)));

    var found = const <DiscoveredRouter>[];
    var failed = false;
    try {
      found = await ref.read(discoverProvider)();
    } catch (_) {
      failed = true;
    }
    final statuses = await statusFuture;
    if (!mounted) return;
    setState(() {
      _found = found;
      _failed = failed;
      _scanning = false;
      _status
        ..clear()
        ..addEntries([
          for (var i = 0; i < paired.length; i++)
            MapEntry(paired[i].id, statuses[i]),
        ]);
    });
  }

  Future<_ProbeState> _probe(PairedRouter r, String proxy) async {
    const limit = Duration(seconds: 4);

    Future<_ProbeState> attempt(Future<RouterInfo> Function() run) async {
      try {
        await run().timeout(limit);
        return _ProbeState.online;
      } on PairException catch (e) {
        if (e.code == 'bad_certificate' || e.code == 'fingerprint_mismatch') {
          return _ProbeState.needRepair;
        }
        // 有明确 TLS/协议回应但 info 失败：可达性未知，不要判「离线」。
        return _ProbeState.unknown;
      } catch (_) {
        // 超时/DNS/连接被拒等传输层失败：显示「未知」，点击仍可尝试进入。
        return _ProbeState.unknown;
      }
    }

    if (r.remoteOnly) {
      final host = r.remoteHost ?? r.host;
      return attempt(
        () => probeEndpoint(
          r,
          host: host,
          port: r.remotePort ?? 443,
          proxyAddr: proxy.isEmpty ? null : proxy,
        ),
      );
    }
    final local = await attempt(
      () => probeEndpoint(r, host: r.host, port: r.port),
    );
    if (local == _ProbeState.online ||
        local == _ProbeState.needRepair ||
        !r.hasRemote) {
      return local;
    }
    return attempt(
      () => probeEndpoint(
        r,
        host: r.remoteHost!,
        port: r.remotePort ?? 443,
        proxyAddr: proxy.isEmpty ? null : proxy,
      ),
    );
  }

  Future<void> _open(PairedRouter r) async {
    await ref.read(registryProvider).setPreferRemote(r.id, false);
    await ref.read(activeRouterProvider.notifier).select(r.id);
    if (mounted) context.go('/overview');
  }

  Future<void> _rePair(PairedRouter r) async {
    final remote = r.remoteOnly;
    DiscoveredRouter? found;
    if (!remote) {
      for (final d in _found) {
        if (d.host == r.host) {
          found = d;
          break;
        }
      }
    }
    final host = remote ? (r.remoteHost ?? r.host) : r.host;
    final device =
        found ??
        DiscoveredRouter(
          name: r.name,
          model: r.model,
          release: '',
          host: host,
          port: remote ? (r.remotePort ?? 443) : r.port,
          fingerprint: '',
        );
    final ok = await showPairSheet(
      context,
      ref,
      device,
      proxyAddr: remote ? proxyOf(ref.read(tailnetProvider)) : null,
      expectedFingerprint: found?.verifiable == true
          ? found!.fingerprint
          : null,
      fingerprintFromMdns: found?.verifiable == true,
      remoteOnly: remote,
      remote: remote,
    );
    if (ok && mounted) context.go('/overview');
  }

  Future<void> _pair(DiscoveredRouter d) async {
    final ok = await showPairSheet(
      context,
      ref,
      d,
      expectedFingerprint: d.verifiable ? d.fingerprint : null,
      fingerprintFromMdns: d.verifiable,
    );
    if (ok && mounted) context.go('/overview');
  }

  Future<void> _addByAddress() async {
    final l10n = AppL10n.of(context);
    final hostCtrl = TextEditingController();
    final portCtrl = TextEditingController(text: '443');
    final ok = await showQzSheet<bool>(
      context,
      builder: (ctx) {
        final t = QuartzTokens.of(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.addByAddressTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 12),
            QzField(
              controller: hostCtrl,
              label: l10n.hostLabel,
              hint: '192.168.1.1',
              autofocus: true,
            ),
            const SizedBox(height: 10),
            QzField(
              controller: portCtrl,
              label: l10n.portLabel,
              hint: '443',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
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
        );
      },
    );
    if (ok != true || !mounted) return;
    final host = hostCtrl.text.trim();
    if (host.isEmpty) return;
    await _pair(
      DiscoveredRouter(
        name: host,
        model: '',
        release: '',
        host: host,
        port: int.tryParse(portCtrl.text.trim()) ?? 443,
        fingerprint: '',
      ),
    );
  }

  bool _isPaired(DiscoveredRouter d, List<PairedRouter> paired) {
    for (final r in paired) {
      if (d.fingerprint.isNotEmpty && r.fingerprint == d.fingerprint) {
        return true;
      }
      if (r.host == d.host && r.port == d.port) return true;
    }
    return false;
  }

  Widget _prepRow(String text, QuartzTokens t) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: QzIcon(QzIcons.check, size: 15, color: t.ok),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
          ),
        ),
      ],
    ),
  );

  String _pairedSubtitle(PairedRouter r, AppL10n l10n) {
    final where = r.remoteOnly
        ? '${l10n.devicesRemote} · ${r.remoteHost ?? r.host}'
        : (r.hasRemote ? '${r.host} · ${l10n.devicesRemote}' : r.host);
    return [r.model, where].where((s) => s.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final paired = ref.watch(registryProvider).list();
    final active = ref.watch(activeRouterProvider);
    final discovered = _found
        .where((d) => !_isPaired(d, paired))
        .toList(growable: false);

    return QzRefresh(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (paired.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.discoverWelcomeTitle,
                    style: QuartzType.heroTitle.copyWith(color: t.text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.discoverWelcomeBody,
                    style: QuartzType.sub.copyWith(color: t.muted, height: 1.5),
                  ),
                ],
              ),
            ),
            QuartzCard(
              title: l10n.discoverPrepTitle,
              child: Column(
                children: [
                  _prepRow(l10n.discoverPrepRouter, t),
                  _prepRow(l10n.discoverPrepNetwork, t),
                  _prepRow(l10n.discoverPrepBattery, t),
                ],
              ),
            ),
          ],
          QzSectionLabel(l10n.myDevices),
          if (paired.isEmpty)
            QzEmpty(l10n.deviceNoPaired)
          else
            QzListGroup(
              children: [
                for (final (i, r) in paired.indexed)
                  Builder(
                    builder: (context) {
                      final state = _status[r.id] ?? _ProbeState.unknown;
                      final isActive = r.id == active?.id;
                      return QzListRow(
                        first: i == 0,
                        icon: QzIcons.routerAntenna,
                        iconColor: isActive ? t.accent : null,
                        title: r.name,
                        subtitle: _pairedSubtitle(r, l10n),
                        chip: isActive
                            ? l10n.currentDevice
                            : (state == _ProbeState.needRepair
                                  ? l10n.remoteNeedRepair
                                  : l10n.alreadyPaired),
                        chipKind: isActive
                            ? QzChipKind.generic
                            : (state == _ProbeState.needRepair
                                  ? QzChipKind.warn
                                  : QzChipKind.muted),
                        trailing: state == _ProbeState.needRepair
                            ? Text(
                                l10n.rePair,
                                style: QuartzType.caption.copyWith(
                                  color: t.warn,
                                ),
                              )
                            : _statusTrail(context, state, l10n),
                        onTap: state == _ProbeState.needRepair
                            ? () => _rePair(r)
                            : () => _open(r),
                      );
                    },
                  ),
              ],
            ),
          QzSectionLabel(l10n.lanDiscovered),
          if (_scanning)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  const QzSpinner(size: 16),
                  const SizedBox(width: 9),
                  Text(
                    l10n.discoverScanning,
                    style: QuartzType.caption.copyWith(color: t.faint),
                  ),
                ],
              ),
            )
          else if (discovered.isEmpty)
            QzEmpty(_failed ? l10n.discoverFailed : l10n.discoverNone)
          else
            QzListGroup(
              children: [
                for (final (i, d) in discovered.indexed)
                  QzListRow(
                    first: i == 0,
                    icon: QzIcons.routerAntenna,
                    title: d.name,
                    subtitle: [
                      d.model,
                      d.release,
                    ].where((s) => s.isNotEmpty).join(' · '),
                    chip: d.verifiable
                        ? l10n.badgeVerifiable
                        : l10n.pairFirstTime,
                    chipKind: d.verifiable
                        ? QzChipKind.native
                        : QzChipKind.generic,
                    trailing: Text(
                      '${d.host}:${d.port}',
                      style: QuartzType.caption.copyWith(color: t.faint),
                    ),
                    onTap: () => _pair(d),
                  ),
              ],
            ),
          const SizedBox(height: 4),
          QzButton(
            label: l10n.addByAddress,
            kind: QzButtonKind.plain,
            icon: QzIcons.add,
            expand: true,
            onPressed: _addByAddress,
          ),
          const SizedBox(height: 10),
          Center(
            child: QzButton(
              label: l10n.refresh,
              kind: QzButtonKind.ghost,
              icon: QzIcons.refresh,
              onPressed: refresh,
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Column(
              children: [
                Text(
                  'QuartzWrt App v$kAppVersion ($kAppBuild)',
                  style: QuartzType.caption.copyWith(color: t.faint),
                ),
                const SizedBox(height: 4),
                QzButton(
                  label: l10n.appUpdateCheck,
                  kind: QzButtonKind.ghost,
                  size: QzButtonSize.small,
                  onPressed: () => context.push('/settings/update'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusTrail(BuildContext context, _ProbeState state, AppL10n l10n) {
    final t = QuartzTokens.of(context);
    final online = state == _ProbeState.online;
    final label = switch (state) {
      _ProbeState.online => l10n.onlineLabel,
      _ProbeState.offline => l10n.offlineLabel,
      _ProbeState.needRepair => l10n.remoteNeedRepair,
      _ProbeState.unknown => l10n.probeUnknown,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StatusDot(
          online ? DotKind.ok : DotKind.off,
          margin: const EdgeInsets.only(right: 4),
        ),
        Text(
          label,
          style: QuartzType.caption.copyWith(color: online ? t.ok : t.faint),
        ),
      ],
    );
  }
}

// ============================================================ 远程

class _RemoteTab extends ConsumerStatefulWidget {
  const _RemoteTab({super.key, required this.active});

  final bool active;

  @override
  ConsumerState<_RemoteTab> createState() => _RemoteTabState();
}

class _RemoteTabState extends ConsumerState<_RemoteTab> {
  var _scanning = false;
  var _scheduled = false;
  var _scannedProxy = '';
  List<TailnetDevice>? _devices;
  var _checked = 0;
  String? _scanError;

  @override
  void initState() {
    super.initState();
    if (widget.active) _scheduleScan();
  }

  @override
  void didUpdateWidget(covariant _RemoteTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _scheduleScan();
  }

  void _scheduleScan() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) unawaited(_maybeScan());
    });
  }

  Future<void> refresh() async {
    if (_scanning) return;
    final st = ref.read(tailnetProvider);
    if (st.phase != TailnetPhase.running) {
      ref.read(tailnetProvider.notifier).refreshNow();
      return;
    }
    _scannedProxy = '';
    _devices = null;
    _scanError = null;
    await _scan(st);
  }

  Future<void> _maybeScan() async {
    if (!mounted || !widget.active || _scanning) return;
    final st = ref.read(tailnetProvider);
    if (st.phase != TailnetPhase.running || st.proxyAddr.isEmpty) return;
    // NetInfo 的 peers 可能比 backend Running 晚一拍；空列表先等下一次轮询，
    // 不要把「0 个节点」缓存成最终空态。
    if (st.net.peers.isEmpty) return;
    if (st.proxyAddr == _scannedProxy && _devices != null) return;
    await _scan(st);
  }

  Future<void> _scan(TailnetState st) async {
    if (st.net.peers.isEmpty) {
      if (mounted) {
        setState(() {
          _scanning = false;
          _devices = null;
          _checked = 0;
          _scannedProxy = '';
        });
      }
      return;
    }
    setState(() {
      _scanning = true;
      _scanError = null;
    });
    try {
      final devices = await ref.read(tailnetScanProvider)(
        peers: st.net.peers,
        proxyAddr: st.proxyAddr,
        paired: ref.read(registryProvider).list(),
      );
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _checked = st.net.peers.length;
        _scannedProxy = st.proxyAddr;
        _scanning = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _scanError = 'scan_failed';
        _scanning = false;
      });
    }
  }

  Future<void> _enable() => ref.read(tailnetProvider.notifier).enable();

  Future<void> _disable() => ref.read(tailnetProvider.notifier).disable();

  Future<void> _copyLogin() async {
    final url = ref.read(tailnetProvider).loginUrl;
    if (url.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      showQzToast(context, AppL10n.of(context).copied);
    }
  }

  Future<void> _openLogin() async {
    final url = ref.read(tailnetProvider).loginUrl;
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openPaired(TailnetDevice d) async {
    final r = d.paired!;
    final registry = ref.read(registryProvider);
    if (r.remoteHost != d.host) {
      await registry.setRemote(r.id, d.host, 443);
    }
    await registry.setPreferRemote(r.id, true);
    await ref.read(activeRouterProvider.notifier).select(r.id);
    if (mounted) context.go('/overview');
  }

  Future<void> _pairRemote(TailnetDevice d) async {
    final proxy = ref.read(tailnetProvider).proxyAddr;
    final ok = await showPairSheet(
      context,
      ref,
      DiscoveredRouter(
        name: d.name,
        model: d.model,
        release: d.release,
        host: d.host,
        port: 443,
        fingerprint: d.fingerprint,
      ),
      proxyAddr: proxy,
      expectedFingerprint: d.fingerprint.isEmpty ? null : d.fingerprint,
      fingerprintFromMdns: false,
      remoteOnly: true,
      remote: true,
    );
    if (ok && mounted) context.go('/overview');
  }

  Future<void> _addRemoteAddress() async {
    final l10n = AppL10n.of(context);
    final hostCtrl = TextEditingController();
    final ok = await showQzSheet<bool>(
      context,
      builder: (ctx) {
        final t = QuartzTokens.of(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.addByAddressTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 12),
            QzField(
              controller: hostCtrl,
              label: l10n.hostLabel,
              hint: '100.64.0.1',
              autofocus: true,
            ),
            const SizedBox(height: 16),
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
        );
      },
    );
    if (ok != true || !mounted) return;
    final host = hostCtrl.text.trim();
    if (host.isEmpty) return;
    final proxy = ref.read(tailnetProvider).proxyAddr;
    final paired = await showPairSheet(
      context,
      ref,
      DiscoveredRouter(
        name: host,
        model: '',
        release: '',
        host: host,
        port: 443,
        fingerprint: '',
      ),
      proxyAddr: proxy,
      fingerprintFromMdns: false,
      remoteOnly: true,
      remote: true,
    );
    if (paired && mounted) context.go('/overview');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final st = ref.watch(tailnetProvider);
    if (widget.active &&
        st.phase == TailnetPhase.running &&
        st.net.peers.isNotEmpty &&
        st.proxyAddr.isNotEmpty &&
        st.proxyAddr != _scannedProxy &&
        !_scanning) {
      _scheduleScan();
    }
    return QzRefresh(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: _content(context, l10n, st),
      ),
    );
  }

  List<Widget> _content(BuildContext context, AppL10n l10n, TailnetState st) {
    if (!st.available) {
      return [
        QuartzCard(
          title: l10n.remoteUnavailable,
          child: Text(
            l10n.remoteUnavailableBody,
            style: QuartzType.body.copyWith(
              color: QuartzTokens.of(context).muted,
            ),
          ),
        ),
      ];
    }
    if (st.phase == TailnetPhase.stopped) {
      return [_introCard(context, l10n, st), _enableButton(context, l10n)];
    }
    if (st.phase == TailnetPhase.starting) {
      return [
        _introCard(context, l10n, st),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Center(child: QzSpinner(size: 20)),
        ),
      ];
    }
    if (st.phase == TailnetPhase.needsLogin) {
      return [_loginCard(context, l10n, st)];
    }
    if (st.phase == TailnetPhase.error) {
      return [_errorCard(context, l10n, st)];
    }
    return _runningContent(context, l10n, st);
  }

  Widget _introCard(BuildContext context, AppL10n l10n, TailnetState st) {
    final t = QuartzTokens.of(context);
    return QuartzCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.remoteIntroTitle,
            style: QuartzType.heroTitle.copyWith(color: t.text),
          ),
          const SizedBox(height: 7),
          Text(
            l10n.remoteIntroBody,
            style: QuartzType.body.copyWith(color: t.muted, height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _enableButton(BuildContext context, AppL10n l10n) =>
      QzButton(label: l10n.remoteEnable, expand: true, onPressed: _enable);

  Widget _loginCard(BuildContext context, AppL10n l10n, TailnetState st) {
    final t = QuartzTokens.of(context);
    return QuartzCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.remoteLogin,
            style: QuartzType.heroTitle.copyWith(color: t.text),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.remoteWaitingBody,
            style: QuartzType.body.copyWith(color: t.muted, height: 1.55),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const QzSpinner(size: 14),
              const SizedBox(width: 8),
              Text(
                l10n.remoteWaiting,
                style: QuartzType.caption.copyWith(color: t.faint),
              ),
            ],
          ),
          if (st.loginUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              st.loginUrl,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: QuartzType.caption.copyWith(color: t.faint),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: QzButton(
                    label: l10n.remoteCopyLink,
                    kind: QzButtonKind.plain,
                    icon: QzIcons.copy,
                    onPressed: _copyLogin,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: QzButton(
                    label: l10n.remoteOpenBrowser,
                    icon: QzIcons.external,
                    onPressed: _openLogin,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: QzButton(
              label: l10n.remoteClose,
              kind: QzButtonKind.ghost,
              size: QzButtonSize.small,
              onPressed: _disable,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard(BuildContext context, AppL10n l10n, TailnetState st) {
    final t = QuartzTokens.of(context);
    return QuartzCard(
      title: l10n.remoteError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (st.message.isNotEmpty)
            Text(st.message, style: QuartzType.caption.copyWith(color: t.err)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: QzButton(
                  label: l10n.retry,
                  kind: QzButtonKind.plain,
                  onPressed: () async {
                    await _disable();
                    await _enable();
                  },
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: QzButton(
                  label: l10n.remoteClose,
                  kind: QzButtonKind.plain,
                  onPressed: _disable,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _runningContent(
    BuildContext context,
    AppL10n l10n,
    TailnetState st,
  ) {
    final t = QuartzTokens.of(context);
    final devices = _devices;
    return [
      _accountCard(context, l10n, st),
      const SizedBox(height: 4),
      QzSectionLabel(l10n.remoteDevices),
      if (_scanning || devices == null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              const QzSpinner(size: 16),
              const SizedBox(width: 9),
              Text(
                l10n.remoteScanning,
                style: QuartzType.caption.copyWith(color: t.faint),
              ),
            ],
          ),
        )
      else if (devices.isEmpty) ...[
        QuartzCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.remoteEmptyTitle,
                style: QuartzType.heroTitle.copyWith(color: t.text),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.remoteEmptyBody(_checked),
                style: QuartzType.body.copyWith(color: t.muted, height: 1.55),
              ),
              const SizedBox(height: 12),
              QzButton(
                label: l10n.remoteRescan,
                expand: true,
                onPressed: refresh,
              ),
            ],
          ),
        ),
        _checklistCard(context, l10n),
      ] else
        QzListGroup(
          children: [
            for (final (i, d) in devices.indexed)
              _remoteRow(context, l10n, d, i == 0),
          ],
        ),
      if (_scanError != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            l10n.remoteEmptyBody(_checked),
            style: QuartzType.caption.copyWith(color: t.warn),
          ),
        ),
      if (devices != null && devices.isNotEmpty) ...[
        Text(
          l10n.remoteOnlyHint,
          style: QuartzType.caption.copyWith(color: t.faint),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.remoteScanHint(_checked),
          style: QuartzType.caption.copyWith(color: t.faint),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: QzButton(
                label: l10n.remoteRescan,
                kind: QzButtonKind.plain,
                icon: QzIcons.refresh,
                onPressed: refresh,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: QzButton(
                label: l10n.addByAddress,
                kind: QzButtonKind.plain,
                icon: QzIcons.add,
                onPressed: _addRemoteAddress,
              ),
            ),
          ],
        ),
      ],
    ];
  }

  Widget _accountCard(BuildContext context, AppL10n l10n, TailnetState st) {
    final t = QuartzTokens.of(context);
    final net = st.net;
    final account = net.accountLabel;
    final self = [
      net.selfName,
      net.selfIp,
    ].where((s) => s.isNotEmpty).join(' · ');
    return QuartzCard(
      title: l10n.remoteConnected,
      trailing: StatusDot(DotKind.ok, margin: EdgeInsets.zero),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (account.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                account,
                style: QuartzType.bodyStrong.copyWith(color: t.text),
              ),
            ),
          if (self.isNotEmpty)
            KvRow(l10n.remoteSelfNode, self, first: true, valueMono: true),
          if (net.tailnetName.isNotEmpty && net.tailnetName != account)
            KvRow(l10n.remoteTailnet, net.tailnetName),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: QzButton(
              label: l10n.remoteClose,
              kind: QzButtonKind.ghost,
              size: QzButtonSize.small,
              onPressed: _disable,
            ),
          ),
        ],
      ),
    );
  }

  Widget _remoteRow(
    BuildContext context,
    AppL10n l10n,
    TailnetDevice d,
    bool first,
  ) {
    final t = QuartzTokens.of(context);
    final paired = d.paired;
    final needRepair = d.needRepair;
    final chip = needRepair
        ? l10n.remoteNeedRepair
        : (paired != null ? l10n.alreadyPaired : null);
    final chipKind = needRepair
        ? QzChipKind.warn
        : (paired != null ? QzChipKind.generic : QzChipKind.muted);
    final Widget trailing;
    if (needRepair) {
      trailing = Text(
        l10n.remoteRePair,
        style: QuartzType.caption.copyWith(color: t.warn),
      );
    } else if (paired != null) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusDot(
            d.online ? DotKind.ok : DotKind.off,
            margin: const EdgeInsets.only(right: 4),
          ),
          Text(
            d.online ? l10n.onlineLabel : l10n.offlineLabel,
            style: QuartzType.caption.copyWith(
              color: d.online ? t.ok : t.faint,
            ),
          ),
        ],
      );
    } else {
      trailing = Text(
        l10n.pairAction,
        style: QuartzType.caption.copyWith(color: t.accent),
      );
    }
    final bits = [
      d.model,
      d.host,
      d.release,
    ].where((s) => s.isNotEmpty).join(' · ');
    return QzListRow(
      first: first,
      icon: QzIcons.routerAntenna,
      iconColor: d.online ? t.accent : t.faint,
      title: d.name,
      subtitle: bits,
      chip: chip,
      chipKind: chipKind,
      trailing: trailing,
      onTap: needRepair || paired == null
          ? () => _pairRemote(d)
          : () => _openPaired(d),
    );
  }

  Widget _checklistCard(BuildContext context, AppL10n l10n) {
    final t = QuartzTokens.of(context);
    Widget line(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: StatusDot(DotKind.ok, margin: EdgeInsets.only(right: 7)),
          ),
          Expanded(
            child: Text(
              text,
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
          ),
        ],
      ),
    );
    return QuartzCard(
      title: l10n.remoteChecklistTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line(l10n.remoteCheck1),
          line(l10n.remoteCheck2),
          line(l10n.remoteCheck3),
          line(l10n.remoteCheck4),
        ],
      ),
    );
  }
}
