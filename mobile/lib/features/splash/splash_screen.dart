import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/states.dart';

/// The splash (student_app #1): the logo while the session is restored and
/// the version checked. The router moves on once the launch state is known.
///
/// The rvm-ds@1 look (#102): the logo, the product name and today's line on
/// the flat shell. No spinner and no moving dots. The logo is there from
/// the first frame, at full strength: it carries on from the launch screen,
/// which draws the same mark before Flutter's first frame. Only the name
/// fades in, once (320 ms on the design system's easing); with less motion
/// it is simply there.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        // The flat shell: rvm-ds@1 has no gradient and no grid.
        backgroundColor: context.palette.shell,
        body: SafeArea(
          child: ScrollableCenter(
            child: Padding(
              padding: const EdgeInsets.all(RvmSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Never faded: the launch screen showed it already.
                  const RvmMark(size: 168),
                  const SizedBox(height: RvmSpacing.lg + 4),
                  const SplashNameFade(
                    // The name is part of the logo lockup: at large text on
                    // a narrow phone it shrinks to the width rather than
                    // break the word.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: StudentWordmark(size: 30),
                    ),
                  ),
                  const SizedBox(height: RvmSpacing.lg),
                  Text(
                    l10n.splashLoading,
                    textAlign: TextAlign.center,
                    // Muted text on the shell (7.19:1); fg3 is for white.
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.palette.shellMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The splash's product name: fades [child] in once, 320 ms on the design
/// system's easing (rvm-ds@1 motion `slow`), when it first shows. When the
/// phone asks for less motion it shows at once, also if that changes while
/// the fade runs. The screen reader reads [child] from the start.
class SplashNameFade extends StatefulWidget {
  const SplashNameFade({super.key, required this.child});

  final Widget child;

  @override
  State<SplashNameFade> createState() => _SplashNameFadeState();
}

class _SplashNameFadeState extends State<SplashNameFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: StudentMotion.slow,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: StudentMotion.easing,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    alwaysIncludeSemantics: true,
    child: widget.child,
  );
}
