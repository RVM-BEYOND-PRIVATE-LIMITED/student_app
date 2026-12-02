import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/join/join_holding_screen.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

class _FakeApi extends StudentApi {
  _FakeApi({this.gate, this.failure}) : super(Dio());

  /// While set, the centres wait for it (still loading).
  final Completer<void>? gate;

  /// Set to refuse the centres.
  Failure? failure;
  int reads = 0;

  @override
  Future<List<Branch>> branches() async {
    reads++;
    final wait = gate;
    if (wait != null) await wait.future;
    final refusal = failure;
    if (refusal != null) throw refusal;
    return const [
      Branch(id: 1, name: 'Faridabad', callNumber: '9000000001'),
      Branch(id: 2, name: 'Pune', callNumber: null),
    ];
  }
}

/// student_app #102, "I want to join" (the holding screen)'s rvm-ds@1
/// template pass: under the dark app bar, the heading and its line, then
/// every centre as a row in one card; a centre with a number shows "Call"
/// and calls when tapped. Grey blocks while they load; the shared error
/// state with Try again when they cannot.
void main() {
  setUpAll(loadBundledFonts);

  Future<_FakeApi> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
    _FakeApi? api,
    bool settle = true,
  }) async {
    useLook(tester, look);
    final fake = api ?? _FakeApi();
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(fake);
    await tester.pumpWidget(lookApp(tester, look, const JoinHoldingScreen()));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return fake;
  }

  testWidgets('the heading, its line, then the centres as rows in one card', (
    tester,
  ) async {
    await open(tester);
    double top(Finder f) => tester.getRect(f).top;
    final heading = find.text('Joining opens soon');
    final line = find.text(
      'The joining flow arrives in a later update. Until then, call a centre '
      'to talk about a course.',
    );
    final card = find.byType(StudentCard);

    expect(top(heading), lessThan(top(line)));
    expect(top(line), lessThan(top(card)));
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('I want to join'),
      ),
      findsOneWidget,
    );
    final rows = tester
        .widgetList<StudentModuleTile>(
          find.descendant(of: card, matching: find.byType(StudentModuleTile)),
        )
        .toList();
    expect(rows, hasLength(2));
    // A centre with a number: the call icon, "Call", and a tap that calls.
    expect(rows.first.title, 'Faridabad');
    expect(rows.first.icon, Icons.call_rounded);
    expect(rows.first.detail, 'Call');
    expect(rows.first.onTap, isNotNull);
    // A centre without one is listed, with nothing to tap.
    expect(rows.last.title, 'Pune');
    expect(rows.last.detail, isNull);
    expect(rows.last.onTap, isNull);
  });

  testWidgets('a tap on a centre with a number calls it; one without '
      'calls nothing', (tester) async {
    final calls = recordLaunches(tester);
    await open(tester);

    await tester.tap(find.text('Faridabad'));
    await tester.pumpAndSettle();
    expect(calls, ['tel:9000000001']);
    await tester.tap(find.text('Pune'));
    await tester.pumpAndSettle();
    expect(calls, ['tel:9000000001']);
  });

  testWidgets('grey blocks while the centres load, never a spinner', (
    tester,
  ) async {
    final gate = Completer<void>();
    await open(tester, api: _FakeApi(gate: gate), settle: false);
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(StudentModuleTile), findsNWidgets(2));
  });

  testWidgets('a refusal shows the error state; Try again reads again', (
    tester,
  ) async {
    final api = await open(
      tester,
      api: _FakeApi(failure: const NoConnectionFailure()),
    );
    expect(find.byType(StudentErrorState), findsOneWidget);

    api.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.reads, 2);
    expect(find.byType(StudentModuleTile), findsNWidgets(2));
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(tester, look: look);
      await expectPageFits(tester, look);
    });
  }
}
