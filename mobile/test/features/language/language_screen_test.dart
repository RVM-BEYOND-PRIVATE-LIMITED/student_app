import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/language/bloc/language_bloc.dart';
import 'package:rvm_student/features/language/language_screen.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/contrast.dart';
import '../../support/fakes.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

/// student_app #102, the language screen's rvm-ds@1 template pass: the
/// dark app bar, the heading and its line, the two languages as check rows
/// in one card, and Continue as the one fade. The chosen language shows by
/// its round mark, which reaches the 3:1 WCAG 1.4.11 asks of a state: ink
/// on light (the orange is 2.74:1 on white), the orange on dark.
void main() {
  setUpAll(loadBundledFonts);

  Future<LanguageBloc> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
  }) async {
    useLook(tester, look);
    final language = LanguageBloc(
      store: LanguageStore(FakeSecureStore()),
      deviceDefault: AppLanguage.en,
      saved: AppLanguage.en,
    );
    addTearDown(language.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: language,
        child: lookApp(tester, look, const LanguageScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return language;
  }

  /// The round mark's ring and fill of the row for [name].
  ({Color ring, Color? dot}) mark(WidgetTester tester, String name) {
    final row = find.ancestor(
      of: find.text(name),
      matching: find.byType(LanguageOption),
    );
    final circles = tester
        .widgetList<Container>(
          find.descendant(of: row, matching: find.byType(Container)),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.shape == BoxShape.circle)
        .toList();
    final ring = (circles.first.border! as Border).top.color;
    return (ring: ring, dot: circles.length > 1 ? circles[1].color : null);
  }

  for (final (name, look, p) in [
    ('Light', PageLook.englishLarge, StudentPalette.light),
    ('Dark', PageLook.darkLarge, StudentPalette.dark),
  ]) {
    testWidgets('$name: the chosen mark and the other ring reach 3:1', (
      tester,
    ) async {
      await open(tester, look: look);

      final chosen = mark(tester, 'English');
      final other = mark(tester, 'हिन्दी');
      expect(chosen.ring, p.focusRing);
      expect(chosen.dot, p.focusRing);
      expect(other.dot, isNull);
      for (final (what, colour) in [
        ('the chosen ring', chosen.ring),
        ('the other ring', other.ring),
      ]) {
        expect(
          contrastRatio(colour, p.surface),
          greaterThanOrEqualTo(3),
          reason: '$what on the card',
        );
      }
    });
  }

  testWidgets('the design\'s order: heading, line, one card of two rows, '
      'Continue', (tester) async {
    await open(tester);
    final heading = find.text('Choose your language');
    final line = find.text('You can change it later.');
    final card = find.byType(StudentCard);
    final fade = find.byType(StudentFadeButton);

    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byType(LanguageOption)),
      findsNWidgets(2),
    );
    double top(Finder f) => tester.getRect(f).top;
    expect(top(heading), lessThan(top(line)));
    expect(top(line), lessThan(top(card)));
    expect(top(card), lessThan(top(fade)));
    for (final row in tester.widgetList(find.byType(LanguageOption))) {
      expect(
        tester.getSize(find.byWidget(row)).height,
        greaterThanOrEqualTo(56),
      );
    }
    expect(find.byType(StudentFadeButton), findsOneWidget);
  });

  testWidgets('the dark app bar names the screen; no back arrow on the '
      'first launch', (tester) async {
    await open(tester);
    final bar = find.byType(AppBar);
    expect(
      find.descendant(of: bar, matching: find.text('Language')),
      findsOneWidget,
    );
    expect(find.byType(BackButton), findsNothing);
    final theme = Theme.of(tester.element(bar));
    expect(theme.appBarTheme.backgroundColor, StudentPalette.light.shell);
  });

  testWidgets('a tap on a row chooses it and the screen reader hears it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final language = await open(tester);

    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();

    expect(language.state.language, AppLanguage.hi);
    expect(
      tester.getSemantics(find.byType(LanguageOption).last),
      matchesSemantics(
        label: 'हिन्दी',
        value: 'Selected',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('Tab onto a language shows its focus, and a press shows', (
    tester,
  ) async {
    await open(tester);
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    final card = find.byType(StudentCard);
    final rest = await pixelsOf(tester, card);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(
      focused.findAncestorWidgetOfExactType<LanguageOption>()?.language,
      AppLanguage.en,
    );
    expect(pixelsChanged(rest, await pixelsOf(tester, card)), greaterThan(100));

    // Away from the row again, then a press on the other one.
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    expect(pixelsChanged(rest, await pixelsOf(tester, card)), 0);
    final press = await tester.startGesture(
      tester.getCenter(find.text('हिन्दी')),
    );
    await tester.pump(kPressTimeout);
    await tester.pump(const Duration(milliseconds: 200));
    expect(pixelsChanged(rest, await pixelsOf(tester, card)), greaterThan(100));
    await press.up();
    await tester.pumpAndSettle();
  });

  testWidgets('on a tablet the content keeps to 640, centred', (tester) async {
    await open(tester, look: PageLook.tablet);
    final fade = tester.getRect(find.byType(StudentFadeButton));
    expect(fade.width, lessThanOrEqualTo(640));
    expect((fade.left + fade.right) / 2, closeTo(1024 / 2, 1));
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(tester, look: look);
      await expectPageFits(tester, look);
    });
  }

  testWidgets('Dark: the page, the card and the app bar are the dark ones', (
    tester,
  ) async {
    await open(tester, look: PageLook.darkLarge);
    final context = tester.element(find.byType(LanguageOption).first);
    expect(Theme.of(context).brightness, Brightness.dark);
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(StudentCard),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (card.decoration! as BoxDecoration).color,
      StudentPalette.dark.surface,
    );
    expect(
      Theme.of(context).appBarTheme.backgroundColor,
      StudentPalette.dark.shell,
    );
  });
}
