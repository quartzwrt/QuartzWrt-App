import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/features/settings/devices_page.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';
import 'package:quartzwrt_app/state/app_state.dart';
import 'package:quartzwrt_app/storage/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

PairedRouter _router() => PairedRouter(
  id: 'dev1',
  name: 'quartzwrt',
  model: 'NL68K',
  host: '192.168.1.1',
  port: 443,
  fingerprint: 'ab' * 32,
  deviceId: 'dev1',
  addedAt: 1760000000000,
  remoteHost: '100.118.170.8',
  remotePort: 443,
);

Future<Widget> _host(SharedPreferences prefs) async => ProviderScope(
  overrides: [
    prefsProvider.overrideWithValue(prefs),
    tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
    tokenManagerProvider.overrideWithValue(null),
  ],
  child: const MaterialApp(
    locale: Locale('zh'),
    localizationsDelegates: AppL10n.localizationsDelegates,
    supportedLocales: AppL10n.supportedLocales,
    home: DevicesPage(),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('local routers can be renamed and forgotten', (tester) async {
    final router = _router();
    SharedPreferences.setMockInitialValues({
      'qz.routers': jsonEncode([router.toJson()]),
      'qz.active': 'dev1',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(await _host(prefs));
    await tester.pump();

    expect(find.text('App 已配对路由器'), findsOneWidget);
    expect(find.text('quartzwrt'), findsOneWidget);
    expect(find.textContaining('100.118.170.8'), findsOneWidget);

    await tester.tap(find.text('管理'));
    await tester.pumpAndSettle();
    expect(find.text('身份与信任'), findsOneWidget);
    expect(find.text('192.168.1.1:443'), findsOneWidget);
    expect(find.text(router.fingerprint), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, '客厅主路由');
    await tester.tap(find.text('保存名称'));
    await tester.pumpAndSettle();
    expect(RouterRegistry(prefs).byId('dev1')!.name, '客厅主路由');
    expect(find.text('客厅主路由'), findsWidgets);

    await tester.tap(find.text('管理'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('忘记此路由器'));
    await tester.pumpAndSettle();
    // 确认 sheet 中再次点击危险确认按钮
    await tester.tap(find.text('忘记此路由器').last);
    await tester.pumpAndSettle();
    expect(RouterRegistry(prefs).list(), isEmpty);
    expect(find.text('还没有已配对设备'), findsOneWidget);
  });
}
