import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/modules/coins_screen.dart';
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

Future<void> _pump(WidgetTester tester, Map<String, Object> answers) async {
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(_FakeApi(answers));
  await tester.pumpWidget(localized(const CoinsScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the balance, level, streak, earn list and this week\'s board', (
    tester,
  ) async {
    await _pump(tester, {
      '/v1/me/coins': {
        'balance': 1240,
        'level': 3,
        'level_name': 'Gold',
        'next_level_points': 260,
        'streak': {'days': 6, 'today_answered': true, 'today_correct': true},
        'ledger': [
          {
            'id': 'l1',
            'reason': 'daily_quiz',
            'points': 10,
            'created_at': '2026-12-01T10:00:00Z',
          },
          {
            'id': 'l2',
            'reason': 'best_answer',
            'points': 25,
            'created_at': '2026-11-30T10:00:00Z',
          },
        ],
      },
      '/v1/me/leaderboard': {
        'week_start': '2026-12-01',
        'batch': {'id': 'b1', 'name': 'VMC Morning 14'},
        'rows': [
          {'rank': 1, 'name': 'Deepak Yadav', 'points': 1610, 'is_me': false},
          {'rank': 2, 'name': 'Aman Verma', 'points': 1240, 'is_me': true},
        ],
        'me': {'rank': 2, 'points': 1240},
      },
    });

    expect(find.text('My coins'), findsOneWidget);
    expect(find.text('1240'), findsOneWidget);
    expect(find.text('Level 3 · Gold'), findsOneWidget);
    expect(find.text('Next level: 260 coins'), findsOneWidget);
    expect(find.text('6-day streak'), findsOneWidget);
    expect(find.text('How to earn'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('VMC Morning 14'), findsOneWidget);
    expect(find.text('1 · Deepak Yadav'), findsOneWidget);
    expect(find.text('2 · Aman Verma (you)'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Quiz of the day'), findsWidgets);
    expect(find.text('Best answer'), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);
    expect(find.text('+25'), findsOneWidget);
    expect(find.text('1 Dec'), findsOneWidget);
  });

  testWidgets('a balance alone is enough; missing leaderboard and level '
      'details are left out, not invented', (tester) async {
    await _pump(tester, {
      '/v1/me/coins': {
        'balance': 40,
        'level': 1,
        'level_name': 'Bronze',
        'ledger': <Object>[],
      },
      '/v1/me/leaderboard': {'rows': <Object>[]},
    });

    expect(tester.takeException(), isNull);
    expect(find.text('40'), findsOneWidget);
    expect(find.text('Level 1 · Bronze'), findsOneWidget);
    expect(find.textContaining('Next level'), findsNothing);
    expect(find.text('This week'), findsNothing);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No coin history yet.'), findsOneWidget);
  });

  testWidgets('a refused coins read shows the typed error with Try again', (
    tester,
  ) async {
    await _pump(tester, {
      '/v1/me/coins': const ServerFailure.status(
        503,
        code: 'SERVER_ERROR',
        message: 'Down',
      ),
      '/v1/me/leaderboard': const ServerFailure.status(
        503,
        code: 'SERVER_ERROR',
        message: 'Down',
      ),
    });
    expect(find.text('Try again'), findsOneWidget);
  });
}
