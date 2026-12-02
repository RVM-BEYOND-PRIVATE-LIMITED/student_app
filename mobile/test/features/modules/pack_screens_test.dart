import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/modules/pack_screens.dart';
import 'package:rvm_student/injection.dart';

import '../../support/screen.dart';

class _FakeApi extends StudentApi {
  _FakeApi(this.answers) : super(Dio());

  final Map<String, Object> answers;

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async {
    try {
      return (await getJson(path), null);
    } on Failure catch (failure) {
      return (null, failure);
    }
  }

  @override
  Future<Map<String, dynamic>> getJson(String path) async =>
      switch (answers[path]) {
        final Map<String, dynamic> data => data,
        final Failure failure => throw failure,
        _ => <String, dynamic>{},
      };
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  Map<String, Object> answers,
) async {
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(_FakeApi(answers));
  await tester.pumpWidget(localized(screen));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Courses: the server\'s name and price, no computed price', (
    tester,
  ) async {
    await _pump(tester, const CoursesScreen(), {
      '/v1/public/courses': {
        'courses': [
          {
            'id': 'c1',
            'name': 'AutoCAD',
            'price_paise': 950000,
            'summary': '2D and 3D drafting',
            'duration': '6 weeks',
            'next_batches': [
              {
                'branch': 'Faridabad',
                'start_date': '2026-12-07',
                'days': [1, 3],
                'start_time': '10:00',
                'end_time': '12:00',
              },
            ],
          },
        ],
      },
    });
    expect(find.text('All courses'), findsOneWidget);
    expect(find.text('AutoCAD'), findsOneWidget);
    expect(find.text('₹9,500'), findsOneWidget);
    expect(find.textContaining('Next batch'), findsOneWidget);
    // The design's long-course block sits above the real list.
    expect(find.text('7-month long course'), findsOneWidget);
    expect(find.text('₹65,000'), findsOneWidget);
    expect(find.text('See details'), findsOneWidget);
  });

  testWidgets('Courses: an empty list is the empty state', (tester) async {
    await _pump(tester, const CoursesScreen(), {
      '/v1/public/courses': {'courses': <Object>[]},
    });
    expect(find.text('No courses to show.'), findsOneWidget);
  });

  testWidgets('Test marks: course score and each module test', (tester) async {
    await _pump(tester, const TestMarksScreen(), {
      '/v1/me/test-scores': {
        'overall_pct': 78,
        'courses': <Object>[],
        'tests': [
          {
            'module_name': 'Drawing reading and GD&T',
            'test_date': '2026-11-07',
            'max_marks': 20,
            'marks': 15,
            'absent': false,
            'pct': 75,
          },
        ],
      },
    });
    expect(find.text('78'), findsOneWidget);
    expect(find.text('Course score'), findsOneWidget);
    expect(find.text('Drawing reading and GD&T'), findsOneWidget);
    expect(find.textContaining('15'), findsWidgets);
    expect(find.text('Practise with a mock quiz'), findsOneWidget);
  });

  testWidgets('Test marks: no tests yet', (tester) async {
    await _pump(tester, const TestMarksScreen(), {
      '/v1/me/test-scores': {
        'overall_pct': null,
        'courses': <Object>[],
        'tests': <Object>[],
      },
    });
    expect(find.text('No tests yet.'), findsOneWidget);
  });

  testWidgets('Interview prep: packs and mock roles from the server', (
    tester,
  ) async {
    await _pump(tester, const InterviewPrepScreen(), {
      '/v1/interview-packs': {
        'roles': [
          {
            'id': 'r1',
            'name': 'CNC Programmer',
            'packs': [
              {'id': 'p1', 'title': 'CNC basics', 'size_bytes': 4800},
            ],
          },
        ],
      },
      '/v1/quizzes/mock/roles': {
        'roles': [
          {'id': 'r1', 'name': 'CNC Programmer'},
        ],
      },
      '/v1/quizzes/daily': {
        'available': false,
        'answered': false,
        'questions': <Object>[],
      },
    });
    expect(find.text('Interview packs'), findsOneWidget);
    expect(find.text('CNC basics'), findsOneWidget);
    expect(find.text('Mock quizzes'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('Referral: the code and a masked friend', (tester) async {
    await _pump(tester, const ReferralScreen(), {
      '/v1/me/referral': {
        'code': 'RVMA2B3C4',
        'link': 'https://example.org/?ref=RVMA2B3C4',
        'referrals': {'applied': 1, 'joined': 1, 'rewarded': 1},
        'reward_paise': 100000,
        'friend_discount_paise': 100000,
        'items': [
          {
            'id': 'f1',
            'friend_phone_masked': '••••••3210',
            'status': 'rewarded',
            'applied_at': '2026-11-02T09:30:00Z',
            'reward': {'amount_paise': 100000, 'status': 'paid'},
          },
        ],
      },
    });
    expect(find.text('RVMA2B3C4'), findsOneWidget);
    expect(find.text('••••••3210'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Share on WhatsApp'), findsOneWidget);
  });

  testWidgets('Referral: no code yet is the empty state', (tester) async {
    await _pump(tester, const ReferralScreen(), {
      '/v1/me/referral': {'code': null},
    });
    expect(
      find.text('Your code comes once your admission is linked.'),
      findsOneWidget,
    );
  });

  testWidgets('Mock quiz launcher lists the roles', (tester) async {
    await _pump(tester, const MockQuizLauncherScreen(), {
      '/v1/quizzes/mock/roles': {
        'roles': [
          {'id': 'r1', 'name': 'CNC Programmer'},
          {'id': 'r2', 'name': 'CAD designer'},
        ],
      },
    });
    expect(find.text('CNC Programmer'), findsOneWidget);
    expect(find.text('CAD designer'), findsOneWidget);
  });

  testWidgets('Courses: family chips filter and a short name is used when '
      'the server sends one', (tester) async {
    await _pump(tester, const CoursesScreen(), {
      '/v1/public/courses': {
        'courses': [
          {
            'id': 'c1',
            'name': 'CNC and VMC',
            'short_name': 'CNC + VMC',
            'price_paise': 2400000,
            'family': 'machining',
            'family_name': 'Machining',
            'next_batches': <Object>[],
          },
          {
            'id': 'c2',
            'name': 'AutoCAD',
            'short_name': null,
            'price_paise': 950000,
            'family': 'design',
            'family_name': 'Design',
            'next_batches': <Object>[],
          },
        ],
      },
    });
    expect(find.widgetWithText(ChoiceChip, 'All'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Machining'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Design'), findsOneWidget);
    expect(find.text('CNC + VMC'), findsOneWidget);
    // A null short name falls back to the course's name.
    expect(find.text('AutoCAD'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Design'));
    await tester.pumpAndSettle();
    expect(find.text('AutoCAD'), findsOneWidget);
    expect(find.text('CNC + VMC'), findsNothing);
  });

  testWidgets('Test marks: "3 of 6", the per-course count and Coming up', (
    tester,
  ) async {
    await _pump(tester, const TestMarksScreen(), {
      '/v1/me/test-scores': {
        'tests_taken': 3,
        'tests_planned': 6,
        'overall_pct': 78,
        'courses': [
          {
            'course_id': 'c1',
            'name': 'AutoCAD',
            'score_pct': 80,
            'tests': 3,
            'tests_planned': 6,
          },
        ],
        'tests': [
          {
            'module_name': 'Drawing reading and GD&T',
            'test_date': '2026-11-07',
            'max_marks': 20,
            'marks': 15,
            'absent': false,
            'pct': 75,
          },
        ],
        'upcoming': [
          {
            'test_id': 't2',
            'course_id': 'c1',
            'course_name': 'AutoCAD',
            'module_name': 'VMC setting and offsets',
            'test_date': '2026-12-05',
            'max_marks': 50,
          },
        ],
      },
    });
    expect(find.text('3 of 6'), findsOneWidget);
    expect(find.text('By course'), findsOneWidget);
    expect(find.textContaining('80% · 3 of 6'), findsOneWidget);
    expect(find.text('Coming up'), findsOneWidget);
    expect(find.text('VMC setting and offsets'), findsOneWidget);
    expect(find.textContaining('AutoCAD ·'), findsOneWidget);
  });

  testWidgets('Interview prep: minutes, questions, attempts, the last result '
      'and Save for offline', (tester) async {
    await _pump(tester, const InterviewPrepScreen(), {
      '/v1/interview-packs': {
        'roles': [
          {
            'id': 'r1',
            'name': 'CNC Programmer',
            'packs': [
              {'id': 'p1', 'title': 'CNC basics', 'size_bytes': 4800},
            ],
          },
        ],
      },
      '/v1/quizzes/mock/roles': {
        'roles': [
          {
            'id': 'm1',
            'name': 'CNC Programmer',
            'question_count': 20,
            'minutes': 15,
            'attempts': 1,
            'last_attempt': {
              'id': 'a1',
              'score': 7,
              'max_score': 10,
              'pct': 70,
              'submitted_at': '2026-11-20T10:15:00Z',
            },
          },
        ],
      },
      '/v1/quizzes/daily': {
        'available': false,
        'answered': false,
        'questions': <Object>[],
      },
    });
    expect(find.text('20 questions · 15 min · 1 attempt'), findsOneWidget);
    expect(find.textContaining('Last: 7 of 10'), findsOneWidget);
    expect(find.text('See answers'), findsOneWidget);
    expect(find.byTooltip('Save for offline'), findsOneWidget);
  });
}
