// 路由器 tab（IA v3）：只保留网络/安全域；系统类配置已迁入「设置」。
//
// 顶栏右侧显示路由器名；行 = 中性图标块 + 标题/副标题 + chevron。
// 「上网设备」是高频入口，放在网络组首位。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import 'network_overview.dart';

class _Entry {
  const _Entry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final String icon;
  final String title;
  final String subtitle;
  final String route;
}

class RouterPage extends ConsumerWidget {
  const RouterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final st = ref.watch(snapshotProvider);
    final snap = st.data;
    final router = ref.watch(activeRouterProvider);
    final host = snap?.host ?? const <String, dynamic>{};
    final hostname = (host['hostname'] as String?)?.trim() ?? '';
    final title = (router?.name ?? hostname).trim();

    final clientsOnline = snap?.clientsOnline ?? 0;
    final clientsActive = snap?.clientsActive ?? 0;
    final network = <_Entry>[
      _Entry(
        icon: QzIcons.clients,
        title: l10n.clientsCardTitle,
        subtitle: clientsActive > 0
            ? l10n.clientsOnlineActive(clientsOnline, clientsActive)
            : l10n.routerEntryClientsSub(clientsOnline),
        route: '/router/clients',
      ),
      _Entry(
        icon: QzIcons.interfaces,
        title: l10n.routerEntryInterfaces,
        subtitle: l10n.routerEntryInterfacesSub,
        route: '/router/interfaces',
      ),
      _Entry(
        icon: QzIcons.wifi,
        title: l10n.routerEntryWireless,
        subtitle: l10n.routerEntryWirelessSub,
        route: '/router/wireless',
      ),
      _Entry(
        icon: QzIcons.dhcp,
        title: l10n.routerEntryDhcp,
        subtitle: l10n.routerEntryDhcpSub,
        route: '/router/dhcp',
      ),
      _Entry(
        icon: QzIcons.route,
        title: l10n.routerEntryRoutes,
        subtitle: l10n.routerEntryRoutesSub,
        route: '/router/routes',
      ),
    ];
    final security = <_Entry>[
      _Entry(
        icon: QzIcons.firewall,
        title: l10n.routerEntryFirewall,
        subtitle: l10n.routerEntryFirewallSub,
        route: '/router/firewall',
      ),
    ];
    final tools = <_Entry>[
      _Entry(
        icon: QzIcons.networkConfig,
        title: l10n.networkDiagnostics,
        subtitle: l10n.diagnosticsHostHint,
        route: '/router/diagnostics',
      ),
      _Entry(
        icon: QzIcons.signal,
        title: l10n.wanQualityTitle,
        subtitle: l10n.wanQualityBarHint,
        route: '/router/quality',
      ),
    ];

    return Scaffold(
      appBar: QzAppBar(
        titleText: l10n.navRouter,
        trailingText: title.isEmpty ? null : title,
      ),
      body: QzRefresh(
        onRefresh: () => ref.read(snapshotProvider.notifier).refreshNow(),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (st.kind == SnapKind.degraded && snap != null)
              InfoBanner(
                title: l10n.bannerConnectionLost,
                body: l10n.bannerConnectionLostBody,
              ),
            const SizedBox(height: 2),
            if (snap != null)
              NetworkOverviewCard(snapshot: snap, routerName: title),
            QzSectionLabel(l10n.routerGroupNetwork),
            _group(context, network),
            QzSectionLabel(l10n.routerGroupSecurity),
            _group(context, security),
            QzSectionLabel(l10n.routerGroupTools),
            _group(context, tools),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _group(BuildContext context, List<_Entry> entries) {
    return QzListGroup(
      children: [
        for (final (i, e) in entries.indexed)
          QzListRow(
            first: i == 0,
            compact: true,
            icon: e.icon,
            title: e.title,
            subtitle: e.subtitle,
            onTap: () => context.push(e.route),
          ),
      ],
    );
  }
}
