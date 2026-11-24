import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// student_app #102, rvm-ds@1: the green and the yellow are fills only (as
/// text on white they are 1.96:1 and 1.45:1), green is for WhatsApp only, and
/// the orange is never text on white (2.74:1).
///
/// So outside `lib/theme/`:
/// * `palette.success` (the green) and `palette.warning` (the yellow) are
///   never used: good news sits on `successSoft` or `yellow` with ink on it,
///   a warning on `warningSoft`, and WhatsApp has its own `whatsapp` role;
/// * `accent`, `yellow`, `whatsapp` and `colorScheme.primary` (the orange)
///   are never the colour of text, of a button's foreground, of a
///   [StudentPill]'s label, of a [StudentStat]'s value, or of a border that
///   shows a control's state (it would be under 3:1 on white);
/// * `yellow` and `whatsapp` are never an icon's colour (1.45:1 and 1.96:1
///   on white). Orange icons are the design system's own; they stay.
List<String> fillOnlyOffences(String source) {
  final offences = <String>[];
  final banned = RegExp(r'palette\.(success|warning)\b');
  for (final match in banned.allMatches(source)) {
    offences.add('${_lineOf(source, match.start)}: ${match.group(0)}');
  }

  final asText = RegExp(
    r'palette\.(accent|yellow|whatsapp)\b|colorScheme\.primary\b',
  );
  final asIcon = RegExp(r'palette\.(yellow|whatsapp)\b');
  // Calls, the argument that names a colour, and the colours it may not be.
  final rules = <(String, String, RegExp)>[
    ('TextStyle(', 'color', asText),
    ('copyWith(', 'color', asText),
    ('StudentPill(', 'color', asText),
    ('StudentStat(', 'tone', asText),
    ('styleFrom(', 'foregroundColor', asText),
    ('BorderSide(', 'color', asText),
    ('Icon(', 'color', asIcon),
    ('IconThemeData(', 'color', asIcon),
  ];
  for (final (call, argument, colours) in rules) {
    var from = 0;
    while (true) {
      final start = source.indexOf(call, from);
      if (start < 0) break;
      from = start + call.length;
      // `Icon(` is not the end of `AnimatedIcon(` or `_StatusIcon(`.
      if (start > 0 && RegExp(r'[A-Za-z0-9_]').hasMatch(source[start - 1])) {
        continue;
      }
      final value = _topLevelArguments(source, start + call.length)[argument];
      final hit = value == null ? null : colours.firstMatch(value);
      if (hit != null) {
        offences.add(
          '${_lineOf(source, start)}: $call $argument: ${hit.group(0)}',
        );
      }
    }
  }
  return offences;
}

/// The named arguments of the call whose opening parenthesis is just before
/// [from], each with its whole value: up to the next comma at the call's own
/// level, so `Color.lerp(a, palette.accent, t)` is one value. Nested calls,
/// lists, maps and strings are skipped over.
Map<String, String> _topLevelArguments(String source, int from) {
  final arguments = <String, String>{};
  final name = RegExp(r'\s*([A-Za-z_][A-Za-z0-9_]*)\s*:(?!:)');
  var depth = 0;
  var argumentStart = from;

  void take(int end) {
    final text = source.substring(argumentStart, end);
    final match = name.matchAsPrefix(text);
    if (match != null) {
      arguments[match.group(1)!] = text.substring(match.end).trim();
    }
  }

  for (var i = from; i < source.length; i++) {
    final c = source[i];
    final next = i + 1 < source.length ? source[i + 1] : '';
    if (c == '/' && next == '/') {
      // Skip a line comment: "it's" must not open a string.
      final end = source.indexOf('\n', i);
      i = end < 0 ? source.length : end;
    } else if (c == '/' && next == '*') {
      final end = source.indexOf('*/', i + 2);
      i = end < 0 ? source.length : end + 1;
    } else if (c == "'" || c == '"') {
      // Skip a string literal (with its escapes).
      for (i++; i < source.length && source[i] != c; i++) {
        if (source[i] == '\\') i++;
      }
    } else if (c == '(' || c == '[' || c == '{') {
      depth++;
    } else if (c == ')' || c == ']' || c == '}') {
      if (depth == 0) {
        take(i);
        return arguments;
      }
      depth--;
    } else if (c == ',' && depth == 0) {
      take(i);
      argumentStart = i + 1;
    }
  }
  take(source.length);
  return arguments;
}

int _lineOf(String source, int offset) =>
    '\n'.allMatches(source.substring(0, offset)).length + 1;

void main() {
  test('green, yellow and orange are never text, and green and yellow '
      'never icons, outside lib/theme', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.startsWith('lib/theme/'));
    for (final file in files) {
      for (final offence in fillOnlyOffences(file.readAsStringSync())) {
        offenders.add('${file.path}:$offence');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Use fg1 or fg2 text on a tint (StudentNote, a yellow pill with '
          'onYellow), an ink icon, or accentDark for a chosen border:\n'
          '${offenders.join('\n')}',
    );
  });

  group('the check itself', () {
    test('finds the green and the yellow anywhere', () {
      expect(fillOnlyOffences('Icon(x, color: context.palette.success)'), [
        '1: palette.success',
      ]);
      expect(fillOnlyOffences('final c = palette.warning;'), [
        '1: palette.warning',
      ]);
    });

    test('finds orange, yellow and WhatsApp green used as text', () {
      expect(
        fillOnlyOffences('Text(x, style: TextStyle(color: palette.accent))'),
        hasLength(1),
      );
      expect(
        fillOnlyOffences(
          'text.bodySmall?.copyWith(\n  fontSize: 12,\n'
          '  color: on ? palette.yellow : palette.fg1,\n)',
        ),
        hasLength(1),
      );
      expect(
        fillOnlyOffences(
          "StudentPill(label: tr(context, 'a', 'b'), color: palette.whatsapp)",
        ),
        hasLength(1),
      );
      expect(
        fillOnlyOffences("StudentStat(value: 'v', tone: palette.accent)"),
        hasLength(1),
      );
    });

    test('finds the orange of colorScheme.primary as text or a foreground', () {
      expect(
        fillOnlyOffences(
          'Text(x, style: TextStyle(color: Theme.of(context).colorScheme.primary))',
        ),
        hasLength(1),
      );
      expect(
        fillOnlyOffences(
          'TextButton.styleFrom(\n  textStyle: text.labelLarge,\n'
          '  foregroundColor: theme.colorScheme.primary,\n)',
        ),
        hasLength(1),
      );
    });

    test('reads a whole argument, past the commas inside it', () {
      expect(
        fillOnlyOffences(
          'text.bodySmall?.copyWith(\n'
          '  color: Color.lerp(palette.fg1, palette.accent, t),\n)',
        ),
        hasLength(1),
      );
      expect(
        fillOnlyOffences(
          "StudentPill(\n  // the student's fee, (not a string)\n"
          "  label: tr(context, 'a, (b', 'c'),\n"
          '  color: palette.yellow,\n)',
        ),
        hasLength(1),
      );
    });

    test('finds the yellow and the green as icons, and orange borders', () {
      expect(
        fillOnlyOffences('Icon(Icons.verified, color: palette.yellow)'),
        hasLength(1),
      );
      expect(
        fillOnlyOffences(
          'Icon(\n  Icons.chat,\n  size: 18,\n  color: context.palette.whatsapp,\n)',
        ),
        hasLength(1),
      );
      expect(
        fillOnlyOffences(
          'BorderSide(color: selected ? palette.accent : palette.border)',
        ),
        hasLength(1),
      );
    });

    test('lets the tints, fills, orange icons and other arguments through', () {
      expect(
        fillOnlyOffences(
          'palette.successSoft; palette.warningSoft; palette.yellowTint;\n'
          'StudentPill(color: palette.onYellow, background: palette.yellow)\n'
          'BoxDecoration(color: palette.accent)\n'
          'Icon(Icons.check, color: palette.accent)\n'
          'AnimatedIcon(icon: x, progress: y, color: palette.accent)\n'
          'Icon(Icons.chat, color: palette.onWhatsapp)\n'
          'TextStyle(color: palette.accentDark)\n'
          'BorderSide(color: selected ? palette.accentDark : palette.border)\n'
          'scheme.copyWith(primary: palette.accent, onPrimary: palette.fg1)\n'
          'Container(color: palette.yellow, child: Text(x, style: '
          'TextStyle(color: palette.onYellow)))',
        ),
        isEmpty,
      );
    });
  });
}
