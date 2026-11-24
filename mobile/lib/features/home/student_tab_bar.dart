import 'package:flutter/material.dart';

import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';

/// One tab of [StudentTabBar].
class StudentTabDestination {
  const StudentTabDestination({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// The signed-in shell's tab bar (rvm-ds@1 `.tabbar`): a dark shell bar
/// floating 12 px in from the sides and 4 px above the phone's own bottom
/// inset, with rounded ends (22). Each tab is 62 high, an icon over an
/// 11 px label. The open tab is the orange icon and label at 800, the
/// others the shell's muted text at 600; there is no indicator pill.
///
/// * Changing tab fades the icon and label colours over 200 ms on the
///   design system's easing; a press scales the tab to 0.97 in 120 ms, with
///   no ripple. When the phone asks for less motion both are instant.
/// * The labels follow the phone's text size. A long label (Hindi, a narrow
///   phone, large text) shrinks to fit its tab on one line, and the bar
///   grows taller when the text needs it, so nothing is cut off.
/// * Each tab is a button for the screen reader, says whether it is
///   selected and which of the tabs it is ("Tab 2 of 4"), and works from a
///   keyboard (Tab to it, Enter or Space), with a 2 px orange ring while a
///   keyboard focus is on it.
///
/// It belongs in a Scaffold's bottom slot: the body then ends at the bar's
/// top edge, so no content ever sits under it, and an open keyboard covers
/// the bar rather than lifting it over the content.
class StudentTabBar extends StatelessWidget {
  const StudentTabBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<StudentTabDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// The space between the bar and the screen's sides, and under it.
  static const sideMargin = 12.0;
  static const bottomMargin = 4.0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          sideMargin,
          0,
          sideMargin,
          bottomMargin,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: palette.shell,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(StudentRadii.xl),
            ),
          ),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            // Every tab is as tall as the tallest label needs.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _Tab(
                        destination: destinations[i],
                        index: i,
                        count: destinations.length,
                        selected: i == selectedIndex,
                        onTap: () => onSelected(i),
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

class _Tab extends StatefulWidget {
  const _Tab({
    required this.destination,
    required this.index,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final StudentTabDestination destination;
  final int index;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  bool _pressed = false;
  bool _focusRing = false;

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final label = widget.destination.label;
    final position = MaterialLocalizations.of(
      context,
    ).tabLabel(tabIndex: widget.index + 1, tabCount: widget.count);
    final base = Theme.of(context).textTheme.labelSmall ?? const TextStyle();

    final face = TweenAnimationBuilder<double>(
      tween: Tween(end: widget.selected ? 1 : 0),
      duration: still ? Duration.zero : StudentMotion.base,
      curve: StudentMotion.easing,
      builder: (context, on, _) {
        final colour = Color.lerp(palette.shellMuted, palette.accent, on)!;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.destination.icon, size: _iconSize, color: colour),
            const SizedBox(height: 4),
            // One line; a label wider than its tab shrinks to fit.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: base.copyWith(
                  fontSize: 11,
                  height: StudentType.lineHeight(11, 16, devanagari: hindi),
                  fontWeight: FontWeight.lerp(
                    FontWeight.w600,
                    FontWeight.w800,
                    on,
                  ),
                  color: colour,
                ),
              ),
            ),
          ],
        );
      },
    );

    return Semantics(
      container: true,
      button: true,
      selected: widget.selected,
      label: '$label\n$position',
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (on) => setState(() => _focusRing = on),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _press(true),
          onTapUp: (_) => _press(false),
          onTapCancel: () => _press(false),
          onTap: widget.onTap,
          child: ExcludeSemantics(
            child: AnimatedScale(
              scale: _pressed && !still ? StudentPillLayer.pressedScale : 1,
              duration: still ? Duration.zero : StudentMotion.fast,
              curve: StudentMotion.easing,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: StudentSizes.tabBar,
                ),
                // The focus ring sits 4 px inside the tab, clear of the
                // bar's rounded ends.
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: ShapeDecoration(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(StudentRadii.lg),
                        // The design system's focus orange: the bar is
                        // the dark shell in both themes, where it is 7:1.
                        side: _focusRing
                            ? BorderSide(color: palette.focus, width: 2)
                            : BorderSide.none,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: face,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The design system's tab icons are 22 px.
  static const _iconSize = 22.0;
}
