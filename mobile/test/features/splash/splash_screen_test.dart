import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/splash/splash_screen.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/brand_mark.dart';

import '../../support/app_harness.dart';
import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

/// student_app #102, the splash's rvm-ds@1 template pass: the logo and the
/// product name on the flat shell, no spinner and no moving dots; the logo
/// fades in once (320 ms on the design system's easing), not at all when
/// the phone asks for less motion.
void main() {
  setUpAll(loadBundledFonts);

  double opacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find.descendant(
          of: find.byType(SplashLogoFade),
          matching: find.byType(FadeTransition),
        ),
      )
      .opacity
      .value;

  testWidgets('the logo fades in once over 320 ms; nothing spins', (
    tester,
  ) async {
    await tester.pumpWidget(localized(const SplashScreen()));

    expect(opacity(tester), 0);
    expect(
      find.descendant(
        of: find.byType(SplashLogoFade),
        matching: find.byType(RvmMark),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(SplashLogoFade),
        matching: find.byType(StudentWordmark),
      ),
      findsOneWidget,
    );

    await tester.pump(StudentMotion.slow ~/ 2);
    final midway = opacity(tester);
    expect(midway, greaterThan(0));
    expect(midway, lessThan(1));
    // The design system's easing, not a straight line: past half way at
    // half the time.
    expect(midway, greaterThan(0.5));

    await tester.pump(StudentMotion.slow ~/ 2);
    expect(opacity(tester), 1);
    // Once in, nothing moves: no frame is asked for, so no dots and no
    // spinner keep the screen busy.
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('with less motion the logo is there at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(localized(const SplashScreen()));

    expect(opacity(tester), 1);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('the name is read out from the first frame', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(localized(const SplashScreen()));
    final l10n = await l10nFor(english);

    expect(opacity(tester), 0);
    expect(find.bySemanticsLabel(l10n.appTitle), findsOneWidget);
    expect(find.text(l10n.splashLoading), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the whole splash is the shell, in Light and in Dark', (
    tester,
  ) async {
    for (final (theme, palette) in [
      (StudentTheme.light(), StudentPalette.light),
      (StudentTheme.dark(), StudentPalette.dark),
    ]) {
      await tester.pumpWidget(localized(const SplashScreen(), theme: theme));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        palette.shell,
      );
    }
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      useLook(tester, look);
      await tester.pumpWidget(lookApp(tester, look, const SplashScreen()));
      await tester.pumpAndSettle();

      await expectPageFits(tester, look);
    });
  }
}
