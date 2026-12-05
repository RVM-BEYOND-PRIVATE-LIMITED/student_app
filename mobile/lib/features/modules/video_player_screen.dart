import 'dart:async';
import 'dart:math' as math;

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:vdocipher_flutter/vdocipher_flutter.dart';

import '../../core/api/student_api.dart';
import '../../core/security/secure_screen.dart';
import '../../features/security/device_refused_screen.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/photo_block.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import 'video_feedback_card.dart';
import 'video_library.dart';

/// A protected recording (#9 items 5–8, #85). The server creates the play
/// session and a view is counted only on its side. RVM's own stream plays in
/// an ordinary player with a moving watermark and no download, share, cast or
/// picture-in-picture control; the VdoCipher player stays as the fallback the
/// server can switch back to. Since 3 Dec 2026 the stream may be a
/// time-limited Cloudflare R2 link: the player re-opens a lapsed or dropped
/// one and carries on from the same second, with a seek bar, the video's
/// picture while it starts and a full-screen mode that keeps the watermark.
/// Under the player, "Your feedback" (0.45.0): stars, a comment and RVM's
/// reply, private to RVM ([VideoFeedbackCard]).
///
/// student_app #121 (KP 5 Dec 2026): a VdoCipher playback also starts where
/// the student stopped (its own controls carry the quality choice, and
/// captions where the video has them), and under the player the views
/// left, the access end and, on the last view, the one-more-view request.
///
/// Captions (contract 0.48.0, student_app #123): a playback of an own video
/// may carry WebVTT captions, English and Hindi. The CC button in the strip
/// goes Off, then each language, then Off again; the words sit over the
/// picture above the strip, in full screen too. VdoCipher shows its own.
class VideoPlaybackScreen extends StatefulWidget {
  const VideoPlaybackScreen({super.key, required this.video});

  final Map<String, dynamic> video;

  @override
  State<VideoPlaybackScreen> createState() => _VideoPlaybackScreenState();
}

class _VideoPlaybackScreenState extends State<VideoPlaybackScreen> {
  /// Cloudflare R2 (KP, 3 Dec 2026): `stream_url` may be a time-limited
  /// storage link. A link that lapses (a long pause) or a dropped connection
  /// must not end the lesson: the player asks the server whether this
  /// playback is still open, opens it again (inside the resume window that
  /// spends no view) and carries on from the same second. A playback ended
  /// on purpose (opened on another phone, stopped by the centre) is never
  /// opened again. At most [_recoverMax] re-opens in [_recoverWindow].
  static const _recoverMax = 4;
  static const _recoverWindow = Duration(minutes: 10);

  /// Waiting this long for data while meant to be playing counts as a
  /// dropped link.
  static const _stallAfter = Duration(seconds: 25);

  /// A failed re-open (no connection) is tried again after this long.
  static const _retryAfter = Duration(seconds: 4);

  Map<String, dynamic>? _session;
  VdoPlayerController? _vdo;
  VideoPlayerController? _video;
  Timer? _beat;
  Timer? _watermark;
  Timer? _stall;
  Timer? _retry;
  DateTime? _lastBeat;
  int _furthest = 0;
  int _corner = 0;
  bool _starting = true;
  bool _stopped = false;
  bool _recovering = false;
  bool _wantPlay = true;
  bool _full = false;

  /// The last second the player reached before anything failed: a failed
  /// player reports 0, so a re-open starts from here.
  int _lastGood = 0;
  final List<DateTime> _recoveries = [];
  String? _message;

  /// The video came with no id: there is nothing to ask the server for.
  bool _unavailable = false;

  /// The playback's captions (0.48.0), English first; empty when it has none.
  List<PlaybackCaptionText> _captions = const [];

  /// The captions shown: 'off' or a language code. Kept while the app runs,
  /// so the next video starts the same way.
  static String _ccChoice = 'off';

  String get _cc =>
      _captions.any((c) => c.lang == _ccChoice) ? _ccChoice : 'off';

  String get _videoId => '${widget.video['id'] ?? ''}';

  /// Where this playback starts: the second the server says the student
  /// stopped at last time, 0 for the start.
  int get _resumeAt => (_session?['last_position_s'] as num?)?.toInt() ?? 0;
  bool _asking = false;
  bool _asked = false;

  Future<void> _ask() async {
    setState(() => _asking = true);
    final open = await askForExtraView(
      context,
      _videoId,
      reason: 'This is my last view. I need one more.',
    );
    if (!mounted) return;
    setState(() {
      _asking = false;
      _asked = open;
    });
  }

  bool get _isSelf => '${_session?['provider'] ?? 'vdocipher'}' == 'self';

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _beat?.cancel();
    _watermark?.cancel();
    _stall?.cancel();
    _retry?.cancel();
    _video?.removeListener(_onVideoChanged);
    unawaited(_video?.dispose());
    if (_full) _restoreScreen().catchError((Object _) {}).ignore();
    final sessionId = '${_session?['session_id'] ?? ''}';
    if (sessionId.isNotEmpty) {
      getIt<StudentApi>()
          .tryPostJson('/v1/playback/sessions/$sessionId/end', {})
          .ignore();
    }
    try {
      _vdo?.pause();
    } catch (_) {}
    super.dispose();
  }

  String get _couldNotPlay => tr(
    context,
    'The video could not play. Try again.',
    'वीडियो नहीं चल सका। फिर कोशिश करें।',
  );

  Future<void> _start() async {
    if (_videoId.isEmpty) {
      // Called from initState, where setState and the language are not
      // yet allowed: the flag is read when the screen builds.
      _starting = false;
      _unavailable = true;
      return;
    }
    final (sessionData, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/playback/sessions',
      {'video_id': _videoId},
    );
    if (!mounted) return;
    if (failure != null) {
      if (failure.code == 'DEVICE_NOT_TRUSTED') {
        Navigator.of(context)
            .pushReplacement(
              MaterialPageRoute(
                builder: (_) => DeviceRefusedScreen(reason: failure.message),
              ),
            )
            .ignore();
        return;
      }
      setState(() {
        _starting = false;
        _message = failureLine(failure, context.l10n);
      });
      return;
    }
    final session = sessionData ?? const <String, dynamic>{};
    setState(() {
      _session = session;
      _captions = PlaybackCaptionText.listOf(session['captions']);
      _starting = false;
      _lastBeat = DateTime.now();
    });
    if ('${session['provider'] ?? 'vdocipher'}' == 'self') {
      // Where the student stopped last time (0.38.0).
      final at = (session['last_position_s'] as num?)?.toInt() ?? 0;
      if (!await _startSelf(session, at: at) && mounted && !_stopped) {
        setState(() => _message = _couldNotPlay);
      }
    }
  }

  /// RVM's own stream (#85), or a Cloudflare R2 link (3 Dec 2026): read like
  /// any HTTP video. It carries no Authorization header and is never cached.
  /// The new player replaces the old one only once it holds its first
  /// picture at [at] seconds, so a re-open never shows an empty frame.
  /// False when the stream could not be opened.
  Future<bool> _startSelf(Map<String, dynamic> session, {int at = 0}) async {
    final uri = Uri.tryParse('${session['stream_url'] ?? ''}');
    if (uri == null || !uri.hasScheme) return false;
    final controller = VideoPlayerController.networkUrl(
      uri,
      closedCaptionFile: _captionFile(),
      videoPlayerOptions: VideoPlayerOptions(
        mixWithOthers: false,
        allowBackgroundPlayback: false,
      ),
    );
    try {
      await controller.initialize();
      final length = controller.value.duration.inSeconds;
      if (at > 0 && (length == 0 || at < length - 2)) {
        await controller.seekTo(Duration(seconds: at));
      }
    } catch (_) {
      unawaited(controller.dispose());
      return false;
    }
    if (!mounted || _stopped) {
      unawaited(controller.dispose());
      return true;
    }
    final old = _video;
    old?.removeListener(_onVideoChanged);
    controller.addListener(_onVideoChanged);
    _lastGood = controller.value.position.inSeconds;
    setState(() => _video = controller);
    if (old != null) unawaited(old.dispose());
    if (_wantPlay) {
      try {
        await controller.play();
      } catch (_) {}
    }
    if (!mounted) return true;
    _startHeartbeat();
    _startWatermark();
    return true;
  }

  void _onVideoChanged() {
    final value = _video?.value;
    if (value == null || !mounted || _stopped) return;
    if (value.hasError) {
      unawaited(_recover());
      return;
    }
    if (value.isInitialized) _lastGood = value.position.inSeconds;
    // Waiting for data for long while meant to be playing: a lapsed link.
    if (value.isBuffering && _wantPlay && !_recovering) {
      _stall ??= Timer(_stallAfter, () {
        _stall = null;
        if (mounted && !_stopped && (_video?.value.isBuffering ?? false)) {
          unawaited(_recover());
        }
      });
    } else {
      _stall?.cancel();
      _stall = null;
    }
  }

  /// Opens this playback again after a lapsed link or a dropped connection
  /// and carries on from the same second (see [_recoverMax]).
  Future<void> _recover() async {
    if (_recovering || _stopped || !mounted) return;
    final now = DateTime.now();
    _recoveries.removeWhere((t) => now.difference(t) > _recoverWindow);
    if (_recoveries.length >= _recoverMax) {
      await _stopWith(
        tr(
          context,
          'The video keeps stopping. Check your internet, then open it again.',
          'वीडियो बार-बार रुक रहा है। इंटरनेट देखें, फिर वीडियो खोलें।',
        ),
      );
      return;
    }
    _recoveries.add(now);
    final at = _lastGood;
    if (at > _furthest) _furthest = at;
    _beat?.cancel();
    _stall?.cancel();
    _stall = null;
    setState(() => _recovering = true);
    final api = getIt<StudentApi>();
    var again = false;
    try {
      // Is this playback still ours? Opened on another phone or stopped by
      // the centre: never take it back. A failed beat says nothing: the new
      // playback below answers for the video.
      final old = '${_session?['session_id'] ?? ''}';
      final (beat, _) = await api.tryPostJson(
        '/v1/playback/sessions/$old/heartbeat',
        {'position_s': _furthest, 'elapsed_s': 0},
      );
      if (!mounted || _stopped) return;
      final reason = '${beat?['reason'] ?? ''}';
      if (beat?['stop'] == true && reason != 'closed') {
        await _stopWith(_stopLine(reason));
        return;
      }
      final (data, failure) = await api.tryPostJson('/v1/playback/sessions', {
        'video_id': _videoId,
      });
      if (!mounted || _stopped) {
        final opened = '${data?['session_id'] ?? ''}';
        if (opened.isNotEmpty) {
          api.tryPostJson('/v1/playback/sessions/$opened/end', {}).ignore();
        }
        return;
      }
      if (failure != null) {
        final passing =
            failure is NoConnectionFailure ||
            failure is TimeoutFailure ||
            (failure.statusCode ?? 0) >= 500;
        if (passing) {
          again = true;
        } else {
          await _stopWith(failureLine(failure, context.l10n));
        }
        return;
      }
      final next = data ?? const <String, dynamic>{};
      if ('${next['provider'] ?? ''}' != 'self') {
        await _stopWith(_stopLine('closed'));
        return;
      }
      _session = next;
      final captions = PlaybackCaptionText.listOf(next['captions']);
      if (captions.isNotEmpty) _captions = captions;
      _lastBeat = DateTime.now();
      if (!await _startSelf(next, at: at)) again = true;
    } finally {
      if (mounted) setState(() => _recovering = false);
      if (again && mounted && !_stopped) {
        _retry?.cancel();
        _retry = Timer(_retryAfter, () => unawaited(_recover()));
      }
    }
  }

  /// Why the server stopped this playback, in the student's words.
  String _stopLine(String reason) => switch (reason) {
    'revoked' => tr(
      context,
      'This video was stopped by your centre.',
      'यह वीडियो आपके सेंटर ने रोक दिया।',
    ),
    'replaced' => tr(
      context,
      'This video was opened on another phone.',
      'यह वीडियो दूसरे फ़ोन पर खुल गया।',
    ),
    _ => tr(
      context,
      'This video was closed. Open it again to continue.',
      'यह वीडियो बंद हो गया। जारी रखने के लिए फिर खोलें।',
    ),
  };

  /// Stops for good and says [line] where the player was.
  Future<void> _stopWith(String line) async {
    _stopped = true;
    _beat?.cancel();
    _watermark?.cancel();
    _stall?.cancel();
    _retry?.cancel();
    await _pauseAll();
    if (_full) await _setFull(false);
    if (!mounted) return;
    setState(() => _message = line);
  }

  void _onVdoCreated(VdoPlayerController controller) {
    _vdo = controller;
    _startHeartbeat();
  }

  void _startHeartbeat() {
    final seconds = (_session?['heartbeat_seconds'] as num?)?.toInt() ?? 15;
    _beat?.cancel();
    _beat = Timer.periodic(
      Duration(seconds: seconds),
      (_) => unawaited(_sendBeat()),
    );
  }

  /// The watermark the server set: the student's name and the last four
  /// digits of the phone. It moves between the corners every four seconds.
  void _startWatermark() {
    if (('${_session?['watermark_text'] ?? ''}').trim().isEmpty) return;
    _watermark?.cancel();
    _watermark = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() => _corner = (_corner + 1) % 4);
    });
  }

  Alignment get _watermarkAlignment => switch (_corner) {
    0 => Alignment.topLeft,
    1 => Alignment.topRight,
    2 => Alignment.bottomRight,
    _ => Alignment.bottomLeft,
  };

  Future<int> _positionSeconds() async {
    final video = _video;
    if (video != null) return video.value.position.inSeconds;
    try {
      return (await _vdo?.getPosition())?.inSeconds ?? _furthest;
    } catch (_) {
      return _furthest;
    }
  }

  Future<void> _pauseAll() async {
    try {
      await _video?.pause();
    } catch (_) {}
    try {
      await _vdo?.pause();
    } catch (_) {}
  }

  Future<void> _sendBeat() async {
    final sessionId = '${_session?['session_id'] ?? ''}';
    if (sessionId.isEmpty || _stopped || _recovering) return;
    final position = await _positionSeconds();
    if (position > _furthest) _furthest = position;
    final now = DateTime.now();
    final elapsed = _lastBeat == null
        ? 0
        : now.difference(_lastBeat!).inSeconds;
    _lastBeat = now;
    final (replyData, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/playback/sessions/$sessionId/heartbeat',
      {'position_s': _furthest, 'elapsed_s': elapsed < 0 ? 0 : elapsed},
    );
    if (!mounted) return;
    // A re-open replaced this playback while the beat was on its way.
    if (_recovering || '${_session?['session_id'] ?? ''}' != sessionId) return;
    if (failure != null) {
      // 410 SESSION_ENDED means the server has ended this playback: the
      // stream URL is now a 410 too, so stop and say so.
      if (failure.statusCode == 410 || failure.code == 'SESSION_ENDED') {
        await _stopWith(
          tr(
            context,
            'This playback has ended. Open the video again.',
            'यह प्लेबैक खत्म हो गया। वीडियो फिर खोलें।',
          ),
        );
      }
      // Any other failed beat is ignored; the next one tries again.
      return;
    }
    final reply = replyData ?? const <String, dynamic>{};
    if (reply['stop'] != true) return;
    final reason = '${reply['reason'] ?? ''}';
    // Closed for silence (the phone slept): the own stream opens it again
    // and carries on; a playback ended on purpose stays ended.
    if (reason == 'closed' && _isSelf) {
      unawaited(_recover());
      return;
    }
    await _stopWith(_stopLine(reason));
  }

  Future<void> _toggle() async {
    if (_stopped) return;
    // While the playback is re-opened a tap only changes what happens next.
    if (_recovering) {
      _wantPlay = !_wantPlay;
      return;
    }
    final video = _video;
    if (video != null) {
      if (video.value.isPlaying) {
        _wantPlay = false;
        await video.pause();
      } else {
        _wantPlay = true;
        await video.play();
      }
      if (mounted) setState(() {});
      return;
    }
    // The VdoCipher player owns its controls; a tap on our page does nothing.
  }

  /// The chosen language's captions for the player, or none when off.
  Future<ClosedCaptionFile>? _captionFile() {
    final choice = _cc;
    if (choice == 'off') return null;
    final vtt = _captions.firstWhere((c) => c.lang == choice).vtt;
    return Future.value(WebVTTCaptionFile(vtt));
  }

  /// CC: Off, then each language, then Off again.
  Future<void> _nextCaptions() async {
    final order = ['off', ..._captions.map((c) => c.lang)];
    _ccChoice = order[(order.indexOf(_cc) + 1) % order.length];
    setState(() {});
    try {
      await _video?.setClosedCaptionFile(_captionFile());
    } catch (_) {}
  }

  /// Full screen: the phone turns sideways and the bars hide; the watermark
  /// stays on the picture. Back leaves full screen first.
  Future<void> _setFull(bool on) async {
    if (mounted) setState(() => _full = on);
    try {
      if (on) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        await SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } else {
        await _restoreScreen();
      }
    } catch (_) {}
  }

  /// The app's own screen settings: both bars, any way the phone is held.
  static Future<void> _restoreScreen() async {
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    await SystemChrome.setPreferredOrientations(const []);
  }

  @override
  Widget build(BuildContext context) {
    final watermark = '${_session?['watermark_text'] ?? ''}'.trim();
    final message = _unavailable
        ? tr(
            context,
            'This video is not available.',
            'यह वीडियो उपलब्ध नहीं है।',
          )
        : _message;
    final (String state, Widget shown) = switch (_starting) {
      true => ('loading', const _PlayerSkeleton()),
      false when message != null => (
        'message',
        // Why the video does not play, as the shared centred state. No Try
        // again: a new play session can use another view.
        StudentEmptyState(icon: Icons.videocam_off_rounded, title: message),
      ),
      false => ('player', _player(watermark)),
    };
    if (_full && state == 'player' && _isSelf) {
      final video = _video?.value;
      return SecureScreen(
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_setFull(false));
          },
          child: Scaffold(
            backgroundColor: context.palette.photo,
            body: Center(
              child: AspectRatio(
                aspectRatio: video != null && video.isInitialized
                    ? video.aspectRatio
                    : VideoFrameLayout.wide,
                child: _selfPlayer(watermark),
              ),
            ),
          ),
        ),
      );
    }
    return SecureScreen(
      child: Scaffold(
        appBar: AppBar(title: Text('${widget.video['title'] ?? ''}')),
        body: StudentReveal(stateKey: state, child: shown),
      ),
    );
  }

  /// The player across the screen's width, and under it, in the working
  /// area (the design's order): that this is the same view carried on, the
  /// views left, and the note on how a view is counted. The words scroll
  /// under the player on a short screen or at large text; on a phone
  /// turned sideways the frame keeps to the height left over them
  /// ([VideoFrameLayout]).
  Widget _player(String watermark) {
    final text = Theme.of(context).textTheme;
    final video = _video?.value;
    final about = '${widget.video['description'] ?? ''}'.trim();
    final accessEnd = videoDate(context, widget.video['access_ends_on']);
    final lastView =
        _videoId.isNotEmpty &&
        ((_session?['views_left'] as num?)?.toInt() ?? 1) <= 0;
    return VideoFrameLayout(
      aspectRatio: _isSelf && video != null && video.isInitialized
          ? video.aspectRatio
          : VideoFrameLayout.wide,
      frame: _isSelf
          ? _selfPlayer(watermark)
          // The VdoCipher player fills the frame it is given (in a column
          // with no bound it could not lay out).
          : VdoPlayer(
              embedInfo: EmbedInfo.streaming(
                otp: '${_session?['otp'] ?? ''}',
                playbackInfo: '${_session?['playback_info'] ?? ''}',
                embedInfoOptions: EmbedInfoOptions(
                  autoplay: true,
                  allowAdbDebugging: false,
                  // Where the student stopped last time (0.38.0), as the
                  // own stream does.
                  startPosition: _resumeAt > 0
                      ? Duration(seconds: _resumeAt)
                      : null,
                ),
              ),
              onPlayerCreated: _onVdoCreated,
              onFullscreenChange: (_) {},
              onError: (error) {
                if (!mounted) return;
                setState(() => _message = _couldNotPlay);
              },
            ),
      below: StudentPageBody(
        children: [
          StudentStack(
            children: [
              if (_session?['resumed'] == true)
                WholeWordsText(
                  tr(context, 'Continuing the same view.', 'वही व्यू जारी है।'),
                  style: text.labelSmall,
                ),
              if (about.isNotEmpty) StudentParagraph(about),
              StudentParagraph(
                '${tr(context, 'Views left', 'बचे व्यू')}: ${_session?['views_left'] ?? 0}',
              ),
              if (accessEnd.isNotEmpty)
                StudentParagraph(
                  tr(context, 'Open till $accessEnd', '$accessEnd तक खुला'),
                ),
              WholeWordsText(
                tr(
                  context,
                  'A view is used once 5% has played. Do not leave the app.',
                  '5% चलने पर एक व्यू लग जाता है। ऐप न छोड़ें।',
                ),
                style: text.labelSmall,
              ),
              // The last view: ask for one more now, from where it is
              // watched, rather than finding out afterwards.
              if (lastView) ...[
                StudentNote(
                  tr(
                    context,
                    'This is your last view of this video. Need it again '
                        'for a test? Ask your centre for one more.',
                    'इस वीडियो का यह आपका आखिरी व्यू है। टेस्ट के लिए फिर '
                        'चाहिए? सेंटर से एक और व्यू माँगें।',
                  ),
                ),
                OutlinedButton(
                  key: const ValueKey('player-ask-view'),
                  onPressed: _asked || _asking ? null : _ask,
                  child: Text(
                    _asked
                        ? tr(
                            context,
                            'Asked. Your centre will answer.',
                            'कह दिया। सेंटर जवाब देगा।',
                          )
                        : tr(
                            context,
                            'Ask for one more view',
                            'एक और व्यू माँगें',
                          ),
                  ),
                ),
              ],
            ],
          ),
          // Built once the playback has started, so the server knows the
          // video was opened and the stars can be given.
          if (_videoId.isNotEmpty) VideoFeedbackCard(videoId: _videoId),
        ],
      ),
    );
  }

  /// The video's picture (0.44.0), shown while the stream starts.
  Widget? _poster() {
    final url =
        '${_session?['thumbnail_url'] ?? widget.video['thumbnail_url'] ?? ''}';
    if (!url.startsWith('https://') && !url.startsWith('http://')) return null;
    return Image.network(
      url,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }

  /// RVM's own stream in the frame [_player] sizes: its dark block pulsing
  /// while the stream starts (never a spinner, rvm-ds@1) with the video's
  /// picture over it, then the video with the play mark when paused, a
  /// quiet "Loading" while data is on its way, the moving watermark, and
  /// the seek bar with the full-screen button.
  Widget _selfPlayer(String watermark) {
    final controller = _video;
    final poster = _poster();
    if (controller == null || !controller.value.isInitialized) {
      return Semantics(
        label: context.l10n.loading,
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const _FrameBlock(),
              if (poster != null) Opacity(opacity: 0.6, child: poster),
              if (_recovering)
                Center(
                  child: _PlayerNote(
                    tr(context, 'Reconnecting…', 'फिर से जुड़ रहा है…'),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final waiting = _recovering || (value.isBuffering && _wantPlay);
        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: context.palette.photo),
            if (poster != null &&
                !value.isPlaying &&
                value.position == Duration.zero)
              poster,
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              child: Center(
                child: AspectRatio(
                  aspectRatio: value.aspectRatio,
                  child: VideoPlayer(controller),
                ),
              ),
            ),
            // Paused: the design system's play mark (the orange fade).
            if (!value.isPlaying && !waiting)
              const IgnorePointer(child: Center(child: StudentPlayMark())),
            if (waiting)
              IgnorePointer(
                child: Center(
                  child: _PlayerNote(
                    _recovering
                        ? tr(context, 'Reconnecting…', 'फिर से जुड़ रहा है…')
                        : context.l10n.loading,
                  ),
                ),
              ),
            if (watermark.isNotEmpty)
              IgnorePointer(
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 700),
                  alignment: _watermarkAlignment,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 56),
                    child: Text(
                      watermark,
                      style: TextStyle(
                        color: context.palette.white.withValues(alpha: 0.7),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        shadows: [
                          Shadow(
                            blurRadius: 4,
                            color: context.palette.navyDeep.withValues(
                              alpha: 0.54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_cc != 'off' && value.caption.text.trim().isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 58,
                child: IgnorePointer(
                  child: _CaptionLine(value.caption.text.trim(), large: _full),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _controls(controller, value),
            ),
          ],
        );
      },
    );
  }

  /// The strip along the frame's foot: where the video is, the seek bar
  /// (drag or tap to move), its length and the full-screen button. Its
  /// words are held at 1.5x so the bar keeps room at the largest text.
  Widget _controls(VideoPlayerController controller, VideoPlayerValue value) {
    final palette = context.palette;
    final style = TextStyle(
      color: palette.onPhoto,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final fullLabel = _full
        ? tr(context, 'Leave full screen', 'पूरी स्क्रीन से बाहर')
        : tr(context, 'Full screen', 'पूरी स्क्रीन');
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: ColoredBox(
        color: palette.photo.withValues(alpha: 0.62),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 12),
          child: Row(
            children: [
              Text(_clock(value.position), style: style),
              const SizedBox(width: 10),
              Expanded(
                child: VideoProgressIndicator(
                  controller,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  colors: VideoProgressColors(
                    playedColor: palette.accent,
                    bufferedColor: palette.onPhoto.withValues(alpha: 0.32),
                    backgroundColor: palette.onPhoto.withValues(alpha: 0.14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(_clock(value.duration), style: style),
              if (_captions.isNotEmpty) _ccButton(style),
              IconButton(
                onPressed: () => unawaited(_setFull(!_full)),
                tooltip: fullLabel,
                color: palette.onPhoto,
                icon: Icon(
                  _full
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                  semanticLabel: fullLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The CC button: dim while off; while on, the icon in the accent and,
  /// with two languages, the language's letters (never orange text).
  Widget _ccButton(TextStyle style) {
    final palette = context.palette;
    final choice = _cc;
    final on = choice != 'off';
    final label = on
        ? tr(
            context,
            'Captions: ${_labelOf(choice)}',
            'कैप्शन: ${_labelOf(choice)}',
          )
        : tr(context, 'Captions off', 'कैप्शन बंद');
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        toggled: on,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: () => unawaited(_nextCaptions()),
          radius: 24,
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    on
                        ? Icons.closed_caption_rounded
                        : Icons.closed_caption_off_outlined,
                    color: on
                        ? palette.accent
                        : palette.onPhoto.withValues(alpha: 0.75),
                  ),
                  if (on && _captions.length > 1) ...[
                    const SizedBox(width: 3),
                    Text(
                      choice.toUpperCase(),
                      style: style.copyWith(fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _labelOf(String lang) => _captions
      .firstWhere(
        (c) => c.lang == lang,
        orElse: () => PlaybackCaptionText(lang: lang, label: lang, vtt: ''),
      )
      .label;

  static String _clock(Duration d) {
    final s = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = (s % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$sec' : '$m:$sec';
  }
}

/// One caption, centred over the picture: the photo colour under the words,
/// larger in full screen. Never above 1.6x text, so it keeps to the frame.
class _CaptionLine extends StatelessWidget {
  const _CaptionLine(this.text, {required this.large});

  final String text;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: palette.photo.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.onPhoto,
              fontSize: large ? 20 : 15,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ),
    );
  }
}

/// A caption file from the playback (0.48.0): its language, the label to
/// show and the WebVTT text. Only English and Hindi, at most two.
class PlaybackCaptionText {
  const PlaybackCaptionText({
    required this.lang,
    required this.label,
    required this.vtt,
  });

  final String lang;
  final String label;
  final String vtt;

  static List<PlaybackCaptionText> listOf(Object? raw) {
    if (raw is! List) return const [];
    final out = <PlaybackCaptionText>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final lang = '${item['lang'] ?? ''}';
      final vtt = '${item['vtt'] ?? ''}';
      if ((lang != 'en' && lang != 'hi') || !vtt.startsWith('WEBVTT')) continue;
      if (out.any((c) => c.lang == lang)) continue;
      final label = '${item['label'] ?? ''}'.trim();
      out.add(
        PlaybackCaptionText(
          lang: lang,
          label: label.isEmpty ? lang : label,
          vtt: vtt,
        ),
      );
    }
    return out.take(2).toList();
  }
}

/// A quiet note over the picture ("Loading", "Reconnecting"): no spinner
/// (rvm-ds@1), the photo colour under the words.
class _PlayerNote extends StatelessWidget {
  const _PlayerNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: context.palette.photo.withValues(alpha: 0.78),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: context.palette.onPhoto,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// The player's frame over the working area under it (the player and its
/// grey blocks alike). The frame spans the width at its [aspectRatio] while
/// the working area under it keeps room for its first line: its space
/// above and below and one line of body text at the phone's text size
/// ([belowMinFor]). Where the screen is too short for that (a phone turned
/// sideways), the frame takes the height left over and the width that
/// height gives, centred, so it never pushes the words off the screen;
/// they scroll in the room left under it.
class VideoFrameLayout extends StatelessWidget {
  const VideoFrameLayout({
    super.key,
    required this.frame,
    required this.below,
    this.aspectRatio = wide,
  });

  /// The frame's shape until the video gives its own (16:9).
  static const wide = 16 / 9;

  final Widget frame;
  final Widget below;
  final double aspectRatio;

  /// The least height the working area under the frame keeps: its space
  /// above and below (20 each) and one line of body text (15/22), scaled
  /// with the phone's text size.
  static double belowMinFor(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyLarge;
    final size = body?.fontSize ?? 15;
    final line =
        MediaQuery.textScalerOf(context).scale(size) *
        (body?.height ?? 22 / 15);
    return 2 * StudentPageBody.side + line;
  }

  /// The frame's size in a space [width] by [height], keeping [belowMin]
  /// under it: the full width at [aspectRatio], or, when that is too tall,
  /// the height left over and the width it gives.
  static Size frameSize({
    required double width,
    required double height,
    required double aspectRatio,
    required double belowMin,
  }) {
    final ratio = aspectRatio.isFinite && aspectRatio > 0 ? aspectRatio : wide;
    final across = width / ratio;
    final room = height.isFinite ? math.max(0.0, height - belowMin) : across;
    final tall = math.min(across, room);
    return Size(tall * ratio, tall);
  }

  @override
  Widget build(BuildContext context) {
    final belowMin = belowMinFor(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = frameSize(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          aspectRatio: aspectRatio,
          belowMin: belowMin,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: size.height,
              child: Center(
                child: SizedBox.fromSize(size: size, child: frame),
              ),
            ),
            Expanded(child: below),
          ],
        );
      },
    );
  }
}

/// The frame's dark block (the photo colour on the shell), pulsing.
class _FrameBlock extends StatelessWidget {
  const _FrameBlock();

  @override
  Widget build(BuildContext context) =>
      const ShimmerBox(height: double.infinity, radius: 0, onShell: true);
}

/// The player's grey blocks while the play session starts: the frame (the
/// photo colour, pulsing) where the player will be, then a line and a
/// block in the working area, read out once as "Loading".
class _PlayerSkeleton extends StatelessWidget {
  const _PlayerSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.loading,
    liveRegion: true,
    child: const ExcludeSemantics(
      child: VideoFrameLayout(
        frame: _FrameBlock(),
        below: StudentPageBody(children: [SkeletonCard()]),
      ),
    ),
  );
}
