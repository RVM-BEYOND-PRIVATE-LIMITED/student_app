import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/auth/sign_in_screen.dart';
import 'package:rvm_student/features/language/language_store.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

/// A closed Student API (503 MODULE_OFF) is a normal pilot state, not a
/// crash: the sign-in screen must say so in the app's own words.
Map<String, Object?> _config({required bool signInOpen}) => {
  'min_supported_version': '0.1.0',
  'latest_version': '0.1.0',
  'store_url': null,
  'maintenance': {'active': false, 'message': null},
  'jobs_header': {
    'title': 'BadaBhai Campus',
    'subtitle': null,
    'logos': <Object>[],
  },
  'sign_in_open': signInOpen,
};

void main() {
  testWidgets('a module-off reply on Send code is shown as "Not open yet"', (
    tester,
  ) async {
    final adapter = ScriptedAdapter((options, _) {
      if (options.path == StudentApi.configPath) {
        return jsonReply(200, _config(signInOpen: true));
      }
      if (options.path == StudentApi.otpRequestPath) {
        return jsonReply(503, {
          'code': 'MODULE_OFF',
          'message': 'The student app is not open yet.',
          'details': null,
          'request_id': '6f1c2b3a-4d5e-4f60-8a7b-9c0d1e2f3a4b',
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
      store: FakeSecureStore({LanguageStore.key: 'en'}),
      httpAdapter: adapter,
    ).launch(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('pilot students'), findsOneWidget);
    expect(find.textContaining('Server error, please try again'), findsNothing);
  });
}
