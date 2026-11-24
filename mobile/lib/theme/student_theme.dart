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
/// body at 700. (components.html sets 14 px on two components only, the
/// medium button and the tabs; they are not type-scale roles.)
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
      height: devanagari ? math.max(line / size + 0.1, 1.4) : line / size,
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

  /// Numbers that must line up and technical values (request ids,
  /// versions, addresses) in JetBrains Mono: the design system's mono,
  /// caption size, 700.
  ///
  /// The line height (16/12, the caption's) is a local choice: the kit's
  /// `.mono` sets only the family, the caption size and 700, and takes its
  /// line from the text around it. It stays until the component pass
  /// settles DataText's size (DataText still asks for 13).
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

/// The student app's theme (student_app #1, #57 and #102): the rvm-ds@1
/// tokens laid on core_ui's `RvmTheme` structure (the same component themes,
/// core_ui's `RvmSpacing` and `RvmRadii`). Light is the default; in Dark the
/// working area turns dark under a still darker shell.
abstract final class StudentTheme {
  /// The light theme for a language: Hindi gets the Devanagari type scale.
  static ThemeData forLanguageCode(String languageCode) =>
      light(devanagari: languageCode == 'hi');

  static ThemeData light({bool devanagari = false}) =>
      _build(StudentPalette.light, Brightness.light, devanagari);

  static ThemeData dark({bool devanagari = false}) =>
      _build(StudentPalette.dark, Brightness.dark, devanagari);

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
    bool chosen(Set<WidgetState> states) =>
        states.contains(WidgetState.selected) &&
        !states.contains(WidgetState.disabled) &&
        !states.contains(WidgetState.error);
    // Disabled and error labels keep Material's faded and danger colours.
    final fieldLabel = WidgetStateTextStyle.resolveWith(
      (states) =>
          states.contains(WidgetState.focused) &&
              !states.contains(WidgetState.disabled) &&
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
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: ink, size: 22),
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RvmRadii.md),
          side: BorderSide(color: line),
        ),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          disabledBackgroundColor: palette.surface2,
          disabledForegroundColor: palette.fg3,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: RvmSpacing.lg,
            vertical: 14,
          ),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          backgroundColor: card,
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(
            horizontal: RvmSpacing.md + 2,
            vertical: 12,
          ),
          textStyle: text.labelLarge,
          side: BorderSide(color: palette.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        // rvm-ds@1's text button: underlined, 48 high. accentDark is ink on
        // light, so without the underline it would read as body text.
        style: TextButton.styleFrom(
          foregroundColor: palette.accentDark,
          textStyle: text.labelLarge?.copyWith(
            decoration: TextDecoration.underline,
          ),
          minimumSize: const Size(StudentSizes.tapMin, StudentSizes.tapMin),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RvmRadii.sm),
          ),
        ),
      ),
      // Every field draws Material's default underline; only the focused
      // line and label change colour here (the shape comes in the field
      // restyle).
      inputDecorationTheme: InputDecorationThemeData(
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: indicator, width: 2),
        ),
        floatingLabelStyle: fieldLabel,
        labelStyle: fieldLabel,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => chosen(states) ? indicator : null,
        ),
        checkColor: WidgetStateProperty.resolveWith(
          (states) => chosen(states) ? onIndicator : null,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => chosen(states) ? indicator : null,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: ink),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: muted,
        textColor: ink,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: RvmSpacing.md,
          vertical: 2,
        ),
        minLeadingWidth: 20,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.navy,
        contentTextStyle: text.bodyMedium?.copyWith(color: palette.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
        ),
        elevation: 2,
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
