import 'package:core_network/core_network.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/photo_block.dart';
import 'package:rvm_student/widgets/states.dart';

import '../goldens/pseudo_locale.dart';
import '../support/app_harness.dart';
import '../support/contrast.dart';
import '../support/screen.dart';

/// student_app #102: the pieces the hand-drawn Welcome and Home share
/// (rvm-ds@1): the photo block, the video card with its round fade play
/// button, the press that scales, a section's own error and empty state,
/// and a loading line on the shell.
void main() {
  final themes = [
    ('Light', StudentTheme.light(), StudentPalette.light, english),
    (
      'Light, Hindi',
      StudentTheme.light(devanagari: true),
      StudentPalette.light,
      hindi,
    ),
    ('Dark', StudentTheme.dark(), StudentPalette.dark, english),
  ];

  Future<void> pumpOnPage(
    WidgetTester tester,
    Widget child, {
    ThemeData? theme,
    Locale locale = english,
    double textScale = 1,
    bool reduceMotion = false,
    Size size = const Size(360, 640),
  }) async {
    useSurface(tester, size);
    await tester.pumpWidget(
      localized(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: child,
              ),
            ),
          ),
        ),
        locale: locale,
        theme: theme ?? StudentTheme.light(),
      ),
    );
  }

  final card = find.byType(StudentVideoCard);

  BoxDecoration photoOf(WidgetTester tester) =>
      tester
              .widget<Container>(
                find
                    .descendant(
                      of: find.byType(StudentPhotoBlock),
                      matching: find.byType(Container),
                    )
                    .first,
              )
              .decoration!
          as BoxDecoration;

  double scaleOf(WidgetTester tester) => tester
      .widget<ScaleTransition>(
        find.descendant(of: card, matching: find.byType(ScaleTransition)),
      )
      .scale
      .value;

  group('video card', () {
    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: the photo block, the fade play button, the title '
          'and its caption', (tester) async {
        await pumpOnPage(
          tester,
          StudentVideoCard(
            title: 'AutoCAD basics',
            caption: 'AutoCAD · 20 min',
            onTap: () {},
          ),
          theme: theme,
          locale: locale,
        );
        final photo = photoOf(tester);
        expect(photo.color, p.photo);
        expect(photo.borderRadius, BorderRadius.circular(StudentRadii.card));
        // About half as high as wide: 328 wide on a 360 phone.
        expect(tester.getSize(find.byType(StudentPhotoBlock)).height, 164);

        final disc =
            tester
                    .widget<Container>(
                      find
                          .ancestor(
                            of: find.byIcon(Icons.play_arrow_rounded),
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration;
        expect(disc.shape, BoxShape.circle);
        expect((disc.gradient! as LinearGradient).colors, [
          p.primaryFrom,
          p.primaryTo,
        ]);
        expect(
          tester.getSize(find.byIcon(Icons.play_arrow_rounded).first),
          const Size(28, 28),
        );
        final play = tester.getSize(
          find
              .ancestor(
                of: find.byIcon(Icons.play_arrow_rounded),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(play, const Size.square(StudentVideoCard.playSize));
        expect(
          tester.widget<Icon>(find.byIcon(Icons.play_arrow_rounded)).color,
          p.onAccent,
        );
        expect(contrastRatio(p.onAccent, p.primaryTo), greaterThanOrEqualTo(3));

        expect(find.text('AutoCAD basics'), findsOneWidget);
        expect(find.text('AutoCAD · 20 min'), findsOneWidget);
      });
    }

    testWidgets('the block keeps its shape from a phone to a tablet', (
      tester,
    ) async {
      await pumpOnPage(
        tester,
        StudentVideoCard(title: 'A', onTap: () {}),
        size: const Size(320, 568),
      );
      expect(tester.getSize(find.byType(StudentPhotoBlock)).height, 144);

      await pumpOnPage(
        tester,
        StudentVideoCard(title: 'A', onTap: () {}),
        size: const Size(1024, 1366),
      );
      expect(tester.getSize(find.byType(StudentPhotoBlock)).height, 280);
    });

    testWidgets('one button to the screen reader, with the title and the '
        'caption', (tester) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await pumpOnPage(
        tester,
        StudentVideoCard(
          title: 'AutoCAD basics',
          caption: '20 min',
          onTap: () => taps++,
        ),
      );
      final node = tester.getSemantics(
        find.descendant(of: card, matching: find.byType(InkWell)),
      );
      expect(
        node,
        matchesSemantics(
          label: 'AutoCAD basics\n20 min',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      await tester.tap(card);
      expect(taps, 1);
      semantics.dispose();
    });

    testWidgets('a press scales it to 0.97 in 120 ms with no ripple, then '
        'back', (tester) async {
      await pumpOnPage(tester, StudentVideoCard(title: 'Go', onTap: () {}));
      final animated = tester.widget<AnimatedScale>(
        find.descendant(of: card, matching: find.byType(AnimatedScale)),
      );
      expect(animated.duration, StudentMotion.fast);
      expect(animated.curve, StudentMotion.easing);
      final ink = tester.widget<InkWell>(
        find.descendant(of: card, matching: find.byType(InkWell)),
      );
      expect(ink.splashFactory, NoSplash.splashFactory);

      final gesture = await tester.startGesture(tester.getCenter(card));
      await tester.pump(kPressTimeout);
      await tester.pump(StudentMotion.fast);
      expect(scaleOf(tester), closeTo(StudentPressable.pressedScale, 0.0001));
      await gesture.up();
      await tester.pump();
      await tester.pump(StudentMotion.fast);
      expect(scaleOf(tester), 1);
    });

    testWidgets('with less motion a press tints and never scales', (
      tester,
    ) async {
      await pumpOnPage(
        tester,
        StudentVideoCard(title: 'Go', onTap: () {}),
        reduceMotion: true,
      );
      final gesture = await tester.startGesture(tester.getCenter(card));
      await tester.pump(kPressTimeout);
      await tester.pump(StudentMotion.fast);
      expect(scaleOf(tester), 1);
      final tint = tester
          .widgetList<DecoratedBox>(
            find.descendant(of: card, matching: find.byType(DecoratedBox)),
          )
          .firstWhere((box) => box.position == DecorationPosition.foreground);
      expect(
        (tint.decoration as BoxDecoration).color,
        StudentPalette.light.fg1.withValues(alpha: 0.12),
      );
      await gesture.up();
      await tester.pump();
    });

    for (final (name, theme, _, locale) in themes) {
      testWidgets('$name: a long title at three times text fits a 320 '
          'phone', (tester) async {
        final title = locale == hindi
            ? 'वीएमसी पर पहला दिन: मशीन चालू करने से पहले की पूरी जाँच'
            : 'First day on the VMC: every check before the machine starts';
        await pumpOnPage(
          tester,
          StudentVideoCard(title: title, caption: title, onTap: () {}),
          theme: theme,
          locale: locale,
          textScale: 3,
          size: const Size(320, 568),
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSize(card).width, 320 - 32);
      });
    }
  });

  group('a section\'s own states', () {
    testWidgets('an error: the cause, the request id and Try again as the '
        'dark pill', (tester) async {
      var retries = 0;
      await pumpOnPage(
        tester,
        StudentSectionError(
          failure: const ServerFailure.status(500, requestId: 'req-42'),
          onRetry: () => retries++,
        ),
      );
      final en = await l10nFor(english);
      expect(find.text(en.errorServerTitle), findsOneWidget);
      expect(find.text(en.errorServerBody), findsOneWidget);
      expect(find.text('req-42'), findsOneWidget);
      final retry = find.ancestor(
        of: find.text('Try again'),
        matching: find.bySubtype<FilledButton>(),
      );
      expect(retry, findsOneWidget);
      final layer = find.descendant(
        of: retry,
        matching: find.byType(StudentPillLayer),
      );
      expect(tester.getSize(layer).height, StudentSizes.controlMd);
      expect(tester.getSize(retry).height, greaterThanOrEqualTo(48));
      await tester.tap(retry);
      expect(retries, 1);
    });

    testWidgets('an error in Hindi at three times text fits a 320 phone', (
      tester,
    ) async {
      await pumpOnPage(
        tester,
        StudentSectionError(
          failure: const NoConnectionFailure(),
          onRetry: () {},
        ),
        theme: StudentTheme.light(devanagari: true),
        locale: hindi,
        textScale: 3,
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      expect(englishOnScreen(tester), isEmpty);
    });

    testWidgets('an error with its reference ID in the long pseudo-locale at '
        'three times text fits a 320 x 568 phone', (tester) async {
      useSurface(tester, const Size(320, 568));
      var retries = 0;
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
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
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(3)),
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: StudentSectionError(
                    failure: const ServerFailure.status(
                      500,
                      requestId: 'req-42',
                    ),
                    onRetry: () => retries++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final long = PseudoLongLocalizations();
      // Home's error lines, lengthened: the title and line, the reference
      // label, its copy button's hint and Try again.
      for (final line in [
        long.errorServerTitle,
        long.errorServerBody,
        long.requestIdLabel,
        long.retry,
      ]) {
        final text = find.text(line);
        expect(text, findsOneWidget, reason: line);
        final rect = tester.getRect(text);
        expect(rect.left, greaterThanOrEqualTo(0), reason: line);
        expect(rect.right, lessThanOrEqualTo(320), reason: line);
      }
      // Copy reference ID, the outline pill under the reference.
      final copy = find.ancestor(
        of: find.text(long.copyRequestId),
        matching: find.bySubtype<OutlinedButton>(),
      );
      expect(copy, findsOneWidget);
      expect(tester.getRect(copy).right, lessThanOrEqualTo(320 - 20));
      final retry = find.ancestor(
        of: find.text(long.retry),
        matching: find.bySubtype<FilledButton>(),
      );
      final button = tester.getRect(retry);
      expect(button.right, lessThanOrEqualTo(320 - 20));
      expect(button.height, greaterThanOrEqualTo(48));
      // The label is not cut: it is as tall as all its lines.
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text(long.retry),
          matching: find.byType(RichText),
        ),
      );
      expect(label.didExceedMaxLines, isFalse);
      expect(
        tester.getRect(find.text(long.retry)).bottom,
        lessThanOrEqualTo(button.bottom),
      );
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      expect(retries, 1);
    });

    testWidgets('empty: the icon and one muted line', (tester) async {
      await pumpOnPage(
        tester,
        const StudentSectionEmpty(
          icon: Icons.play_circle_outline_rounded,
          message: 'Nothing yet',
        ),
      );
      expect(find.text('Nothing yet'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Nothing yet')).style?.color,
        StudentPalette.light.fg2,
      );
    });
  });

  for (final (name, theme, p, _) in themes) {
    testWidgets('$name: a loading line on the shell is the shell grey', (
      tester,
    ) async {
      await pumpOnPage(
        tester,
        const ShimmerBox(height: 16, onShell: true),
        theme: theme,
        reduceMotion: true,
      );
      final box = tester.widget<Container>(
        find.descendant(
          of: find.byType(ShimmerBox),
          matching: find.byType(Container),
        ),
      );
      expect((box.decoration! as BoxDecoration).color, p.shellSurface2);
    });
  }
}
