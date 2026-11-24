import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A big headline (rvm-ds@1 display or h1) that grows with the phone's text
/// size until its longest word would no longer fit the line, and then stops
/// growing. A 40 px headline at three times text is 120 px, where one word
/// ("Welcome", "स्वागत") can be wider than a 320 phone; Flutter would then
/// split the word across two lines. Here the words still wrap between
/// them; a word is never split. Never smaller than at the normal text size.
class HeadlineText extends StatelessWidget {
  const HeadlineText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final size = style?.fontSize ?? 14;
        final factor = scaler.scale(size) / size;
        var fitted = scaler;
        if (factor > 1 && constraints.hasBoundedWidth) {
          final widest = _widestWord(context, scaler);
          if (widest > constraints.maxWidth) {
            fitted = TextScaler.linear(
              math.max(1, factor * constraints.maxWidth / widest * 0.98),
            );
          }
        }
        return Text(text, style: style, textScaler: fitted);
      },
    );
  }

  double _widestWord(BuildContext context, TextScaler scaler) {
    var widest = 0.0;
    for (final word in text.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(
          text: word,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return widest;
  }
}
