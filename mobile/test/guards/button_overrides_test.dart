import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// student_app #102: a filled or outlined button paints its own pill
/// (StudentPillLayer), so the pill's colour, border and corners scale with
/// a press. A screen's `FilledButton.styleFrom(backgroundColor: ...)` (or
/// `side:`, `shape:`) would sit hidden under that pill, and its own text
/// colour could vanish on the theme's fill. Outside `lib/theme/` a screen
/// picks a look from StudentButtonStyles instead (dark, outline,
/// dangerOutline, fade). A text button has no fill, so its own background
/// still shows and is not checked here.
List<String> hiddenButtonOverrides(String source) {
  final offences = <String>[];
  final call = RegExp(
    r'\b(FilledButton|OutlinedButton|ElevatedButton)\.styleFrom\(',
  );
  final hidden = RegExp(
    r'(^|[\s,(])(backgroundColor|disabledBackgroundColor|side|shape|'
    r'backgroundBuilder)\s*:(?!:)',
  );
  for (final match in call.allMatches(source)) {
    final arguments = _argumentsOf(source, match.end);
    for (final hit in hidden.allMatches(arguments)) {
      offences.add(
        '${_lineOf(source, match.start)}: ${match.group(1)}.styleFrom '
        '${hit.group(2)}',
      );
    }
  }
  return offences;
}

/// The text between the call's opening parenthesis (just before [from]) and
/// its closing one, with nested calls kept and strings and comments
/// dropped, so only the call's own arguments are read.
String _argumentsOf(String source, int from) {
  final out = StringBuffer();
  var depth = 0;
  for (var i = from; i < source.length; i++) {
    final c = source[i];
    final next = i + 1 < source.length ? source[i + 1] : '';
    if (c == '/' && next == '/') {
      final end = source.indexOf('\n', i);
      i = end < 0 ? source.length : end;
    } else if (c == '/' && next == '*') {
      final end = source.indexOf('*/', i + 2);
      i = end < 0 ? source.length : end + 1;
    } else if (c == "'" || c == '"') {
      for (i++; i < source.length && source[i] != c; i++) {
        if (source[i] == '\\') i++;
      }
    } else if (c == '(' || c == '[' || c == '{') {
      depth++;
      out.write(c);
    } else if (c == ')' || c == ']' || c == '}') {
      if (depth == 0) return out.toString();
      depth--;
      out.write(c);
    } else {
      // A nested call's own arguments are not this call's.
      if (depth == 0) out.write(c);
    }
  }
  return out.toString();
}

int _lineOf(String source, int offset) =>
    '\n'.allMatches(source.substring(0, offset)).length + 1;

void main() {
  test('no screen sets a fill, border or shape the pill would hide', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.startsWith('lib/theme/'));
    for (final file in files) {
      for (final offence in hiddenButtonOverrides(file.readAsStringSync())) {
        offenders.add('${file.path}:$offence');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Use a StudentButtonStyles look (lib/theme/student_theme.dart):\n'
          '${offenders.join('\n')}',
    );
  });

  group('the check itself', () {
    test('catches a fill, a border and a shape', () {
      expect(
        hiddenButtonOverrides(
          'FilledButton(\n'
          '  style: FilledButton.styleFrom(\n'
          '    backgroundColor: context.palette.danger,\n'
          '    foregroundColor: Theme.of(context).colorScheme.onPrimary,\n'
          '  ),\n'
          ')',
        ),
        ['2: FilledButton.styleFrom backgroundColor'],
      );
      expect(
        hiddenButtonOverrides(
          'OutlinedButton.styleFrom(side: BorderSide(color: c), '
          'shape: const StadiumBorder())',
        ),
        [
          '1: OutlinedButton.styleFrom side',
          '1: OutlinedButton.styleFrom shape',
        ],
      );
    });

    test('lets a size, a padding, a text colour and a text button pass', () {
      expect(
        hiddenButtonOverrides(
          'FilledButton.styleFrom(minimumSize: const Size.fromHeight(52))\n'
          'OutlinedButton.styleFrom(\n'
          '  minimumSize: const Size(0, 48),\n'
          '  padding: const EdgeInsets.symmetric(horizontal: 8),\n'
          '  foregroundColor: palette.fg1,\n'
          '  // backgroundColor: in a comment\n'
          '  textStyle: TextStyle(backgroundColor: palette.bg),\n'
          ')\n'
          'TextButton.styleFrom(backgroundColor: palette.shellSurface)',
        ),
        isEmpty,
      );
    });
  });
}
