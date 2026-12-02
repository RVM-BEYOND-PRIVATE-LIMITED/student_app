import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../core/format/server_text.dart';
import '../theme/student_tokens.dart';
import 'headline_text.dart';
import 'student_cards.dart';
import 'student_page.dart';

/// The rows of one list in a card (rvm-ds@1 `.card.tight`): the card grey
/// at radius 18, 8 inside, so a row's own 8 puts its words 16 from the
/// card's edge. Give every row but the last its hairline (`showDivider`).
class StudentListCard extends StatelessWidget {
  const StudentListCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => StudentCard(
    padding: const EdgeInsets.all(RvmSpacing.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// A list row with no icon box (rvm-ds@1 `.row`): a 700 title, the muted
/// lines under it, a state pill under them, and at its end an action
/// ([end]) or, when the whole row opens something ([onTap]), a chevron. At
/// least 56 high. Rows in one card are split by a hairline: [showDivider]
/// on every row but the last.
///
/// At large text on a narrow phone the words wrap between them, never
/// through one ([wholeWordsScaler]): the title and the lines take one size,
/// the largest at which the widest word of each fits, so a line never
/// outgrows its title. Rows of one list pass the list's titles and lines
/// ([fitTitlesWith], [fitLinesWith]) so that every row has the same size.
/// The pill is never larger than the words. On a narrow row or at large
/// text the [end] goes under the words (StudentEndOrBelow), so neither is
/// squeezed.
///
/// The screen reader reads the words as one; a row that opens something
/// is one button with them.
class StudentListRow extends StatelessWidget {
  const StudentListRow({
    super.key,
    this.title,
    this.lines = const [],
    this.lineMaxLines,
    this.pill,
    this.end,
    this.onTap,
    this.showDivider = false,
    this.fitTitlesWith,
    this.fitLinesWith,
  }) : assert(end == null || onTap == null, 'an action or a chevron');

  /// The row's title; none when null or empty.
  final String? title;

  /// The muted lines under the title; an empty one is left out.
  final List<String> lines;

  /// Each line's most lines, the rest cut with an ellipsis; null shows the
  /// whole line (a line that is the content, not a hint).
  final int? lineMaxLines;

  /// A state pill under the words (StudentStatusPill).
  final Widget? pill;

  /// The row's own action at its end (a button), or under the words.
  final Widget? end;

  /// The whole row opens something; it ends in a chevron.
  final VoidCallback? onTap;

  /// A hairline under the row, for every row but the last in a card.
  final bool showDivider;

  /// The titles and the lines of the rows this one shares a list with.
  final Iterable<String>? fitTitlesWith;
  final Iterable<String>? fitLinesWith;

  static const _gap = RvmSpacing.sm + RvmSpacing.xs;
  static const _chevronSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final titleStyle = text.titleSmall;
    final lineStyle = text.bodySmall?.copyWith(color: palette.fg2);
    final heading = title ?? '';
    final shown = [
      for (final line in lines)
        if (line.isNotEmpty) line,
    ];

    // The size the title and the lines share in [width]: the largest at
    // which the widest word of each fits.
    TextScaler fit(BuildContext context, double width) {
      final titleSize = wholeWordsScaler(
        context,
        texts: [heading, ...?fitTitlesWith],
        style: titleStyle,
        width: width,
      );
      if (shown.isEmpty && fitLinesWith == null) return titleSize;
      return smallerTextScaler(
        titleSize,
        wholeWordsScaler(
          context,
          texts: [...shown, ...?fitLinesWith],
          style: lineStyle,
          width: width,
        ),
      );
    }

    final words = MergeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scaler = fit(context, constraints.maxWidth);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (heading.isNotEmpty)
                Text(heading, style: titleStyle, textScaler: scaler),
              for (final line in shown)
                Text(
                  line,
                  style: lineStyle,
                  textScaler: scaler,
                  maxLines: lineMaxLines,
                  overflow: lineMaxLines == null ? null : TextOverflow.ellipsis,
                ),
              if (pill != null) ...[
                const SizedBox(height: RvmSpacing.xs + 2),
                // The pill takes the words' size as the phone's, so it
                // never outgrows the row's title either.
                MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: scaler),
                  child: pill!,
                ),
              ],
            ],
          );
        },
      ),
    );

    final Widget content;
    if (end != null) {
      content = StudentEndOrBelow(main: words, end: end!);
    } else {
      content = Row(
        children: [
          Expanded(child: words),
          if (onTap != null) ...[
            const SizedBox(width: _gap),
            Icon(
              Icons.chevron_right_rounded,
              size: _chevronSize,
              color: palette.fg2,
            ),
          ],
        ],
      );
    }

    Widget row = Padding(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: ConstrainedBox(
        // 56 with the padding above and below.
        constraints: const BoxConstraints(minHeight: 56 - 2 * RvmSpacing.sm),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: content,
        ),
      ),
    );
    if (showDivider) {
      row = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: RvmSpacing.sm),
            child: Divider(),
          ),
        ],
      );
    }
    final open = onTap;
    if (open == null) return row;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: open,
          borderRadius: BorderRadius.circular(StudentRadii.md),
          child: row,
        ),
      ),
    );
  }
}

/// A short value the server sends for a state (a payment, a class, a
/// request, a complaint) as a pill (rvm-ds@1 `.pill`), in the app's words
/// for it (serverText): good news on the yellow tint (paid, present,
/// approved, resolved), bad news in crimson on its tint (overdue, absent,
/// rejected), a matter in hand as the dark pill (in progress, as the design
/// system draws it), anything else neutral.
class StudentStatusPill extends StatelessWidget {
  const StudentStatusPill(this.value, {super.key});

  final String value;

  /// The pill's look for [value].
  static StudentPillTone toneOf(String value) => switch (value) {
    'paid' || 'present' || 'approved' || 'resolved' => StudentPillTone.good,
    'overdue' || 'absent' || 'rejected' => StudentPillTone.bad,
    'in_progress' => StudentPillTone.inverse,
    _ => StudentPillTone.neutral,
  };

  @override
  Widget build(BuildContext context) =>
      StudentPill(label: serverText(context, value), tone: toneOf(value));
}
