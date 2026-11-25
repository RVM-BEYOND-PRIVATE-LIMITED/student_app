import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';

/// A refusal that means "this part is switched off for you" (the server's
/// module switch), not a fault: the part hides instead of showing an error.
bool isSwitchedOff(Failure? failure) =>
    failure?.code == 'MODULE_OFF' || failure?.code == 'NOT_READY';

/// Runs a read that returns its refusal and throws the refusal instead, so
/// a LoadBloc shows it.
Future<T> orThrow<T>(Future<(T?, Failure?)> read) async {
  final (data, failure) = await read;
  if (failure != null) throw failure;
  if (data == null) throw const UnknownFailure();
  return data;
}

/// The pieces of the hand-drawn shell (rvm-ds@1 `student.home_shell`): on
/// Home the summary block under the app bar, and on every tab the light
/// working area, its parts and a card on the shell.
abstract final class HomeLayout {
  /// The sides of the summary block and of the working area (space-5).
  static const side = 20.0;

  /// The space between the parts of a block (space-4).
  static const gap = 16.0;

  /// The widest Home's content grows on a tablet; the shell block itself
  /// still runs edge to edge.
  static const maxWidth = 640.0;

  /// The summary block, visitor's or linked (for tests).
  static const heroKey = ValueKey('home-hero');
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

/// A section's heading in the working area (`.sect`): the h3 title and, on
/// the far side, a muted caption. When both do not fit one line the
/// caption goes under the title. At large text on a narrow phone their
/// words wrap between them, never through one ([wholeWordsScaler]); both
/// take one size, so the caption never outgrows the title.
class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle({super.key, required this.title, this.caption});

  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        var scaler = wholeWordsScaler(
          context,
          texts: [title],
          style: text.titleLarge,
          width: constraints.maxWidth,
        );
        if (caption != null) {
          scaler = smallerTextScaler(
            scaler,
            wholeWordsScaler(
              context,
              texts: [caption!],
              style: text.labelSmall,
              width: constraints.maxWidth,
            ),
          );
        }
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: RvmSpacing.sm + RvmSpacing.xs,
          runSpacing: 2,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: text.titleLarge, textScaler: scaler),
            ),
            if (caption != null)
              Text(caption!, style: text.labelSmall, textScaler: scaler),
          ],
        );
      },
    );
  }
}

/// Fades a section from its skeleton to what it shows (200 ms, the design
/// system's easing); with less motion it just changes. [stateKey] names the
/// state, so the fade runs only when the state changes.
class HomeReveal extends StatelessWidget {
  const HomeReveal({super.key, required this.stateKey, required this.child});

  final Object stateKey;
  final Widget child;

  // A plain fade with no key of its own, so the switcher keys each fade by
  // its turn. Keyed by the state, as the switcher's own fade is, a state
  // that came back twice while its copies were still fading out (a quick
  // Try again, two switches flicked) gave two layers one key, a fault.
  static Widget _fade(Widget child, Animation<double> animation) =>
      FadeTransition(opacity: animation, child: child);

  static Widget _layers(Widget? current, List<Widget> previous) => Stack(
    alignment: AlignmentDirectional.topStart,
    children: [...previous, ?current],
  );

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: still ? Duration.zero : StudentMotion.base,
      switchInCurve: StudentMotion.easing,
      switchOutCurve: StudentMotion.easing,
      transitionBuilder: _fade,
      layoutBuilder: _layers,
      child: KeyedSubtree(key: ValueKey(stateKey), child: child),
    );
  }
}

/// A tab's own title, the first thing in its working area (the hand-drawn
/// shell draws Jobs' name as the display line with a paragraph under it,
/// and More's as h1). It is read as a heading, and it grows with the text
/// size until its longest word fills the line (HeadlineText).
class TabHeading extends StatelessWidget {
  const TabHeading({
    super.key,
    required this.title,
    this.display = false,
    this.intro,
  });

  final String title;

  /// The display size (Jobs); h1 otherwise (More).
  final bool display;

  /// The paragraph under the title.
  final String? intro;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: HeadlineText(
            title,
            style: display ? text.displaySmall : text.headlineMedium,
          ),
        ),
        if (intro != null) WholeWordsText(intro!, style: text.bodyLarge),
      ],
    );
  }
}

/// A tab while it loads (the hand-drawn shell's loading state): a
/// card-sized block, a line at 70 %, a block and a line at 45 %, grey on
/// the page at the working area's sides, each line from the start edge as
/// the blocks are, read out as "Loading". It has nothing to scroll, so a
/// short screen (the keyboard open) clips it.
class TabSkeleton extends StatelessWidget {
  const TabSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget line(double share) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: share,
      child: const ShimmerBox(height: 16),
    );
    const block = ShimmerBox(height: 88, radius: StudentRadii.card);
    const gap = SizedBox(height: HomeLayout.gap);
    return Semantics(
      label: context.l10n.loading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(HomeLayout.side),
          children: [
            HomeWidth(
              child: Column(
                // A line is as wide as its share: the column must not
                // centre it.
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [block, gap, line(0.7), gap, block, gap, line(0.45)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
