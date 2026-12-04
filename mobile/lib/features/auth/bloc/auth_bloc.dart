import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/models.dart';
import '../../../core/api/student_api.dart';
import '../../../core/push/push_service.dart';
import '../../../core/session/student_session.dart';

sealed class AuthEvent {
  const AuthEvent();
}

/// The app opened: restore the session and read the account.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// "Send code" on the phone screen.
final class AuthOtpRequested extends AuthEvent {
  const AuthOtpRequested(this.phone, {this.resetPassword = false});

  final String phone;

  /// True for "Forgot password?": once the code signs the student in, they
  /// choose a new password before anything else (contract 0.46.0).
  final bool resetPassword;
}

/// "Sign in" on the password form (contract 0.46.0).
final class AuthPasswordSubmitted extends AuthEvent {
  const AuthPasswordSubmitted({required this.login, required this.password});

  /// The phone number (ten digits) or the username, as the student typed it.
  final String login;
  final String password;
}

/// A password or a username was saved (the password screens, Profile): the
/// account's sign-in facts change on the phone at once, before the next
/// read of the account.
final class AuthSignInSaved extends AuthEvent {
  const AuthSignInSaved({this.passwordSet = false, this.username});

  /// True when a password was saved.
  final bool passwordSet;

  /// The username the server kept, when one was saved.
  final String? username;
}

/// "Send again" on the code screen.
final class AuthOtpResent extends AuthEvent {
  const AuthOtpResent();
}

/// The six-digit code was submitted.
final class AuthOtpSubmitted extends AuthEvent {
  const AuthOtpSubmitted(this.code);

  final String code;
}

/// Another screen changed the account (a consent, a language, a link).
final class AuthAccountUpdated extends AuthEvent {
  const AuthAccountUpdated(this.account);

  final StudentAccount account;
}

/// "Sign out" in Profile.
final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

/// "Try again" after the account could not be read.
final class AuthRetried extends AuthEvent {
  const AuthRetried();
}

/// Re-read the signed-in account without leaving the signed-in shell (Home
/// opens): the fee and stage are read live, so a payment or a staff change
/// moves the Home status line on the next open, with no restart.
final class AuthAccountRefreshed extends AuthEvent {
  const AuthAccountRefreshed();
}

enum AuthStatus {
  /// The session and the account are being restored.
  checking,

  /// No session: sign in.
  signedOut,

  /// A session with an account.
  signedIn,

  /// A session exists but the account could not be read.
  failure,
}

enum AuthPhase { idle, sendingCode, codeSent, verifying, signingIn }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.checking,
    this.phase = AuthPhase.idle,
    this.account,
    this.challenge,
    this.phone,
    this.failure,
    this.resending = false,
    this.passwordReset = false,
  });

  final AuthStatus status;
  final AuthPhase phase;
  final StudentAccount? account;

  /// The challenge a code was sent for, once the request succeeds.
  final OtpChallenge? challenge;

  /// The number the code was sent to, as typed.
  final String? phone;
  final Failure? failure;
  final bool resending;

  /// "Forgot password?" is under way: after the code, the student chooses a
  /// new password before anything else.
  final bool passwordReset;

  bool get signedIn => status == AuthStatus.signedIn && account != null;

  /// The student must create or reset the password before anything else:
  /// the server says so (`Me.sign_in.needs_password`, the first sign-in with
  /// a code) or the student came in through "Forgot password?".
  bool get needsPassword =>
      signedIn &&
      (passwordReset || (account?.signIn?.needsPassword ?? false));

  AuthState copyWith({
    AuthStatus? status,
    AuthPhase? phase,
    StudentAccount? account,
    OtpChallenge? challenge,
    String? phone,
    Failure? failure,
    bool clearFailure = false,
    bool? resending,
    bool? passwordReset,
  }) => AuthState(
    status: status ?? this.status,
    phase: phase ?? this.phase,
    account: account ?? this.account,
    challenge: challenge ?? this.challenge,
    phone: phone ?? this.phone,
    failure: clearFailure ? null : (failure ?? this.failure),
    resending: resending ?? this.resending,
    passwordReset: passwordReset ?? this.passwordReset,
  );

  @override
  List<Object?> get props => [
    status,
    phase,
    account,
    challenge,
    phone,
    failure,
    resending,
    passwordReset,
  ];
}

/// Sign-in, onboarding and the signed-in account (student_app #2).
///
/// The server decides everything: the code, the wait before a resend, the
/// account, whether onboarding is done and which stage the student is in.
/// This bloc only carries the replies and the session.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required StudentApi api,
    required StudentSession session,
    required String? appVersion,
  }) : _api = api,
       _session = session,
       _appVersion = appVersion,
       super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthOtpRequested>(_onOtpRequested);
    on<AuthOtpResent>(_onOtpResent);
    on<AuthOtpSubmitted>(_onOtpSubmitted);
    on<AuthPasswordSubmitted>(_onPasswordSubmitted);
    on<AuthSignInSaved>(_onSignInSaved);
    on<AuthAccountUpdated>((event, emit) {
      emit(
        state.copyWith(
          status: AuthStatus.signedIn,
          account: event.account,
          clearFailure: true,
        ),
      );
      // Onboarding may have just finished (Consent), so the push token can be
      // registered now; before it, `/v1/me/push-token` answers 403.
      _registerPushWhenOnboarded(event.account);
    });
    on<AuthSignOutRequested>(_onSignOut);
    on<AuthRetried>(_onStarted);
    on<AuthAccountRefreshed>(_onAccountRefreshed);
  }

  final StudentApi _api;
  final StudentSession _session;
  final String? _appVersion;

  Future<void> _onStarted(AuthEvent event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.checking, clearFailure: true));
    try {
      await _session.load();
      if (!await _session.hasSession()) {
        emit(
          state.copyWith(status: AuthStatus.signedOut, phase: AuthPhase.idle),
        );
        return;
      }
      final account = await _api.me();
      emit(
        state.copyWith(
          status: AuthStatus.signedIn,
          account: account,
          clearFailure: true,
        ),
      );
      _registerPushWhenOnboarded(account);
    } on UnauthorizedFailure {
      await _session.endSession();
      emit(
        state.copyWith(
          status: AuthStatus.signedOut,
          phase: AuthPhase.idle,
          clearFailure: true,
        ),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(status: AuthStatus.failure, failure: failure));
    } catch (_) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          failure: const UnknownFailure(),
        ),
      );
    }
  }

  Future<void> _onAccountRefreshed(
    AuthAccountRefreshed event,
    Emitter<AuthState> emit,
  ) async {
    if (state.account == null) return;
    try {
      final account = await _api.me();
      emit(state.copyWith(account: account));
      _registerPushWhenOnboarded(account);
    } on UnauthorizedFailure {
      await _session.endSession();
      emit(
        state.copyWith(
          status: AuthStatus.signedOut,
          phase: AuthPhase.idle,
          clearFailure: true,
        ),
      );
    } catch (_) {
      // Keep the account already on screen; a refresh is best-effort.
    }
  }

  Future<void> _onOtpRequested(
    AuthOtpRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.phase == AuthPhase.sendingCode) return;
    emit(
      state.copyWith(
        phase: AuthPhase.sendingCode,
        phone: event.phone,
        passwordReset: event.resetPassword,
        clearFailure: true,
      ),
    );
    try {
      final challenge = await _api.requestOtp(event.phone);
      emit(
        state.copyWith(
          phase: AuthPhase.codeSent,
          challenge: challenge,
          clearFailure: true,
        ),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(phase: AuthPhase.idle, failure: failure));
    } catch (_) {
      emit(
        state.copyWith(phase: AuthPhase.idle, failure: const UnknownFailure()),
      );
    }
  }

  Future<void> _onOtpResent(AuthEvent event, Emitter<AuthState> emit) async {
    final challenge = state.challenge;
    if (challenge == null || state.resending) return;
    emit(state.copyWith(resending: true, clearFailure: true));
    try {
      final resent = await _api.resendOtp(challenge.challengeId);
      emit(
        state.copyWith(challenge: resent, resending: false, clearFailure: true),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(resending: false, failure: failure));
    } catch (_) {
      emit(state.copyWith(resending: false, failure: const UnknownFailure()));
    }
  }

  Future<void> _onOtpSubmitted(
    AuthOtpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final challenge = state.challenge;
    if (challenge == null || state.phase == AuthPhase.verifying) return;
    emit(state.copyWith(phase: AuthPhase.verifying, clearFailure: true));
    try {
      final installId = await _session.installId();
      final signedIn = await _api.verifyOtp(
        challengeId: challenge.challengeId,
        code: event.code,
        installId: installId,
        appVersion: _appVersion,
      );
      await _session.saveTokens(
        accessToken: signedIn.tokens.accessToken,
        refreshToken: signedIn.tokens.refreshToken,
      );
      emit(
        state.copyWith(
          status: AuthStatus.signedIn,
          phase: AuthPhase.idle,
          account: signedIn.account,
          clearFailure: true,
        ),
      );
      _registerPushWhenOnboarded(signedIn.account);
    } on Failure catch (failure) {
      emit(state.copyWith(phase: AuthPhase.codeSent, failure: failure));
    } catch (_) {
      emit(
        state.copyWith(
          phase: AuthPhase.codeSent,
          failure: const UnknownFailure(),
        ),
      );
    }
  }

  Future<void> _onPasswordSubmitted(
    AuthPasswordSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    if (state.phase == AuthPhase.signingIn) return;
    emit(
      state.copyWith(
        phase: AuthPhase.signingIn,
        passwordReset: false,
        clearFailure: true,
      ),
    );
    try {
      final installId = await _session.installId();
      final signedIn = await _api.signInWithPassword(
        login: event.login,
        password: event.password,
        installId: installId,
        appVersion: _appVersion,
      );
      await _session.saveTokens(
        accessToken: signedIn.tokens.accessToken,
        refreshToken: signedIn.tokens.refreshToken,
      );
      emit(
        state.copyWith(
          status: AuthStatus.signedIn,
          phase: AuthPhase.idle,
          account: signedIn.account,
          clearFailure: true,
        ),
      );
      _registerPushWhenOnboarded(signedIn.account);
    } on Failure catch (failure) {
      emit(state.copyWith(phase: AuthPhase.idle, failure: failure));
    } catch (_) {
      emit(
        state.copyWith(phase: AuthPhase.idle, failure: const UnknownFailure()),
      );
    }
  }

  void _onSignInSaved(AuthSignInSaved event, Emitter<AuthState> emit) {
    final account = state.account;
    if (account == null) return;
    final facts = account.signIn ?? const SignInFacts();
    emit(
      state.copyWith(
        account: account.withSignIn(
          facts.copyWith(
            passwordSet: event.passwordSet ? true : null,
            needsPassword: event.passwordSet ? false : null,
            username: event.username,
          ),
        ),
        passwordReset: event.passwordSet ? false : null,
      ),
    );
  }

  /// Registers the push token only once onboarding is done.
  ///
  /// The contract keeps `/v1/me/push-token` closed until the age tick and the
  /// required consent are given: until then it answers 403
  /// `ONBOARDING_INCOMPLETE`. A new student signs in before Consent, so asking
  /// right after the code was refused. It is asked after Consent instead
  /// (the `AuthAccountUpdated` handler and a refresh), and on a later open.
  void _registerPushWhenOnboarded(StudentAccount? account) {
    if (account == null || !account.onboardingComplete) return;
    unawaited(_registerPush());
  }

  /// Best effort: a phone without Firebase, or a token the server does not
  /// take, must never keep a student out of the app.
  Future<void> _registerPush() async {
    try {
      await PushService.instance.init();
      final installId = await _session.installId();
      // A token refreshed while the student is signed in must replace the
      // one the server holds (student_app #72, item 5).
      PushService.instance.onToken = (token) =>
          _api.setPushToken(installId: installId, token: token);
      final token = PushService.instance.token;
      if (token == null || token.isEmpty) return;
      await _api.setPushToken(installId: installId, token: token);
    } catch (_) {
      // Push is optional; the next sign-in tries again.
    }
  }

  Future<void> _onSignOut(AuthEvent event, Emitter<AuthState> emit) async {
    try {
      await _api.logout();
    } catch (_) {
      // The local session ends even when the server cannot be told.
    }
    await _session.endSession();
    PushService.instance.onToken = null;
    emit(AuthState(status: AuthStatus.signedOut, phase: AuthPhase.idle));
  }
}
