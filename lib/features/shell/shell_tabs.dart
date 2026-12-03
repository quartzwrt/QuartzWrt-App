// 外壳 tab 映射：**固定 5 个 branch**，蜂窝只条件隐藏按钮，不删 branch。
//
// 纯函数便于单测：有/无蜂窝两种 tab 数量、branch → tab 下标的映射。
import '../../widgets/quartz/quartz_tab_bar.dart';

class ShellTab {
  const ShellTab({
    required this.branch,
    required this.icon,
    required this.label,
  });

  final int branch;
  final String icon;
  final String label;
}

List<ShellTab> shellTabs({
  required bool cellularVisible,
  required String overviewLabel,
  required String routerLabel,
  required String appsLabel,
  required String cellularLabel,
  required String settingsLabel,
}) => [
  ShellTab(branch: 0, icon: QzNavIcons.overview, label: overviewLabel),
  ShellTab(branch: 1, icon: QzNavIcons.router, label: routerLabel),
  ShellTab(branch: 2, icon: QzNavIcons.apps, label: appsLabel),
  if (cellularVisible)
    ShellTab(branch: 3, icon: QzNavIcons.cellular, label: cellularLabel),
  ShellTab(branch: 4, icon: QzNavIcons.settings, label: settingsLabel),
];

/// branch 在当前 tab 列表中的下标；未显示（如蜂窝隐藏）返回 -1。
int tabIndexForBranch(List<ShellTab> tabs, int branch) =>
    tabs.indexWhere((t) => t.branch == branch);
