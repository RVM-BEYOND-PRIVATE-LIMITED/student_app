import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:core_network/core_network.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/linking/already_paid_screen.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _FakeApi extends StudentApi {
  _FakeApi({this.linkedAdmission, this.linkState, this.linkNotFound = false})
    : super(Dio());

  /// The link requests sent: the centre, the name, the admission number.
  final requests = <(int, String, String?)>[];

  @override
  Future<LinkResult> requestLink({
    required int branchId,
    required String name,
    String? admissionNumber,
  }) async {
    requests.add((branchId, name, admissionNumber));
    return const LinkResult(
      state: LinkResultState.requested,
      account: _account,
    );
  }

  final Admission? linkedAdmission;
  final LinkResultState? linkState;

  /// The server has no match for this phone: a 404, not a failure.
  final bool linkNotFound;
  int autoCalls = 0;

  @override
  Future<Admission?> admissionIfLinked() async => linkedAdmission;

  @override
  Future<LinkResult?> tryLinkAutomatically() async {
    autoCalls += 1;
    if (linkNotFound) return null;
    final state = linkState;
    if (state == null) {
      throw const BadResponseFailure(
        'This account is already linked to an admission.',
        statusCode: 409,
        code: 'ALREADY_LINKED',
      );
    }
    return LinkResult(state: state, account: _account);
  }

  @override
  Future<List<Branch>> branches() async => const [
    Branch(id: 2, name: 'Pune', callNumber: '9000000002'),
  ];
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

Admission _admission({
  int? totalPaidPaise = 40000,
  List<Installment> plan = const [],
}) => Admission(
  admissionNumber: 'RVM/TEST/0001',
  name: 'Test Student',
  courses: const ['CNC'],
  branchId: 2,
  branchName: 'Pune',
  paidFigures: totalPaidPaise == null ? 'legacy' : 'current',
  totalFeesPaise: 100000,
  totalPaidPaise: totalPaidPaise,
  remainingDuePaise: 60000,
  plan: plan,
);

final _plan = [
  Installment(
    dueDate: DateTime(2026, 12, 5),
    amountPaise: 30000,
    balanceDuePaise: 30000,
    status: 'pending',
  ),
  Installment(
    dueDate: DateTime(2027, 1, 5),
    amountPaise: 3000000,
    balanceDuePaise: 3000000,
    status: 'pending',
  ),
];

/// The screen in one of the template pass's looks (page_looks.dart), with
/// the account's bloc a link request reports to.
Future<void> _pumpLook(
  WidgetTester tester,
  _FakeApi api,
  PageLook look, {
  double? height,
}) async {
  useLook(tester, look);
  if (height != null) tester.view.physicalSize = Size(look.size.width, height);
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(api);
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
      child: lookApp(tester, look, const AlreadyPaidScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pump(WidgetTester tester, _FakeApi api) async {
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(api);
  await tester.pumpWidget(localized(const AlreadyPaidScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'an already-linked account shows its admission, not "Request not completed"',
    (tester) async {
      final api = _FakeApi(linkedAdmission: _admission());
      await _pump(tester, api);

      expect(find.text('RVM/TEST/0001'), findsOneWidget);
      expect(find.text('Request not completed'), findsNothing);
      expect(api.autoCalls, 0);
    },
  );

  testWidgets('an unlinked account asks the centre and lists the branches', (
    tester,
  ) async {
    final api = _FakeApi(linkState: LinkResultState.needsCentre);
    await _pump(tester, api);

    expect(find.text('Pune'), findsOneWidget);
    expect(api.autoCalls, 1);
    // The screen's one main action wears the fade (rvm-ds@1, #102); Call
    // and Check again do not.
    expect(find.byType(StudentFadeButton), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('Ask your centre to link'),
        matching: find.byType(StudentFadeButton),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a 404 from link/auto asks the centre instead of crashing', (
    tester,
  ) async {
    final api = _FakeApi(linkNotFound: true);
    await _pump(tester, api);

    expect(find.text('Pune'), findsOneWidget);
    expect(find.text('Request not completed'), findsNothing);
    expect(api.autoCalls, 1);
  });

  group('the rvm-ds@1 template pass (#102)', () {
    setUpAll(loadBundledFonts);

    double top(WidgetTester tester, Finder f) => tester.getRect(f).top;

    testWidgets('the found admission in the design\'s order: the heading, the '
        'number, each amount under its label, the plan as rows in a card', (
      tester,
    ) async {
      await _pumpLook(
        tester,
        _FakeApi(linkedAdmission: _admission(plan: _plan)),
        PageLook.phone,
        height: 1600,
      );
      final order = [
        find.text('We found your admission'),
        find.text('RVM/TEST/0001'),
        find.text('Total course fee'),
        find.text('₹1,000'),
        find.text('Paid so far'),
        find.text('₹400'),
        find.text('Balance'),
        find.text('₹600'),
        find.text('Fee plan'),
        find.text('₹300'),
        find.text('₹30,000'),
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          top(tester, order[i]),
          greaterThan(top(tester, order[i - 1])),
          reason: '$i',
        );
      }
      // The plan's rows sit in one card.
      expect(
        find.ancestor(
          of: find.text('₹300'),
          matching: find.byType(StudentCard),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.text('₹30,000'),
          matching: find.byType(StudentCard),
        ),
        findsOneWidget,
      );
      expect(find.byType(StudentFadeButton), findsNothing);
    });

    testWidgets('legacy figures: the old portal\'s line where the paid '
        'amount was', (tester) async {
      await _pumpLook(
        tester,
        _FakeApi(linkedAdmission: _admission(totalPaidPaise: null)),
        PageLook.phone,
      );
      expect(find.text('Paid so far'), findsNothing);
      expect(
        find.text(
          'Your paid figures came from the old portal, so the total paid is '
          'not shown.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('asking the centre: the fields with their labels above, then '
        'Call, the fade and Check again; the answer in a card', (tester) async {
      final api = _FakeApi(linkState: LinkResultState.needsCentre);
      await _pumpLook(tester, api, PageLook.phone, height: 1200);
      final order = [
        find.text('We could not match your number'),
        find.widgetWithText(StudentField, 'Your centre'),
        find.widgetWithText(StudentField, 'Your name'),
        find.widgetWithText(StudentField, 'Admission number (if you know it)'),
        find.text('Call'),
        find.byType(StudentFadeButton),
        find.text('Check again'),
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          top(tester, order[i]),
          greaterThan(top(tester, order[i - 1])),
          reason: '$i',
        );
      }
      expect(
        find.ancestor(
          of: find.text('Call'),
          matching: find.byWidgetPredicate((w) => w is OutlinedButton),
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(StudentField, 'Your name'),
          matching: find.byType(TextField),
        ),
        'Asha Verma',
      );
      await tester.tap(find.byType(StudentFadeButton));
      await tester.pumpAndSettle();

      expect(api.requests.single, (2, 'Asha Verma', ''));
      final answer = find.text(
        'Your request is with your centre. It will link the admission and '
        'you can check again.',
      );
      expect(
        find.ancestor(of: answer, matching: find.byType(StudentCard)),
        findsOneWidget,
      );
    });

    for (final look in PageLook.values) {
      testWidgets('the found admission fits: ${look.label}', (tester) async {
        await _pumpLook(
          tester,
          _FakeApi(linkedAdmission: _admission(plan: _plan)),
          look,
        );
        await expectPageFits(tester, look);
      });

      testWidgets('asking the centre fits: ${look.label}', (tester) async {
        await _pumpLook(
          tester,
          _FakeApi(linkState: LinkResultState.needsCentre),
          look,
        );
        await expectPageFits(tester, look);
      });
    }
  });
}
