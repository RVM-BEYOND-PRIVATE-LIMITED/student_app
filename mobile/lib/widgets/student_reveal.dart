import 'package:flutter/material.dart';

import '../theme/student_tokens.dart';

/// Fades a part or a screen from its grey blocks to what it shows (200 ms,
/// the design system's easing); with less motion it just changes.
/// [stateKey] names the state, so the fade runs only when the state
/// changes. Home's sections, Jobs, Profile and the module screens use it.
class StudentReveal extends StatelessWidget {
  const StudentReveal({super.key, required this.stateKey, required this.child});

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
