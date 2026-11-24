import 'package:flutter/material.dart';

import 'student_tokens.g.dart';

/// The bundled font families (pubspec.yaml, assets/fonts/SOURCES.md): the
/// rvm-ds@1 fonts (student_app #102).
abstract final class StudentFonts {
  /// Headings and big numbers (Outfit 500 and 600).
  static const display = 'Outfit';

  /// Body text, buttons and labels: every other English word and digit
  /// (Inter 400 to 800).
  static const sans = 'Inter';

  /// Numbers that must line up and technical values: request ids,
  /// versions, addresses, times (JetBrains Mono 500 and 700).
  static const mono = 'JetBrainsMono';

  /// Hindi (Noto Sans Devanagari 500 to 700). Outfit, Inter and JetBrains
  /// Mono have no Devanagari, and Outfit and JetBrains Mono no rupee sign,
  /// so every style lists this as its fallback: each character is drawn
  /// from the first family that has it.
  static const devanagari = 'NotoSansDevanagari';

  static const fallback = [devanagari];
}

/// rvm-ds@1 corner radii in logical pixels (student_app #102), from
/// `packages/design-tokens/student.tokens.json`. Use these, not core_ui's
/// `RvmRadii`, for the new look: its md (14) and xl (24) differ from the
/// design system's 12 and 22.
abstract final class StudentRadii {
  static const sm = StudentDimensionValues.radiusSm;
  static const md = StudentDimensionValues.radiusMd;
  static const lg = StudentDimensionValues.radiusLg;

  /// The floating tab bar.
  static const xl = StudentDimensionValues.radiusXl;

  /// Cards: soft grey, no border, no shadow.
  static const card = StudentDimensionValues.radiusCard;

  /// A field (the design system's field radius is [lg]).
  static const field = lg;

  /// The bottom corners of the summary block under the app bar.
  static const hero = StudentDimensionValues.radiusHero;

  /// Pills and pill buttons.
  static const full = StudentDimensionValues.radiusFull;
}

/// rvm-ds@1 sizes in logical pixels (student_app #102).
abstract final class StudentSizes {
  /// Button heights: small, secondary, standard, and the main action in a
  /// summary block.
  static const controlSm = StudentDimensionValues.sizeControlSm;
  static const controlMd = StudentDimensionValues.sizeControlMd;
  static const controlLg = StudentDimensionValues.sizeControlLg;
  static const controlXl = StudentDimensionValues.sizeControlXl;

  /// The smallest tap target in the app.
  static const tapMin = StudentDimensionValues.sizeTapMinApp;

  static const iconSm = StudentDimensionValues.sizeIconSm;
  static const iconMd = StudentDimensionValues.sizeIconMd;
  static const iconLg = StudentDimensionValues.sizeIconLg;
  static const appBar = StudentDimensionValues.sizeAppBar;

  /// The floating tab bar's item height.
  static const tabBar = StudentDimensionValues.sizeTabBar;

  /// A field's minimum height.
  static const field = StudentDimensionValues.sizeField;
}

/// rvm-ds@1 motion (student_app #102): a button press [fast], a screen
/// change [base], a bottom sheet [slow], all on [easing]. A screen that
/// animates still checks `MediaQuery.disableAnimationsOf` (reduce motion).
abstract final class StudentMotion {
  static const fast = Duration(milliseconds: StudentDimensionValues.motionFast);
  static const base = Duration(milliseconds: StudentDimensionValues.motionBase);
  static const slow = Duration(milliseconds: StudentDimensionValues.motionSlow);
  static const easing = Cubic(
    StudentDimensionValues.motionEasingX1,
    StudentDimensionValues.motionEasingY1,
    StudentDimensionValues.motionEasingX2,
    StudentDimensionValues.motionEasingY2,
  );
}

/// The student palette: the rvm-ds@1 design system (student_app #102). Dark
/// shell, light work: the shell (status bar, app bar, summary block, tab bar)
/// is near-black, the working area is white with soft grey cards, and orange
/// marks the one main action. In Dark the working area turns dark and the
/// shell goes one step darker, so the two still read apart.
///
/// The values live in `packages/design-tokens/student.tokens.json`, one source
/// for the app and the web version. The older role names stay: `navy` and
/// `navyDeep` hold the shell, `accent` is the orange, `accentDark` its
/// text-safe partner, `fg1`-`fg3` the two text colours (the design system has
/// two). Every text pair below meets WCAG AA (palette_contrast_test.dart).
///
/// Light (on bg #FFFFFF unless said):
/// * fg1 #14100F 18.91:1 (15.84 on surface2), fg2 = fg3 #5E6068 6.27:1
/// * onAccent #14100F on accent #FE7300 6.90:1, on the fade's ends 8.92 and
///   5.58. Orange text on white is 2.74:1, so `accentDark` is ink here.
/// * danger #B3202A 6.65:1, info #5E6068 6.27:1
/// * on the shell #0E0D0C: onShell 16.99:1, shellMuted 7.19:1, accent 7.09:1
/// * fills only: the green `success` (1.96:1) and the yellow `warning` and
///   `yellow` (1.45:1) are never text; onYellow on yellow 13.05:1, fg1 on the
///   yellow tint `successSoft` 15.55:1. Green is for WhatsApp only.
///
/// Dark (on bg #121110 unless said):
/// * fg1 #F3EEE6 16.33:1, fg2 = fg3 #A39A8F 6.80:1
/// * accent = accentDark #FE7300 6.89:1 (6.33 on surface)
/// * danger #F28A91 7.92:1, info #A39A8F 6.80:1
/// * on the shell #070606: onShell 17.70:1, shellMuted 7.50:1
/// * fg1 on the yellow tint #2E2808 12.78:1 (onYellow on it is 1.28:1, so
///   onYellow goes on the solid yellow only).
///
/// Where a design-system colour fails, the passing one is named here:
/// [focusRing] and [onDangerFade].
///
/// Provisional: three values answer open questions for the design owner,
/// not the design system, and stay safe defaults until they are answered:
/// * [focusRing] is ink on light grounds (Q-S5): the design system's focus
///   orange is under 3:1 on white.
/// * [onDangerFade] is white in both themes (Q-S4): the design system's dark
///   on-danger fails on the danger fade.
/// * [warningSoft] is the orange tint (Q-S3): the design system has no
///   warning tint, and the yellow tint is for good news.
/// Each is the accessible choice. Change it here (and [warningSoft] in
/// student.tokens.json) once answered, with palette_contrast_test.
@immutable
class StudentPalette extends ThemeExtension<StudentPalette> {
  const StudentPalette({
    required this.navy,
    required this.navyDeep,
    required this.accent,
    required this.accentDark,
    required this.accentSoft,
    required this.accentTint,
    required this.onAccent,
    required this.white,
    required this.splashStart,
    required this.splashMid,
    required this.splashEnd,
    required this.headerStart,
    required this.headerEnd,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.info,
    required this.infoSoft,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.outline,
    required this.fg1,
    required this.fg2,
    required this.fg3,
    required this.shell,
    required this.onShell,
    required this.shellMuted,
    required this.shellSurface,
    required this.shellSurface2,
    required this.shellBorder,
    required this.dangerOnShell,
    required this.primaryHover,
    required this.primaryFrom,
    required this.primaryTo,
    required this.glowPrimary,
    required this.focus,
    required this.secondary,
    required this.onSecondary,
    required this.yellow,
    required this.yellowTint,
    required this.onYellow,
    required this.onDanger,
    required this.dangerFrom,
    required this.dangerTo,
    required this.whatsapp,
    required this.whatsappFrom,
    required this.whatsappTo,
    required this.onWhatsapp,
    required this.photo,
    required this.onPhoto,
    required this.paper,
  });

  factory StudentPalette.fromValues(Map<String, int> values) {
    Color at(String role) => Color(values[role]!);
    return StudentPalette(
      navy: at('navy'),
      navyDeep: at('navyDeep'),
      accent: at('accent'),
      accentDark: at('accentDark'),
      accentSoft: at('accentSoft'),
      accentTint: at('accentTint'),
      onAccent: at('onAccent'),
      white: at('white'),
      splashStart: at('splashStart'),
      splashMid: at('splashMid'),
      splashEnd: at('splashEnd'),
      headerStart: at('headerStart'),
      headerEnd: at('headerEnd'),
      success: at('success'),
      successSoft: at('successSoft'),
      warning: at('warning'),
      warningSoft: at('warningSoft'),
      danger: at('danger'),
      dangerSoft: at('dangerSoft'),
      info: at('info'),
      infoSoft: at('infoSoft'),
      bg: at('bg'),
      surface: at('surface'),
      surface2: at('surface2'),
      border: at('border'),
      outline: at('outline'),
      fg1: at('fg1'),
      fg2: at('fg2'),
      fg3: at('fg3'),
      shell: at('shell'),
      onShell: at('onShell'),
      shellMuted: at('shellMuted'),
      shellSurface: at('shellSurface'),
      shellSurface2: at('shellSurface2'),
      shellBorder: at('shellBorder'),
      dangerOnShell: at('dangerOnShell'),
      primaryHover: at('primaryHover'),
      primaryFrom: at('primaryFrom'),
      primaryTo: at('primaryTo'),
      glowPrimary: at('glowPrimary'),
      focus: at('focus'),
      secondary: at('secondary'),
      onSecondary: at('onSecondary'),
      yellow: at('yellow'),
      yellowTint: at('yellowTint'),
      onYellow: at('onYellow'),
      onDanger: at('onDanger'),
      dangerFrom: at('dangerFrom'),
      dangerTo: at('dangerTo'),
      whatsapp: at('whatsapp'),
      whatsappFrom: at('whatsappFrom'),
      whatsappTo: at('whatsappTo'),
      onWhatsapp: at('onWhatsapp'),
      photo: at('photo'),
      onPhoto: at('onPhoto'),
      paper: at('paper'),
    );
  }

  /// The light palette: white working area, near-black shell, orange action.
  static final light = StudentPalette.fromValues(StudentTokenValues.light);

  /// The dark palette: a dark working area under a still darker shell.
  static final dark = StudentPalette.fromValues(StudentTokenValues.dark);

  final Color navy;
  final Color navyDeep;
  final Color accent;
  final Color accentDark;
  final Color accentSoft;
  final Color accentTint;
  final Color onAccent;
  final Color white;
  final Color splashStart;
  final Color splashMid;
  final Color splashEnd;
  final Color headerStart;
  final Color headerEnd;
  final Color success;
  final Color successSoft;
  final Color warning;

  /// The tint behind a line that needs the student. Provisional (Q-S3): the
  /// orange tint, the same as [accentTint].
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color info;
  final Color infoSoft;
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color outline;
  final Color fg1;
  final Color fg2;
  final Color fg3;

  // rvm-ds@1 roles (student_app #102).

  /// The shell: status bar, app bar, summary block and tab bar.
  final Color shell;

  /// Text and icons on the shell.
  final Color onShell;

  /// Secondary text on the shell.
  final Color shellMuted;

  /// A card or outline button inside the shell.
  final Color shellSurface;

  /// A pill or icon box inside the shell.
  final Color shellSurface2;

  /// A hairline inside the shell.
  final Color shellBorder;

  /// Danger text on the shell.
  final Color dangerOnShell;

  /// The orange when pressed or hovered.
  final Color primaryHover;

  /// The start (left) of the orange fade on the main action.
  final Color primaryFrom;

  /// The end (right) of the orange fade.
  final Color primaryTo;

  /// The colour of the main action's glow shadow.
  final Color glowPrimary;

  /// The focus ring on dark grounds (2.74:1 on white, under 3:1).
  final Color focus;

  /// The flat dark button and the inverse card.
  final Color secondary;

  /// Text on [secondary].
  final Color onSecondary;

  /// Good news as a fill: paid, placed. Never text on white.
  final Color yellow;

  /// The good-news card and pill.
  final Color yellowTint;

  /// Text on [yellow] (not on the dark [yellowTint]: use fg1 there).
  final Color onYellow;

  /// Text on [danger].
  final Color onDanger;

  /// The start of the danger fade.
  final Color dangerFrom;

  /// The end of the danger fade.
  final Color dangerTo;

  /// WhatsApp only: nothing else in the app is green.
  final Color whatsapp;

  /// The start of the WhatsApp fade.
  final Color whatsappFrom;

  /// The end of the WhatsApp fade.
  final Color whatsappTo;

  /// Text on the WhatsApp fill.
  final Color onWhatsapp;

  /// The ground of a photo or video block before it loads.
  final Color photo;

  /// Text and icons over a photo.
  final Color onPhoto;

  /// The design system's warm paper colour (no student screen uses it yet).
  final Color paper;

  /// The focus ring. The design system's `focus` orange is 2.74:1 on white,
  /// under the 3:1 a control's outline needs, so a light ground takes ink
  /// (fg1, 18.91:1); on the dark ground the orange is 6.89:1.
  /// Provisional (Q-S5): ink is the safe default until the design owner
  /// answers. The design system's own check box border is ink too.
  Color get focusRing => bg.computeLuminance() > 0.5 ? fg1 : focus;

  /// A tick or dot drawn on a [focusRing] fill (a ticked check box): white
  /// on the light ink (18.91:1), ink on the dark orange (6.90:1).
  Color get onFocusRing => bg.computeLuminance() > 0.5 ? bg : onAccent;

  /// Text on the danger fade ([dangerFrom] to [dangerTo]) in both themes.
  /// The design system's dark `onDanger` (#14100F, made for the flat dark
  /// danger) is 4.14:1 and 2.18:1 on the fade's ends; white is 4.56:1 and
  /// 8.66:1. Provisional (Q-S4): white is the safe default until the design
  /// owner answers.
  Color get onDangerFade => white;

  /// The palette of the nearest [Theme]; the light one when none is set (the
  /// error screens that draw before a theme exists).
  static StudentPalette of(BuildContext context) =>
      Theme.of(context).extension<StudentPalette>() ?? light;

  @override
  StudentPalette copyWith() => this;

  @override
  StudentPalette lerp(ThemeExtension<StudentPalette>? other, double t) {
    if (other is! StudentPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return StudentPalette(
      navy: mix(navy, other.navy),
      navyDeep: mix(navyDeep, other.navyDeep),
      accent: mix(accent, other.accent),
      accentDark: mix(accentDark, other.accentDark),
      accentSoft: mix(accentSoft, other.accentSoft),
      accentTint: mix(accentTint, other.accentTint),
      onAccent: mix(onAccent, other.onAccent),
      white: mix(white, other.white),
      splashStart: mix(splashStart, other.splashStart),
      splashMid: mix(splashMid, other.splashMid),
      splashEnd: mix(splashEnd, other.splashEnd),
      headerStart: mix(headerStart, other.headerStart),
      headerEnd: mix(headerEnd, other.headerEnd),
      success: mix(success, other.success),
      successSoft: mix(successSoft, other.successSoft),
      warning: mix(warning, other.warning),
      warningSoft: mix(warningSoft, other.warningSoft),
      danger: mix(danger, other.danger),
      dangerSoft: mix(dangerSoft, other.dangerSoft),
      info: mix(info, other.info),
      infoSoft: mix(infoSoft, other.infoSoft),
      bg: mix(bg, other.bg),
      surface: mix(surface, other.surface),
      surface2: mix(surface2, other.surface2),
      border: mix(border, other.border),
      outline: mix(outline, other.outline),
      fg1: mix(fg1, other.fg1),
      fg2: mix(fg2, other.fg2),
      fg3: mix(fg3, other.fg3),
      shell: mix(shell, other.shell),
      onShell: mix(onShell, other.onShell),
      shellMuted: mix(shellMuted, other.shellMuted),
      shellSurface: mix(shellSurface, other.shellSurface),
      shellSurface2: mix(shellSurface2, other.shellSurface2),
      shellBorder: mix(shellBorder, other.shellBorder),
      dangerOnShell: mix(dangerOnShell, other.dangerOnShell),
      primaryHover: mix(primaryHover, other.primaryHover),
      primaryFrom: mix(primaryFrom, other.primaryFrom),
      primaryTo: mix(primaryTo, other.primaryTo),
      glowPrimary: mix(glowPrimary, other.glowPrimary),
      focus: mix(focus, other.focus),
      secondary: mix(secondary, other.secondary),
      onSecondary: mix(onSecondary, other.onSecondary),
      yellow: mix(yellow, other.yellow),
      yellowTint: mix(yellowTint, other.yellowTint),
      onYellow: mix(onYellow, other.onYellow),
      onDanger: mix(onDanger, other.onDanger),
      dangerFrom: mix(dangerFrom, other.dangerFrom),
      dangerTo: mix(dangerTo, other.dangerTo),
      whatsapp: mix(whatsapp, other.whatsapp),
      whatsappFrom: mix(whatsappFrom, other.whatsappFrom),
      whatsappTo: mix(whatsappTo, other.whatsappTo),
      onWhatsapp: mix(onWhatsapp, other.onWhatsapp),
      photo: mix(photo, other.photo),
      onPhoto: mix(onPhoto, other.onPhoto),
      paper: mix(paper, other.paper),
    );
  }
}

extension StudentPaletteContext on BuildContext {
  StudentPalette get palette => StudentPalette.of(this);
}
