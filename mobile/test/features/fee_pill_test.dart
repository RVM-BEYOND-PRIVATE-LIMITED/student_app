import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/core/session/student_session.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/home/home_tab.dart';
import 'package:rvm_student/features/language/bloc/language_bloc.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/features/profile/profile_tab.dart';
import 'package:rvm_student/features/theme/theme_controller.dart';
import 'package:rvm_student/features/theme/theme_store.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../support/contrast.dart';
import '../support/fakes.dart';
import '../support/screen.dart';

/// student_app #102: the fee pill on the Home status card and the Profile
/// hero. On the shell a balance is the shell pill with the shell's danger
/// text (rvm-ds@1 `.hero .pill` / `.hero .bad`); in the body it is danger on
/// the danger tint. Good news is the yellow pill with onYellow ink. In Dark
/// the danger colour is light pink, which was 2.38:1 on the white pill it
/// used to sit on, so this holds both screens to 4.5:1 in both themes.
class _FakeApi extends StudentApi {
  _FakeApi(this.account) : super(Dio());

  final StudentAccount account;

  @override
  Future<StudentAccount> me() async => account;

  @override
  Future<Today?> today() async => null;

  @override
  Future<(List<PlacementPrompt>?, Failure?)> placementPromptsResult() async =>
      (const <PlacementPrompt>[], null);

  @override
  Future<(List<ConsentRequest>?, Failure?)> consentRequestsResult() async =>
      (const <ConsentRequest>[], null);

  @override
  Future<ThemePreference> preferences() async =>
      const ThemePreference(theme: ThemeChoice.dark, themeOpen: false);

  @override
  Future<ThemePreference?> preferencesIfOpen() async => null;

  @override
  Future<(List<ConsentRecord>?, Failure?)> consentsResult() async =>
      (const <ConsentRecord>[], null);

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async => (<String, dynamic>{}, null);
}

StudentAccount _account({required bool feeFullyPaid}) => StudentAccount(
  id: '11111111-1111-4111-8111-111111111111',
  phoneMasked: '••••••3210',
  language: 'en',
  stage: feeFullyPaid ? StudentStage.fullyPaid : StudentStage.registered,
  feeFullyPaid: feeFullyPaid,
  isAlumni: false,
  linkState: LinkState.linked,
  ageConfirmed: true,
  requiredConsentGiven: true,
  placementPrompts: 0,
  consentRequests: 0,
);

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required StudentAccount account,
  required ThemeData theme,
}) async {
  await getIt.reset();
  addTearDown(getIt.reset);
  final store = FakeSecureStore();
  final api = _FakeApi(account);
  final auth = AuthBloc(
    api: api,
    session: StudentSession(store),
    appVersion: '0.1.0',
  )..add(AuthAccountUpdated(account));
  final language = LanguageBloc(
    store: LanguageStore(store),
    deviceDefault: AppLanguage.en,
    saved: AppLanguage.en,
  );
  final themeController = ThemeController(
    api: api,
    store: ThemeStore(store),
    saved: const SavedTheme(
      choice: ThemeChoice.dark,
      open: false,
      pending: false,
    ),
  );
  getIt
    ..registerSingleton<StudentApi>(api)
    ..registerSingleton<AuthBloc>(auth)
    ..registerSingleton<LanguageBloc>(language)
    ..registerSingleton<ThemeController>(themeController);
  addTearDown(auth.close);
  addTearDown(language.close);

  useSurface(tester, const Size(320, 568));
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: auth),
        BlocProvider.value(value: language),
      ],
      child: localized(Scaffold(body: screen), theme: theme),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectPill(
  WidgetTester tester,
  String label, {
  required Color background,
  required String where,
}) {
  final pill = find.widgetWithText(StudentPill, label);
  expect(pill, findsOneWidget, reason: '$label on $where');
  final box = tester.widget<Container>(
    find.descendant(of: pill, matching: find.byType(Container)).first,
  );
  final fill = (box.decoration! as BoxDecoration).color!;
  expect(fill, background, reason: 'the $label pill on $where');
  final text = tester.widget<Text>(
    find.descendant(of: pill, matching: find.text(label)),
  );
  expect(
    contrastRatio(text.style!.color!, fill),
    greaterThanOrEqualTo(4.5),
    reason: 'the $label label on its pill on $where',
  );
  final icon = tester.widget<Icon>(
    find.descendant(of: pill, matching: find.byType(Icon)),
  );
  expect(
    contrastRatio(icon.color!, fill),
    greaterThanOrEqualTo(3),
    reason: 'the $label icon on its pill on $where',
  );
}

void main() {
  for (final (name, theme, p) in [
    ('Dark', StudentTheme.dark(), StudentPalette.dark),
    ('Light', StudentTheme.light(), StudentPalette.light),
  ]) {
    for (final (where, screen) in [
      ('Home', const HomeTab() as Widget),
      ('Profile', const ProfileTab()),
    ]) {
      testWidgets('$name $where: a fee balance is danger on its tint', (
        tester,
      ) async {
        await _pump(
          tester,
          screen,
          account: _account(feeFullyPaid: false),
          theme: theme,
        );
        _expectPill(
          tester,
          'Fee balance',
          background: where == 'Home' ? p.shellSurface2 : p.dangerSoft,
          where: '$name $where',
        );
      });

      testWidgets('$name $where: a paid fee is the yellow pill', (
        tester,
      ) async {
        await _pump(
          tester,
          screen,
          account: _account(feeFullyPaid: true),
          theme: theme,
        );
        _expectPill(
          tester,
          where == 'Home' ? 'Fully paid' : 'Fee paid',
          background: p.yellow,
          where: '$name $where',
        );
      });
    }
  }
}
