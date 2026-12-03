// 应用外壳：底部悬浮胶囊 tab（概览 / 路由器 / 应用 / 蜂窝 / 设置）。
//
// 「蜂窝」为条件 tab（IA v2 定案 D10′）：快照显示或该路由器曾确认过
// qmodem+模组（粘性 cellularSeen）时显示。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import 'shell_tabs.dart';

class ShellScaffold extends ConsumerWidget {
  const ShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final snap = ref.watch(snapshotProvider).data;
    final cellularVisible =
        (snap?.cellular?.shown ?? false) || ref.watch(cellularSeenProvider);
    // branch 恒为 5 个；蜂窝只隐藏按钮，不删 branch（索引映射见 shell_tabs）。
    final tabs = shellTabs(
      cellularVisible: cellularVisible,
      overviewLabel: l10n.navOverview,
      routerLabel: l10n.navRouter,
      appsLabel: l10n.navApps,
      cellularLabel: l10n.navCellular,
      settingsLabel: l10n.navSettings,
    );
    final index = tabIndexForBranch(tabs, navigationShell.currentIndex);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: QzTabBar(
        items: [for (final t in tabs) QzTabItem(icon: t.icon, label: t.label)],
        index: index < 0 ? 0 : index,
        onTap: (i) {
          final target = tabs[i].branch;
          navigationShell.goBranch(
            target,
            initialLocation: target == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
