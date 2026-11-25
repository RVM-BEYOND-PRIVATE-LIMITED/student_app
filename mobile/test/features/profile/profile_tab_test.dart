import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/core/session/student_session.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/home/student_tab_bar.dart';
import 'package:rvm_student/features/language/bloc/language_bloc.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/features/profile/profile_tab.dart';
import 'package:rvm_student/features/theme/theme_controller.dart';
import 'package:rvm_student/features/theme/theme_store.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/app_harness.dart';
import '../../support/bundled_fonts.dart';
import '../../support/fakes.dart';
import '../../support/long_tabs_locale.dart';
import '../../support/screen.dart';
import '../home/home_harness.dart';

/// student_app #102, step 17: Profile as the rvm-ds@1 shell draws it: the
/// student (avatar, name, the bound phone and the centre), LANGUAGE with
/// its segmented tabs (C05), the Appearance row (C06), Sign out as the
/// outline pill (C08) and "Ask to delete my account" as the danger outline
/// (C09). Contact preferences and the consents with their dates and
/// Withdraw stay (#102), between Appearance and Sign out; each loads and
/// fails on its own (C07).
void main() {
  setUpAll(loadBundledFonts);

  const profilePath = '/v1/me/profile';
  const consentsPath = StudentApi.consentsPath;
  const admissionPath = StudentApi.admissionPath;

  const admission = Reply.ok({
    'admission_number': 'RVM-0001',
    'name': 'Asha Verma',
    'courses': ['CNC Programming'],
    'branch': {'id': 3, 'name': 'Faridabad'},
    'paid_figures': 'current',
    'total_fees_paise': 3000000,
    'total_paid_paise': 1000000,
    'remaining_due_paise': 2000000,
    'plan': <Object>[],
  });
  const profile = Reply.ok({
    'id': '11111111-1111-4111-8111-111111111111',
    'phone_masked': '••••••3210',
    'language': 'en',
    'contact_preferences': {'whatsapp': true, 'sms': false, 'push': true},
  });
  const consents = Reply.ok({
    'consents': [
      {
        'purpose': 'share_profile',
        'granted': true,
        'text_version': 2,
        'granted_at': '2026-11-20T06:30:00Z',
        'withdrawn_at': null,
      },
      {
        'purpose': 'marketing_story',
        'granted': false,
        'text_version': 1,
        'granted_at': '2026-11-02T06:30:00Z',
        'withdrawn_at': '2026-11-10T06:30:00Z',
      },
    ],
  });

  Map<String, Reply> replies({
    Reply? admissionReply = admission,
    Reply profileReply = profile,
    Reply consentsReply = consents,
  }) => {
    profilePath: profileReply,
    consentsPath: consentsReply,
    admissionPath: ?admissionReply,
  };

  Finder inProfile(Finder finder) =>
      find.descendant(of: find.byType(ProfileTab), matching: finder);

  Future<AppLocalizations> openProfile(
    WidgetTester tester, {
    String language = 'en',
  }) async {
    final l10n = await l10nFor(Locale(language));
    await tester.tap(
      find.descendant(
        of: find.byType(StudentTabBar),
        matching: find.text(l10n.tabProfile),
      ),
    );
    await tester.pumpAndSettle();
    return l10n;
  }

  testWidgets('the design\'s order: the student, LANGUAGE, Appearance, then '
      'contact preferences and consents, Sign out with its note, and Ask '
      'to delete my account', (tester) async {
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(),
      dark: true,
      size: const Size(390, 2000),
    );
    final l10n = await openProfile(tester);
    final dark = StudentPalette.dark;
    double top(Finder finder) => tester.getRect(finder).top;

    final order = [
      inProfile(find.text('Asha Verma')),
      inProfile(find.text('••••••3210 · Faridabad')),
      inProfile(find.text('Fee balance')),
      inProfile(find.text('LANGUAGE')),
      inProfile(find.byType(SegmentedButton<AppLanguage>)),
      inProfile(find.text(l10n.profileAppearance)),
      inProfile(find.text(l10n.profileContactTitle)),
      inProfile(find.text(l10n.profileContactWhatsapp)),
      inProfile(find.text(l10n.profileConsents)),
      inProfile(find.text(l10n.consentShareProfileName)),
      inProfile(find.text(l10n.profileSignOut)),
      inProfile(find.text(l10n.profileSignOutNote)),
      inProfile(find.text(l10n.profileDeleteRequest)),
    ];
    for (final finder in order) {
      expect(finder, findsOneWidget);
    }
    for (var i = 1; i < order.length; i++) {
      expect(top(order[i]), greaterThan(top(order[i - 1])), reason: '$i');
    }

    // The name is the h2 heading; the avatar carries its first letter.
    final name = tester.widget<Text>(inProfile(find.text('Asha Verma')));
    expect(name.style?.fontSize, 22);
    expect(
      tester.getSemantics(inProfile(find.text('Asha Verma'))),
      matchesSemantics(label: 'Asha Verma', isHeader: true),
    );
    expect(inProfile(find.text('A')), findsOneWidget);
    expect(inProfile(find.text('Admission linked')), findsOneWidget);
    // The segmented tabs fill the row.
    expect(
      tester
          .getSize(inProfile(find.byType(SegmentedButton<AppLanguage>)))
          .width,
      390 - 2 * 20,
    );
    // The Appearance row: the moon in its box, today's choice under it.
    final appearance = find.ancestor(
      of: inProfile(find.text(l10n.profileAppearance)),
      matching: find.byType(StudentModuleTile),
    );
    expect(
      find.descendant(
        of: appearance,
        matching: find.byIcon(Icons.dark_mode_outlined),
      ),
      findsOneWidget,
    );
    expect(tester.widget<StudentModuleTile>(appearance).detail, 'Dark');

    // C08: the outline pill. C09: the danger outline.
    StudentPillLayer pillOf(String label) => tester.widget<StudentPillLayer>(
      find.descendant(
        of: find.ancestor(
          of: inProfile(find.text(label)),
          matching: find.bySubtype<OutlinedButton>(),
        ),
        matching: find.byType(StudentPillLayer),
      ),
    );
    final signOut = pillOf(l10n.profileSignOut);
    expect(signOut.color, dark.surface);
    expect(signOut.side.color, dark.border);
    final delete = pillOf(l10n.profileDeleteRequest);
    expect(delete.color, dark.bg);
    expect(delete.side.color, dark.danger);
    expect(delete.side.width, 1.5);
    // Profile has no main action: no fade.
    expect(inProfile(find.byType(StudentFadeButton)), findsNothing);

    // The contact switches show what the server holds.
    bool on(String label) => tester
        .widget<SwitchListTile>(
          inProfile(find.widgetWithText(SwitchListTile, label)),
        )
        .value;
    expect(on(l10n.profileContactWhatsapp), isTrue);
    expect(on(l10n.profileContactSms), isFalse);
    expect(on(l10n.profileContactPush), isTrue);
  });

  testWidgets('consents: each with its date, Withdraw while it stands, which '
      'sends both with that one off', (tester) async {
    final adapter = await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(),
      size: const Size(390, 2000),
    );
    final l10n = await openProfile(tester);

    expect(inProfile(find.text(l10n.consentShareProfileName)), findsOneWidget);
    expect(inProfile(find.text(l10n.consentMarketingName)), findsOneWidget);
    expect(
      inProfile(find.textContaining(RegExp('^Given on .+'))),
      findsOneWidget,
    );
    expect(
      inProfile(find.textContaining(RegExp('^Withdrawn on .+'))),
      findsOneWidget,
    );
    final withdraw = inProfile(find.text(l10n.consentWithdraw));
    expect(withdraw, findsOneWidget);

    await tester.tap(withdraw);
    await tester.pumpAndSettle();
    final put = adapter.seen.lastWhere(
      (request) => request.uri.path == consentsPath && request.method == 'PUT',
    );
    expect(put.options.data, {
      'share_profile': false,
      'marketing_story': false,
      'text_versions': {'share_profile': 2, 'marketing_story': 1},
    });
  });

  testWidgets('a visitor: no admission is read; the stage takes the name\'s '
      'place and a person the avatar\'s', (tester) async {
    final adapter = await launchSignedIn(
      tester,
      account: accountJson(stage: 'visitor', linkState: 'none'),
      replies: replies(),
    );
    final l10n = await openProfile(tester);

    expect(callsTo(adapter, admissionPath), 0);
    expect(inProfile(find.text(l10n.homeStageVisitor)), findsOneWidget);
    expect(inProfile(find.text('••••••3210')), findsOneWidget);
    expect(inProfile(find.byIcon(Icons.person_rounded)), findsOneWidget);
    expect(inProfile(find.text('Admission not linked')), findsOneWidget);
  });

  testWidgets('the admission cannot be read: the stage line in the name\'s '
      'place, the phone alone under it', (tester) async {
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(admissionReply: null),
    );
    final l10n = await openProfile(tester);
    expect(inProfile(find.text(l10n.homeStageRegistered)), findsOneWidget);
    expect(inProfile(find.text('••••••3210')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a part that cannot be read shows its own error with Try again '
      'as the dark pill; the rest stays and works', (tester) async {
    final adapter = await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(
        profileReply: refusal(503, 'UNAVAILABLE', requestId: 'req-pr'),
      ),
      size: const Size(390, 2000),
    );
    final l10n = await openProfile(tester);

    final error = inProfile(find.byType(StudentSectionError));
    expect(error, findsOneWidget);
    expect(inProfile(find.text('req-pr')), findsOneWidget);
    expect(inProfile(find.byType(SwitchListTile)), findsNothing);
    // The consents and the buttons are still there.
    expect(inProfile(find.text(l10n.consentWithdraw)), findsOneWidget);
    expect(inProfile(find.text(l10n.profileSignOut)), findsOneWidget);
    // The error sits under the contact heading, above the consents.
    expect(
      tester.getRect(error).top,
      greaterThan(
        tester.getRect(inProfile(find.text(l10n.profileContactTitle))).top,
      ),
    );
    expect(
      tester.getRect(error).bottom,
      lessThan(tester.getRect(inProfile(find.text(l10n.profileConsents))).top),
    );

    final retry = find.ancestor(
      of: find.descendant(of: error, matching: find.text(l10n.retry)),
      matching: find.bySubtype<FilledButton>(),
    );
    expect(retry, findsOneWidget);
    final asked = callsTo(adapter, profilePath);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(callsTo(adapter, profilePath), asked + 1);
  });

  testWidgets('while the parts load: grey rows and a grey bar for the name, '
      'read as Loading; never a spinner', (tester) async {
    final hold = Completer<void>();
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: {
        profilePath: Reply(200, profile.body, hold: hold),
        consentsPath: Reply(200, consents.body, hold: hold),
        admissionPath: Reply(200, admission.body, hold: hold),
      },
      size: const Size(390, 2000),
    );
    await openProfile(tester);

    expect(inProfile(find.byType(ShimmerBox)), findsWidgets);
    expect(
      inProfile(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.label == 'Loading',
        ),
      ),
      findsNWidgets(3),
    );
    expect(inProfile(find.byType(CircularProgressIndicator)), findsNothing);
    expect(inProfile(find.text('Asha Verma')), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(inProfile(find.byType(ShimmerBox)), findsNothing);
    expect(inProfile(find.text('Asha Verma')), findsOneWidget);
  });

  for (final (name, language, dark) in [
    ('English', 'en', false),
    ('Hindi', 'hi', false),
    ('Hindi, dark', 'hi', true),
  ]) {
    testWidgets('$name at 320 x 568 and three times text: nothing overflows '
        'and every button can be reached and tapped', (tester) async {
      await launchSignedIn(
        tester,
        account: accountJson(language: language),
        replies: replies(),
        language: language,
        dark: dark,
        size: const Size(320, 568),
        textScale: 3,
      );
      await openProfile(tester, language: language);
      expect(tester.takeException(), isNull);

      final screen = Offset.zero & const Size(320, 568);
      final buttons = inProfile(find.bySubtype<ButtonStyleButton>());
      expect(buttons, findsWidgets);
      for (final element in buttons.evaluate().toList()) {
        final button = find.byWidget(element.widget);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        final box = tester.getRect(button);
        expect(box.height, greaterThanOrEqualTo(48));
        expect(screen.intersect(box), box, reason: '$box on screen');
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final dark in [false, true]) {
    testWidgets('the long-text locale${dark ? ', dark' : ''} at 320 x 568 and '
        'three times text: nothing overflows', (tester) async {
      useSurface(tester, const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpAlone(
        tester,
        longLocalized(
          const Scaffold(body: ProfileTab()),
          theme: dark ? StudentTheme.dark(devanagari: true) : null,
        ),
      );
      expect(tester.takeException(), isNull);
      final long = LongTabsLocalizations();
      await tester.scrollUntilVisible(
        find.text(long.profileDeleteRequest),
        200,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(long.consentWithdraw), findsOneWidget);
    });
  }
}

/// Profile alone (for the long-text locale, which the app cannot launch
/// in), on fakes that answer at once.
Future<void> _pumpAlone(WidgetTester tester, Widget app) async {
  await getIt.reset();
  addTearDown(getIt.reset);
  final store = FakeSecureStore();
  final api = _FakeApi();
  final auth = AuthBloc(
    api: api,
    session: StudentSession(store),
    appVersion: '0.1.0',
  )..add(const AuthAccountUpdated(_account));
  final language = LanguageBloc(
    store: LanguageStore(store),
    deviceDefault: AppLanguage.hi,
    saved: AppLanguage.hi,
  );
  final theme = ThemeController(
    api: api,
    store: ThemeStore(store),
    saved: const SavedTheme(
      choice: ThemeChoice.system,
      open: true,
      pending: false,
    ),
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
      child: app,
    ),
  );
  await tester.pumpAndSettle();
}

const _account = StudentAccount(
  id: '11111111-1111-4111-8111-111111111111',
  phoneMasked: '••••••3210',
  language: 'hi',
  stage: StudentStage.registered,
  feeFullyPaid: false,
  isAlumni: false,
  linkState: LinkState.linked,
  ageConfirmed: true,
  requiredConsentGiven: true,
  placementPrompts: 0,
  consentRequests: 0,
);

class _FakeApi extends StudentApi {
  _FakeApi() : super(Dio());

  @override
  Future<ThemePreference> preferences() async =>
      const ThemePreference(theme: ThemeChoice.system, themeOpen: true);

  @override
  Future<ThemePreference?> preferencesIfOpen() async =>
      const ThemePreference(theme: ThemeChoice.system, themeOpen: true);

  @override
  Future<(Admission?, Failure?)> admissionResult() async => (
    const Admission(
      admissionNumber: 'RVM-0001',
      name: 'आशा वर्मा',
      courses: ['CNC'],
      branchId: 3,
      branchName: 'फरीदाबाद',
      paidFigures: 'current',
      totalFeesPaise: 0,
      totalPaidPaise: 0,
      remainingDuePaise: 0,
      plan: [],
    ),
    null,
  );

  @override
  Future<(List<ConsentRecord>?, Failure?)> consentsResult() async => (
    [
      ConsentRecord(
        purpose: 'share_profile',
        granted: true,
        textVersion: 1,
        grantedAt: DateTime.utc(2026, 11, 20),
        withdrawnAt: null,
      ),
    ],
    null,
  );

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async => (
    <String, dynamic>{
      'contact_preferences': {'whatsapp': true, 'sms': true, 'push': false},
    },
    null,
  );
}
