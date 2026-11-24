import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/core/version/version_gate.dart';
import 'package:rvm_student/features/auth/otp_screen.dart';
import 'package:rvm_student/features/auth/sign_in_screen.dart';
import 'package:rvm_student/features/language/language_screen.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/features/onboarding/consent_screen.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/features/theme/theme_controller.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/features/update_required/update_required_screen.dart';
import 'package:rvm_student/features/welcome/welcome_screen.dart';
import 'package:rvm_student/widgets/fade_button.dart';

import '../support/app_harness.dart';
import '../support/bundled_fonts.dart';
import '../support/fakes.dart';
import '../support/screen.dart';

/// rvm-ds@1 rule 1 (student_app #102): each screen of the sign-in flow has
/// one orange fade button, and it is the screen's main action.
void main() {
  /// The one fade button on screen carries [label].
  void expectOnlyFade(String label) {
    expect(find.byType(StudentFadeButton), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text(label),
        matching: find.byType(StudentFadeButton),
      ),
      findsOneWidget,
    );
  }

  testWidgets('Language: Continue', (tester) async {
    await AppHarness().launch(tester);
    expect(find.byType(LanguageScreen), findsOneWidget);
    expectOnlyFade('Continue');
  });

  testWidgets('Update required: Check again', (tester) async {
    await AppHarness(
      store: FakeSecureStore({LanguageStore.key: 'en'}),
      versionSource: FakeVersionSource(
        () async => const MinimumVersionKnown('0.2.0'),
      ),
    ).launch(tester);
    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
    expectOnlyFade('Check again');
  });

  testWidgets('Welcome, Sign in, the code and Consent', (tester) async {
    final adapter = _adapter();
    await AppHarness(
      store: FakeSecureStore({LanguageStore.key: 'en'}),
      httpAdapter: adapter,
    ).launch(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expectOnlyFade('Sign in');

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expectOnlyFade('Send code');

    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(find.byType(OtpScreen), findsOneWidget);
    expectOnlyFade('Sign in');

    await tester.enterText(find.byType(TextField), '482913');
    await tester.pumpAndSettle();
    expect(find.byType(ConsentScreen), findsOneWidget);
    expectOnlyFade('Continue');
  });

  // The same walk on the smallest phone at three times text: Hindi in the
  // light theme and English in the dark theme. Nothing overflows, and each
  // screen's fade stays inside the screen, 48 or more high, its label
  // wrapping rather than cut. Drawn with the bundled fonts, so the line
  // breaks are the phone's, not flutter_test's square boxes.
  group('on a small phone', () {
    setUpAll(loadBundledFonts);

    for (final (name, language, dark) in [
      ('Hindi', 'hi', false),
      ('English, dark', 'en', true),
    ]) {
      testWidgets('$name at 320 x 568 and three times text: Welcome, Sign in, '
          'the code and Consent', (tester) async {
        useSurface(tester, const Size(320, 568));
        tester.platformDispatcher.textScaleFactorTestValue = 3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await AppHarness(
          store: FakeSecureStore({LanguageStore.key: language}),
          httpAdapter: _adapter(),
        ).launch(tester);
        if (dark) {
          // Signed out the app is always Light (the theme is the student's
          // own choice), so the dev build's preview draws the flow dark.
          getIt<ThemeController>().debugPreview(ThemeChoice.dark);
          await tester.pumpAndSettle();
        }
        final l10n = await l10nFor(Locale(language));

        Future<void> check(Type screen, String label) async {
          expect(tester.takeException(), isNull, reason: '$screen');
          expect(find.byType(screen), findsOneWidget);
          // At three times text the button can sit below the fold of a lazy
          // list, not yet built: scroll to it.
          final fade = find.byType(StudentFadeButton);
          await tester.scrollUntilVisible(
            fade,
            100,
            scrollable: find
                .descendant(
                  of: find.byType(screen),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$screen');
          expectOnlyFade(label);
          final box = tester.getRect(fade);
          expect(box.left, greaterThanOrEqualTo(0), reason: '$screen');
          expect(box.right, lessThanOrEqualTo(320), reason: '$screen');
          expect(box.height, greaterThanOrEqualTo(48), reason: '$screen');
          final text = tester.getRect(
            find.descendant(of: fade, matching: find.text(label)),
          );
          expect(text.left, greaterThanOrEqualTo(box.left), reason: '$screen');
          expect(text.right, lessThanOrEqualTo(box.right), reason: '$screen');
          if (dark) {
            expect(
              Theme.of(tester.element(fade)).brightness,
              Brightness.dark,
              reason: '$screen',
            );
          }
        }

        await check(WelcomeScreen, l10n.welcomeSignIn);
        await tester.tap(find.byType(StudentFadeButton));
        await tester.pumpAndSettle();

        await check(SignInScreen, l10n.signInSendCode);
        await tester.enterText(find.byType(TextFormField), '9876543210');
        await tester.pumpAndSettle();
        await tester.tap(find.byType(StudentFadeButton));
        await tester.pumpAndSettle();

        await check(OtpScreen, l10n.otpVerify);
        await tester.enterText(find.byType(TextField), '482913');
        await tester.pumpAndSettle();

        await check(ConsentScreen, l10n.consentContinue);
      });
    }
  });
}

/// Answers the sign-in calls and the consent texts; anything else is 404.
ScriptedAdapter _adapter() => ScriptedAdapter((options, _) {
  if (options.path == StudentApi.otpRequestPath) {
    return jsonReply(201, _challenge);
  }
  if (options.path == StudentApi.otpVerifyPath) {
    return jsonReply(200, {
      'tokens': _tokens,
      'account': _account,
      'created': true,
    });
  }
  if (options.path == StudentApi.consentTextsPath) {
    return jsonReply(200, _texts);
  }
  return jsonReply(404, {
    'code': 'NOT_FOUND',
    'message': 'no route',
    'details': null,
    'request_id': 'req-1',
  });
});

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
  'stage': 'visitor',
  'fee_fully_paid': false,
  'is_alumni': false,
  'link_state': 'unlinked',
  'onboarding': {'age_confirmed': false, 'required_consent_given': false},
  'counts': {'placement_prompts': 0, 'consent_requests': 0},
};

const _texts = {
  'texts': [
    {
      'purpose': 'share_profile',
      'version': 3,
      'language': 'en',
      'text': 'Share my profile with companies I apply to.',
      'required': true,
    },
  ],
};
