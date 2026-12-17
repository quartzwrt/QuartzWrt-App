import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/firmware.dart';
import 'package:quartzwrt_app/core/theme.dart';
import 'package:quartzwrt_app/features/settings/firmware_page.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';
import 'package:quartzwrt_app/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFirmwareClient implements FirmwareClient {
  _FakeFirmwareClient(this.info, this.ota);
  final FirmwareInfo info;
  final FirmwareOtaStatus ota;
  int otaCalls = 0;

  @override
  Future<FirmwareInfo> status() async => info;

  @override
  Future<FirmwareOtaStatus> otaCheck() async {
    otaCalls++;
    return ota;
  }
}

const _info = FirmwareInfo(
  description: 'QuartzWrt v0.2.7 (ImmortalWrt 25.12)',
  distribution: 'ImmortalWrt',
  release: '25.12-SNAPSHOT',
  revision: 'r0+38284-3682a14dd5e',
  target: 'rockchip/armv8',
  otaUrl: 'https://sources.quartzwrt.org/quartz-feed',
);

Widget _host(FirmwareClient client, SharedPreferences prefs) => ProviderScope(
  overrides: [
    firmwareClientProvider.overrideWithValue(client),
    prefsProvider.overrideWithValue(prefs),
  ],
  child: MaterialApp(
    locale: const Locale('zh'),
    theme: buildQuartzTheme(Brightness.light),
    localizationsDelegates: const [
      ...AppL10n.localizationsDelegates,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppL10n.supportedLocales,
    home: const FirmwarePage(),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('available state shows signed release card', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final client = _FakeFirmwareClient(
      _info,
      const FirmwareOtaStatus(
        state: 'available',
        rc: 10,
        configured: true,
        signatureOk: true,
        localBuildId: 'v0.2.7',
        latestBuildId: 'v0.2.8',
        revision: 'r0+38300-abcdef',
        manifestUrl: 'https://sources.quartzwrt.org/quartz-feed/ota/rockchip/armv8/nlnet_xiguapi-v3.json',
        device: 'nlnet_xiguapi-v3',
        imageName: 'immortalwrt-rockchip-armv8-nlnet_xiguapi-v3-squashfs-sysupgrade.img.gz',
        imageSize: 69318276,
        log: 'OK：清单签名有效',
      ),
    );
    await tester.pumpWidget(_host(client, prefs));
    await tester.pumpAndSettle();
    expect(find.text('固件更新'), findsWidgets);
    expect(find.text('有新固件'), findsOneWidget);
    expect(find.text('v0.2.8'), findsWidgets);
    expect(find.text('签名已验证'), findsOneWidget);
    expect(find.textContaining('66.1 MB'), findsOneWidget);
    expect(find.text('打开路由器更新页'), findsOneWidget);
  });

  testWidgets('current state shows up to date and signature', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final client = _FakeFirmwareClient(
      _info,
      const FirmwareOtaStatus(
        state: 'current',
        rc: 0,
        configured: true,
        signatureOk: true,
        localBuildId: 'v0.2.7',
        latestBuildId: 'v0.2.7',
        revision: 'r0+38284-3682a14dd5e',
      ),
    );
    await tester.pumpWidget(_host(client, prefs));
    await tester.pumpAndSettle();
    expect(find.text('已是最新'), findsOneWidget);
    expect(find.text('签名已验证'), findsOneWidget);
    expect(find.text('打开路由器更新页'), findsOneWidget);
  });

  testWidgets('error state is never shown as up to date', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final client = _FakeFirmwareClient(
      _info,
      FirmwareOtaStatus.failure('签名校验失败'),
    );
    await tester.pumpWidget(_host(client, prefs));
    await tester.pumpAndSettle();
    expect(find.text('检查失败'), findsWidgets);
    expect(find.textContaining('签名校验失败'), findsOneWidget);
    expect(find.text('已是最新'), findsNothing);
  });
}
