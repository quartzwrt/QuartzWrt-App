// 设置页 IA v3：路由器系统入口已从路由器 tab 迁入设置。
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/device.dart';
import 'package:quartzwrt_app/api/github.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/features/settings/settings_page.dart';
import 'package:quartzwrt_app/features/update/update_service.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';
import 'package:quartzwrt_app/state/app_state.dart' as st;
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSnapshot extends st.SnapshotController {
  @override
  st.SnapshotState build() => st.SnapshotState(
    kind: st.SnapKind.ok,
    data: Snapshot({
      'host': {'hostname': 'router'},
      'clients': {'total': 1, 'items': []},
    }),
  );
}

class _Router extends st.ActiveRouterNotifier {
  @override
  PairedRouter? build() => PairedRouter(
    id: 'r1',
    name: 'quartzwrt',
    model: 'NLnet XiGuaPi V3',
    host: '192.168.1.1',
    port: 443,
    fingerprint: 'a' * 64,
    deviceId: 'r1',
    addedAt: 1760000000,
  );
}

class _FakeUpdateController extends AppUpdateController {
  @override
  Future<AppUpdateCheck> build() async {
    return AppUpdateCheck(
      currentVersion: '0.10.0',
      currentBuild: '25',
      fetch: ReleaseFetch(
        release: GithubRelease.fromJson({
          'tag_name': 'v0.10.0',
          'name': 'QuartzWrt App v0.10.0',
          'published_at': '2026-12-05T00:00:00Z',
          'html_url': 'https://github.com/quartzwrt/QuartzWrt-App/releases',
          'assets': [],
        }),
        stale: false,
      ),
      comparison: 0,
    );
  }
}

void main() {
  testWidgets('settings hosts router-system entries', (tester) async {
    final router = _Router().build()!;
    SharedPreferences.setMockInitialValues({
      'qz.routers': jsonEncode([router.toJson()]),
      'qz.active': 'r1',
    });
    final prefs = await SharedPreferences.getInstance();

    tester.platformDispatcher.localesTestValue = const [Locale('zh')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          st.prefsProvider.overrideWithValue(prefs),
          st.snapshotProvider.overrideWith(_FakeSnapshot.new),
          st.activeRouterProvider.overrideWith(_Router.new),
          deviceCapsProvider.overrideWith((ref) async => null),
          appUpdateControllerProvider.overrideWith(_FakeUpdateController.new),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('设置'), findsWidgets);
    expect(find.text('路由器系统'), findsOneWidget);
    expect(find.text('系统'), findsOneWidget);
    expect(find.text('管理权'), findsOneWidget);
    expect(find.text('启动项'), findsOneWidget);
    expect(find.text('挂载点'), findsOneWidget);
    expect(find.text('计划任务'), findsOneWidget);
    expect(find.text('LED 配置'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('维护'), findsOneWidget);
    expect(find.text('重启路由器'), findsOneWidget);
    expect(find.text('重启服务…'), findsOneWidget);
    expect(find.text('移除'), findsOneWidget);
    expect(find.text('设备控制'), findsNothing);
  });
  testWidgets('settings shows device entry when caps supported', (
    tester,
  ) async {
    final router = _Router().build()!;
    SharedPreferences.setMockInitialValues({
      'qz.routers': jsonEncode([router.toJson()]),
      'qz.active': 'r1',
    });
    final prefs = await SharedPreferences.getInstance();

    tester.platformDispatcher.localesTestValue = const [Locale('zh')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          st.prefsProvider.overrideWithValue(prefs),
          st.snapshotProvider.overrideWith(_FakeSnapshot.new),
          st.activeRouterProvider.overrideWith(_Router.new),
          deviceCapsProvider.overrideWith(
            (ref) async => const DeviceCaps(
              screen: DeviceCap(supported: true),
              fan: DeviceCap(supported: true),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('设备'), findsOneWidget);
    expect(find.text('设备状态'), findsOneWidget);
  });
}
