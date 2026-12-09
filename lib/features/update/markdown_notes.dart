// GitHub Release notes 的 Markdown 展示（WP-19 follow-up）。
//
// GitHub Release body 是 Markdown；App 内统一用它渲染，避免显示原始 `**` / `-`。
// 使用 flutter_markdown（GFM 子集），链接经系统浏览器打开。
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';

class MarkdownNotes extends StatelessWidget {
  const MarkdownNotes({super.key, required this.data, this.maxHeight = 280});

  final String data;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final t = QuartzTokens.of(context);
    final base = QuartzType.caption.copyWith(color: t.text, height: 1.55);
    final sheet = MarkdownStyleSheet(
      p: base,
      a: base.copyWith(color: t.accent),
      em: base.copyWith(fontStyle: FontStyle.italic),
      strong: base.copyWith(fontWeight: FontWeight.w700),
      del: base.copyWith(decoration: TextDecoration.lineThrough),
      h1: base.copyWith(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3),
      h2: base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      h3: base.copyWith(fontSize: 14, fontWeight: FontWeight.w700, height: 1.4),
      h4: base.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
      h5: base.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700),
      h6: base.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
      code: base.copyWith(
        fontFamily: 'monospace',
        fontSize: 11.5,
        backgroundColor: t.well,
      ),
      codeblockDecoration: BoxDecoration(
        color: t.well,
        borderRadius: BorderRadius.circular(8),
      ),
      codeblockPadding: const EdgeInsets.all(10),
      blockquoteDecoration: BoxDecoration(
        color: t.well,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: t.accent, width: 3)),
      ),
      blockquotePadding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      listBullet: base,
      listIndent: 18,
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.border)),
      ),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        child: MarkdownBody(
          data: data,
          selectable: true,
          softLineBreak: true,
          styleSheet: sheet,
          onTapLink: (text, href, title) {
            final uri = href == null ? null : Uri.tryParse(href);
            if (uri != null) {
              launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          },
        ),
      ),
    );
  }
}
