import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/font_licenses.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';

/// student_app #102: the rvm-ds@1 fonts and type scale. Headings are Outfit,
/// all other text Inter, technical values JetBrains Mono, and Noto Sans
/// Devanagari draws Hindi as the fallback of every style.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Map<String, List<int>>> bundledWeights() async {
    final manifest =
        json.decode(await rootBundle.loadString('FontManifest.json')) as List;
    return {
      for (final entry in manifest.cast<Map<String, dynamic>>())
        if (entry['family'] != 'MaterialIcons')
          entry['family'] as String: [
            for (final font
                in (entry['fonts'] as List).cast<Map<String, dynamic>>())
              font['weight'] as int,
          ]..sort(),
    };
  }

  test(
    'the app bundles the design system\'s families and weights only',
    () async {
      expect(await bundledWeights(), {
        StudentFonts.display: [500, 600],
        StudentFonts.sans: [400, 500, 600, 700, 800],
        StudentFonts.mono: [500, 700],
        StudentFonts.devanagari: [500, 600, 700],
      });
    },
  );

  test(
    'every bundled family has its Open Font License on the licence page',
    () async {
      expect(fontLicenseFiles.keys, [
        'Outfit',
        'Inter',
        'JetBrains Mono',
        'Noto Sans Devanagari',
      ]);
      for (final path in fontLicenseFiles.values) {
        final text = await rootBundle.loadString(path);
        expect(
          text,
          contains('SIL OPEN FONT LICENSE Version 1.1'),
          reason: path,
        );
      }

      LicenseRegistry.reset();
      addTearDown(LicenseRegistry.reset);
      registerFontLicenses();
      final packages = <String>{};
      await for (final entry in LicenseRegistry.licenses) {
        packages.addAll(entry.packages);
      }
      expect(packages, containsAll(fontLicenseFiles.keys));
    },
  );

  // Role, family, size, line, weight, tracking (em): the design system's
  // display, h1, h2, h3, body, body-sm, label and caption.
  final scale =
      <
        (
          String,
          TextStyle? Function(TextTheme),
          String,
          double,
          double,
          FontWeight,
          double,
        )
      >[
        (
          'displaySmall',
          (t) => t.displaySmall,
          StudentFonts.display,
          40,
          44,
          FontWeight.w600,
          -0.02,
        ),
        (
          'headlineMedium',
          (t) => t.headlineMedium,
          StudentFonts.display,
          28,
          32,
          FontWeight.w600,
          -0.02,
        ),
        (
          'headlineSmall',
          (t) => t.headlineSmall,
          StudentFonts.display,
          22,
          26,
          FontWeight.w600,
          -0.02,
        ),
        (
          'titleLarge',
          (t) => t.titleLarge,
          StudentFonts.display,
          18,
          22,
          FontWeight.w600,
          -0.01,
        ),
        (
          'titleMedium',
          (t) => t.titleMedium,
          StudentFonts.sans,
          15,
          22,
          FontWeight.w700,
          0,
        ),
        (
          'titleSmall',
          (t) => t.titleSmall,
          StudentFonts.sans,
          15,
          22,
          FontWeight.w700,
          0,
        ),
        (
          'bodyLarge',
          (t) => t.bodyLarge,
          StudentFonts.sans,
          15,
          22,
          FontWeight.w500,
          0,
        ),
        (
          'bodyMedium',
          (t) => t.bodyMedium,
          StudentFonts.sans,
          15,
          22,
          FontWeight.w500,
          0,
        ),
        (
          'bodySmall',
          (t) => t.bodySmall,
          StudentFonts.sans,
          13,
          19,
          FontWeight.w500,
          0,
        ),
        (
          'labelLarge',
          (t) => t.labelLarge,
          StudentFonts.sans,
          15,
          22,
          FontWeight.w700,
          0,
        ),
        (
          'labelMedium',
          (t) => t.labelMedium,
          StudentFonts.sans,
          13,
          16,
          FontWeight.w700,
          0,
        ),
        (
          'labelSmall',
          (t) => t.labelSmall,
          StudentFonts.sans,
          12,
          16,
          FontWeight.w600,
          0,
        ),
      ];

  test('English text follows the design system\'s type scale', () {
    final text = StudentType.textTheme(devanagari: false);
    for (final (role, pick, family, size, line, weight, tracking) in scale) {
      final style = pick(text)!;
      expect(style.fontFamily, family, reason: role);
      expect(style.fontFamilyFallback, [StudentFonts.devanagari], reason: role);
      expect(style.fontSize, size, reason: role);
      expect(style.height! * size, closeTo(line, 0.001), reason: role);
      expect(style.fontWeight, weight, reason: role);
      expect(
        style.letterSpacing,
        closeTo(tracking * size, 0.001),
        reason: role,
      );
    }
  });

  test('Hindi keeps the families and gets taller lines, no tracking', () {
    final english = StudentType.textTheme(devanagari: false);
    final hindi = StudentType.textTheme(devanagari: true);
    for (final (role, pick, family, size, _, weight, _) in scale) {
      final style = pick(hindi)!;
      expect(style.fontFamily, family, reason: role);
      expect(style.fontFamilyFallback, [StudentFonts.devanagari], reason: role);
      expect(style.fontSize, size, reason: role);
      expect(style.fontWeight, weight, reason: role);
      expect(style.letterSpacing, 0, reason: role);
      expect(style.height, greaterThanOrEqualTo(1.4), reason: role);
      expect(style.height, greaterThan(pick(english)!.height!), reason: role);
    }
  });

  test('every weight a style asks for has its own font file', () async {
    final bundled = await bundledWeights();
    final styles = [
      for (final devanagari in [false, true])
        for (final (_, pick, _, _, _, _, _) in scale)
          pick(StudentType.textTheme(devanagari: devanagari))!,
      StudentType.data(),
    ];
    for (final style in styles) {
      final weight = style.fontWeight!.value;
      expect(
        bundled[style.fontFamily],
        contains(weight),
        reason: '${style.fontFamily} $weight',
      );
    }
  });

  test('technical values are JetBrains Mono at the caption size, 700', () {
    final style = StudentType.data();
    expect(style.fontFamily, StudentFonts.mono);
    expect(style.fontFamilyFallback, [StudentFonts.devanagari]);
    expect(style.fontSize, 12);
    expect(style.height! * 12, closeTo(16, 0.001));
    expect(style.fontWeight, FontWeight.w700);
  });

  test('the themes use the type scale and Inter as the default family', () {
    for (final devanagari in [false, true]) {
      for (final theme in [
        StudentTheme.light(devanagari: devanagari),
        StudentTheme.dark(devanagari: devanagari),
      ]) {
        expect(theme.textTheme.bodyMedium?.fontFamily, StudentFonts.sans);
        expect(theme.textTheme.headlineSmall?.fontFamily, StudentFonts.display);
        expect(
          theme.textTheme.bodyMedium?.height,
          StudentType.textTheme(devanagari: devanagari).bodyMedium?.height,
        );
      }
    }
  });
}
