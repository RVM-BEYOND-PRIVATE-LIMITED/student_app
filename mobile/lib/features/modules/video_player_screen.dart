import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:vdocipher_flutter/vdocipher_flutter.dart';

import '../../core/api/student_api.dart';
import '../../core/security/secure_screen.dart';
import '../../features/security/device_refused_screen.dart';
import '../../router/app_router.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/photo_block.dart';
import '../../widgets/states.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';

/// A protected recording (#9 items 5–8, #85). The server creates the play
/// session and a view is counted only on its side. RVM's own stream plays in
/// an ordinary player with a moving watermark and no download, share, cast or
/// picture-in-picture control; the VdoCipher player stays as the fallback the
/// server can switch back to.
class VideoPlaybackScreen extends StatefulWidget {
  const VideoPlaybackScreen({super.key, required this.video});

  final Map<String, dynamic> video;

  @override
  State<VideoPlaybackScreen> createState() => _VideoPlaybackScreenState();
}

class _VideoPlaybackScreenState extends State<VideoPlaybackScreen> {
  Map<String, dynamic>? _session;
  VdoPlayerController? _vdo;
  VideoPlayerController? _video;
  Timer? _beat;
  Timer? _watermark;
  DateTime? _lastBeat;
  int _furthest = 0;
  int _corner = 0;
  bool _starting = true;
  bool _stopped = false;
  String? _message;

  /// The video came with no id: there is nothing to ask the server for.
  bool _unavailable = false;

  String get _videoId => '${widget.video['id'] ?? ''}';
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
    _video?.removeListener(_onVideoChanged);
    unawaited(_video?.dispose());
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
      _starting = false;
      _lastBeat = DateTime.now();
    });
    if ('${session['provider'] ?? 'vdocipher'}' == 'self') {
      await _startSelf(session);
    }
  }

  /// RVM's own stream (#85): a signed URL from the server, read like any
  /// HTTP video. It carries no Authorization header and is never cached.
  Future<void> _startSelf(Map<String, dynamic> session) async {
    final raw = '${session['stream_url'] ?? ''}';
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme) {
      setState(() {
        _message = tr(
          context,
          'The video could not play. Try again.',
          'वीडियो नहीं चल सका। फिर कोशिश करें।',
        );
      });
      return;
    }
    final controller = VideoPlayerController.networkUrl(
      uri,
      videoPlayerOptions: VideoPlayerOptions(
        mixWithOthers: false,
        allowBackgroundPlayback: false,
      ),
    );
    _video = controller;
    controller.addListener(_onVideoChanged);
    try {
      await controller.initialize();
      if (!mounted) return;
      await controller.play();
      if (!mounted) return;
      setState(() {});
      _startHeartbeat();
      _startWatermark();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = tr(
          context,
          'The video could not play. Try again.',
          'वीडियो नहीं चल सका। फिर कोशिश करें।',
        );
      });
    }
  }

  void _onVideoChanged() {
    final value = _video?.value;
    if (value == null || !mounted) return;
    if (value.hasError && !_stopped) {
      _stopped = true;
      _beat?.cancel();
      _watermark?.cancel();
      setState(() {
        _message = value.errorDescription?.contains('410') == true
            ? tr(
                context,
                'This playback has ended. Open the video again.',
                'यह प्लेबैक खत्म हो गया। वीडियो फिर खोलें।',
              )
            : tr(
                context,
                'The video could not play. Try again.',
                'वीडियो नहीं चल सका। फिर कोशिश करें।',
              );
      });
    }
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
    if (sessionId.isEmpty || _stopped) return;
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
    if (failure != null) {
      // 410 SESSION_ENDED means the server has ended this playback: the
      // stream URL is now a 410 too, so stop and say so.
      if (failure.statusCode == 410 || failure.code == 'SESSION_ENDED') {
        _stopped = true;
        _beat?.cancel();
        _watermark?.cancel();
        await _pauseAll();
        if (!mounted) return;
        setState(() {
          _message = tr(
            context,
            'This playback has ended. Open the video again.',
            'यह प्लेबैक खत्म हो गया। वीडियो फिर खोलें।',
          );
        });
      }
      // Any other failed beat is ignored; the next one tries again.
      return;
    }
    final reply = replyData ?? const <String, dynamic>{};
    if (reply['stop'] == true) {
      _stopped = true;
      _beat?.cancel();
      _watermark?.cancel();
      await _pauseAll();
      if (!mounted) return;
      setState(() {
        _message = switch ('${reply['reason'] ?? ''}') {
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
      });
    }
  }

  Future<void> _toggle() async {
    if (_stopped) return;
    final video = _video;
    if (video != null) {
      if (video.value.isPlaying) {
        await video.pause();
      } else {
        await video.play();
      }
      if (mounted) setState(() {});
      return;
    }
    // The VdoCipher player owns its controls; a tap on our page does nothing.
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
                embedInfoOptions: const EmbedInfoOptions(
                  autoplay: true,
                  allowAdbDebugging: false,
                ),
              ),
              onPlayerCreated: _onVdoCreated,
              onFullscreenChange: (_) {},
              onError: (error) {
                if (!mounted) return;
                setState(() {
                  _message = tr(
                    context,
                    'The video could not play. Try again.',
                    'वीडियो नहीं चल सका। फिर कोशिश करें।',
                  );
                });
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
              StudentParagraph(
                '${tr(context, 'Views left', 'बचे व्यू')}: ${_session?['views_left'] ?? 0}',
              ),
              WholeWordsText(
                tr(
                  context,
                  'A view is used once 5% has played. Do not leave the app.',
                  '5% चलने पर एक व्यू लग जाता है। ऐप न छोड़ें।',
                ),
                style: text.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// RVM's own stream in the frame [_player] sizes: its dark block pulsing
  /// while the stream starts (never a spinner, rvm-ds@1), then the video
  /// with the play mark when paused and the moving watermark.
  Widget _selfPlayer(String watermark) {
    final controller = _video;
    if (controller == null || !controller.value.isInitialized) {
      return Semantics(
        label: context.l10n.loading,
        child: const ExcludeSemantics(child: _FrameBlock()),
      );
    }
    final value = controller.value;
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: VideoPlayer(controller),
        ),
        // Paused: the design system's play mark (the orange fade).
        if (!value.isPlaying)
          const IgnorePointer(child: Center(child: StudentPlayMark())),
        if (watermark.isNotEmpty)
          IgnorePointer(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 700),
              alignment: _watermarkAlignment,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  watermark,
                  style: TextStyle(
                    color: context.palette.white.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    shadows: [
                      Shadow(
                        blurRadius: 4,
                        color: context.palette.navyDeep.withValues(alpha: 0.54),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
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

/// The confirm sheet before a counted play (#9 item 4), and the "one more
/// view" request when the server refuses (#9 item 9).
Future<bool> confirmCountedPlay(
  BuildContext context,
  Map<String, dynamic> video,
) async {
  final views = (video['views_left'] as num?)?.toInt() ?? 0;
  final locked = video['locked_reason'];
  if (views <= 0 || locked != null) {
    final feePending = locked == 'FEE_PENDING';
    final noViews = locked == 'NO_VIEWS_LEFT' || (locked == null && views <= 0);
    final reason = switch (locked) {
      'FEE_PENDING' => tr(
        context,
        'Clear your fees to watch this.',
        'इसे देखने के लिए फीस चुकाएँ।',
      ),
      'NOT_YOUR_COURSE' => tr(
        context,
        'This video is for another course.',
        'यह वीडियो दूसरे कोर्स का है।',
      ),
      'ACCESS_ENDED' => tr(
        context,
        'Your access to this video has ended.',
        'इस वीडियो तक पहुँच खत्म हो गई।',
      ),
      'NO_VIEWS_LEFT' => tr(
        context,
        'No views are left for this video.',
        'इस वीडियो के व्यू खत्म हो गए।',
      ),
      'NOT_LINKED' => tr(
        context,
        'Link your account to your admission first.',
        'पहले अपना खाता अपने प्रवेश से जोड़ें।',
      ),
      _ => tr(context, 'This video is locked.', 'यह वीडियो लॉक है।'),
    };
    final ask = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'Video locked', 'वीडियो लॉक')),
        content: Text(reason),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'Close', 'बंद')),
          ),
          if (feePending)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'Pay fees', 'फीस जमा करें')),
            )
          else if (noViews)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                tr(context, 'Ask for one more view', 'एक और व्यू माँगें'),
              ),
            ),
        ],
      ),
    );
    if (ask == true && feePending && context.mounted) {
      context.push(Routes.fees).ignore();
      return false;
    }
    if (ask == true && noViews) {
      final (_, failure) = await getIt<StudentApi>().tryPostJson(
        '/v1/videos/${video['id']}/extra-view-requests',
        {'reason': 'I need one more view.'},
      );
      if (!context.mounted) return false;
      if (failure != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failureLine(failure, context.l10n))),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(context, 'Asked your centre.', 'सेंटर से कह दिया।'),
            ),
          ),
        );
      }
    }
    return false;
  }
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr(context, 'Play this video?', 'यह वीडियो चलाएँ?')),
          content: Text(
            '${tr(context, 'This play uses one view.', 'इस बार एक व्यू लगेगा।')} '
            '${tr(context, 'Views left', 'बचे व्यू')}: $views',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'Cancel', 'रद्द')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'Play', 'चलाएँ')),
            ),
          ],
        ),
      ) ??
      false;
}
