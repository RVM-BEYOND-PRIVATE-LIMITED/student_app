import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _feesPath = '/v1/me/fees';
const _receiptsPath = '/v1/me/receipts';

Map<String, dynamic> _fees({
  bool hold = false,
  bool pending = false,
  bool withPlan = true,
}) => {
  'total_paise': 3000000,
  'paid_paise': 1000000,
  'due_paise': 2000000,
  'next_due_date': '2026-12-01',
  'plan': withPlan
      ? [
          {
            'due_date': '2026-11-01',
            'amount_paise': 1000000,
            'balance_due_paise': 0,
            'status': 'paid',
          },
          {
            'due_date': '2026-11-15',
            'amount_paise': 1000000,
            'balance_due_paise': 1000000,
            'status': 'overdue',
          },
          {
            'due_date': '2026-12-01',
            'amount_paise': 1000000,
            'balance_due_paise': 500000,
            'status': 'pending',
          },
        ]
      : <Object>[],
  'plan_pending': pending,
  'fee_hold': {'on_hold': hold, 'since': hold ? '2026-11-15' : null},
};

const _receipts = {
  'receipts': [
    {
      'id': 'r1',
      'receipt_number': 'RVM/FBD/2026/00123',
      'payment_date': '2026-11-01',
      'amount_paise': 1000000,
      'method': 'upi',
      'from_app': true,
    },
    {
      'id': 'r2',
      'receipt_number': 'RVM/FBD/2026/00098',
      'payment_date': '2026-10-01',
      'amount_paise': 500000,
      'method': null,
      'from_app': false,
    },
  ],
};

ModuleApi _api({ModuleReply? fees, ModuleReply? receipts}) => ModuleApi({
  _feesPath: fees ?? ModuleReply.ok(_fees(hold: true)),
  _receiptsPath: receipts ?? const ModuleReply.ok(_receipts),
});

/// student_app #102, Fees' rvm-ds@1 template pass: the course fee and what
/// is paid and due in a card (a fee hold as the crimson pill), the plan as
/// rows (the due date, the amount still due, the state as its pill, Pay as
/// the dark pill), then the receipts as rows with the tonal share button,
/// which load, fail and come back on their own.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the course fee, what is paid and due, the plan, then the '
      'receipts, in that order', (tester) async {
    await openModule(tester, const FeesScreen(), _api());

    expect(
      topOf(tester, find.text('₹30000')),
      lessThan(topOf(tester, find.text('Course fee'))),
    );
    expect(
      topOf(tester, find.text('Course fee')),
      lessThan(topOf(tester, find.text('₹10000'))),
    );
    expect(
      topOf(tester, find.text('₹20000')),
      lessThan(topOf(tester, find.text('Plan'))),
    );
    expect(
      topOf(tester, find.text('Plan')),
      lessThan(topOf(tester, find.text('01/11/2026'))),
    );
    await tester.scrollUntilVisible(find.text('RVM/FBD/2026/00123'), 200);
    expect(
      topOf(tester, find.text('15/11/2026')),
      lessThan(topOf(tester, find.text('Receipts'))),
    );
    expect(
      topOf(tester, find.text('Receipts')),
      lessThan(topOf(tester, find.text('RVM/FBD/2026/00123'))),
    );
  });

  testWidgets('the plan: each due date as every other date, what is still '
      'due, the state as its pill and Pay where something is due', (
    tester,
  ) async {
    await openModule(tester, const FeesScreen(), _api());

    // dd/mm/yyyy, as the summary's next due date; not the raw yyyy-mm-dd.
    expect(find.text('2026-11-15'), findsNothing);
    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .take(3)
        .toList();
    expect(rows.map((row) => row.title), [
      '01/11/2026',
      '15/11/2026',
      '01/12/2026',
    ]);
    expect(rows.map((row) => row.lines), [
      ['Due: ₹0'],
      ['Due: ₹10000'],
      ['Due: ₹5000'],
    ]);
    // Good news on the yellow tint, bad news in crimson, the rest neutral.
    expect(pillTone(tester, 'Paid'), StudentPillTone.good);
    expect(pillTone(tester, 'Overdue'), StudentPillTone.bad);
    expect(pillTone(tester, 'Pending'), StudentPillTone.neutral);
    expect(rows.first.end, isNull);
    expect(rows[1].end, isA<FilledButton>());
    expect(rows[2].end, isA<FilledButton>());
  });

  testWidgets('a fee hold is the crimson pill; none shows without one, and '
      'a plan being set says so', (tester) async {
    await openModule(tester, const FeesScreen(), _api());
    expect(pillTone(tester, 'Fees are on hold.'), StudentPillTone.bad);

    await openModule(
      tester,
      const FeesScreen(),
      _api(fees: ModuleReply.ok(_fees(pending: true, withPlan: false))),
    );
    expect(find.text('Fees are on hold.'), findsNothing);
    expect(find.text('Your centre is setting your fee plan.'), findsOneWidget);
  });

  testWidgets('at three times text each amount goes under its name; on a '
      'phone at normal size it sits at the row\'s end', (tester) async {
    await openModule(tester, const FeesScreen(), _api());
    final label = find.text('Paid').first;
    expect(
      tester.getRect(find.text('₹10000')).center.dy,
      closeTo(tester.getRect(label).center.dy, 2),
    );

    await openModule(
      tester,
      const FeesScreen(),
      _api(),
      look: PageLook.englishLarge,
    );
    expect(
      tester.getRect(find.text('₹10000')).top,
      greaterThanOrEqualTo(tester.getRect(find.text('Paid').first).bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a receipt shares from the tonal icon button', (tester) async {
    await openModule(tester, const FeesScreen(), _api());
    await tester.scrollUntilVisible(find.text('RVM/FBD/2026/00098'), 200);
    final share = find.byTooltip('Share PDF');
    expect(share, findsNWidgets(2));
    // The button's own Material, the nearest one around its icon.
    final fill = tester
        .widgetList<Material>(
          find.ancestor(
            of: find.descendant(
              of: share.first,
              matching: find.byIcon(Icons.ios_share_rounded),
            ),
            matching: find.byType(Material),
          ),
        )
        .first
        .color;
    expect(fill, StudentPalette.light.surface2);
    expect(find.text('01/11/2026 · ₹10000'), findsOneWidget);
  });

  testWidgets('the receipts load on their own: a grey block, then the rows', (
    tester,
  ) async {
    final hold = Completer<void>();
    await openModule(
      tester,
      const FeesScreen(),
      _api(receipts: ModuleReply.ok(_receipts, hold: hold)),
      // The grey block shimmers until the receipts come.
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.scrollUntilVisible(find.text('Receipts'), 200);
    // The fees are in; only the receipts' block is grey.
    expect(find.text('₹30000'), findsOneWidget);
    expect(find.byType(ShimmerBox), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('No receipts yet.'), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ShimmerBox), findsNothing);
    expect(find.text('RVM/FBD/2026/00123'), findsOneWidget);
  });

  testWidgets('receipts that cannot load say why; Try again reads them '
      'again; none says so', (tester) async {
    final api = await openModule(
      tester,
      const FeesScreen(),
      _api(receipts: const ModuleReply.refused(NoConnectionFailure())),
    );
    await tester.scrollUntilVisible(find.byType(StudentSectionError), 200);
    expect(find.byType(StudentSectionError), findsOneWidget);
    // The fees themselves stay.
    expect(find.text('Receipts'), findsOneWidget);

    api.replies[_receiptsPath] = const ModuleReply.ok({'receipts': <Object>[]});
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_receiptsPath), 2);
    expect(api.readsOf(_feesPath), 1);
    expect(find.byType(StudentSectionError), findsNothing);
    expect(
      find.descendant(
        of: find.byType(StudentSectionEmpty),
        matching: find.text('No receipts yet.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('grey blocks while the fees load, never a spinner', (
    tester,
  ) async {
    final hold = Completer<void>();
    await openModule(
      tester,
      const FeesScreen(),
      _api(fees: ModuleReply.ok(_fees(), hold: hold)),
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonList), findsNothing);
    expect(find.text('₹30000'), findsOneWidget);
  });

  for (final reduceMotion in [false, true]) {
    testWidgets(
      reduceMotion
          ? 'with less motion the fees replace the grey blocks at once'
          : 'the fees fade in over the grey blocks (200 ms)',
      (tester) async {
        if (reduceMotion) {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
        }
        final hold = Completer<void>();
        await openModule(
          tester,
          const FeesScreen(),
          _api(fees: ModuleReply.ok(_fees(), hold: hold)),
          settle: false,
        );
        hold.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        // Half way through the fade both are drawn; with less motion only
        // the fees are.
        expect(
          find.byType(SkeletonList),
          reduceMotion ? findsNothing : findsOneWidget,
        );
        expect(find.text('₹30000'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byType(SkeletonList), findsNothing);
      },
    );
  }

  testWidgets('a pull that starts on the blank space under a short page reads '
      'the fees and the receipts again', (tester) async {
    final api = await openModule(
      tester,
      const FeesScreen(),
      _api(
        fees: ModuleReply.ok(_fees(withPlan: false)),
        receipts: const ModuleReply.ok({'receipts': <Object>[]}),
      ),
    );
    await pullFromUnder(tester, find.byType(StudentSectionEmpty));
    expect(api.readsOf(_feesPath), 2);
    expect(api.readsOf(_receiptsPath), 2);
  });

  testWidgets('not linked yet (404): the empty state; Try again reads again', (
    tester,
  ) async {
    final api = await openModule(
      tester,
      const FeesScreen(),
      _api(fees: const ModuleReply.refused(NotFoundFailure())),
    );
    expect(find.byType(StudentEmptyState), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_feesPath), 2);
  });

  testWidgets('a refusal: the error state; Try again reads the fees again', (
    tester,
  ) async {
    final api = await openModule(
      tester,
      const FeesScreen(),
      _api(fees: const ModuleReply.refused(NoConnectionFailure())),
    );
    expect(find.byType(StudentErrorState), findsOneWidget);
    api.replies[_feesPath] = ModuleReply.ok(_fees());
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_feesPath), 2);
    expect(find.text('₹30000'), findsOneWidget);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(tester, const FeesScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });
  }
}
