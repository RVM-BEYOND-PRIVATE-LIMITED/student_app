import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../theme/student_tokens.dart';
import '../widgets/brand_mark.dart';
import 'headline_text.dart';

/// The shared surfaces of the student redesign. They keep the rvm-ds@1 look
/// (near-black shell, white working area, soft grey cards, orange action) in
/// one place so a screen only describes what it shows, never how it is
/// painted.
///
/// The card (`.card`): the card grey, radius 18, no border and no shadow.
/// [tint] gives the highlight (`note`, the orange tint) or good-news (the
/// yellow tint) card. [borderColor] draws a hairline only where a screen
/// still asks for one; the design system's cards have none.
///
/// The card carries an ink layer above its fill, so the rows in it (list
/// rows, check rows, a ListTile) show their press and their keyboard focus.
class StudentCard extends StatelessWidget {
  const StudentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(RvmSpacing.md),
    this.tint,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final around = DefaultTextStyle.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tint ?? context.palette.surface,
        borderRadius: BorderRadius.circular(StudentRadii.card),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      // An InkWell draws its press, its highlight and its focus on the
      // nearest Material. Without this one that is the page's, under the
      // card's fill, where none of them shows.
      child: Material(
        type: MaterialType.transparency,
        // A Material sets its own text look; the card keeps the one it
        // sits in.
        child: DefaultTextStyle(
          style: around.style,
          textAlign: around.textAlign,
          softWrap: around.softWrap,
          overflow: around.overflow,
          maxLines: around.maxLines,
          textWidthBasis: around.textWidthBasis,
          textHeightBehavior: around.textHeightBehavior,
          child: child,
        ),
      ),
    );
  }
}

/// A band in the flat shell colour (rvm-ds@1 has no gradient and no grid),
/// used for the first card on Home, Jobs, More, Profile and sign-in.
class StudentHero extends StatelessWidget {
  const StudentHero({
    super.key,
    this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
    this.footer,
    this.padding = const EdgeInsets.all(RvmSpacing.lg),
    this.showMark = false,
  });

  final String? eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? footer;
  final EdgeInsetsGeometry padding;
  final bool showMark;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.shell,
        borderRadius: BorderRadius.circular(RvmRadii.xl),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showMark) ...[
                  const RvmMark(size: RvmMark.minWidth),
                  const SizedBox(width: RvmSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (eyebrow != null)
                        Text(
                          eyebrow!.toUpperCase(),
                          style: text.labelSmall?.copyWith(
                            color: palette.white.withValues(alpha: 0.72),
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (eyebrow != null) const SizedBox(height: 4),
                      Text(
                        title,
                        style: text.headlineSmall?.copyWith(
                          color: palette.white,
                          height: 1.2,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          subtitle!,
                          style: text.bodyMedium?.copyWith(
                            color: palette.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: RvmSpacing.sm),
                  trailing!,
                ],
              ],
            ),
            if (footer != null) ...[
              const SizedBox(height: RvmSpacing.md),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}

/// A section title with an eyebrow and an optional action.
class StudentSectionHeading extends StatelessWidget {
  const StudentSectionHeading({
    super.key,
    required this.title,
    this.eyebrow,
    this.action,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final String? eyebrow;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null)
                  Text(
                    eyebrow!.toUpperCase(),
                    style: text.labelSmall?.copyWith(
                      color: palette.accentDark,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (eyebrow != null) const SizedBox(height: 3),
                Text(title, style: text.titleLarge),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// The four looks of a [StudentPill] (the rvm-ds@1 pill).
enum StudentPillTone {
  /// Surface-2 with ink: a plain fact.
  neutral,

  /// The yellow tint with ink: good news (paid, placed).
  good,

  /// The danger tint with danger text: overdue, missed.
  bad,

  /// The dark pill: a state in progress.
  inverse,
}

/// A compact status pill (`.pill`): 24 high, round, 12 px at 700, used over
/// the shell band and inside cards. [color] and [background] replace the
/// [tone]'s colours (a pill on the shell has its own).
///
/// Its words are never cut: when the label does not fit one line (a narrow
/// phone, large text) it wraps between words, each word whole
/// ([wholeWordsScaler]), and the pill's ends round off at half a line so the
/// words stay on its fill.
class StudentPill extends StatelessWidget {
  const StudentPill({
    super.key,
    required this.label,
    this.icon,
    this.tone = StudentPillTone.neutral,
    this.color,
    this.background,
  });

  final String label;
  final IconData? icon;
  final StudentPillTone tone;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (toneFill, toneInk) = switch (tone) {
      StudentPillTone.neutral => (palette.surface2, palette.fg1),
      StudentPillTone.good => (palette.yellowTint, palette.fg1),
      StudentPillTone.bad => (palette.dangerSoft, palette.danger),
      StudentPillTone.inverse => (palette.secondary, palette.onSecondary),
    };
    final ink = color ?? toneInk;
    final style = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: ink, fontWeight: FontWeight.w700);
    return LayoutBuilder(
      builder: (context, constraints) {
        // The label's room: the pill's widest less its sides and the icon.
        final room =
            constraints.maxWidth -
            2 * _side -
            (icon == null ? 0 : _iconSize + RvmSpacing.xs);
        final scaler = wholeWordsScaler(
          context,
          texts: [label],
          style: style,
          width: room,
        );
        final line = TextPainter(
          text: TextSpan(
            text: label,
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          textDirection: Directionality.of(context),
          textScaler: scaler,
          locale: Localizations.maybeLocaleOf(context),
          maxLines: 1,
        )..layout();
        // One line keeps the round ends; wrapped lines get ends as round
        // as one line is high.
        final radius = !room.isFinite || line.width <= room
            ? StudentRadii.full
            : (line.height < _minHeight ? _minHeight : line.height) / 2;
        line.dispose();
        return Container(
          constraints: const BoxConstraints(minHeight: _minHeight),
          padding: const EdgeInsets.symmetric(horizontal: _side),
          decoration: BoxDecoration(
            color: background ?? toneFill,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: _iconSize, color: ink),
                const SizedBox(width: RvmSpacing.xs),
              ],
              Flexible(
                child: Text(label, style: style, textScaler: scaler),
              ),
            ],
          ),
        );
      },
    );
  }

  static const _minHeight = 24.0;
  static const _side = 9.0;
  static const _iconSize = 14.0;
}

/// What a [StudentNote] says: good news, or something the student must do
/// or know before going on.
enum StudentNoteTone { good, attention }

/// A short line on a soft tint, for the lines that used to be green or
/// yellow text. In rvm-ds@1 the green and the yellow are fills only (as text
/// on white they are under 2:1) and green is for WhatsApp only, so the tint
/// carries the tone and the text stays ink (`fg1`). The line wraps, so it
/// fits a narrow phone and large text.
class StudentNote extends StatelessWidget {
  const StudentNote(
    this.text, {
    super.key,
    this.tone = StudentNoteTone.attention,
  });

  final String text;
  final StudentNoteTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: RvmSpacing.sm + 2,
        vertical: RvmSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: switch (tone) {
          StudentNoteTone.good => palette.successSoft,
          StudentNoteTone.attention => palette.warningSoft,
        },
        borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: palette.fg1),
      ),
    );
  }
}

/// One number with a label, for the "at a glance" row on Home.
class StudentStat extends StatelessWidget {
  const StudentStat({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.tone,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final ink = tone ?? palette.fg1;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: ink),
            const SizedBox(height: 6),
          ],
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium?.copyWith(color: ink),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(color: palette.fg2),
          ),
        ],
      ),
    );
  }
}

/// A tappable shortcut card for a grid: the icon in its box (`.row .ic`:
/// 40 x 40, radius 12, surface-2), a title and one line of detail, on the
/// card grey at radius 18.
class StudentActionTile extends StatelessWidget {
  const StudentActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.tone,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  /// The icon's colour; ink when not given.
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final radius = BorderRadius.circular(StudentRadii.card);
    return Material(
      color: palette.surface,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RvmSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StudentIconBox(icon: icon, color: tone),
              const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
              Text(title, style: text.titleSmall),
              const SizedBox(height: 2),
              Text(
                detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: palette.fg2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A list row (`.row`): at least 56 high, the icon in its box, a 700 title,
/// a muted detail and, when it opens something, a chevron. Rows in one card
/// are split by a hairline: [showDivider] on every row but the last.
///
/// At large text on a narrow phone the words wrap between them, never
/// through one ([wholeWordsScaler]): the title and the detail take one
/// size, the largest at which the widest word of each fits, so the detail
/// never outgrows the title. When that would make them smaller than the
/// phone's text size beside the icon box, they go under the box (the
/// chevron stays at the box's end) and use the row's full width, which
/// costs them less. Rows of one list pass the list's titles and details
/// ([fitTitlesWith], [fitDetailsWith]) so that every row has the same size
/// and the same layout.
class StudentModuleTile extends StatelessWidget {
  const StudentModuleTile({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.onTap,
    this.tone,
    this.showDivider = false,
    this.detailMaxLines = 2,
    this.fitTitlesWith,
    this.fitDetailsWith,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final VoidCallback? onTap;

  /// The detail's most lines, the rest cut with an ellipsis; null shows it
  /// all (a detail that is the content, not a hint).
  final int? detailMaxLines;

  /// The icon's colour; ink when not given.
  final Color? tone;

  /// A hairline under the row, for every row but the last in a card.
  final bool showDivider;

  /// The titles and the details of the rows this one shares a list with.
  final Iterable<String>? fitTitlesWith;
  final Iterable<String>? fitDetailsWith;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final titleStyle = text.titleSmall;
    final detailStyle = text.bodySmall?.copyWith(color: palette.fg2);
    final box = StudentIconBox(icon: icon, color: tone);
    final chevron = Icon(
      Icons.chevron_right_rounded,
      size: _chevronSize,
      color: palette.fg2,
    );
    // The size the title and the line share in [width]: the largest at
    // which the widest word of each fits.
    TextScaler fit(BuildContext context, double width) {
      final titleSize = wholeWordsScaler(
        context,
        texts: [title, ...?fitTitlesWith],
        style: titleStyle,
        width: width,
      );
      if (detail == null && fitDetailsWith == null) return titleSize;
      return smallerTextScaler(
        titleSize,
        wholeWordsScaler(
          context,
          texts: [?detail, ...?fitDetailsWith],
          style: detailStyle,
          width: width,
        ),
      );
    }

    Widget row = Padding(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: ConstrainedBox(
        // 56 with the padding above and below.
        constraints: const BoxConstraints(minHeight: 56 - 2 * RvmSpacing.sm),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final full = constraints.maxWidth;
            final beside =
                full -
                _boxWidth -
                _gap -
                (onTap == null ? 0 : _gap + _chevronSize);
            var scaler = fit(context, beside);
            // At large text, when the words would have to shrink to fit
            // beside the icon box, they go under it and use the row's
            // full width, so they shrink less (as HomeEndOrBelow puts its
            // end under its main part).
            final under =
                full.isFinite &&
                scaler.scale(14) < MediaQuery.textScalerOf(context).scale(14);
            if (under) scaler = fit(context, full);
            final words = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: titleStyle, textScaler: scaler),
                if (detail != null)
                  Text(
                    detail!,
                    maxLines: detailMaxLines,
                    overflow: detailMaxLines == null
                        ? null
                        : TextOverflow.ellipsis,
                    style: detailStyle,
                    textScaler: scaler,
                  ),
              ],
            );
            if (under) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [box, const Spacer(), ?_onTapChevron(chevron)]),
                  const SizedBox(height: RvmSpacing.sm),
                  words,
                ],
              );
            }
            return Row(
              children: [
                box,
                const SizedBox(width: _gap),
                Expanded(child: words),
                if (onTap != null) ...[const SizedBox(width: _gap), chevron],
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(StudentRadii.md),
      child: row,
    );
  }

  /// The chevron when the row opens something.
  Widget? _onTapChevron(Widget chevron) => onTap == null ? null : chevron;

  static const _boxWidth = 40.0;
  static const _gap = RvmSpacing.sm + RvmSpacing.xs;
  static const _chevronSize = 18.0;
}

/// The icon box of a list row or tile (`.row .ic`): 40 x 40, radius 12,
/// surface-2, a 20 px icon in [color] (ink when not given).
class StudentIconBox extends StatelessWidget {
  const StudentIconBox({super.key, required this.icon, this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(StudentRadii.md),
      ),
      child: Icon(icon, color: color ?? palette.fg1, size: StudentSizes.iconMd),
    );
  }
}
