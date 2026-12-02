import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../theme/student_tokens.dart';
import 'headline_text.dart';

/// A field in the rvm-ds@1 look (`.field`): its label above the box, 13/16
/// at 700 in ink, and 6 under it the box itself, which the theme draws (56
/// high, radius 16, the card grey with a hairline; a 2 px ring when
/// focused).
///
/// [child] is the TextField, TextFormField or dropdown, with no label of
/// its own: [label] names it, for the screen reader too, which reads the
/// two as one ("Mobile number, edit box"). A hint, a helper line or an
/// error stays on the child's decoration.
class StudentField extends StatelessWidget {
  const StudentField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  /// The space between the label and the box.
  static const labelGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: context.palette.fg1);
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WholeWordsText(label, style: style),
          const SizedBox(height: labelGap),
          child,
        ],
      ),
    );
  }
}

/// A row with a check box (rvm-ds@1 `.row` with `.check`, the check rows of
/// a card): the title at 700, an optional line under it, and the check box
/// at the end. The whole row is one tap that flips it, and the screen
/// reader reads it as one check box with its words (as CheckboxListTile
/// does). Put it in a card, or several in one card with [showDivider] on
/// every row but the last.
///
/// At least 56 high. At large text on a narrow phone its words wrap
/// between them, never through one ([wholeWordsScaler]): the title and the
/// line take one size, so the line never outgrows the title. Rows of one
/// list pass the list's titles and lines ([fitTitlesWith],
/// [fitDetailsWith]) so that every row has the same size.
class StudentCheckRow extends StatelessWidget {
  const StudentCheckRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.detail,
    this.titleStyle,
    this.detailStyle,
    this.showDivider = false,
    this.fitTitlesWith,
    this.fitDetailsWith,
  });

  final bool value;

  /// Called with the new value; null disables the row.
  final ValueChanged<bool>? onChanged;

  final String title;
  final String? detail;

  /// The title's style: the row's strong title (700) when not given.
  final TextStyle? titleStyle;

  /// The line's style: the row's muted 13 px line when not given.
  final TextStyle? detailStyle;

  /// A hairline under the row, for every row but the last in a card.
  final bool showDivider;

  /// The titles and the lines of the rows this one shares a list with.
  final Iterable<String>? fitTitlesWith;
  final Iterable<String>? fitDetailsWith;

  /// Material's check box with its tap area shrunk to the box's own 40.
  static const _checkWidth = 40.0;
  static const _gap = RvmSpacing.sm + RvmSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final titleLook = titleStyle ?? text.titleSmall;
    final lineLook =
        detailStyle ?? text.bodySmall?.copyWith(color: palette.fg2);
    final change = onChanged;
    Widget row = Padding(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: ConstrainedBox(
        // 56 with the padding above and below.
        constraints: const BoxConstraints(minHeight: 56 - 2 * RvmSpacing.sm),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth - _checkWidth - _gap;
            var scaler = wholeWordsScaler(
              context,
              texts: [title, ...?fitTitlesWith],
              style: titleLook,
              width: width,
            );
            final line = detail;
            if (line != null || fitDetailsWith != null) {
              scaler = smallerTextScaler(
                scaler,
                wholeWordsScaler(
                  context,
                  texts: [?line, ...?fitDetailsWith],
                  style: lineLook,
                  width: width,
                ),
              );
            }
            return Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: titleLook, textScaler: scaler),
                      if (line != null) ...[
                        const SizedBox(height: 2),
                        Text(line, style: lineLook, textScaler: scaler),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: _gap),
                // The row takes the focus and the tap; the box shows the
                // state and flips it too.
                ExcludeFocus(
                  child: Checkbox(
                    value: value,
                    onChanged: change == null
                        ? null
                        : (next) => change(next ?? false),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    if (showDivider) {
      row = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: RvmSpacing.sm),
            child: Divider(),
          ),
        ],
      );
    }
    return MergeSemantics(
      child: InkWell(
        onTap: change == null ? null : () => change(!value),
        borderRadius: BorderRadius.circular(StudentRadii.md),
        child: row,
      ),
    );
  }
}

/// The round mark of a choice (rvm-ds@1 `.check.radio`): a 24 px, 2 px
/// ring on the page colour and, when [selected], a dot inside. Both are in
/// the focus ring's colour, which reaches 3:1 on the card: ink on light
/// (the orange is 2.74:1 on white), the orange on dark. A choice that can
/// no longer change ([enabled] false) is drawn in the muted colour.
class StudentRadioMark extends StatelessWidget {
  const StudentRadioMark({
    super.key,
    required this.selected,
    this.enabled = true,
  });

  final bool selected;
  final bool enabled;

  /// The design system's `.check`: 24, with a 2 px ring.
  static const size = 24.0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ink = !enabled
        ? palette.fg2
        : selected
        ? palette.focusRing
        : palette.fg1;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.bg,
        border: Border.all(color: ink, width: 2),
      ),
      child: selected
          ? Container(
              width: size / 2,
              height: size / 2,
              decoration: BoxDecoration(shape: BoxShape.circle, color: ink),
            )
          : null,
    );
  }
}

/// One answer of a choice (rvm-ds@1 `.row` with `.check.radio`, the radio
/// rows of a card): its words at 700 and the round mark at the end. The
/// whole row is one tap that chooses it; the screen reader reads it as one
/// choice of a group, checked or not. [onTap] null: the choice can no
/// longer change (the answers are sent), and the row says so.
///
/// [result] is a mark shown before the round one once the answers are
/// scored (right or wrong). At least 56 high; at large text on a narrow
/// phone its words wrap between them, never through one, and the rows of
/// one list share one size ([fitTitlesWith]). Put the rows of one choice
/// in a card (StudentListCard), [showDivider] on every row but the last.
class StudentRadioRow extends StatelessWidget {
  const StudentRadioRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.result,
    this.showDivider = false,
    this.fitTitlesWith,
  });

  final String title;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? result;
  final bool showDivider;
  final Iterable<String>? fitTitlesWith;

  static const _gap = RvmSpacing.sm + RvmSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall;
    final enabled = onTap != null;
    final marks = [
      if (result != null) ...[result!, const SizedBox(width: RvmSpacing.sm)],
      StudentRadioMark(selected: selected, enabled: enabled),
    ];
    Widget row = Padding(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: ConstrainedBox(
        // 56 with the padding above and below.
        constraints: const BoxConstraints(minHeight: 56 - 2 * RvmSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: WholeWordsText(
                title,
                style: style,
                fitWith: fitTitlesWith,
              ),
            ),
            const SizedBox(width: _gap),
            ...marks,
          ],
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
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: enabled,
      label: title,
      excludeSemantics: true,
      // The row's own tap is left out with the rest of its reading, so the
      // screen reader's tap is given here.
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StudentRadii.md),
        child: row,
      ),
    );
  }
}
