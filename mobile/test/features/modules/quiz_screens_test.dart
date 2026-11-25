import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/learning_quizzes.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_form.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _questions = [
  {
    'id': 'q1',
    'prompt': 'Which view shows the top of a part?',
    'options': [
      {'key': 'a', 'text': 'Plan'},
      {'key': 'b', 'text': 'Elevation'},
    ],
  },
];

const _daily = {
  'date': '2026-11-25',
  'available': true,
  'answered': false,
  'score': null,
  'max_score': null,
  'questions': _questions,
};

const _start = '/v1/quizzes/mock/attempts';
const _role = {'id': 'r1', 'name': 'CNC operator'};

/// A started attempt whose deadline is [left] from now.
Map<String, dynamic> _attempt(Duration left) => {
  'attempt_id': 'att1',
  'deadline_at': DateTime.now().toUtc().add(left).toIso8601String(),
  'questions': _questions,
};

/// student_app #102, the quizzes' rvm-ds@1 template pass: each prompt over
/// its answers as radio rows in one card, Send answers as the one fade;
/// the score as the h2 once there is one. The mock interview keeps its
/// countdown (in the h2's place, figures of one width) and sends the
/// answers itself at the deadline; grey blocks while it starts, never a
/// spinner, and a refused start is the error state with Try again.
void main() {
  setUpAll(loadBundledFonts);

  group('the quiz of the day', () {
    testWidgets('the line, then the prompt over radio rows; Send answers '
        'waits for every answer, then sends them and shows the score', (
      tester,
    ) async {
      final api = ModuleApi({});
      api.writeReplies['/v1/quizzes/daily/submit'] = const ModuleReply.ok({
        'score': 1,
        'max_score': 1,
        'answers': {'q1': 'a'},
        'late': false,
      });
      await openModule(tester, const DailyQuizScreen(quiz: _daily), api);
      expect(find.text('Answer every question, then send.'), findsOneWidget);
      expect(find.text('Which view shows the top of a part?'), findsOneWidget);
      expect(find.byType(StudentListCard), findsOneWidget);
      expect(find.byType(StudentRadioRow), findsNWidgets(2));
      final send = find.byType(StudentFadeButton);
      expect(send, findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      await tester.tap(find.text('Plan'));
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(api.bodiesTo('/v1/quizzes/daily/submit'), [
        {
          'answers': {'q1': 'a'},
        },
      ]);
      expect(find.text('Score: 1/1'), findsOneWidget);
      expect(tester.widget<Text>(find.text('Score: 1/1')).style?.fontSize, 22);
      expect(find.byType(StudentFadeButton), findsNothing);
      // The right answer is ticked; the answers no longer change.
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(
        tester
            .widgetList<StudentRadioRow>(find.byType(StudentRadioRow))
            .every((row) => row.onTap == null),
        isTrue,
      );
    });

    testWidgets('no quiz today: the empty state', (tester) async {
      await openModule(
        tester,
        const DailyQuizScreen(quiz: {'available': false}),
        ModuleApi({}),
      );
      expect(find.byType(StudentEmptyState), findsOneWidget);
      expect(find.text('There is no quiz today.'), findsOneWidget);
    });

    for (final look in PageLook.values) {
      testWidgets('fits: ${look.label}', (tester) async {
        await openModule(
          tester,
          const DailyQuizScreen(quiz: _daily),
          ModuleApi({}),
          look: look,
        );
        await expectPageFits(tester, look);
      });
    }
  });

  group('the mock interview', () {
    Future<ModuleApi> open(
      WidgetTester tester, {
      ModuleReply? start,
      PageLook look = PageLook.phone,
      bool settle = true,
    }) {
      final api = ModuleApi({});
      api.writeReplies[_start] =
          start ?? ModuleReply.ok(_attempt(const Duration(minutes: 10)));
      return openModule(
        tester,
        const MockQuizScreen(role: _role),
        api,
        look: look,
        settle: settle,
      );
    }

    testWidgets('grey blocks while the attempt starts, never a spinner', (
      tester,
    ) async {
      final hold = Completer<void>();
      await open(
        tester,
        start: ModuleReply.ok(
          _attempt(const Duration(minutes: 10)),
          hold: hold,
        ),
        settle: false,
      );
      expect(find.byType(SkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonList), findsNothing);
      expect(find.byType(StudentRadioRow), findsNWidgets(2));
    });

    testWidgets('the time left in the h2\'s place, counting down, in figures '
        'of one width; Send answers is the one fade', (tester) async {
      await open(tester);
      final clock = find.textContaining('Time left: ');
      expect(clock, findsOneWidget);
      final shown = tester.widget<Text>(clock).data!;
      expect(shown, matches(RegExp(r'^Time left: (09:5\d|10:00)$')));
      final style = tester.widget<Text>(clock).style!;
      expect(style.fontSize, 22);
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(find.byType(StudentFadeButton), findsOneWidget);
      // The clock is above the first question.
      expect(
        topOf(tester, clock),
        lessThan(
          topOf(tester, find.text('Which view shows the top of a part?')),
        ),
      );
    });

    testWidgets('at the deadline it sends the answers itself and shows the '
        'score', (tester) async {
      final api = await open(
        tester,
        start: ModuleReply.ok(_attempt(const Duration(seconds: -1))),
      );
      api.writeReplies['/v1/quizzes/attempts/att1/submit'] =
          const ModuleReply.ok({'score': 0, 'max_score': 1, 'late': false});
      expect(find.text('Time left: 00:00'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(api.bodiesTo('/v1/quizzes/attempts/att1/submit'), [
        {'answers': <String, String>{}},
      ]);
      expect(find.text('Score: 0/1'), findsOneWidget);
      expect(find.textContaining('Time left'), findsNothing);
    });

    testWidgets('a refused start: the error state, and Try again starts it '
        'again', (tester) async {
      final api = await open(
        tester,
        start: const ModuleReply.refused(NoConnectionFailure()),
      );
      expect(find.byType(StudentErrorState), findsOneWidget);
      expect(find.byType(SkeletonList), findsNothing);
      api.writeReplies[_start] = ModuleReply.ok(
        _attempt(const Duration(minutes: 10)),
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(api.bodiesTo(_start), hasLength(2));
      expect(find.byType(StudentRadioRow), findsNWidgets(2));
    });

    for (final look in PageLook.values) {
      testWidgets('fits: ${look.label}', (tester) async {
        await open(tester, look: look);
        await expectPageFits(tester, look);
      });
    }
  });
}
