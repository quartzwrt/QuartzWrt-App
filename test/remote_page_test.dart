// W6.5：远程识别徽标（HeroCard）与远程引导页（RemotePage）。
import 'package:flutter/material.dart' hide SnapshotController;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/api/tailscale.dart';
import 'package:quartzwrt_app/features/overview/cards.dart';
import 'package:quartzwrt_app/widgets/quartz.dart';
import 'package:quartzwrt_app/features/settings/remote_page.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';
import 'package:quartzwrt_app/state/app_state.dart';
import 'package:quartzwrt_app/state/tailnet_state.dart';
import 'package:quartzwrt_app/storage/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTailscale implements TailscaleControl {
  _FakeTailscale(
    this.statusValue, {
    this.checks = const [],
    this.loginResult = const TailscaleLogin(
      url: '',
      state: 'Running',
      already: true,
    ),
    this.onLogout,
    this.onConfigSet,
  });

  TailscaleStatus statusValue;
  List<TailscaleCheckItem> checks;
  TailscaleLogin loginResult;
  void Function()? onLogout;
  void Function(Map<String, dynamic> data)? onConfigSet;
  var applyCalls = 0;
  var logoutCalls = 0;
  var configSets = <Map<String, dynamic>>[];

  @override
  Future<TailscaleStatus> status() async => statusValue;

  @override
  Future<List<TailscaleCheckItem>> selfCheck() async => checks;

  @override
  Future<TailscaleLogin> login() async => loginResult;

  @override
  Future<void> logout() async {
    logoutCalls++;
    onLogout?.call();
  }

  @override
  Future<void> apply() async => applyCalls++;

  @override
  Future<void> configSet(Map<String, dynamic> data) async {
    configSets.add(data);
    onConfigSet?.call(data);
  }
}

TailscaleStatus _ts({
  bool enabled = true,
  String backend = 'Running',
  String ip = '100.64.0.5',
}) => TailscaleStatus(
  installed: true,
  running: enabled && backend != 'Stopped' && backend != 'NeedsLogin',
  enabled: enabled,
  backendState: backend,
  ip4: ip,
  ip6: '',
  dnsName: 'quartzwrt.tailff6386.ts.net',
  hostname: 'quartzwrt',
  tailnetName: 'nrxboat@outlook.com',
  version: '1.104.1-1 (OpenWrt)',
  peersOnline: 3,
  peers: const [],
  exitNodes: const [],
  subnetRoutes: const [],
  authUrl: '',
  health: const [],
);

class _FixedSnap extends SnapshotController {
  _FixedSnap(this.fixed);

  final SnapshotState fixed;

  @override
  SnapshotState build() => fixed;
}

PairedRouter _router({String? remoteHost}) => PairedRouter(
  id: 'dev1',
  name: 'quartzwrt-vm',
  model: 'QEMU x86_64',
  host: '10.0.2.2',
  port: 8443,
  fingerprint:
      '9d79d120'
          'ab' *
      28,
  deviceId: 'dev1',
  addedAt: 1,
  remoteHost: remoteHost,
  remotePort: remoteHost == null ? null : 443,
);

Widget _host(
  Widget child, {
  required SharedPreferences prefs,
  SnapshotState? snap,
  TailscaleControl? tailscale,
  RemoteProbe? probe,
}) => ProviderScope(
  overrides: [
    prefsProvider.overrideWithValue(prefs),
    if (snap != null) snapshotProvider.overrideWith(() => _FixedSnap(snap)),
    if (tailscale != null) tailscaleApiProvider.overrideWithValue(tailscale),
    if (probe != null) remoteProbeProvider.overrideWithValue(probe),
    tailnetEngineProvider.overrideWithValue(null),
    tailnetDirProvider.overrideWithValue(() async => '/tmp/qt-test-tailnet'),
    tailnetInterfacesProvider.overrideWithValue(
      () async => '[{"name":"wlan0","index":2,"addrs":["192.168.1.5"]}]',
    ),
  ],
  child: MaterialApp(
    locale: const Locale('zh'),
    localizationsDelegates: const [
      AppL10n.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppL10n.supportedLocales,
    home: child,
  ),
);

Snapshot _snapWithTailscale() => Snapshot({
  'v': 1,
  'services': {
    'tailscale': {'running': true, 'ip': '100.118.170.8'},
  },
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('hero badge: LAN vs remote', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: const [
          AppL10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppL10n.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              HeroCard(snapshot: null, fallbackName: 'r'),
              HeroCard(snapshot: null, fallbackName: 'r', remote: true),
            ],
          ),
        ),
      ),
    );
    expect(find.text('r'), findsNWidgets(2));
    expect(find.text('WAN'), findsNWidgets(2));
    expect(
      find.byWidgetPredicate((w) => w is QzIcon && w.name == QzIcons.cloud),
      findsOneWidget,
    ); // 仅远程带云标
  });

  testWidgets('remote page shows real tailscale status from snapshot', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
      ),
    );
    await tester.pump();

    expect(find.text('路由器端 · Tailscale'), findsOneWidget);
    expect(find.text('运行中'), findsWidgets);
    expect(find.text('100.118.170.8'), findsOneWidget);
    expect(find.text('使用此地址添加远程连接'), findsOneWidget);
    expect(
      find.text('未设置——在家经局域网直连；外出后在本页添加 tailnet 地址即可远程管理。'),
      findsOneWidget,
    );
  });

  testWidgets('remote page: not detected + guide when tailscale absent', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(
          kind: SnapKind.ok,
          data: Snapshot({'v': 1, 'services': {}}),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('未安装'), findsOneWidget);
    expect(find.textContaining('未检测到 Tailscale'), findsOneWidget);
    expect(find.text('使用此地址添加远程连接'), findsNothing);
  });

  testWidgets('tap use-this-address opens sheet prefilled with tailnet IP', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('使用此地址添加远程连接'));
    await tester.pumpAndSettle();

    expect(find.text('100.118.170.8'), findsWidgets); // 页内 + 表单预填
    expect(find.text('测试并保存'), findsOneWidget);
  });

  testWidgets('remote management links to device selector, no embedded card', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
      ),
    );
    await tester.pump();

    expect(find.text('远程设备列表与内嵌直连已移至设备选择页。'), findsOneWidget);
    expect(find.text('打开设备选择页'), findsOneWidget);
    expect(find.text('内嵌直连（实验）'), findsNothing);
  });

  testWidgets('remote page shows live router Tailscale status and actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');
    final fake = _FakeTailscale(
      _ts(),
      checks: const [
        TailscaleCheckItem(
          id: 'daemon',
          ok: true,
          level: 'ok',
          detail: 'tailscaled running',
        ),
      ],
    );

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
        tailscale: fake,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('路由器 Tailscale'), findsOneWidget);
    expect(find.text('100.64.0.5'), findsOneWidget);
    expect(find.text('退出登录'), findsOneWidget);
    expect(find.textContaining('daemon · tailscaled running'), findsOneWidget);
  });

  testWidgets('needsLogin shows generated URL and browser action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');
    final fake = _FakeTailscale(
      _ts(backend: 'NeedsLogin'),
      loginResult: const TailscaleLogin(
        url: 'https://login.tailscale.com/a/test',
        state: 'NeedsLogin',
        already: false,
      ),
    );

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
        tailscale: fake,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('登录 Tailscale'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('https://login.tailscale.com/a/test'), findsOneWidget);
    expect(find.text('在浏览器打开'), findsOneWidget);
    expect(find.text('复制链接'), findsOneWidget);

    // dispose polling timer
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('logout timeout still refreshes to NeedsLogin', (tester) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');
    late _FakeTailscale fake;
    fake = _FakeTailscale(
      _ts(),
      onLogout: () {
        fake.statusValue = _ts(backend: 'NeedsLogin');
        throw const TailscaleException('timeout', 'logout timeout');
      },
    );

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
        tailscale: fake,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.widgetWithText(QzButton, '退出登录').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(QzButton).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(fake.logoutCalls, 1);
    expect(find.text('NeedsLogin'), findsWidgets);
    expect(find.text('登录 Tailscale'), findsOneWidget);
  });

  testWidgets('enable polls until Running and applies glue again', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');
    late _FakeTailscale fake;
    fake = _FakeTailscale(
      _ts(enabled: false, backend: 'Stopped'),
      onConfigSet: (_) {
        fake.statusValue = _ts(backend: 'NoState');
      },
    );

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
        tailscale: fake,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('启用 Tailscale'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(fake.configSets, [
      {'enabled': 1},
    ]);
    expect(fake.applyCalls, 1);

    // daemon 起来后，轮询到 Running 应再 apply 一次并显示运行中。
    fake.statusValue = _ts();
    await tester.pump(const Duration(seconds: 3));
    for (var i = 0; i < 20 && fake.applyCalls < 2; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(fake.applyCalls, 2);
    expect(find.text('运行中'), findsWidgets);
  });

  testWidgets('disable action stops router Tailscale after confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');
    late _FakeTailscale fake;
    fake = _FakeTailscale(
      _ts(),
      onConfigSet: (data) {
        if (data['enabled'] == 0) {
          fake.statusValue = _ts(enabled: false, backend: 'Stopped');
        }
      },
    );

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
        tailscale: fake,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.widgetWithText(QzButton, '停用 Tailscale').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(QzButton).last);
    await tester.pump();
    for (
      var i = 0;
      i < 30 && find.text('启用 Tailscale').evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(fake.configSets, [
      {'enabled': 0},
    ]);
    expect(find.text('启用 Tailscale'), findsOneWidget);
  });

  testWidgets('disabled router Tailscale offers enable action', (tester) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router());
    await reg.setActive('dev1');
    final fake = _FakeTailscale(_ts(enabled: false, backend: 'Stopped'));

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
        tailscale: fake,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('启用 Tailscale'), findsOneWidget);
    await tester.tap(find.text('启用 Tailscale'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(fake.configSets, [
      {'enabled': 1},
    ]);
    expect(fake.applyCalls, 1);
  });

  testWidgets(
    'remote page shows saved remote address with in-use badge when active',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final reg = RouterRegistry(prefs);
      await reg.upsert(_router(remoteHost: '100.118.170.8'));
      await reg.setActive('dev1');

      await tester.pumpWidget(
        _host(
          const RemotePage(),
          prefs: prefs,
          snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
        ),
      );
      await tester.pump();

      expect(find.text('100.118.170.8:443'), findsOneWidget);
      expect(find.text('移除'), findsOneWidget);
    },
  );

  testWidgets('remote readiness checklist and end-to-end probe', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 5600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final reg = RouterRegistry(prefs);
    await reg.upsert(_router(remoteHost: '100.118.170.8'));
    await reg.setActive('dev1');
    final fake = _FakeTailscale(_ts());
    String? probedHost;
    int? probedPort;
    String? probedProxy;
    Future<RouterInfo> probe(
      PairedRouter router, {
      required String host,
      required int port,
      String? proxyAddr,
    }) async {
      probedHost = host;
      probedPort = port;
      probedProxy = proxyAddr;
      return const RouterInfo(
        name: 'quartzwrt',
        model: 'NL68K',
        release: 'QuartzWrt 0.2.7',
        kernel: '6.12',
      );
    }

    await tester.pumpWidget(
      _host(
        const RemotePage(),
        prefs: prefs,
        snap: SnapshotState(kind: SnapKind.ok, data: _snapWithTailscale()),
        tailscale: fake,
        probe: probe,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('远程就绪检查'), findsOneWidget);
    expect(find.text('路由器已安装 Tailscale'), findsOneWidget);
    expect(find.text('路由器已启用 Tailscale'), findsOneWidget);
    expect(find.text('路由器已登录 tailnet'), findsOneWidget);
    expect(find.text('手机已接入同一 tailnet'), findsOneWidget);
    expect(find.text('已完成'), findsNWidgets(3));
    expect(find.text('待完成'), findsNothing);
    expect(find.text('打开设备选择页'), findsWidgets);
    await tester.tap(find.text('测试远程连接'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(probedHost, '100.118.170.8');
    expect(probedPort, 443);
    expect(probedProxy, isNull);
    expect(find.textContaining('远程连接正常'), findsOneWidget);
    expect(find.textContaining('直连'), findsWidgets);
    expect(find.textContaining('离开家庭 Wi-Fi'), findsOneWidget);
  });
}
