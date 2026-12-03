// 组件级 golden（P1 门禁）：固定 390 宽 + Linux 测试环境，不做整页 golden。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/core/theme.dart';
import 'package:quartzwrt_app/widgets/quartz.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(390, 320);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildQuartzTheme(brightness),
      home: Scaffold(
        body: Center(
          child: RepaintBoundary(
            key: const ValueKey('golden'),
            child: SizedBox(width: 358, child: child),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _expect(WidgetTester tester, String name) async {
  await expectLater(
    find.byKey(const ValueKey('golden')),
    matchesGoldenFile('goldens/$name.png'),
  );
}

void main() {
  testWidgets('QzCard + KvRow light', (tester) async {
    await _pump(
      tester,
      QuartzCard(
        title: 'System',
        trailing: const Text('linux 6.12'),
        child: Column(
          children: [
            KvRow('Uptime', '1d 8:37', first: true),
            KvRow('Load', '0.39 / 0.45 / 0.52'),
            KvRow('Memory', '276 MB / 3.84 GB'),
          ],
        ),
      ),
    );
    await _expect(tester, 'qz_card_light');
  });

  testWidgets('QzCard + KvRow dark', (tester) async {
    await _pump(
      tester,
      QuartzCard(
        title: 'System',
        trailing: const Text('linux 6.12'),
        child: Column(
          children: [
            KvRow('Uptime', '1d 8:37', first: true),
            KvRow('Load', '0.39 / 0.45 / 0.52'),
          ],
        ),
      ),
      brightness: Brightness.dark,
    );
    await _expect(tester, 'qz_card_dark');
  });

  testWidgets('QzListRow group', (tester) async {
    await _pump(
      tester,
      QzListGroup(
        children: [
          QzListRow(
            first: true,
            icon: QzIcons.clients,
            title: 'Clients',
            subtitle: '2 online · 3 active',
            chip: 'Native',
            chipKind: QzChipKind.native,
            onTap: () {},
          ),
          QzListRow(
            icon: QzIcons.interfaces,
            title: 'Interfaces',
            subtitle: 'Manage LAN/WAN interfaces and protocols',
            onTap: () {},
          ),
        ],
      ),
    );
    await _expect(tester, 'qz_list_group_light');
  });

  testWidgets('QzTabBar', (tester) async {
    await _pump(
      tester,
      QzTabBar(
        items: const [
          QzTabItem(icon: QzNavIcons.overview, label: 'Overview'),
          QzTabItem(icon: QzNavIcons.router, label: 'Router'),
          QzTabItem(icon: QzNavIcons.apps, label: 'Apps'),
          QzTabItem(icon: QzNavIcons.cellular, label: 'Cellular'),
          QzTabItem(icon: QzNavIcons.settings, label: 'Settings'),
        ],
        index: 1,
        onTap: (_) {},
      ),
    );
    await _expect(tester, 'qz_tab_bar_light');
  });
}
