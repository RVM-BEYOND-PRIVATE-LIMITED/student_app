import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/security/secure_screen.dart';
import 'package:rvm_student/core/security/secure_window.dart';
import 'package:rvm_student/features/modules/video_player_screen.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_page.dart';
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
    final frame = find.byType(VdoPlayer);
    expect(tester.getSize(frame).width, 360);
    expect(tester.getSize(frame).height, closeTo(360 * 9 / 16, 0.5));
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

  // student_app #121: the access end under the player and, on the last
  // view, the one-more-view request from where it is watched.
  testWidgets('the last view: open till, and ask for one more, once', (
    tester,
  ) async {
    final api = await open(
      tester,
      const ModuleReply.ok({
        'session_id': 's1',
        'provider': 'vdocipher',
        'otp': 'o',
        'playback_info': 'p',
        'views_left': 0,
        'resumed': false,
        'heartbeat_seconds': 15,
        'last_position_s': 120,
      }),
      video: const {
        'id': 'v1',
        'title': 'Sketch constraints',
        'views_left': 1,
        'access_ends_on': '2027-08-07',
      },
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Open till 7 Aug 2027'), findsOneWidget);
    final ask = find.byKey(const ValueKey('player-ask-view'));
    await tester.scrollUntilVisible(ask, 100);
    await tester.tap(ask);
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.bodiesTo('/v1/videos/v1/extra-view-requests'), [
      {'reason': 'This is my last view. I need one more.'},
    ]);
    expect(find.text('Asked. Your centre will answer.'), findsOneWidget);
    // The VdoCipher player starts where the student stopped.
    final player = tester.widget<VdoPlayer>(find.byType(VdoPlayer));
    expect(
      player.embedInfo.embedInfoOptions?.startPosition,
      const Duration(seconds: 120),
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

  // The app turns with the phone (no lock on the way it is held), so the
  // player is checked sideways too, where the screen is shorter than the
  // frame across the width: the frame keeps to the height left over the
  // working area's first line, at its 16:9, centred; nothing overflows.
  for (final size in const [Size(640, 360), Size(568, 320)]) {
    for (final scale in const [1.0, 3.0]) {
      final where =
          '${size.width.toInt()} x ${size.height.toInt()} at ${scale.toInt()}x';

      /// Opens the player, held as [size] at [scale] text, on [session].
      Future<void> openSideways(
        WidgetTester tester,
        ModuleReply session,
      ) async {
        final api = ModuleApi({});
        api.writeReplies[_sessions] = session;
        await openModule(
          tester,
          const VideoPlaybackScreen(video: _video),
          api,
          settle: false,
        );
        useSurface(tester, size);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }

      /// The frame [frame] in the room the player has: 16:9, centred, the
      /// working area's first line kept under it, and that line on screen.
      void expectFrameFits(WidgetTester tester, Finder frame) {
        expect(tester.takeException(), isNull, reason: where);
        final room = tester.getRect(find.byType(VideoFrameLayout));
        final rect = tester.getRect(frame);
        expect(rect.height, lessThan(room.width * 9 / 16), reason: where);
        expect(rect.width / rect.height, closeTo(16 / 9, 0.01), reason: where);
        expect(rect.center.dx, closeTo(room.center.dx, 0.5), reason: where);
        expect(rect.top, room.top, reason: where);
        final belowMin = VideoFrameLayout.belowMinFor(
          tester.element(find.byType(VideoFrameLayout)),
        );
        expect(belowMin, scale == 1 ? 62 : closeTo(106, 0.5), reason: where);
        expect(
          rect.bottom,
          closeTo(room.bottom - belowMin, 0.5),
          reason: where,
        );
      }

      testWidgets('sideways, $where: the grey frame fits over the working '
          'area', (tester) async {
        final hold = Completer<void>();
        await openSideways(
          tester,
          ModuleReply.refused(const NoConnectionFailure(), hold: hold),
        );
        expectFrameFits(tester, find.byType(ShimmerBox).first);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        hold.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('sideways, $where: the playing frame fits, its words '
          'start on screen under it and scroll', (tester) async {
        await openSideways(
          tester,
          const ModuleReply.ok({
            'session_id': 's1',
            'provider': 'vdocipher',
            'views_left': 1,
            'resumed': true,
          }),
        );
        expectFrameFits(tester, find.byType(VdoPlayer));
        final first = find.text('Continuing the same view.');
        expect(topOf(tester, first), lessThan(size.height), reason: where);
        expect(
          topOf(tester, first),
          greaterThanOrEqualTo(tester.getRect(find.byType(VdoPlayer)).bottom),
          reason: where,
        );
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(StudentPageBody),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        scroll.position.jumpTo(scroll.position.maxScrollExtent);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: where);
        expect(wordsSplitOnScreen(tester), isEmpty, reason: where);
      });
    }
  }

  test('the frame spans the width while there is room under it; when not, '
      'it keeps to the height left over at its own shape', () {
    // A phone held upright: the frame across the width.
    expect(
      VideoFrameLayout.frameSize(
        width: 360,
        height: 584,
        aspectRatio: 16 / 9,
        belowMin: 62,
      ),
      const Size(360, 202.5),
    );
    // Sideways, a 4:3 stream: the height left over and the width it gives.
    final side = VideoFrameLayout.frameSize(
      width: 640,
      height: 304,
      aspectRatio: 4 / 3,
      belowMin: 62,
    );
    expect(side.height, 242);
    expect(side.width, closeTo(242 * 4 / 3, 1e-9));
    // A stream that gives no shape yet is drawn 16:9.
    expect(
      VideoFrameLayout.frameSize(
        width: 360,
        height: 584,
        aspectRatio: 0,
        belowMin: 62,
      ),
      const Size(360, 202.5),
    );
    // No room at all: no frame, never a negative one.
    expect(
      VideoFrameLayout.frameSize(
        width: 320,
        height: 40,
        aspectRatio: 16 / 9,
        belowMin: 62,
      ),
      Size.zero,
    );
  });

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
