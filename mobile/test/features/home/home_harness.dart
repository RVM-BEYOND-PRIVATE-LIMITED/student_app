import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/core/session/student_session.dart';
import 'package:rvm_student/features/home/home_shell.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/features/theme/theme_store.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/screen.dart';

/// One reply of the fake Student API: a status and a JSON body, or a
/// [hold] that keeps the request open until it completes (a loading
/// state).
class Reply {
  const Reply(this.status, this.body, {this.hold});

  const Reply.ok(Object body) : this(200, body);

  final int status;
  final Object body;
  final Completer<void>? hold;
}

/// A refusal in the contract's error shape.
Reply refusal(int status, String code, {String requestId = 'req-1'}) =>
    Reply(status, {
      'code': code,
      'message': 'refused',
      'details': null,
      'request_id': requestId,
    });

/// A student account (`Me`) as the server sends it.
Map<String, Object> accountJson({
  String stage = 'registered',
  bool feeFullyPaid = false,
  String linkState = 'linked',
  String language = 'en',
}) => {
  'id': '11111111-1111-4111-8111-111111111111',
  'phone_masked': '••••••3210',
  'language': language,
  'stage': stage,
  'fee_fully_paid': feeFullyPaid,
  'is_alumni': stage == 'alumni',
  'link_state': linkState,
  'onboarding': {'age_confirmed': true, 'required_consent_given': true},
  'counts': {'placement_prompts': 0, 'consent_requests': 0},
};

/// Launches the app with a saved session, so it opens on Home signed in as
/// [account]. [replies] answers the Student API by path (the test may
/// change it between calls); every other path is a 404. Returns the
/// adapter, which records every request.
Future<ScriptedAdapter> launchSignedIn(
  WidgetTester tester, {
  required Map<String, Object> account,
  required Map<String, Reply> replies,
  String language = 'en',
  bool dark = false,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  useSurface(tester, size);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final adapter = ScriptedAdapter((options, _) async {
    if (options.path == StudentApi.mePath) {
      return jsonReply(200, {...account, 'language': language});
    }
    if (options.path == StudentApi.preferencesPath && dark) {
      return jsonReply(200, {'theme': 'dark', 'theme_open': true});
    }
    final reply = replies[options.path];
    if (reply == null) {
      return jsonReply(404, {
        'code': 'NOT_FOUND',
        'message': 'no route',
        'details': null,
        'request_id': 'req-404',
      });
    }
    await reply.hold?.future;
    return jsonReply(reply.status, reply.body);
  });
  await AppHarness(
    store: FakeSecureStore({
      LanguageStore.key: language,
      StudentSession.accessTokenKey: 'access-1',
      StudentSession.refreshTokenKey: 'refresh-1',
      if (dark) ThemeStore.choiceKey: 'dark',
      if (dark) ThemeStore.openKey: 'true',
    }),
    httpAdapter: adapter,
  ).launch(tester);
  expect(find.byType(HomeShell), findsOneWidget);
  return adapter;
}

/// The requests that reached [path].
int callsTo(ScriptedAdapter adapter, String path) =>
    adapter.seen.where((request) => request.uri.path == path).length;
