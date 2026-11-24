import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/student_theme.dart';
import '../theme/student_tokens.dart';

/// The one main action on a screen (rvm-ds@1 `.btn-primary`, "the fade"): a
/// pill filled with the orange fade, left to right, with ink text. Every
/// other button on the screen is dark, outline or text (rule 1: one orange
/// fade button per screen).
///
/// * Sizes 58, 52 (the default), 44 and 36 ([StudentButtonSize]); under 48
///   the tap still covers 48.
/// * A press scales the pill to 0.97 in 120 ms on the kit easing, with no
///   ripple; with less motion a light tint shows the press instead
///   (StudentPillLayer).
/// * Disabled ([onPressed] null): surface-2 with muted text.
/// * [busy]: the fade stays and a spinner takes the label's place (a still
///   arc when the phone asks for less motion). The button takes no taps,
///   keeps its width, and still reads its label, then "Loading".
/// * It is a [FilledButton] underneath, so focus, the keyboard and the
///   screen reader (a button, enabled or not, with its label) work as on
///   every other button.
/// * A long label wraps, centred, and the button grows to hold it (Hindi,
///   large text, a 320 px phone).
class StudentFadeButton extends StatelessWidget {
  const StudentFadeButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.iconAlignment = IconAlignment.start,
    this.size = StudentButtonSize.lg,
    this.expand = true,
    this.busy = false,
    this.focusNode,
    this.autofocus = false,
  });

  /// Called on a tap; null disables the button.
  final VoidCallback? onPressed;

  /// The label, usually a [Text].
  final Widget child;

  /// An icon beside the label, on the side [iconAlignment] names.
  final IconData? icon;
  final IconAlignment iconAlignment;

  final StudentButtonSize size;

  /// Fills the row, as the app's full-width buttons do; otherwise the
  /// button is as wide as its label.
  final bool expand;

  /// The action is running: no taps, a spinner in place of the label.
  final bool busy;

  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    Widget content = child;
    if (icon != null) {
      final glyph = Icon(icon);
      const gap = SizedBox(width: RvmSpacing.sm);
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconAlignment == IconAlignment.start) ...[glyph, gap],
          Flexible(child: content),
          if (iconAlignment == IconAlignment.end) ...[gap, glyph],
        ],
      );
    }
    content = DefaultTextStyle.merge(
      textAlign: TextAlign.center,
      child: content,
    );
    if (busy) {
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      content = Stack(
        alignment: Alignment.center,
        children: [
          // Hidden, but it keeps the width and the label for the screen
          // reader.
          Opacity(opacity: 0, alwaysIncludeSemantics: true, child: content),
          SizedBox.square(
            dimension: StudentSizes.iconMd,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: palette.onAccent,
              // No grey track ring on the fade.
              backgroundColor: Colors.transparent,
              value: still ? 0.75 : null,
              semanticsLabel: context.l10n.loading,
              // The still arc is a picture of loading, not 75 %.
              semanticsValue: still ? '' : null,
            ),
          ),
        ],
      );
    }
    return FilledButton(
      onPressed: busy ? null : onPressed,
      focusNode: focusNode,
      autofocus: autofocus,
      style: StudentButtonStyles.fade(
        context,
        size: size,
        expand: expand,
        busy: busy,
      ),
      child: content,
    );
  }
}
