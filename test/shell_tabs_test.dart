import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/shell/shell_tabs.dart';

List<ShellTab> _tabs({required bool cellular}) => shellTabs(
  cellularVisible: cellular,
  overviewLabel: 'O',
  routerLabel: 'R',
  appsLabel: 'A',
  cellularLabel: 'C',
  settingsLabel: 'S',
);

void main() {
  test('有蜂窝：5 个 tab，branch 与下标一一对应', () {
    final tabs = _tabs(cellular: true);
    expect(tabs.map((t) => t.branch), [0, 1, 2, 3, 4]);
    for (var i = 0; i < 5; i++) {
      expect(tabIndexForBranch(tabs, i), i);
    }
    expect(tabIndexForBranch(tabs, 5), -1);
  });

  test('无蜂窝：4 个 tab，设置从 branch 4 映射到下标 3', () {
    final tabs = _tabs(cellular: false);
    expect(tabs.map((t) => t.branch), [0, 1, 2, 4]);
    expect(tabIndexForBranch(tabs, 3), -1);
    expect(tabIndexForBranch(tabs, 4), 3);
    expect(tabs.last.label, 'S');
  });
}
