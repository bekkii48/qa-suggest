import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbox/widgets/elements/ellipsis_match_text.dart';

void main() {
  const leadingText = 'Длинное серое описание, которое обрезается в середине ';
  const matchText = 'совпадение';
  const dimColors = {
    'light': Color(0xFF58647C),
    'dark': Color(0xFFAAB4CA),
  };

  for (final theme in dimColors.entries) {
    testWidgets('Preserved match keeps both ellipses dim (${theme.key})', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final dimStyle = TextStyle(color: theme.value);
      final isDark = theme.key == 'dark';
      final baseColor = isDark ? const Color(0xFFF2F4FB) : const Color(0xFF192238);
      final urlColor = isDark ? const Color(0xFF91B4FF) : const Color(0xFF2351C2);

      final description = TextSpan(
        style: TextStyle(fontFamily: 'monospace', fontSize: 16, color: baseColor),
        children: [
          TextSpan(text: leadingText, style: dimStyle),
          TextSpan(
            text: 'https://example.com/with-a-long-path ',
            style: TextStyle(color: urlColor),
          ),
          const TextSpan(
            text: matchText,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          TextSpan(
            text: ' и серый текст после него, который тоже обрезается',
            style: dimStyle,
          ),
        ],
      );

      await tester.binding.setSurfaceSize(const Size(360, 40));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: EllipsisMatchText(span: description),
        ),
      );

      final fragments = find.descendant(
        of: find.byType(EllipsisMatchText),
        matching: find.byType(RichText),
      );
      for (var width = 360.0; width >= 112; width -= 4) {
        await tester.binding.setSurfaceSize(Size(width, 40));
        await tester.pump();

        final spans = tester.widgetList<RichText>(fragments).map((w) => w.text);
        final displayed = spans.map((span) => span.toPlainText()).join();
        final matchOffset = displayed.indexOf(matchText);
        final firstEllipsis = displayed.indexOf('…');
        if (!displayed.startsWith('Длин') ||
            firstEllipsis < 0 ||
            !leadingText.startsWith(displayed.substring(0, firstEllipsis)) ||
            firstEllipsis >= leadingText.trimRight().length ||
            matchOffset <= firstEllipsis ||
            displayed.lastIndexOf('…') < matchOffset + matchText.length) {
          continue;
        }

        final ellipsisColors = <Color?>[];
        FontWeight? matchWeight;
        for (final span in spans) {
          final text = span.toPlainText();
          for (var i = 0; i < text.length; i++) {
            if (text[i] == '…') {
              ellipsisColors.add(
                span.getSpanForPosition(TextPosition(offset: i))?.style?.color,
              );
            }
          }
          final offset = text.indexOf(matchText);
          if (offset >= 0) {
            matchWeight = span
                .getSpanForPosition(TextPosition(offset: offset))
                ?.style
                ?.fontWeight;
          }
        }
        expect(ellipsisColors, [theme.value, theme.value]);
        expect(matchWeight, FontWeight.bold);
        return;
      }

      fail('Expected a visible match between two ellipses with the URL hidden.');
    });
  }
}
