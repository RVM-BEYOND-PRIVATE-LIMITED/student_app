import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/join/join_screen.dart';
import 'package:rvm_student/injection.dart';

import '../../support/screen.dart';

class _FakeApi extends StudentApi {
  _FakeApi() : super(Dio());

  @override
  Future<Map<String, dynamic>> getJson(String path) async => switch (path) {
    '/v1/courses' => {
      'courses': [
        {'id': 'course-1', 'name': 'AutoCAD', 'price_paise': 1500000},
      ],
    },
    '/v1/undertaking/current' => {
      'version': 1,
      'video': {'youtube_id': 'abcDEF12345', 'seconds': 420},
      'terms': [
        {'key': 'fees', 'text': 'Fees are non-refundable.', 'required': true},
      ],
    },
    '/v1/branches' => {
      'branches': [
        {'id': 2, 'name': 'Pune', 'call_number': '9000000002'},
      ],
    },
    _ => <String, dynamic>{},
  };

  @override
  Future<Map<String, dynamic>?> tryGetJson(String path) async => null;
}

void main() {
  testWidgets('the referral row with Apply stays inside the screen width', (
    tester,
  ) async {
    useSurface(tester, smallPhone);
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(_FakeApi());

    await tester.pumpWidget(localized(const JoinScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Apply'), findsOneWidget);
  });

  testWidgets('a joining save needs the email for class invites', (
    tester,
  ) async {
    useSurface(tester, smallPhone);
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(_FakeApi());

    await tester.pumpWidget(localized(const JoinScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('AutoCAD'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save and continue'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Enter your email address'), findsOneWidget);
  });
}
