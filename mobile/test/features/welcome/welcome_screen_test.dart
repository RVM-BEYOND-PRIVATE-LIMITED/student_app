import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/env/student_env.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/features/welcome/welcome_screen.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/brand_mark.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/photo_block.dart';

import '../../goldens/pseudo_locale.dart';
import '../../support/app_harness.dart';
import '../../support/bundled_fonts.dart';
import '../../support/fakes.dart';
import '../../support/screen.dart';

/// student_app #102, step 14: the hand-drawn Welcome (rvm-ds@1). Dark
/// whatever the app's theme, the photo block on top, today's words, then
/// Sign in (the one fade), Change language on the shell and the Developer
/// menu. No video and no claims until they are signed off.
void main() {
  setUpAll(loadBundledFonts);

  Future<void> launch(
    WidgetTester tester, {
    String language = 'en',
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    useSurface(tester, size);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await AppHarness(
      store: FakeSecureStore({LanguageStore.key: language}),
    ).launch(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  }

  /// Welcome alone in the long-text locale (it lives under test/ only, so
  /// the app cannot launch in it).
  Future<void> launchLong(
    WidgetTester tester, {
    required Size size,
    required double textScale,
  }) async {
    useSurface(tester, size);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: StudentEnv.resolve(flavor: 'dev', host: ''),
        child: MaterialApp(
          theme: StudentTheme.light(devanagari: true),
          locale: pseudoLocale,
          supportedLocales: [
            ...AppLocalizations.supportedLocales,
            pseudoLocale,
          ],
          localizationsDelegates: const [
            PseudoLongLocalizationsDelegate(),
            ...AppLocalizations.localizationsDelegates,
          ],
          home: const WelcomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final dark = StudentPalette.dark;

  testWidgets('dark whatever the app theme: the whole screen is the shell', (
    tester,
  ) async {
    await launch(tester);
    final l10n = await l10nFor(english);
    // Signed out, the app itself is Light.
    expect(
      Theme.of(tester.element(find.byType(WelcomeScreen))).brightness,
      Brightness.light,
    );
    final view = find.descendant(
      of: find.byType(WelcomeScreen),
      matching: find.byType(Scaffold),
    );
    expect(Theme.of(tester.element(view)).brightness, Brightness.dark);
    expect(tester.widget<Scaffold>(view).backgroundColor, dark.shell);
    expect(
      tester.widget<Text>(find.text(l10n.welcomeTitle)).style?.color,
      dark.onShell,
    );
    expect(
      tester.widget<Text>(find.text(l10n.welcomeBody)).style?.color,
      dark.shellMuted,
    );
  });

  testWidgets('the design\'s order with today\'s words: photo, caption, '
      'headline, the three facts, the line, Sign in, Change language', (
    tester,
  ) async {
    await launch(tester);
    final l10n = await l10nFor(english);
    double top(Finder finder) => tester.getRect(finder).top;

    final photo = find.byKey(WelcomeScreen.photoKey);
    expect(photo, findsOneWidget);
    final order = [
      photo,
      find.text('LEARN A TRADE. BUILD A CAREER.', skipOffstage: false),
      find.text(l10n.welcomeTitle, skipOffstage: false),
      find.text('Your admission and fees', skipOffstage: false),
      find.text('Classes and attendance', skipOffstage: false),
      find.text('Jobs and placement', skipOffstage: false),
      find.text(l10n.welcomeBody, skipOffstage: false),
      find.byType(StudentFadeButton, skipOffstage: false),
      find.text(l10n.changeLanguage, skipOffstage: false),
      find.text(
        'One mobile number. One code. No password.',
        skipOffstage: false,
      ),
      find.text(l10n.openDeveloperMenu, skipOffstage: false),
    ];
    for (var i = 1; i < order.length; i++) {
      expect(
        top(order[i]),
        greaterThan(top(order[i - 1])),
        reason: '${order[i]} after ${order[i - 1]}',
      );
    }
    // Sign in and Change language both show without a scroll.
    expect(
      tester.getRect(find.text(l10n.changeLanguage)).bottom,
      lessThan(844),
    );

    // On a tablet the footer sits at the foot of the screen, as drawn.
    useSurface(tester, const Size(1024, 1366));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text(l10n.openDeveloperMenu)).bottom,
      greaterThan(1366 - 80),
    );
  });

  testWidgets('the photo block is static: the photo colour, the logo 84 '
      'wide and "Student"; no video and no claims yet', (tester) async {
    await launch(tester);
    final block = find.byKey(WelcomeScreen.photoKey);
    final box =
        tester
                .widget<Container>(
                  find
                      .descendant(of: block, matching: find.byType(Container))
                      .first,
                )
                .decoration!
            as BoxDecoration;
    expect(box.color, dark.photo);
    expect(box.borderRadius, BorderRadius.circular(StudentRadii.card));
    // The design's 330 is for the video; the still block is 234 on a 390
    // phone.
    expect(tester.getSize(block).height, 234);
    expect(
      tester.getSize(
        find.descendant(of: block, matching: find.byType(RvmMark)),
      ),
      within(distance: 0.1, from: const Size(84, 84 * 123.41 / 495.83)),
    );
    expect(
      find.descendant(of: block, matching: find.byType(StudentWordmark)),
      findsOneWidget,
    );
    // No play button: nothing plays until the video is signed off.
    expect(find.byType(StudentVideoCard), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    for (final claim in ['₹', '18,000', 'centres', 'for life']) {
      expect(find.textContaining(claim), findsNothing, reason: claim);
    }
  });

  testWidgets('Sign in is the one fade, 58 high with the arrow after it; '
      'Change language is the outline pill on the shell', (tester) async {
    await launch(tester);
    final l10n = await l10nFor(english);
    final fade = find.byType(StudentFadeButton);
    expect(fade, findsOneWidget);
    expect(
      find.descendant(of: fade, matching: find.text(l10n.welcomeSignIn)),
      findsOneWidget,
    );
    expect(
      tester.getSize(
        find.descendant(of: fade, matching: find.byType(StudentPillLayer)),
      ),
      within(distance: 0.01, from: const Size(350, StudentSizes.controlXl)),
    );
    expect(
      tester.getRect(find.byIcon(Icons.arrow_forward_rounded)).left,
      greaterThan(tester.getRect(find.text(l10n.welcomeSignIn)).right),
    );

    final language = find.ancestor(
      of: find.text(l10n.changeLanguage),
      matching: find.bySubtype<OutlinedButton>(),
    );
    final pill = find.descendant(
      of: language,
      matching: find.byType(StudentPillLayer),
    );
    final layer = tester.widget<StudentPillLayer>(pill);
    expect(layer.color, dark.shellSurface);
    expect(layer.side.color, dark.shellBorder);
    expect(tester.getSize(pill).height, StudentSizes.controlLg);
    expect(
      find.descendant(
        of: language,
        matching: find.byIcon(Icons.language_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Sign in and Change language keep their places in the flow', (
    tester,
  ) async {
    await launch(tester);
    final l10n = await l10nFor(english);
    await tester.ensureVisible(find.text(l10n.changeLanguage));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.changeLanguage));
    await tester.pumpAndSettle();
    expect(find.text(l10n.languageTitle), findsOneWidget);
  });

  for (final (name, language) in [
    ('English', 'en'),
    ('Hindi', 'hi'),
    ('the long locale', 'long'),
  ]) {
    testWidgets('$name at 320 x 568 and three times text: nothing '
        'overflows, the headline keeps its words whole, and the footer '
        'scrolls into view', (tester) async {
      if (language == 'long') {
        await launchLong(tester, size: const Size(320, 568), textScale: 3);
      } else {
        await launch(
          tester,
          language: language,
          size: const Size(320, 568),
          textScale: 3,
        );
      }
      expect(tester.takeException(), isNull);
      final title = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.textScaler != null &&
            widget.style?.fontSize == 40,
      );
      expect(title, findsOneWidget);
      final scale = tester.widget<Text>(title).textScaler!.scale(40) / 40;
      expect(scale, greaterThan(1));
      expect(scale, lessThanOrEqualTo(3));
      expect(tester.getSize(title).width, lessThanOrEqualTo(320 - 40));
      if (language == 'en') {
        // "Welcome" is one word: one line, not split.
        expect(tester.getSize(title).height, closeTo(44 * scale, 1));
      }

      final scroller = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.bySubtype<OutlinedButton>(),
        200,
        scrollable: scroller,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final button in [
        find.byType(StudentFadeButton),
        find.bySubtype<OutlinedButton>(),
      ]) {
        final rect = tester.getRect(button);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        expect(rect.height, greaterThanOrEqualTo(48));
      }
      if (language != 'en') {
        expect(englishOnScreen(tester), isEmpty);
      }
    });
  }

  for (final (size, textScale) in [
    (const Size(568, 320), 1.0),
    (const Size(568, 320), 3.0),
    (const Size(800, 600), 1.0),
  ]) {
    testWidgets('turned ${size.width.toInt()} x ${size.height.toInt()} at '
        '${textScale}x text: the photo block beside the words', (tester) async {
      await launch(tester, size: size, textScale: textScale);
      final l10n = await l10nFor(english);
      expect(tester.takeException(), isNull);
      final photo = tester.getRect(find.byKey(WelcomeScreen.photoKey));
      final title = tester.getRect(
        find.text(l10n.welcomeTitle, skipOffstage: false),
      );
      expect(photo.right, lessThan(title.left));
      expect(photo.bottom, lessThanOrEqualTo(size.height));
      if (textScale == 1 && size.height >= 600) {
        // Sign in shows without a scroll.
        expect(
          tester.getRect(find.byType(StudentFadeButton)).bottom,
          lessThan(size.height),
        );
      }
    });
  }

  testWidgets('a tablet held upright: the content keeps to 560', (
    tester,
  ) async {
    await launch(tester, size: const Size(1024, 1366));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(WelcomeScreen.photoKey)).width, 560);
    expect(tester.getSize(find.byType(StudentFadeButton)).width, 560 - 40);
  });
}
