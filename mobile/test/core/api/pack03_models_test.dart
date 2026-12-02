import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';

/// Contract 0.42.0's new fields, and the rule that a missing field is null
/// (the app never invents one) and never crashes the parser.
void main() {
  test(
    'Admission parses the date, email and batch; missing ones stay null',
    () {
      final withDetails = Admission.fromJson({
        'admission_number': 'RVM-1',
        'name': 'Asha',
        'courses': ['AutoCAD'],
        'branch': {'id': 1, 'name': 'Faridabad'},
        'date_of_admission': '2026-11-14',
        'email': 'asha@example.org',
        'batch': {
          'id': 'b1',
          'name': 'VMC Morning 14',
          'start_date': '2026-11-16',
          'end_date': null,
        },
        'paid_figures': 'current',
        'total_fees_paise': 100,
        'total_paid_paise': 50,
        'remaining_due_paise': 50,
        'plan': <Object>[],
      });
      expect(withDetails.dateOfAdmission, DateTime.utc(2026, 11, 14));
      expect(withDetails.email, 'asha@example.org');
      expect(withDetails.batch?.name, 'VMC Morning 14');
      expect(withDetails.batch?.startDate, DateTime.utc(2026, 11, 16));
      expect(withDetails.batch?.endDate, isNull);

      final bare = Admission.fromJson({
        'admission_number': 'RVM-2',
        'name': 'Ravi',
        'courses': <Object>[],
        'branch': {'id': 2, 'name': 'Pune'},
        'paid_figures': 'legacy',
        'total_fees_paise': 0,
        'remaining_due_paise': 0,
        'plan': <Object>[],
      });
      expect(bare.dateOfAdmission, isNull);
      expect(bare.email, isNull);
      expect(bare.batch, isNull);
    },
  );

  test('TodayClass parses the batch, mode, join fields and minutes', () {
    final session = TodayClass.fromJson({
      'date': '2026-12-01',
      'batch_id': 'b1',
      'start_time': '10:00',
      'end_time': '12:00',
      'faculty_name': 'Ravi',
      'courses': ['AutoCAD'],
      'batch_name': 'CAD Mon-Wed-Fri',
      'mode': 'hybrid',
      'can_join': true,
      'join_reason': null,
      'join_link': 'https://meet.example.org/abc',
      'starts_in_min': 15,
    });
    expect(session.batchName, 'CAD Mon-Wed-Fri');
    expect(session.mode, 'hybrid');
    expect(session.canJoin, isTrue);
    expect(session.joinReason, isNull);
    expect(session.joinUri, Uri.parse('https://meet.example.org/abc'));
    expect(session.startsInMin, 15);

    final bare = TodayClass.fromJson({'date': '2026-12-01', 'batch_id': 'b2'});
    expect(bare.batchName, isNull);
    expect(bare.mode, isNull);
    expect(bare.canJoin, isFalse);
    expect(bare.joinReason, isNull);
    expect(bare.joinLink, isNull);
    expect(bare.joinUri, isNull);
    expect(bare.startsInMin, isNull);
  });

  test('a join reason never becomes a link on the phone', () {
    final session = TodayClass.fromJson({
      'batch_id': 'b1',
      'can_join': false,
      'join_reason': 'fee_hold',
      'join_link': 'https://meet.example.org/abc',
    });
    expect(session.joinUri, isNull);
    expect(session.joinReason, 'fee_hold');
  });

  test('CoinSummary and Leaderboard parse, and missing parts stay null', () {
    final coins = CoinSummary.fromJson({
      'balance': 1240,
      'level': 3,
      'level_name': 'Gold',
      'next_level_points': 260,
      'streak': {'days': 6, 'today_answered': true, 'today_correct': false},
      'ledger': [
        {
          'id': 'l1',
          'reason': 'daily_quiz',
          'points': 10,
          'created_at': '2026-12-01T10:00:00Z',
        },
      ],
    });
    expect(coins.balance, 1240);
    expect(coins.levelName, 'Gold');
    expect(coins.nextLevelPoints, 260);
    expect(coins.streak?.days, 6);
    expect(coins.streak?.todayAnswered, isTrue);
    expect(coins.ledger.single.reason, 'daily_quiz');
    expect(coins.ledger.single.createdAt, isNotNull);

    final empty = CoinSummary.fromJson(<String, dynamic>{});
    expect(empty.balance, 0);
    expect(empty.nextLevelPoints, isNull);
    expect(empty.streak, isNull);
    expect(empty.ledger, isEmpty);

    final board = Leaderboard.fromJson({
      'week_start': '2026-12-01',
      'batch': {'id': 'b1', 'name': 'VMC Morning 14'},
      'rows': [
        {'rank': 1, 'name': 'Deepak', 'points': 1610, 'is_me': false},
        {'rank': 2, 'name': 'Aman', 'points': 1240, 'is_me': true},
      ],
      'me': {'rank': 2, 'points': 1240},
    });
    expect(board.weekStart, DateTime.utc(2026, 12, 1));
    expect(board.batch?.name, 'VMC Morning 14');
    expect(board.rows, hasLength(2));
    expect(board.rows.last.isMe, isTrue);
    expect(board.me?.rank, 2);

    final noBoard = Leaderboard.fromJson(<String, dynamic>{});
    expect(noBoard.batch, isNull);
    expect(noBoard.me, isNull);
    expect(noBoard.rows, isEmpty);
  });

  test('PublicCourse uses the short name, else the name, and its family', () {
    final course = PublicCourse.fromJson({
      'id': 'c1',
      'name': 'CNC and VMC',
      'short_name': 'CNC + VMC',
      'price_paise': 2400000,
      'family': 'machining',
      'family_name': 'Machining',
      'next_batches': [
        {'branch': 'Faridabad', 'start_date': '2026-12-07'},
      ],
    });
    expect(course.label, 'CNC + VMC');
    expect(course.familyLabel, 'Machining');
    expect(course.nextBatches.single.startDate, '2026-12-07');

    final bare = PublicCourse.fromJson({'id': 'c2', 'name': 'AutoCAD'});
    expect(bare.label, 'AutoCAD');
    expect(bare.familyLabel, isNull);
    expect(bare.pricePaise, 0);
    expect(bare.nextBatches, isEmpty);
  });
}
