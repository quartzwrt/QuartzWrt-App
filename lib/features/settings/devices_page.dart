// 已配对设备：本机路由器管理（重命名/忘记/身份）+ 路由器端登录令牌（devices / revoke）。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/envelope.dart';
import '../../api/models.dart';
import '../../core/theme.dart';
import '../../format.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';

class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends ConsumerState<DevicesPage> {
  Future<ApiResult>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final tm = ref.read(tokenManagerProvider);
    setState(() {
      _future = tm == null
          ? Future.value(ApiResult.fail(0, const ApiError('no_router', '')))
          : tm.call('devices');
    });
  }

  String _fmtDate(int ms) {
    if (ms <= 0) return '—';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int x) => x.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  String _shortId(String id) => id.length > 12
      ? '${id.substring(0, 8)}…${id.substring(id.length - 4)}'
      : id;

  Future<void> _revoke(String deviceId) async {
    final l10n = AppL10n.of(context);
    final tm = ref.read(tokenManagerProvider);
    if (tm == null) return;
    final ok = await showConfirmSheet(
      context,
      title: l10n.revokeConfirmTitle,
      body: l10n.revokeConfirmBody,
      confirmLabel: l10n.revokeBtn,
      cancelLabel: l10n.cancel,
      danger: true,
    );
    if (!ok) return;
    final r = await tm.call('revoke', {'device_id': deviceId});
    if (!mounted) return;
    showQzToast(
      context,
      r.ok ? l10n.actionDone : l10n.actionFailed(r.error?.message ?? ''),
      kind: r.ok ? QzToastKind.ok : QzToastKind.err,
    );
    _load();
  }

  Future<void> _manageLocal(PairedRouter r) async {
    final l10n = AppL10n.of(context);
    final nameCtrl = TextEditingController(text: r.name);
    var error = '';
    final route = r.remoteOnly
        ? l10n.localRouterRouteRemote
        : (r.hasRemote
              ? '${l10n.localRouterRouteLan} / ${l10n.localRouterRouteRemote}'
              : l10n.localRouterRouteLan);
    final endpoint = r.remoteOnly
        ? '${r.remoteHost ?? r.host}:${r.remotePort ?? 443}'
        : '${r.host}:${r.port}';
    final action = await showQzSheet<String>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final t = QuartzTokens.of(ctx);
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.localRouterIdentity,
                    textAlign: TextAlign.center,
                    style: QuartzType.heroTitle.copyWith(color: t.text),
                  ),
                  const SizedBox(height: 12),
                  QzField(
                    controller: nameCtrl,
                    label: l10n.localRouterNameLabel,
                    onChanged: (_) {
                      if (error.isNotEmpty) setSheet(() => error = '');
                    },
                  ),
                  if (error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        error,
                        style: QuartzType.caption.copyWith(color: t.err),
                      ),
                    ),
                  const SizedBox(height: 10),
                  KvRow(
                    l10n.localRouterRoute,
                    route,
                    first: true,
                    valueMono: false,
                  ),
                  KvRow(l10n.identityEndpoint, endpoint),
                  KvRow(l10n.localRouterPairedAt, _fmtDate(r.addedAt)),
                  KvRow(l10n.identityDeviceId, _shortId(r.deviceId)),
                  const SizedBox(height: 10),
                  Text(
                    l10n.localRouterFingerprint,
                    style: QuartzType.label.copyWith(color: t.muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.fingerprint.isEmpty ? '—' : r.fingerprint,
                    style: QuartzType.caption.copyWith(
                      color: t.text,
                      fontFamily: 'monospace',
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: QzButton(
                          label: l10n.cancel,
                          kind: QzButtonKind.plain,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: QzButton(
                          label: l10n.localRouterSaveName,
                          onPressed: () {
                            if (nameCtrl.text.trim().isEmpty) {
                              setSheet(
                                () => error = l10n.localRouterNameRequired,
                              );
                              return;
                            }
                            Navigator.of(ctx).pop('rename');
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  QzButton(
                    label: l10n.localRouterForget,
                    kind: QzButtonKind.danger,
                    expand: true,
                    onPressed: () => Navigator.of(ctx).pop('forget'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'rename') {
      final name = nameCtrl.text.trim();
      if (name.isEmpty) return;
      await ref.read(registryProvider).rename(r.id, name);
      ref.read(activeRouterProvider.notifier).reload();
      if (!mounted) return;
      setState(() {});
      showQzToast(context, l10n.localRouterRenameOk, kind: QzToastKind.ok);
    } else if (action == 'forget') {
      final ok = await showConfirmSheet(
        context,
        title: l10n.localRouterForget,
        body: l10n.localRouterForgetConfirm,
        confirmLabel: l10n.localRouterForget,
        cancelLabel: l10n.cancel,
        danger: true,
      );
      if (ok != true || !mounted) return;
      final activeId = ref.read(activeRouterProvider)?.id;
      if (activeId == r.id) {
        await ref.read(tokenManagerProvider)?.logout();
      }
      await ref.read(tokenStoreProvider).clearRefresh(r.id);
      await ref.read(registryProvider).remove(r.id);
      ref.read(activeRouterProvider.notifier).reload();
      if (!mounted) return;
      setState(() {});
      showQzToast(context, l10n.localRouterForgot, kind: QzToastKind.ok);
    }
  }

  Widget _localRouters(AppL10n l10n) {
    final t = QuartzTokens.of(context);
    final local = ref.watch(registryProvider).list();
    final activeId = ref.watch(activeRouterProvider)?.id;
    if (local.isEmpty) return QzEmpty(l10n.deviceNoPaired);
    return QzListGroup(
      children: [
        for (final (i, r) in local.indexed)
          QzListRow(
            first: i == 0,
            icon: QzIcons.routerAntenna,
            iconColor: r.id == activeId ? t.accent : null,
            title: r.name,
            subtitle: [
              r.model,
              r.remoteOnly
                  ? '${l10n.devicesRemote} · ${r.remoteHost ?? r.host}'
                  : r.host,
              if (!r.remoteOnly && r.hasRemote)
                '${l10n.devicesRemote} · ${r.remoteHost}',
              if (r.id == activeId) l10n.localRouterCurrent,
            ].where((s) => s.isNotEmpty).join(' · '),
            trailing: Text(
              l10n.localRouterManage,
              style: QuartzType.caption.copyWith(color: t.accent),
            ),
            onTap: () => _manageLocal(r),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: QzAppBar(
        leading: QzLegacyIconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.devicesPageTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          QzSectionLabel(l10n.localRoutersTitle),
          _localRouters(l10n),
          const SizedBox(height: 10),
          QzSectionLabel(l10n.devicesPageTitle),
          FutureBuilder<ApiResult>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: QzSpinner(size: 22)),
                );
              }
              final r = snap.data;
              if (r?.ok != true) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    l10n.actionFailed(r?.error?.message ?? ''),
                    style: theme.textTheme.bodySmall,
                  ),
                );
              }
              final list =
                  (r!.data['devices'] as List?)
                      ?.whereType<Map<String, dynamic>>()
                      .toList() ??
                  const <Map<String, dynamic>>[];
              if (list.isEmpty) return QzEmpty(l10n.devicesEmpty);
              return Column(
                children: [
                  for (final d in list) ...[
                    _sessionCard(context, l10n, theme, d),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _sessionCard(
    BuildContext context,
    AppL10n l10n,
    ThemeData theme,
    Map<String, dynamic> d,
  ) {
    final current = d['current'] == true;
    final revoked = d['revoked'] == true;
    final (unit, n) = relativeTime((d['last_seen'] as int?) ?? 0);
    final seen = switch (unit) {
      'now' => l10n.lastSeenNow,
      'min' => l10n.lastSeenMin(n),
      'hour' => l10n.lastSeenHour(n),
      _ => l10n.lastSeenDay(n),
    };
    final id = (d['device_id'] as String?) ?? '';
    return QuartzCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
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
                        (d['name'] as String?) ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (current) ...[
                      const SizedBox(width: 8),
                      _badge(l10n.devicesCurrentBadge, QuartzColors.ok),
                    ],
                    if (revoked) ...[
                      const SizedBox(width: 8),
                      Text(
                        l10n.devicesRevokedBadge,
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: .45,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$seen · ${_shortId(id)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: .5),
                  ),
                ),
              ],
            ),
          ),
          if (!current && !revoked)
            QzLegacyButton(
              kind: QzButtonKind.ghost,
              onPressed: () => _revoke(id),
              child: Text(
                l10n.revokeBtn,
                style: const TextStyle(color: QuartzColors.err),
              ),
            ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
    ),
  );
}
