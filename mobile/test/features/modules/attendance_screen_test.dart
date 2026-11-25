import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';
import 'module_harness.dart';

const _attendancePath = '/v1/me/attendance';
const _correctionsPath = '/v1/me/attendance-corrections';

const _attendance = {
  'from': '2026-10-02',
  'to': '2026-12-01',
  'overall': {'present': 18, 'marked': 20, 'percent': 90},
  'batches': <Object>[],
  // The contract names a class's state `state`.
  'sessions': [
    {'date': '2026-12-01', 'batch_id': 'b1', 'state': 'present'},
    {'date': '2026-11-30', 'batch_id': 'b1', 'state': 'absent'},
    {'date': '2026-11-29', 'batch_id': 'b1', 'state': 'not_marked'},
  ],
};

const _corrections = {
  'requests': [
    {
      'id': 'c1',
      'batch_id': 'b1',
      'date': '2026-11-30',
      'reason': 'I was in the class; the register was late.',
      'status': 'open',
      'created_at': '2026-12-01T10:00:00Z',
      'decided_at': null,
      'note': null,
    },
    {
      'id': 'c2',
      'batch_id': 'b1',
      'date': '2026-11-20',
      'reason': 'I was there.',
      'status': 'rejected',
      'created_at': '2026-11-21T10:00:00Z',
      'decided_at': '2026-11-22T10:00:00Z',
      'note': 'Not on the register.',
    },
  ],
};

ModuleApi _api({ModuleReply? attendance, ModuleReply? corrections}) =>
    ModuleApi({
      _attendancePath: attendance ?? const ModuleReply.ok(_attendance),
      _correctionsPath: corrections ?? const ModuleReply.ok(_corrections),
    });

/// student_app #102, Attendance's rvm-ds@1 template pass: the share of
/// classes attended in the heading's size with the count, in a card; every
/// class as a row with its state as a pill (present on the yellow tint,
/// absent in crimson) and Ask at its end when it was not marked present;
/// then the correction requests as rows, each with its state.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the share attended and its count, the classes, then the '
      'correction requests', (tester) async {
    await openModule(tester, const AttendanceScreen(), _api());

    expect(
      find.descendant(
        of: find.byType(StudentCard).first,
        matching: find.text('90%'),
      ),
      findsOneWidget,
    );
    expect(find.text('Present: 18/20'), findsOneWidget);
    expect(
      topOf(tester, find.text('90%')),
      lessThan(topOf(tester, find.text('01/12/2026'))),
    );
    await tester.scrollUntilVisible(find.text('20/11/2026'), 200);
    expect(
      topOf(tester, find.text('29/11/2026')),
      lessThan(topOf(tester, find.text('My correction requests'))),
    );
    expect(
      topOf(tester, find.text('My correction requests')),
      lessThan(
        topOf(tester, find.text('I was in the class; the register was late.')),
      ),
    );
  });

  testWidgets('each class\'s state is its pill, and Ask is only on a class '
      'not marked present', (tester) async {
    await openModule(tester, const AttendanceScreen(), _api());

    expect(pillTone(tester, 'Present'), StudentPillTone.good);
    expect(pillTone(tester, 'Absent'), StudentPillTone.bad);
    expect(pillTone(tester, 'Not marked'), StudentPillTone.neutral);
    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .take(3)
        .toList();
    expect(rows.map((row) => row.title), [
      '01/12/2026',
      '30/11/2026',
      '29/11/2026',
    ]);
    expect(rows.first.end, isNull);
    expect(rows[1].end, isA<TextButton>());
    expect(rows[2].end, isA<TextButton>());
    expect(find.text('Ask'), findsNWidgets(2));
  });

  testWidgets('a correction request\'s state is its pill, with its reason '
      'and the centre\'s note', (tester) async {
    await openModule(tester, const AttendanceScreen(), _api());
    await tester.scrollUntilVisible(find.text('Not on the register.'), 200);
    expect(pillTone(tester, 'Open'), StudentPillTone.neutral);
    expect(pillTone(tester, 'Rejected'), StudentPillTone.bad);
    expect(find.text('I was there.'), findsOneWidget);
  });

  testWidgets('Ask at three times Hindi text with the keyboard open: the '
      'reason with its label above, the dialog scrolls, Send asks the '
      'centre', (tester) async {
    final api = await openModule(
      tester,
      const AttendanceScreen(),
      _api(),
      look: PageLook.hindiLarge,
    );
    await tester.ensureVisible(find.text('पूछें').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('पूछें').first);
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsOneWidget);
    expect(find.text('आप इस क्लास में क्यों थे?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'मैं क्लास में था।');
    tester.view.viewInsets = const FakeViewPadding(
      bottom: PageLook.keyboardHeight,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(wordsSplitOnScreen(tester), isEmpty);

    await tester.ensureVisible(find.text('भेजें'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('भेजें'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_correctionsPath), [
      {'batch_id': 'b1', 'date': '2026-11-30', 'reason': 'मैं क्लास में था।'},
    ]);
    // Sent: the classes and the requests are read again.
    expect(api.readsOf(_attendancePath), 2);
  });

  testWidgets('correction requests that cannot load say why; Try again reads '
      'them again', (tester) async {
    final api = await openModule(
      tester,
      const AttendanceScreen(),
      _api(corrections: const ModuleReply.refused(NoConnectionFailure())),
    );
    await tester.scrollUntilVisible(find.byType(StudentSectionError), 200);
    expect(find.text('My correction requests'), findsOneWidget);

    api.replies[_correctionsPath] = const ModuleReply.ok(_corrections);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_correctionsPath), 2);
    expect(api.readsOf(_attendancePath), 1);
    expect(find.byType(StudentSectionError), findsNothing);
  });

  testWidgets('no requests: no requests part', (tester) async {
    await openModule(
      tester,
      const AttendanceScreen(),
      _api(corrections: const ModuleReply.ok({'requests': <Object>[]})),
    );
    expect(find.text('My correction requests'), findsNothing);
  });

  testWidgets('grey blocks while it loads, never a spinner; a refusal shows '
      'the error state and Try again reads again', (tester) async {
    final hold = Completer<void>();
    final api = await openModule(
      tester,
      const AttendanceScreen(),
      _api(
        attendance: ModuleReply.refused(
          const NoConnectionFailure(),
          hold: hold,
        ),
      ),
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(StudentErrorState), findsOneWidget);

    api.replies[_attendancePath] = const ModuleReply.ok(_attendance);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_attendancePath), 2);
    expect(find.text('90%'), findsOneWidget);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(tester, const AttendanceScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });
  }
}
