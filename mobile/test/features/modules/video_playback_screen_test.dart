import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/security/secure_screen.dart';
import 'package:rvm_student/core/security/secure_window.dart';
import 'package:rvm_student/features/modules/video_player_screen.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:vdocipher_flutter/vdocipher_flutter.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';
import 'module_harness.dart';

const _sessions = '/v1/playback/sessions';
const _video = {'id': 'v1', 'title': 'Sketch constraints', 'views_left': 2};

/// student_app #102, the player's rvm-ds@1 template pass: it stays a
/// marked screen (the capture guard is held while it shows); grey blocks
/// (the frame in the photo colour, then a line and a block) while the play
/// session starts, never a spinner; why a video does not play as the
/// shared centred state, with no Try again (a new session can use a view).
void main() {
  setUpAll(loadBundledFonts);

  final guards = <String>[];
  const channel = MethodChannel(SecureWindow.channelName);
  setUp(() {
    guards.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          guards.add(call.method);
          return null;
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<ModuleApi> open(
    WidgetTester tester,
    ModuleReply session, {
    Map<String, dynamic> video = _video,
    PageLook look = PageLook.phone,
    bool settle = true,
  }) {
    final api = ModuleApi({});
    api.writeReplies[_sessions] = session;
    return openModule(
      tester,
      VideoPlaybackScreen(video: video),
      api,
      look: look,
      settle: settle,
    );
  }

  testWidgets('a marked screen: the capture guard is held while it shows', (
    tester,
  ) async {
    await open(tester, const ModuleReply.refused(NoConnectionFailure()));
    expect(find.byType(SecureScreen), findsOneWidget);
    expect(guards, isNotEmpty);
  });

  testWidgets('grey blocks while the session starts, never a spinner; read '
      'out as loading', (tester) async {
    final semantics = tester.ensureSemantics();
    final hold = Completer<void>();
    await open(
      tester,
      ModuleReply.refused(const NoConnectionFailure(), hold: hold),
      settle: false,
    );
    expect(find.byType(ShimmerBox), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    // The frame spans the width at 16:9.
    final frame = tester.getSize(find.byType(ShimmerBox).first);
    expect(frame.width, 360);
    expect(frame.height, closeTo(360 * 9 / 16, 0.5));
    hold.complete();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('a refused session: why, as the centred state, with no Try '
      'again', (tester) async {
    await open(tester, const ModuleReply.refused(NoConnectionFailure()));
    expect(find.byType(StudentEmptyState), findsOneWidget);
    expect(
      find.text('Check your mobile data or Wi-Fi, then try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
    expect(find.byType(ShimmerBox), findsNothing);
  });

  testWidgets('a video with no id: not available, nothing is asked', (
    tester,
  ) async {
    final api = await open(
      tester,
      const ModuleReply.ok({}),
      video: const {'title': 'Sketch constraints'},
    );
    expect(find.text('This video is not available.'), findsOneWidget);
    expect(api.bodiesTo(_sessions), isEmpty);
  });

  testWidgets('playing: the player in its 16:9 frame across the width, then '
      'the views left and how a view is counted in the working area', (
    tester,
  ) async {
    await open(
      tester,
      const ModuleReply.ok({
        'session_id': 's1',
        'provider': 'vdocipher',
        'otp': 'o',
        'playback_info': 'p',
        'views_left': 1,
        'resumed': true,
        'heartbeat_seconds': 15,
      }),
      // The player's own controls keep animating.
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    final frame = find.ancestor(
      of: find.byType(VdoPlayer),
      matching: find.byType(AspectRatio),
    );
    expect(tester.getSize(frame.first).width, 360);
    expect(tester.getSize(frame.first).height, closeTo(360 * 9 / 16, 0.5));
    for (final line in [
      'Continuing the same view.',
      'Views left: 1',
      'A view is used once 5% has played. Do not leave the app.',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(
      topOf(tester, find.text('Continuing the same view.')),
      lessThan(topOf(tester, find.text('Views left: 1'))),
    );
  });

  for (final look in [
    PageLook.englishLarge,
    PageLook.hindiLarge,
    PageLook.longLarge,
    PageLook.darkLarge,
  ]) {
    testWidgets('playing fits: ${look.label} (the words scroll under the '
        'player)', (tester) async {
      await open(
        tester,
        const ModuleReply.ok({
          'session_id': 's1',
          'provider': 'vdocipher',
          'views_left': 1,
          'resumed': true,
        }),
        look: look,
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(wordsSplitOnScreen(tester), isEmpty);
    });
  }

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(
        tester,
        const ModuleReply.refused(ServerFailure.status(503)),
        look: look,
      );
      await expectPageFits(tester, look);
    });
  }
}
