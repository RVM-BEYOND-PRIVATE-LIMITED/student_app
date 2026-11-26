import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'student_tokens.dart';

/// The student app's type scale: rvm-ds@1's (student_app #102) on
/// Material's text-theme roles. Headings are Outfit, all other text Inter,
/// and Noto Sans Devanagari draws Hindi in every family (the fallback).
///
/// | Role | rvm-ds@1 | Font, size/line, weight, tracking |
/// | --- | --- | --- |
/// | displaySmall | display | Outfit 40/44, 600, -0.02 em |
/// | headlineMedium | h1 | Outfit 28/32, 600, -0.02 em |
/// | headlineSmall | h2 | Outfit 22/26, 600, -0.02 em |
/// | titleLarge | h3 | Outfit 18/22, 600, -0.01 em |
/// | titleMedium, titleSmall | body, strong | Inter 15/22, 700 |
/// | bodyLarge, bodyMedium | body | Inter 15/22, 500 |
/// | bodySmall | body-sm | Inter 13/19, 500, muted |
/// | labelLarge | button | Inter 15/22, 700 |
/// | labelMedium | label | Inter 13/16, 700, muted |
/// | labelSmall | caption | Inter 12/16, 600, muted |
///
/// rvm-ds@1's type scale has no 14 px step, so Material's medium roles take
/// its body size; a strong line (a card's heading, a list row's title) is
/// body at 700. (rvm-ds@1 sets 14 px on two components only, the medium
/// button and the tabs; they are not type-scale roles.)
///
/// Hindi needs more room than English: Devanagari vowel signs rise above
/// the letters and below the line. A Hindi theme therefore uses taller
/// lines and no tight letter spacing (it would crowd joined letters).
abstract final class StudentType {
  static TextTheme textTheme({
    required bool devanagari,
    StudentPalette? palette,
  }) {
    final p = palette ?? StudentPalette.light;

    // Size and line in logical pixels and tracking in em, as the design
    // system gives them.
    TextStyle style(
      String family,
      double size,
      double line,
      FontWeight weight, {
      double tracking = 0,
      Color? color,
    }) => TextStyle(
      fontFamily: family,
      fontFamilyFallback: StudentFonts.fallback,
      fontSize: size,
      fontWeight: weight,
      height: lineHeight(size, line, devanagari: devanagari),
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: devanagari ? 0 : tracking * size,
      color: color ?? p.fg1,
    );

    const display = StudentFonts.display;
    const sans = StudentFonts.sans;
    return TextTheme(
      displaySmall: style(display, 40, 44, FontWeight.w600, tracking: -0.02),
      headlineMedium: style(display, 28, 32, FontWeight.w600, tracking: -0.02),
      headlineSmall: style(display, 22, 26, FontWeight.w600, tracking: -0.02),
      titleLarge: style(display, 18, 22, FontWeight.w600, tracking: -0.01),
      titleMedium: style(sans, 15, 22, FontWeight.w700),
      titleSmall: style(sans, 15, 22, FontWeight.w700),
      bodyLarge: style(sans, 15, 22, FontWeight.w500),
      bodyMedium: style(sans, 15, 22, FontWeight.w500),
      bodySmall: style(sans, 13, 19, FontWeight.w500, color: p.fg2),
      labelLarge: style(sans, 15, 22, FontWeight.w700),
      labelMedium: style(sans, 13, 16, FontWeight.w700, color: p.fg2),
      labelSmall: style(sans, 12, 16, FontWeight.w600, color: p.fg2),
    );
  }

  /// The line height, as a multiple of [size], for a [line] the design
  /// system gives in logical pixels. Hindi takes a taller line.
  static double lineHeight(
    double size,
    double line, {
    required bool devanagari,
  }) => devanagari ? math.max(line / size + 0.1, 1.4) : line / size;

  /// Numbers that must line up and technical values (request ids,
  /// versions, addresses) in JetBrains Mono: the design system's mono,
  /// caption size, 700.
  ///
  /// The line height (16/12, the caption's) is a local choice: the kit's
  /// `.mono` sets only the family, the caption size and 700, and takes its
  /// line from the text around it; a DataText stands alone, so it takes
  /// the caption's line, at the caption's size (DataText's 12).
  static TextStyle data({
    double size = 12,
    Color? color,
    StudentPalette? palette,
  }) => TextStyle(
    fontFamily: StudentFonts.mono,
    fontFamilyFallback: StudentFonts.fallback,
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 16 / 12,
    color: color ?? (palette ?? StudentPalette.light).fg1,
  );
}

/// The four rvm-ds@1 button heights (`.btn-sm`, `.btn-md`, `.btn`,
/// `.btn-xl`): 36 small, 44 secondary, 52 standard and 58 for the main
/// action in a summary block, each with its label size. Under 48 the button
/// still takes a 48 px tap (Material's padded tap target).
enum StudentButtonSize {
  sm(StudentSizes.controlSm, 13),
  md(StudentSizes.controlMd, 14),
  lg(StudentSizes.controlLg, 15),
  xl(StudentSizes.controlXl, 17);

  const StudentButtonSize(this.height, this.fontSize);

  final double height;
  final double fontSize;

  /// The space either side of the label: 12 on the small button, 20 on the
  /// others (the design system's space-3 and space-5).
  double get sidePadding => this == StudentButtonSize.sm
      ? RvmSpacing.sm + RvmSpacing.xs
      : RvmSpacing.md + RvmSpacing.xs;

  /// The label: the button text style at this size. Every size keeps the
  /// button style's line (22 px, taller in Hindi), as the kit's buttons
  /// take the body line whatever their font size.
  TextStyle? labelStyle(TextTheme text) {
    final base = text.labelLarge;
    if (base == null) return null;
    final line = (base.height ?? 1) * (base.fontSize ?? fontSize);
    return base.copyWith(fontSize: fontSize, height: line / fontSize);
  }
}

/// What every rvm-ds@1 button draws under its label (it is the
/// [ButtonStyle.backgroundBuilder] of the app's buttons): the pill's fill or
/// fade and its border, and the press.
///
/// A press scales the whole pill to [pressedScale] in 120 ms on the design
/// system's easing (the rvm-ds@1 button press), with no ripple. When the
/// phone asks for less motion there is no scale; a light tint of the label
/// colour shows the press instead, so a tap is still seen. A keyboard or
/// switch-access focus draws a 2 px ring in the label colour just inside
/// the edge, which reads on every fill. The ring follows the phone moving
/// between touch and a keyboard, also while the focus stays put.
///
/// The label colour is the one the button resolves for its state (its
/// Material's text style), so a screen's own `foregroundColor` (a text
/// button on the shell app bar) moves the ring and the tint with the label.
///
/// The pill paints its own colour (the button's Material is transparent) so
/// that the colour scales with it. Its corners are [radius], half the
/// button's one-line height: a one-line button is a full pill
/// (`radius.full`), and a label that wraps to more lines (large text, a
/// narrow phone) keeps the same corners instead of growing round ends that
/// would cut into it.
class StudentPillLayer extends StatefulWidget {
  const StudentPillLayer({
    super.key,
    required this.states,
    required this.radius,
    required this.child,
    this.ink,
    this.color,
    this.gradient,
    this.side = BorderSide.none,
  }) : assert(color == null || gradient == null);

  /// The pill's size while pressed, against 1 at rest.
  static const pressedScale = 0.97;

  /// The button's states (pressed, focused, disabled).
  final Set<WidgetState> states;

  /// The colour of the focus ring and the reduce-motion press tint. Null
  /// (as the app's button styles leave it) takes the label colour the
  /// button resolves for its state.
  final Color? ink;

  /// The corner radius: half the button's one-line height.
  final double radius;

  /// A flat fill, or none (a text button).
  final Color? color;

  /// The fade, in place of [color].
  final Gradient? gradient;

  final BorderSide side;
  final Widget? child;

  @override
  State<StudentPillLayer> createState() => _StudentPillLayerState();
}

class _StudentPillLayerState extends State<StudentPillLayer> {
  // The button's focused state does not change when the phone moves
  // between touch and a keyboard, so the ring listens for that itself (as
  // Material's InkWell does for its focus highlight).
  late FocusHighlightMode _highlight;

  @override
  void initState() {
    super.initState();
    _highlight = FocusManager.instance.highlightMode;
    FocusManager.instance.addHighlightModeListener(_highlightChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_highlightChanged);
    super.dispose();
  }

  void _highlightChanged(FocusHighlightMode mode) {
    if (mounted && mode != _highlight) setState(() => _highlight = mode);
  }

  @override
  Widget build(BuildContext context) {
    final StudentPillLayer(:states, :radius, :color, :gradient, :side, :child) =
        widget;
    // The button's Material carries its resolved label colour as the text
    // style, so this is the colour the label is drawn in.
    final ink =
        widget.ink ??
        DefaultTextStyle.of(context).style.color ??
        context.palette.fg1;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pressed = states.contains(WidgetState.pressed);
    final ring =
        states.contains(WidgetState.focused) &&
        _highlight == FocusHighlightMode.traditional;

    Widget pill = DecoratedBox(
      decoration: ShapeDecoration(
        color: color,
        gradient: gradient,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: side,
        ),
      ),
      child: child,
    );
    if (pressed && reduceMotion) {
      pill = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          color: ink.withValues(alpha: 0.12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
        child: pill,
      );
    }
    if (ring) {
      pill = Stack(
        fit: StackFit.passthrough,
        children: [
          pill,
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(radius - 3),
                      side: BorderSide(color: ink, width: 2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return AnimatedScale(
      scale: pressed && !reduceMotion ? StudentPillLayer.pressedScale : 1,
      duration: reduceMotion ? Duration.zero : StudentMotion.fast,
      curve: StudentMotion.easing,
      child: pill,
    );
  }
}

/// The rvm-ds@1 button looks as [ButtonStyle]s for Material's buttons:
/// pills, no ripple, the press scale of [StudentPillLayer], and when
/// disabled surface-2 with muted text.
///
/// The theme already gives [FilledButton] the dark pill, [OutlinedButton]
/// the outline pill and [TextButton] the text button, all at 52 (48 for
/// text). Use these for another size or look:
/// `OutlinedButton(style: StudentButtonStyles.dangerOutline(context), ...)`.
///
/// The pill paints its own fill, so a per-button `styleFrom(backgroundColor:
/// ...)` or `side:` (or the same in a `ButtonStyle(...)` or a `.copyWith`
/// of one of these looks) does not show on a filled or outlined button: use
/// one of these looks instead (guards/button_overrides_test.dart). A
/// button's own `foregroundColor` is fine: the focus ring and the press
/// tint follow the label colour.
abstract final class StudentButtonStyles {
  /// The dark pill (`.btn-dark`): ink with cream text on light, the reverse
  /// on dark.
  static ButtonStyle dark(
    BuildContext context, {
    StudentButtonSize size = StudentButtonSize.lg,
    bool expand = true,
  }) => _dark(
    context.palette,
    Theme.of(context).textTheme,
    size: size,
    expand: expand,
  );

  /// The outline pill (`.btn-outline`): the card grey with a hairline.
  static ButtonStyle outline(
    BuildContext context, {
    StudentButtonSize size = StudentButtonSize.lg,
    bool expand = true,
  }) => _outline(
    context.palette,
    Theme.of(context).textTheme,
    size: size,
    expand: expand,
  );

  /// The dark pill inside the summary block (`.hero .btn-dark`): on the
  /// near-black shell the dark pill turns over, so it is the shell's cream
  /// with shell-black text, a light pill, in both themes.
  static ButtonStyle darkOnShell(
    BuildContext context, {
    StudentButtonSize size = StudentButtonSize.lg,
    bool expand = true,
  }) {
    final palette = context.palette;
    return _pill(
      palette: palette,
      textStyle: size.labelStyle(Theme.of(context).textTheme),
      ink: palette.shell,
      fill: palette.onShell,
      minimumSize: _minimum(size, expand),
      padding: _padding(size),
    );
  }

  /// The outline pill inside the summary block (`.hero .btn-outline`): the
  /// shell's own card colour with its hairline, and cream text.
  static ButtonStyle outlineOnShell(
    BuildContext context, {
    StudentButtonSize size = StudentButtonSize.lg,
    bool expand = true,
  }) {
    final palette = context.palette;
    return _pill(
      palette: palette,
      textStyle: size.labelStyle(Theme.of(context).textTheme),
      ink: palette.onShell,
      fill: palette.shellSurface,
      side: BorderSide(color: palette.shellBorder),
      minimumSize: _minimum(size, expand),
      padding: _padding(size),
    );
  }

  /// The danger outline (`.btn-danger-outline`): crimson text and a 1.5 px
  /// crimson border on the page colour, for a step that cannot be undone.
  static ButtonStyle dangerOutline(
    BuildContext context, {
    StudentButtonSize size = StudentButtonSize.lg,
    bool expand = true,
  }) {
    final palette = context.palette;
    return _pill(
      palette: palette,
      textStyle: size.labelStyle(Theme.of(context).textTheme),
      ink: palette.danger,
      fill: palette.bg,
      side: BorderSide(color: palette.danger, width: 1.5),
      minimumSize: _minimum(size, expand),
      padding: _padding(size),
    );
  }

  /// The orange fade (`.btn-primary`, "the fade": primary-from to
  /// primary-to, left to right, ink text) for the one main action on a
  /// screen; StudentFadeButton (lib/widgets/fade_button.dart) wears it.
  /// [busy] keeps the fade while the action runs, although the button takes
  /// no taps.
  static ButtonStyle fade(
    BuildContext context, {
    StudentButtonSize size = StudentButtonSize.lg,
    bool expand = true,
    bool busy = false,
  }) {
    final palette = context.palette;
    return _pill(
      palette: palette,
      textStyle: size.labelStyle(Theme.of(context).textTheme),
      ink: palette.onAccent,
      gradient: LinearGradient(
        colors: [palette.primaryFrom, palette.primaryTo],
      ),
      minimumSize: _minimum(size, expand),
      padding: _padding(size),
      keepLookWhenDisabled: busy,
    );
  }

  static ButtonStyle _dark(
    StudentPalette palette,
    TextTheme text, {
    StudentButtonSize size = StudentButtonSize.lg,
    bool expand = true,
  }) => _pill(
    palette: palette,
    textStyle: size.labelStyle(text),
    ink: palette.onSecondary,
    fill: palette.secondary,
    minimumSize: _minimum(size, expand),
    padding: _padding(size),
  );

  static ButtonStyle _outline(
    StudentPalette palette,
    TextTheme text, {
    StudentButtonSize size = StudentButtonSize.lg,
    bool expand = true,
  }) => _pill(
    palette: palette,
    textStyle: size.labelStyle(text),
    ink: palette.fg1,
    fill: palette.surface,
    side: BorderSide(color: palette.border),
    minimumSize: _minimum(size, expand),
    padding: _padding(size),
  );

  /// `.btn-text`: no fill, the label underlined, 48 high (the tap target),
  /// 8 either side. Its colour is `accentDark`: ink on light (orange is
  /// never small text on white), the orange on dark ("links on dark").
  static ButtonStyle _text(StudentPalette palette, TextTheme text) => _pill(
    palette: palette,
    textStyle: text.labelLarge?.copyWith(decoration: TextDecoration.underline),
    ink: palette.accentDark,
    minimumSize: const Size(StudentSizes.tapMin, StudentSizes.tapMin),
    padding: const EdgeInsets.symmetric(
      horizontal: RvmSpacing.sm,
      vertical: _labelGap,
    ),
  );

  /// An expanded button fills its row, as every full-width button in the
  /// app does today; otherwise it is as wide as its label.
  static Size _minimum(StudentButtonSize size, bool expand) => expand
      ? Size.fromHeight(size.height)
      : Size(StudentSizes.tapMin, size.height);

  /// The space above and below the label. The minimum height keeps a
  /// one-line button at its size; 6 leaves room around a label that wraps
  /// and still fits a one-line Hindi label (a 23.5 px line) in the 36 px
  /// small button.
  static const _labelGap = 6.0;

  static EdgeInsets _padding(StudentButtonSize size) =>
      EdgeInsets.symmetric(horizontal: size.sidePadding, vertical: _labelGap);

  static ButtonStyle _pill({
    required StudentPalette palette,
    required TextStyle? textStyle,
    required Color ink,
    required Size minimumSize,
    required EdgeInsetsGeometry padding,
    Color? fill,
    Gradient? gradient,
    BorderSide side = BorderSide.none,
    bool keepLookWhenDisabled = false,
  }) {
    bool off(Set<WidgetState> states) =>
        states.contains(WidgetState.disabled) && !keepLookWhenDisabled;
    final filled = fill != null || gradient != null;
    final radius = minimumSize.height / 2;
    return ButtonStyle(
      textStyle: WidgetStatePropertyAll(textStyle),
      // No iconColor: an icon takes the label colour, also when a button
      // sets its own foregroundColor.
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => off(states) ? palette.fg2 : ink,
      ),
      // The pill paints the colour (StudentPillLayer), so it scales with
      // the press; the Material under it stays clear.
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      side: const WidgetStatePropertyAll(BorderSide.none),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      minimumSize: WidgetStatePropertyAll(minimumSize),
      padding: WidgetStatePropertyAll(padding),
      iconSize: const WidgetStatePropertyAll(18),
      splashFactory: NoSplash.splashFactory,
      // The layer draws its focus ring and press tint in the resolved label
      // colour (foregroundColor above, or a screen's own).
      backgroundBuilder: (context, states, child) {
        final disabled = off(states);
        return StudentPillLayer(
          states: states,
          radius: radius,
          // A disabled pill is surface-2 (`.btn[disabled]`); a text button
          // has no fill to grey.
          color: disabled ? (filled ? palette.surface2 : null) : fill,
          gradient: disabled ? null : gradient,
          side: side,
          child: child,
        );
      },
    );
  }
}

/// A screen change (rvm-ds@1: a 200 ms slide on the design system's
/// easing). The new screen comes in from the end side and the one under it
/// moves a quarter of the way out; a pop runs it back on the same easing.
/// When the phone asks for less motion the screen just appears.
class StudentPageTransitionsBuilder extends PageTransitionsBuilder {
  const StudentPageTransitionsBuilder();

  @override
  Duration get transitionDuration => StudentMotion.base;

  @override
  Duration get reverseTransitionDuration => StudentMotion.base;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _StudentSlide(
    animation: animation,
    secondaryAnimation: secondaryAnimation,
    child: child,
  );
}

class _StudentSlide extends StatefulWidget {
  const _StudentSlide({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  State<_StudentSlide> createState() => _StudentSlideState();
}

class _StudentSlideState extends State<_StudentSlide> {
  static final _comeIn = Tween(begin: const Offset(1, 0), end: Offset.zero);
  static final _moveOut = Tween(
    begin: Offset.zero,
    end: const Offset(-0.25, 0),
  );

  late CurvedAnimation _in;
  late CurvedAnimation _out;

  CurvedAnimation _curve(Animation<double> parent) => CurvedAnimation(
    parent: parent,
    curve: StudentMotion.easing,
    reverseCurve: StudentMotion.easing.flipped,
  );

  @override
  void initState() {
    super.initState();
    _in = _curve(widget.animation);
    _out = _curve(widget.secondaryAnimation);
  }

  @override
  void didUpdateWidget(_StudentSlide old) {
    super.didUpdateWidget(old);
    if (old.animation != widget.animation) {
      _in.dispose();
      _in = _curve(widget.animation);
    }
    if (old.secondaryAnimation != widget.secondaryAnimation) {
      _out.dispose();
      _out = _curve(widget.secondaryAnimation);
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }
    final direction = Directionality.of(context);
    return SlideTransition(
      position: _in.drive(_comeIn),
      textDirection: direction,
      child: SlideTransition(
        position: _out.drive(_moveOut),
        textDirection: direction,
        child: widget.child,
      ),
    );
  }
}

/// The student app's theme (student_app #1, #57 and #102): the rvm-ds@1
/// tokens and components laid on core_ui's `RvmTheme` structure. Light is
/// the default; in Dark the working area turns dark under a still darker
/// shell.
abstract final class StudentTheme {
  /// The light theme for a language: Hindi gets the Devanagari type scale.
  static ThemeData forLanguageCode(String languageCode) =>
      light(devanagari: languageCode == 'hi');

  static ThemeData light({bool devanagari = false}) =>
      _build(StudentPalette.light, Brightness.light, devanagari);

  static ThemeData dark({bool devanagari = false}) =>
      _build(StudentPalette.dark, Brightness.dark, devanagari);

  /// A modal bottom sheet's motion (rvm-ds@1: 320 ms), or none when the
  /// phone asks for less motion. Material's theme has no sheet duration,
  /// so each sheet passes this:
  /// `showModalBottomSheet(sheetAnimationStyle: StudentTheme.sheetAnimation(context), ...)`.
  static AnimationStyle sheetAnimation(BuildContext context) =>
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: StudentMotion.slow,
          reverseDuration: StudentMotion.slow,
        );

  static ThemeData _build(
    StudentPalette palette,
    Brightness brightness,
    bool devanagari,
  ) {
    final ink = palette.fg1;
    final muted = palette.fg2;
    final canvas = palette.bg;
    final card = palette.surface;
    final line = palette.border;
    final primary = palette.accent;
    final onPrimary = palette.onAccent;
    // What shows a control's state (a ticked box, a chosen radio, the
    // focused field's line and label, the cursor) needs 3:1 on its ground
    // (WCAG 1.4.11), and a label 4.5:1. The orange is 2.74:1 on white, so
    // these take the focus ring instead of colorScheme.primary: ink on
    // light, the orange on dark (provisional, Q-S5). The design system's
    // own check box border and chosen chip are ink.
    final indicator = palette.focusRing;
    final onIndicator = palette.onFocusRing;
    bool disabled(Set<WidgetState> states) =>
        states.contains(WidgetState.disabled);
    bool chosen(Set<WidgetState> states) =>
        states.contains(WidgetState.selected) &&
        !disabled(states) &&
        !states.contains(WidgetState.error);
    // A control at rest, neither chosen, disabled nor in error.
    bool atRest(Set<WidgetState> states) =>
        !states.contains(WidgetState.selected) &&
        !disabled(states) &&
        !states.contains(WidgetState.error);
    // Disabled and error labels keep Material's faded and danger colours.
    final fieldLabel = WidgetStateTextStyle.resolveWith(
      (states) =>
          states.contains(WidgetState.focused) &&
              !disabled(states) &&
              !states.contains(WidgetState.error)
          ? TextStyle(color: indicator)
          : const TextStyle(),
    );

    final base = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    );
    final scheme = base.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: palette.accentTint,
      onPrimaryContainer: palette.accentDark,
      secondary: palette.navy,
      onSecondary: palette.white,
      secondaryContainer: palette.surface2,
      onSecondaryContainer: ink,
      tertiary: palette.info,
      surface: canvas,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHigh: palette.surface2,
      surfaceContainerHighest: palette.surface2,
      outline: palette.outline,
      outlineVariant: line,
      error: palette.danger,
      onError: palette.onDanger,
      errorContainer: palette.dangerSoft,
      onErrorContainer: palette.danger,
    );

    final text = StudentType.textTheme(
      devanagari: devanagari,
      palette: palette,
    );

    // `.input`: 56 high, radius 16, the card grey with a 1 px hairline.
    OutlineInputBorder field(Color colour, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(StudentRadii.field),
          borderSide: BorderSide(color: colour, width: width),
        );

    // `.chip`: 13 px at 700 (the label role). A chip resolves its label's
    // colour by state, not the whole style.
    final chipLabel = (text.labelMedium ?? const TextStyle()).copyWith(
      color: WidgetStateColor.resolveWith(
        (states) => disabled(states)
            ? muted
            : states.contains(WidgetState.selected)
            ? palette.onSecondary
            : ink,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: StudentFonts.sans,
      fontFamilyFallback: StudentFonts.fallback,
      colorScheme: scheme,
      textTheme: text,
      extensions: [palette],
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      visualDensity: VisualDensity.standard,
      // `.appbar`: the shell, 56 high, title Inter 17/22 at 700 and icons in
      // the shell's text colour, light status-bar icons, in both themes.
      appBarTheme: AppBarTheme(
        backgroundColor: palette.shell,
        foregroundColor: palette.onShell,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: StudentSizes.appBar,
        centerTitle: false,
        titleTextStyle: text.titleMedium?.copyWith(
          fontSize: 17,
          height: StudentType.lineHeight(17, 22, devanagari: devanagari),
          color: palette.onShell,
        ),
        iconTheme: IconThemeData(
          color: palette.onShell,
          size: StudentSizes.iconLg,
        ),
        actionsIconTheme: IconThemeData(
          color: palette.onShell,
          size: StudentSizes.iconLg,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      // `.card`: the card grey, radius 18, no border and no shadow.
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudentRadii.card),
        ),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: StudentButtonStyles._dark(palette, text),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: StudentButtonStyles._outline(palette, text),
      ),
      textButtonTheme: TextButtonThemeData(
        style: StudentButtonStyles._text(palette, text),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: card,
        constraints: const BoxConstraints(minHeight: StudentSizes.field),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: RvmSpacing.md,
          vertical: RvmSpacing.md,
        ),
        border: field(line),
        enabledBorder: field(line),
        disabledBorder: field(line),
        focusedBorder: field(indicator, width: 2),
        errorBorder: field(palette.danger),
        focusedErrorBorder: field(palette.danger, width: 2),
        floatingLabelStyle: fieldLabel,
        labelStyle: fieldLabel,
        hintStyle: text.bodyLarge?.copyWith(color: muted),
        helperStyle: text.bodySmall,
        errorStyle: text.bodySmall?.copyWith(color: palette.danger),
        prefixIconColor: muted,
        suffixIconColor: muted,
      ),
      // `.chip`: 36 high, a pill with a hairline on the page colour; chosen
      // is the dark pill. No tick: the fill shows the choice.
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith(
          (states) => disabled(states)
              ? palette.surface2
              : states.contains(WidgetState.selected)
              ? palette.secondary
              : canvas,
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected) && !disabled(states)
                ? palette.secondary
                : line,
          ),
        ),
        shape: const StadiumBorder(),
        labelStyle: chipLabel,
        secondaryLabelStyle: chipLabel,
        showCheckmark: false,
        checkmarkColor: palette.onSecondary,
        // 9 + the 16 px label + 9, and the 1 px border each side: 36.
        padding: const EdgeInsets.symmetric(
          horizontal: RvmSpacing.sm + RvmSpacing.xs,
          vertical: 9,
        ),
        labelPadding: EdgeInsets.zero,
        iconTheme: IconThemeData(color: ink, size: 18),
        elevation: 0,
        pressElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      // `.tabs`: a grey pill track with a 4 px inset; the chosen tab is the
      // page colour, 14 px at 700. Material keeps its tick on the chosen
      // segment: the kit's white-on-grey alone is 1.07:1 (open, Q-S13).
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) && !disabled(states)
                ? canvas
                : card,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => disabled(states) ? muted : ink,
          ),
          iconColor: WidgetStateProperty.resolveWith(
            (states) => disabled(states) ? muted : ink,
          ),
          textStyle: WidgetStatePropertyAll(
            text.labelLarge?.copyWith(
              fontSize: 14,
              height: StudentType.lineHeight(14, 20, devanagari: devanagari),
            ),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: card, width: RvmSpacing.xs),
          ),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: RvmSpacing.sm + RvmSpacing.xs,
              vertical: RvmSpacing.sm + 6,
            ),
          ),
        ),
      ),
      // `.switch`: on is the orange track. Material's switch keeps its own
      // size (52 x 32) and its ink thumb: the kit's white thumb is told
      // apart by a shadow Material does not draw (open, Q-S14; Q-S11 keeps
      // the orange track as the kit has it). Off is a grey track with an
      // ink-grey thumb and outline, 3:1 on the page.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => disabled(states)
              ? null
              : states.contains(WidgetState.selected)
              ? onPrimary
              : palette.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => disabled(states)
              ? null
              : states.contains(WidgetState.selected)
              ? primary
              : palette.surface2,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => disabled(states)
              ? null
              : states.contains(WidgetState.selected)
              ? primary
              : palette.outline,
        ),
        trackOutlineWidth: const WidgetStatePropertyAll(1),
      ),
      // `.check`: a 2 px ink border with rounded corners (the kit's radius 8
      // on its 24 px box, kept in proportion on Material's 18 px box).
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => chosen(states) ? indicator : null,
        ),
        checkColor: WidgetStateProperty.resolveWith(
          (states) => chosen(states) ? onIndicator : null,
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => atRest(states) ? BorderSide(color: ink, width: 2) : null,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudentRadii.sm * 18 / 24),
        ),
      ),
      // `.check.radio`: a 2 px ink ring.
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => chosen(states)
              ? indicator
              : atRest(states)
              ? ink
              : null,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: ink),
      ),
      // `.row`: at least 56 high, 8 above and below, 12 between the icon and
      // the text, a 700 title and a muted 13 px detail. A chosen row stays
      // ink (Material's default is the orange, under 4.5:1 as text).
      listTileTheme: ListTileThemeData(
        iconColor: muted,
        textColor: ink,
        selectedColor: ink,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: RvmSpacing.md,
          vertical: 2,
        ),
        minTileHeight: 56,
        minVerticalPadding: RvmSpacing.sm,
        horizontalTitleGap: RvmSpacing.sm + RvmSpacing.xs,
        minLeadingWidth: 20,
      ),
      // A short message: the shell colour with its text, the action in the
      // orange (7.09:1 on the shell), and a shell hairline so it still
      // stands off the dark working area in Dark.
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.shell,
        contentTextStyle: text.bodyMedium?.copyWith(color: palette.onShell),
        actionTextColor: primary,
        closeIconColor: palette.onShell,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudentRadii.md),
          side: BorderSide(color: palette.shellBorder),
        ),
      ),
      // The kit draws no sheet or dialog: both take the page colour, no
      // shadow, and the largest kit radius (22) on their open corners.
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: canvas,
        modalBackgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(StudentRadii.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudentRadii.xl),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(color: muted),
      ),
      // The kit draws no calendar or clock. Material's "today" label is the
      // orange primary as small text on the page (under 4.5:1); it takes the
      // ink here, while the chosen day keeps a fill.
      datePickerTheme: DatePickerThemeData(
        todayForegroundColor: WidgetStatePropertyAll(ink),
      ),
      // Material derives the chosen AM/PM entry from the seed's
      // tertiaryContainer, which is not a kit colour. It takes the neutral
      // fill and the on-surface ink instead.
      timePickerTheme: TimePickerThemeData(
        dayPeriodColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.surface2
              : Colors.transparent,
        ),
        dayPeriodTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? ink : muted,
        ),
      ),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const StudentPageTransitionsBuilder(),
        },
      ),
      // The app shows tabs only in the shell app bar (the dev states
      // gallery): the chosen tab in the orange (7.09:1 on the shell), the
      // others in the shell's muted text (7.19:1).
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: palette.shellMuted,
        indicatorColor: primary,
        dividerColor: palette.shellBorder,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelLarge,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: palette.surface2,
        circularTrackColor: palette.surface2,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.navy,
          borderRadius: BorderRadius.circular(RvmRadii.xs),
        ),
        textStyle: text.bodySmall?.copyWith(color: palette.white),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: indicator,
        selectionColor: primary.withValues(alpha: 0.22),
        selectionHandleColor: indicator,
      ),
    );
  }
}
