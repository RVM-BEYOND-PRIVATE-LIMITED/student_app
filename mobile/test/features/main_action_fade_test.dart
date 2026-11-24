import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/core/version/version_gate.dart';
import 'package:rvm_student/features/auth/otp_screen.dart';
import 'package:rvm_student/features/auth/sign_in_screen.dart';
import 'package:rvm_student/features/language/language_screen.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/features/onboarding/consent_screen.dart';
import 'package:rvm_student/features/update_required/update_required_screen.dart';
import 'package:rvm_student/features/welcome/welcome_screen.dart';
import 'package:rvm_student/widgets/fade_button.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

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
    final adapter = ScriptedAdapter((options, _) {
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
