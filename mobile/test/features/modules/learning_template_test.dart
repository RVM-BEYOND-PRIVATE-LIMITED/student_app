import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/other_modules_screens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_list.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _classes = '/v1/me/online-classes';
const _videos = '/v1/me/videos';
const _scores = '/v1/me/test-scores';
const _packs = '/v1/interview-packs';
const _daily = '/v1/quizzes/daily';
const _mock = '/v1/quizzes/mock/roles';

const _off = ModuleReply.refused(
  ServerFailure.status(503, code: 'MODULE_OFF', message: 'off'),
);

const _classList = {
  'classes': [
    {
      'id': 'k1',
      'batch_name': 'AutoCAD morning',
      'date': '2026-12-01',
      'start': '10:00',
      'end': '11:00',
      'status': 'scheduled',
      'can_join': true,
      'link': 'https://meet.example/k1',
      'reason': null,
    },
    {
      'id': 'k2',
      'batch_name': 'AutoCAD evening',
      'date': '2026-12-02',
      'start': '18:00',
      'end': '19:00',
      'status': 'scheduled',
      'can_join': false,
      'link': null,
      'reason': 'fee_hold',
    },
  ],
};

const _videoList = {
  'videos': [
    {
      'id': 'v1',
      'title': 'Sketch constraints',
      'views_left': 2,
      'locked_reason': null,
    },
    {
      'id': 'v2',
      'title': 'Dimensions',
      'views_left': 0,
      'locked_reason': 'FEE_PENDING',
    },
  ],
};

const _scoreList = {
  'overall_pct': 82,
  'courses': [
    {'name': 'AutoCAD', 'score_pct': 82, 'tests': 3},
  ],
  'tests': [
    {'module_name': 'Sketching', 'marks': 18, 'max_marks': 20},
  ],
};

const _packList = {
  'roles': [
    {
      'name': 'CNC operator',
      'packs': [
        {'id': 'pk1', 'title': 'Questions and answers'},
      ],
    },
  ],
};

const _dailyQuiz = {
  'available': true,
  'answered': false,
  'questions': <Object>[],
};

const _mockRoles = {
  'roles': [
    {'id': 'r1', 'name': 'CNC operator'},
  ],
};

ModuleApi _api([Map<String, ModuleReply> changes = const {}]) => ModuleApi({
  _classes: const ModuleReply.ok(_classList),
  _videos: const ModuleReply.ok(_videoList),
  _scores: const ModuleReply.ok(_scoreList),
  _packs: const ModuleReply.ok(_packList),
  _daily: const ModuleReply.ok(_dailyQuiz),
  _mock: const ModuleReply.ok(_mockRoles),
  ...changes,
});

/// student_app #102, Learning's rvm-ds@1 template pass: each part its
/// title (h3) over its rows in one card, in today's order; a class's Join
/// as the dark pill, a fee hold as the plain pill (as a locked video's
/// reason); a part that could not be read says why under its title with
/// Try again; every part off is the empty state with Check again.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the parts in today\'s order, each its rows in one card', (
    tester,
  ) async {
    await openModule(tester, const LearningScreen(), _api());

    final titles = [
      'Online classes',
      'Videos',
      'Test scores',
      'Interview packs',
      'Quiz of the day',
      'Mock interview',
    ];
    for (var i = 1; i < titles.length; i++) {
      expect(
        topOf(tester, find.text(titles[i])),
        greaterThan(topOf(tester, find.text(titles[i - 1]))),
        reason: titles[i],
      );
    }
    expect(find.byType(StudentListCard), findsNWidgets(6));
    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .toList();
    expect(rows.map((row) => row.title), [
      'AutoCAD morning · 01/12/2026',
      'AutoCAD evening · 02/12/2026',
      'Sketch constraints',
      'Dimensions',
      'Overall: 82%',
      'AutoCAD · 82% · 3 tests',
      'Sketching · 18/20',
      'CNC operator · Questions and answers',
      'Answer today\'s quiz',
      'CNC operator',
    ]);
    expect(rows.first.lines, ['10:00–11:00 · Scheduled']);
    expect(rows[2].lines, ['Views left: 2']);
    // No fade on Learning: its actions are rows and dark pills.
    expect(find.byType(StudentFadeButton), findsNothing);
  });

  testWidgets('a class that can be joined: Join as the dark pill, which '
      'opens the class; a fee hold: the plain pill and Pay fees', (
    tester,
  ) async {
    await openModule(tester, const LearningScreen(), _api(), routes: ['/fees']);
    final join = find.ancestor(
      of: find.text('Join'),
      matching: find.bySubtype<FilledButton>(),
    );
    expect(join, findsOneWidget);
    // One look for both fee holds: the class's and a video's.
    expect(pillTone(tester, 'Fees are on hold.'), StudentPillTone.neutral);
    expect(pillTone(tester, 'Fees pending'), StudentPillTone.neutral);
    await tester.tap(find.text('Pay fees'));
    await tester.pumpAndSettle();
    expect(find.text('/fees'), findsOneWidget);
  });

  testWidgets('a locked video shows why as its pill', (tester) async {
    await openModule(tester, const LearningScreen(), _api());
    expect(pillTone(tester, 'Fees pending'), StudentPillTone.neutral);
    final row = tester.widget<StudentListRow>(
      find.ancestor(
        of: find.text('Dimensions'),
        matching: find.byType(StudentListRow),
      ),
    );
    expect(row.onTap, isNotNull);
  });

  testWidgets('a part that could not be read says why under its title, with '
      'Try again, which reads Learning again', (tester) async {
    final api = await openModule(
      tester,
      const LearningScreen(),
      _api({
        _scores: const ModuleReply.refused(
          BadResponseFailure('x', statusCode: 409, code: 'NOT_LINKED'),
        ),
      }),
    );
    final line = find.text('Link your account to your admission first.');
    expect(line, findsOneWidget);
    expect(
      topOf(tester, line),
      greaterThan(topOf(tester, find.text('Test scores'))),
    );
    // Not linked yet is about the student: a retry now cannot change it,
    // so Try again is the text button, not the error's dark pill.
    expect(
      find.ancestor(
        of: find.text('Try again'),
        matching: find.bySubtype<TextButton>(),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.text('Try again'),
        matching: find.bySubtype<FilledButton>(),
      ),
      findsNothing,
    );
    api.replies[_scores] = const ModuleReply.ok(_scoreList);
    await tester.ensureVisible(find.text('Try again'));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_scores), 2);
    expect(find.text('Overall: 82%'), findsOneWidget);
  });

  testWidgets('a part the server could not answer: Try again as the dark '
      'pill; interview prep not open to a visitor yet: the text button', (
    tester,
  ) async {
    const notEligible = ModuleReply.refused(
      BadResponseFailure('x', statusCode: 403, code: 'NOT_ELIGIBLE'),
    );
    await openModule(
      tester,
      const LearningScreen(),
      _api({
        _scores: const ModuleReply.refused(NoConnectionFailure()),
        _packs: notEligible,
        _daily: notEligible,
        _mock: notEligible,
      }),
    );
    Finder againIn(String heading, Finder button) => find.descendant(
      of: find.ancestor(
        of: find.text(heading),
        matching: find.byType(StudentStack),
      ),
      matching: find.ancestor(of: find.text('Try again'), matching: button),
    );
    expect(
      againIn('Test scores', find.bySubtype<FilledButton>()),
      findsOneWidget,
    );
    expect(
      find.text('Interview prep opens once you are a registered student.'),
      findsOneWidget,
    );
    expect(
      againIn('Interview packs', find.bySubtype<TextButton>()),
      findsOneWidget,
    );
    expect(
      againIn('Interview packs', find.bySubtype<FilledButton>()),
      findsNothing,
    );
  });

  testWidgets('every part off: the empty state, Check again as the outline '
      'pill, which reads again', (tester) async {
    final api = await openModule(
      tester,
      const LearningScreen(),
      _api({
        for (final path in [_classes, _videos, _scores, _packs, _daily, _mock])
          path: _off,
      }),
    );
    expect(find.byType(StudentEmptyState), findsOneWidget);
    expect(find.text('Learning is not open yet'), findsOneWidget);
    final again = find.ancestor(
      of: find.text('Check again'),
      matching: find.bySubtype<OutlinedButton>(),
    );
    await tester.tap(again);
    await tester.pumpAndSettle();
    expect(api.readsOf(_classes), 2);
  });

  testWidgets('grey blocks while it loads, never a spinner', (tester) async {
    final hold = Completer<void>();
    await openModule(
      tester,
      const LearningScreen(),
      _api({_classes: ModuleReply.ok(_classList, hold: hold)}),
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonList), findsNothing);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(tester, const LearningScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });

    testWidgets('fits with both kinds of Try again: ${look.label}', (
      tester,
    ) async {
      await openModule(
        tester,
        const LearningScreen(),
        _api({
          _classes: const ModuleReply.refused(NoConnectionFailure()),
          _scores: const ModuleReply.refused(
            BadResponseFailure('x', statusCode: 409, code: 'NOT_LINKED'),
          ),
        }),
        look: look,
      );
      await expectPageFits(tester, look);
    });
  }
}
