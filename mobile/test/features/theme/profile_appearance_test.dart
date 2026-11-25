import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/core/session/student_session.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/language/bloc/language_bloc.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/features/profile/profile_tab.dart';
import 'package:rvm_student/features/theme/theme_controller.dart';
import 'package:rvm_student/features/theme/theme_store.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/l10n/l10n.dart';

import '../../support/fakes.dart';
import '../../support/screen.dart';

class _FakeApi extends StudentApi {
  _FakeApi() : super(Dio());

  ThemePreference preference = const ThemePreference(
    theme: ThemeChoice.light,
    themeOpen: false,
  );
  Map<String, dynamic>? patched;

  @override
  Future<ThemePreference> preferences() async => preference;

  @override
  Future<ThemePreference> setPreferences(ThemeChoice theme) async {
    preference = ThemePreference(theme: theme, themeOpen: true);
    return preference;
  }

  @override
  Future<ThemePreference?> preferencesIfOpen() async => preference;

  @override
  Future<ThemePreference?> trySetPreferences(ThemeChoice theme) async =>
      setPreferences(theme);

  @override
  Future<List<ConsentRecord>> consents() async => const [];

  @override
  Future<(List<ConsentRecord>?, Failure?)> consentsResult() async =>
      (await consents(), null);

  @override
  Future<Map<String, dynamic>> getJson(String path) async => switch (path) {
    '/v1/me/profile' => {
      'contact_preferences': {'whatsapp': true, 'sms': true, 'push': true},
    },
    _ => <String, dynamic>{},
  };

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async => (await getJson(path), null);

  @override
  Future<Map<String, dynamic>> patchJson(String path, [Object? body]) async {
    patched = body is Map<String, dynamic> ? body : null;
    return getJson(path);
  }

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryPatchJson(
    String path, [
    Object? body,
  ]) async => (await patchJson(path, body), null);
}

const _account = StudentAccount(
  id: '11111111-1111-4111-8111-111111111111',
  phoneMasked: '••••••3210',
  language: 'en',
  stage: StudentStage.registered,
  feeFullyPaid: false,
  isAlumni: false,
  linkState: LinkState.linked,
  ageConfirmed: true,
  requiredConsentGiven: true,
  placementPrompts: 0,
  consentRequests: 0,
);

/// The dialog's card. An AlertDialog's own box covers the screen; the card
/// sits inside its inset.
Finder _dialogSurface() => find
    .descendant(of: find.byType(AlertDialog), matching: find.byType(Material))
    .first;

Future<
  ({AuthBloc auth, LanguageBloc language, ThemeController theme, _FakeApi api})
>
_pumpProfile(
  WidgetTester tester, {
  required bool open,
  Locale locale = english,
}) async {
  await getIt.reset();
  addTearDown(getIt.reset);
  final store = FakeSecureStore();
  final api = _FakeApi()
    ..preference = ThemePreference(theme: ThemeChoice.light, themeOpen: open);
  final auth = AuthBloc(
    api: api,
    session: StudentSession(store),
    appVersion: '0.1.0',
  )..add(const AuthAccountUpdated(_account));
  final language = LanguageBloc(
    store: LanguageStore(store),
    deviceDefault: AppLanguage.en,
    saved: AppLanguage.en,
  );
  final theme = ThemeController(
    api: api,
    store: ThemeStore(store),
    saved: SavedTheme(choice: ThemeChoice.light, open: open, pending: false),
  );
  getIt
    ..registerSingleton<StudentApi>(api)
    ..registerSingleton<AuthBloc>(auth)
    ..registerSingleton<LanguageBloc>(language)
    ..registerSingleton<ThemeController>(theme);
  addTearDown(auth.close);
  addTearDown(language.close);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: auth),
        BlocProvider.value(value: language),
      ],
      child: localized(const Scaffold(body: ProfileTab()), locale: locale),
    ),
  );
  await tester.pumpAndSettle();
  return (auth: auth, language: language, theme: theme, api: api);
}

void main() {
  testWidgets('the Appearance row shows only when the switch is open', (
    tester,
  ) async {
    await _pumpProfile(tester, open: false);
    expect(find.text('Appearance'), findsNothing);

    await _pumpProfile(tester, open: true);
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('picking Dark applies it at once', (tester) async {
    final deps = await _pumpProfile(tester, open: true);

    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Choose appearance'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(deps.theme.choice, ThemeChoice.dark);
    expect(deps.theme.mode, ThemeMode.dark);
    // The sheet stays until its button is pressed.
    expect(find.text('Choose appearance'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Choose appearance'), findsNothing);
  });
  testWidgets('a contact preference is saved through the profile route', (
    tester,
  ) async {
    final deps = await _pumpProfile(tester, open: true);
    await tester.scrollUntilVisible(
      find.widgetWithText(SwitchListTile, 'SMS'),
      200,
    );
    await tester.tap(find.widgetWithText(SwitchListTile, 'SMS'));
    await tester.pumpAndSettle();

    expect(deps.api.patched, {
      'contact_preferences': {'sms': false},
    });
  });

  testWidgets('signing out asks first, and Stay signed in keeps the session', (
    tester,
  ) async {
    final deps = await _pumpProfile(tester, open: false);
    await tester.scrollUntilVisible(find.text('Sign out'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out of this phone?'), findsOneWidget);
    await tester.tap(find.text('Stay signed in'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out of this phone?'), findsNothing);
    expect(deps.auth.state.status, AuthStatus.signedIn);
  });

  testWidgets('at normal text the sign-out answers show without a scroll', (
    tester,
  ) async {
    useSurface(tester, const Size(360, 640));
    await _pumpProfile(tester, open: false);
    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    final dialog = tester.getRect(_dialogSurface());
    final words = tester.getRect(
      find.text(
        'You will need your phone number and a code to sign in again. '
        'Your account stays at your centre.',
      ),
    );
    final stay = tester.getRect(
      find.widgetWithText(TextButton, 'Stay signed in'),
    );
    final leave = tester.getRect(find.widgetWithText(FilledButton, 'Sign out'));
    for (final answer in [stay, leave]) {
      expect(dialog.intersect(answer), answer);
      // 24 from the edge, as a dialog's own actions sit.
      expect(answer.right, closeTo(dialog.right - 24, 0.5));
    }
    expect(stay.top, greaterThanOrEqualTo(words.bottom + 24));
    expect(leave.top, greaterThanOrEqualTo(stay.bottom));
    expect(dialog.bottom - leave.bottom, closeTo(24, 0.5));
    expect(leave.height, 52);
    final scroll = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scroll.position.maxScrollExtent, 0, reason: 'nothing to scroll');
  });

  // student_app #102: the confirm fits a 320 x 568 phone at three times
  // text, in English and in Hindi: the whole dialog scrolls and each answer
  // can be reached and tapped.
  for (final locale in [english, hindi]) {
    testWidgets('${locale.languageCode}, 320 x 568, text x3: the sign-out '
        'confirm scrolls and both answers can be reached', (tester) async {
      const phone = Size(320, 568);
      useSurface(tester, phone);
      // The phone's text size, so the dialog (on the app's navigator) has it
      // too.
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final deps = await _pumpProfile(tester, open: false, locale: locale);
      final l10n = lookupAppLocalizations(locale);
      await tester.ensureVisible(find.text(l10n.profileSignOut));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.profileSignOut));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'no overflow');

      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      final screen = Offset.zero & phone;
      final surface = tester.getRect(_dialogSurface());
      expect(screen.intersect(surface), surface, reason: 'the dialog fits');
      expect(
        find.descendant(
          of: dialog,
          matching: find.byType(SingleChildScrollView),
        ),
        findsOneWidget,
      );
      for (final answer in [
        l10n.profileSignOutConfirmAction,
        l10n.profileSignOutConfirmCancel,
      ]) {
        final label = find.descendant(of: dialog, matching: find.text(answer));
        final button = find.ancestor(
          of: label,
          matching: find.bySubtype<ButtonStyleButton>(),
        );
        expect(button, findsOneWidget, reason: answer);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        final box = tester.getRect(button);
        expect(screen.intersect(box), box, reason: '$answer on screen');
        expect(box.height, greaterThanOrEqualTo(48), reason: answer);
        expect(box.width, greaterThanOrEqualTo(48), reason: answer);
      }

      await tester.tap(
        find.descendant(
          of: dialog,
          matching: find.text(l10n.profileSignOutConfirmCancel),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(deps.auth.state.status, AuthStatus.signedIn);
    });
  }
}
