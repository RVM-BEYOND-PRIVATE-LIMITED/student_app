import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/student_feedback.dart';
import 'package:rvm_student/widgets/states.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _path = studentFeedbackPath;

Map<String, dynamic> _feedback({Map<String, dynamic>? facultyMine}) => {
  'period': '2026-12',
  'targets': [
    {
      'topic': 'faculty',
      'batch_id': 'b1',
      'batch_name': 'AutoCAD Morning',
      'faculty_name': 'Ravi Kumar',
      'courses': ['AutoCAD'],
      'branch_name': 'Faridabad',
      'mine': facultyMine,
    },
    {
      'topic': 'course',
      'batch_id': 'b1',
      'batch_name': 'AutoCAD Morning',
      'faculty_name': 'Ravi Kumar',
      'courses': ['AutoCAD'],
      'branch_name': 'Faridabad',
      'mine': null,
    },
    {
      'topic': 'centre',
      'batch_id': null,
      'batch_name': null,
      'faculty_name': null,
      'courses': <Object>[],
      'branch_name': 'Faridabad',
      'mine': null,
    },
    {
      'topic': 'app',
      'batch_id': null,
      'batch_name': null,
      'faculty_name': null,
      'courses': <Object>[],
      'branch_name': null,
      'mine': null,
    },
  ],
  'earlier': [
    {
      'period': '2026-11',
      'topic': 'faculty',
      'batch_name': 'AutoCAD Morning',
      'faculty_name': 'Ravi Kumar',
      'rating': 3,
      'comment': 'Too fast in the first week.',
      'reply': 'Thank you. Ravi will slow down for the basics.',
      'replied_at': '2026-11-20T10:00:00Z',
    },
  ],
};

const _given = {
  'rating': 4,
  'comment': 'Clear and patient.',
  'reply': 'Thank you, we told Ravi.',
  'replied_at': '2026-12-03T10:00:00Z',
  'created_at': '2026-12-02T10:00:00Z',
  'updated_at': '2026-12-02T10:00:00Z',
};

ModuleApi _api(ModuleReply reply) => ModuleApi({_path: reply});

Finder _card(String topic, [String batch = '']) =>
    find.byKey(ValueKey('feedback-$topic-$batch'));

Finder _in(Finder card, Finder finder) =>
    find.descendant(of: card, matching: finder);

/// KP, 4 Dec 2026: students rate each batch's faculty and course, the
/// centre and the app once a month, see RVM's reply, and earlier months.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('each target with its name, and the earlier months with '
      'RVM\'s reply', (tester) async {
    await openModule(
      tester,
      const StudentFeedbackScreen(),
      _api(ModuleReply.ok(_feedback())),
    );
    expect(find.text('Rate your classes'), findsOneWidget);
    expect(
      _in(_card('faculty', 'b1'), find.text('Faculty · Ravi Kumar')),
      findsOneWidget,
    );
    expect(
      _in(_card('faculty', 'b1'), find.text('AutoCAD Morning')),
      findsOneWidget,
    );
    expect(find.text('Course · AutoCAD'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('The app'), 200);
    expect(find.text('Centre · Faridabad'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Thank you. Ravi will slow down for the basics.'),
      200,
    );
    expect(find.text('Earlier months'), findsOneWidget);
    expect(find.text('November 2026 · AutoCAD Morning'), findsOneWidget);
    expect(find.text('Reply from RVM'), findsOneWidget);
  });

  testWidgets('stars, then the comment, then Save: one PUT with the topic, '
      'the batch and the rating; then "Saved for December" with Change', (
    tester,
  ) async {
    final api = _api(ModuleReply.ok(_feedback()));
    api.writeReplies[_path] = ModuleReply.ok(
      _feedback(facultyMine: {..._given, 'reply': null}),
    );
    await openModule(tester, const StudentFeedbackScreen(), api);
    final faculty = _card('faculty', 'b1');
    final save = _in(faculty, find.widgetWithText(FilledButton, 'Save'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    // No comment box until a star is chosen.
    expect(_in(faculty, find.byType(TextField)), findsNothing);

    await tester.tap(_in(faculty, find.byTooltip('4 stars')));
    await tester.pumpAndSettle();
    await tester.enterText(
      _in(faculty, find.byType(TextField)),
      '  Clear and patient.  ',
    );
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_path), [
      {
        'topic': 'faculty',
        'batch_id': 'b1',
        'rating': 4,
        'comment': 'Clear and patient.',
      },
    ]);
    expect(find.text('Thank you. Saved for December.'), findsOneWidget);
    expect(_in(faculty, find.text('Saved for December')), findsOneWidget);
    expect(_in(faculty, find.text('Clear and patient.')), findsOneWidget);
    expect(_in(faculty, find.text('Change')), findsOneWidget);
  });

  testWidgets('the centre and the app send no batch, and no empty comment', (
    tester,
  ) async {
    final api = _api(ModuleReply.ok(_feedback()));
    await openModule(tester, const StudentFeedbackScreen(), api);
    final app = _card('app');
    await tester.scrollUntilVisible(app, 200);
    await tester.tap(_in(app, find.byTooltip('5 stars')));
    await tester.pumpAndSettle();
    final save = _in(app, find.widgetWithText(FilledButton, 'Save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_path), [
      {'topic': 'app', 'rating': 5},
    ]);
  });

  testWidgets('one given this month shows its stars, comment and RVM\'s '
      'reply; Change opens it filled in', (tester) async {
    await openModule(
      tester,
      const StudentFeedbackScreen(),
      _api(ModuleReply.ok(_feedback(facultyMine: _given))),
    );
    final faculty = _card('faculty', 'b1');
    expect(_in(faculty, find.text('Clear and patient.')), findsOneWidget);
    expect(_in(faculty, find.text('Thank you, we told Ravi.')), findsOneWidget);
    expect(_in(faculty, find.byType(TextField)), findsNothing);

    await tester.tap(_in(faculty, find.text('Change')));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      _in(faculty, find.byType(TextField)),
    );
    expect(field.controller!.text, 'Clear and patient.');
    expect(field.maxLength, 500);
    expect(_in(faculty, find.text('Cancel')), findsOneWidget);
  });

  for (final (code, line) in [
    (
      'NOT_YOUR_BATCH',
      'This batch is no longer one of yours. Pull down to see your batches '
          'now.',
    ),
    (
      'NO_FACULTY',
      'This batch has no faculty member set yet. Try again later.',
    ),
    ('NOT_LINKED', 'Link your account to your admission first.'),
  ]) {
    testWidgets('a save refused $code says so in plain words', (tester) async {
      final api = _api(ModuleReply.ok(_feedback()));
      api.writeReplies[_path] = ModuleReply.refused(
        BadResponseFailure('x', statusCode: 409, code: code),
      );
      await openModule(tester, const StudentFeedbackScreen(), api);
      final faculty = _card('faculty', 'b1');
      await tester.tap(_in(faculty, find.byTooltip('3 stars')));
      await tester.pumpAndSettle();
      final save = _in(faculty, find.widgetWithText(FilledButton, 'Save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text(line), findsOneWidget);
      // Still open to try again.
      expect(_in(faculty, find.text('Save')), findsOneWidget);
    });
  }

  testWidgets('switched off: says it is not open yet, never an error', (
    tester,
  ) async {
    await openModule(
      tester,
      const StudentFeedbackScreen(),
      _api(
        const ModuleReply.refused(
          ServerFailure.status(503, code: 'MODULE_OFF'),
        ),
      ),
    );
    expect(find.text('Feedback is not open yet'), findsOneWidget);
    expect(find.byType(StudentErrorState), findsNothing);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(
        tester,
        const StudentFeedbackScreen(),
        _api(ModuleReply.ok(_feedback(facultyMine: _given))),
        look: look,
      );
      await expectPageFits(tester, look);
    });
  }

  group('Home card', () {
    Future<void> pump(WidgetTester tester, Map<String, dynamic> json) =>
        openModule(
          tester,
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: HomeFeedbackCard(feedback: json),
            ),
          ),
          _api(ModuleReply.ok(_feedback())),
        );

    testWidgets('how many are given this month, and Rate now opens the '
        'screen', (tester) async {
      await pump(tester, _feedback(facultyMine: _given));
      expect(find.text('Rate your classes'), findsOneWidget);
      expect(
        find.text(
          '1 of 4 given for December. Tell RVM how your faculty, course, '
          'centre and app are doing.',
        ),
        findsOneWidget,
      );
      expect(find.text('RVM replied to you.'), findsOneWidget);
      await tester.tap(find.text('Rate now'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentFeedbackScreen), findsOneWidget);
    });

    testWidgets('nothing to rate: no card', (tester) async {
      await pump(tester, {'period': '2026-12', 'targets': <Object>[]});
      expect(find.byKey(const ValueKey('home-feedback-card')), findsNothing);
    });

    for (final look in PageLook.values) {
      testWidgets('fits: ${look.label}', (tester) async {
        await openModule(
          tester,
          Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                HomeFeedbackCard(feedback: _feedback(facultyMine: _given)),
              ],
            ),
          ),
          _api(ModuleReply.ok(_feedback())),
          look: look,
        );
        await expectPageFits(tester, look);
      });
    }
  });
}
