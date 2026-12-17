// 路由器 tab 网络拓扑卡：主上行/客户端/峰值只读快照，不编造 Wi-Fi 数据。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/core/theme.dart';
import 'package:quartzwrt_app/features/router/network_overview.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';

Map<String, dynamic> _json({bool up = true}) => {
  'v': 1,
  'ts': 1760000000,
  'interval': 2,
  'host': {'hostname': 'quartzwrt', 'model': 'NLnet XiGuaPi V3'},
  'net': {
    'wan': {
      'up': up,
      'ifname': 'wwan0',
      'proto': 'dhcp',
      'ipv4': '10.9.234.233',
      'ipv6': '2408:8459:19d0:272e::1',
      'rx_bps': 1000,
      'tx_bps': 500,
    },
    'series': {
      'step': 2,
      'rx': [100, 2000, 300],
      'tx': [50, 500, 900],
    },
  },
  'clients': {'total': 2, 'items': []},
  'bandix': {'available': true, 'online': 3, 'devices': 3},
  'cellular': {
    'available': true,
    'modems': [
      {
        'id': '8_1',
        'model': 'FM150-AE',
        'network_mode': '5G SA',
        'operator': '46001',
        'dial': {'running': true, 'rx_bps': 100, 'tx_bps': 20},
      },
    ],
  },
};

void main() {
  testWidgets('topology shows uplink, clients and peak', (tester) async {
    final snap = Snapshot.parse(_json())!;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildQuartzTheme(Brightness.light),
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: Scaffold(
          body: NetworkOverviewCard(snapshot: snap, routerName: 'quartzwrt'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Network topology'), findsOneWidget);
    expect(find.text('Internet'), findsOneWidget);
    expect(find.text('Primary uplink · 5G SA'), findsOneWidget);
    expect(find.textContaining('5G SA'), findsWidgets);
    expect(find.text('quartzwrt'), findsOneWidget);
    expect(find.text('LAN'), findsOneWidget);
    expect(
      find.text('2 online · 2 active'),
      findsOneWidget,
    ); // bandix 含路由器自身 → 客户端口径 -1
    expect(find.textContaining('Primary uplink'), findsWidgets);
    // current 1000 B/s → 8 Kbps；peak 2000 B/s → 16 Kbps
    expect(find.text('8.0 Kbps'), findsOneWidget);
    expect(find.textContaining('2 min peak'), findsOneWidget);
  });

  testWidgets('WAN down shows no-uplink subtitle', (tester) async {
    final snap = Snapshot.parse(_json(up: false))!;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildQuartzTheme(Brightness.light),
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: Scaffold(
          body: NetworkOverviewCard(snapshot: snap, routerName: 'quartzwrt'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('No uplink'), findsOneWidget);
  });
}
