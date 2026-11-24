import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/features/modules/other_modules_screens.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/widgets/fade_button.dart';

import '../../support/screen.dart';

/// Answers GETs from [replies] by path; anything else is an empty object.
class _FakeApi extends StudentApi {
  _FakeApi(this.replies) : super(Dio());

  final Map<String, Map<String, dynamic>> replies;

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async => (replies[path] ?? const <String, dynamic>{}, null);

  @override
  Future<Map<String, dynamic>> getJson(String path) async =>
      replies[path] ?? const <String, dynamic>{};
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  Map<String, Map<String, dynamic>> replies,
) async {
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(_FakeApi(replies));
  await tester.pumpWidget(localized(screen));
  await tester.pumpAndSettle();
}

/// The fade button whose label is [label].
Finder _fadeWith(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byType(StudentFadeButton),
);

final _complaints = {
  '/v1/me/complaints': {
    'complaints': [
      for (var i = 1; i <= 8; i++)
        {
          'id': 'c$i',
          'ref': 'CMP-$i',
          'category_name': 'Classes',
          'description': 'The lab was closed.',
          'status': 'open',
        },
    ],
  },
};

void main() {
  group('one fade button, on the main action (rvm-ds@1, #102)', () {
    testWidgets('Complaints: New, under the list, covering no row', (
      tester,
    ) async {
      useSurface(tester, const Size(360, 640));
      await _pump(tester, const ComplaintsScreen(), _complaints);

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(StudentFadeButton), findsOneWidget);
      expect(_fadeWith('New'), findsOneWidget);

      // The list ends above the button: its last row, scrolled to, is
      // fully above it.
      await tester.scrollUntilVisible(find.text('CMP-8 · Classes'), 200);
      await tester.pumpAndSettle();
      final button = tester.getRect(find.byType(StudentFadeButton));
      final list = tester.getRect(find.byType(ListView));
      expect(list.bottom, lessThanOrEqualTo(button.top));
      expect(
        tester.getRect(find.text('CMP-8 · Classes')).bottom,
        lessThanOrEqualTo(button.top),
      );
    });

    testWidgets('Complaints at 320 x 568, three times text, in Hindi', (
      tester,
    ) async {
      useSurface(tester, const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await getIt.reset();
      addTearDown(getIt.reset);
      getIt.registerSingleton<StudentApi>(_FakeApi(_complaints));
      await tester.pumpWidget(
        localized(const ComplaintsScreen(), locale: hindi),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(_fadeWith('नई'), findsOneWidget);
      expect(
        tester.getSize(find.byType(StudentFadeButton)).height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('a visitor quiz: Submit', (tester) async {
      await _pump(tester, const VisitorScreen(), {
        '/v1/visitor/quizzes': {
          'quizzes': [
            {'id': 'q1', 'title': 'Which course fits you?'},
          ],
        },
        '/v1/visitor/quizzes/q1': {
          'questions': [
            {
              'id': 'a',
              'prompt': 'What do you like?',
              'options': [
                {'key': 'x', 'label': 'Machines'},
                {'key': 'y', 'label': 'Drawings'},
              ],
            },
          ],
        },
      });
      await tester.scrollUntilVisible(
        find.text('Which course fits you?'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Which course fits you?'));
      await tester.pumpAndSettle();

      expect(find.text('What do you like?'), findsOneWidget);
      expect(find.byType(StudentFadeButton), findsOneWidget);
      expect(_fadeWith('Submit'), findsOneWidget);
    });

    testWidgets('Fees: only the instalment due first wears the fade', (
      tester,
    ) async {
      useSurface(tester, smallPhone);
      await _pump(tester, const FeesScreen(), {
        '/v1/me/fees': {
          'total_paise': 1500000,
          'paid_paise': 0,
          'due_paise': 1500000,
          'plan': [
            // Listed out of date order on purpose.
            {
              'due_date': '2027-01-05',
              'amount_paise': 500000,
              'balance_due_paise': 500000,
              'status': 'pending',
            },
            {
              'due_date': '2026-11-05',
              'amount_paise': 500000,
              'balance_due_paise': 0,
              'status': 'paid',
            },
            {
              'due_date': '2026-12-05',
              'amount_paise': 500000,
              'balance_due_paise': 500000,
              'status': 'pending',
            },
          ],
        },
        '/v1/me/receipts': {'receipts': <Object>[]},
      });

      expect(tester.takeException(), isNull);
      // Two unpaid instalments, two Pay buttons, one fade.
      expect(find.text('Pay'), findsNWidgets(2));
      expect(find.byType(StudentFadeButton), findsOneWidget);
      final fade = tester.getRect(find.byType(StudentFadeButton));
      final december = tester.getRect(find.text('2026-12-05'));
      final january = tester.getRect(find.text('2027-01-05'));
      // On December's row, not January's.
      expect(fade.center.dy, closeTo(december.center.dy, 30));
      expect((fade.center.dy - january.center.dy).abs(), greaterThan(30));
    });
  });
}
