import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/language/bloc/language_bloc.dart';
import 'package:rvm_student/features/startup/bloc/startup_bloc.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/router/app_router.dart';

/// Contract 0.46.0: a student who must create or reset the password sees
/// the password screen before anything else, Consent included, and cannot
/// open it once the password is saved.
void main() {
  const ready = StartupState(status: StartupStatus.ready);
  const chosen = LanguageState(
    deviceDefault: AppLanguage.en,
    chosen: AppLanguage.en,
  );

  String? go(String location, AuthRedirect auth) => redirectFor(
    location: location,
    startup: ready,
    language: chosen,
    isDev: false,
    auth: auth,
  );

  test('needing a password holds every route on the password screen, '
      'before Consent', () {
    const auth = AuthRedirect(
      signedIn: true,
      onboardingComplete: false,
      needsPassword: true,
    );
    for (final location in [
      Routes.home,
      Routes.consent,
      Routes.fees,
      Routes.signIn,
      Routes.otp,
      Routes.welcome,
    ]) {
      expect(go(location, auth), Routes.setPassword, reason: location);
    }
    expect(go(Routes.setPassword, auth), isNull);
  });

  test('once the password is saved, the password screen sends the student '
      'on: to Consent when onboarding is not done, else Home', () {
    expect(
      go(
        Routes.setPassword,
        const AuthRedirect(signedIn: true, onboardingComplete: false),
      ),
      Routes.consent,
    );
    expect(
      go(Routes.setPassword, const AuthRedirect(signedIn: true)),
      Routes.home,
    );
  });

  test('signed out, the password screen is not open', () {
    expect(
      go(Routes.setPassword, const AuthRedirect.signedOut()),
      Routes.welcome,
    );
  });
}
