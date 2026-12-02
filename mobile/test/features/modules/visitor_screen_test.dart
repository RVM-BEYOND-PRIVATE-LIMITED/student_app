import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/features/modules/other_modules_screens.dart';
import 'package:rvm_student/features/visitor/visitor_quiz_screen.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';
import 'module_harness.dart';

const _lectures = '/v1/visitor/lectures';
const _quizzes = '/v1/visitor/quizzes';
const _visits = '/v1/visitor/visits';
const _courses = '/v1/public/courses';
const _branches = '/v1/public/branches';
const _quiz = '/v1/visitor/quizzes/q1';

const _lectureList = {
  'lectures': [
    {
      'id': 'l1',
      'topic': 'cnc',
      'title': 'First day on the VMC',
      'video_youtube_id': 'abc123',
      'duration_minutes': 12,
      'watched': false,
    },
  ],
};

const _quizList = {
  'quizzes': [
    {'id': 'q1', 'kind': 'course_fit', 'title': 'Which course fits you?'},
  ],
};

const _visitList = {
  'visits': [
    {
      'id': 'v1',
      'kind': 'demo_class',
      'preferred_at': '2026-12-05T10:00:00+05:30',
      'status': 'approved',
    },
  ],
};

const _courseList = {
  'courses': [
    {
      'id': 'c1',
      'name': 'AutoCAD',
      'price_paise': 1850000,
      'summary': '2D and 3D drafting',
      'duration': '3 months',
      'next_batches': [
        {
          'branch_id': 1,
          'branch': 'Faridabad',
          'start_date': '2026-12-07',
          'days': [1, 3, 5],
          'start_time': '10:00',
          'end_time': '12:00',
        },
      ],
    },
  ],
};

const _branchList = {
  'branches': [
    {'id': 1, 'name': 'Faridabad', 'call_number': null},
    {'id': 2, 'name': 'Pune', 'call_number': null},
  ],
};

const _quizBody = {
  'id': 'q1',
  'title': 'Which course fits you?',
  'questions': [
    {
      'id': 'a',
      'prompt': 'What do you like to do?',
      'options': [
        {'key': 'x', 'label': 'Run machines'},
        {'key': 'y', 'label': 'Make drawings'},
      ],
    },
  ],
};

ModuleApi _api({
  ModuleReply? lectures,
  ModuleReply? quizzes,
  ModuleReply? visits,
  ModuleReply? courses,
  ModuleReply? branches,
  ModuleReply? quiz,
}) => ModuleApi({
  _lectures: lectures ?? const ModuleReply.ok(_lectureList),
  _quizzes: quizzes ?? const ModuleReply.ok(_quizList),
  _visits: visits ?? const ModuleReply.ok(_visitList),
  _courses: courses ?? const ModuleReply.ok(_courseList),
  _branches: branches ?? const ModuleReply.ok(_branchList),
  _quiz: quiz ?? const ModuleReply.ok(_quizBody),
});

const _nothing = ModuleReply.ok(<String, dynamic>{});

/// student_app #102, the visitor module's rvm-ds@1 template pass: the free
/// lectures and quizzes as rows that open them, the courses as rows with
/// Join, the visits as rows with their state pill, and Book as the outline
/// pill after them (it was a floating button); a quiz's prompts over radio
/// rows, Submit as its one fade, then the score and the suggested course.
void main() {
  setUpAll(loadBundledFonts);

  group('Visits and free lectures', () {
    testWidgets('the parts in order, each its rows in one card, Book last', (
      tester,
    ) async {
      await openModule(tester, const VisitorScreen(), _api());

      final titles = [
        'Free lectures',
        'Quizzes',
        'Courses',
        'My visits',
      ].map((title) => topOf(tester, find.text(title))).toList();
      for (var i = 1; i < titles.length; i++) {
        expect(titles[i], greaterThan(titles[i - 1]));
      }
      expect(find.byType(StudentListCard), findsNWidgets(4));
      final rows = tester
          .widgetList<StudentListRow>(find.byType(StudentListRow))
          .toList();
      expect(rows.map((row) => row.title), [
        'First day on the VMC',
        'Which course fits you?',
        'AutoCAD',
        'Demo class',
      ]);
      // A course: its price, what it is, how long, its next batch; Join.
      expect(rows[2].lines, [
        '₹18500',
        '2D and 3D drafting',
        '3 months',
        'Faridabad · 07/12/2026 · Mon, Wed, Fri 10:00–12:00',
      ]);
      expect(rows[2].end, isA<TextButton>());
      // A visit: when, and its state as the yellow pill.
      expect(rows[3].lines, ['05/12/2026']);
      expect(pillTone(tester, 'Approved'), StudentPillTone.good);

      // Book: the outline pill under the parts, no floating button and no
      // fade on this screen.
      final book = find.ancestor(
        of: find.text('Book'),
        matching: find.bySubtype<OutlinedButton>(),
      );
      expect(book, findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(StudentFadeButton), findsNothing);
      await tester.scrollUntilVisible(book, 200);
      expect(topOf(tester, book), greaterThan(titles.last));
    });

    testWidgets('a lecture opens where it plays and is marked watched', (
      tester,
    ) async {
      final launches = recordLaunches(tester);
      final api = await openModule(tester, const VisitorScreen(), _api());
      await tester.tap(find.text('First day on the VMC'));
      await tester.pumpAndSettle();
      expect(launches, ['https://www.youtube.com/watch?v=abc123']);
      expect(api.bodiesTo('/v1/visitor/lectures/l1/watched'), hasLength(1));
    });

    testWidgets('Book opens the booking form: its fields with their labels '
        'above, Book waiting for a time; Cancel books nothing', (tester) async {
      final api = await openModule(tester, const VisitorScreen(), _api());
      await tester.scrollUntilVisible(find.text('Book'), 200);
      await tester.tap(find.text('Book'));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleDialog), findsOneWidget);
      expect(find.text('Book a visit'), findsOneWidget);
      for (final label in ['Kind', 'Centre', 'When']) {
        expect(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(StudentField),
          ),
          findsOneWidget,
          reason: label,
        );
      }
      final confirm = tester.widget<FilledButton>(
        find.descendant(
          of: find.byType(ModuleDialog),
          matching: find.byType(FilledButton),
        ),
      );
      expect(confirm.onPressed, isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleDialog), findsNothing);
      expect(api.bodiesTo(_visits), isEmpty);
    });

    testWidgets('with no centre to book at, Book waits', (tester) async {
      await openModule(
        tester,
        const VisitorScreen(),
        _api(branches: const ModuleReply.ok({'branches': <Object>[]})),
      );
      await tester.scrollUntilVisible(find.text('Book'), 200);
      final book = tester.widget<OutlinedButton>(
        find.ancestor(
          of: find.text('Book'),
          matching: find.bySubtype<OutlinedButton>(),
        ),
      );
      expect(book.onPressed, isNull);
    });

    testWidgets('a part with nothing in it is left out; with nothing at all '
        'the empty state keeps Book', (tester) async {
      await openModule(
        tester,
        const VisitorScreen(),
        _api(
          lectures: _nothing,
          quizzes: _nothing,
          visits: _nothing,
          courses: _nothing,
        ),
      );
      expect(find.byType(StudentEmptyState), findsOneWidget);
      expect(find.text('Nothing here yet'), findsOneWidget);
      expect(find.text('Book'), findsOneWidget);
      expect(find.text('Free lectures'), findsNothing);
    });

    testWidgets('grey blocks while it loads, never a spinner; a refusal shows '
        'the error state and Try again reads again', (tester) async {
      final hold = Completer<void>();
      final api = await openModule(
        tester,
        const VisitorScreen(),
        _api(
          lectures: ModuleReply.refused(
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

      api.replies[_lectures] = const ModuleReply.ok(_lectureList);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(api.readsOf(_lectures), 2);
      expect(find.text('First day on the VMC'), findsOneWidget);
    });

    for (final look in PageLook.values) {
      testWidgets('fits: ${look.label}', (tester) async {
        await openModule(tester, const VisitorScreen(), _api(), look: look);
        await expectPageFits(tester, look);
      });
    }

    testWidgets('the booking form at 3x in Hindi with the keyboard up: the '
        'whole form scrolls, nothing overflows', (tester) async {
      await openModule(
        tester,
        const VisitorScreen(),
        _api(),
        look: PageLook.hindiLarge,
      );
      tester.view.viewInsets = const FakeViewPadding(
        bottom: PageLook.keyboardHeight,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.scrollUntilVisible(find.text('बुक'), 200);
      await tester.tap(find.text('बुक'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final scroll = find.descendant(
        of: find.byType(ModuleDialog),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll.first).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(wordsSplitOnScreen(tester), isEmpty);
      expect(find.text('रद्द'), findsOneWidget);
    });
  });

  group('a visitor quiz', () {
    Future<ModuleApi> openQuiz(
      WidgetTester tester, {
      ModuleApi? api,
      PageLook look = PageLook.phone,
      bool settle = true,
    }) => openModule(
      tester,
      const VisitorQuizScreen(id: 'q1', title: 'Which course fits you?'),
      api ?? _api(),
      look: look,
      settle: settle,
    );

    testWidgets('each prompt over its answers as radio rows in one card, '
        'Submit as the one fade under them', (tester) async {
      await openQuiz(tester);
      expect(find.text('What do you like to do?'), findsOneWidget);
      final rows = tester
          .widgetList<StudentRadioRow>(find.byType(StudentRadioRow))
          .toList();
      expect(rows.map((row) => row.title), ['Run machines', 'Make drawings']);
      expect(rows.every((row) => !row.selected), isTrue);
      expect(find.byType(StudentListCard), findsOneWidget);
      expect(find.byType(StudentFadeButton), findsOneWidget);
      expect(
        topOf(tester, find.text('Make drawings')),
        lessThan(topOf(tester, find.byType(StudentFadeButton))),
      );
    });

    testWidgets('a tap chooses an answer; Submit sends it, then the score '
        'and the suggested course show', (tester) async {
      final semantics = tester.ensureSemantics();
      final api = _api();
      api.writeReplies['/v1/visitor/quizzes/q1/attempts'] =
          const ModuleReply.ok({
            'score': 1,
            'max_score': 1,
            'suggested_course': {
              'id': 'c1',
              'name': 'AutoCAD',
              'price_paise': 1850000,
            },
          });
      await openQuiz(tester, api: api);
      await tester.tap(find.text('Make drawings'));
      await tester.pump();
      expect(
        tester
            .widget<StudentRadioRow>(
              find.ancestor(
                of: find.text('Make drawings'),
                matching: find.byType(StudentRadioRow),
              ),
            )
            .selected,
        isTrue,
      );
      expect(
        tester.getSemantics(find.byType(StudentRadioRow).last),
        matchesSemantics(
          label: 'Make drawings',
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.byType(StudentFadeButton));
      await tester.pumpAndSettle();
      expect(api.bodiesTo('/v1/visitor/quizzes/q1/attempts'), [
        {
          'answers': {'a': 'y'},
        },
      ]);
      expect(find.text('Score: 1/1'), findsOneWidget);
      expect(find.text('A course for you'), findsOneWidget);
      expect(find.text('AutoCAD · ₹18500'), findsOneWidget);
      expect(find.text('Join this course'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('grey blocks while the quiz loads; a refusal is the error '
        'state, and Try again reads it again', (tester) async {
      final hold = Completer<void>();
      final api = _api(
        quiz: ModuleReply.refused(const TimeoutFailure(), hold: hold),
      );
      await openQuiz(tester, api: api, settle: false);
      expect(find.byType(SkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byType(StudentErrorState), findsOneWidget);
      api.replies[_quiz] = const ModuleReply.ok(_quizBody);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(api.readsOf(_quiz), 2);
      expect(find.text('What do you like to do?'), findsOneWidget);
    });

    for (final look in PageLook.values) {
      testWidgets('fits: ${look.label}', (tester) async {
        await openQuiz(tester, look: look);
        await expectPageFits(tester, look);
      });
    }
  });
}
