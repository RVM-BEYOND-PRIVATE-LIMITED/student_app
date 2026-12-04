import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _feesPath = '/v1/me/fees';
const _ordersPath = '/v1/me/payment-orders';

Map<String, dynamic> _fees({Object? followUps, int due = 1000000}) => {
  'total_paise': 1500000,
  'paid_paise': 1500000 - due,
  'due_paise': due,
  'plan': [
    {
      'due_date': '2026-11-05',
      'amount_paise': 500000,
      'balance_due_paise': 0,
      'status': 'paid',
    },
    {
      'due_date': '2026-12-05',
      'amount_paise': 500000,
      'balance_due_paise': due > 0 ? 500000 : 0,
      'status': due > 0 ? 'due' : 'paid',
    },
    {
      'due_date': '2027-01-05',
      'amount_paise': 500000,
      'balance_due_paise': due > 0 ? 500000 : 0,
      'status': due > 0 ? 'upcoming' : 'paid',
    },
  ],
  'follow_ups': ?followUps,
};

Map<String, dynamic> _followUps(int count) => {
  'count': count,
  'answered': 2,
  'last_date': '2026-12-01',
  'items': [
    {'date': '2026-12-01', 'channel': 'call', 'outcome': 'answered'},
    {'date': '2026-11-28', 'channel': 'whatsapp', 'outcome': 'not_answered'},
    {'date': '2026-11-20', 'channel': 'visit', 'outcome': 'called'},
    for (var day = 19; day > 19 - (count - 3); day--)
      {
        'date': '2026-11-${day.toString().padLeft(2, '0')}',
        'channel': 'message',
        'outcome': 'called',
      },
  ],
};

ModuleApi _api(Map<String, dynamic> fees) {
  final api = ModuleApi({
    _feesPath: ModuleReply.ok(fees),
    '/v1/me/receipts': const ModuleReply.ok({'receipts': <Object>[]}),
    StudentApi.paymentTermsPath: const ModuleReply.ok({
      'version': 4,
      'language': 'en',
      'text': 'Server terms, version 4.',
    }),
  });
  api.writeReplies[_ordersPath] = const ModuleReply.ok({
    'id': '6a7b8c9d-0e1f-4a2b-9c3d-5e6f7a8b9c0d',
    'purpose': 'balance',
    'amount_paise': 250000,
    'mode': 'dry_run',
    'status': 'created',
    'checkout': null,
  });
  return api;
}

final _another = find.byKey(const ValueKey('fees-pay-another'));

Future<void> _openAnother(WidgetTester tester) async {
  await tester.ensureVisible(_another);
  await tester.pumpAndSettle();
  await tester.tap(_another);
  await tester.pumpAndSettle();
}

FilledButton _confirm(WidgetTester tester) => tester.widget<FilledButton>(
  find.descendant(
    of: find.byType(ModuleDialog),
    matching: find.byType(FilledButton),
  ),
);

/// KP, 4 Dec 2026: the fees page shows RVM's follow-ups on the fees, and
/// a student can pay any amount from ₹1 up to all that is due, as on the
/// web (#116).
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the follow-ups: how many, answered and the last date, then '
      'each with its date, how RVM reached out and the outcome', (
    tester,
  ) async {
    await openModule(
      tester,
      const FeesScreen(),
      _api(_fees(followUps: _followUps(3))),
    );
    final summary = find.byKey(const ValueKey('fees-follow-ups-summary'));
    await tester.scrollUntilVisible(summary, 200);
    expect(find.text('Follow-ups from RVM'), findsOneWidget);
    expect(
      find.descendant(
        of: summary,
        matching: find.text('3 follow-ups · 2 answered · last on 01/12/2026'),
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('20/11/2026'), 200);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('At the centre'), findsOneWidget);
    expect(pillTone(tester, 'Answered'), StudentPillTone.good);
    expect(pillTone(tester, 'Not answered'), StudentPillTone.bad);
    expect(pillTone(tester, 'Reached out'), StudentPillTone.neutral);
    // Before Receipts.
    expect(
      topOf(tester, find.text('Follow-ups from RVM')),
      lessThan(topOf(tester, find.text('Receipts'))),
    );
  });

  testWidgets('more than five: the first five, and Show all for the rest', (
    tester,
  ) async {
    await openModule(
      tester,
      const FeesScreen(),
      _api(_fees(followUps: _followUps(7))),
    );
    final all = find.byKey(const ValueKey('fees-follow-ups-all'));
    await tester.scrollUntilVisible(all, 200);
    expect(find.text('Show all 7'), findsOneWidget);
    expect(find.text('Reached out'), findsNWidgets(3));
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(all, findsNothing);
    expect(find.text('Reached out'), findsNWidgets(5));
  });

  testWidgets('no follow-ups: no part', (tester) async {
    await openModule(
      tester,
      const FeesScreen(),
      _api(_fees(followUps: {'count': 0, 'answered': 0, 'items': <Object>[]})),
    );
    expect(find.text('Follow-ups from RVM'), findsNothing);
  });

  testWidgets('a server before migration 196: no part', (tester) async {
    await openModule(tester, const FeesScreen(), _api(_fees()));
    expect(find.text('Follow-ups from RVM'), findsNothing);
    expect(find.text('Receipts'), findsOneWidget);
  });

  testWidgets('Pay another amount: whole rupees from ₹1 to all that is due, '
      'then the terms, then one order for that amount', (tester) async {
    final api = await openModule(tester, const FeesScreen(), _api(_fees()));
    await _openAnother(tester);
    expect(find.text('Amount in rupees, ₹1 to ₹10,000'), findsOneWidget);
    expect(_confirm(tester).onPressed, isNull);

    final field = find.byKey(const ValueKey('fees-another-amount'));
    await tester.enterText(field, '0');
    await tester.pumpAndSettle();
    expect(find.text('Enter a whole amount from ₹1 to ₹10,000.'), findsOneWidget);
    expect(_confirm(tester).onPressed, isNull);
    await tester.enterText(field, '10001');
    await tester.pumpAndSettle();
    expect(_confirm(tester).onPressed, isNull);

    await tester.enterText(field, '2500');
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a whole amount'), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    // Then the terms, ticked, as for an instalment.
    expect(find.text('Server terms, version 4.'), findsOneWidget);
    await tester.tap(find.byType(StudentCheckRow));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_ordersPath), [
      {
        'purpose': 'balance',
        'amount_paise': 250000,
        'accept_non_refundable': true,
        'text_version': 4,
      },
    ]);
  });

  testWidgets('the dialog closes only with Cancel, and Cancel sends nothing', (
    tester,
  ) async {
    final api = await openModule(tester, const FeesScreen(), _api(_fees()));
    await _openAnother(tester);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('fees-another-amount')),
      '500',
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsNothing);
    expect(api.bodiesTo(_ordersPath), isEmpty);
  });

  testWidgets('a later instalment can still be paid early with its date', (
    tester,
  ) async {
    final api = await openModule(tester, const FeesScreen(), _api(_fees()));
    final pay = find.widgetWithText(FilledButton, 'Pay');
    expect(pay, findsNWidgets(2));
    await tester.ensureVisible(pay.last);
    await tester.pumpAndSettle();
    await tester.tap(pay.last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(StudentCheckRow));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_ordersPath), [
      {
        'purpose': 'instalment',
        'due_date': '2027-01-05',
        'accept_non_refundable': true,
        'text_version': 4,
      },
    ]);
  });

  testWidgets('fully paid: no Pay another amount', (tester) async {
    await openModule(tester, const FeesScreen(), _api(_fees(due: 0)));
    expect(_another, findsNothing);
    expect(find.byType(StudentListRow), findsWidgets);
  });

  for (final look in PageLook.values) {
    testWidgets('fits with follow-ups: ${look.label}', (tester) async {
      await openModule(
        tester,
        const FeesScreen(),
        _api(_fees(followUps: _followUps(7))),
        look: look,
      );
      await expectPageFits(tester, look);
    });
  }
}
