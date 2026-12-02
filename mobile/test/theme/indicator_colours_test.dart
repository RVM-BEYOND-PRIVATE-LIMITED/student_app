import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';

import '../support/contrast.dart';
import '../support/screen.dart';

/// student_app #102: the orange (colorScheme.primary) is 2.74:1 on white,
/// under the 3:1 WCAG 1.4.11 asks of what shows a control's state. Material
/// draws a ticked box, a chosen radio, a focused field and the cursor in
/// colorScheme.primary unless the theme says otherwise, so the theme gives
/// each one the focus ring (ink on light, the orange on dark) and this test
/// holds every one of them to 3:1 on the working area (4.5:1 for the focused
/// field's label, which is text).
void main() {
  for (final (name, theme, p) in [
    ('Light', StudentTheme.light(), StudentPalette.light),
    (
      'Light, Hindi',
      StudentTheme.light(devanagari: true),
      StudentPalette.light,
    ),
    ('Dark', StudentTheme.dark(), StudentPalette.dark),
  ]) {
    void expectOnGrounds(String what, Color? colour, {double minimum = 3}) {
      expect(
        colour,
        isNotNull,
        reason: '$what has no theme colour, so Material would use primary',
      );
      for (final (ground, colourOfGround) in [
        ('bg', p.bg),
        ('surface', p.surface),
      ]) {
        expect(
          contrastRatio(colour!, colourOfGround),
          greaterThanOrEqualTo(minimum),
          reason: '$what on $ground in $name',
        );
      }
    }

    test('$name: a ticked box, a chosen radio, a focused field and the '
        'cursor reach 3:1', () {
      const chosen = {WidgetState.selected};
      final fill = theme.checkboxTheme.fillColor?.resolve(chosen);
      expectOnGrounds('a ticked check box', fill);
      expect(
        contrastRatio(theme.checkboxTheme.checkColor!.resolve(chosen)!, fill!),
        greaterThanOrEqualTo(3),
        reason: 'the tick on the ticked box in $name',
      );
      expectOnGrounds(
        'a chosen radio',
        theme.radioTheme.fillColor?.resolve(chosen),
      );
      expectOnGrounds(
        "a focused field's line",
        theme.inputDecorationTheme.focusedBorder?.borderSide.color,
      );
      expectOnGrounds(
        "a focused field's label",
        WidgetStateProperty.resolveAs<TextStyle?>(
          theme.inputDecorationTheme.floatingLabelStyle,
          {WidgetState.focused},
        )?.color,
        minimum: 4.5,
      );
      expectOnGrounds('the cursor', theme.textSelectionTheme.cursorColor);
      expectOnGrounds(
        'the selection handles',
        theme.textSelectionTheme.selectionHandleColor,
      );
    });

    test("$name: disabled and error states keep Material's own colours", () {
      final fill = theme.checkboxTheme.fillColor!;
      expect(
        fill.resolve({WidgetState.selected, WidgetState.disabled}),
        isNull,
      );
      expect(fill.resolve({WidgetState.selected, WidgetState.error}), isNull);
      expect(fill.resolve(<WidgetState>{}), isNull);
      expect(
        theme.radioTheme.fillColor!.resolve({
          WidgetState.selected,
          WidgetState.disabled,
        }),
        isNull,
      );
      expect(
        WidgetStateProperty.resolveAs<TextStyle?>(
          theme.inputDecorationTheme.floatingLabelStyle,
          {WidgetState.focused, WidgetState.error},
        )?.color,
        isNull,
        reason: 'a field in error keeps the danger label',
      );
    });

    testWidgets('$name: a focused field draws its label in the indicator', (
      tester,
    ) async {
      useSurface(tester, const Size(320, 568));
      await tester.pumpWidget(
        localized(
          const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(labelText: 'Mobile number'),
              ),
            ),
          ),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();

      final label = DefaultTextStyle.of(
        tester.element(find.text('Mobile number')),
      ).style;
      expect(label.color, p.focusRing);
      expect(contrastRatio(label.color!, p.bg), greaterThanOrEqualTo(4.5));
    });
  }
}
