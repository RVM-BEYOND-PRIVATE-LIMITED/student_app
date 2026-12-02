import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/modules/community_tab.dart';
import 'package:rvm_student/features/modules/learn_tab.dart';
import 'package:rvm_student/injection.dart';

import '../../support/screen.dart';

class _FakeApi extends StudentApi {
  _FakeApi(this.answers) : super(Dio());

  final Map<String, Object> answers;

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async {
    final value = answers[path];
    if (value is Failure) return (null, value);
    if (value is Map<String, dynamic>) return (value, null);
    return (<String, dynamic>{}, null);
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  Map<String, Object> answers,
) async {
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(_FakeApi(answers));
  await tester.pumpWidget(localized(Scaffold(body: screen)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Learn: the pack hero with the three tabs and video counts', (
    tester,
  ) async {
    await _pump(tester, const LearnTab(), {
      '/v1/me/videos': {
        'videos': [
          {
            'id': 'v1',
            'title': 'Sketch constraints',
            'module_name': 'Module 1',
            'duration_s': 900,
            'views_left': 1,
            'locked_reason': null,
            'last_position_s': null,
          },
          {
            'id': 'v2',
            'title': 'Dimensions',
            'module_name': 'Module 1',
            'duration_s': 600,
            'views_left': 0,
            'locked_reason': null,
            'last_position_s': 120,
          },
        ],
      },
      '/v1/me/test-scores': {
        'overall_pct': 78,
        'courses': <Object>[],
        'tests': <Object>[],
      },
      '/v1/interview-packs': {'roles': <Object>[]},
      '/v1/quizzes/daily': {'available': false, 'questions': <Object>[]},
      '/v1/quizzes/mock/roles': {'roles': <Object>[]},
    });
    expect(find.text('Learn'), findsOneWidget);
    expect(find.text('Videos'), findsOneWidget);
    expect(find.text('Tests'), findsOneWidget);
    expect(find.text('Interview prep'), findsOneWidget);
    expect(find.text('Watched'), findsOneWidget);
    expect(find.text('Left to watch'), findsOneWidget);
    expect(find.text('Sketch constraints'), findsOneWidget);

    await tester.tap(find.text('Tests'));
    await tester.pumpAndSettle();
    expect(find.text('All my marks'), findsOneWidget);
  });

  testWidgets('Community: the tagline, the group chips and the feed', (
    tester,
  ) async {
    await _pump(tester, const CommunityTab(), {
      '/v1/community/groups': {
        'groups': [
          {'id': 'g1', 'kind': 'course', 'name': 'CNC and VMC'},
          {'id': 'g2', 'kind': 'branch', 'name': 'Faridabad'},
        ],
      },
      '/v1/community/groups/g1/posts': {
        'posts': [
          {
            'id': 'p1',
            'author': 'Asha · AutoCAD · Faridabad',
            'mine': false,
            'body': 'Which day suits everyone for a revision session?',
            'created_at': '2026-12-01T10:00:00Z',
            'comment_count': 2,
            'reaction_count': 5,
            'reacted': false,
            'hidden': false,
          },
        ],
        'next': null,
      },
    });
    expect(find.text('Apne bhaichare se judiye'), findsOneWidget);
    expect(find.text('CNC and VMC'), findsWidgets);
    expect(find.text('Faridabad'), findsWidgets);
    expect(
      find.text('Which day suits everyone for a revision session?'),
      findsOneWidget,
    );
  });
}
