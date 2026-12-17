// 蜂窝内部页签（IA v3）：概览 / 连接 / SIM 与短信 / 系统。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/core/theme.dart';
import 'package:quartzwrt_app/features/cellular/cellular_page.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';
import 'package:quartzwrt_app/state/app_state.dart' as st;
import 'package:shared_preferences/shared_preferences.dart';

class _Snapshot extends st.SnapshotController {
  @override
  st.SnapshotState build() => st.SnapshotState(
    kind: st.SnapKind.ok,
    data: Snapshot({
      'v': 1,
      'ts': 1760000000,
      'cellular': {
        'available': true,
        'modems': [
          {
            'id': '8_1',
            'model': 'FM150-AE',
            'vendor': 'fibocom wireless inc.',
            'registered': true,
            'network_mode': '5G SA',
            'operator': '46001',
            'connect_status': 'Yes',
            'signal': {'rsrp': -90, 'rsrq': -11, 'sinr': 22},
            'cell_info': {
              'mcc': '460',
              'mnc': '01',
              'tac': '7914240',
              'pci': '159',
              'band': '78',
              'duplex': 'TDD',
            },
            'serving_cells': [
              {
                'role': 'pcc',
                'rat': 'NR',
                'band': 'NR n78',
                'channel': '627264',
                'pci': '159',
              },
            ],
            'dial': {'running': true, 'ipv4': '10.9.1.2', 'rx_bps': 1000},
            'traffic': {'available': true, 'rx_bytes': 1000, 'tx_bytes': 500},
            'sim': {'status': 'ready', 'slot': '0', 'switchable': true},
            'settings': {'usb_mode': 'qmi', 'prefer': '4G+5G'},
          },
        ],
      },
    }),
  );
}

Widget _app(SharedPreferences prefs) => ProviderScope(
  overrides: [
    st.snapshotProvider.overrideWith(_Snapshot.new),
    st.prefsProvider.overrideWithValue(prefs),
  ],
  child: MaterialApp(
    theme: buildQuartzTheme(Brightness.light),
    localizationsDelegates: AppL10n.localizationsDelegates,
    supportedLocales: AppL10n.supportedLocales,
    home: const CellularPage(),
  ),
);

void main() {
  testWidgets('cellular tabs switch content', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_app(prefs));
    await tester.pump();

    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Connection'), findsOneWidget);
    expect(find.text('SIM & SMS'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Signal'), findsOneWidget);
    expect(find.text('Data usage'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Dial-up'), findsOneWidget);

    await tester.tap(find.text('Connection'));
    await tester.pumpAndSettle();
    expect(find.text('Radio'), findsOneWidget);
    expect(find.text('MCC / MNC'), findsOneWidget);

    await tester.tap(find.text('SIM & SMS'));
    await tester.pumpAndSettle();
    expect(find.text('SIM slot'), findsOneWidget);
    expect(find.text('SMS'), findsWidgets);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(find.text('Hardware'), findsOneWidget);
    expect(find.text('AT debug'), findsWidgets);
  });
}
