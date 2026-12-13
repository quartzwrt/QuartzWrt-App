// 概览页（UI-DESIGN ③⑨）：hero + 卡片注册表 + 四态降级。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/endpoint.dart';
import '../../api/models.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import 'cards.dart';
import 'registry.dart';

class OverviewPage extends ConsumerWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final st = ref.watch(snapshotProvider);
    final router = ref.watch(activeRouterProvider);
    final snap = st.data;
    final wanDown = snap != null && snap.wan['up'] != true;
    final stopped =
        snap?.serviceEntries
            .where((e) => e.$2['running'] != true && e.$2['enabled'] != false)
            .map(
              (e) => (e.$2['title'] as String?)?.isNotEmpty == true
                  ? e.$2['title'] as String
                  : e.$1,
            )
            .take(3)
            .toList() ??
        const <String>[];

    final banners = <Widget>[];
    switch (st.kind) {
      case SnapKind.needRepair:
        banners.add(
          InfoBanner(
            title: l10n.bannerNeedRepair,
            body: l10n.bannerNeedRepairBody,
            kind: DotKind.err,
          ),
        );
      case SnapKind.unavailable:
        banners.add(
          InfoBanner(
            title: st.errorCode == 'data_unavailable'
                ? l10n.bannerCollectorDown
                : l10n.bannerConnectionLost,
            body: st.errorCode == 'data_unavailable'
                ? l10n.bannerCollectorDownBody
                : l10n.bannerConnectionLostBody,
          ),
        );
      case SnapKind.degraded:
        banners.add(
          InfoBanner(
            title: l10n.bannerConnectionLost,
            body: l10n.bannerConnectionLostBody,
          ),
        );
      case SnapKind.ok:
      case SnapKind.loading:
        break;
    }

    return Scaffold(
      appBar: QzAppBar(
        titleText: l10n.navOverview,
        actions: [
          QzHeaderAction(
            label: l10n.switchDevice,
            onTap: () => _showSwitchDeviceSheet(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: QzRefresh(
          onRefresh: () => ref.read(snapshotProvider.notifier).refreshNow(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ...banners,
              // 快照正常但上行断开：Dashboard 的「needs attention」在 App 的落点。
              if (wanDown && banners.isEmpty)
                InfoBanner(
                  title: l10n.attentionWanOfflineTitle,
                  body: l10n.attentionWanOfflineBody,
                  kind: DotKind.err,
                ),
              if (stopped.isNotEmpty && banners.isEmpty)
                InfoBanner(
                  title: l10n.attentionServiceStoppedTitle,
                  body: l10n.attentionServiceStoppedBody(stopped.join(' · ')),
                  kind: DotKind.warn,
                ),
              HeroCard(
                snapshot: snap,
                fallbackName: router?.name ?? '',
                stale: st.kind == SnapKind.degraded,
                remote:
                    ref.watch(endpointProvider)?.kind == EndpointKind.remote,
              ),
              if (st.kind == SnapKind.needRepair)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: QzButton(
                    label: l10n.rePair,
                    onPressed: () => context.push('/devices'),
                    expand: true,
                  ),
                ),
              if (snap != null) ...buildOverviewCards(context, snap),
              if (snap == null && st.kind == SnapKind.loading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: QzSpinner(size: 22)),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// 概览右上「切换设备」：已配对设备列表 + 管理全部设备。
Future<void> _showSwitchDeviceSheet(BuildContext context, WidgetRef ref) async {
  final l10n = AppL10n.of(context);
  final list = ref.read(registryProvider).list();
  final active = ref.read(activeRouterProvider);
  final others = list.where((r) => r.id != active?.id).toList(growable: false);

  String subtitle(PairedRouter r) {
    final where = r.remoteOnly
        ? '${l10n.devicesRemote} · ${r.remoteHost ?? r.host}'
        : (r.hasRemote ? '${r.host} · ${l10n.devicesRemote}' : r.host);
    return [r.model, where].where((s) => s.isNotEmpty).join(' · ');
  }

  await showQzSheet<void>(
    context,
    builder: (ctx) {
      final t = QuartzTokens.of(ctx);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.switchDevice,
            textAlign: TextAlign.center,
            style: QuartzType.heroTitle.copyWith(color: t.text),
          ),
          const SizedBox(height: 12),
          if (active != null) ...[
            QzSectionLabel(l10n.currentDevice),
            QzListGroup(
              margin: const EdgeInsets.only(bottom: 10),
              children: [
                QzListRow(
                  first: true,
                  title: active.name,
                  subtitle: subtitle(active),
                  showChevron: false,
                  trailing: QzChip(
                    l10n.currentDevice,
                    kind: QzChipKind.generic,
                  ),
                ),
              ],
            ),
          ],
          if (others.isNotEmpty) ...[
            QzSectionLabel(l10n.otherDevices),
            QzListGroup(
              margin: const EdgeInsets.only(bottom: 10),
              children: [
                for (final (i, r) in others.indexed)
                  QzListRow(
                    first: i == 0,
                    title: r.name,
                    subtitle: subtitle(r),
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      await ref
                          .read(activeRouterProvider.notifier)
                          .select(r.id);
                      if (context.mounted) context.go('/overview');
                    },
                  ),
              ],
            ),
          ] else if (active == null)
            QzEmpty(l10n.deviceNoPaired),
          QzButton(
            label: l10n.manageAllDevices,
            kind: QzButtonKind.ghost,
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push('/devices');
            },
          ),
          const SizedBox(height: 6),
          QzButton(
            label: l10n.close,
            kind: QzButtonKind.plain,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      );
    },
  );
}
