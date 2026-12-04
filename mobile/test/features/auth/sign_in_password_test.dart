import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/auth/otp_screen.dart';
import 'package:rvm_student/features/auth/sign_in_options.dart';
import 'package:rvm_student/features/auth/sign_in_screen.dart';
import 'package:rvm_student/widgets/fade_button.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

const _signedOut = AuthState(status: AuthStatus.signedOut);

StudentConfig _config({required bool password}) => StudentConfig(
  minSupportedVersion: '0.1.0',
  latestVersion: '0.1.0',
  storeUrl: null,
  maintenanceActive: false,
  maintenanceMessage: null,
  jobsHeader: const JobsHeader(title: '', subtitle: null, logos: []),
  passwordSignIn: password,
);

SignInOptions _options({required bool password}) =>
    SignInOptions()..remember(_config(password: password));

/// Contract 0.46.0, the sign-in screen with password sign-in: the password
/// form is the default when the server offers it, with "Forgot password?"
/// and "Sign in with an SMS code"; without it the screen is the code
/// sign-in only.
void main() {
  setUpAll(() async {
    await loadBundledFonts();
    registerFallbackValue(const AuthStarted());
  });

  final login = find.byKey(const ValueKey('sign-in-login'));
  final password = find.byKey(const ValueKey('sign-in-password'));

  Future<(_MockAuth, StreamController<AuthState>)> open(
    WidgetTester tester, {
    SignInOptions? options,
    PageLook look = PageLook.phone,
  }) async {
    useLook(tester, look);
    final auth = _MockAuth();
    final states = StreamController<AuthState>.broadcast();
    addTearDown(states.close);
    whenListen(auth, states.stream, initialState: _signedOut);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(
          tester,
          look,
          SignInScreen(options: options),
          routes: const ['/sign-in/code'],
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (auth, states);
  }

  /// The bloc moves to [state] (whenListen keeps the mock's state in step).
  Future<void> emit(
    WidgetTester tester,
    StreamController<AuthState> states,
    AuthState state,
  ) async {
    states.add(state);
    await tester.pumpAndSettle();
  }

  testWidgets('with the switch closed the screen is the code sign-in only', (
    tester,
  ) async {
    await open(tester, options: _options(password: false));

    expect(find.text('Your mobile number'), findsOneWidget);
    expect(find.text('Send code'), findsOneWidget);
    expect(login, findsNothing);
    expect(find.text('Forgot password?'), findsNothing);
    expect(find.text('Sign in with your password'), findsNothing);
  });

  testWidgets('with no answer from the server, the code sign-in only', (
    tester,
  ) async {
    await open(tester, options: SignInOptions());

    expect(find.text('Send code'), findsOneWidget);
    expect(login, findsNothing);
  });

  testWidgets('a slow answer shows a spinner, then the password form', (
    tester,
  ) async {
    final answer = Completer<StudentConfig>();
    useLook(tester, PageLook.phone);
    final auth = _MockAuth();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: _signedOut,
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(
          tester,
          PageLook.phone,
          SignInScreen(options: SignInOptions(read: () => answer.future)),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(login, findsNothing);

    answer.complete(_config(password: true));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(login, findsOneWidget);
  });

  testWidgets('with the switch open the password form is the default, with '
      'Forgot password and the SMS code', (tester) async {
    await open(tester, options: _options(password: true));

    expect(find.text('Sign in with your password'), findsOneWidget);
    expect(find.text('Mobile number or username'), findsOneWidget);
    expect(login, findsOneWidget);
    expect(password, findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Sign in with an SMS code'), findsOneWidget);
    expect(find.text('Send code'), findsNothing);
    await expectPageFits(tester, PageLook.phone);
  });

  testWidgets('Sign in sends the number as ten digits, or the username as '
      'typed, with the password', (tester) async {
    final (auth, _) = await open(tester, options: _options(password: true));

    await tester.enterText(login, '+91 98765 43210');
    await tester.enterText(password, 'blue tiger river');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pump();
    var sent = verify(() => auth.add(captureAny())).captured.single;
    expect((sent as AuthPasswordSubmitted).login, '9876543210');
    expect(sent.password, 'blue tiger river');

    await tester.enterText(login, ' ravi.k ');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pump();
    sent = verify(() => auth.add(captureAny())).captured.single;
    expect((sent as AuthPasswordSubmitted).login, 'ravi.k');
  });

  testWidgets('an empty form sends nothing', (tester) async {
    final (auth, _) = await open(tester, options: _options(password: true));

    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();

    expect(find.text('Enter your mobile number or username.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    verifyNever(() => auth.add(any()));
  });

  testWidgets('the eye shows and hides the password', (tester) async {
    await open(tester, options: _options(password: true));

    bool hidden() =>
        tester.widget<EditableText>(
          find.descendant(of: password, matching: find.byType(EditableText)),
        ).obscureText;
    expect(hidden(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(hidden(), isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(hidden(), isTrue);
  });

  testWidgets('INVALID_LOGIN says so in the app\'s words and clears the '
      'password', (tester) async {
    final (_, states) = await open(
      tester,
      options: _options(password: true),
    );
    await tester.enterText(login, 'ravi.k');
    await tester.enterText(password, 'wrong one');

    await emit(
      tester,
      states,
      const AuthState(
        status: AuthStatus.signedOut,
        failure: UnauthorizedFailure(code: 'INVALID_LOGIN'),
      ),
    );

    expect(
      find.text(
        'That mobile number or username and password do not match. No '
        'password yet, or forgot it? Sign in with an SMS code.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: password, matching: find.byType(EditableText)),
          )
          .controller
          .text,
      isEmpty,
    );
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: login, matching: find.byType(EditableText)),
          )
          .controller
          .text,
      'ravi.k',
    );
  });

  testWidgets('NEEDS_SMS_CODE moves to the code form with the number '
      'filled in and says why', (tester) async {
    final (auth, states) = await open(
      tester,
      options: _options(password: true),
    );
    await tester.enterText(login, '98765 43210');
    await tester.enterText(password, 'blue tiger river');

    await emit(
      tester,
      states,
      const AuthState(
        status: AuthStatus.signedOut,
        failure: BadResponseFailure(
          'new phone',
          statusCode: 409,
          code: 'NEEDS_SMS_CODE',
        ),
      ),
    );

    expect(login, findsNothing);
    expect(find.text('Send code'), findsOneWidget);
    expect(
      find.text(
        'This phone is new for your account. Sign in once with an SMS code '
        'to move your account to it; after that your password works here.',
      ),
      findsOneWidget,
    );
    final phone = tester.widget<EditableText>(find.byType(EditableText));
    expect(phone.controller.text, '9876543210');

    await tester.tap(find.byType(StudentFadeButton));
    await tester.pump();
    final sent = verify(() => auth.add(captureAny())).captured.single;
    expect((sent as AuthOtpRequested).phone, '9876543210');
    expect(sent.resetPassword, isFalse);
  });

  testWidgets('PASSWORD_LOCKED says so and the SMS code is one tap away', (
    tester,
  ) async {
    final (_, states) = await open(
      tester,
      options: _options(password: true),
    );
    await emit(
      tester,
      states,
      const AuthState(
        status: AuthStatus.signedOut,
        failure: TooManyRequestsFailure(null, null, 'PASSWORD_LOCKED'),
      ),
    );

    expect(
      find.text(
        'Too many wrong passwords. Try again later, or sign in with an SMS '
        'code now.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Sign in with an SMS code'));
    await tester.pumpAndSettle();
    expect(find.text('Send code'), findsOneWidget);
    // The lock belongs to the password form; the code form starts clean.
    expect(find.textContaining('Too many wrong passwords'), findsNothing);
  });

  testWidgets('Forgot password: the code form titled Reset your password, '
      'for the number typed, and the code is asked for a reset', (
    tester,
  ) async {
    final (auth, _) = await open(tester, options: _options(password: true));
    await tester.enterText(login, '9876543210');

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('Reset your password'), findsOneWidget);
    final phone = tester.widget<EditableText>(find.byType(EditableText));
    expect(phone.controller.text, '9876543210');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pump();
    final sent = verify(() => auth.add(captureAny())).captured.single;
    expect((sent as AuthOtpRequested).phone, '9876543210');
    expect(sent.resetPassword, isTrue);

    // And back to the password form.
    await tester.tap(find.text('Sign in with your password'));
    await tester.pumpAndSettle();
    expect(login, findsOneWidget);
  });

  testWidgets('the code screen is titled Reset your password during Forgot '
      'password', (tester) async {
    useLook(tester, PageLook.phone);
    final auth = _MockAuth();
    final at = DateTime.now().add(const Duration(seconds: 90));
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: AuthState(
        status: AuthStatus.signedOut,
        phase: AuthPhase.codeSent,
        phone: '9876543210',
        passwordReset: true,
        challenge: OtpChallenge(
          challengeId: '22222222-2222-4222-8222-222222222222',
          channel: 'sms',
          expiresAt: at,
          resendAvailableAt: at,
        ),
      ),
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(tester, PageLook.phone, const OtpScreen()),
      ),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Reset your password'),
      ),
      findsOneWidget,
    );
  });
}
