import 'package:bloc_test/bloc_test.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/auth/set_password_screen.dart';
import 'package:rvm_student/widgets/fade_button.dart';

import '../../support/bundled_fonts.dart';
import '../../support/fakes.dart';
import '../../support/page_looks.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

const _account = StudentAccount(
  id: '11111111-1111-4111-8111-111111111111',
  phoneMasked: '••••••3210',
  language: 'en',
  stage: StudentStage.registered,
  feeFullyPaid: false,
  isAlumni: false,
  linkState: LinkState.linked,
  ageConfirmed: false,
  requiredConsentGiven: false,
  placementPrompts: 0,
  consentRequests: 0,
  signIn: SignInFacts(needsPassword: true),
);

Map<String, dynamic> _error(String code) => {
  'code': code,
  'message': 'refused',
  'details': null,
  'request_id': 'req-1',
};

/// Contract 0.46.0, "Create your password" after the first code and
/// "Choose a new password" after "Forgot password?": no skip, the two
/// passwords must match, the username is optional, and the server's
/// refusals read in the app's own words.
void main() {
  setUpAll(() async {
    await loadBundledFonts();
    registerFallbackValue(const AuthStarted());
  });

  final username = find.byKey(const ValueKey('set-password-username'));
  final newPassword = find.byKey(const ValueKey('set-password-new'));
  final again = find.byKey(const ValueKey('set-password-again'));

  Future<(_MockAuth, ScriptedAdapter)> open(
    WidgetTester tester, {
    bool reset = false,
    ResponseBody Function(RequestOptions options)? answer,
  }) async {
    useLook(tester, PageLook.phone);
    // After a save the button stays busy until the router moves on; a still
    // spinner lets a frame settle.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final auth = _MockAuth();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: AuthState(
        status: AuthStatus.signedIn,
        account: _account,
        passwordReset: reset,
      ),
    );
    final adapter = ScriptedAdapter(
      (options, _) =>
          answer?.call(options) ??
          (options.path == StudentApi.usernamePath
              ? jsonReply(200, {'username': 'ravi.k'})
              : jsonReply(200, {
                  'password_set': true,
                  'changed': reset,
                  'other_sessions_ended': 0,
                })),
    );
    final api = StudentApi(
      Dio(BaseOptions(baseUrl: 'http://127.0.0.1:3000'))
        ..httpClientAdapter = adapter
        ..interceptors.add(IdempotencyInterceptor()),
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(tester, PageLook.phone, SetPasswordScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();
    return (auth, adapter);
  }

  testWidgets('after the first code: Create your password, an optional '
      'username, no way back', (tester) async {
    await open(tester);

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Create your password'),
      ),
      findsOneWidget,
    );
    expect(username, findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    await expectPageFits(tester, PageLook.phone);
  });

  testWidgets('a short password or two that differ are refused on the '
      'phone, and nothing is sent', (tester) async {
    final (auth, adapter) = await open(tester);

    await tester.enterText(newPassword, 'short');
    await tester.enterText(again, 'short');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);

    await tester.enterText(newPassword, 'green lake stone');
    await tester.enterText(again, 'green lake stonX');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();
    expect(find.text('The two passwords are not the same.'), findsOneWidget);

    expect(adapter.seen, isEmpty);
    verifyNever(() => auth.add(any()));
  });

  testWidgets('Save sends the username, then the password, and opens the '
      'gate', (tester) async {
    final (auth, adapter) = await open(tester);

    await tester.enterText(username, 'Ravi.K');
    await tester.enterText(newPassword, 'green lake stone');
    await tester.enterText(again, 'green lake stone');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();

    expect(adapter.seen.map((r) => r.uri.path), [
      StudentApi.usernamePath,
      StudentApi.passwordPath,
    ]);
    expect(
      (adapter.seen.first.options.data as Map<String, dynamic>)['username'],
      'ravi.k',
    );
    expect(
      (adapter.seen.last.options.data as Map<String, dynamic>).keys,
      ['password'],
    );
    final saved = verify(() => auth.add(captureAny())).captured.single;
    expect((saved as AuthSignInSaved).passwordSet, isTrue);
    expect(saved.username, 'ravi.k');
  });

  testWidgets('a taken username is said under its field and the password '
      'is not sent', (tester) async {
    final (auth, adapter) = await open(
      tester,
      answer: (options) => options.path == StudentApi.usernamePath
          ? jsonReply(409, _error('USERNAME_TAKEN'))
          : jsonReply(200, {'password_set': true}),
    );

    await tester.enterText(username, 'ravi.k');
    await tester.enterText(newPassword, 'green lake stone');
    await tester.enterText(again, 'green lake stone');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();

    expect(find.text('That username is taken. Choose another.'), findsOneWidget);
    expect(adapter.seen, hasLength(1));
    verifyNever(() => auth.add(any()));
  });

  testWidgets('a weak password reads in the app\'s words', (tester) async {
    final (auth, _) = await open(
      tester,
      answer: (_) => jsonReply(400, _error('PASSWORD_WEAK')),
    );

    await tester.enterText(newPassword, '12345678');
    await tester.enterText(again, '12345678');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();

    expect(find.textContaining('Choose a stronger password'), findsOneWidget);
    verifyNever(() => auth.add(any()));
  });

  testWidgets('after Forgot password: Choose a new password, no username, '
      'and a code older than 15 minutes offers Sign out', (tester) async {
    final (auth, _) = await open(
      tester,
      reset: true,
      answer: (_) => jsonReply(403, _error('CURRENT_PASSWORD_REQUIRED')),
    );
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Choose a new password'),
      ),
      findsOneWidget,
    );
    expect(username, findsNothing);

    await tester.enterText(newPassword, 'green lake stone');
    await tester.enterText(again, 'green lake stone');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();

    expect(find.textContaining('More than 15 minutes'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
    await tester.pump();
    final sent = verify(() => auth.add(captureAny())).captured.single;
    expect(sent, isA<AuthSignOutRequested>());
  });
}
