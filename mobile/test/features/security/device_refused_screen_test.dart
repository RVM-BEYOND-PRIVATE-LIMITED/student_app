import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/security/device_refused_screen.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

class _FakeApi extends StudentApi {
  _FakeApi({this.gate}) : super(Dio());

  /// While set, the centres wait for it (still loading).
  final Completer<void>? gate;

  @override
  Future<List<Branch>> branches() async {
    final wait = gate;
    if (wait != null) await wait.future;
    return const [
      Branch(id: 1, name: 'Faridabad', callNumber: '9000000001'),
      Branch(id: 2, name: 'Pune', callNumber: null),
      Branch(id: 3, name: 'Lucknow', callNumber: '9000000003'),
    ];
  }
}

/// student_app #102, the device refusal's rvm-ds@1 template pass: under the
/// dark app bar, the server's reason as the page's line, then the centres
/// that have a number as rows in one card (the call icon in its box, the
/// centre, its number); a row calls. A grey block while they load.
void main() {
  setUpAll(loadBundledFonts);

  Future<void> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
    _FakeApi? api,
    String? reason = 'This phone is rooted, so videos cannot play here.',
    bool settle = true,
  }) async {
    useLook(tester, look);
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(api ?? _FakeApi());
    await tester.pumpWidget(
      lookApp(tester, look, DeviceRefusedScreen(reason: reason)),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('the reason, then the centres with a number as rows in one '
      'card', (tester) async {
    await open(tester);
    final reason = find.text(
      'This phone is rooted, so videos cannot play here.',
    );
    final card = find.byType(StudentCard);

    expect(reason, findsOneWidget);
    expect(card, findsOneWidget);
    expect(tester.getRect(reason).top, lessThan(tester.getRect(card).top));
    final rows = find.descendant(
      of: card,
      matching: find.byType(StudentModuleTile),
    );
    expect(rows, findsNWidgets(2));
    expect(find.text('Faridabad'), findsOneWidget);
    expect(find.text('9000000001'), findsOneWidget);
    // A centre with no number has nothing to call.
    expect(find.text('Pune'), findsNothing);
    for (final row in tester.widgetList<StudentModuleTile>(rows)) {
      expect(row.icon, Icons.call_rounded);
      expect(row.onTap, isNotNull);
    }
  });

  testWidgets('a tap on a centre calls its number', (tester) async {
    final calls = recordLaunches(tester);
    await open(tester);

    await tester.tap(find.text('Lucknow'));
    await tester.pumpAndSettle();
    expect(calls, ['tel:9000000003']);
    await tester.tap(find.text('9000000001'));
    await tester.pumpAndSettle();
    expect(calls, ['tel:9000000003', 'tel:9000000001']);
  });

  testWidgets('with no reason from the server, the app\'s own line', (
    tester,
  ) async {
    await open(tester, reason: null);
    expect(
      find.text(
        'Your phone did not pass the security check. Use your registered '
        'phone, or ask your centre.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a grey block while the centres load, never a spinner', (
    tester,
  ) async {
    final gate = Completer<void>();
    await open(tester, api: _FakeApi(gate: gate), settle: false);

    expect(find.byType(ShimmerBox), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ShimmerBox), findsNothing);
    expect(find.byType(StudentModuleTile), findsNWidgets(2));
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(tester, look: look);
      await expectPageFits(tester, look);
    });
  }
}
