import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/join/batch_choice_screen.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/widgets/fade_button.dart';

import '../../support/bundled_fonts.dart';
import '../../support/screen.dart';

class _FakeApi extends StudentApi {
  _FakeApi({this.emptyBatches = false}) : super(Dio());

  final bool emptyBatches;
  final writes = <Map<String, dynamic>>[];

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async => switch (path) {
    '/v1/me/batches' => (
      emptyBatches
          ? const {'batches': <Object>[]}
          : const {
              'batches': [
                {
                  'batch_id': 'b1',
                  'course': {'id': 'c1', 'name': 'VMC Programming'},
                  'start_date': '2026-12-07',
                  'end_date': '2027-02-28',
                  'days_of_week': ['Mon', 'Wed', 'Fri'],
                  'start_time': '10:00',
                  'end_time': '12:00',
                },
                {
                  'batch_id': 'b2',
                  'course': {'id': 'c1', 'name': 'VMC Programming'},
                  'start_date': '2026-12-14',
                  'end_date': '2027-03-01',
                  'days_of_week': ['Tue', 'Thu'],
                  'start_time': '14:00',
                  'end_time': '16:00',
                },
              ],
            },
      null,
    ),
    _ => (null, const NotFoundFailure()),
  };

  @override
  Future<(List<Branch>?, Failure?)> publicBranchesResult() async =>
      (const [Branch(id: 1, name: 'Faridabad', callNumber: '9811023231')], null);

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryPostJson(
    String path, [
    Object? body,
  ]) async {
    if (path == '/v1/me/batch-choices') {
      writes.add(asMap(body));
      return (const {'state': 'recorded'}, null);
    }
    return (null, const NotFoundFailure());
  }
}

void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the open batches show their course and timings, never a '
      'faculty name; Confirm sends the choice', (tester) async {
    useSurface(tester, const Size(390, 844));
    final api = _FakeApi();
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(api);

    await tester.pumpWidget(localized(const BatchChoiceScreen()));
    await tester.pumpAndSettle();

    expect(find.text('VMC Programming'), findsNWidgets(2));
    expect(find.textContaining('Mon, Wed, Fri'), findsOneWidget);
    expect(find.textContaining('10:00–12:00'), findsOneWidget);
    expect(find.text('Confirm batch'), findsOneWidget);

    await tester.tap(find.textContaining('Mon, Wed, Fri'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(StudentFadeButton, 'Confirm batch'));
    await tester.pumpAndSettle();

    expect(api.writes, [
      {'batch_id': 'b1', 'course_id': 'c1'},
    ]);
    expect(find.text('Seat taken.'), findsOneWidget);
  });

  testWidgets('no batch open is its own state and still offers the centre',
      (tester) async {
    useSurface(tester, const Size(390, 844));
    final api = _FakeApi(emptyBatches: true);
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(api);

    await tester.pumpWidget(localized(const BatchChoiceScreen()));
    await tester.pumpAndSettle();
    // The empty state is drawn with the centre's call beside it.
    expect(
      find.textContaining('No batch is open'),
      findsOneWidget,
    );
    expect(find.text('Call centre'), findsOneWidget);
  });
}
