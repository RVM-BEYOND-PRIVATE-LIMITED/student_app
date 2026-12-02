import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';
import 'module_harness.dart';

const _timetablePath = '/v1/me/timetable';
const _practicePath = '/v1/me/practice-slots';

const _timetable = {
  'from': '2026-12-01',
  'to': '2026-12-14',
  'classes': [
    {
      'date': '2026-12-01',
      'batch_id': 'b1',
      'start_time': '10:00',
      'end_time': '12:00',
      'faculty_name': 'Ravi Kumar',
      'courses': ['AutoCAD', 'SolidWorks'],
    },
    {
      'date': '2026-12-02',
      'batch_id': 'b1',
      'start_time': '10:00',
      'end_time': '12:00',
      'faculty_name': null,
      'courses': ['AutoCAD'],
    },
  ],
};

const _practice = {
  'slots': [
    {
      'date': '2026-12-02',
      'start_time': '14:00',
      'end_time': '17:00',
      'lab_note': 'Lab 2',
      'branch': {'id': 1, 'name': 'Faridabad', 'call_number': '0000000001'},
    },
    {
      'date': '2026-12-03',
      'start_time': '10:00',
      'end_time': '13:00',
      'lab_note': null,
      'branch': {'id': 2, 'name': 'Pune', 'call_number': null},
    },
  ],
};

ModuleApi _api({
  ModuleReply? timetable,
  ModuleReply? practice,
  ModuleReply? online,
}) => ModuleApi({
  _timetablePath: timetable ?? const ModuleReply.ok(_timetable),
  _practicePath: practice ?? const ModuleReply.ok(_practice),
  '/v1/me/online-classes':
      online ?? const ModuleReply.ok({'classes': <Object>[]}),
});

/// student_app #102, the timetable's rvm-ds@1 template pass: each class as
/// a row (date and hours, who teaches it, the courses), then a hybrid
/// student's practice timings as rows (the centre and its lab) with Call
/// at the end where the centre has a number.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the classes as rows, then the practice timings', (tester) async {
    await openModule(tester, const TimetableScreen(), _api());

    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .toList();
    expect(rows.map((row) => row.title), [
      '01/12/2026 · 10:00–12:00',
      '02/12/2026 · 10:00–12:00',
      '02/12/2026 · 14:00–17:00',
      '03/12/2026 · 10:00–13:00',
      'Quiz of the day',
    ]);
    expect(rows.first.lines, ['Ravi Kumar', 'AutoCAD, SolidWorks']);
    expect(rows[1].lines, ['AutoCAD']);
    expect(rows[2].lines, ['Faridabad · Lab 2']);
    expect(rows[3].lines, ['Pune']);
    expect(
      topOf(tester, find.text('02/12/2026 · 10:00–12:00')),
      lessThan(topOf(tester, find.text('Practice timings'))),
    );
    expect(
      topOf(tester, find.text('Practice timings')),
      lessThan(topOf(tester, find.text('02/12/2026 · 14:00–17:00'))),
    );
  });

  testWidgets('Call is on a centre with a number, and calls it', (
    tester,
  ) async {
    final calls = recordLaunches(tester);
    await openModule(tester, const TimetableScreen(), _api());
    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .toList();
    expect(rows[2].end, isNotNull);
    expect(rows[3].end, isNull);
    await tester.tap(find.text('Call'));
    await tester.pumpAndSettle();
    expect(calls, ['tel:0000000001']);
  });

  testWidgets('the Now card joins the online class that can be joined', (
    tester,
  ) async {
    await openModule(
      tester,
      const TimetableScreen(),
      _api(
        online: const ModuleReply.ok({
          'classes': [
            {
              'id': 'o1',
              'batch_id': 'b1',
              'batch_name': 'CAD Mon-Wed-Fri',
              'date': '2026-12-01',
              'start': '10:00',
              'end': '12:00',
              'status': 'scheduled',
              'can_join': true,
              'reason': null,
              'link': 'https://meet.example.org/abc-defg-hij',
            },
          ],
        }),
      ),
    );
    expect(find.text('Now'), findsOneWidget);
    expect(find.text('CAD Mon-Wed-Fri'), findsOneWidget);
    expect(find.text('Join on Meet'), findsOneWidget);
  });

  testWidgets('a pull that starts on the blank space under one class reads '
      'the timetable again', (tester) async {
    final api = await openModule(
      tester,
      const TimetableScreen(),
      _api(
        timetable: const ModuleReply.ok({
          'classes': [
            {
              'date': '2026-12-02',
              'batch_id': 'b1',
              'start_time': '10:00',
              'end_time': '12:00',
              'faculty_name': null,
              'courses': ['AutoCAD'],
            },
          ],
        }),
        practice: const ModuleReply.ok({'slots': <Object>[]}),
      ),
    );
    await pullFromUnder(tester, find.byType(StudentListCard));
    expect(api.readsOf(_timetablePath), 2);
  });

  testWidgets('no classes and no timings: the empty state', (tester) async {
    await openModule(
      tester,
      const TimetableScreen(),
      _api(
        timetable: const ModuleReply.ok({'classes': <Object>[]}),
        practice: const ModuleReply.ok({'slots': <Object>[]}),
      ),
    );
    expect(find.byType(StudentEmptyState), findsOneWidget);
    expect(find.text('No classes yet.'), findsOneWidget);
  });

  testWidgets('a closed practice switch never hides the classes', (
    tester,
  ) async {
    await openModule(
      tester,
      const TimetableScreen(),
      _api(
        practice: const ModuleReply.refused(
          ServerFailure.status(503, code: 'MODULE_OFF', message: 'off'),
        ),
      ),
    );
    expect(find.text('01/12/2026 · 10:00–12:00'), findsOneWidget);
    expect(find.text('Practice timings'), findsNothing);
  });

  testWidgets('grey blocks while it loads, never a spinner; a refusal shows '
      'the error state and Try again reads again', (tester) async {
    final hold = Completer<void>();
    final api = await openModule(
      tester,
      const TimetableScreen(),
      _api(
        timetable: ModuleReply.refused(const NoConnectionFailure(), hold: hold),
      ),
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(StudentErrorState), findsOneWidget);

    api.replies[_timetablePath] = const ModuleReply.ok(_timetable);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_timetablePath), 2);
    expect(find.text('01/12/2026 · 10:00–12:00'), findsOneWidget);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(tester, const TimetableScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });
  }
}
