// 概览 Attention：快照正常但 WAN 断开时给顶部结论。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/core/theme.dart';
import 'package:quartzwrt_app/features/overview/overview_page.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';
import 'package:quartzwrt_app/state/app_state.dart' as st;

class _Snapshot extends st.SnapshotController {
  _Snapshot(this.up, {this.services = const {}});
  final bool up;
  final Map<String, dynamic> services;

  @override
  st.SnapshotState build() => st.SnapshotState(
    kind: st.SnapKind.ok,
    data: Snapshot({
      'v': 1,
      'ts': 1760000000,
      'host': {'hostname': 'quartzwrt', 'model': 'NLnet XiGuaPi V3'},
      'net': {
        'wan': {'up': up, 'ifname': 'wwan0', 'proto': 'dhcp'},
        'series': {
          'step': 2,
          'rx': [1],
          'tx': [1],
        },
      },
      'clients': {'total': 1, 'items': []},
      'services': services,
      'errors': <String>[],
    }),
  );
}

class _Router extends st.ActiveRouterNotifier {
  @override
  PairedRouter? build() => PairedRouter(
    id: 'r1',
    name: 'quartzwrt',
    model: 'NLNet XiGuaPi V3',
    host: '192.168.1.1',
    port: 443,
    fingerprint: 'a' * 64,
    deviceId: 'r1',
    addedAt: 1760000000,
  );
}

Widget _app(bool up, {Map<String, dynamic> services = const {}}) =>
    ProviderScope(
      overrides: [
        st.snapshotProvider.overrideWith(
          () => _Snapshot(up, services: services),
        ),
        st.activeRouterProvider.overrideWith(_Router.new),
      ],
      child: MaterialApp(
        theme: buildQuartzTheme(Brightness.light),
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: const OverviewPage(),
      ),
    );

void main() {
  testWidgets('WAN down shows attention banner', (tester) async {
    await tester.pumpWidget(_app(false));
    await tester.pump();
    expect(find.text('WAN is offline'), findsOneWidget);
  });

  testWidgets('WAN up has no WAN attention banner', (tester) async {
    await tester.pumpWidget(_app(true));
    await tester.pump();
    expect(find.text('WAN is offline'), findsNothing);
  });

  testWidgets('stopped service shows attention banner', (tester) async {
    await tester.pumpWidget(
      _app(
        true,
        services: {
          'openclash': {'title': 'OpenClash', 'running': false},
        },
      ),
    );
    await tester.pump();
    expect(find.text('Service stopped'), findsOneWidget);
    expect(find.textContaining('OpenClash'), findsWidgets);
  });

  testWidgets('manually disabled service does not show attention banner', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        true,
        services: {
          'openclash': {
            'title': 'OpenClash',
            'running': false,
            'enabled': false,
          },
        },
      ),
    );
    await tester.pump();
    expect(find.text('Service stopped'), findsNothing);
    // 服务卡在概览下方，滚动到可见再断言「已停用」灰点文案。
    await tester.scrollUntilVisible(find.text('Disabled'), 300);
    expect(find.text('Disabled'), findsOneWidget);
  });
}
