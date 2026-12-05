import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';
import 'video_feedback_card.dart';
import 'video_library.dart';
import 'video_player_screen.dart';

/// Opens [video]'s own page; completes when the student comes back from it.
Future<void> openVideoPage(BuildContext context, Map<String, dynamic> video) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => VideoDetailScreen(video: video)),
    );

/// A recorded video's own page (student_app #121, KP 5 Dec 2026), between
/// the library and the player: its picture with how far I got, the title,
/// course, module and length, the centre's description, the view rules in
/// plain words (views left, the access end, where I stopped, why it is
/// locked), my feedback with RVM's reply, and the one main action: Play,
/// Pay fees, or Ask for one more view.
///
/// The page is the confirmation that a play uses a view, so Play opens the
/// player straight away. Coming back, the page reads the library again for
/// this video's new views and position, and builds the feedback card anew
/// (watching makes the stars possible).
class VideoDetailScreen extends StatefulWidget {
  const VideoDetailScreen({super.key, required this.video});

  final Map<String, dynamic> video;

  @override
  State<VideoDetailScreen> createState() => _VideoDetailScreenState();
}

class _VideoDetailScreenState extends State<VideoDetailScreen> {
  late Map<String, dynamic> _video = widget.video;
  int _plays = 0;
  bool _asking = false;
  bool _asked = false;

  String get _id => '${_video['id'] ?? ''}';

  Future<void> _play() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoPlaybackScreen(video: _video),
      ),
    );
    if (!mounted) return;
    final (data, _) = await getIt<StudentApi>().tryGetJsonResult(
      '/v1/me/videos',
    );
    if (!mounted) return;
    final fresh = videoList(
      data,
    ).where((video) => '${video['id'] ?? ''}' == _id).firstOrNull;
    setState(() {
      if (fresh != null) _video = fresh;
      _plays++;
    });
  }

  Future<void> _ask() async {
    setState(() => _asking = true);
    final open = await askForExtraView(context, _id);
    if (!mounted) return;
    setState(() {
      _asking = false;
      _asked = open;
    });
  }

  Widget? _action(BuildContext context) {
    if (videoPlayable(_video)) {
      final at = _video['last_position_s'];
      final progress = videoProgress(_video);
      final carryOn = at is num && at > 0 && (progress ?? 0) < 0.95;
      return StudentFadeButton(
        key: const ValueKey('video-page-play'),
        onPressed: _play,
        icon: Icons.play_arrow_rounded,
        child: Text(
          carryOn
              ? tr(context, 'Carry on watching', 'आगे देखें')
              : tr(context, 'Play', 'चलाएँ'),
        ),
      );
    }
    if (_video['locked_reason'] == 'FEE_PENDING') {
      return StudentFadeButton(
        key: const ValueKey('video-page-pay'),
        onPressed: () => context.push(Routes.fees),
        child: Text(tr(context, 'Pay fees', 'फीस जमा करें')),
      );
    }
    if (videoNeedsView(_video)) {
      return StudentFadeButton(
        key: const ValueKey('video-page-ask'),
        onPressed: _asked || _asking ? null : _ask,
        busy: _asking,
        child: Text(
          _asked
              ? tr(
                  context,
                  'Asked. Your centre will answer.',
                  'कह दिया। सेंटर जवाब देगा।',
                )
              : tr(context, 'Ask for one more view', 'एक और व्यू माँगें'),
        ),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final module = '${_video['module_name'] ?? ''}'.trim();
    final length = videoMinutes(context, _video['duration_s']);
    final caption = [
      videoCourseName(context, _video),
      if (module.isNotEmpty) module,
      if (length.isNotEmpty) length,
    ].join(' · ');
    final about = '${_video['description'] ?? ''}'.trim();
    final action = _action(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Video', 'वीडियो'))),
      bottomNavigationBar: action == null
          ? null
          : StudentBottomAction(child: action),
      body: StudentPageBody(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => VideoThumb(
              video: _video,
              height: constraints.maxWidth * 9 / 16,
              bigMark: true,
            ),
          ),
          StudentStack(
            children: [
              WholeWordsText(
                '${_video['title'] ?? ''}',
                style: text.headlineSmall,
              ),
              WholeWordsText(
                caption,
                style: text.bodyMedium?.copyWith(color: palette.fg2),
              ),
              if (about.isNotEmpty) StudentParagraph(about),
            ],
          ),
          VideoRulesCard(video: _video),
          if (_id.isNotEmpty)
            VideoFeedbackCard(
              key: ValueKey('video-page-feedback-$_plays'),
              videoId: _id,
            ),
        ],
      ),
    );
  }
}

/// "How this video plays": the video's state, views left and how a view is
/// counted, the access end, where I stopped, the 60-minute carry-on, and
/// why it is locked. The same words as the player's ([VideoPlaybackScreen]).
class VideoRulesCard extends StatelessWidget {
  const VideoRulesCard({super.key, required this.video});

  final Map<String, dynamic> video;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final state = videoState(context, video);
    final locked = video['locked_reason'];
    final views = (video['views_left'] as num?)?.toInt() ?? 0;
    final accessEnd = videoDate(context, video['access_ends_on']);
    final at = video['last_position_s'];
    final progress = videoProgress(video);
    final num? stoppedAt = at is num && at > 0 && (progress ?? 0) < 0.95
        ? at
        : null;
    return StudentCard(
      key: const ValueKey('video-rules'),
      child: StudentStack(
        children: [
          WholeWordsText(
            tr(context, 'How this video plays', 'यह वीडियो कैसे चलता है'),
            style: text.titleSmall,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StudentPill(label: state.label, tone: state.tone),
          ),
          if (locked == null && views > 0)
            _RuleLine(
              icon: Icons.visibility_outlined,
              text: views == 1
                  ? tr(
                      context,
                      'You have 1 view left. A view is used once 5% has '
                          'played.',
                      'आपके पास 1 व्यू बचा है। 5% चलने पर एक व्यू लग जाता है।',
                    )
                  : tr(
                      context,
                      'You have $views views left. A view is used once 5% '
                          'has played.',
                      'आपके पास $views व्यू बचे हैं। 5% चलने पर एक व्यू लग '
                          'जाता है।',
                    ),
            ),
          if (accessEnd.isNotEmpty)
            _RuleLine(
              icon: Icons.event_outlined,
              text: tr(
                context,
                'Open till $accessEnd.',
                '$accessEnd तक खुला है।',
              ),
            ),
          if (stoppedAt != null)
            _RuleLine(
              icon: Icons.history_rounded,
              text: tr(
                context,
                'You stopped at ${videoClock(stoppedAt)}. Playing carries on from '
                    'there.',
                'आप ${videoClock(stoppedAt)} पर रुके थे। चलाने पर वहीं से आगे चलेगा।',
              ),
            ),
          if (locked == null && views > 0)
            _RuleLine(
              icon: Icons.timer_outlined,
              text: tr(
                context,
                'If the app closes, carry on within 60 minutes without '
                    'using another view.',
                'ऐप बंद हो जाए तो 60 मिनट में बिना नया व्यू लगाए आगे देखें।',
              ),
            ),
          if (locked != null || views <= 0)
            StudentNote(videoLockedLine(context, locked ?? 'NO_VIEWS_LEFT')),
          if (videoNeedsView(video))
            _RuleLine(
              icon: Icons.replay_rounded,
              text: tr(
                context,
                'Need it again for a test? Ask your centre for one more view.',
                'टेस्ट के लिए फिर चाहिए? सेंटर से एक और व्यू माँगें।',
              ),
            ),
        ],
      ),
    );
  }
}

class _RuleLine extends StatelessWidget {
  const _RuleLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 20, color: palette.fg2),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: WholeWordsText(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
