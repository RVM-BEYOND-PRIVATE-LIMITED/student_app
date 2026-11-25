import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The text size at which the widest word of [texts], drawn in [style],
/// fits [width]: the phone's own text size when it fits, else smaller, but
/// never smaller than the normal size. A 15 px label at three times text is
/// 45 px, where one word ("Appearance", "notifications") can be wider than
/// a row on a 320 phone; Flutter would then split the word across two
/// lines. At this size the words still wrap between them; a word is never
/// split.
///
/// [style] is merged over the surrounding [DefaultTextStyle], as [Text]
/// does. A word ends at a space or after a hyphen, where a line may break.
TextScaler wholeWordsScaler(
  BuildContext context, {
  required Iterable<String> texts,
  required TextStyle? style,
  required double width,
}) {
  final scaler = MediaQuery.textScalerOf(context);
  var effective = DefaultTextStyle.of(context).style.merge(style);
  if (MediaQuery.boldTextOf(context)) {
    effective = effective.merge(const TextStyle(fontWeight: FontWeight.bold));
  }
  final size = effective.fontSize ?? 14;
  final factor = scaler.scale(size) / size;
  if (factor <= 1 || !width.isFinite || width <= 0) return scaler;
  var widest = 0.0;
  for (final text in texts) {
    for (final word in text.split(_wordEnd)) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word, style: effective),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
  }
  if (widest <= width) return scaler;
  return TextScaler.linear(math.max(1, factor * width / widest * 0.98));
}

/// Where a line may break between words: a space, or after a hyphen.
final _wordEnd = RegExp(r'\s+|(?<=-)');

/// A text whose words are never split across lines: it grows with the
/// phone's text size until its longest word would no longer fit the line,
/// and then stops growing ([wholeWordsScaler]). Used for a row's title and
/// line, a switch's label, a pill and a section heading, where three times
/// text on a 320 phone would otherwise cut "Appear|ance" in two.
///
/// It measures the width it is given, so it cannot sit where a parent asks
/// for its intrinsic size first (a segmented button's segment, an
/// IntrinsicHeight); there, work out the size with [wholeWordsScaler] from
/// the width outside and pass it to a [Text].
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
        textScaler: wholeWordsScaler(
          context,
          texts: [text],
          style: style,
          width: constraints.maxWidth,
        ),
      ),
    );
  }
}

/// A big headline (rvm-ds@1 display or h1): a [WholeWordsText]. A 40 px
/// headline at three times text is 120 px, where one word ("Welcome",
/// "स्वागत") can be wider than a 320 phone; it stops growing there, and
/// its words wrap between them. Never smaller than at the normal text size.
class HeadlineText extends StatelessWidget {
  const HeadlineText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => WholeWordsText(text, style: style);
}
