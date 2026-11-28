import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

class ChatMarkdownText extends StatelessWidget {
  const ChatMarkdownText(this.message, {super.key});
  final String message;
  static final _bullets = RegExp(r'^[*-] ', multiLine: true);
  static final _emphasis = RegExp(
    r'\*\*([^*\n]+)\*\*|\*([^*\n]+)\*|`([^`\n]+)`',
  );

  @override
  Widget build(BuildContext context) {
    final body = message.replaceAll(_bullets, '• ');
    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in _emphasis.allMatches(body)) {
      if (match.start > start) {
        spans.add(TextSpan(text: body.substring(start, match.start)));
      }
      spans.add(
        TextSpan(
          text: match[1] ?? match[2] ?? match[3],
          style: match[1] != null
              ? const TextStyle(fontWeight: FontWeight.bold)
              : match[2] != null
              ? const TextStyle(fontStyle: FontStyle.italic)
              : TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: const [AppTheme.fontFamily, 'Roboto'],
                  backgroundColor: context.semanticColors.surfaceTinted,
                ),
        ),
      );
      start = match.end;
    }
    spans.add(TextSpan(text: body.substring(start)));
    return Text.rich(
      TextSpan(children: spans),
      style: Theme.of(context).textTheme.bodyLarge,
    );
  }
}
