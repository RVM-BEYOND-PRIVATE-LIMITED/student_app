import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/attendance_parts.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _attendancePath = '/v1/me/attendance';
const _correctionsPath = '/v1/me/attendance-corrections';
const _december = '$_attendancePath?from=2026-12-01&to=2026-12-04';
const _november = '$_attendancePath?from=2026-11-01&to=2026-11-30';

/// Contract 0.47.0: each batch with its facts and its figures since it
/// began, and the whole course so far.
const _withFacts = {
  'from': '2026-12-01',
  'to': '2026-12-04',
  'overall': {'present': 3, 'marked': 4, 'percent': 75},
  'course_to_date': {
    'from': '2026-11-02',
    'to': '2026-12-04',
    'present': 22,
    'marked': 25,
    'percent': 88,
  },
  'batches': [
    {
      'batch_id': 'b1',
      'batch_name': 'AutoCAD Morning',
      'faculty_name': 'Ravi Kumar',
      'courses': ['AutoCAD'],
      'start_time': '10:00',
      'end_time': '12:00',
      'days': ['mon', 'wed', 'fri'],
      'mode': 'offline',
      'room': 'Lab 2',
      'branch_name': 'Faridabad',
      'present': 2,
      'marked': 2,
      'percent': 100,
      'to_date': {'present': 18, 'marked': 20, 'percent': 90},
    },
    {
      'batch_id': 'b2',
      'batch_name': 'Revit Evening',
      'faculty_name': 'Meena Shah',
      'courses': ['Revit'],
      'start_time': '17:00',
      'end_time': '19:00',
      'days': ['tue', 'thu'],
      'mode': 'online',
      'branch_name': 'Faridabad',
      'present': 1,
      'marked': 2,
      'percent': 50,
      'to_date': {'present': 4, 'marked': 5, 'percent': 80},
    },
  ],
  'sessions': [
    {'date': '2026-12-04', 'batch_id': 'b1', 'state': 'present'},
    {'date': '2026-12-03', 'batch_id': 'b2', 'state': 'absent'},
    {'date': '2026-12-02', 'batch_id': 'b1', 'state': 'present'},
    {'date': '2026-12-01', 'batch_id': 'b2', 'state': 'present'},
  ],
};

/// Before migration 196: no batch facts and no course figures.
const _plain = {
  'from': '2026-12-01',
  'to': '2026-12-04',
  'overall': {'present': 1, 'marked': 2, 'percent': 50},
  'batches': [
    {'batch_id': 'b1', 'present': 1, 'marked': 2, 'percent': 50},
  ],
  'sessions': [
    {'date': '2026-12-02', 'batch_id': 'b1', 'state': 'present'},
    {'date': '2026-12-01', 'batch_id': 'b1', 'state': 'absent'},
  ],
};

ModuleApi _api([Map<String, dynamic> attendance = _withFacts]) => ModuleApi({
  _attendancePath: ModuleReply.ok(attendance),
  _correctionsPath: const ModuleReply.ok({'requests': <Object>[]}),
});

final _today = DateTime.utc(2026, 12, 4);

List<String?> _rowTitles(WidgetTester tester) => tester
    .widgetList<StudentListRow>(find.byType(StudentListRow))
    .map((row) => row.title)
    .toList();

/// KP, 4 Dec 2026: Attendance a month at a time with a calendar, each
/// batch's faculty, course, timing and place, and the whole course so far.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('one read a month: this month up to today, and the month bar '
      'moves back and forward but not past this month', (tester) async {
    final api = await openModule(
      tester,
      AttendanceScreen(today: _today),
      _api(),
    );
    expect(api.reads, contains(_december));
    expect(find.text('December 2026'), findsOneWidget);
    IconButton button(String key) =>
        tester.widget<IconButton>(find.byKey(ValueKey(key)));
    expect(button('attendance-month-next').onPressed, isNull);
    expect(button('attendance-month-previous').onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('attendance-month-previous')));
    await tester.pumpAndSettle();
    expect(api.reads, contains(_november));
    expect(find.text('November 2026'), findsOneWidget);
    expect(button('attendance-month-next').onPressed, isNotNull);
    // November is the course's first month (course_to_date.from).
    expect(button('attendance-month-previous').onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('attendance-month-next')));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(api.readsOf(_attendancePath), 3);
  });

  testWidgets('the calendar colours each class day; a day shows its classes '
      'and All days the month again', (tester) async {
    await openModule(tester, AttendanceScreen(today: _today), _api());
    expect(find.byKey(const ValueKey('attendance-calendar')), findsOneWidget);
    for (final day in ['01', '02', '03', '04']) {
      expect(
        find.byKey(ValueKey('attendance-day-2026-12-$day')),
        findsOneWidget,
      );
    }
    // A day with no class is not a button.
    expect(find.byKey(const ValueKey('attendance-day-2026-12-05')), findsNothing);
    expect(_rowTitles(tester), [
      '04/12/2026',
      '03/12/2026',
      '02/12/2026',
      '01/12/2026',
    ]);

    await tester.tap(find.byKey(const ValueKey('attendance-day-2026-12-03')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('attendance-all-days')),
      200,
    );
    expect(find.text('Classes on 03/12/2026'), findsOneWidget);
    expect(_rowTitles(tester), ['03/12/2026']);
    // The class missed keeps Ask, to ask the centre to fix it.
    expect(find.text('Ask'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('attendance-all-days')));
    await tester.pumpAndSettle();
    expect(find.text('Classes on 03/12/2026'), findsNothing);
    expect(_rowTitles(tester), hasLength(4));
  });

  testWidgets('each batch: its name and share since it began, faculty, '
      'course, timing, place; the whole course so far in the block', (
    tester,
  ) async {
    await openModule(tester, AttendanceScreen(today: _today), _api());
    expect(
      find.text('Whole course so far: 88% (22 of 25)'),
      findsOneWidget,
    );
    final morning = find.byKey(const ValueKey('attendance-batch-b1'));
    await tester.scrollUntilVisible(morning, 200);
    Finder inMorning(String text) =>
        find.descendant(of: morning, matching: find.text(text));
    expect(inMorning('AutoCAD Morning'), findsOneWidget);
    expect(inMorning('90%'), findsOneWidget);
    expect(inMorning('Ravi Kumar'), findsOneWidget);
    expect(inMorning('AutoCAD'), findsOneWidget);
    expect(inMorning('10:00–12:00 · Mon, Wed, Fri'), findsOneWidget);
    expect(inMorning('Faridabad · At the centre · Lab 2'), findsOneWidget);
    expect(inMorning('Since the batch began: 18 of 20 classes'), findsOneWidget);
    expect(
      tester
          .widget<StudentPill>(
            find.descendant(of: morning, matching: find.byType(StudentPill)),
          )
          .tone,
      StudentPillTone.good,
    );
    final evening = find.byKey(const ValueKey('attendance-batch-b2'));
    await tester.scrollUntilVisible(evening, 200);
    expect(
      find.descendant(of: evening, matching: find.text('Faridabad · Online')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<StudentPill>(
            find.descendant(of: evening, matching: find.byType(StudentPill)),
          )
          .tone,
      StudentPillTone.bad,
    );
  });

  testWidgets('a batch chip shows that batch alone: its share, card and '
      'classes', (tester) async {
    await openModule(tester, AttendanceScreen(today: _today), _api());
    expect(find.text('All batches'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Revit Evening'));
    await tester.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);
    expect(find.byKey(const ValueKey('attendance-batch-b1')), findsNothing);
    expect(find.byKey(const ValueKey('attendance-batch-b2')), findsOneWidget);
    // The course line is for every batch together, so it goes.
    expect(
      find.byKey(const ValueKey('attendance-course-to-date')),
      findsNothing,
    );
    await tester.scrollUntilVisible(find.text('01/12/2026'), 200);
    expect(_rowTitles(tester), ['03/12/2026', '01/12/2026']);

    await tester.scrollUntilVisible(find.text('All batches'), -200);
    await tester.tap(find.text('All batches'));
    await tester.pumpAndSettle();
    expect(find.text('75%'), findsOneWidget);
    expect(_rowTitles(tester), hasLength(4));
  });

  testWidgets('before the batch facts reach the server: no cards, chips or '
      'course line, and the month and its classes still show', (
    tester,
  ) async {
    await openModule(tester, AttendanceScreen(today: _today), _api(_plain));
    expect(find.text('50%'), findsOneWidget);
    expect(find.byKey(const ValueKey('attendance-calendar')), findsOneWidget);
    expect(find.byType(AttendanceBatchCard), findsNothing);
    expect(find.text('All batches'), findsNothing);
    expect(
      find.byKey(const ValueKey('attendance-course-to-date')),
      findsNothing,
    );
    expect(_rowTitles(tester), ['02/12/2026', '01/12/2026']);
  });

  test('a month runs from its first day to its last, or to today', () {
    expect(
      AttendanceMonths.range(DateTime.utc(2026, 12), _today),
      ('2026-12-01', '2026-12-04'),
    );
    expect(
      AttendanceMonths.range(DateTime.utc(2026, 2), _today),
      ('2026-02-01', '2026-02-28'),
    );
    expect(
      AttendanceMonths.shift(DateTime.utc(2026, 1), -1),
      DateTime.utc(2025, 12),
    );
    expect(dayState(const [
      {'state': 'present'},
      {'state': 'absent'},
    ]), 'absent');
  });

  for (final look in PageLook.values) {
    testWidgets('fits with every batch fact: ${look.label}', (tester) async {
      await openModule(
        tester,
        AttendanceScreen(today: _today),
        _api(),
        look: look,
      );
      await expectPageFits(tester, look);
    });
  }
}
