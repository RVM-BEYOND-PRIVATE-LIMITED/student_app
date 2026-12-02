import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api/models.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/student_cards.dart';
import '../auth/bloc/auth_bloc.dart';
import '../modules/more_tab.dart';
import '../modules/community_tab.dart';
import '../modules/learn_tab.dart';
import '../profile/profile_tab.dart';
import 'home_tab.dart';
import 'student_tab_bar.dart';

/// The signed-in shell (student_app #2, item 6; Pack 03): Home, Learn,
/// Community, More and Profile. The server's stage decides what each tab
/// says, and a visitor gets no Community tab (they cannot see the forum).
/// The Alumni label comes from `Me.is_alumni`.
///
/// The jobs door is not a tab: Bada Bhai se miliye on Home and More is the
/// only way in, behind the full-fee check (Akshit, 24 Nov 2026).
///
/// rvm-ds@1 (#102): the dark app bar on top, the floating tab bar below and
/// the open tab between them. Home's app bar carries the logo and
/// "Student"; every other tab carries its own name, as the pack draws it.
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
    final account = context.select((AuthBloc bloc) => bloc.state.account);
    final alumni = account?.isAlumni ?? false;
    final visitor = account?.stage == StudentStage.visitor;
    final tabs = <_ShellTab>[
      _ShellTab(
        icon: Icons.home_outlined,
        label: l10n.tabHome,
        title: null,
        body: const HomeTab(),
      ),
      _ShellTab(
        icon: Icons.school_outlined,
        label: tr(context, 'Learn', 'लर्निंग'),
        title: tr(context, 'Learn', 'लर्निंग'),
        body: const LearnTab(),
      ),
      if (!visitor)
        _ShellTab(
          icon: Icons.chat_bubble_outline_rounded,
          label: tr(context, 'Community', 'समुदाय'),
          title: tr(context, 'Community', 'समुदाय'),
          body: const CommunityTab(),
        ),
      _ShellTab(
        icon: Icons.grid_view_outlined,
        label: l10n.tabMore,
        title: l10n.tabMore,
        body: const MoreTab(),
      ),
      _ShellTab(
        icon: Icons.person_outline_rounded,
        label: l10n.tabProfile,
        title: l10n.tabProfile,
        body: const ProfileTab(),
      ),
    ];
    final index = _index < tabs.length ? _index : 0;
    return Scaffold(
      // The shell app bar (rvm-ds@1 `.appbar`): the logo and "Student" on
      // Home, the tab's own name elsewhere; light status-bar icons come from
      // the app bar theme.
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: RvmSpacing.md,
        title: _ShellTitle(title: tabs[index].title),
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
      body: _TabBody(index: index, tabs: tabs),
      bottomNavigationBar: StudentTabBar(
        selectedIndex: index,
        onSelected: _select,
        destinations: [
          for (final tab in tabs)
            StudentTabDestination(icon: tab.icon, label: tab.label),
        ],
      ),
    );
  }

  /// The Flutter text scale an app bar title keeps within.
  static const _appBarTextScale = 1.34;
}

/// One tab of the shell: its icon and label in the bar, the app bar's title
/// (null means the logo lockup, on Home) and the body it opens.
class _ShellTab {
  const _ShellTab({
    required this.icon,
    required this.label,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String label;
  final String? title;
  final Widget body;
}

/// The app bar's title: on Home the rvm logo (60 wide, at least the logo's
/// 56) and "Student", read out together as the app's name; on the other tabs
/// the tab's own name, as the pack draws it.
class _ShellTitle extends StatelessWidget {
  const _ShellTitle({this.title});

  /// The tab's name; null on Home, which shows the logo lockup.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = title;
    if (name != null) {
      return Semantics(
        header: true,
        child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    }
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
  const _TabBody({required this.index, required this.tabs});

  final int index;
  final List<_ShellTab> tabs;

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
        child: tabs[index].body,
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
