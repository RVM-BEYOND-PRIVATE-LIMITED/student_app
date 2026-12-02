import 'package:core_ui/core_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';

import '../support/bundled_fonts.dart';
import '../support/screen.dart';

/// student_app #102: a row in a card shows its press and its keyboard focus
/// (WCAG 2.4.7). A row's ink (InkWell, ListTile) is drawn on the nearest
/// Material; the card's grey fill would hide the page's Material under it,
/// so the card carries its own ink layer above the fill.
void main() {
  setUpAll(loadBundledFonts);

  const cardKey = Key('card');
  final themes = [
    ('Light', StudentTheme.light()),
    ('Dark', StudentTheme.dark()),
  ];

  Future<void> pumpCard(
    WidgetTester tester,
    Widget row, {
    required ThemeData theme,
  }) async {
    useSurface(tester, const Size(360, 640));
    await tester.pumpWidget(
      localized(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Align(
              alignment: Alignment.topCenter,
              child: RepaintBoundary(
                key: cardKey,
                child: StudentCard(
                  padding: const EdgeInsets.all(RvmSpacing.sm),
                  child: row,
                ),
              ),
            ),
          ),
        ),
        theme: theme,
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Tabs onto the card's row with the keyboard look of focus on.
  Future<void> tabOnto(WidgetTester tester) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  }

  /// Presses the middle of the card and holds: the press shows once the
  /// tap is sure (kPressTimeout), then fades in.
  Future<TestGesture> pressAndHold(WidgetTester tester) async {
    final press = await tester.startGesture(
      tester.getCenter(find.byKey(cardKey)),
    );
    await tester.pump(kPressTimeout);
    await tester.pump(const Duration(milliseconds: 200));
    return press;
  }

  final rows = <(String, Widget Function())>[
    (
      'a check row',
      () => StudentCheckRow(
        value: false,
        onChanged: (_) {},
        title: 'I am 18 or older',
        detail: 'I confirm my age.',
      ),
    ),
    (
      'a list row',
      () => StudentModuleTile(
        icon: Icons.call_rounded,
        title: 'Faridabad',
        detail: '9000000001',
        onTap: () {},
      ),
    ),
  ];

  for (final (name, theme) in themes) {
    for (final (kind, row) in rows) {
      testWidgets('$name: $kind in a card shows its keyboard focus', (
        tester,
      ) async {
        await pumpCard(tester, row(), theme: theme);
        final rest = await pixelsOf(tester, find.byKey(cardKey));

        await tabOnto(tester);
        final focused = FocusManager.instance.primaryFocus?.context;
        expect(focused, isNotNull);
        expect(
          find.descendant(
            of: find.byKey(cardKey),
            matching: find.byWidget(focused!.widget),
          ),
          findsOneWidget,
          reason: 'the row took the focus',
        );
        final shown = await pixelsOf(tester, find.byKey(cardKey));
        expect(pixelsChanged(rest, shown), greaterThan(100));
      });

      testWidgets('$name: $kind in a card shows its press', (tester) async {
        await pumpCard(tester, row(), theme: theme);
        final rest = await pixelsOf(tester, find.byKey(cardKey));

        final press = await pressAndHold(tester);
        final pressed = await pixelsOf(tester, find.byKey(cardKey));
        expect(pixelsChanged(rest, pressed), greaterThan(100));

        await press.up();
        await tester.pumpAndSettle();
      });
    }
  }

  testWidgets('a row with nothing to open shows no press', (tester) async {
    await pumpCard(
      tester,
      const StudentModuleTile(icon: Icons.storefront_outlined, title: 'Pune'),
      theme: StudentTheme.light(),
    );
    final rest = await pixelsOf(tester, find.byKey(cardKey));
    final press = await pressAndHold(tester);
    expect(pixelsChanged(rest, await pixelsOf(tester, find.byKey(cardKey))), 0);
    await press.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the card keeps the text look it sits in', (tester) async {
    const ink = Color(0xFF123456);
    await tester.pumpWidget(
      localized(
        const Scaffold(
          body: DefaultTextStyle(
            style: TextStyle(color: ink, fontSize: 21),
            textAlign: TextAlign.center,
            maxLines: 2,
            child: StudentCard(child: Text('Today')),
          ),
        ),
      ),
    );
    final look = DefaultTextStyle.of(tester.element(find.text('Today')));
    expect(look.style.color, ink);
    expect(look.style.fontSize, 21);
    expect(look.textAlign, TextAlign.center);
    expect(look.maxLines, 2);
  });
}
