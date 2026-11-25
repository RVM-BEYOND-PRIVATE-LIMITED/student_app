import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/student_cards.dart';
import '../auth/bloc/auth_bloc.dart';
import '../jobs/jobs_tab.dart';
import '../modules/more_tab.dart';
import '../profile/profile_tab.dart';
import 'home_tab.dart';
import 'student_tab_bar.dart';

/// The signed-in shell (student_app #2, item 6): Home, Jobs, More and Profile.
/// The server's stage decides what each tab says; the Alumni label comes
/// from `Me.is_alumni`. Jobs, More and Profile show the shell's summary
/// block under the app bar; Home shows its own (HomeTab).
///
/// Only the selected tab is built, so the Jobs gate runs again every time
/// the tab opens, as the contract asks.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// The summary block under the app bar on Jobs, More and Profile (for
  /// tests).
  @visibleForTesting
  static const summaryKey = ValueKey('home-shell-summary');

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;

  /// The last tab with a summary block: while the block folds away on the
  /// way to Home it keeps that tab's words.
  int _summaryIndex = 1;

  /// How open the summary block is: 1 on Jobs, More and Profile, 0 on Home
  /// (which draws its own). It runs 200 ms on the design system's easing,
  /// and jumps when the phone asks for less motion. The block is built
  /// while it is open or moving and dropped once it has folded away, so
  /// Home has nothing of it left (hence the rebuild on each status).
  late final AnimationController _fold = AnimationController(
    vsync: this,
    duration: StudentMotion.base,
  )..addStatusListener((_) => setState(() {}));

  late final CurvedAnimation _foldCurve = CurvedAnimation(
    parent: _fold,
    curve: StudentMotion.easing,
  );

  void _select(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      if (index != 0) _summaryIndex = index;
    });
    final open = index != 0;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _fold.value = open ? 1 : 0;
    } else if (open) {
      _fold.forward();
    } else {
      // reverse(), not animateTo(0): only a reverse run ends dismissed, so
      // the block is dropped once it has folded away.
      _fold.reverse();
    }
  }

  @override
  void dispose() {
    _foldCurve.dispose();
    _fold.dispose();
    super.dispose();
  }

  static const _eyebrows = <String>[
    'Your campus',
    'Placement',
    'Explore',
    'Account',
  ];
  static const _hiEyebrows = <String>[
    'आपका कैंपस',
    'प्लेसमेंट',
    'खोजें',
    'खाता',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final alumni = context.select(
      (AuthBloc bloc) => bloc.state.account?.isAlumni ?? false,
    );
    final titles = [l10n.tabHome, l10n.tabJobs, l10n.tabMore, l10n.tabProfile];
    final subtitles = [
      tr(
        context,
        'Classes, fees and everything due today',
        'कक्षाएँ, फीस और आज के काम',
      ),
      tr(
        context,
        'See jobs and campus drives open to you',
        'अपने लिए खुली नौकरियाँ और कैंपस ड्राइव',
      ),
      tr(
        context,
        'All your campus services in one place',
        'आपकी सभी कैंपस सेवाएँ एक जगह',
      ),
      tr(
        context,
        'Your details, language and preferences',
        'आपकी जानकारी, भाषा और पसंद',
      ),
    ];
    return Scaffold(
      // The shell app bar (rvm-ds@1 `.appbar`): the logo and "Student" on
      // the shell, 56 high, light status-bar icons (the app bar theme).
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: RvmSpacing.md,
        title: const _ShellTitle(),
        actions: [
          if (alumni)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              // The app bar keeps its title's text size within 1.34 times
              // so the bar stays 56 high; the pill beside it does the same.
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: _appBarTextScale,
                child: StudentPill(
                  label: l10n.alumniLabel,
                  color: context.palette.onShell,
                  background: context.palette.shellSurface2,
                ),
              ),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Home draws its own summary block, the first thing in its
          // scroll (the hand-drawn Home), so the shell's block shows on the
          // other tabs only. On the way to Home it keeps the last tab's
          // words while it folds away.
          final shown = _summaryIndex;
          return Column(
            children: [
              // At most 40 % of the space, so large text or an open keyboard
              // still leaves room for the tab; past that it scrolls. It
              // slides out from under the app bar and back up into it with
              // the tab change, its rounded foot leading (200 ms); with less
              // motion it just changes.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * _summaryShare,
                ),
                child: _fold.isDismissed
                    ? const SizedBox(width: double.infinity)
                    : ExcludeSemantics(
                        // Folding away on the way to Home, it is not read.
                        excluding: _index == 0,
                        child: SizeTransition(
                          sizeFactor: _foldCurve,
                          axisAlignment: 1,
                          child: _ShellSummary(
                            key: HomeShell.summaryKey,
                            eyebrow: tr(
                              context,
                              _eyebrows[shown],
                              _hiEyebrows[shown],
                            ),
                            title: titles[shown],
                            subtitle: subtitles[shown],
                          ),
                        ),
                      ),
              ),
              Expanded(child: _TabBody(index: _index)),
            ],
          );
        },
      ),
      bottomNavigationBar: StudentTabBar(
        selectedIndex: _index,
        onSelected: _select,
        destinations: [
          StudentTabDestination(icon: Icons.home_outlined, label: l10n.tabHome),
          StudentTabDestination(
            icon: Icons.work_outline_rounded,
            label: l10n.tabJobs,
          ),
          StudentTabDestination(
            icon: Icons.grid_view_outlined,
            label: l10n.tabMore,
          ),
          StudentTabDestination(
            icon: Icons.person_outline_rounded,
            label: l10n.tabProfile,
          ),
        ],
      ),
    );
  }

  /// Flutter's own limit for an app bar title's text size.
  static const _appBarTextScale = 1.34;

  /// The summary block's largest share of the space under the app bar.
  static const _summaryShare = 0.4;
}

/// The app bar's title: the rvm logo (60 wide, at least the logo's 56) and
/// "Student", read out together as the app's name.
class _ShellTitle extends StatelessWidget {
  const _ShellTitle();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      header: true,
      label: l10n.appTitle,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RvmMark(size: 60),
          const SizedBox(width: RvmSpacing.md),
          Flexible(
            child: Text(
              l10n.brandStudent,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The summary block under the app bar (rvm-ds@1 `.hero`): the shell, the
/// rounded bottom (26), today's eyebrow, title and line for the open tab.
/// The words cross-fade and the block eases to its new height when the tab
/// changes (200 ms), instantly when the phone asks for less motion.
class _ShellSummary extends StatelessWidget {
  const _ShellSummary({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final words = Column(
      // A new tab's words replace the old ones.
      key: ValueKey(title),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: text.labelSmall?.copyWith(
            color: palette.shellMuted,
            // Spaced capitals in English; Hindi has no capitals, and
            // spacing pulls its joined letters apart.
            letterSpacing: hindi ? 0 : 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text(
            title,
            style: text.headlineMedium?.copyWith(color: palette.onShell),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: text.bodySmall?.copyWith(color: palette.shellMuted),
        ),
      ],
    );
    // The block is the lower half of the shell's top bar: its words grow
    // with the phone's text size up to the app bar title's limit, so a
    // large text size leaves room for the tab under it.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _HomeShellState._appBarTextScale,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.shell,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(StudentRadii.hero),
          ),
        ),
        child: SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            primary: false,
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              _side,
              RvmSpacing.sm,
              _side,
              RvmSpacing.lg,
            ),
            // With less motion the words just change (an AnimatedSize with
            // no duration would re-lay itself out mid-layout).
            child: still
                ? words
                : AnimatedSize(
                    duration: StudentMotion.base,
                    curve: StudentMotion.easing,
                    alignment: AlignmentDirectional.topStart,
                    child: AnimatedSwitcher(
                      duration: StudentMotion.base,
                      switchInCurve: StudentMotion.easing,
                      switchOutCurve: StudentMotion.easing,
                      // No key on the fade: a quick switch back and forth can
                      // bring the same words in while they are still going
                      // out.
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      layoutBuilder: (current, previous) => Stack(
                        alignment: AlignmentDirectional.topStart,
                        children: [...previous, if (current != null) current],
                      ),
                      child: words,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  /// The block's sides (the design system's space-5).
  static const _side = 20.0;
}

/// The open tab. Only that tab is built, so the Jobs gate runs again every
/// time Jobs opens; a new tab is a new widget.
///
/// A tab change is a fade-through (200 ms, the design system's easing): the
/// old tab fades out in the first third and takes no taps and says nothing
/// to the screen reader meanwhile, then the new one fades in and rises
/// 12 px into place. When the phone asks for less motion it just appears.
class _TabBody extends StatelessWidget {
  const _TabBody({required this.index});

  final int index;

  // Both tabs fill the space as the tab alone did inside Expanded (the
  // switcher's own Stack lays them out loosely and centred, so a tab
  // shorter than the space would float in the middle on a tablet).
  static Widget _fill(Widget? current, List<Widget> previous) => Stack(
    fit: StackFit.expand,
    children: [...previous, if (current != null) current],
  );

  // One function, not a new closure per build, so the switcher does not
  // rebuild every transition each time the shell rebuilds.
  static Widget _fadeThrough(Widget child, Animation<double> animation) =>
      DualTransitionBuilder(
        animation: animation,
        forwardBuilder: (context, coming, child) =>
            _ComingIn(animation: coming, child: child),
        reverseBuilder: (context, going, child) =>
            _GoingOut(animation: going, child: child),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: still ? Duration.zero : StudentMotion.base,
      transitionBuilder: _fadeThrough,
      layoutBuilder: _fill,
      child: KeyedSubtree(
        key: ValueKey(index),
        child: switch (index) {
          1 => const JobsTab(),
          2 => const MoreTab(),
          3 => const ProfileTab(),
          _ => const HomeTab(),
        },
      ),
    );
  }
}

class _ComingIn extends AnimatedWidget {
  const _ComingIn({required Animation<double> animation, this.child})
    : super(listenable: animation);

  final Widget? child;

  /// How far the new tab rises into place.
  static const _rise = 12.0;

  /// It comes in over the last 70 % of the change.
  static const _curve = Interval(0.3, 1, curve: StudentMotion.easing);

  @override
  Widget build(BuildContext context) {
    final t = _curve.transform((listenable as Animation<double>).value);
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, (1 - t) * _rise),
        child: child,
      ),
    );
  }
}

class _GoingOut extends AnimatedWidget {
  const _GoingOut({required Animation<double> animation, this.child})
    : super(listenable: animation);

  final Widget? child;

  /// It is gone after the first 30 % of the change.
  static const _curve = Interval(0, 0.3, curve: StudentMotion.easing);

  @override
  Widget build(BuildContext context) {
    final value = (listenable as Animation<double>).value;
    final t = _curve.transform(value);
    final leaving = value > 0;
    return IgnorePointer(
      ignoring: leaving,
      child: ExcludeSemantics(
        excluding: leaving,
        child: Opacity(opacity: 1 - t, child: child),
      ),
    );
  }
}
