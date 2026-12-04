import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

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
      'courses': ['AutoCAD'],
      'batch_name': 'AutoCAD Morning',
    },
    {
      'date': '2026-12-02',
      'batch_id': 'b2',
      'start_time': '17:00',
      'end_time': '19:00',
      'faculty_name': 'Meena Shah',
      'courses': ['Revit'],
      'batch_name': '  ',
    },
  ],
};

ModuleApi _api() => ModuleApi({
  '/v1/me/timetable': const ModuleReply.ok(_timetable),
  '/v1/me/practice-slots': const ModuleReply.ok({'slots': <Object>[]}),
  '/v1/me/online-classes': const ModuleReply.ok({'classes': <Object>[]}),
});

/// KP, 4 Dec 2026: the timetable names each class's batch, when the
/// server has a name for it.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the batch\'s name is the class\'s first line, and a blank '
      'one is left out', (tester) async {
    await openModule(tester, const TimetableScreen(), _api());
    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .take(2)
        .toList();
    expect(rows.first.lines, ['AutoCAD Morning', 'Ravi Kumar', 'AutoCAD']);
    expect(rows[1].lines, ['Meena Shah', 'Revit']);
  });

  for (final look in PageLook.values) {
    testWidgets('fits with batch names: ${look.label}', (tester) async {
      await openModule(tester, const TimetableScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });
  }
}
