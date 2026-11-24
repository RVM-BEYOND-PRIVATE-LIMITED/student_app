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
/// * `accent`, `yellow` and `whatsapp` are never the colour of text, of a
///   [StudentPill]'s label or of a [StudentStat]'s value.
List<String> fillOnlyOffences(String source) {
  final offences = <String>[];
  final banned = RegExp(r'palette\.(success|warning)\b');
  for (final match in banned.allMatches(source)) {
    offences.add('${_lineOf(source, match.start)}: ${match.group(0)}');
  }

  // Calls whose argument names the colour of text, and which argument.
  const textColourArgument = {
    'TextStyle(': 'color',
    'copyWith(': 'color',
    'StudentPill(': 'color',
    'StudentStat(': 'tone',
  };
  for (final MapEntry(key: call, value: argument)
      in textColourArgument.entries) {
    final colourAsText = RegExp(
      '(?<![A-Za-z])$argument:\\s*[^,]*palette\\.(accent|yellow|whatsapp)\\b',
    );
    var from = 0;
    while (true) {
      final start = source.indexOf(call, from);
      if (start < 0) break;
      final arguments = _arguments(source, start + call.length);
      final hit = colourAsText.firstMatch(arguments);
      if (hit != null) {
        offences.add('${_lineOf(source, start)}: $call ${hit.group(0)}');
      }
      from = start + call.length;
    }
  }
  return offences;
}

/// The text between an opening parenthesis (just before [from]) and its
/// matching close.
String _arguments(String source, int from) {
  var depth = 1;
  for (var i = from; i < source.length; i++) {
    final c = source[i];
    if (c == '(') depth++;
    if (c == ')' && --depth == 0) return source.substring(from, i);
  }
  return source.substring(from);
}

int _lineOf(String source, int offset) =>
    '\n'.allMatches(source.substring(0, offset)).length + 1;

void main() {
  test('green, yellow and orange are never text outside lib/theme', () {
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
          'onYellow), or an ink icon:\n${offenders.join('\n')}',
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

    test('lets the tints, fills and orange icons through', () {
      expect(
        fillOnlyOffences(
          'palette.successSoft; palette.warningSoft; palette.yellowTint;\n'
          'StudentPill(color: palette.onYellow, background: palette.yellow)\n'
          'BoxDecoration(color: palette.accent)\n'
          'Icon(Icons.check, color: palette.accent)\n'
          'TextStyle(color: palette.accentDark)',
        ),
        isEmpty,
      );
    });
  });
}
