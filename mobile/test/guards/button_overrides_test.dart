import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// student_app #102: a filled or outlined button paints its own pill
/// (StudentPillLayer), so the pill's colour, border and corners scale with
/// a press. A screen's own fill, border or shape for such a button would
/// sit hidden under that pill, and its own text colour could vanish on the
/// theme's fill. This catches the three ways of writing one:
///
/// * `FilledButton.styleFrom(backgroundColor: ...)` (or `side:`, `shape:`;
///   also on OutlinedButton and ElevatedButton);
/// * a `ButtonStyle(...)` or a `.copyWith(...)` that sets them, given as a
///   filled, outlined or elevated button's `style:`;
/// * `StudentButtonStyles.dark(context).copyWith(...)` that sets them,
///   wherever it is (every one of those looks paints a pill).
///
/// Outside `lib/theme/` a screen picks a look from StudentButtonStyles
/// instead (dark, outline, dangerOutline, fade).
///
/// Not checked, on purpose:
///
/// * a button's own `foregroundColor`: the pill's focus ring and press tint
///   take the label colour the button resolves, so they follow it;
/// * a text button's own background: a text button has no pill fill, so it
///   shows, on the button's Material. It does not scale with the press
///   while the label does, so a filled look belongs in StudentButtonStyles
///   (the Profile hero's Sign out moves to one in the Profile pass).
List<String> hiddenButtonOverrides(String source) {
  final code = _withoutStringsAndComments(source);
  // Each call once, by the offset of its opening parenthesis, so a
  // StudentButtonStyles copyWith given as a button's style is not counted
  // twice.
  final found = <int, List<String>>{};
  void check(int open, String what) {
    if (found.containsKey(open)) return;
    found[open] = [
      for (final hit in _hidden.allMatches(_argumentsOf(code, open + 1).text))
        '${_lineOf(code, open)}: $what ${hit.group(2)}',
    ];
  }

  for (final call in _styleFrom.allMatches(code)) {
    check(call.end - 1, '${call.group(1)}.styleFrom');
  }

  for (final look in _studentLook.allMatches(code)) {
    final close = _argumentsOf(code, look.end).end;
    final copy = _copyWithNext.matchAsPrefix(code, close + 1);
    if (copy != null) {
      check(copy.end - 1, 'StudentButtonStyles.${look.group(1)} copyWith');
    }
  }

  for (final button in _pillButton.allMatches(code)) {
    final arguments = _argumentsOf(code, button.end);
    final style = _styleArgument.firstMatch(arguments.text);
    if (style == null) continue;
    final comma = arguments.text.indexOf(',', style.end);
    final value = arguments.text.substring(
      style.end,
      comma < 0 ? arguments.text.length : comma,
    );
    // Only the style's own calls: `ButtonStyle(` or `.copyWith(` at its top
    // level, not a text style's copyWith nested inside it.
    for (final inner in _styleCall.allMatches(value)) {
      final open = button.end + style.end + inner.end - 1;
      final kind = inner.group(0)!.contains('copyWith')
          ? 'copyWith'
          : 'ButtonStyle';
      check(open, '${button.group(1)} style $kind');
    }
  }

  final calls = found.keys.toList()..sort();
  return [for (final open in calls) ...found[open]!];
}

/// The style keys a pill would hide.
final _hidden = RegExp(
  r'(^|[\s,(])(backgroundColor|disabledBackgroundColor|side|shape|'
  r'backgroundBuilder)\s*:(?!:)',
);

final _styleFrom = RegExp(
  r'\b(FilledButton|OutlinedButton|ElevatedButton)\.styleFrom\(',
);

/// A filled, outlined or elevated button (the ones that wear a pill).
final _pillButton = RegExp(
  r'\b(FilledButton|OutlinedButton|ElevatedButton)'
  r'(?:\.(?:icon|tonal|tonalIcon))?\(',
);

final _studentLook = RegExp(r'\bStudentButtonStyles\.(\w+)\(');
final _copyWithNext = RegExp(r'\s*\??\.copyWith\(');
final _styleArgument = RegExp(r'(^|[\s,])style\s*:(?!:)');
final _styleCall = RegExp(r'\bButtonStyle\(|\??\.copyWith\(');

/// [source] with every string and comment blanked to spaces (line breaks
/// kept), so code in a doc comment or a string is not read as a call and
/// every offset stays the same.
String _withoutStringsAndComments(String source) {
  final out = StringBuffer();
  void blank(int from, int to) {
    for (var j = from; j < to; j++) {
      out.write(source[j] == '\n' ? '\n' : ' ');
    }
  }

  var i = 0;
  while (i < source.length) {
    final c = source[i];
    final next = i + 1 < source.length ? source[i + 1] : '';
    var end = i + 1;
    if (c == '/' && next == '/') {
      end = source.indexOf('\n', i);
      if (end < 0) end = source.length;
    } else if (c == '/' && next == '*') {
      end = source.indexOf('*/', i + 2);
      end = end < 0 ? source.length : end + 2;
    } else if (c == "'" || c == '"') {
      for (end = i + 1; end < source.length && source[end] != c; end++) {
        if (source[end] == '\\') end++;
      }
      end = end < source.length ? end + 1 : source.length;
    } else {
      out.write(c);
      i++;
      continue;
    }
    blank(i, end);
    i = end;
  }
  return out.toString();
}

/// The arguments of the call whose opening parenthesis is just before
/// [from], up to its closing parenthesis (at [end]): everything inside a
/// nested bracket is blanked, so only the call's own arguments can be read,
/// at their offsets from [from]. [code] has no strings or comments.
({String text, int end}) _argumentsOf(String code, int from) {
  final out = StringBuffer();
  var depth = 0;
  for (var i = from; i < code.length; i++) {
    final c = code[i];
    if (c == '(' || c == '[' || c == '{') {
      out.write(depth == 0 ? c : ' ');
      depth++;
    } else if (c == ')' || c == ']' || c == '}') {
      if (depth == 0) return (text: out.toString(), end: i);
      depth--;
      out.write(depth == 0 ? c : ' ');
    } else {
      out.write(depth == 0 || c == '\n' ? c : ' ');
    }
  }
  return (text: out.toString(), end: code.length);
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
    test('catches a fill, a border and a shape in styleFrom', () {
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

    test("catches a ButtonStyle or a copyWith given as a pill's style", () {
      expect(
        hiddenButtonOverrides(
          'FilledButton(\n'
          '  onPressed: go,\n'
          '  style: ButtonStyle(\n'
          '    backgroundColor: WidgetStatePropertyAll(c),\n'
          '  ),\n'
          '  child: Text(label),\n'
          ')\n'
          'OutlinedButton.icon(\n'
          '  style: theme.outlinedButtonTheme.style?.copyWith(\n'
          '    shape: WidgetStatePropertyAll(StadiumBorder()),\n'
          '  ),\n'
          ')',
        ),
        [
          '3: FilledButton style ButtonStyle backgroundColor',
          '9: OutlinedButton style copyWith shape',
        ],
      );
    });

    test('catches a StudentButtonStyles copyWith anywhere, once', () {
      expect(
        hiddenButtonOverrides(
          'final look = StudentButtonStyles.dark(context)\n'
          '    .copyWith(side: WidgetStatePropertyAll(s));\n'
          'FilledButton(\n'
          '  style: StudentButtonStyles.outline(context, expand: false)'
          '.copyWith(\n'
          '    backgroundColor: WidgetStatePropertyAll(c),\n'
          '  ),\n'
          ')',
        ),
        [
          '2: StudentButtonStyles.dark copyWith side',
          '4: StudentButtonStyles.outline copyWith backgroundColor',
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
          'TextButton.styleFrom(backgroundColor: palette.shellSurface)\n'
          'TextButton.styleFrom(foregroundColor: palette.onShell)\n'
          'TextButton(style: ButtonStyle(backgroundColor: x), child: y)\n'
          'IconButton(style: ButtonStyle(shape: x), icon: y)\n'
          'FilledButton(\n'
          '  style: StudentButtonStyles.dark(context).copyWith(\n'
          '    minimumSize: WidgetStatePropertyAll(Size(0, 44)),\n'
          '    foregroundColor: WidgetStatePropertyAll(c),\n'
          '  ),\n'
          ')\n'
          'FilledButton(\n'
          '  style: ButtonStyle(\n'
          '    textStyle: WidgetStatePropertyAll(\n'
          '      text.labelLarge?.copyWith(backgroundColor: c),\n'
          '    ),\n'
          '  ),\n'
          ')\n'
          '/// `FilledButton.styleFrom(backgroundColor: x)` in a doc comment\n'
          "const note = 'FilledButton(style: ButtonStyle(side: s))';",
        ),
        isEmpty,
      );
    });
  });
}
