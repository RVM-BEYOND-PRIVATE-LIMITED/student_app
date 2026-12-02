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
/// does. A word ends at a space or after a hyphen, where a line may break;
/// not after a hyphen that a digit follows, where the line breaker keeps the
/// two together (a date such as "2026-12-01", a reference such as
/// "C-2612-00012"). Pass the words of every text that should share one size
/// (the rows of a list) so they all get the same answer.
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
  final direction = Directionality.of(context);
  final locale = Localizations.maybeLocaleOf(context);
  // A word that does not fit at the phone's size sets the largest size at
  // which it does, with a little room kept. A word's width grows in step
  // with the text size, all but its letter spacing, which stays as it is:
  // so each word is measured at two sizes.
  final room = width * 0.98;
  var fits = factor;
  for (final text in texts) {
    for (final word in text.split(_wordEnd)) {
      if (word.isEmpty) continue;
      final (:perSize, :fixed) = _wordWidth(word, effective, direction, locale);
      if (perSize <= 0 || perSize * factor + fixed <= width) continue;
      fits = math.min(fits, (room - fixed) / perSize);
    }
  }
  if (fits >= factor) return scaler;
  return TextScaler.linear(math.max(1, fits));
}

/// The smaller of two text sizes, for texts that must keep their order of
/// size (a row's line never larger than its title).
TextScaler smallerTextScaler(TextScaler a, TextScaler b) =>
    a.scale(14) <= b.scale(14) ? a : b;

/// Where a line may break between words: a space, or after a hyphen that
/// no digit follows (Unicode line breaking keeps a hyphen with a number
/// after it).
final _wordEnd = RegExp(r'\s+|(?<=-)(?![0-9])');

/// Each word's width as `perSize` x the text size + `fixed`, measured once:
/// a list of rows asks for the same words again for every row and on every
/// layout.
final _widths =
    <
      (String, TextStyle, TextDirection, Locale?),
      ({double perSize, double fixed})
    >{};

({double perSize, double fixed}) _wordWidth(
  String word,
  TextStyle style,
  TextDirection direction,
  Locale? locale,
) {
  final key = (word, style, direction, locale);
  final known = _widths[key];
  if (known != null) return known;
  if (_widths.length >= 2048) _widths.clear();
  double at(double scale) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: direction,
      textScaler: TextScaler.linear(scale),
      locale: locale,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  final one = at(1);
  final two = at(2);
  return _widths[key] = (perSize: two - one, fixed: 2 * one - two);
}

/// A text whose words are never split across lines: it grows with the
/// phone's text size until its longest word would no longer fit the line,
/// and then stops growing ([wholeWordsScaler]). With [fitWith], it takes
/// the size at which the longest word of all those texts fits, so texts
/// that belong together (a list's labels) keep one size.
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
    this.fitWith,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  /// The texts this one shares its size with (it may be among them).
  final Iterable<String>? fitWith;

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
          texts: [text, ...?fitWith],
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
