import 'dart:convert';

import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/core/session/student_session.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';

import '../../support/fakes.dart';

/// Contract 0.46.0, the app's side of password sign-in: the sign-in with a
/// number or a username, its refusals, the "Create your password" gate after
/// the first code and "Forgot password?".
const _me = {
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

Map<String, Object> _account({bool needsPassword = false}) => {
  ..._me,
  'sign_in': {
    'password_set': !needsPassword,
    'username': null,
    'needs_password': needsPassword,
    'passkeys': 0,
  },
};

Map<String, Object> _signedIn(Map<String, Object> account) => {
  'tokens': {
    'token_type': 'Bearer',
    'access_token': 'access-1',
    'access_expires_at': '2026-12-04T10:15:00Z',
    'refresh_token': 'refresh-1',
    'session_id': '33333333-3333-4333-8333-333333333333',
  },
  'account': account,
  'created': false,
};

const _challenge = {
  'challenge_id': '22222222-2222-4222-8222-222222222222',
  'channel': 'sms',
  'expires_at': '2026-12-04T10:05:00Z',
  'resend_available_at': '2026-12-04T10:01:00Z',
};

Map<String, dynamic> _error(String code) => {
  'code': code,
  'message': 'refused',
  'details': null,
  'request_id': 'req-1',
};

StudentApi _api(ScriptedAdapter adapter) => StudentApi(
  Dio(BaseOptions(baseUrl: 'http://127.0.0.1:3000'))
    ..httpClientAdapter = adapter
    ..interceptors.add(IdempotencyInterceptor()),
);

Future<AuthBloc> _signedOut(ScriptedAdapter adapter, FakeSecureStore store) async {
  final bloc = AuthBloc(
    api: _api(adapter),
    session: StudentSession(store),
    appVersion: '0.1.0',
  );
  addTearDown(bloc.close);
  bloc.add(const AuthStarted());
  await bloc.stream.firstWhere((s) => s.status == AuthStatus.signedOut);
  return bloc;
}

void main() {
  test('a right password saves the tokens and signs in; the request carries '
      'the login, the install and an Idempotency-Key, and no token', () async {
    final adapter = ScriptedAdapter(
      (_, _) => jsonReply(200, _signedIn(_account())),
    );
    final store = FakeSecureStore();
    final bloc = await _signedOut(adapter, store);

    final signedIn = bloc.stream.firstWhere(
      (s) => s.status == AuthStatus.signedIn,
    );
    bloc.add(
      const AuthPasswordSubmitted(login: 'ravi.k', password: 'blue tiger river'),
    );
    final state = await signedIn;

    expect(state.needsPassword, isFalse);
    expect(state.account?.signIn?.passwordSet, isTrue);
    expect(store.values[StudentSession.accessTokenKey], 'access-1');
    expect(store.values[StudentSession.refreshTokenKey], 'refresh-1');
    final request = adapter.seen.single;
    expect(request.uri.path, StudentApi.passwordSignInPath);
    expect(request.method, 'POST');
    expect(request.idempotencyKey, isNotNull);
    expect(request.bearer, isNull);
    final body = request.options.data as Map<String, dynamic>;
    expect(body['login'], 'ravi.k');
    expect(body['password'], 'blue tiger river');
    final device = body['device'] as Map<String, dynamic>;
    expect(device['platform'], 'android');
    expect(device['install_id'], isNotEmpty);
    expect(device['app_version'], '0.1.0');
  });

  for (final (status, code) in [
    (401, 'INVALID_LOGIN'),
    (429, 'PASSWORD_LOCKED'),
    (409, 'NEEDS_SMS_CODE'),
  ]) {
    test('$code keeps the student signed out, saves nothing and says '
        'which', () async {
      final adapter = ScriptedAdapter((_, _) => jsonReply(status, _error(code)));
      final store = FakeSecureStore();
      final bloc = await _signedOut(adapter, store);

      final refused = bloc.stream.firstWhere((s) => s.failure != null);
      bloc.add(
        const AuthPasswordSubmitted(login: '9876543210', password: 'wrong one'),
      );
      final state = await refused;

      expect(state.status, AuthStatus.signedOut);
      expect(state.phase, AuthPhase.idle);
      expect(state.failure?.code, code);
      expect(store.values.containsKey(StudentSession.accessTokenKey), isFalse);
    });
  }

  test('the first code sign-in of an account with no password opens the '
      '"Create your password" gate, and a saved password closes it', () async {
    final adapter = ScriptedAdapter((options, _) {
      if (options.path == StudentApi.otpRequestPath) {
        return jsonReply(201, _challenge);
      }
      return jsonReply(200, _signedIn(_account(needsPassword: true)));
    });
    final bloc = await _signedOut(adapter, FakeSecureStore());
    bloc.add(const AuthOtpRequested('9876543210'));
    await bloc.stream.firstWhere((s) => s.phase == AuthPhase.codeSent);

    final signedIn = bloc.stream.firstWhere(
      (s) => s.status == AuthStatus.signedIn,
    );
    bloc.add(const AuthOtpSubmitted('482913'));
    final state = await signedIn;
    expect(state.passwordReset, isFalse);
    expect(state.needsPassword, isTrue);

    final saved = bloc.stream.firstWhere((s) => !s.needsPassword);
    bloc.add(const AuthSignInSaved(passwordSet: true, username: 'ravi.k'));
    final after = await saved;
    expect(after.account?.signIn?.passwordSet, isTrue);
    expect(after.account?.signIn?.needsPassword, isFalse);
    expect(after.account?.signIn?.username, 'ravi.k');
    expect(after.status, AuthStatus.signedIn);
  });

  test('"Forgot password?": the code signs the student in to the new '
      'password first, even when a password is already set', () async {
    final adapter = ScriptedAdapter((options, _) {
      if (options.path == StudentApi.otpRequestPath) {
        return jsonReply(201, _challenge);
      }
      return jsonReply(200, _signedIn(_account()));
    });
    final bloc = await _signedOut(adapter, FakeSecureStore());
    bloc.add(const AuthOtpRequested('9876543210', resetPassword: true));
    final sent = await bloc.stream.firstWhere(
      (s) => s.phase == AuthPhase.codeSent,
    );
    expect(sent.passwordReset, isTrue);

    final signedIn = bloc.stream.firstWhere(
      (s) => s.status == AuthStatus.signedIn,
    );
    bloc.add(const AuthOtpSubmitted('482913'));
    final state = await signedIn;
    expect(state.needsPassword, isTrue);

    final saved = bloc.stream.firstWhere((s) => !s.needsPassword);
    bloc.add(const AuthSignInSaved(passwordSet: true));
    final after = await saved;
    expect(after.passwordReset, isFalse);
  });

  test('an account without sign_in (the switch closed) never needs a '
      'password', () async {
    final adapter = ScriptedAdapter((_, _) => jsonReply(200, _me));
    final bloc = AuthBloc(
      api: _api(adapter),
      session: StudentSession(
        FakeSecureStore({
          StudentSession.accessTokenKey: 'access-0',
          StudentSession.refreshTokenKey: 'refresh-0',
        }),
      ),
      appVersion: '0.1.0',
    );
    addTearDown(bloc.close);
    bloc.add(const AuthStarted());
    final state = await bloc.stream.firstWhere(
      (s) => s.status == AuthStatus.signedIn,
    );
    expect(state.account?.signIn, isNull);
    expect(state.needsPassword, isFalse);
  });

  test('a restored session whose account needs a password opens the gate',
      () async {
    final adapter = ScriptedAdapter(
      (_, _) => jsonReply(200, _account(needsPassword: true)),
    );
    final bloc = AuthBloc(
      api: _api(adapter),
      session: StudentSession(
        FakeSecureStore({
          StudentSession.accessTokenKey: 'access-0',
          StudentSession.refreshTokenKey: 'refresh-0',
        }),
      ),
      appVersion: '0.1.0',
    );
    addTearDown(bloc.close);
    bloc.add(const AuthStarted());
    final state = await bloc.stream.firstWhere(
      (s) => s.status == AuthStatus.signedIn,
    );
    expect(state.needsPassword, isTrue);
  });

  test('setting a password sends only the password; changing one sends the '
      'current one too', () async {
    final adapter = ScriptedAdapter(
      (_, _) => jsonReply(200, {
        'password_set': true,
        'changed': true,
        'other_sessions_ended': 1,
      }),
    );
    final api = _api(adapter);

    final (first, firstFailure) = await api.setPasswordResult(
      password: 'green lake stone',
    );
    expect(firstFailure, isNull);
    expect(first?.otherSessionsEnded, 1);
    final (_, secondFailure) = await api.setPasswordResult(
      password: 'green lake stone 2',
      currentPassword: 'green lake stone',
    );
    expect(secondFailure, isNull);

    final bodies = [
      for (final request in adapter.seen)
        jsonDecode(jsonEncode(request.options.data)) as Map<String, dynamic>,
    ];
    expect(adapter.seen.first.uri.path, StudentApi.passwordPath);
    expect(adapter.seen.first.method, 'PUT');
    expect(bodies.first.keys, ['password']);
    expect(bodies.last, {
      'password': 'green lake stone 2',
      'current_password': 'green lake stone',
    });
  });

  test('a taken username comes back as the refusal, not thrown', () async {
    final adapter = ScriptedAdapter(
      (_, _) => jsonReply(409, _error('USERNAME_TAKEN')),
    );
    final (name, failure) = await _api(adapter).setUsernameResult('ravi.k');
    expect(name, isNull);
    expect(failure?.code, 'USERNAME_TAKEN');
    expect(adapter.seen.single.uri.path, StudentApi.usernamePath);
  });
}
