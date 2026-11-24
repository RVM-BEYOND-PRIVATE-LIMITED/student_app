import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/brand_mark.dart';

/// student_app #102: the rvm-ds@1 palette and its contrast rule.
/// * Every text pair meets WCAG AA (4.5:1) in both themes.
/// * The green and the yellow are fills only: as text on white they fail,
///   so text goes on them (onYellow, onWhatsapp) or they go behind ink (the
///   tints). Green is for WhatsApp only (test/guards/fill_only_colours_test).
/// * Orange is never small text on white; `accentDark` is its text partner.
/// * Outlines and the focus ring reach 3:1 (WCAG 1.4.11).
/// Where a design-system colour fails, the palette names the passing one
/// (`focusRing`, `onDangerFade`) and this test holds it to the rule.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

const _themes = [('Light', true), ('Dark', false)];

StudentPalette _palette(bool light) =>
    light ? StudentPalette.light : StudentPalette.dark;

void _expectAtLeast(
  double minimum,
  Map<String, (Color, Color)> pairs,
  String theme,
) {
  for (final entry in pairs.entries) {
    expect(
      _contrast(entry.value.$1, entry.value.$2),
      greaterThanOrEqualTo(minimum),
      reason: '${entry.key} is below $minimum:1 in $theme',
    );
  }
}

void main() {
  for (final (theme, light) in _themes) {
    test('$theme text pairs meet AA', () {
      final p = _palette(light);
      _expectAtLeast(4.5, {
        // The working area.
        'fg1 on bg': (p.fg1, p.bg),
        'fg1 on surface': (p.fg1, p.surface),
        'fg1 on surface2': (p.fg1, p.surface2),
        'fg2 on bg': (p.fg2, p.bg),
        'fg2 on surface': (p.fg2, p.surface),
        'fg2 on surface2': (p.fg2, p.surface2),
        'fg3 on bg': (p.fg3, p.bg),
        'accentDark on bg': (p.accentDark, p.bg),
        'accentDark on surface': (p.accentDark, p.surface),
        'accentDark on accentTint': (p.accentDark, p.accentTint),
        'danger on bg': (p.danger, p.bg),
        'danger on surface': (p.danger, p.surface),
        'danger on dangerSoft': (p.danger, p.dangerSoft),
        'info on bg': (p.info, p.bg),
        'info on surface': (p.info, p.surface),
        // Ink on the tints: the note card, good news, a warning, info.
        'fg1 on accentTint': (p.fg1, p.accentTint),
        'fg2 on accentTint': (p.fg2, p.accentTint),
        'fg1 on successSoft': (p.fg1, p.successSoft),
        'fg1 on yellowTint': (p.fg1, p.yellowTint),
        // warningSoft is provisional (Q-S3): the orange tint for now.
        'fg1 on warningSoft': (p.fg1, p.warningSoft),
        'fg1 on dangerSoft': (p.fg1, p.dangerSoft),
        'fg1 on infoSoft': (p.fg1, p.infoSoft),
        // Labels on fills.
        'onAccent on accent': (p.onAccent, p.accent),
        'onAccent on primaryFrom': (p.onAccent, p.primaryFrom),
        'onAccent on primaryTo': (p.onAccent, p.primaryTo),
        'onAccent on primaryHover': (p.onAccent, p.primaryHover),
        'onSecondary on secondary': (p.onSecondary, p.secondary),
        'onYellow on yellow': (p.onYellow, p.yellow),
        'onDanger on danger': (p.onDanger, p.danger),
        'onDangerFade on dangerFrom': (p.onDangerFade, p.dangerFrom),
        'onDangerFade on dangerTo': (p.onDangerFade, p.dangerTo),
        'onWhatsapp on whatsapp': (p.onWhatsapp, p.whatsapp),
        'onWhatsapp on whatsappFrom': (p.onWhatsapp, p.whatsappFrom),
        'onWhatsapp on whatsappTo': (p.onWhatsapp, p.whatsappTo),
        'onPhoto on photo': (p.onPhoto, p.photo),
        // The shell.
        'onShell on shell': (p.onShell, p.shell),
        'white on navy (snack bar, offline bar)': (p.white, p.navy),
        'shellMuted on shell': (p.shellMuted, p.shell),
        'accent on shell': (p.accent, p.shell),
        'yellow on shell': (p.yellow, p.shell),
        'onShell on shellSurface': (p.onShell, p.shellSurface),
        'onShell on shellSurface2': (p.onShell, p.shellSurface2),
        'shellMuted on shellSurface': (p.shellMuted, p.shellSurface),
        'dangerOnShell on shell': (p.dangerOnShell, p.shell),
        'dangerOnShell on shellSurface': (p.dangerOnShell, p.shellSurface),
      }, theme);
    });

    test('$theme outlines, the focus ring and state indicators reach 3:1', () {
      final p = _palette(light);
      _expectAtLeast(3, {
        'outline on bg': (p.outline, p.bg),
        'outline on surface': (p.outline, p.surface),
        // The theme's indicator: a ticked box, a chosen radio, the focused
        // field's line, the cursor (student_theme.dart).
        'focusRing on bg': (p.focusRing, p.bg),
        'focusRing on surface': (p.focusRing, p.surface),
        'focusRing on accentTint': (p.focusRing, p.accentTint),
        'onFocusRing (the tick) on focusRing': (p.onFocusRing, p.focusRing),
        // A screen's own chosen-option mark: the chosen language's border
        // and tick (on bg and on accentTint), the chosen poll answer (on a
        // card).
        'accentDark on bg': (p.accentDark, p.bg),
        'accentDark on surface': (p.accentDark, p.surface),
        'accentDark on accentTint': (p.accentDark, p.accentTint),
      }, theme);
    });
  }

  test('Light: the green and the yellow fail as text on white, so they are '
      'fills only; orange text on white fails too', () {
    final l = StudentPalette.light;
    for (final (name, colour) in [
      ('success (green)', l.success),
      ('whatsapp (green)', l.whatsapp),
      ('warning (yellow)', l.warning),
      ('yellow', l.yellow),
    ]) {
      expect(
        _contrast(colour, l.bg),
        lessThan(3),
        reason: '$name is a fill: the guard keeps it off text',
      );
    }
    expect(_contrast(l.accent, l.bg), lessThan(4.5));
    expect(l.accentDark, l.fg1, reason: 'links on white are ink');
  });

  test('where the design system fails, the passing colour is used '
      '(provisional, pending Q-S4 and Q-S5)', () {
    final l = StudentPalette.light;
    final d = StudentPalette.dark;
    // The focus orange is under 3:1 on white: the light ring is ink.
    expect(_contrast(l.focus, l.bg), lessThan(3));
    expect(
      l.focusRing,
      l.fg1,
      reason:
          'provisional, pending Q-S5: ink is the safe default on light '
          'grounds until the design owner answers',
    );
    expect(d.focusRing, d.focus);
    // The dark onDanger is made for the flat dark danger, not the fade.
    expect(_contrast(d.onDanger, d.dangerTo), lessThan(4.5));
    expect(
      d.onDangerFade,
      d.white,
      reason:
          'provisional, pending Q-S4: white is the safe default on the '
          'danger fade until the design owner answers',
    );
    // onYellow on the dark yellow tint is 1.28:1: ink goes there instead.
    expect(_contrast(d.onYellow, d.yellowTint), lessThan(4.5));
  });

  test('Light is rvm-ds@1: near-black shell, white work, orange action', () {
    final l = StudentPalette.light;
    expect(l.shell, const Color(0xFF0E0D0C));
    expect(l.accent, const Color(0xFFFE7300)); // the logo orange
    expect(l.onAccent, const Color(0xFF14100F)); // labels on orange are ink
    expect(l.bg, const Color(0xFFFFFFFF));
    expect(l.surface, const Color(0xFFF4F5F7)); // soft grey cards
    expect(l.fg1, const Color(0xFF14100F));
    expect(l.yellow, const Color(0xFFFFD21F));
    expect(l.successSoft, l.yellowTint, reason: 'good news is yellow');
    expect(l.whatsapp, const Color(0xFF3FD27A));
  });

  test('Dark is rvm-ds@1: the shell one step darker than the work', () {
    final d = StudentPalette.dark;
    expect(d.bg, const Color(0xFF121110));
    expect(d.surface, const Color(0xFF1C1A18));
    expect(d.shell, const Color(0xFF070606));
    expect(
      d.shell.computeLuminance(),
      lessThan(d.bg.computeLuminance()),
      reason: 'the shell and the working area still read apart',
    );
    expect(d.accentDark, d.accent, reason: 'orange text is fine on dark');
  });

  test('the old band roles are the flat shell: no gradient, no grid', () {
    for (final (_, light) in _themes) {
      final p = _palette(light);
      for (final band in [
        p.navy,
        p.navyDeep,
        p.splashStart,
        p.splashMid,
        p.splashEnd,
        p.headerStart,
        p.headerEnd,
      ]) {
        expect(band, p.shell);
      }
    }
  });

  test('the rvm wordmark draws its three letters at the brand size', () {
    final bounds = rvmWordmarkPath().getBounds();
    expect(bounds.left, closeTo(0, 0.01));
    expect(bounds.top, closeTo(0, 0.01));
    expect(bounds.width, closeTo(495.83, 0.01));
    expect(bounds.height, closeTo(123.41, 0.01));
  });
}
