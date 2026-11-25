import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/home/home_shell.dart';
import 'package:rvm_student/features/home/home_tab.dart';
import 'package:rvm_student/features/home/student_tab_bar.dart';
import 'package:rvm_student/features/jobs/jobs_tab.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/features/modules/more_tab.dart';
import 'package:rvm_student/features/profile/profile_tab.dart';
import 'package:rvm_student/features/theme/theme_store.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/brand_mark.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/screen.dart';

/// The signed-in shell (rvm-ds@1, student_app #102): the dark app bar, the
/// summary block, the floating tab bar and the tab change.
void main() {
  testWidgets('the shell app bar: the logo and "Student" on the shell', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _signIn(tester);

    final bar = tester.widget<AppBar>(
      find.descendant(
        of: find.byType(HomeShell),
        matching: find.byType(AppBar),
      ),
    );
    expect(bar.automaticallyImplyLeading, isFalse);
    final appBar = find.byType(AppBar);
    expect(tester.getSize(appBar).height, StudentSizes.appBar);
    expect(_appBarColour(tester), StudentPalette.light.shell);
    // The logo is 60 wide (the logo's minimum is 56).
    expect(
      tester.getSize(
        find.descendant(of: appBar, matching: find.byType(RvmMark)),
      ),
      within(distance: 0.1, from: const Size(60, 60 * 123.41 / 495.83)),
    );
    expect(
      find.descendant(of: appBar, matching: find.text('Student')),
      findsOneWidget,
    );
    // Read out once, as the app's name, a heading.
    expect(find.semantics.byLabel('RVM Student'), findsOne);
    semantics.dispose();
  });

  testWidgets('the app bar and the tab bar stay dark in the dark theme', (
    tester,
  ) async {
    await _signIn(
      tester,
      extra: {ThemeStore.choiceKey: 'dark', ThemeStore.openKey: 'true'},
      theme: 'dark',
    );

    final dark = StudentPalette.dark;
    expect(_appBarColour(tester), dark.shell);
    final tabBar = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(StudentTabBar),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((tabBar.decoration as ShapeDecoration).color, dark.shell);
    expect(
      Theme.of(tester.element(find.byType(HomeTab))).brightness,
      Brightness.dark,
    );
    // Home's own summary block is the shell.
    final hero = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byKey(HomeTab.heroKey),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((hero.decoration as BoxDecoration).color, dark.shell);

    // So is the shell's summary block on the other tabs, with its words.
    await tester.tap(_tabLabel('Jobs'));
    await tester.pumpAndSettle();
    final summary = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byKey(HomeShell.summaryKey),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((summary.decoration as BoxDecoration).color, dark.shell);
    final title = find.descendant(
      of: find.byKey(HomeShell.summaryKey),
      matching: find.text('Jobs'),
    );
    expect(tester.widget<Text>(title).style?.color, dark.onShell);
  });

  testWidgets('the tabs follow today\'s order and build only the open one', (
    tester,
  ) async {
    await _signIn(tester);

    final labels = tester
        .widget<StudentTabBar>(find.byType(StudentTabBar))
        .destinations
        .map((tab) => tab.label);
    expect(labels, ['Home', 'Jobs', 'More', 'Profile']);
    expect(find.byType(HomeTab), findsOneWidget);

    for (final (label, tab) in [
      ('Jobs', JobsTab),
      ('More', MoreTab),
      ('Profile', ProfileTab),
      ('Home', HomeTab),
    ]) {
      await tester.tap(_tabLabel(label));
      await tester.pumpAndSettle();
      expect(find.byType(tab), findsOneWidget);
      if (tab == HomeTab) {
        // Home draws its own summary block; the shell shows none.
        expect(find.byKey(HomeShell.summaryKey), findsNothing);
        expect(find.byKey(HomeTab.heroKey), findsOneWidget);
        continue;
      }
      // The summary block names the open tab, and only that one.
      expect(
        find.descendant(
          of: find.byKey(HomeShell.summaryKey),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
      for (final other in ['Home', 'Jobs', 'More', 'Profile']) {
        if (other == label) continue;
        expect(
          find.descendant(
            of: find.byKey(HomeShell.summaryKey),
            matching: find.text(other),
          ),
          findsNothing,
        );
      }
      for (final other in [HomeTab, JobsTab, MoreTab, ProfileTab]) {
        if (other != tab) expect(find.byType(other), findsNothing);
      }
    }
  });

  testWidgets('a tab change fades through in 200 ms; the old tab takes no '
      'taps meanwhile', (tester) async {
    await _signIn(tester);
    // The harness asks for less motion; this test wants the motion. A tab
    // keeps the timing it opened with, so open Jobs first.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.pump();
    await tester.tap(_tabLabel('Jobs'));
    await tester.pumpAndSettle();

    await tester.tap(_tabLabel('More'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    // Both are on screen for a moment: Jobs going out, More coming in.
    expect(find.byType(JobsTab), findsOneWidget);
    expect(find.byType(MoreTab), findsOneWidget);
    final going = tester.widget<IgnorePointer>(
      find
          .ancestor(
            of: find.byType(JobsTab),
            matching: find.byType(IgnorePointer),
          )
          .first,
    );
    expect(going.ignoring, isTrue);
    final coming = tester.widget<IgnorePointer>(
      find
          .ancestor(
            of: find.byType(MoreTab),
            matching: find.byType(IgnorePointer),
          )
          .first,
    );
    expect(coming.ignoring, isFalse);

    await tester.pump(StudentMotion.base);
    await tester.pumpAndSettle();
    expect(find.byType(JobsTab), findsNothing);
    expect(find.byType(MoreTab), findsOneWidget);
  });

  testWidgets('with less motion the new tab shows at once', (tester) async {
    await _signIn(tester);

    await tester.tap(_tabLabel('Profile'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ProfileTab), findsOneWidget);
    expect(find.byType(HomeTab), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('on the way to Home the summary block folds up into the app '
      'bar in 200 ms, painted all the way, and comes back down', (
    tester,
  ) async {
    await _signIn(tester);
    // The harness asks for less motion; this test wants the motion.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.pump();

    final summary = find.byKey(HomeShell.summaryKey);
    final fold = find.ancestor(
      of: summary,
      matching: find.byType(SizeTransition),
    );
    final appBarBottom = tester.getRect(find.byType(AppBar)).bottom;
    final easing = StudentMotion.easing;
    // Where the open tab is laid out (its own rise as it fades in aside).
    Rect slotOf(Type tab) => tester.getRect(
      find
          .ancestor(of: find.byType(tab), matching: find.byType(Expanded))
          .first,
    );

    // Home to Jobs: the block slides down from under the app bar.
    await tester.tap(_tabLabel('Jobs'));
    await tester.pump();
    final opening = tester.widget<SizeTransition>(fold);
    final curve = opening.sizeFactor as CurvedAnimation;
    expect(curve.curve, easing);
    expect((curve.parent as AnimationController).duration, StudentMotion.base);
    // Its rounded foot leads: the bottom of the block shows first.
    expect(opening.axisAlignment, 1);
    await tester.pump(StudentMotion.base ~/ 2);
    expect(curve.value, closeTo(easing.transform(0.5), 0.01));
    expect(tester.getRect(fold).top, appBarBottom);
    await tester.pump(StudentMotion.base);
    await tester.pump(StudentMotion.base);
    final full = tester.getRect(fold).height;
    expect(full, greaterThan(0));
    expect(slotOf(JobsTab).top, appBarBottom + full);

    // Jobs to Home: the block keeps Jobs' words and the shell colour while
    // it folds, so no band of the page shows between the app bar and
    // Home's own block.
    await tester.tap(_tabLabel('Home'));
    await tester.pump();
    final closing = tester.widget<SizeTransition>(fold).sizeFactor;
    var last = full;
    const step = Duration(milliseconds: 40);
    for (var at = step; at < StudentMotion.base; at += step) {
      await tester.pump(step);
      final reason = '${at.inMilliseconds} ms';
      expect(summary, findsOneWidget, reason: reason);
      // On the kit's easing, back the way it came.
      expect(
        closing.value,
        closeTo(
          easing.transform(
            1 - at.inMicroseconds / StudentMotion.base.inMicroseconds,
          ),
          0.01,
        ),
        reason: reason,
      );
      expect(
        find.descendant(of: summary, matching: find.text('Jobs')),
        findsOneWidget,
        reason: reason,
      );
      final colour =
          (tester
                      .widget<DecoratedBox>(
                        find
                            .descendant(
                              of: summary,
                              matching: find.byType(DecoratedBox),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration)
              .color;
      expect(colour, StudentPalette.light.shell, reason: reason);
      final band = tester.getRect(fold);
      expect(band.top, appBarBottom, reason: reason);
      expect(band.height, greaterThan(0), reason: reason);
      expect(band.height, lessThan(last), reason: reason);
      last = band.height;
      // Home starts right where the block ends: no band of the page.
      expect(slotOf(HomeTab).top, band.bottom, reason: reason);
    }
    await tester.pump(StudentMotion.base);
    await tester.pump(StudentMotion.base);
    // Folded away, the block is dropped, not kept at no height.
    expect(summary, findsNothing);
    expect(slotOf(HomeTab).top, appBarBottom);
    expect(tester.getRect(find.byType(HomeTab)).top, appBarBottom);

    // The skeleton's shimmer never settles with the motion on.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
  });

  testWidgets('with less motion the summary block comes and goes at once', (
    tester,
  ) async {
    await _signIn(tester);
    final summary = find.byKey(HomeShell.summaryKey);
    final appBarBottom = tester.getRect(find.byType(AppBar)).bottom;

    await tester.tap(_tabLabel('Jobs'));
    await tester.pump();
    final fold = find.ancestor(
      of: summary,
      matching: find.byType(SizeTransition),
    );
    expect(tester.widget<SizeTransition>(fold).sizeFactor.value, 1);
    final full = tester.getRect(fold).height;
    await tester.pumpAndSettle();
    expect(tester.getRect(fold).height, full);
    // No easing of its height anywhere in the shell above the tab.
    expect(
      find.descendant(of: summary, matching: find.byType(AnimatedSize)),
      findsNothing,
    );

    await tester.tap(_tabLabel('Home'));
    await tester.pump();
    expect(summary, findsNothing);
    expect(tester.getRect(find.byType(HomeTab)).top, appBarBottom);
    await tester.pumpAndSettle();
  });

  testWidgets('no content sits under the tab bar', (tester) async {
    await _signIn(tester);

    final barTop = tester.getRect(find.byType(StudentTabBar)).top;
    for (final (label, tab) in [
      ('Home', HomeTab),
      ('More', MoreTab),
      ('Profile', ProfileTab),
    ]) {
      await tester.tap(_tabLabel(label));
      await tester.pumpAndSettle();
      final scroller = find
          .descendant(of: find.byType(tab), matching: find.byType(Scrollable))
          .first;
      // Scrolled to its end, the tab's last line is still above the bar.
      await tester.fling(scroller, const Offset(0, -3000), 3000);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(tab)).bottom,
        lessThanOrEqualTo(barTop),
      );
      expect(tester.getRect(scroller).bottom, lessThanOrEqualTo(barTop));
    }
  });

  // The tab change's switcher used to lay tabs out loosely and centred, so
  // a tab shorter than the space (More on a tablet) floated in the middle.
  testWidgets('on a tablet every tab fills the space under the summary '
      '(Home: under the app bar), top first', (tester) async {
    await _signIn(tester);
    useSurface(tester, const Size(1024, 1366));
    await tester.pumpAndSettle();

    final barTop = tester.getRect(find.byType(StudentTabBar)).top;
    for (final (label, tab) in [
      ('More', MoreTab),
      ('Profile', ProfileTab),
      ('Jobs', JobsTab),
      ('Home', HomeTab),
    ]) {
      await tester.tap(_tabLabel(label));
      await tester.pumpAndSettle();
      // Home starts right under the app bar (its own block is in it).
      final top = tab == HomeTab
          ? tester.getRect(find.byType(AppBar)).bottom
          : tester.getRect(find.byKey(HomeShell.summaryKey)).bottom;
      final body = tester.getRect(find.byType(tab));
      expect(body.top, top, reason: label);
      expect(body.bottom, barTop, reason: label);
      expect(body.left, 0, reason: label);
      expect(body.right, 1024, reason: label);
    }
  });

  testWidgets('an open keyboard on a small phone: nothing overflows and the '
      'tab ends above the keyboard', (tester) async {
    await _signIn(tester);
    useSurface(tester, const Size(320, 568));
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(HomeTab)).bottom,
      lessThanOrEqualTo(568 - 280),
    );
  });

  for (final (name, store) in [('English', 'en'), ('Hindi', 'hi')]) {
    testWidgets('$name at 320 x 568 and three times text: every tab fits', (
      tester,
    ) async {
      await _signIn(tester, language: store);
      useSurface(tester, const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      final labels = tester
          .widget<StudentTabBar>(find.byType(StudentTabBar))
          .destinations
          .map((tab) => tab.label)
          .toList();
      for (final label in [...labels.skip(1), labels.first]) {
        await tester.tap(_tabLabel(label));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: label);
        // The summary block keeps to its share; the tab gets the rest.
        final bar = tester.getRect(find.byType(StudentTabBar));
        expect(bar.bottom, 568);
        expect(bar.height, lessThan(568 / 4));
      }
    });
  }
}

/// The label of a tab in the bar (the summary block repeats the open one).
Finder _tabLabel(String label) =>
    find.descendant(of: find.byType(StudentTabBar), matching: find.text(label));

Color? _appBarColour(WidgetTester tester) => tester
    .widget<Material>(
      find
          .descendant(of: find.byType(AppBar), matching: find.byType(Material))
          .first,
    )
    .color;

/// Launches the app, signs in with a phone and a code, and lands on Home.
Future<void> _signIn(
  WidgetTester tester, {
  String language = 'en',
  Map<String, String> extra = const {},
  String? theme,
}) async {
  final adapter = ScriptedAdapter((options, _) {
    if (options.path == StudentApi.otpRequestPath) {
      return jsonReply(201, _challenge);
    }
    if (options.path == StudentApi.otpVerifyPath) {
      return jsonReply(200, {
        'tokens': _tokens,
        'account': {..._account, 'language': language},
        'created': false,
      });
    }
    if (options.path == StudentApi.placementPromptsPath) {
      return jsonReply(200, {'prompts': <Object>[]});
    }
    if (options.path == StudentApi.preferencesPath && theme != null) {
      return jsonReply(200, {'theme': theme, 'theme_open': true});
    }
    if (options.path == StudentApi.consentRequestsPath) {
      return jsonReply(200, {'requests': <Object>[]});
    }
    if (options.path == StudentApi.jobsAccessPath) {
      return jsonReply(200, {
        'allowed': false,
        'reason': 'fee_pending',
        'reasons': ['fee_pending'],
        'stage': 'registered',
        'checked_at': '2026-11-14T10:00:00Z',
      });
    }
    return jsonReply(404, {
      'code': 'NOT_FOUND',
      'message': 'no route',
      'details': null,
      'request_id': 'req-1',
    });
  });
  await AppHarness(
    store: FakeSecureStore({LanguageStore.key: language, ...extra}),
    httpAdapter: adapter,
  ).launch(tester);

  final l10n = await l10nFor(Locale(language));
  await tester.tap(find.text(l10n.welcomeSignIn));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField), '9876543210');
  await tester.tap(find.text(l10n.signInSendCode));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), '482913');
  await tester.pumpAndSettle();
  expect(find.byType(HomeShell), findsOneWidget);
}

const _challenge = {
  'challenge_id': '22222222-2222-4222-8222-222222222222',
  'channel': 'whatsapp',
  'expires_at': '2026-11-14T10:05:00Z',
  'resend_available_at': '2026-11-14T10:01:00Z',
};

const _tokens = {
  'token_type': 'Bearer',
  'access_token': 'access-1',
  'access_expires_at': '2026-11-14T10:15:00Z',
  'refresh_token': 'refresh-1',
  'session_id': '33333333-3333-4333-8333-333333333333',
};

const _account = {
  'id': '11111111-1111-4111-8111-111111111111',
  'phone_masked': '••••••3210',
  'language': 'en',
  'stage': 'registered',
  'fee_fully_paid': false,
  'is_alumni': false,
  'link_state': 'linked',
  'onboarding': {'age_confirmed': true, 'required_consent_given': true},
  'counts': {'placement_prompts': 0, 'consent_requests': 0},
};
