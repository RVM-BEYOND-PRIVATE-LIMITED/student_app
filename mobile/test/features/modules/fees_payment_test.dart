import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/widgets/student_form.dart';

import '../../support/screen.dart';

/// Fees (student_app #102): the instalment's tick shows the server's payment
/// terms and the order sends their version, not a hard-coded 1.
class _FakeApi extends StudentApi {
  _FakeApi({
    Map<String, dynamic>? terms,
    this.termsFailure,
    List<Failure>? orderFailures,
  }) : terms = terms ?? _terms(4, 'Server terms, version 4.'),
       orderFailures = orderFailures ?? [],
       super(Dio());

  Map<String, dynamic> terms;
  Failure? termsFailure;
  final List<Failure> orderFailures;
  final orders = <Map<String, dynamic>>[];
  int termsReads = 0;

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async {
    switch (path) {
      case '/v1/me/fees':
        return (
          <String, dynamic>{
            'total_paise': 1500000,
            'paid_paise': 500000,
            'due_paise': 1000000,
            'plan': [
              {
                'due_date': '2026-12-05',
                'amount_paise': 500000,
                'balance_due_paise': 500000,
                'status': 'due',
              },
            ],
          },
          null,
        );
      case '/v1/me/receipts':
        return (<String, dynamic>{'receipts': <Object>[]}, null);
      case StudentApi.paymentTermsPath:
        termsReads++;
        final failure = termsFailure;
        return failure == null ? (terms, null) : (null, failure);
    }
    return (null, const NotFoundFailure());
  }

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryPostJson(
    String path, [
    Object? body,
  ]) async {
    if (path != '/v1/me/payment-orders') {
      return (null, const NotFoundFailure());
    }
    orders.add(Map<String, dynamic>.from(body! as Map));
    if (orderFailures.isNotEmpty) return (null, orderFailures.removeAt(0));
    return (
      <String, dynamic>{
        'id': '6a7b8c9d-0e1f-4a2b-9c3d-5e6f7a8b9c0d',
        'purpose': 'instalment',
        'amount_paise': 500000,
        'mode': 'dry_run',
        'status': 'created',
        'checkout': null,
      },
      null,
    );
  }
}

Map<String, dynamic> _terms(int version, String text, {String lang = 'en'}) => {
  'version': version,
  'language': lang,
  'text': text,
};

Future<_FakeApi> _open(
  WidgetTester tester,
  _FakeApi api, {
  Locale locale = english,
}) async {
  useSurface(tester, smallPhone);
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(api);
  await tester.pumpWidget(localized(const FeesScreen(), locale: locale));
  await tester.pumpAndSettle();
  return api;
}

/// Taps the plan row's Pay, ticks the line in the dialog and continues.
Future<void> _payAndAccept(
  WidgetTester tester, {
  String pay = 'Pay',
  String go = 'Continue',
}) async {
  await tester.ensureVisible(find.text(pay).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(pay).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(StudentCheckRow));
  await tester.pumpAndSettle();
  await tester.tap(find.text(go));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the dialog shows the server\'s terms and sends its version', (
    tester,
  ) async {
    final api = await _open(tester, _FakeApi());

    await tester.ensureVisible(find.text('Pay').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay').first);
    await tester.pumpAndSettle();
    expect(api.termsReads, 1);
    expect(find.text('Server terms, version 4.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ModuleDialog),
        matching: find.textContaining('non-refundable and non-transferable'),
      ),
      findsNothing,
    );

    await tester.tap(find.byType(StudentCheckRow));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final order = api.orders.single;
    expect(order['purpose'], 'instalment');
    expect(order['due_date'], '2026-12-05');
    expect(order['accept_non_refundable'], isTrue);
    expect(order['text_version'], 4);
  });

  testWidgets('payments closed (MODULE_OFF) is said calmly, no dialog', (
    tester,
  ) async {
    final api = await _open(
      tester,
      _FakeApi(
        termsFailure: const ServerFailure.status(
          503,
          code: 'MODULE_OFF',
          message: 'Payments are not open yet.',
        ),
      ),
    );

    await tester.ensureVisible(find.text('Pay').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay').first);
    await tester.pumpAndSettle();

    expect(
      find.text('Payments are not open yet. Your centre will confirm it.'),
      findsOneWidget,
    );
    expect(find.byType(ModuleDialog), findsNothing);
    expect(api.orders, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('terms that cannot load stop the payment with the cause', (
    tester,
  ) async {
    final api = await _open(
      tester,
      _FakeApi(termsFailure: const NoConnectionFailure()),
    );

    await tester.ensureVisible(find.text('Pay').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay').first);
    await tester.pumpAndSettle();

    expect(find.byType(ModuleDialog), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(api.orders, isEmpty);
  });

  testWidgets('ACCEPTANCE_REQUIRED: the app\'s line, then the new terms', (
    tester,
  ) async {
    final api = await _open(
      tester,
      _FakeApi(
        orderFailures: [
          const BadResponseFailure(
            'Server text: new terms.',
            statusCode: 409,
            code: 'ACCEPTANCE_REQUIRED',
          ),
        ],
      ),
    );

    await _payAndAccept(tester);
    // The app's own line, never the server's message.
    expect(
      find.text('Read and accept the current payment terms first.'),
      findsOneWidget,
    );
    expect(find.text('Server text: new terms.'), findsNothing);

    // The terms changed on the server; the next Pay reads them again.
    api.terms = _terms(5, 'New terms, version 5.');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pay').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay').first);
    await tester.pumpAndSettle();
    expect(api.termsReads, 2);
    expect(find.text('New terms, version 5.'), findsOneWidget);
    await tester.tap(find.byType(StudentCheckRow));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(api.orders.map((o) => o['text_version']), [4, 5]);
  });

  testWidgets('long Hindi terms fit the dialog at three times text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final api = await _open(
      tester,
      _FakeApi(
        terms: _terms(
          2,
          List.filled(
            8,
            'हर भुगतान कोर्स फ़ीस का हिस्सा है और किसी भी स्थिति में न '
            'वापस होगा, न ट्रांसफ़र होगा।',
          ).join(' '),
          lang: 'hi',
        ),
      ),
      locale: hindi,
    );
    expect(tester.takeException(), isNull);

    // The screen itself is at three times text too: Pay is in the plan's
    // row, under its words.
    await tester.ensureVisible(find.text('भुगतान'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('भुगतान'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The whole dialog scrolls: the long terms with the tick at the row's
    // end, then the two answers under them.
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('आगे बढ़ें'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('आगे बढ़ें'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(api.orders.single['text_version'], 2);
  });
}
