import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/features/modules/other_modules_screens.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';
import 'module_harness.dart';

const _listPath = '/v1/me/complaints';
const _threadPath = '/v1/me/complaints/c1';
const _categoriesPath = '/v1/complaint-categories';

const _long =
    'The lab was closed when our batch came for practice on Tuesday, and '
    'nobody told us before, so we waited outside for an hour.';

const _complaints = {
  'complaints': [
    {
      'id': 'c1',
      'ref': 'C-2612-00012',
      'category_name': 'Classes',
      'status': 'in_progress',
      'description': _long,
    },
    {
      'id': 'c2',
      'ref': 'C-2611-00004',
      'category_name': 'Fees',
      'status': 'resolved',
      'description': 'My receipt shows the wrong amount.',
    },
    {
      'id': 'c3',
      'ref': 'C-2611-00002',
      'category_name': 'Facilities',
      'status': 'open',
      'description': 'The drinking water is not working.',
    },
  ],
};

Map<String, dynamic> _thread({bool canReopen = false}) => {
  'complaint': {
    'id': 'c1',
    'ref': 'C-2612-00012',
    'category_name': 'Classes',
    'status': canReopen ? 'resolved' : 'in_progress',
    'description': _long,
    'can_reopen': canReopen,
  },
  'messages': [
    {
      'id': 'm1',
      'author': 'staff',
      'body': 'Sorry about that. The lab is open from tomorrow.',
      'created_at': '2026-11-25T10:00:00Z',
    },
  ],
};

const _categories = {
  'categories': [
    {
      'slug': 'classes',
      'name': 'Classes',
      'goes_to': 'centre',
      'confidential': false,
    },
    {
      'slug': 'fees',
      'name': 'Fees',
      'goes_to': 'centre',
      'confidential': false,
    },
  ],
};

ModuleApi _api({ModuleReply? list, ModuleReply? thread}) => ModuleApi({
  _listPath: list ?? const ModuleReply.ok(_complaints),
  _threadPath: thread ?? ModuleReply.ok(_thread()),
  _categoriesPath: const ModuleReply.ok(_categories),
});

/// The descriptions the list cuts to two lines on purpose: the sheet shows
/// each whole.
final _previews = {
  for (final row in _complaints['complaints']!) row['description']!,
};

/// student_app #102, Complaints' rvm-ds@1 template pass: every complaint a
/// row in one card (its reference and category, two lines of what
/// happened, its state as the pill), a tap opening its thread in a sheet;
/// New, the screen's one fade, held under the list.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('every complaint a row with its state as the pill; New is the '
      'one fade', (tester) async {
    await openModule(tester, const ComplaintsScreen(), _api());

    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .toList();
    expect(rows.map((row) => row.title), [
      'C-2612-00012 · Classes',
      'C-2611-00004 · Fees',
      'C-2611-00002 · Facilities',
    ]);
    expect(rows.first.lines, [_long]);
    expect(rows.first.lineMaxLines, 2);
    expect(rows.every((row) => row.onTap != null), isTrue);
    // In progress as the dark pill, resolved as good news.
    expect(pillTone(tester, 'In progress'), StudentPillTone.inverse);
    expect(pillTone(tester, 'Resolved'), StudentPillTone.good);
    expect(pillTone(tester, 'Open'), StudentPillTone.neutral);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('New'),
      ),
      findsOneWidget,
    );
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('a tap opens the thread in a sheet: grey blocks, then the '
      'reference, what happened, its state, the messages and the reply box; '
      'Send writes the reply', (tester) async {
    final hold = Completer<void>();
    final api = await openModule(
      tester,
      const ComplaintsScreen(),
      _api(thread: ModuleReply.ok(_thread(), hold: hold)),
    );
    await tester.ensureVisible(find.textContaining('C-2612-00012 · '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('C-2612-00012 · Classes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SkeletonCard), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    hold.complete();
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    for (final words in [
      'C-2612-00012',
      _long,
      'In progress',
      'Sorry about that. The lab is open from tomorrow.',
    ]) {
      expect(
        find.descendant(of: sheet, matching: find.text(words)),
        findsOneWidget,
      );
    }
    expect(find.text('Reopen'), findsNothing);

    await tester.enterText(
      find.descendant(of: sheet, matching: find.byType(TextField)),
      'Thank you.',
    );
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo('$_threadPath/messages'), [
      {'body': 'Thank you.'},
    ]);
  });

  testWidgets('after a reply the thread stays while it is read again: no '
      'grey blocks', (tester) async {
    final api = await openModule(tester, const ComplaintsScreen(), _api());
    await tester.ensureVisible(find.textContaining('C-2612-00012 · '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('C-2612-00012 · Classes'));
    await tester.pumpAndSettle();
    final hold = Completer<void>();
    api.replies[_threadPath] = ModuleReply.ok(_thread(), hold: hold);
    await tester.enterText(find.byType(TextField), 'Thank you.');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SkeletonCard), findsNothing);
    expect(
      find.text('Sorry about that. The lab is open from tomorrow.'),
      findsOneWidget,
    );
    hold.complete();
    await tester.pumpAndSettle();
    expect(api.readsOf(_threadPath), 2);
  });

  testWidgets('Reopen shows while the complaint can be reopened', (
    tester,
  ) async {
    await openModule(
      tester,
      const ComplaintsScreen(),
      _api(thread: ModuleReply.ok(_thread(canReopen: true))),
    );
    await tester.ensureVisible(find.textContaining('C-2612-00012 · '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('C-2612-00012 · Classes'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'Reopen'), findsOneWidget);
  });

  testWidgets('a thread that cannot load says why; Try again reads it again', (
    tester,
  ) async {
    final api = await openModule(
      tester,
      const ComplaintsScreen(),
      _api(thread: const ModuleReply.refused(NoConnectionFailure())),
    );
    await tester.ensureVisible(find.textContaining('C-2612-00012 · '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('C-2612-00012 · Classes'));
    await tester.pumpAndSettle();
    expect(find.byType(StudentSectionError), findsOneWidget);

    api.replies[_threadPath] = ModuleReply.ok(_thread());
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_threadPath), 2);
    expect(
      find.text('Sorry about that. The lab is open from tomorrow.'),
      findsOneWidget,
    );
  });

  testWidgets('the thread at three times Hindi text with the keyboard open: '
      'the reply box and Send stay above the keyboard', (tester) async {
    final api = await openModule(
      tester,
      const ComplaintsScreen(),
      _api(),
      look: PageLook.hindiLarge,
    );
    await tester.ensureVisible(find.textContaining('C-2612-00012 · '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('C-2612-00012 · Classes'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);

    // The reply box is under the thread, far below the screen's end at
    // this size; focusing it brings it up.
    final field = find.descendant(of: sheet, matching: find.byType(TextField));
    await tester.showKeyboard(field);
    tester.view.viewInsets = const FakeViewPadding(
      bottom: PageLook.keyboardHeight,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(wordsSplitOnScreen(tester, within: sheet), isEmpty);
    const keyboardTop = 568 - PageLook.keyboardHeight;
    expect(tester.getRect(field).bottom, lessThanOrEqualTo(keyboardTop));

    await tester.enterText(field, 'धन्यवाद।');
    final send = find.descendant(of: sheet, matching: find.byTooltip('भेजें'));
    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    expect(tester.getRect(send).bottom, lessThanOrEqualTo(keyboardTop));
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(api.bodiesTo('$_threadPath/messages'), [
      {'body': 'धन्यवाद।'},
    ]);
  });

  testWidgets('New at three times Hindi text with the keyboard open: the '
      'category and what happened with their labels above; Send raises it', (
    tester,
  ) async {
    final api = await openModule(
      tester,
      const ComplaintsScreen(),
      _api(),
      look: PageLook.hindiLarge,
    );
    await tester.tap(find.text('नई'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsOneWidget);
    expect(find.byType(StudentField), findsNWidgets(2));
    expect(find.text('श्रेणी'), findsOneWidget);
    expect(find.text('क्या हुआ?'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'लैब बंद थी और किसी ने पहले नहीं बताया।',
    );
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
    expect(api.bodiesTo(_listPath), [
      {
        'category': 'classes',
        'description': 'लैब बंद थी और किसी ने पहले नहीं बताया।',
      },
    ]);
    expect(api.readsOf(_listPath), 2);
  });

  testWidgets('none: the empty state, New still there', (tester) async {
    await openModule(
      tester,
      const ComplaintsScreen(),
      _api(list: const ModuleReply.ok({'complaints': <Object>[]})),
    );
    expect(find.byType(StudentEmptyState), findsOneWidget);
    expect(find.text('No complaints.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('New'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('grey blocks while they load, never a spinner; a refusal shows '
      'the error state and Try again reads again', (tester) async {
    final hold = Completer<void>();
    final api = await openModule(
      tester,
      const ComplaintsScreen(),
      _api(list: ModuleReply.refused(const NoConnectionFailure(), hold: hold)),
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(StudentErrorState), findsOneWidget);

    api.replies[_listPath] = const ModuleReply.ok(_complaints);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_listPath), 2);
    expect(find.text('C-2611-00004 · Fees'), findsOneWidget);
  });

  for (final look in PageLook.values) {
    // The list's two-line previews of what happened, as this look shows
    // them (the long-text look lengthens the server's words).
    final previews = {for (final text in _previews) shown(text, look)};

    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(tester, const ComplaintsScreen(), _api(), look: look);
      await expectPageFits(tester, look, previews: previews);
    });

    testWidgets('the thread fits: ${look.label}', (tester) async {
      await openModule(
        tester,
        const ComplaintsScreen(),
        // Reopen shows too.
        _api(thread: ModuleReply.ok(_thread(canReopen: true))),
        look: look,
      );
      await tester.ensureVisible(find.textContaining('C-2612-00012 · '));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.textContaining('C-2612-00012 · '));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('C-2612-00012 · '));
      await tester.pumpAndSettle();
      await expectSheetFits(tester, look, previews: previews);
    });
  }
}
