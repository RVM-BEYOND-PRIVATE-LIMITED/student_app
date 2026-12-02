import 'dart:convert';

import 'package:flutter/services.dart';

/// One font file as pubspec.yaml declares it (the test asset bundle's
/// `FontManifest.json`).
typedef BundledFont = ({String asset, int weight});

/// Every font family pubspec.yaml bundles, with its files, except
/// Material's icon font.
Future<Map<String, List<BundledFont>>> bundledFontFamilies() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  return {
    for (final entry in manifest.cast<Map<String, dynamic>>())
      if (entry['family'] != 'MaterialIcons')
        entry['family'] as String: [
          for (final font
              in (entry['fonts'] as List).cast<Map<String, dynamic>>())
            (asset: font['asset'] as String, weight: font['weight'] as int),
        ],
  };
}

/// Loads every font family pubspec.yaml bundles (and Material's icon font)
/// from the test asset bundle's font manifest. Without this, flutter_test
/// draws every letter as the same square box.
Future<void> loadBundledFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}
