import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/onboarding/consent_screen.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _FakeApi extends StudentApi {
  _FakeApi({this.gate}) : super(Dio());

  /// While set, the lines wait for it (still loading).
  final Completer<void>? gate;

  @override
  Future<List<ConsentText>> consentTexts() async {
    final wait = gate;
    if (wait != null) await wait.future;
    return const [
      ConsentText(
        purpose: 'share_profile',
        version: 3,
        language: 'en',
        text:
            'Share my profile with the companies I apply to, so they can '
            'call me for an interview.',
        required: true,
      ),
      ConsentText(
        purpose: 'marketing_story',
        version: 2,
        language: 'en',
        text: 'RVM may tell my placement story in its marketing.',
        required: false,
      ),
      ConsentText(
        purpose: 'share_profile',
        version: 3,
        language: 'hi',
        text: 'मैं जिन कंपनियों में आवेदन करूँ, उन्हें मेरी प्रोफ़ाइल दिखे।',
        required: true,
      ),
      ConsentText(
        purpose: 'marketing_story',
        version: 2,
        language: 'hi',
        text: 'RVM अपने प्रचार में मेरी प्लेसमेंट कहानी बता सकता है।',
        required: false,
      ),
    ];
  }
}

const _account = StudentAccount(
  id: '11111111-1111-4111-8111-111111111111',
  phoneMasked: '••••••3210',
  language: 'en',
  stage: StudentStage.visitor,
  feeFullyPaid: false,
  isAlumni: false,
  linkState: LinkState.unlinked,
  ageConfirmed: false,
  requiredConsentGiven: false,
  placementPrompts: 0,
  consentRequests: 0,
);

/// student_app #102, the consent screen's rvm-ds@1 template pass: the intro
/// line, the 18+ tick and the server's lines each as a check row in its own
/// card (what it is at 700, the line under it in full, the box at the end;
/// the whole row ticks), and Continue as the one fade. The lines still come
/// from the server and the 18+ tick is still the app's own.
void main() {
  setUpAll(loadBundledFonts);

  Future<void> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
    _FakeApi? api,
  }) async {
    useLook(tester, look);
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(api ?? _FakeApi());
    final auth = _MockAuth();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: const AuthState(
        status: AuthStatus.signedIn,
        account: _account,
      ),
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(tester, look, const ConsentScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder tick(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(StudentCheckRow),
  );

  testWidgets('the 18+ tick and the server\'s lines, each a check row in its '
      'own card, in the design\'s order', (tester) async {
    await open(tester);
    double top(Finder f) => tester.getRect(f).top;
    final intro = find.text(
      'Please read and tick the boxes. You can change the optional one later '
      'in Profile.',
    );
    final age = tick('I am 18 or above');
    final required = tick('Required');
    final optional = tick('Optional');
    final fade = find.byType(StudentFadeButton);

    expect(find.text('This cannot be undone later.'), findsOneWidget);
    expect(
      find.text(
        'Share my profile with the companies I apply to, so they can call me '
        'for an interview.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('RVM may tell my placement story in its marketing.'),
      findsOneWidget,
    );
    expect(top(intro), lessThan(top(age)));
    expect(top(age), lessThan(top(required)));
    expect(top(required), lessThan(top(optional)));
    expect(top(optional), lessThan(top(fade)));
    for (final row in [age, required, optional]) {
      expect(
        find.ancestor(of: row, matching: find.byType(StudentCard)),
        findsOneWidget,
      );
      expect(tester.getSize(row).height, greaterThanOrEqualTo(56));
      // The box is at the row's end.
      final box = find.descendant(of: row, matching: find.byType(Checkbox));
      expect(
        tester.getRect(box).right,
        greaterThan(tester.getRect(row).center.dx),
      );
    }
    expect(find.byType(StudentFadeButton), findsOneWidget);
  });

  testWidgets('Continue waits for the 18+ tick and the required line; a tap '
      'anywhere on a row ticks it', (tester) async {
    await open(tester);
    StudentFadeButton fade() =>
        tester.widget<StudentFadeButton>(find.byType(StudentFadeButton));

    expect(fade().onPressed, isNull);
    // On the words, not the box.
    await tester.tap(find.text('I am 18 or above'));
    await tester.pumpAndSettle();
    expect(fade().onPressed, isNull);
    await tester.tap(find.text('Required'));
    await tester.pumpAndSettle();
    expect(fade().onPressed, isNotNull);
    expect(
      tester.widget<StudentCheckRow>(tick('Optional')).value,
      isFalse,
      reason: 'the optional line may stay unticked',
    );
    // And off again.
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(fade().onPressed, isNull);
  });

  testWidgets('each row is one check box with its words for the screen '
      'reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    await tester.tap(find.text('I am 18 or above'));
    await tester.pumpAndSettle();

    final node = tester.getSemantics(tick('I am 18 or above'));
    final data = node.getSemanticsData();
    expect(data.label, contains('I am 18 or above'));
    expect(data.label, contains('This cannot be undone later.'));
    expect(data.flagsCollection.isChecked, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    semantics.dispose();
  });

  testWidgets('grey blocks while the lines load, never a spinner', (
    tester,
  ) async {
    final gate = Completer<void>();
    useLook(tester, PageLook.phone);
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(_FakeApi(gate: gate));
    final auth = _MockAuth();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: const AuthState(
        status: AuthStatus.signedIn,
        account: _account,
      ),
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(tester, PageLook.phone, const ConsentScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonList), findsNothing);
    expect(find.byType(StudentCheckRow), findsNWidgets(3));
  });

  testWidgets('at three times text the three ticks share one size', (
    tester,
  ) async {
    await open(tester, look: PageLook.englishLarge);
    final scales = <double>{};
    for (final title in ['I am 18 or above', 'Required', 'Optional']) {
      final row = tick(title);
      await tester.scrollUntilVisible(
        row,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      for (final text in tester.widgetList<Text>(
        find.descendant(of: row, matching: find.byType(Text)),
      )) {
        scales.add(text.textScaler!.scale(10));
      }
    }
    expect(scales, hasLength(1));
    // Larger than the normal size, and no word split.
    expect(scales.single, greaterThan(10));
    expect(wordsSplitOnScreen(tester), isEmpty);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(tester, look: look);
      await expectPageFits(tester, look);
    });
  }

  testWidgets('a refusal of the lines shows the error and Try again', (
    tester,
  ) async {
    useLook(tester, PageLook.phone);
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(_RefusingApi());
    final auth = _MockAuth();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: const AuthState(
        status: AuthStatus.signedIn,
        account: _account,
      ),
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(tester, PageLook.phone, const ConsentScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StudentErrorState), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(StudentFadeButton), findsNothing);
  });
}

class _RefusingApi extends StudentApi {
  _RefusingApi() : super(Dio());

  @override
  Future<List<ConsentText>> consentTexts() async =>
      throw const NoConnectionFailure();
}
