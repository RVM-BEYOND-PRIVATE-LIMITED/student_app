import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';

import '../support/contrast.dart';
import '../support/screen.dart';

/// student_app #102: rvm-ds@1's text button is underlined and 48 high. Its
/// colour (accentDark) is ink on light, so without the underline it would
/// look like body text.
void main() {
  for (final (name, theme, p, locale) in [
    ('Light', StudentTheme.light(), StudentPalette.light, english),
    (
      'Light, Hindi',
      StudentTheme.light(devanagari: true),
      StudentPalette.light,
      hindi,
    ),
    ('Dark', StudentTheme.dark(), StudentPalette.dark, english),
  ]) {
    for (final scale in [1.0, 3.0]) {
      testWidgets('$name, text x$scale: underlined, 48 high, readable', (
        tester,
      ) async {
        useSurface(tester, const Size(320, 568));
        final label = locale == hindi
            ? 'फीस खोलें, फिर किस्तों की योजना देखें'
            : 'Open Fees, then check the instalment plan';
        await tester.pumpWidget(
          localized(
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Align(
                      alignment: AlignmentDirectional.topStart,
                      child: TextButton(onPressed: () {}, child: Text(label)),
                    ),
                  ),
                ),
              ),
            ),
            locale: locale,
            theme: theme,
          ),
        );
        expect(tester.takeException(), isNull);

        final size = tester.getSize(find.byType(TextButton));
        expect(size.height, greaterThanOrEqualTo(StudentSizes.tapMin));
        expect(size.width, greaterThanOrEqualTo(StudentSizes.tapMin));
        expect(size.width, lessThanOrEqualTo(320 - 32));

        final style = DefaultTextStyle.of(tester.element(find.text(label)));
        expect(style.style.decoration, TextDecoration.underline);
        expect(style.style.color, p.accentDark);
        expect(
          contrastRatio(style.style.color!, p.bg),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  }
}
