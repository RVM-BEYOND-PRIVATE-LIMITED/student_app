import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/font_licenses.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';

import '../support/bundled_fonts.dart';

/// student_app #102: the rvm-ds@1 fonts and type scale. Headings are Outfit,
/// all other text Inter, technical values JetBrains Mono, and Noto Sans
/// Devanagari draws Hindi as the fallback of every style.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The weights pubspec.yaml declares, per family. They are only labels:
  // the engine picks a file by the weight written inside it (the OS/2
  // table), so two tests below check the files themselves.
  Future<Map<String, List<int>>> bundledWeights() async => {
    for (final MapEntry(key: family, value: files)
        in (await bundledFontFamilies()).entries)
      family: [for (final file in files) file.weight]..sort(),
  };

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
      // Noto Sans Devanagari draws every Hindi letter (and the rupee sign
      // in Outfit and JetBrains Mono) at the style's own weight.
      for (final fallback in style.fontFamilyFallback!) {
        expect(
          bundled[fallback],
          contains(weight),
          reason: '$fallback $weight, the fallback of ${style.fontFamily}',
        );
      }
    }
  });

  test(
    'every bundled font file is a static font, not a variable one',
    () async {
      // A variable font is drawn at its default weight whatever FontWeight a
      // style asks for (assets/fonts/SOURCES.md), so the files must be static.
      for (final files in (await bundledFontFamilies()).values) {
        for (final file in files) {
          final tables = _sfntTables(await rootBundle.load(file.asset));
          expect(tables, contains('OS/2'), reason: file.asset);
          expect(tables, isNot(contains('fvar')), reason: file.asset);
        }
      }
    },
  );

  test('each declared weight draws its own file\'s letters, each heavier than '
      'the one below, with no synthetic bold', () async {
    await loadBundledFonts();
    for (final MapEntry(key: family, value: files)
        in (await bundledFontFamilies()).entries) {
      final sample = family == StudentFonts.devanagari
          ? 'नमस्ते, आपका कोर्स शुरू हो गया'
          : 'Hamburgefonstiv 0123456789';
      final byWeight = [...files]..sort((a, b) => a.weight.compareTo(b.weight));
      int? lighterInk;
      for (final file in byWeight) {
        // The file alone, asked for at 400: the engine thickens letters
        // only when a style asks for 600 or more and the file it picked
        // is at least 200 lighter (measured on Flutter 3.35.7), so this
        // shows the file's own outlines.
        final probe = 'probe ${file.asset}';
        await (FontLoader(probe)..addFont(rootBundle.load(file.asset))).load();
        final alone = await _draw(probe, 400, sample);
        // The family as the app asks for it. The same pixels prove the
        // engine picked this file for this weight and did not thicken it.
        // A mislabelled file draws another file's pixels (the engine picks
        // by the weight inside the file), and a variable font asked for
        // 600 or more is thickened.
        final drawn = await _draw(family, file.weight, sample);
        final what = '$family ${file.weight} (${file.asset})';
        expect(drawn.width, alone.width, reason: what);
        expect(listEquals(drawn.pixels, alone.pixels), isTrue, reason: what);
        // A heavier weight must draw more ink. Two files with the same
        // letters (a variable font at 400 and 500) fail here.
        if (lighterInk != null) {
          expect(alone.ink, greaterThan(lighterInk), reason: what);
        }
        lighterInk = alone.ink;
      }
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

/// The table tags of a TrueType or OpenType font file. Fails on anything
/// else (a font collection, a web font).
Set<String> _sfntTables(ByteData data) {
  final version = data.getUint32(0);
  expect(version, anyOf(0x00010000, 0x4F54544F), reason: 'not a single font');
  return {
    for (var i = 0; i < data.getUint16(4); i++)
      String.fromCharCodes(
        data.buffer.asUint8List(data.offsetInBytes + 12 + 16 * i, 4),
      ),
  };
}

/// [sample] in black at 48 px: its laid-out width, its pixels (RGBA) and
/// its ink (the sum of every pixel's alpha).
Future<({double width, Uint8List pixels, int ink})> _draw(
  String family,
  int weight,
  String sample,
) async {
  final painter = TextPainter(
    text: TextSpan(
      text: sample,
      style: TextStyle(
        fontFamily: family,
        fontFamilyFallback: const [],
        fontSize: 48,
        fontWeight: FontWeight.values.firstWhere((w) => w.value == weight),
        color: const Color(0xFF000000),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), Offset.zero);
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    painter.width.ceil() + 8,
    painter.height.ceil() + 8,
  );
  final pixels = (await image.toByteData())!.buffer.asUint8List();
  final width = painter.width;
  image.dispose();
  picture.dispose();
  painter.dispose();
  var ink = 0;
  for (var i = 3; i < pixels.length; i += 4) {
    ink += pixels[i];
  }
  return (width: width, pixels: pixels, ink: ink);
}
