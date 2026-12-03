import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/app.dart';
import 'package:quartzwrt_app/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ControllableSnapshots extends SnapshotController {
  _ControllableSnapshots(this.initial);
  SnapshotState initial;

  @override
  SnapshotState build() => initial;

  void setSnapshot(SnapshotState s) {
    initial = s;
    state = s;
  }

  @override
  Future<void> refreshNow() async {}
}

Map<String, dynamic> _base() => {
  'v': 1,
  'ts': 1760000000,
  'interval': 2,
  'collect_ms': 10,
  'host': {'hostname': 'quartzwrt', 'model': 'NLnet XiGuaPi V3'},
  'system': {
    'load': [0.1, 0.1, 0.1],
    'cpu_pct': 1.0,
    'mem': {'total': 1000, 'used': 100, 'pct': 10.0},
    'rootfs': {'total': 1000, 'used': 100, 'pct': 10.0},
    'temp_c': 30.0,
  },
  'net': {
    'wan': {
      'up': true,
      'ifname': 'wwan0',
      'proto': 'dhcp',
      'ipv4': '10.9.1.2',
      'rx_bps': 1000,
      'tx_bps': 500,
    },
    'series': {
      'step': 2,
      'rx': [1, 2, 3],
      'tx': [1, 2, 3],
    },
  },
  'clients': {
    'total': 1,
    'items': [
      {'mac': 'aa:bb:cc:dd:ee:ff', 'ip': '192.168.1.2', 'host': 'x'},
    ],
  },
  'services': <String, dynamic>{},
  'errors': <String>[],
};

Map<String, dynamic> _withCellular() => {
  ..._base(),
  'cellular': {'available': true, 'shown': true, 'modems': <dynamic>[]},
};

void main() {
  testWidgets('4→5 tab: snapshot gains cellular without shell error', (
    tester,
  ) async {
    final router = PairedRouter(
      id: 'r1',
      name: 'quartzwrt',
      model: 'NLnet XiGuaPi V3',
      host: '192.168.1.1',
      port: 443,
      fingerprint: 'a' * 64,
      deviceId: 'r1',
      addedAt: 1760000000,
    );
    SharedPreferences.setMockInitialValues({
      'qz.routers': jsonEncode([router.toJson()]),
      'qz.active': 'r1',
    });
    final prefs = await SharedPreferences.getInstance();

    final start = SnapshotState(
      kind: SnapKind.ok,
      data: Snapshot.parse(_base()),
      lastOkAt: DateTime.now(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          snapshotProvider.overrideWith(() => _ControllableSnapshots(start)),
        ],
        child: const QuartzApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuartzApp)),
    );
    // 深链到隐藏的蜂窝 branch：当前 branch 3、tab 只有 4 个。
    container.read(routerProvider).go('/cellular');
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    final notifier =
        container.read(snapshotProvider.notifier) as _ControllableSnapshots;
    notifier.setSnapshot(
      SnapshotState(
        kind: SnapKind.ok,
        data: Snapshot.parse(_withCellular()),
        lastOkAt: DateTime.now(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('Cellular'), findsWidgets);
  });
}
