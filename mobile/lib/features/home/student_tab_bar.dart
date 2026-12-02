import 'dart:math' as math;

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
///   no ripple. When the phone asks for less motion both are instant and a
///   press shows a light tint instead.
/// * All four labels are drawn at one size. It follows the phone's text
///   size up to [maxLabelTextScale] times the 11 px (as Flutter's own
///   NavigationBar does, beside 22 px icons that do not grow), and when the
///   longest label (Hindi, the long locale, a narrow phone) does not fit its
///   tab on one line, every label shrinks by the same amount. The bar grows
///   taller if the labels ever need it, so nothing is cut off.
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

  /// The design system's tab label size, at the phone's normal text size.
  static const labelFontSize = 11.0;

  /// How far the labels grow with the phone's text size: Flutter's own
  /// NavigationBar limit. Past it the 22 px icons would sit beside labels
  /// three times their size, and a long label would shrink anyway.
  static const maxLabelTextScale = 1.3;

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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final labelSize = constraints.hasBoundedWidth
                  ? _labelSize(
                      context,
                      constraints.maxWidth / destinations.length,
                    )
                  : _grownLabelSize(context);
              return Semantics(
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
                            labelSize: labelSize,
                            onTap: () => onSelected(i),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// 11 px grown with the phone's text size, up to [maxLabelTextScale].
  static double _grownLabelSize(BuildContext context) =>
      MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: maxLabelTextScale).scale(labelFontSize);

  /// The one size every label is drawn at in a tab [tabWidth] wide: the
  /// grown size, or less, the same for every label, when the longest one
  /// would not fit on one line. Measured at the open tab's weight (800),
  /// so a label never needs to shrink when its tab opens.
  double _labelSize(BuildContext context, double tabWidth) {
    final grown = _grownLabelSize(context);
    final room = tabWidth - 2 * (_Tab.inset + _Tab.labelGap);
    if (room <= 0) return grown;
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final base = DefaultTextStyle.of(context).style;
    double widest(double size) {
      final style = base.merge(_Tab.labelStyle(context, size, FontWeight.w800));
      var width = 0.0;
      for (final destination in destinations) {
        final painter = TextPainter(
          text: TextSpan(text: destination.label, style: style),
          textDirection: direction,
          locale: locale,
          maxLines: 1,
        )..layout();
        width = math.max(width, painter.width);
        painter.dispose();
      }
      return width;
    }

    var size = grown;
    // Text width is close to, not exactly, in proportion to its size, so
    // measure again after shrinking.
    for (var pass = 0; pass < 3; pass++) {
      final width = widest(size);
      if (width <= room) break;
      size *= room / width;
    }
    return size;
  }
}

class _Tab extends StatefulWidget {
  const _Tab({
    required this.destination,
    required this.index,
    required this.count,
    required this.selected,
    required this.labelSize,
    required this.onTap,
  });

  final StudentTabDestination destination;
  final int index;
  final int count;
  final bool selected;

  /// The label's drawn size, the same for every tab (already includes the
  /// phone's text size).
  final double labelSize;
  final VoidCallback onTap;

  /// The space between the tab's edge and its focus ring.
  static const inset = 4.0;

  /// The least space between a label and the ring on either side.
  static const labelGap = 2.0;

  /// A label's style at [size] and [weight] (the colour is set apart).
  static TextStyle labelStyle(
    BuildContext context,
    double size,
    FontWeight weight,
  ) {
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final base = Theme.of(context).textTheme.labelSmall ?? const TextStyle();
    return base.copyWith(
      fontSize: size,
      height: StudentType.lineHeight(
        StudentTabBar.labelFontSize,
        16,
        devanagari: hindi,
      ),
      fontWeight: weight,
    );
  }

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
    final label = widget.destination.label;
    final position = MaterialLocalizations.of(
      context,
    ).tabLabel(tabIndex: widget.index + 1, tabCount: widget.count);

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
            // One line at the bar's shared size, which already fits every
            // label; the FittedBox only guards against a rounding pixel.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _Tab.labelGap),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  // The size already holds the phone's text size.
                  textScaler: TextScaler.noScaling,
                  style: _Tab.labelStyle(
                    context,
                    widget.labelSize,
                    FontWeight.lerp(FontWeight.w600, FontWeight.w800, on)!,
                  ).copyWith(color: colour),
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
                  padding: const EdgeInsets.all(_Tab.inset),
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: ShapeDecoration(
                      // With less motion the press does not scale, so a
                      // light tint shows it instead (as on the pills).
                      color: _pressed && still
                          ? palette.onShell.withValues(alpha: pressTint)
                          : null,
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

  /// The press tint's strength when the phone asks for less motion (the
  /// pills' StudentPillLayer uses the same 12 %).
  static const pressTint = 0.12;
}
