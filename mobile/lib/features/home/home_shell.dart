import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/l10n.dart';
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
/// from `Me.is_alumni`.
///
/// rvm-ds@1 (#102): the dark app bar on top, the floating tab bar below and
/// the open tab between them. Each tab draws its own top: Home its summary
/// block, Jobs and More their name in the working area, Profile the student.
///
/// Only the selected tab is built, so the Jobs gate runs again every time
/// the tab opens, as the contract asks.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final alumni = context.select(
      (AuthBloc bloc) => bloc.state.account?.isAlumni ?? false,
    );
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
      body: _TabBody(index: _index),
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
