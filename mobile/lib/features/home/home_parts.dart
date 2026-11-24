import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../theme/student_tokens.dart';

/// The pieces of the hand-drawn Home (rvm-ds@1 `student.home_shell`): the
/// summary block under the app bar, the light working area under it, and
/// a card on the shell.
abstract final class HomeLayout {
  /// The sides of the summary block and of the working area (space-5).
  static const side = 20.0;

  /// The space between the parts of a block (space-4).
  static const gap = 16.0;

  /// The widest Home's content grows on a tablet; the shell block itself
  /// still runs edge to edge.
  static const maxWidth = 640.0;
}

/// Keeps [child] to [HomeLayout.maxWidth], centred.
class HomeWidth extends StatelessWidget {
  const HomeWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: HomeLayout.maxWidth),
      child: child,
    ),
  );
}

/// The summary block (`.hero`): the shell under the app bar, its bottom
/// corners rounded (26), 8 on top, 20 at the sides and 24 below. Every part
/// after the first is a [HomeSection] (16 above it) or nothing. It is the
/// first thing in Home's scroll, so at large text or with the keyboard open
/// it scrolls away like the rest.
class HomeHero extends StatelessWidget {
  const HomeHero({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.shell,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(StudentRadii.hero),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          HomeLayout.side,
          RvmSpacing.sm,
          HomeLayout.side,
          RvmSpacing.lg,
        ),
        child: HomeWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// The working area under the summary block (`.body`): 20 around, 16
/// between its parts. Each part is a [HomeSection] or nothing (a part
/// with nothing to show builds `SizedBox.shrink()`), so a hidden part
/// leaves no gap behind.
class HomeBody extends StatelessWidget {
  const HomeBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.side,
        HomeLayout.side - HomeLayout.gap,
        HomeLayout.side,
        HomeLayout.side,
      ),
      child: HomeWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// One part of [HomeBody], with the 16 above it.
class HomeSection extends StatelessWidget {
  const HomeSection({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: HomeLayout.gap),
    child: child,
  );
}

/// A card inside the summary block (`.hero .card`): the shell's own card
/// colour at the card radius, 16 inside.
class HomeShellCard extends StatelessWidget {
  const HomeShellCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(RvmSpacing.md),
      decoration: BoxDecoration(
        color: context.palette.shellSurface,
        borderRadius: BorderRadius.circular(StudentRadii.card),
      ),
      child: child,
    );
  }
}

/// [main] with [end] beside it at the top end, as drawn; on a narrow phone
/// or at large text [end] goes under [main] instead, so neither is
/// squeezed into a sliver.
class HomeEndOrBelow extends StatelessWidget {
  const HomeEndOrBelow({super.key, required this.main, required this.end});

  final Widget main;
  final Widget end;

  /// Narrower than this, or past [_maxTextScale], [end] goes below.
  static const _minWidth = 300.0;
  static const _maxTextScale = 1.5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
        if (constraints.maxWidth >= _minWidth && scale <= _maxTextScale) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: main),
              const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
              end,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            main,
            const SizedBox(height: RvmSpacing.sm),
            end,
          ],
        );
      },
    );
  }
}
