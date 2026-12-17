// 远程管理（WP-20 路由器 Tailscale 控制面 + 高级远程地址）。
//
// - 路由器端 Tailscale：经 quartz.tailscale 的 status/self_check/login/
//   logout/apply/config_set 实时控制；旧固件回退到快照 services.tailscale。
// - 远程设备列表与内嵌 tsnet 已迁到设备选择页（/devices），本页不再重复登录。
// - 高级远程地址：保留手动添加/测试/移除 tailnet 端点，供自定义/兼容场景。
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/endpoint.dart';
import '../../api/models.dart';
import '../../api/tailscale.dart';
import '../../auth/pairing.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_text.dart';
import '../../native/tailnet.dart';
import '../../state/app_state.dart';
import '../../state/tailnet_state.dart';
import '../../widgets/quartz.dart';

/// 远程端到端探测（可注入——widget 测试覆盖路线/延迟展示）。
typedef RemoteProbe = Future<RouterInfo> Function(
  PairedRouter router, {
  required String host,
  required int port,
  String? proxyAddr,
});

final remoteProbeProvider = Provider<RemoteProbe>(
  (_) =>
      (router, {required host, required port, proxyAddr}) =>
          probeEndpoint(router, host: host, port: port, proxyAddr: proxyAddr),
);

class RemotePage extends ConsumerWidget {
  const RemotePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final router = ref.watch(activeRouterProvider);
    final endpoint = ref.watch(endpointProvider);

    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          l10n.remotePageTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (router == null)
            QuartzCard(
              child: Text(
                l10n.discoverNone,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else ...[
            _RouterTailscaleCard(
              key: ValueKey(router.id),
              router: router,
              onUseAddress: (host) =>
                  _addRemote(context, ref, prefillHost: host),
            ),
            QuartzCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.remoteDevicesMoved,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: .65),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  QzButton(
                    label: l10n.openDeviceSelector,
                    kind: QzButtonKind.plain,
                    onPressed: () => context.push('/devices'),
                  ),
                ],
              ),
            ),
            QuartzCard(
              title: l10n.remoteAdvancedTitle,
              child: _remoteAddressBody(context, ref, l10n, router, endpoint),
            ),
            QuartzCard(
              title: l10n.remoteSecurityTitle,
              child: Text(
                l10n.remoteSecurityBody,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: .65),
                  height: 1.5,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _remoteAddressBody(
    BuildContext context,
    WidgetRef ref,
    AppL10n l10n,
    PairedRouter router,
    Endpoint? endpoint,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!router.hasRemote)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              l10n.remoteAddrNone,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: .55),
                height: 1.45,
              ),
            ),
          )
        else ...[
          KvRow(
            '${router.remoteHost}:${router.remotePort ?? 443}',
            endpoint?.kind == EndpointKind.remote ? l10n.remoteInUse : '',
            first: true,
            valueMono: false,
            valueColor: QuartzColors.ok,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              QzLegacyButton(
                kind: QzButtonKind.plain,
                onPressed: () => _testRemote(context, ref, router),
                child: Text(l10n.remoteTestBtn),
              ),
              const SizedBox(width: 8),
              QzLegacyButton(
                kind: QzButtonKind.plain,
                onPressed: () =>
                    _addRemote(context, ref, prefillHost: router.remoteHost),
                child: Text(l10n.remoteEditBtn),
              ),
              if (!router.remoteOnly) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: QzButton(
                    label: l10n.remoteRemoveShort,
                    kind: QzButtonKind.danger,
                    onPressed: () => _removeRemote(context, ref, router),
                  ),
                ),
              ],
            ],
          ),
          if (router.remoteOnly) ...[
            const SizedBox(height: 6),
            Text(
              l10n.remoteOnlyManage,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: .55),
                height: 1.45,
              ),
            ),
          ],
        ],
        if (!router.hasRemote)
          QzLegacyButton(
            onPressed: () => _addRemote(context, ref),
            child: Text(l10n.remoteAddBtn),
          ),
      ],
    );
  }

  // ---- 添加/修改：测试并保存（严格 pin 的 info 探测） ----

  Future<void> _addRemote(
    BuildContext context,
    WidgetRef ref, {
    String? prefillHost,
  }) async {
    final l10n = AppL10n.of(context);
    final router = ref.read(activeRouterProvider);
    if (router == null) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hostCtrl = TextEditingController(
      text: prefillHost ?? router.remoteHost ?? '',
    );
    final portCtrl = TextEditingController(text: '${router.remotePort ?? 443}');
    var busy = false;
    String? error;

    final saved = await showQzSheet<bool>(
      context,
      isScrollControlled: true,
      backgroundColor: isDark ? QuartzColors.darkRaised : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Future<void> testAndSave() async {
            final host = hostCtrl.text.trim();
            final port = int.tryParse(portCtrl.text.trim()) ?? 443;
            if (host.isEmpty) {
              setSheet(() => error = l10n.remoteHostRequired);
              return;
            }
            setSheet(() {
              busy = true;
              error = null;
            });
            try {
              await probeEndpoint(
                router,
                host: host,
                port: port,
                proxyAddr: proxyOf(ref.read(tailnetProvider)),
              );
              final registry = ref.read(registryProvider);
              await registry.setRemote(router.id, host, port);
              ref.read(activeRouterProvider.notifier).reload();
              ref
                  .read(endpointProvider.notifier)
                  .switchTo(
                    Endpoint(host: host, port: port, kind: EndpointKind.remote),
                  );
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            } on PairException catch (e) {
              setSheet(() {
                busy = false;
                error = pairErrorText(l10n, e);
              });
            } catch (_) {
              setSheet(() {
                busy = false;
                error = l10n.errConnect;
              });
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              10,
              18,
              24 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4.5,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.onSurface
                          .withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Text(
                  l10n.remoteAddBtn,
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                QzField(
                  controller: hostCtrl,
                  label: l10n.remoteHostLabel,
                  hint: '100.101.102.103',
                  autofocus: true,
                  enabled: !busy,
                ),
                const SizedBox(height: 10),
                QzField(
                  controller: portCtrl,
                  label: l10n.portLabel,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: QuartzColors.err),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: QzLegacyButton(
                        kind: QzButtonKind.plain,
                        onPressed: busy
                            ? null
                            : () => Navigator.of(ctx).pop(false),
                        child: Text(l10n.cancel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: QzLegacyButton(
                        onPressed: busy ? null : testAndSave,
                        child: Text(
                          busy ? l10n.remoteTesting : l10n.remoteTestSave,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    if (saved == true && context.mounted) {
      showQzToast(context, l10n.remoteTestOk);
      ref.read(snapshotProvider.notifier).refreshNow();
    }
  }

  Future<void> _testRemote(
    BuildContext context,
    WidgetRef ref,
    PairedRouter router,
  ) async {
    final l10n = AppL10n.of(context);
    try {
      await probeEndpoint(
        router,
        host: router.remoteHost!,
        port: router.remotePort ?? 443,
        proxyAddr: proxyOf(ref.read(tailnetProvider)),
      );
      if (!context.mounted) return;
      showQzToast(context, l10n.remoteTestOk, kind: QzToastKind.ok);
    } on PairException catch (e) {
      if (context.mounted) {
        showQzToast(
          context,
          l10n.remoteTestFail(pairErrorText(l10n, e)),
          kind: QzToastKind.err,
        );
      }
    } catch (_) {
      if (context.mounted) {
        showQzToast(
          context,
          l10n.remoteTestFail(l10n.errConnect),
          kind: QzToastKind.err,
        );
      }
    }
  }

  Future<void> _removeRemote(
    BuildContext context,
    WidgetRef ref,
    PairedRouter router,
  ) async {
    final l10n = AppL10n.of(context);
    final ok = await showConfirmSheet(
      context,
      title: l10n.remoteRemoveTitle,
      body: l10n.remoteRemoveBody,
      confirmLabel: l10n.remoteRemoveBtn,
      cancelLabel: l10n.cancel,
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await ref.read(registryProvider).clearRemote(router.id);
    ref.read(activeRouterProvider.notifier).reload();
    if (!context.mounted) return;
    showQzToast(context, l10n.remoteRemoved);
  }
}

/// 路由器端 Tailscale：实时状态 / 自检 / 启用 / 登录 / 登出 / apply。
class _RouterTailscaleCard extends ConsumerStatefulWidget {
  const _RouterTailscaleCard({
    super.key,
    required this.router,
    required this.onUseAddress,
  });

  final PairedRouter router;
  final void Function(String host) onUseAddress;

  @override
  ConsumerState<_RouterTailscaleCard> createState() =>
      _RouterTailscaleCardState();
}

class _RouterTailscaleCardState extends ConsumerState<_RouterTailscaleCard> {
  TailscaleStatus? _status;
  List<TailscaleCheckItem>? _checks;
  TailscaleLogin? _loginResult;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Timer? _poll;
  var _pollTicks = 0;
  var _polling = false;
  var _testBusy = false;
  int? _testMs;
  String _testRoute = '';
  String? _testError;

  TailscaleControl? get _api => ref.read(tailscaleApiProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final api = _api;
    if (api == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final status = await api.status();
      if (!mounted) return;
      setState(() {
        _status = status;
        _loading = false;
      });
      try {
        final checks = await api.selfCheck();
        if (mounted) setState(() => _checks = checks);
      } on Object {
        // 自检失败不影响状态卡；可稍后手动重试。
      }
    } on TailscaleException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.code;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'transport';
        _loading = false;
      });
    }
  }

  Future<void> _refreshStatus() async {
    final api = _api;
    if (api == null) return;
    try {
      final status = await api.status();
      if (!mounted) return;
      setState(() {
        _status = status;
        _error = null;
      });
      try {
        final checks = await api.selfCheck();
        if (mounted) setState(() => _checks = checks);
      } on Object {
        // 自检失败不影响状态卡。
      }
    } on TailscaleException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.code);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'transport');
    }
  }

  Future<void> _runAction(
    Future<void> Function(TailscaleControl api) action, {
    String? okMessage,
  }) async {
    final api = _api;
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(api);
      await _load();
      if (mounted && okMessage != null) {
        showQzToast(context, okMessage, kind: QzToastKind.ok);
      }
    } on TailscaleException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.code);
      await _refreshStatus();
      if (!mounted) return;
      showQzToast(
        context,
        e.message.isEmpty ? e.code : e.message,
        kind: QzToastKind.err,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'transport');
      await _refreshStatus();
      if (!mounted) return;
      showQzToast(
        context,
        AppL10n.of(context).errConnect,
        kind: QzToastKind.err,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enable() async {
    await _runAction((api) async {
      await api.configSet({'enabled': 1});
      await api.apply();
    });
    if (!mounted) return;
    // helper 可能在 daemon 还没 Running 时就 apply 完；持续轮询到 Running 后
    // 再 apply 一次，确保 firewall/network/MagicDNS 胶水落上。
    final st = _status;
    if (st != null && st.enabled) _startPolling();
  }

  Future<void> _disable() async {
    _poll?.cancel();
    final l10n = AppL10n.of(context);
    final ok = await showConfirmSheet(
      context,
      title: l10n.remoteRouterDisable,
      body: l10n.remoteRouterDisableConfirm,
      confirmLabel: l10n.remoteRouterDisable,
      cancelLabel: l10n.cancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    final api = _api;
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await api.configSet({'enabled': 0});
      await api.apply();
    } on Object {
      // apply 可能因 daemon 停止而超时；以 status 为准。
    }
    await _refreshStatus();
    if (!mounted) return;
    setState(() => _busy = false);
    final disabled = _status?.enabled == false;
    showQzToast(
      context,
      disabled ? l10n.remoteRouterDisabledOk : l10n.errConnect,
      kind: disabled ? QzToastKind.ok : QzToastKind.err,
    );
  }

  Future<void> _apply() => _runAction(
    (api) => api.apply(),
    okMessage: AppL10n.of(context).remoteRouterApplyOk,
  );

  Future<void> _testRemote() async {
    final l10n = AppL10n.of(context);
    final router = widget.router;
    final host = (router.remoteHost ?? '').trim();
    if (host.isEmpty || _testBusy) return;
    final port = router.remotePort ?? 443;
    final proxy = proxyOf(ref.read(tailnetProvider));
    setState(() {
      _testBusy = true;
      _testError = null;
      _testMs = null;
      _testRoute = '';
    });
    final sw = Stopwatch()..start();
    try {
      await ref.read(remoteProbeProvider)(
        router,
        host: host,
        port: port,
        proxyAddr: proxy.isEmpty ? null : proxy,
      );
      sw.stop();
      if (!mounted) return;
      setState(() {
        _testBusy = false;
        _testMs = sw.elapsedMilliseconds;
        _testRoute = proxy.isNotEmpty
            ? l10n.remoteReadyRouteProxy
            : l10n.remoteReadyRouteDirect;
      });
    } on PairException catch (e) {
      sw.stop();
      if (!mounted) return;
      setState(() {
        _testBusy = false;
        _testError = pairErrorText(l10n, e);
      });
    } catch (_) {
      sw.stop();
      if (!mounted) return;
      setState(() {
        _testBusy = false;
        _testError = l10n.errConnect;
      });
    }
  }

  Future<void> _login() async {
    final api = _api;
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _loginResult = null;
    });
    try {
      final login = await api.login();
      if (!mounted) return;
      setState(() {
        _loginResult = login;
        _busy = false;
      });
      await _refreshStatus();
      if (login.url.isNotEmpty) _startPolling();
    } on TailscaleException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.code;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'transport';
        _busy = false;
      });
    }
  }

  void _startPolling() {
    _poll?.cancel();
    _pollTicks = 0;
    _poll = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (_polling || !mounted) return;
      _polling = true;
      _pollTicks++;
      try {
        final api = _api;
        if (api == null) return;
        final st = await api.status();
        if (!mounted) return;
        setState(() => _status = st);
        if (st.online) {
          _poll?.cancel();
          await api.apply();
          await _load();
        } else if (_pollTicks >= 60) {
          _poll?.cancel();
        }
      } catch (_) {
        if (_pollTicks >= 60) _poll?.cancel();
      } finally {
        _polling = false;
      }
    });
  }

  Future<void> _logout() async {
    _poll?.cancel();
    final l10n = AppL10n.of(context);
    final ok = await showConfirmSheet(
      context,
      title: l10n.remoteRouterLogout,
      body: l10n.remoteRouterLogoutConfirm,
      confirmLabel: l10n.remoteRouterLogout,
      cancelLabel: l10n.cancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    final api = _api;
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await api.logout();
    } on Object {
      // logout 的 ubus 调用可能因 helper cleanup 超过 app-api 默认超时；
      // 以随后 status 为准，不把超时直接当成失败。
    }
    await _refreshStatus();
    if (!mounted) return;
    setState(() => _busy = false);
    final online = _status?.online ?? false;
    showQzToast(
      context,
      online ? l10n.errConnect : l10n.remoteRouterLogoutOk,
      kind: online ? QzToastKind.err : QzToastKind.ok,
    );
  }

  Future<void> _copy(String url) async {
    if (url.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showQzToast(context, AppL10n.of(context).copied);
  }

  Future<void> _open(String url) async {
    if (url.isEmpty) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    if (_status == null) {
      return _fallback(context, l10n);
    }
    final st = _status!;
    final t = QuartzTokens.of(context);
    final url = _loginResult?.url ?? st.authUrl;
    final canLogin = st.enabled && (st.needsLogin || url.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuartzCard(
          title: l10n.remoteRouterTailscale,
          trailing: _busy
              ? const QzSpinner(size: 16)
              : StatusDot(
                  st.online ? DotKind.ok : DotKind.off,
                  margin: EdgeInsets.zero,
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KvRow(
                l10n.appDetailStatusTitle,
                st.online
                    ? l10n.remoteRouterRunning
                    : (st.enabled
                          ? (st.backendState.isEmpty
                                ? l10n.loading
                                : st.backendState)
                          : l10n.remoteRouterDisabled),
                first: true,
                valueMono: false,
                valueColor: st.online ? t.ok : (st.enabled ? t.warn : null),
              ),
              if (st.ip4.isNotEmpty)
                KvRow(l10n.remoteRouterIp, st.ip4, valueMono: true),
              if (st.dnsName.isNotEmpty)
                KvRow(l10n.remoteRouterDns, st.dnsName),
              if (st.tailnetName.isNotEmpty)
                KvRow(l10n.remoteTailnet, st.tailnetName),
              if (st.version.isNotEmpty)
                KvRow(l10n.remoteRouterVersion, st.version),
              KvRow(l10n.remoteRouterPeers, '${st.peersOnline}'),
              if (st.health.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  st.health.join('\n'),
                  style: QuartzType.caption.copyWith(color: t.warn),
                ),
              ],
              if (!st.enabled) ...[
                const SizedBox(height: 10),
                QzButton(
                  label: l10n.remoteRouterEnable,
                  expand: true,
                  onPressed: _busy ? null : _enable,
                ),
              ] else if (!st.online) ...[
                if (canLogin) _loginBox(context, l10n, url),
                const SizedBox(height: 10),
                if (canLogin)
                  Row(
                    children: [
                      Expanded(
                        child: QzButton(
                          label: l10n.remoteRouterLogin,
                          onPressed: _busy ? null : _login,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: QzButton(
                          label: l10n.remoteRouterApply,
                          kind: QzButtonKind.plain,
                          onPressed: _busy ? null : _apply,
                        ),
                      ),
                    ],
                  )
                else
                  QzButton(
                    label: l10n.remoteRouterApply,
                    expand: true,
                    onPressed: _busy ? null : _apply,
                  ),
              ] else ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: QzButton(
                        label: l10n.remoteRouterApply,
                        kind: QzButtonKind.plain,
                        onPressed: _busy ? null : _apply,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: QzButton(
                        label: l10n.remoteRouterLogout,
                        kind: QzButtonKind.danger,
                        onPressed: _busy ? null : _logout,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                QzButton(
                  label: l10n.remoteRouterDisable,
                  kind: QzButtonKind.danger,
                  expand: true,
                  onPressed: _busy ? null : _disable,
                ),
              ],
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: QzButton(
                  label: l10n.remoteRouterRefresh,
                  kind: QzButtonKind.ghost,
                  size: QzButtonSize.small,
                  onPressed: _busy ? null : _refreshStatus,
                ),
              ),
              if (_error != null)
                Text(
                  _error == 'transport'
                      ? l10n.errConnect
                      : l10n.remoteRouterUnsupported,
                  style: QuartzType.caption.copyWith(color: t.faint),
                ),
            ],
          ),
        ),
        _readinessCard(context, l10n),
        _selfCheckCard(context, l10n),
      ],
    );
  }

  Widget _readinessCard(BuildContext context, AppL10n l10n) {
    final status = _status;
    if (status == null) return const SizedBox.shrink();
    final t = QuartzTokens.of(context);
    final net = ref.watch(tailnetProvider);
    final installed = status.installed;
    final enabled = status.enabled;
    final loggedIn = status.online;
    final phoneReady = net.phase == TailnetPhase.running;

    Widget step({
      required bool ok,
      required String title,
      String? actionLabel,
      Future<void> Function()? onAction,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          StatusDot(
            ok ? DotKind.ok : DotKind.off,
            margin: const EdgeInsets.only(right: 7),
          ),
          Expanded(
            child: Text(
              title,
              style: QuartzType.body.copyWith(
                color: ok ? t.text : t.muted,
                fontSize: 13,
              ),
            ),
          ),
          if (!ok && actionLabel != null && onAction != null)
            QzButton(
              label: actionLabel,
              kind: QzButtonKind.plain,
              size: QzButtonSize.small,
              onPressed: _busy ? null : onAction,
            )
          else
            Text(
              ok ? l10n.remoteReadyDone : l10n.remoteReadyPending,
              style: QuartzType.caption.copyWith(color: ok ? t.ok : t.faint),
            ),
        ],
      ),
    );

    final String? loginAction = enabled && !loggedIn
        ? (status.needsLogin
              ? l10n.remoteReadyLoginAction
              : l10n.remoteReadyApplyAction)
        : null;

    return QuartzCard(
      title: l10n.remoteReadyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          step(
            ok: installed,
            title: l10n.remoteReadyInstalled,
            actionLabel: l10n.remoteReadyRefresh,
            onAction: _refreshStatus,
          ),
          step(
            ok: enabled,
            title: l10n.remoteReadyEnabled,
            actionLabel: l10n.remoteReadyEnableAction,
            onAction: installed ? _enable : null,
          ),
          step(
            ok: loggedIn,
            title: l10n.remoteReadyLoggedIn,
            actionLabel: loginAction,
            onAction: loginAction == null
                ? null
                : (status.needsLogin ? _login : _apply),
          ),
          step(
            ok: phoneReady,
            title: l10n.remoteReadyPhone,
            actionLabel: l10n.remoteReadyDevicesAction,
            onAction: () async {
              if (mounted) context.push('/devices');
            },
          ),
          const SizedBox(height: 8),
          if (!widget.router.hasRemote)
            Text(
              l10n.remoteReadyNoRemote,
              style: QuartzType.caption.copyWith(color: t.faint, height: 1.45),
            )
          else ...[
            QzButton(
              label: _testBusy ? l10n.remoteReadyTesting : l10n.remoteReadyTest,
              kind: QzButtonKind.plain,
              expand: true,
              onPressed: _testBusy ? null : _testRemote,
            ),
            if (_testMs != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  StatusDot(
                    DotKind.ok,
                    margin: const EdgeInsets.only(right: 6),
                  ),
                  Expanded(
                    child: Text(
                      l10n.remoteReadyTestOk(_testMs!, _testRoute),
                      style: QuartzType.caption.copyWith(color: t.ok),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.remoteReadyLeaveHint,
                style: QuartzType.caption.copyWith(
                  color: t.muted,
                  height: 1.45,
                ),
              ),
            ],
            if (_testError != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusDot(
                    DotKind.err,
                    margin: const EdgeInsets.only(right: 6, top: 2),
                  ),
                  Expanded(
                    child: Text(
                      l10n.remoteReadyTestFail(_testError!),
                      style: QuartzType.caption.copyWith(color: t.err),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _loginBox(BuildContext context, AppL10n l10n, String url) {
    final t = QuartzTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Text(
          l10n.remoteRouterLoginHint,
          style: QuartzType.body.copyWith(color: t.muted, height: 1.5),
        ),
        if (url.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            url,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: QuartzType.caption.copyWith(color: t.faint),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: QzButton(
                  label: l10n.remoteCopyLink,
                  kind: QzButtonKind.plain,
                  icon: QzIcons.copy,
                  onPressed: () => _copy(url),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: QzButton(
                  label: l10n.remoteOpenBrowser,
                  icon: QzIcons.external,
                  onPressed: () => _open(url),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            const QzSpinner(size: 14),
            const SizedBox(width: 8),
            Text(
              l10n.remoteRouterLoginPending,
              style: QuartzType.caption.copyWith(color: t.faint),
            ),
          ],
        ),
      ],
    );
  }

  Widget _selfCheckCard(BuildContext context, AppL10n l10n) {
    final t = QuartzTokens.of(context);
    final items = _checks;
    return QuartzCard(
      title: l10n.remoteRouterSelfCheck,
      trailing: QzButton(
        label: l10n.remoteRouterSelfCheckRefresh,
        kind: QzButtonKind.ghost,
        size: QzButtonSize.small,
        onPressed: _busy ? null : _load,
      ),
      child: items == null
          ? QzButton(
              label: l10n.remoteRouterSelfCheck,
              kind: QzButtonKind.plain,
              onPressed: _busy ? null : _load,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusDot(switch (item.level) {
                          'ok' => DotKind.ok,
                          'warn' => DotKind.warn,
                          'err' => DotKind.err,
                          _ => DotKind.off,
                        }, margin: const EdgeInsets.only(top: 2, right: 7)),
                        Expanded(
                          child: Text(
                            '${item.id} · ${item.detail}',
                            style: QuartzType.caption.copyWith(color: t.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  /// 旧固件 / 无控制 API：回退到快照 services.tailscale，保留原状态卡。
  Widget _fallback(BuildContext context, AppL10n l10n) {
    final snap = ref.watch(snapshotProvider).data;
    final tsRaw = snap?.services?['tailscale'];
    final ts = tsRaw is Map<String, dynamic>
        ? tsRaw
        : (tsRaw == true ? <String, dynamic>{'running': true} : null);
    final running = ts?['running'] == true;
    final ip = (ts?['ip'] as String?)?.trim();
    final t = QuartzTokens.of(context);
    return QuartzCard(
      title: l10n.remoteRouterStatusTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KvRow(
            l10n.appDetailStatusTitle,
            running
                ? l10n.running
                : (ts == null ? l10n.notInstalled : l10n.stopped2),
            first: true,
            valueMono: false,
            valueColor: running ? t.ok : null,
          ),
          if (running && ip != null && ip.isNotEmpty)
            KvRow(l10n.remoteTsIpLabel, ip, valueMono: true),
          if (!running) ...[
            const SizedBox(height: 6),
            Text(
              l10n.remoteNotDetected,
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
          ],
          if (running && ip != null && ip.isNotEmpty) ...[
            const SizedBox(height: 10),
            QzLegacyButton(
              onPressed: () => widget.onUseAddress(ip),
              child: Text(l10n.remoteUseThisAddr),
            ),
          ],
          if (_loading) ...[
            const SizedBox(height: 8),
            Text(
              l10n.remoteRouterChecking,
              style: QuartzType.caption.copyWith(color: t.faint),
            ),
          ] else if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.remoteRouterUnsupported,
              style: QuartzType.caption.copyWith(color: t.faint),
            ),
          ],
        ],
      ),
    );
  }
}
