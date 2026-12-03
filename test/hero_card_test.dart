// 概览 Hero：蜂窝主上行显示 Uplink · 5G SA；以太网仍显示 WAN。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/core/theme.dart';
import 'package:quartzwrt_app/features/overview/cards.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';

Map<String, dynamic> _json({required String ifname, String mode = ''}) => {
  'v': 1,
  'ts': 1760000000,
  'host': {'hostname': 'quartzwrt', 'uptime': 3600},
  'net': {
    'wan': {'up': true, 'ifname': ifname, 'ipv4': '10.9.1.2'},
  },
  if (mode.isNotEmpty)
    'cellular': {
      'available': true,
      'modems': [
        {'id': '8_1', 'network_mode': mode},
      ],
    },
};

Widget _app(Snapshot snap) => MaterialApp(
  theme: buildQuartzTheme(Brightness.light),
  localizationsDelegates: AppL10n.localizationsDelegates,
  supportedLocales: AppL10n.supportedLocales,
  home: Scaffold(
    body: HeroCard(snapshot: snap, fallbackName: 'router'),
  ),
);

void main() {
  testWidgets('wwan hero labels primary uplink', (tester) async {
    await tester.pumpWidget(
      _app(Snapshot.parse(_json(ifname: 'wwan0', mode: '5G SA'))!),
    );
    await tester.pump();
    expect(find.text('Uplink · 5G SA'), findsOneWidget);
  });

  testWidgets('ethernet hero keeps WAN label', (tester) async {
    await tester.pumpWidget(_app(Snapshot.parse(_json(ifname: 'eth1'))!));
    await tester.pump();
    expect(find.text('WAN'), findsOneWidget);
    expect(find.textContaining('Uplink'), findsNothing);
  });
}
