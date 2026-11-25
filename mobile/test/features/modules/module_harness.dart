import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../../support/page_looks.dart';

/// One answer of [ModuleApi]: a JSON body or a refusal, optionally held
/// open until [hold] completes (a read still running).
class ModuleReply {
  const ModuleReply.ok(Map<String, dynamic> this.body, {this.hold})
    : failure = null;

  const ModuleReply.refused(Failure this.failure, {this.hold}) : body = null;

  final Map<String, dynamic>? body;
  final Failure? failure;
  final Completer<void>? hold;
}

/// The Student API for the module screens' tests: GETs answer from
/// [replies] by path (a path with none is a 404); writes are recorded in
/// [writes] and answer from [writeReplies] (an empty object when none).
/// A test may change either map between calls.
class ModuleApi extends StudentApi {
  ModuleApi(this.replies) : super(Dio());

  final Map<String, ModuleReply> replies;
  final Map<String, ModuleReply> writeReplies = {};
  final reads = <String>[];
  final writes = <(String, String, Object?)>[];

  /// How many times [path] was read.
  int readsOf(String path) => reads.where((read) => read == path).length;

  /// The bodies written to [path], in order.
  List<Object?> bodiesTo(String path) => [
    for (final (_, to, body) in writes)
      if (to == path) body,
  ];

  Future<(Map<String, dynamic>?, Failure?)> _answer(ModuleReply? reply) async {
    if (reply == null) return (null, const NotFoundFailure());
    final hold = reply.hold;
    if (hold != null) await hold.future;
    final failure = reply.failure;
    if (failure != null) return (null, failure);
    return (reply.body, null);
  }

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(String path) {
    reads.add(path);
    return _answer(replies[path]);
  }

  Future<(Map<String, dynamic>?, Failure?)> _write(
    String method,
    String path,
    Object? body,
  ) {
    writes.add((method, path, body));
    return _answer(
      writeReplies[path] ?? const ModuleReply.ok(<String, dynamic>{}),
    );
  }

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryPostJson(
    String path, [
    Object? body,
  ]) => _write('POST', path, body);

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryPutJson(
    String path, [
    Object? body,
  ]) => _write('PUT', path, body);

  @override
  Future<(Map<String, dynamic>?, Failure?)> tryDeletePath(String path) =>
      _write('DELETE', path, null);
}

/// Opens [screen] with [api] in [look] (PageLook.phone by default) as the
/// router's first page; [routes] adds the pages it may go to. Settles
/// unless [settle] is false (a read held open).
Future<ModuleApi> openModule(
  WidgetTester tester,
  Widget screen,
  ModuleApi api, {
  PageLook look = PageLook.phone,
  List<String> routes = const [],
  bool settle = true,
}) async {
  useLook(tester, look);
  await getIt.reset();
  addTearDown(getIt.reset);
  getIt.registerSingleton<StudentApi>(api);
  await tester.pumpWidget(lookApp(tester, look, screen, routes: routes));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return api;
}

/// The tone of the pill whose words are [label].
StudentPillTone pillTone(WidgetTester tester, String label) => tester
    .widget<StudentPill>(
      find.ancestor(of: find.text(label), matching: find.byType(StudentPill)),
    )
    .tone;

/// The top of [finder]'s first match, to compare the order of parts.
double topOf(WidgetTester tester, Finder finder) =>
    tester.getRect(finder.first).top;

/// Pulls a short page down from the blank space under [lastPart] (the
/// page's last part), as a student pulls under a short list to read it
/// again. The pull starts 40 under the part, on the page itself: above the
/// screen's bottom or its held main action, with room left below.
Future<void> pullFromUnder(WidgetTester tester, Finder lastPart) async {
  final start = tester.getRect(lastPart.last).bottomCenter.translate(0, 40);
  final action = find.byType(StudentBottomAction);
  final pageBottom = action.evaluate().isEmpty
      ? tester.view.physicalSize.height / tester.view.devicePixelRatio
      : tester.getRect(action).top;
  expect(start.dy, lessThan(pageBottom - 40), reason: 'blank page there');
  await tester.flingFrom(start, const Offset(0, 300), 1000);
  await tester.pumpAndSettle();
}
