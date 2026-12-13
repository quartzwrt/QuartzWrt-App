// 设备选择页：远程 tab 的登录后设备列表（假引擎 + 假扫描）。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/app.dart';
import 'package:quartzwrt_app/discovery/mdns.dart';
import 'package:quartzwrt_app/features/devices/devices_page.dart';
import 'package:quartzwrt_app/native/tailnet.dart';
import 'package:quartzwrt_app/remote/tailnet_scan.dart';
import 'package:quartzwrt_app/state/app_state.dart';
import 'package:quartzwrt_app/state/tailnet_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeEngine implements TailnetEngineApi {
  var started = false;

  @override
  bool setInterfaces(String json) => true;

  @override
  bool start(String stateDir, String hostname) {
    started = true;
    return true;
  }

  @override
  void stop() => started = false;

  @override
  String proxyAddr() => started ? '127.0.0.1:4567' : '';

  @override
  String loginUrl() => '';

  @override
  String state() => started ? 'Running' : 'Stopped';

  @override
  String selfIp() => started ? '100.64.0.5' : '';

  @override
  String netInfo() => started
      ? '{"backend_state":"Running","self_ip":"100.64.0.5",'
            '"self_name":"quartz-app","user_login":"demo@example.com",'
            '"tailnet_name":"demo","peers":[{"id":"p1",'
            '"host_name":"QuartzWrt-NL68K","online":true,'
            '"ips":["100.64.0.12"]}]}'
      : '{}';

  @override
  String lastError() => '';

  @override
  String logs() => '';

  @override
  String version() => 'fake';
}

TailnetDevice _device() => TailnetDevice(
  peer: const TailnetPeer(
    id: 'p1',
    hostName: 'QuartzWrt-NL68K',
    dnsName: '',
    os: 'linux',
    userId: 1,
    online: true,
    active: false,
    exitNode: false,
    ips: ['100.64.0.12'],
  ),
  info: const RouterInfo(
    name: 'QuartzWrt-NL68K',
    model: 'NL68K',
    release: 'QuartzWrt 0.2.7',
    kernel: '6.1',
  ),
  fingerprint: 'ab' * 32,
);

Future<void> _pump(WidgetTester tester, _FakeEngine engine) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        discoverProvider.overrideWithValue(
          () async => const <DiscoveredRouter>[],
        ),
        tailnetEngineProvider.overrideWithValue(engine),
        tailnetDirProvider.overrideWithValue(
          () async => '/tmp/qt-devices-test',
        ),
        tailnetInterfacesProvider.overrideWithValue(() async => '[]'),
        tailnetScanProvider.overrideWithValue(
          ({
            required List<TailnetPeer> peers,
            required String proxyAddr,
            required List<PairedRouter> paired,
          }) async => [_device()],
        ),
      ],
      child: const QuartzApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  testWidgets('remote tab lists QuartzWrt devices after enabling', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final engine = _FakeEngine();
    await _pump(tester, engine);

    await tester.tap(find.text('Remote'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Enable embedded connection'), findsOneWidget);

    await tester.tap(find.text('Enable embedded connection'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Tailscale connected'), findsOneWidget);
    expect(find.text('QuartzWrt-NL68K'), findsOneWidget);
    expect(find.text('Pair'), findsOneWidget);
  });
}
