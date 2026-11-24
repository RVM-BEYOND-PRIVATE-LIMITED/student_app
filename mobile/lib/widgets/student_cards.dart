import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../theme/student_tokens.dart';
import '../widgets/brand_mark.dart';

/// The shared surfaces of the student redesign. They keep the RVM brand kit
/// (Ironwood ink, Forge Orange action, warm ivory surfaces) in one place so a
/// screen only describes what it shows, never how it is painted.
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
    final palette = context.palette;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tint ?? palette.surface,
        borderRadius: BorderRadius.circular(RvmRadii.lg),
        border: Border.all(color: borderColor ?? palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.navy.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// An Ironwood band with the faint grid, used for the shell header and the
/// first card on Home, Welcome and Jobs.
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(RvmRadii.xl),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.headerGradient,
          ),
        ),
        child: CustomPaint(
          painter: GridPaperPainter(color: palette.headerGrid, gap: 26),
          child: Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showMark) ...[
                      RvmMark(size: 54),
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

/// A compact status pill, used over the Ironwood band and inside cards.
class StudentPill extends StatelessWidget {
  const StudentPill({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.background,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ink = color ?? palette.accentDark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: RvmSpacing.sm + 2,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background ?? palette.accentTint,
        borderRadius: BorderRadius.circular(RvmRadii.xs + 4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: ink),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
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

/// A large, tappable shortcut with an icon, title and one line of detail.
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
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final ink = tone ?? palette.accentDark;
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(RvmRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RvmRadii.lg),
        child: Container(
          padding: const EdgeInsets.all(RvmSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(RvmRadii.lg),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
                ),
                child: Icon(icon, color: ink, size: 20),
              ),
              const SizedBox(height: RvmSpacing.sm + 2),
              Text(title, style: text.titleSmall),
              const SizedBox(height: 3),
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

/// A list row with an icon, a title, an optional detail and a trailing arrow.
class StudentModuleTile extends StatelessWidget {
  const StudentModuleTile({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.onTap,
    this.tone,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final VoidCallback? onTap;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final ink = tone ?? palette.accentDark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(RvmRadii.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RvmSpacing.sm,
          vertical: RvmSpacing.sm + 2,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: ink.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
              ),
              child: Icon(icon, color: ink, size: 21),
            ),
            const SizedBox(width: RvmSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleSmall),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: palette.fg2),
                    ),
                  ],
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: RvmSpacing.sm),
              Icon(Icons.arrow_forward_rounded, size: 18, color: palette.fg3),
            ],
          ],
        ),
      ),
    );
  }
}
