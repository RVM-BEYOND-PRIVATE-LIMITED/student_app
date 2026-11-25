import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../theme/student_tokens.dart';

/// A tappable surface that is not a button look (a video card, a number in
/// the summary block). It takes the rvm-ds@1 press: while pressed it scales
/// to 0.97 in 120 ms on the design system's easing, with no ripple. When the
/// phone asks for less motion it does not scale; a light tint of [ink] shows
/// the press instead. A keyboard focus shows the same tint.
///
/// It is one button for the screen reader: the texts inside are read
/// together, or [semanticLabel] in their place.
class StudentPressable extends StatefulWidget {
  const StudentPressable({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(StudentRadii.card),
    ),
    this.ink,
    this.semanticLabel,
  });

  /// Null shows [child] with no action.
  final VoidCallback? onTap;
  final Widget child;
  final BorderRadius borderRadius;

  /// The tint's colour; the text colour when not given.
  final Color? ink;

  final String? semanticLabel;

  /// The size while pressed, against 1 at rest (the button press).
  static const pressedScale = 0.97;

  @override
  State<StudentPressable> createState() => _StudentPressableState();
}

class _StudentPressableState extends State<StudentPressable> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final ink = widget.ink ?? context.palette.fg1;
    final keyboard =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final tinted = (_pressed && still) || (_focused && keyboard);
    final card = InkWell(
      onTap: widget.onTap,
      onHighlightChanged: (value) {
        if (value != _pressed) setState(() => _pressed = value);
      },
      onFocusChange: (value) => setState(() => _focused = value),
      borderRadius: widget.borderRadius,
      splashFactory: NoSplash.splashFactory,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      // The tint sits over the content: an opaque photo block would hide
      // an ink highlight drawn on the Material under it.
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: tinted ? ink.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: widget.borderRadius,
        ),
        child: widget.child,
      ),
    );
    final label = widget.semanticLabel;
    return AnimatedScale(
      scale: _pressed && !still ? StudentPressable.pressedScale : 1,
      duration: still ? Duration.zero : StudentMotion.fast,
      curve: StudentMotion.easing,
      child: MergeSemantics(
        child: Semantics(
          button: widget.onTap != null,
          label: label,
          excludeSemantics: label != null,
          // The InkWell's own tap is left out with the rest when the label
          // replaces the content's reading.
          onTap: label != null ? widget.onTap : null,
          child: Material(type: MaterialType.transparency, child: card),
        ),
      ),
    );
  }
}

/// The photo block (rvm-ds@1 `.photo`): the photo colour at the card radius,
/// the place for a picture or a video. With nothing to show it is the plain
/// block. [child] lies over it, in the on-photo colour.
class StudentPhotoBlock extends StatelessWidget {
  const StudentPhotoBlock({super.key, required this.height, this.child});

  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.photo,
        borderRadius: BorderRadius.circular(StudentRadii.card),
      ),
      child: child == null
          ? null
          : IconTheme.merge(
              data: IconThemeData(color: palette.onPhoto),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: palette.onPhoto),
                child: child!,
              ),
            ),
    );
  }
}

/// A video to play (rvm-ds@1 video card): the photo block with the round
/// play button in its middle (52 across, the orange fade, an ink arrow),
/// then the title at 700 and a muted caption. The whole card is one button
/// with the design system's press ([StudentPressable]).
///
/// The block is about half as high as it is wide (176 on a phone), never
/// under 140 or over 280, so it keeps its shape from a 320 phone to a
/// tablet. The title and caption wrap at any text size.
class StudentVideoCard extends StatelessWidget {
  const StudentVideoCard({
    super.key,
    required this.title,
    this.caption,
    required this.onTap,
  });

  final String title;
  final String? caption;
  final VoidCallback? onTap;

  /// The play button's size.
  static const playSize = StudentPlayMark.size;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return StudentPressable(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => StudentPhotoBlock(
              height: (constraints.maxWidth / 2).clamp(140.0, 280.0),
              child: const Center(child: StudentPlayMark()),
            ),
          ),
          const SizedBox(height: RvmSpacing.sm),
          Text(title, style: text.titleSmall),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(caption!, style: text.labelSmall),
          ],
        ],
      ),
    );
  }
}

/// The round play mark of a video (rvm-ds@1 `.photo .play`): 52 across,
/// the orange fade, an ink arrow. It shows that a video plays where it
/// sits; the tap belongs to what it lies on, so it is not read out.
class StudentPlayMark extends StatelessWidget {
  const StudentPlayMark({super.key});

  static const size = 52.0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [palette.primaryFrom, palette.primaryTo],
          ),
        ),
        child: Icon(
          Icons.play_arrow_rounded,
          color: palette.onAccent,
          size: 28,
        ),
      ),
    );
  }
}
