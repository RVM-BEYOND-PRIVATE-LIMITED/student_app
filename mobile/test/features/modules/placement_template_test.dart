import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/security/secure_window.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/features/modules/other_modules_screens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';
import 'package:rvm_student/widgets/student_list.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';
import 'module_harness.dart';

const _referral = '/v1/me/referral';
const _payout = '/v1/me/payout-account';
const _proofs = '/v1/me/placement-proofs';

const _referralBody = {
  'code': 'RVM-RAVI-2026',
  'link': 'https://rvmcad.org/r/RVM-RAVI-2026',
  'referrals': {'joined': 2, 'rewarded': 1},
};

const _account = {
  'account': {
    'kind': 'upi',
    'holder_name': 'Ravi Kumar',
    'last4': '4321',
    'status': 'approved',
  },
};

const _proofList = {
  'proofs': [
    {
      'id': 'p1',
      'company_name': 'Precision Tools',
      'role': 'CNC operator',
      'status': 'approved',
      'reason': null,
      'reward': {'amount_paise': 100000, 'status': 'paid'},
    },
    {
      'id': 'p2',
      'company_name': 'Shakti Gears',
      'role': 'VMC setter',
      'status': 'rejected',
      'reason': 'The letter is not readable.',
      'reward': null,
    },
  ],
};

ModuleApi _api({
  ModuleReply? referral,
  ModuleReply? payout,
  ModuleReply? proofs,
}) => ModuleApi({
  _referral: referral ?? const ModuleReply.ok(_referralBody),
  _payout: payout ?? const ModuleReply.ok(_account),
  _proofs: proofs ?? const ModuleReply.ok(_proofList),
});

/// student_app #102, Placement and referral's rvm-ds@1 template pass: the
/// referral code as the h2 with Copy link and Share as text buttons, the
/// payout account as a row with Change at its end, the proofs as rows with
/// their state pills, and Proof as the screen's one fade held under the
/// page with the page's 20 px sides (Q-S18). Each part loads and fails on
/// its own; the dialogs have their fields' labels above.
void main() {
  setUpAll(loadBundledFonts);
  const channel = MethodChannel(SecureWindow.channelName);
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('the referral, the payout account and the proofs in order; '
      'Proof is the one fade under the page', (tester) async {
    await openModule(tester, const PlacementScreen(), _api());

    final code = find.text('RVM-RAVI-2026');
    expect(code, findsOneWidget);
    expect(tester.widget<Text>(code).style?.fontSize, 22);
    expect(find.text('Joined: 2 · Rewarded: 1'), findsOneWidget);
    for (final label in ['Copy link', 'Share']) {
      expect(
        find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<TextButton>(),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .toList();
    expect(rows.map((row) => row.title), [
      'UPI · Ravi Kumar · ••••4321',
      'Precision Tools · CNC operator',
      'Shakti Gears · VMC setter',
    ]);
    expect(rows.first.end, isA<TextButton>());
    expect(find.text('Change'), findsOneWidget);
    expect(rows[1].lines, ['Reward: ₹1000 · Paid']);
    expect(rows[2].lines, ['The letter is not readable.']);
    expect(pillTone(tester, 'Rejected'), StudentPillTone.bad);
    expect(
      topOf(tester, code),
      lessThan(topOf(tester, find.text('Payout account'))),
    );
    expect(
      topOf(tester, find.text('Payout account')),
      lessThan(topOf(tester, find.text('My proofs'))),
    );
    expect(
      topOf(tester, find.text('My proofs')),
      lessThan(
        topOf(tester, find.text('The marketing-use consent is in Profile.')),
      ),
    );

    // Proof, the one fade, held under the page with its 20 px sides.
    final action = find.byType(StudentBottomAction);
    expect(action, findsOneWidget);
    final fade = find.descendant(
      of: action,
      matching: find.byType(StudentFadeButton),
    );
    expect(fade, findsOneWidget);
    expect(find.byType(StudentFadeButton), findsOneWidget);
    expect(tester.getRect(fade).left, StudentPageBody.side);
    expect(tester.getRect(fade).right, 360 - StudentPageBody.side);
  });

  testWidgets('no account yet: the row says so, with Add', (tester) async {
    await openModule(
      tester,
      const PlacementScreen(),
      _api(payout: const ModuleReply.ok({'account': null})),
    );
    expect(find.text('No account yet.'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
  });

  testWidgets('grey blocks while the gate is read, never a spinner', (
    tester,
  ) async {
    final hold = Completer<void>();
    await openModule(
      tester,
      const PlacementScreen(),
      _api(referral: ModuleReply.ok(_referralBody, hold: hold)),
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(StudentFadeButton), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('RVM-RAVI-2026'), findsOneWidget);
  });

  testWidgets('a part that cannot be read says why with its own Try again, '
      'which reads that part again; the others stay', (tester) async {
    final api = await openModule(
      tester,
      const PlacementScreen(),
      _api(payout: const ModuleReply.refused(NoConnectionFailure())),
    );
    expect(find.byType(StudentSectionError), findsOneWidget);
    expect(find.text('No account yet.'), findsNothing);
    expect(find.text('Precision Tools · CNC operator'), findsOneWidget);

    api.replies[_payout] = const ModuleReply.ok(_account);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_payout), 2);
    expect(api.readsOf(_referral), 1);
    expect(find.text('UPI · Ravi Kumar · ••••4321'), findsOneWidget);
  });

  testWidgets('switched off: the empty state, Check again as the outline '
      'pill, which reads the gate again; no Proof', (tester) async {
    final api = await openModule(
      tester,
      const PlacementScreen(),
      _api(
        referral: const ModuleReply.refused(
          ServerFailure.status(503, code: 'MODULE_OFF'),
        ),
      ),
    );
    expect(find.byType(StudentEmptyState), findsOneWidget);
    expect(find.byType(StudentFadeButton), findsNothing);
    final again = find.ancestor(
      of: find.text('Check again'),
      matching: find.bySubtype<OutlinedButton>(),
    );
    expect(again, findsOneWidget);
    await tester.tap(again);
    await tester.pumpAndSettle();
    expect(api.readsOf(_referral), 2);
  });

  testWidgets('the payout form: UPI or Bank, then the fields with their '
      'labels above; Cancel saves nothing', (tester) async {
    final api = await openModule(tester, const PlacementScreen(), _api());
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsOneWidget);
    expect(find.text('Where rewards go'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('UPI ID'),
        matching: find.byType(StudentField),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Bank'));
    await tester.pumpAndSettle();
    for (final label in ['Account number', 'IFSC']) {
      expect(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(StudentField),
        ),
        findsOneWidget,
      );
    }
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_payout), isEmpty);
  });

  testWidgets('the proof form: its fields with their labels above and the '
      'letter as the outline pill', (tester) async {
    await openModule(tester, const PlacementScreen(), _api());
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();
    expect(find.text('Send placement proof'), findsOneWidget);
    for (final label in [
      'Company',
      'Role',
      'Monthly salary (₹)',
      'Joining date',
    ]) {
      expect(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(StudentField),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    expect(
      find.ancestor(
        of: find.text('Choose letter'),
        matching: find.bySubtype<OutlinedButton>(),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsNothing);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(tester, const PlacementScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });
  }

  testWidgets('both forms at 3x in Hindi with the keyboard up: the whole '
      'form scrolls, nothing overflows or splits a word', (tester) async {
    await openModule(
      tester,
      const PlacementScreen(),
      _api(),
      look: PageLook.hindiLarge,
    );
    tester.view.viewInsets = const FakeViewPadding(
      bottom: PageLook.keyboardHeight,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    for (final open in [find.byType(StudentFadeButton), find.text('बदलें')]) {
      await tester.ensureVisible(open);
      await tester.pumpAndSettle();
      await tester.tap(open);
      await tester.pumpAndSettle();
      final dialog = find.byType(ModuleDialog);
      expect(dialog, findsOneWidget);
      expect(tester.takeException(), isNull);
      final scroll = find.descendant(
        of: dialog,
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll.first).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(wordsSplitOnScreen(tester, within: dialog), isEmpty);
      await tester.tap(find.text('रद्द'));
      await tester.pumpAndSettle();
    }
  });
}
