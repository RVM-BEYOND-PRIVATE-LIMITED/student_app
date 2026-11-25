import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../theme/student_tokens.dart';
import 'headline_text.dart';

/// The working area of a screen in the rvm-ds@1 template look (`.body`):
/// the page colour under the dark app bar, 20 around and 16 between its
/// parts, in one scroll, so a small phone, large text or the open keyboard
/// scrolls it instead of overflowing. On a tablet the parts keep to
/// [maxWidth], centred, while the scroll still runs edge to edge.
///
/// Every part is built at once, also those below the fold (these screens
/// are short): a field's autofocus then reaches it at any text size, where
/// a lazy list would build it only once scrolled to.
///
/// A part with nothing to show is left out of [children] rather than given
/// as an empty box, so it leaves no gap behind.
///
/// Under a RefreshIndicator pass `AlwaysScrollableScrollPhysics` as
/// [physics], so a pull refreshes a page shorter than the screen too. With
/// [physics] given the scroll takes all the height it is given, so a pull
/// that starts on the blank space under short content refreshes as well: a
/// scroll view is otherwise only as tall as its content wherever its parent
/// lets it be smaller (the Scaffold's body, a fade's layers).
class StudentPageBody extends StatelessWidget {
  const StudentPageBody({super.key, required this.children, this.physics});

  /// The sides, top and bottom (space-5).
  static const side = 20.0;

  /// The space between the parts (space-4).
  static const gap = 16.0;

  /// The widest the parts grow.
  static const maxWidth = 640.0;

  final List<Widget> children;

  /// The scroll's physics; the platform's when null.
  final ScrollPhysics? physics;

  /// The sides for a page [width] wide: [side], or wider on a tablet so
  /// the parts keep to [maxWidth], centred.
  static double sidesFor(double width) =>
      math.max(side, (width - maxWidth) / 2);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sides = sidesFor(constraints.maxWidth);
          final scroll = SingleChildScrollView(
            physics: physics,
            padding: EdgeInsets.symmetric(horizontal: sides, vertical: side),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, child) in children.indexed) ...[
                  if (i > 0) const SizedBox(height: gap),
                  child,
                ],
              ],
            ),
          );
          if (physics == null || !constraints.hasBoundedHeight) return scroll;
          return SizedBox(height: constraints.maxHeight, child: scroll);
        },
      ),
    );
  }
}

/// A screen's one main action held under its working area (the Scaffold's
/// bottom slot), on the page colour with the page's sides (and, on a
/// tablet, the parts' width, centred), 8 above it and 16 or the phone's
/// own inset below. The page scrolls above it, so no row hides under it
/// and the action stays in reach however long the list is; an open
/// keyboard covers it rather than lifting it over the content.
class StudentBottomAction extends StatelessWidget {
  const StudentBottomAction({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sides = StudentPageBody.sidesFor(constraints.maxWidth);
        return SafeArea(
          top: false,
          minimum: EdgeInsets.fromLTRB(
            sides,
            RvmSpacing.sm,
            sides,
            RvmSpacing.md,
          ),
          child: child,
        );
      },
    );
  }
}

/// A group inside the working area whose parts sit closer (`.stack`, 12
/// apart): the fields of a form, or a screen's buttons. Each part takes the
/// full width, as the design system's full-width buttons do.
class StudentStack extends StatelessWidget {
  const StudentStack({super.key, required this.children});

  /// The space between the parts (space-3).
  static const gap = 12.0;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: gap),
          child,
        ],
      ],
    );
  }
}

/// A screen's heading in its working area (`.h2`, Outfit 22/26). It is
/// read as a heading, and it grows with the text size until its longest
/// word fills the line (HeadlineText).
class StudentHeading extends StatelessWidget {
  const StudentHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: HeadlineText(text, style: Theme.of(context).textTheme.headlineSmall),
  );
}

/// A section's heading in the working area (`.h3`, Outfit 18/22), read as a
/// heading; its words are never split at large text.
class StudentSectionTitle extends StatelessWidget {
  const StudentSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: WholeWordsText(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

/// A paragraph in the working area (`.p.muted`): body text (15/22) in the
/// muted colour, or in [color]. Its words are never split at large text.
class StudentParagraph extends StatelessWidget {
  const StudentParagraph(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => WholeWordsText(
    text,
    style: Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(color: color ?? context.palette.fg2),
  );
}

/// [main] with [end] beside it at the row's end (a list row's amount or its
/// action), or, when the row is narrower than [minWidth] or the text is
/// larger than [maxTextScale], [end] under [main], so neither is squeezed
/// into a sliver.
class StudentEndOrBelow extends StatelessWidget {
  const StudentEndOrBelow({
    super.key,
    required this.main,
    required this.end,
    this.minWidth = 240,
    this.maxTextScale = 1.5,
  });

  final Widget main;
  final Widget end;
  final double minWidth;
  final double maxTextScale;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
        if (constraints.maxWidth >= minWidth && scale <= maxTextScale) {
          return Row(
            children: [
              Expanded(child: main),
              const SizedBox(width: StudentStack.gap),
              end,
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [main, const SizedBox(height: 4), end],
        );
      },
    );
  }
}
