import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/core/theme.dart';
import 'package:quartzwrt_app/widgets/quartz.dart';

void main() {
  testWidgets('QzTabs renders prototype segmented pill tabs', (tester) async {
    var picked = 'apps';
    await tester.pumpWidget(
      MaterialApp(
        theme: buildQuartzTheme(Brightness.dark),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (ctx, setState) => QzTabs<String>(
              values: const ['apps', 'packages', 'more'],
              selected: picked,
              labelOf: (v) => v,
              onChanged: (v) => setState(() => picked = v),
              margin: const EdgeInsets.only(bottom: 10),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(QzSegmented<String>), findsOneWidget);
    final boxes = tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .toList();
    final selected = boxes.where((b) {
      final d = b.decoration;
      return d is BoxDecoration && d.boxShadow?.isNotEmpty == true;
    }).toList();
    expect(selected.length, 1);
    final deco = selected.single.decoration as BoxDecoration;
    expect(deco.borderRadius, BorderRadius.circular(9));
    expect(deco.border, isNotNull);
    expect(deco.boxShadow, isNotNull);

    await tester.tap(find.text('packages'));
    await tester.pumpAndSettle();
    expect(picked, 'packages');
  });
}
