import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../goldens/pseudo_locale.dart';
import '../support/screen.dart';

/// student_app #102: the lines that were green or yellow text are ink on a
/// tint, and they wrap on the smallest phone at the largest text size.
void main() {
  const hindiLine =
      'भुगतान अभी खुला नहीं है। आपका सेंटर आपके एडमिशन की पुष्टि करेगा।';

  Future<void> pump(
    WidgetTester tester,
    StudentNote note, {
    required ThemeData theme,
    Locale locale = hindi,
    double scale = 1,
  }) async {
    useSurface(tester, const Size(320, 568));
    await tester.pumpWidget(
      localized(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [note],
                ),
              ),
            ),
          ),
        ),
        locale: locale,
        theme: theme,
      ),
    );
  }

  for (final (name, theme, palette) in [
    ('light', StudentTheme.light(devanagari: true), StudentPalette.light),
    ('dark', StudentTheme.dark(devanagari: true), StudentPalette.dark),
  ]) {
    testWidgets('in $name the text is ink on the tone\'s tint', (tester) async {
      for (final (tone, tint) in [
        (StudentNoteTone.good, palette.successSoft),
        (StudentNoteTone.attention, palette.warningSoft),
      ]) {
        await pump(tester, StudentNote(hindiLine, tone: tone), theme: theme);
        final box = tester.widget<Container>(
          find.descendant(
            of: find.byType(StudentNote),
            matching: find.byType(Container),
          ),
        );
        expect((box.decoration! as BoxDecoration).color, tint);
        expect(
          tester.widget<Text>(find.text(hindiLine)).style?.color,
          palette.fg1,
        );
      }
    });

    testWidgets('in $name the long line wraps at 320 px and text x3', (
      tester,
    ) async {
      final long = PseudoLongLocalizations.lengthen(hindiLine);
      await pump(tester, StudentNote(long), theme: theme, scale: 3);
      expect(tester.takeException(), isNull);
      final size = tester.getSize(find.byType(StudentNote));
      expect(size.width, lessThanOrEqualTo(320 - 32));
      expect(
        size.height,
        greaterThan(3 * 20.0),
        reason: 'it wraps rather than clips',
      );
      expect(find.text(long), findsOneWidget);
    });
  }
}
