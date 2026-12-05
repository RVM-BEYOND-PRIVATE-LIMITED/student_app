import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/security/secure_window.dart';
import 'package:rvm_student/features/modules/video_player_screen.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../../support/bundled_fonts.dart';
import 'module_harness.dart';

const _sessions = '/v1/playback/sessions';
const _beat = '/v1/playback/sessions/s1/heartbeat';
const _video = {
  'id': 'v1',
  'title': 'Sketch constraints',
  'views_left': 1,
  'description': 'Lines, arcs and the first constraints.',
};
const _session = {
  'session_id': 's1',
  'provider': 'self',
  'stream_url': 'https://store.example/videos/r1.mp4?X-Amz-Signature=abc',
  'watermark_text': 'Asha 7703',
  'heartbeat_seconds': 15,
  'views_left': 1,
  'resumed': false,
  'last_position_s': 120,
};

/// The same playback with captions (0.48.0): English and Hindi.
const _captioned = {
  ..._session,
  'captions': [
    {
      'lang': 'en',
      'label': 'English',
      'vtt': 'WEBVTT\n\n00:00:01.000 --> 00:00:04.000\nDraw the first line.\n',
    },
    {
      'lang': 'hi',
      'label': 'हिन्दी',
      'vtt': 'WEBVTT\n\n00:00:01.000 --> 00:00:04.000\nपहली लाइन बनाइए।\n',
    },
  ],
};

/// The video platform under the player: every stream opens as a 10-minute
/// 1280x720 video; a test can make one fail (a lapsed storage link answers
/// 403) and move where it is.
class _FakePlayers extends VideoPlayerPlatform {
  final opened = <String>[];
  final seeks = <(int, Duration)>[];
  final positions = <int, Duration>{};
  final _events = <int, StreamController<VideoEvent>>{};
  var _next = 0;

  @override
  Future<void> init() async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<void> setAllowBackgroundPlayback(bool allowBackgroundPlayback) async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = _next++;
    opened.add(options.dataSource.uri ?? '');
    _events[id] = StreamController<VideoEvent>();
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    final events = _events[playerId]!;
    scheduleMicrotask(
      () => events.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: const Duration(minutes: 10),
          size: const Size(1280, 720),
        ),
      ),
    );
    return events.stream;
  }

  /// What a lapsed R2 link does to the player: the next read is refused.
  void fail(int playerId) => _events[playerId]!.addError(
    PlatformException(code: 'VideoError', message: 'Source error: 403'),
  );

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> play(int playerId) async {}

  @override
  Future<void> pause(int playerId) async {}

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    seeks.add((playerId, position));
    positions[playerId] = position;
  }

  @override
  Future<Duration> getPosition(int playerId) async =>
      positions[playerId] ?? Duration.zero;

  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();

  @override
  Future<void> dispose(int playerId) async {
    await _events.remove(playerId)?.close();
  }
}

/// The own stream and Cloudflare R2 (KP, 3 Dec 2026): the player starts
/// where the student stopped, has a seek bar and full screen, and a lapsed
/// or dropped link is opened again from the same second without a message;
/// a playback opened on another phone is never taken back.
void main() {
  setUpAll(loadBundledFonts);

  late _FakePlayers players;
  const channel = MethodChannel(SecureWindow.channelName);
  setUp(() {
    players = _FakePlayers();
    VideoPlayerPlatform.instance = players;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<ModuleApi> open(
    WidgetTester tester, {
    Map<String, Object?> session = _session,
  }) async {
    final api = ModuleApi({});
    api.writeReplies[_sessions] = ModuleReply.ok(session);
    await openModule(
      tester,
      const VideoPlaybackScreen(video: _video),
      api,
      settle: false,
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    return api;
  }

  /// Leaves the screen so its timers and players are let go.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('starts where the student stopped, with the seek bar, the '
      'full-screen button and the description', (tester) async {
    await open(tester);
    expect(tester.takeException(), isNull);
    expect(players.opened, [_session['stream_url']]);
    expect(players.seeks.first, (0, const Duration(seconds: 120)));
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(find.byType(VideoProgressIndicator), findsOneWidget);
    expect(find.byTooltip('Full screen'), findsOneWidget);
    expect(find.text('Lines, arcs and the first constraints.'), findsOneWidget);
    expect(find.text('Asha 7703'), findsOneWidget);
    await close(tester);
  });

  testWidgets('no captions: no CC button', (tester) async {
    await open(tester);
    expect(find.byTooltip('Captions off'), findsNothing);
    await close(tester);
  });

  testWidgets('captions (0.48.0): CC goes Off, English, Hindi, Off; the words '
      'follow the video, and a re-open keeps the choice', (tester) async {
    await open(tester, session: _captioned);
    players.positions[0] = const Duration(seconds: 2);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Captions off'), findsOneWidget);
    expect(find.text('Draw the first line.'), findsNothing);

    await tester.tap(find.byTooltip('Captions off'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Captions: English'), findsOneWidget);
    expect(find.text('Draw the first line.'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);

    // A lapsed link: the new player carries the same captions.
    players.positions[0] = const Duration(seconds: 2);
    players.fail(0);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    players.positions[1] = const Duration(seconds: 3);
    await tester.pump(const Duration(milliseconds: 300));
    expect(players.opened, hasLength(2));
    expect(find.text('Draw the first line.'), findsOneWidget);

    await tester.tap(find.byTooltip('Captions: English'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Captions: हिन्दी'), findsOneWidget);
    expect(find.text('पहली लाइन बनाइए।'), findsOneWidget);

    await tester.tap(find.byTooltip('Captions: हिन्दी'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Captions off'), findsOneWidget);
    expect(find.text('पहली लाइन बनाइए।'), findsNothing);

    // After the line ends nothing is shown, even with captions on.
    await tester.tap(find.byTooltip('Captions off'));
    players.positions[1] = const Duration(seconds: 9);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Draw the first line.'), findsNothing);
    // Back to off for the next test (the choice is kept while the app runs).
    await tester.tap(find.byTooltip('Captions: English'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Captions: हिन्दी'));
    await tester.pump(const Duration(milliseconds: 100));
    await close(tester);
  });

  test('a playback\'s captions are read safely: English and Hindi only, '
      'WebVTT only, one each, at most two', () {
    expect(PlaybackCaptionText.listOf(null), isEmpty);
    expect(PlaybackCaptionText.listOf('x'), isEmpty);
    final list = PlaybackCaptionText.listOf([
      {'lang': 'fr', 'label': 'Français', 'vtt': 'WEBVTT\n'},
      {'lang': 'en', 'label': '', 'vtt': 'WEBVTT\n'},
      {'lang': 'en', 'label': 'English again', 'vtt': 'WEBVTT\n'},
      {'lang': 'hi', 'label': 'हिन्दी', 'vtt': 'not a caption file'},
      'junk',
    ]);
    expect(list.map((c) => (c.lang, c.label)), [('en', 'en')]);
  });

  testWidgets('full screen hides the bar and the words; the button and Back '
      'bring them back', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Full screen'));
    await tester.pump();
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Asha 7703'), findsOneWidget);
    expect(find.byTooltip('Leave full screen'), findsOneWidget);
    await tester.tap(find.byTooltip('Leave full screen'));
    await tester.pump();
    expect(find.byType(AppBar), findsOneWidget);
    await tester.tap(find.byTooltip('Full screen'));
    await tester.pump();
    final back = tester.state<NavigatorState>(find.byType(Navigator).last);
    await back.maybePop();
    await tester.pump();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(VideoPlaybackScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('a lapsed link: opened again, from the same second, with no '
      'message', (tester) async {
    final api = await open(tester);
    players.positions[0] = const Duration(seconds: 200);
    await tester.pump(const Duration(milliseconds: 600));
    players.fail(0);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);
    expect(api.bodiesTo(_beat).last, {'position_s': 200, 'elapsed_s': 0});
    expect(api.bodiesTo(_sessions), hasLength(2));
    expect(players.opened, hasLength(2));
    expect(players.seeks.last, (1, const Duration(seconds: 200)));
    expect(find.byType(StudentEmptyState), findsNothing);
    expect(find.byType(VideoPlayer), findsOneWidget);
    await close(tester);
  });

  testWidgets('opened on another phone meanwhile: never taken back', (
    tester,
  ) async {
    final api = await open(tester);
    api.writeReplies[_beat] = const ModuleReply.ok({
      'stop': true,
      'reason': 'replaced',
      'counted': true,
    });
    players.fail(0);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      find.text('This video was opened on another phone.'),
      findsOneWidget,
    );
    expect(api.bodiesTo(_sessions), hasLength(1));
    await close(tester);
  });

  testWidgets('closed for silence (the phone slept): the next beat opens it '
      'again and it carries on', (tester) async {
    final api = await open(tester);
    api.writeReplies[_beat] = const ModuleReply.ok({
      'stop': true,
      'reason': 'closed',
      'counted': true,
    });
    await tester.pump(const Duration(seconds: 15));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(api.bodiesTo(_sessions), hasLength(2));
    expect(find.byType(StudentEmptyState), findsNothing);
    await close(tester);
  });

  testWidgets('a link that keeps failing: four re-opens, then the student is '
      'told', (tester) async {
    final api = await open(tester);
    for (var n = 0; n < 5; n++) {
      players.fail(n);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    expect(api.bodiesTo(_sessions), hasLength(5));
    expect(
      find.text(
        'The video keeps stopping. Check your internet, then open it again.',
      ),
      findsOneWidget,
    );
    await close(tester);
  });
}
