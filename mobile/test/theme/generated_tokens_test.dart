import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// student_app #57 item 4: one token source. The generated Dart constants must
/// be exactly what `packages/design-tokens/student.tokens.json` says.
void main() {
  test('the generated Dart matches the token JSON', () {
    final json = jsonDecode(
      File('../packages/design-tokens/student.tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final generated = File(
      'lib/theme/student_tokens.g.dart',
    ).readAsStringSync();

    int fromJson(String hex) {
      final value = hex.replaceFirst('#', '').toUpperCase();
      return int.parse(value.length == 8 ? value : 'FF$value', radix: 16);
    }

    Map<String, int> fromDart(String theme) {
      final block = RegExp(
        'static const $theme = <String, int>\\{(.*?)\\};',
        dotAll: true,
      ).firstMatch(generated);
      expect(block, isNotNull, reason: 'no $theme map in the generated file');
      return {
        for (final match in RegExp(
          "'([^']+)': 0x([0-9A-F]+),",
        ).allMatches(block!.group(1)!))
          match.group(1)!: int.parse(match.group(2)!, radix: 16),
      };
    }

    for (final theme in ['light', 'dark']) {
      final expected = {
        for (final entry in (json[theme] as Map<String, dynamic>).entries)
          entry.key: fromJson(entry.value as String),
      };
      expect(fromDart(theme), expected, reason: '$theme drifted from the JSON');
    }
  });

  // student_app #102: the rvm-ds@1 radii, sizes and motion come from the same
  // file. `dimensions.<group>.<name>` is `<group><Name>` in Dart, and
  // `motion.easing`'s four numbers are motionEasingX1, Y1, X2 and Y2.
  test('the generated dimensions match the token JSON', () {
    final json = jsonDecode(
      File('../packages/design-tokens/student.tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final generated = File(
      'lib/theme/student_tokens.g.dart',
    ).readAsStringSync();

    final expected = <String, num>{};
    final groups = json['dimensions'] as Map<String, dynamic>;
    for (final MapEntry(key: group, value: values) in groups.entries) {
      if (group.startsWith(r'$')) continue;
      for (final MapEntry(key: name, value: value)
          in (values as Map<String, dynamic>).entries) {
        if (name.startsWith(r'$')) continue;
        final dartName = '$group${name[0].toUpperCase()}${name.substring(1)}';
        if (value is List) {
          for (final (i, part) in ['X1', 'Y1', 'X2', 'Y2'].indexed) {
            expected['$dartName$part'] = value[i] as num;
          }
        } else {
          expected[dartName] = value as num;
        }
      }
    }
    expect(expected, isNotEmpty, reason: 'the JSON has no dimensions');

    final block = RegExp(
      r'abstract final class StudentDimensionValues \{(.*?)\n\}',
      dotAll: true,
    ).firstMatch(generated);
    expect(block, isNotNull, reason: 'no StudentDimensionValues in the file');
    final fromDart = {
      for (final match in RegExp(
        r'static const (\w+) = ([0-9.]+);',
      ).allMatches(block!.group(1)!))
        match.group(1)!: num.parse(match.group(2)!),
    };
    expect(fromDart, expected, reason: 'the dimensions drifted from the JSON');
  });
}
