import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/join/join_screen.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/screen.dart';

/// A submitted registration, as `GET /v1/me/registrations` answers it, with
/// the server's joining limits (contract 0.35.0) when [payment] is given.
/// A 'draft' one has no submitted_at; [termsAccepted], [idLast4] and
/// [missing] are the server's copy of the undertaking and ID parts.
Map<String, dynamic> _registration({
  Map<String, dynamic>? payment,
  String status = 'submitted',
  List<String> termsAccepted = const ['fees'],
  String? idLast4 = '1234',
  List<String> missing = const [],
}) => {
  'id': '11111111-1111-4111-8111-111111111111',
  'status': status,
  'branch_id': 2,
  'student_name': 'Test Student',
  'email': 'student@example.com',
  'date_of_birth': '2004-01-01',
  'current_address': 'Lane 1, Pune',
  'permanent_address': 'Lane 1, Pune',
  'father_name': 'Test Father',
  'father_phone': null,
  'id_type': 'aadhaar',
  'courses': [
    {'id': 'course-1', 'name': 'AutoCAD', 'price_paise': 1500000},
  ],
  'total_paise': 1500000,
  'undertaking': {
    'version': 1,
    'video_started_at': '2026-11-20T09:00:00Z',
    'video_completed_at': '2026-11-20T09:10:00Z',
    'terms_accepted': termsAccepted,
  },
  'id_document': idLast4 == null ? null : {'last4': idLast4},
  'submitted_at': status == 'draft' ? null : '2026-11-20T10:00:00Z',
  'missing': missing,
  'joining_payment': payment,
};

Map<String, dynamic> _limits({
  required int payable,
  required int min,
  int discount = 0,
}) => {
  'referral_discount_paise': discount,
  'payable_paise': payable,
  'min_paise': min,
};

Map<String, dynamic> _terms(int version, String text) => {
  'version': version,
  'language': 'en',
  'text': text,
};

Failure _refusal(int status, String code, String message) =>
    BadResponseFailure(message, statusCode: status, code: code);

class _FakeApi extends StudentApi {
  _FakeApi({
    this.registration,
    Map<String, dynamic>? terms,
    this.termsFailure,
    this.registrationAfterReferral,
    List<Failure>? orderFailures,
    this.undertakingTerm = 'Fees are non-refundable.',
  }) : terms = terms ?? _terms(1, 'Server terms, version 1.'),
       orderFailures = orderFailures ?? [],
       super(Dio());

  Map<String, dynamic>? registration;
  Map<String, dynamic> terms;
  Failure? termsFailure;
  final Map<String, dynamic>? registrationAfterReferral;
  final List<Failure> orderFailures;

  /// The undertaking's one term, as `GET /v1/undertaking/current` names it.
  final String undertakingTerm;

  /// While set, the order reply waits for it (an order in flight).
  Completer<void>? orderGate;

  /// While set, a registration save waits for it (a save in flight).
  Completer<void>? saveGate;

  /// Every registration save sent (POST /v1/me/registrations).
  final saves = <Map<String, dynamic>>[];

  /// What happens after a refusal, before the screen reads again.
  void Function(_FakeApi api)? onRefusal;

  final orders = <Map<String, dynamic>>[];
  int termsReads = 0;
  int registrationReads = 0;

  @override
  Future<Map<String, dynamic>> getJson(String path) async => switch (path) {
    '/v1/courses' => {
      'courses': [
        {'id': 'course-1', 'name': 'AutoCAD', 'price_paise': 1500000},
      ],
    },
    '/v1/undertaking/current' => {
      'version': 1,
      'video': {'youtube_id': 'abcDEF12345', 'seconds': 420},
      'terms': [
        {'key': 'fees', 'text': undertakingTerm, 'required': true},
      ],
    },
    '/v1/branches' => {
      'branches': [
        {'id': 2, 'name': 'Pune', 'call_number': '9000000002'},
      ],
    },
    _ => <String, dynamic>{},
  };

  @override
  Future<Map<String, dynamic>?> tryGetJson(String path) async {
    if (path == '/v1/me/registrations') {
      registrationReads++;
      return registration;
    }
    return null;
  }

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async {
    if (path == StudentApi.paymentTermsPath) {
      termsReads++;
      final failure = termsFailure;
      return failure == null ? (terms, null) : (null, failure);
    }
    if (path == '/v1/me/registrations') {
      registrationReads++;
      return (registration, null);
    }
    return (null, const NotFoundFailure());
  }

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryPostJson(
    String path, [
    Object? body,
  ]) async {
    if (path == '/v1/me/referral-code') {
      if (registrationAfterReferral != null) {
        registration = registrationAfterReferral;
      }
      return (
        <String, dynamic>{'applied': true, 'discount_paise': 100000},
        null,
      );
    }
    if (path == '/v1/me/registrations') {
      saves.add(Map<String, dynamic>.from(body! as Map));
      final gate = saveGate;
      if (gate != null) await gate.future;
      return (
        _registration(
          status: 'draft',
          termsAccepted: const [],
          idLast4: null,
          missing: const ['undertaking', 'id_document'],
        ),
        null,
      );
    }
    if (path == '/v1/me/payment-orders') {
      orders.add(Map<String, dynamic>.from(body! as Map));
      final gate = orderGate;
      if (gate != null) await gate.future;
      if (orderFailures.isNotEmpty) {
        final failure = orderFailures.removeAt(0);
        onRefusal?.call(this);
        return (null, failure);
      }
      return (
        <String, dynamic>{
          'id': '6a7b8c9d-0e1f-4a2b-9c3d-5e6f7a8b9c0d',
          'purpose': 'joining',
          'amount_paise': body is Map ? body['amount_paise'] : null,
          'mode': 'dry_run',
          'status': 'created',
          'checkout': null,
        },
        null,
      );
    }
    return (null, const NotFoundFailure());
  }
}

Future<_FakeApi> _open(
  WidgetTester tester,
  _FakeApi api, {
  Locale locale = english,
  ThemeData? theme,
}) async {
  useSurface(tester, smallPhone);
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(api);
  await tester.pumpWidget(
    localized(const JoinScreen(), locale: locale, theme: theme),
  );
  await tester.pumpAndSettle();
  return api;
}

/// Scrolls [finder] into view, then lays the list out again so a tap lands
/// on where it is now.
Future<void> _scrollTo(
  WidgetTester tester,
  Finder finder, {
  double delta = 200,
}) async {
  await tester.scrollUntilVisible(
    finder,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Finder get _amountField => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      widget.keyboardType ==
          const TextInputType.numberWithOptions(decimal: true),
);

/// Ticks the payment line and taps Pay. The list builds lazily, so it
/// scrolls to Pay first: the tick just above it is then the last one built.
Future<void> _tickAndPay(WidgetTester tester, {String pay = 'Pay'}) async {
  await _scrollTo(tester, find.text(pay));
  await tester.tap(find.byType(CheckboxListTile).last);
  await tester.pumpAndSettle();
  await _scrollTo(tester, find.text(pay));
  await tester.tap(find.text(pay));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the referral row with Apply stays inside the screen width', (
    tester,
  ) async {
    await _open(tester, _FakeApi());

    expect(tester.takeException(), isNull);
    expect(find.text('Apply'), findsOneWidget);
  });

  testWidgets('a joining save needs the email for class invites', (
    tester,
  ) async {
    await _open(tester, _FakeApi());

    await tester.tap(find.text('AutoCAD'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Save and continue'));
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Enter your email address'), findsOneWidget);
  });

  group('a discount note is set apart from the line above (#102)', () {
    // A tinted StudentNote touching the row above it looks cramped.
    double gapAbove(WidgetTester tester, Finder note, Finder above) =>
        tester.getTopLeft(note).dy - tester.getBottomLeft(above).dy;

    testWidgets('under the referral row', (tester) async {
      await _open(tester, _FakeApi());
      await tester.enterText(
        find.widgetWithText(TextField, "A friend's code"),
        'FRIEND10',
      );
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      final note = find.ancestor(
        of: find.text('Discount: ₹1000'),
        matching: find.byType(StudentNote),
      );
      expect(note, findsOneWidget);
      expect(
        gapAbove(tester, note, find.widgetWithText(OutlinedButton, 'Apply')),
        greaterThanOrEqualTo(RvmSpacing.sm),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('under the total', (tester) async {
      await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1350000, min: 50000, discount: 100000),
          ),
        ),
      );
      await _scrollTo(tester, find.text('Referral discount: ₹1000'));

      final note = find.ancestor(
        of: find.text('Referral discount: ₹1000'),
        matching: find.byType(StudentNote),
      );
      expect(note, findsOneWidget);
      expect(
        gapAbove(tester, note, find.text('Total: ₹15000')),
        greaterThanOrEqualTo(RvmSpacing.sm),
      );
    });
  });

  group('joining payment (student_app #102)', () {
    testWidgets('the limits are the server\'s min_paise and payable_paise', (
      tester,
    ) async {
      await _open(
        tester,
        _FakeApi(
          // payable_paise is not the total less the discount, so a limit
          // worked out in the app (₹15000 - ₹1000) cannot pass.
          registration: _registration(
            payment: _limits(payable: 1350000, min: 50000, discount: 100000),
          ),
        ),
      );
      await _scrollTo(tester, _amountField);

      // The server's numbers, as given: not the app's old ₹1000 minimum and
      // not the total less a discount worked out here.
      expect(find.text('Minimum ₹500, up to ₹13500.'), findsOneWidget);
      expect(find.textContaining('₹14000'), findsNothing);
      expect(find.text('Referral discount: ₹1000'), findsOneWidget);
      expect(find.text('Total: ₹15000'), findsOneWidget);
      expect(tester.widget<TextField>(_amountField).controller!.text, '13500');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a payable amount with paise is offered exactly', (
      tester,
    ) async {
      final api = await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1234550, min: 100000),
          ),
        ),
      );
      await _scrollTo(tester, _amountField);
      expect(
        tester.widget<TextField>(_amountField).controller!.text,
        '12345.50',
      );

      await _tickAndPay(tester);
      expect(api.orders.single['amount_paise'], 1234550);
    });

    testWidgets('the tick shows the server\'s terms and sends its version', (
      tester,
    ) async {
      final api = await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1500000, min: 100000),
          ),
          terms: _terms(7, 'Server terms, version 7.'),
        ),
      );
      await _scrollTo(tester, find.text('Server terms, version 7.'));
      expect(find.text('Server terms, version 7.'), findsOneWidget);
      expect(
        find.textContaining('non-refundable and non-transferable'),
        findsNothing,
      );

      await _tickAndPay(tester);

      expect(api.termsReads, 1);
      final order = api.orders.single;
      expect(order['purpose'], 'joining');
      expect(order['text_version'], 7);
      expect(order['amount_paise'], 1500000);
      expect(order['accept_non_refundable'], isTrue);
    });

    testWidgets('an amount outside the server\'s limits is not sent', (
      tester,
    ) async {
      final api = await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1400000, min: 50000),
          ),
        ),
      );
      await _scrollTo(tester, _amountField);
      await tester.enterText(_amountField, '14001');
      await _tickAndPay(tester);

      expect(api.orders, isEmpty);
      expect(
        find.text('Enter an amount between ₹500 and ₹14000.'),
        findsOneWidget,
      );
    });

    testWidgets('after a referral code the limits are read again', (
      tester,
    ) async {
      final api = await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1500000, min: 100000),
          ),
          // The code's reply names a ₹1000 discount; the server's new
          // payable is not ₹15000 less that, so only a re-read shows ₹13500.
          registrationAfterReferral: _registration(
            payment: _limits(payable: 1350000, min: 100000, discount: 100000),
          ),
        ),
      );
      final readsBefore = api.registrationReads;

      await tester.enterText(find.byType(TextField).first, 'RVMA2B3C4');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(api.registrationReads, readsBefore + 1);
      await _scrollTo(tester, _amountField);
      expect(find.text('Minimum ₹1000, up to ₹13500.'), findsOneWidget);
      expect(find.textContaining('₹14000'), findsNothing);
      expect(find.text('Referral discount: ₹1000'), findsOneWidget);
      expect(tester.widget<TextField>(_amountField).controller!.text, '13500');
    });

    testWidgets('a referral code on a draft keeps the unsaved tick and ID', (
      tester,
    ) async {
      // A code can be applied at any time before admission. Re-reading the
      // limits must not put the undertaking and ID parts back to the
      // server's copy while the student has not saved them yet.
      Map<String, dynamic> draft(int payable, int discount) => _registration(
        status: 'draft',
        payment: _limits(payable: payable, min: 100000, discount: discount),
        termsAccepted: const [],
        idLast4: null,
        missing: const ['terms', 'id_document'],
      );
      final api = await _open(
        tester,
        _FakeApi(
          registration: draft(1500000, 0),
          registrationAfterReferral: draft(1350000, 100000),
        ),
      );
      final term = find.widgetWithText(
        CheckboxListTile,
        'Fees are non-refundable.',
      );
      final last4 = find.widgetWithText(
        TextField,
        'Last 4 characters of the ID',
      );
      await _scrollTo(tester, term);
      await tester.tap(term);
      await tester.pumpAndSettle();
      await _scrollTo(tester, last4);
      await tester.enterText(last4, '9876');
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.text('Apply'), delta: -200);
      await tester.enterText(find.byType(TextField).first, 'RVMA2B3C4');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(api.registrationReads, 2);
      await _scrollTo(tester, term);
      expect(tester.widget<CheckboxListTile>(term).value, isTrue);
      await _scrollTo(tester, last4);
      expect(tester.widget<TextField>(last4).controller!.text, '9876');
      expect(tester.takeException(), isNull);
    });

    testWidgets('ACCEPTANCE_REQUIRED reads the terms again and unticks', (
      tester,
    ) async {
      final api = _FakeApi(
        registration: _registration(
          payment: _limits(payable: 1500000, min: 100000),
        ),
        orderFailures: [
          _refusal(409, 'ACCEPTANCE_REQUIRED', 'Server text: new terms.'),
        ],
      )..onRefusal = (api) => api.terms = _terms(2, 'New terms, version 2.');
      await _open(tester, api);

      await _tickAndPay(tester);

      // The app's own line, never the server's message.
      expect(
        find.text('Read and accept the current payment terms first.'),
        findsOneWidget,
      );
      expect(find.text('Server text: new terms.'), findsNothing);
      expect(api.termsReads, 2);
      await _scrollTo(tester, find.text('New terms, version 2.'));
      expect(find.text('Server terms, version 1.'), findsNothing);
      final tick = tester.widget<CheckboxListTile>(
        find.byType(CheckboxListTile).last,
      );
      expect(tick.value, isFalse);

      // Let the refusal's snack bar go, so it does not cover Pay.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _tickAndPay(tester);
      expect(api.orders.map((o) => o['text_version']), [1, 2]);
    });

    testWidgets('AMOUNT_ABOVE_DUE shows the app\'s line and new limits', (
      tester,
    ) async {
      final api =
          _FakeApi(
              registration: _registration(
                payment: _limits(payable: 1500000, min: 100000),
              ),
              orderFailures: [
                _refusal(400, 'AMOUNT_ABOVE_DUE', 'Server text: above due.'),
              ],
            )
            ..onRefusal = (api) => api.registration = _registration(
              payment: _limits(payable: 1400000, min: 100000, discount: 100000),
            );
      await _open(tester, api);

      await _tickAndPay(tester);

      expect(find.text('That is more than the course fee.'), findsOneWidget);
      expect(find.text('Server text: above due.'), findsNothing);
      await _scrollTo(tester, _amountField);
      expect(find.text('Minimum ₹1000, up to ₹14000.'), findsOneWidget);
      expect(tester.widget<TextField>(_amountField).controller!.text, '14000');
    });

    testWidgets('AMOUNT_TOO_SMALL shows the app\'s line and new limits', (
      tester,
    ) async {
      final api =
          _FakeApi(
              registration: _registration(
                payment: _limits(payable: 1500000, min: 100000),
              ),
              orderFailures: [
                _refusal(
                  400,
                  'AMOUNT_TOO_SMALL',
                  'The first payment is at least Rs 2,000.',
                ),
              ],
            )
            ..onRefusal = (api) => api.registration = _registration(
              payment: _limits(payable: 1500000, min: 200000),
            );
      await _open(tester, api);
      await _scrollTo(tester, _amountField);
      await tester.enterText(_amountField, '1500');

      await _tickAndPay(tester);

      // The app's own line: the server's text names a minimum that can be
      // stale. The current one is in the helper, from the re-read.
      expect(
        find.text('That is less than the first payment\'s minimum.'),
        findsOneWidget,
      );
      expect(
        find.text('The first payment is at least Rs 2,000.'),
        findsNothing,
      );
      await _scrollTo(tester, _amountField);
      expect(find.text('Minimum ₹2000, up to ₹15000.'), findsOneWidget);
      // The amount the student typed stays for them to change.
      expect(tester.widget<TextField>(_amountField).controller!.text, '1500');
    });

    testWidgets('in Hindi a refusal is said in Hindi, not the server English', (
      tester,
    ) async {
      final api = _FakeApi(
        registration: _registration(
          payment: _limits(payable: 1500000, min: 100000, discount: 100000),
        ),
        terms: {
          'version': 1,
          'language': 'hi',
          'text': 'हर भुगतान कोर्स फ़ीस का हिस्सा है।',
        },
        undertakingTerm: 'फ़ीस वापस नहीं होती।',
        orderFailures: [
          _refusal(
            400,
            'AMOUNT_ABOVE_DUE',
            'That is more than the course fee.',
          ),
        ],
      );
      await _open(tester, api, locale: hindi);

      await _tickAndPay(tester, pay: 'भुगतान');

      expect(find.text('यह राशि कोर्स फ़ीस से ज़्यादा है।'), findsOneWidget);
      expect(find.text('That is more than the course fee.'), findsNothing);
      // The payment part and the refusal are all Hindi. 'PDF' (the signed
      // undertaking's button) and the ID type 'Aadhaar' sit above the
      // payment part and are not part of this change.
      expect(
        englishOnScreen(tester, allowed: {'RVM', 'PDF', 'Aadhaar'}),
        isEmpty,
      );
    });

    testWidgets('payments closed (MODULE_OFF) is said calmly, with no Pay', (
      tester,
    ) async {
      final api = await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1500000, min: 100000),
          ),
          termsFailure: const ServerFailure.status(
            503,
            code: 'MODULE_OFF',
            message: 'Payments are not open yet.',
          ),
        ),
      );
      const closed =
          'Payments are not open yet. Your centre will confirm your admission.';
      await _scrollTo(tester, find.text(closed));

      expect(find.text(closed), findsOneWidget);
      expect(find.text('Pay'), findsNothing);
      expect(_amountField, findsNothing);
      expect(api.orders, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('terms that cannot load offer Try again, never a bare tick', (
      tester,
    ) async {
      final api = _FakeApi(
        registration: _registration(
          payment: _limits(payable: 1500000, min: 100000),
        ),
        termsFailure: const TimeoutFailure(),
      );
      await _open(tester, api);
      await _scrollTo(tester, find.text('Try again'));
      expect(find.text('Pay'), findsNothing);

      api.termsFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(api.termsReads, 2);
      await _scrollTo(tester, find.text('Server terms, version 1.'));
      expect(find.text('Pay'), findsOneWidget);
    });

    testWidgets('nothing payable: no amount field, no terms read, no Pay', (
      tester,
    ) async {
      final api = await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 0, min: 100000, discount: 1500000),
          ),
        ),
      );
      await _scrollTo(tester, find.text('No amount is due.'));

      expect(_amountField, findsNothing);
      expect(find.text('Pay'), findsNothing);
      expect(api.termsReads, 0);
    });

    testWidgets('a payable amount below the server\'s minimum is not offered', (
      tester,
    ) async {
      final api = await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 50000, min: 100000, discount: 1450000),
          ),
        ),
      );
      await _scrollTo(
        tester,
        find.text('This amount cannot be paid in the app. Ask your centre.'),
      );

      // The server refuses every amount then (below min_paise or above
      // payable_paise), so no "Minimum ₹1000, up to ₹500." is shown.
      expect(_amountField, findsNothing);
      expect(find.text('Pay'), findsNothing);
      expect(api.termsReads, 0);
    });

    testWidgets('an admission (joining_payment null) points to Fees', (
      tester,
    ) async {
      final api = await _open(
        tester,
        _FakeApi(registration: _registration(status: 'admitted')),
      );
      await _scrollTo(tester, find.text('Open Fees'));

      expect(
        find.text('Your fees are now on the Fees screen.'),
        findsOneWidget,
      );
      expect(find.text('Pay'), findsNothing);
      expect(api.termsReads, 0);
    });

    testWidgets('a submitted registration linked to an admission points to '
        'Fees', (tester) async {
      // "I have already paid" links the account to an admission while the
      // registration still reads 'submitted'; the server then sends no
      // joining_payment.
      final api = await _open(
        tester,
        _FakeApi(registration: _registration(status: 'submitted')),
      );
      await _scrollTo(tester, find.text('Open Fees'));

      expect(
        find.text('Your fees are now on the Fees screen.'),
        findsOneWidget,
      );
      expect(_amountField, findsNothing);
      expect(find.text('Pay'), findsNothing);
      expect(api.termsReads, 0);
    });

    testWidgets('a second tap while the order is in flight sends nothing', (
      tester,
    ) async {
      final gate = Completer<void>();
      final api = await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1500000, min: 100000),
          ),
        )..orderGate = gate,
      );
      await _scrollTo(tester, find.text('Pay'));
      await tester.tap(find.byType(CheckboxListTile).last);
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Pay'));
      final pay = find.widgetWithText(FilledButton, 'Pay');

      await tester.tap(pay);
      await tester.pump();
      expect(api.orders, hasLength(1));
      expect(tester.widget<FilledButton>(pay).onPressed, isNull);
      await tester.tap(pay, warnIfMissed: false);
      await tester.pump();
      expect(api.orders, hasLength(1));

      gate.complete();
      await tester.pumpAndSettle();
      expect(api.orders, hasLength(1));
      expect(
        find.text('Payment is not live yet. Your centre will confirm it.'),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(pay).onPressed, isNotNull);
    });

    testWidgets('the payment part in the dark theme', (tester) async {
      await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1350000, min: 100000, discount: 100000),
          ),
        ),
        theme: StudentTheme.dark(),
      );
      await _scrollTo(tester, find.text('Pay'));

      expect(
        Theme.of(tester.element(find.text('Pay'))).brightness,
        Brightness.dark,
      );
      expect(find.text('Referral discount: ₹1000'), findsOneWidget);
      expect(find.text('Server terms, version 1.'), findsOneWidget);
      await _scrollTo(tester, _amountField, delta: -200);
      expect(find.text('Minimum ₹1000, up to ₹13500.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the payment part fits a small phone at three times text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1234550, min: 100000, discount: 100000),
          ),
          terms: _terms(
            1,
            'Every payment is part of the course fee and is non-refundable '
            'and non-transferable in every case.',
          ),
        ),
      );
      await _scrollTo(tester, find.text('Pay'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('and in Hindi at three times text', (tester) async {
      await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1234550, min: 100000, discount: 100000),
          ),
          terms: {
            'version': 1,
            'language': 'hi',
            'text':
                'हर भुगतान कोर्स फ़ीस का हिस्सा है और किसी भी स्थिति में न '
                'वापस होगा, न ट्रांसफ़र होगा।',
          },
        ),
        locale: hindi,
      );
      // The referral row at the top of this screen does not fit at three
      // times Hindi text today (a template-pass item, not the payment part),
      // so the text grows only once the payment part is on screen.
      await _scrollTo(tester, find.text('भुगतान'));
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('भुगतान'));

      expect(tester.takeException(), isNull);
      // The amount's helper sits above Pay.
      await _scrollTo(
        tester,
        find.text('कम से कम ₹1000, अधिकतम ₹12345.50।'),
        delta: -200,
      );
      expect(tester.takeException(), isNull);
      // Nothing in the payment part is English: the total, the discount, the
      // amount and its limits, the server's Hindi terms and Pay.
      expect(englishOnScreen(tester), isEmpty);
    });
  });

  group('one fade button, on the main action (rvm-ds@1, #102)', () {
    Finder fadeWith(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byType(StudentFadeButton),
    );

    testWidgets('the form: Save and continue', (tester) async {
      await _open(tester, _FakeApi());
      await _scrollTo(tester, find.text('Save and continue'));

      expect(fadeWith('Save and continue'), findsOneWidget);
      expect(find.byType(StudentFadeButton), findsOneWidget);
      expect(fadeWith('Apply'), findsNothing);
    });

    testWidgets('Save and continue shows the spinner while the save runs '
        'and takes no second tap', (tester) async {
      final gate = Completer<void>();
      final api = await _open(tester, _FakeApi()..saveGate = gate);
      await tester.tap(find.text('AutoCAD'));
      await tester.pumpAndSettle();
      final email = find.widgetWithText(TextField, 'Email');
      await _scrollTo(tester, email);
      await tester.enterText(email, 'student@example.com');
      await _scrollTo(tester, find.text('Save and continue'));
      final save = fadeWith('Save and continue');
      Finder inSave(Type type) =>
          find.descendant(of: save, matching: find.byType(type));

      expect(inSave(CircularProgressIndicator), findsNothing);
      await tester.tap(save);
      await tester.pump();
      expect(api.saves, hasLength(1));
      // The fade stays, a spinner takes the label's place, and the
      // button takes no taps.
      expect(inSave(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget<FilledButton>(inSave(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(save, warnIfMissed: false);
      await tester.pump();
      expect(api.saves, hasLength(1));

      gate.complete();
      await tester.pumpAndSettle();
      expect(api.saves, hasLength(1));
      expect(find.text('Saved.'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    // rvm-ds@1's Join gives the fade only to Save and continue (C12) and
    // draws Pay (C22), Submit (C20) and Accept terms (C16) as dark pills.
    testWidgets('a submitted registration: no fade; Pay is the dark pill', (
      tester,
    ) async {
      await _open(
        tester,
        _FakeApi(
          registration: _registration(
            payment: _limits(payable: 1500000, min: 100000),
          ),
        ),
      );
      expect(find.text('Save and continue'), findsNothing);
      await _scrollTo(tester, find.text('Submit'));
      expect(fadeWith('Submit'), findsNothing);
      expect(fadeWith('Accept terms'), findsNothing);

      await _scrollTo(tester, find.text('Pay'));
      await tester.tap(find.byType(CheckboxListTile).last);
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Pay'));
      expect(fadeWith('Pay'), findsNothing);
      expect(find.byType(StudentFadeButton), findsNothing);
      final pay = find.widgetWithText(FilledButton, 'Pay');
      expect(tester.widget<FilledButton>(pay).onPressed, isNotNull);
      final fill =
          find
                  .descendant(of: pay, matching: find.byType(DecoratedBox))
                  .evaluate()
                  .map((e) => e.widget as DecoratedBox)
                  .firstWhere(
                    (box) => box.position == DecorationPosition.background,
                  )
                  .decoration
              as ShapeDecoration;
      expect(fill.color, StudentPalette.light.secondary);
      expect(fill.gradient, isNull);
    });
  });
}
