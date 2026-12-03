// 路由器 tab 首页渲染（分组入口 / 已实现 chip / 在线设备数）。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/features/router/router_page.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';
import 'package:quartzwrt_app/state/app_state.dart' as st;

class _FakeSnapshot extends st.SnapshotController {
  @override
  st.SnapshotState build() => st.SnapshotState(
    kind: st.SnapKind.ok,
    data: Snapshot({
      'host': {
        'hostname': 'router',
        'model': 'FNet3399',
        'release': 'QuartzWrt test',
      },
      'clients': {'total': 2, 'items': []},
    }),
  );
}

class _NoRouter extends st.ActiveRouterNotifier {
  @override
  PairedRouter? build() => null;
}

void main() {
  testWidgets('router page groups entries and marks implemented pages', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('zh')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          st.snapshotProvider.overrideWith(_FakeSnapshot.new),
          st.activeRouterProvider.overrideWith(_NoRouter.new),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const RouterPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('路由器'), findsWidgets);
    expect(find.text('router'), findsWidgets); // 顶栏右侧路由器名（设计稿：不再放身份卡）
    expect(find.text('上网设备'), findsOneWidget); // 高频入口，网络组首位
    expect(find.text('接口'), findsOneWidget);
    expect(find.text('无线'), findsOneWidget);
    expect(find.text('DHCP 与 DNS'), findsOneWidget);
    expect(find.text('静态路由'), findsOneWidget);
    // 拓扑卡把安全组推到首屏之外；列表懒构建，先滚动再断言。
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('防火墙'), findsOneWidget);
    // IA v3：系统类入口迁入设置；不再显示内部能力 chip。
    expect(find.text('启动项'), findsNothing);
    expect(find.text('管理权'), findsNothing);
    expect(find.text('挂载点'), findsNothing);
    expect(find.text('原生'), findsNothing);
    expect(find.text('通用表单'), findsNothing);
  });
}
