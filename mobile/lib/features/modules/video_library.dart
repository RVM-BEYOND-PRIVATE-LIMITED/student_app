import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/photo_block.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';

/// The recorded-video library's shared parts (student_app #121, KP 5 Dec
/// 2026): finding a video (groups by course and module, a search), the
/// video's picture with how far I got, and the view rules in plain words
/// (views left, the access end, why a video is locked, asking for one more
/// view). The Learn tab, Home, the Learning screen, the video page and the
/// player all use them, so a rule reads the same everywhere.

/// The videos in a `/v1/me/videos` (or `/continue`) answer.
List<Map<String, dynamic>> videoList(Map<String, dynamic>? json) =>
    (json?['videos'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

String _text(Object? value) => value == null ? '' : '$value'.trim();

/// The course a video belongs to, as the student reads it: the course's
/// name, "Class recordings" for a batch's class recording without one, or
/// "Other videos".
String videoCourseName(BuildContext context, Map<String, dynamic> video) {
  final course = video['course'];
  final name = course is Map ? _text(course['name']) : '';
  if (name.isNotEmpty) return name;
  if (video['kind'] == 'class_recording') {
    return tr(context, 'Class recordings', 'क्लास रिकॉर्डिंग');
  }
  return tr(context, 'Other videos', 'दूसरे वीडियो');
}

/// The module a video belongs to, or "More videos" when it has none.
String videoModuleName(BuildContext context, Map<String, dynamic> video) {
  final name = _text(video['module_name']);
  return name.isEmpty ? tr(context, 'More videos', 'और वीडियो') : name;
}

/// Whether [video] matches what the student typed: every word of [query]
/// is somewhere in its title, course, module or description, in any case.
/// An empty query matches every video.
bool videoMatches(Map<String, dynamic> video, String query) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty);
  if (words.isEmpty) return true;
  final course = video['course'];
  final haystack = [
    _text(video['title']),
    if (course is Map) _text(course['name']),
    _text(video['module_name']),
    _text(video['description']),
  ].join(' ').toLowerCase();
  return words.every(haystack.contains);
}

/// One module's videos inside a course group.
typedef VideoModuleGroup = ({String module, List<Map<String, dynamic>> videos});

/// One course's modules, in the library's order.
typedef VideoCourseGroup = ({String course, List<VideoModuleGroup> modules});

/// [videos] grouped by course, then by module. Groups keep the order in
/// which the server first lists them, and each keeps the server's order of
/// its videos (the centre's order for the course).
List<VideoCourseGroup> groupVideos(
  BuildContext context,
  List<Map<String, dynamic>> videos,
) {
  final courses = <String, Map<String, List<Map<String, dynamic>>>>{};
  for (final video in videos) {
    final modules = courses.putIfAbsent(
      videoCourseName(context, video),
      () => {},
    );
    modules.putIfAbsent(videoModuleName(context, video), () => []).add(video);
  }
  return [
    for (final MapEntry(key: course, value: modules) in courses.entries)
      (
        course: course,
        modules: [
          for (final MapEntry(key: module, value: list) in modules.entries)
            (module: module, videos: list),
        ],
      ),
  ];
}

/// How far into [video] I got, 0 to 1, or null when I never started it
/// (or its length is not known).
double? videoProgress(Map<String, dynamic> video) {
  final at = video['last_position_s'];
  final length = video['duration_s'];
  if (at is! num || length is! num || length <= 0) return null;
  return (at / length).clamp(0.0, 1.0).toDouble();
}

/// "12 min" for a length in seconds, or '' when it is missing.
String videoMinutes(BuildContext context, Object? seconds) =>
    seconds is num && seconds > 0
    ? '${(seconds / 60).ceil()} ${tr(context, 'min', 'मिनट')}'
    : '';

/// "7 Aug 2027" for a date-only server value, or '' when it is missing.
String videoDate(BuildContext context, Object? value) {
  if (value is! String || value.trim().isEmpty) return '';
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return '';
  final locale = Localizations.localeOf(context).toLanguageTag();
  try {
    return DateFormat('d MMM y', locale).format(parsed);
  } catch (_) {
    return DateFormat('d MMM y').format(parsed);
  }
}

/// "12:34" (or "1:02:03") for a position in seconds.
String videoClock(num seconds) {
  final s = seconds < 0 ? 0 : seconds.toInt();
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = (s % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$sec' : '$m:$sec';
}

/// Whether [video] can be played now: not locked and a view left.
bool videoPlayable(Map<String, dynamic> video) =>
    video['locked_reason'] == null &&
    ((video['views_left'] as num?)?.toInt() ?? 0) > 0;

/// Whether the student may ask the centre for one more view: no views left
/// and no other lock in the way.
bool videoNeedsView(Map<String, dynamic> video) {
  final locked = video['locked_reason'];
  return locked == 'NO_VIEWS_LEFT' ||
      (locked == null && ((video['views_left'] as num?)?.toInt() ?? 0) <= 0);
}

/// The short state of a video for its pill: views left (good news), no
/// views left or fees to pay (the danger tint), or another lock (plain).
({String label, StudentPillTone tone}) videoState(
  BuildContext context,
  Map<String, dynamic> video,
) {
  final views = (video['views_left'] as num?)?.toInt() ?? 0;
  return switch (video['locked_reason']) {
    'FEE_PENDING' => (
      label: tr(context, 'Opens when fees are paid', 'फीस के बाद खुलेगा'),
      tone: StudentPillTone.bad,
    ),
    'NOT_YOUR_COURSE' => (
      label: tr(context, 'Not in your course', 'आपके कोर्स में नहीं'),
      tone: StudentPillTone.neutral,
    ),
    'ACCESS_ENDED' => (
      label: tr(context, 'Access ended', 'पहुँच खत्म'),
      tone: StudentPillTone.neutral,
    ),
    'NOT_LINKED' => (
      label: tr(context, 'Link your account', 'खाता जोड़ें'),
      tone: StudentPillTone.neutral,
    ),
    'NO_VIEWS_LEFT' => (
      label: tr(context, 'No views left', 'व्यू खत्म'),
      tone: StudentPillTone.bad,
    ),
    null when views <= 0 => (
      label: tr(context, 'No views left', 'व्यू खत्म'),
      tone: StudentPillTone.bad,
    ),
    null => (
      label: views == 1
          ? tr(context, '1 view left', '1 व्यू बचा')
          : tr(context, '$views views left', '$views व्यू बचे'),
      tone: StudentPillTone.good,
    ),
    _ => (label: tr(context, 'Locked', 'बंद'), tone: StudentPillTone.neutral),
  };
}

/// Why a locked video does not play, as one sentence.
String videoLockedLine(BuildContext context, Object? reason) =>
    switch (reason) {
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

/// Asks the centre for one more view of [videoId] (#185's desk decides
/// it) and says how it went. True when the request is open, including when
/// one was already open (`REQUEST_OPEN`): either way the centre has it.
Future<bool> askForExtraView(
  BuildContext context,
  String videoId, {
  String reason = 'I need one more view.',
}) async {
  if (videoId.isEmpty) return false;
  final (_, failure) = await getIt<StudentApi>().tryPostJson(
    '/v1/videos/${Uri.encodeComponent(videoId)}/extra-view-requests',
    {'reason': reason},
  );
  if (!context.mounted) return failure == null;
  final already = failure?.code == 'REQUEST_OPEN';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        failure == null
            ? tr(
                context,
                'Asked your centre. They will answer.',
                'सेंटर से कह दिया। वे जवाब देंगे।',
              )
            : already
            ? tr(
                context,
                'You already asked for this video. Your centre will answer.',
                'आप इस वीडियो के लिए पहले ही कह चुके हैं। सेंटर जवाब देगा।',
              )
            : failureLine(failure, context.l10n),
      ),
    ),
  );
  return failure == null || already;
}

/// A video's picture (0.44.0 `thumbnail_url`) on the photo block, with the
/// play mark (or a tick once watched to the end, a lock when it cannot
/// play) and, once started, how far I got as an orange bar along its foot.
/// With no picture it is the plain dark block.
class VideoThumb extends StatelessWidget {
  const VideoThumb({
    super.key,
    required this.video,
    required this.height,
    this.bigMark = false,
  });

  final Map<String, dynamic> video;
  final double height;

  /// The design system's round play mark (the video page) rather than a
  /// small icon (a list row).
  final bool bigMark;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final url = _text(video['thumbnail_url']);
    final progress = videoProgress(video);
    final playable = videoPlayable(video);
    final finished = progress != null && progress >= 0.95;
    final IconData icon = !playable
        ? Icons.lock_rounded
        : finished
        ? Icons.check_rounded
        : Icons.play_arrow_rounded;
    return ExcludeSemantics(
      child: StudentPhotoBlock(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url.startsWith('https://') || url.startsWith('http://'))
              Image.network(
                url,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            Center(
              child: bigMark && playable
                  ? const StudentPlayMark()
                  : Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: palette.photo.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        color: palette.onPhoto,
                        size: bigMark ? 32 : 22,
                      ),
                    ),
            ),
            if (progress != null && progress > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  color: palette.accent,
                  backgroundColor: palette.onPhoto.withValues(alpha: 0.24),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One video in a list: its picture, the title, the course or module, the
/// length (or where I stopped), the access end, and its state as a pill.
/// The whole row opens the video page.
class VideoListRow extends StatelessWidget {
  const VideoListRow({
    super.key,
    required this.video,
    required this.onTap,
    this.showModule = true,
  });

  final Map<String, dynamic> video;
  final VoidCallback onTap;

  /// Name the module in the caption (off under a module's own heading).
  final bool showModule;

  /// The picture's width; its height keeps the video's 16:9.
  static const thumbWidth = 104.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final at = video['last_position_s'];
    final progress = videoProgress(video);
    final accessEnd = videoDate(context, video['access_ends_on']);
    final length = videoMinutes(context, video['duration_s']);
    final caption = [
      if (showModule && _text(video['module_name']).isNotEmpty)
        _text(video['module_name']),
      if (at is num && at > 0 && progress != null && progress < 0.95)
        tr(context, 'Stopped at ${videoClock(at)}', '${videoClock(at)} पर रुके')
      else if (length.isNotEmpty)
        length,
      if (accessEnd.isNotEmpty)
        tr(context, 'Open till $accessEnd', '$accessEnd तक खुला'),
    ].join(' · ');
    final state = videoState(context, video);
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(StudentRadii.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RvmSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: thumbWidth,
                child: VideoThumb(video: video, height: thumbWidth * 9 / 16),
              ),
              const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WholeWordsText(
                      _text(video['title']),
                      style: text.titleSmall,
                    ),
                    if (caption.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      WholeWordsText(
                        caption,
                        style: text.bodySmall?.copyWith(color: palette.fg2),
                      ),
                    ],
                    const SizedBox(height: RvmSpacing.xs),
                    StudentPill(label: state.label, tone: state.tone),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
