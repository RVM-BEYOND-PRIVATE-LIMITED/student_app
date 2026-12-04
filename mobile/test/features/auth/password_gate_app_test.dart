import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/core/session/student_session.dart';
import 'package:rvm_student/features/auth/set_password_screen.dart';
import 'package:rvm_student/features/home/home_shell.dart';
import 'package:rvm_student/features/language/language_store.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/screen.dart';
import '../home/home_harness.dart';

/// Contract 0.46.0, the whole app: an account whose `Me.sign_in` says it
/// needs a password opens on "Create your password", before Home; once the
/// password is saved the app goes on to Home by itself.
void main() {
  testWidgets('a signed-in student without a password creates one before '
      'Home', (tester) async {
    useSurface(tester, const Size(390, 844));
    var passwordSaved = false;
    final adapter = ScriptedAdapter((options, _) {
      if (options.path == StudentApi.mePath) {
        return jsonReply(200, {
          ...accountJson(),
          'sign_in': {
            'password_set': passwordSaved,
            'username': null,
            'needs_password': !passwordSaved,
            'passkeys': 0,
          },
        });
      }
      if (options.path == StudentApi.passwordPath) {
        passwordSaved = true;
        return jsonReply(200, {
          'password_set': true,
          'changed': false,
          'other_sessions_ended': 0,
        });
      }
      return jsonReply(404, {
        'code': 'NOT_FOUND',
        'message': 'no route',
        'details': null,
        'request_id': 'req-404',
      });
    });
    await AppHarness(
      store: FakeSecureStore({
        LanguageStore.key: 'en',
        StudentSession.accessTokenKey: 'access-1',
        StudentSession.refreshTokenKey: 'refresh-1',
      }),
      httpAdapter: adapter,
    ).launch(tester);

    expect(find.byType(SetPasswordScreen), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('set-password-new')),
      'green lake stone',
    );
    await tester.enterText(
      find.byKey(const ValueKey('set-password-again')),
      'green lake stone',
    );
    await tester.tap(find.text('Save password'));
    await tester.pumpAndSettle();

    expect(passwordSaved, isTrue);
    expect(find.byType(SetPasswordScreen), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
  });
}
