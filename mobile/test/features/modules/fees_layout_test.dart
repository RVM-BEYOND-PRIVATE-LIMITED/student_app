import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/injection.dart';

import '../../support/screen.dart';

class _FakeApi extends StudentApi {
  _FakeApi() : super(Dio());

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(
    String path,
  ) async => switch (path) {
    '/v1/me/fees' => (
      {
        'total_paise': 1500000,
        'paid_paise': 500000,
        'due_paise': 1000000,
        'plan': [
          {
            'due_date': '2026-12-05',
            'amount_paise': 500000,
            'balance_due_paise': 500000,
            'status': 'due',
          },
        ],
      },
      null,
    ),
    '/v1/me/receipts' => ({'receipts': <Object>[]}, null),
    _ => (const <String, dynamic>{}, null),
  };
}

void main() {
  testWidgets('a fee-plan Pay button stays inside the row', (tester) async {
    useSurface(tester, smallPhone);
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(_FakeApi());

    await tester.pumpWidget(localized(const FeesScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Pay'), findsOneWidget);
  });
}
