// WP-19 follow-up：Release notes 的 Markdown 渲染冒烟测试。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/update/markdown_notes.dart';

void main() {
  testWidgets('markdown notes render headings/lists/code without raw markers', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(12),
            child: MarkdownNotes(
              data:
                  '# QuartzWrt v0.2.6\n\n'
                  '- **更新中心**：检测 GitHub Release\n'
                  '- 使用 `quartz-ota-update` 升级\n\n'
                  '[Release](https://example.com)',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('QuartzWrt v0.2.6'), findsOneWidget);
    expect(find.textContaining('更新中心'), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
    expect(find.textContaining('`'), findsNothing);
  });
}
