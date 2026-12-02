import 'package:flutter/material.dart';

/// Merender teks yang mengandung tag `<strong>...</strong>` dari API PHP
/// menjadi TextSpan bold native di Flutter tanpa dependency HTML berat.
class RichStrongText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const RichStrongText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    final spans = <TextSpan>[];
    final regex = RegExp(r'<strong>(.*?)<\/strong>', caseSensitive: false);
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: _stripTags(text.substring(lastEnd, match.start))));
      }
      spans.add(
        TextSpan(
          text: _stripTags(match.group(1) ?? ''),
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: _stripTags(text.substring(lastEnd))));
    }

    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }

  static String _stripTags(String raw) {
    return raw.replaceAll(RegExp(r'<[^>]*>'), '');
  }
}
