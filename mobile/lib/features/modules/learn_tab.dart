import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_list.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import '../home/home_parts.dart';
import 'api_list_screen.dart';
import 'video_detail_screen.dart';
import 'video_library.dart';

/// Learn (Pack 03 `student.learning`), the shell's Learn tab: the dark
/// block with the Videos / Tests / Interview prep switch and the video
/// counts, then the quiz of the day, this week's videos, the tests and the
/// interview packs.
///
/// "Open till" is the contract's `access_ends_on`, drawn only when the
/// server sends it (null while the course has no end date). The Video cards
/// use the last position to tell watched from unwatched.
///
/// Finding a video (student_app #121, KP 5 Dec 2026): a search over the
/// titles, courses, modules and descriptions; "Continue watching" from
/// `GET /v1/me/videos/continue` (at most three, hidden while searching);
/// then every video grouped by course and module, each with its picture,
/// how far I got and its state. A video opens its own page
/// ([VideoDetailScreen]) with the rules, the feedback and Play.
class LearnTab extends StatefulWidget {
  const LearnTab({super.key});

  @override
  State<LearnTab> createState() => _LearnTabState();
}

class _LearnTabState extends State<LearnTab> {
  int _tab = 0;
  late Future<_LearnData> _future = _load().observed();
  final _search = TextEditingController();
  String _query = '';

  /// How many "Continue watching" videos the tab lists.
  static const continueShown = 3;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_LearnData> _load() async {
    final api = getIt<StudentApi>();
    Future<Map<String, dynamic>?> read(String path) async =>
        (await api.tryGetJsonResult(path)).$1;
    Failure? videosFailure;
    Future<Map<String, dynamic>?> readVideos() async {
      final (data, failure) = await api.tryGetJsonResult('/v1/me/videos');
      videosFailure = failure;
      return data;
    }

    final values = await Future.wait([
      readVideos(),
      read('/v1/me/test-scores'),
      read('/v1/interview-packs'),
      read('/v1/quizzes/daily'),
      read('/v1/quizzes/mock/roles'),
      read('/v1/me/videos/continue'),
    ]);
    return _LearnData(
      videos: values[0],
      videosOff: videosFailure?.code == 'MODULE_OFF',
      scores: values[1],
      packs: values[2],
      daily: values[3],
      mock: values[4],
      continueWatching: values[5],
    );
  }

  void _reload() => setState(() => _future = _load().observed());

  Future<void> _open(Map<String, dynamic> video) async {
    await openVideoPage(context, video);
    if (mounted) _reload();
  }

  Future<void> _openPack(Map<String, dynamic> pack) async {
    final id = '${pack['id'] ?? ''}';
    if (id.isEmpty) return;
    // Opening the pack is the review screen's job in the older flow; here
    // we open the signed link the contract sends.
    final reply = await getIt<StudentApi>().tryGetJson(
      '/v1/interview-packs/$id/file',
    );
    if (!mounted) return;
    final url = Uri.tryParse('${reply?['url'] ?? ''}');
    if (url == null) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    // ignore: unawaited_futures
    launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_LearnData>(
      future: _future,
      builder: (context, snapshot) {
        final (String state, Widget shown) = switch (snapshot) {
          _ when snapshot.connectionState == ConnectionState.waiting => (
            'loading',
            const TabSkeleton(),
          ),
          _ when snapshot.hasError => (
            'failure',
            StudentErrorState(
              failure: snapshot.error is Failure
                  ? snapshot.error as Failure
                  : const UnknownFailure(),
              onRetry: _reload,
            ),
          ),
          _ when snapshot.data == null || !snapshot.data!.any => (
            'empty',
            StudentEmptyState(
              icon: Icons.lock_clock_rounded,
              title: tr(
                context,
                'Learning is not open yet',
                'लर्निंग अभी खुली नहीं है',
              ),
              message: tr(
                context,
                'Your centre opens classes, videos and tests for pilot '
                    'students. Check again later.',
                'आपका सेंटर पायलट छात्रों के लिए क्लास, वीडियो और टेस्ट खोलता है। '
                    'बाद में फिर देखें।',
              ),
              action: OutlinedButton(
                style: StudentButtonStyles.outline(
                  context,
                  size: StudentButtonSize.md,
                  expand: false,
                ),
                onPressed: _reload,
                child: Text(tr(context, 'Check again', 'फिर देखें')),
              ),
            ),
          ),
          _ => ('learn', _content(context, snapshot.data!)),
        };
        return StudentReveal(stateKey: state, child: shown);
      },
    );
  }

  Widget _content(BuildContext context, _LearnData data) {
    final videos = (data.videos?['videos'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final watched = videos
        .where((video) => (video['last_position_s'] as num?) != null)
        .length;
    final left = videos.length - watched;
    final openTill = videos
        .map((video) => _shortDate(context, video['access_ends_on']))
        .firstWhere((date) => date.isNotEmpty, orElse: () => '');
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _LearnHero(
          tab: _tab,
          watched: watched,
          left: left,
          openTill: openTill,
          onTab: (value) => setState(() => _tab = value),
        ),
        Padding(
          padding: const EdgeInsets.all(StudentPageBody.side),
          child: switch (_tab) {
            1 => _testsTab(context, data),
            2 => _interviewTab(context, data),
            _ => _videosTab(context, data, videos),
          },
        ),
      ],
    );
  }

  Widget _videosTab(
    BuildContext context,
    _LearnData data,
    List<Map<String, dynamic>> videos,
  ) {
    final quiz = data.daily;
    final available = quiz?['available'] == true;
    final prompt = (quiz?['questions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (available && prompt != null) ...[
          StudentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(context, 'Quiz of the day', 'आज की क्विज़'),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: RvmSpacing.sm),
                Text(
                  '${prompt['prompt'] ?? ''}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: RvmSpacing.sm),
                FilledButton(
                  style: StudentButtonStyles.dark(
                    context,
                    size: StudentButtonSize.md,
                  ),
                  onPressed: () => context.push(Routes.dailyQuiz),
                  child: Text(
                    tr(context, 'Open full quiz', 'पूरी क्विज़ खोलें'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: StudentPageBody.gap),
        ],
        if (videos.isNotEmpty)
          ..._library(context, data, videos)
        else
          // Say why the list is empty, rather than leaving a blank tab.
          StudentSectionEmpty(
            key: const ValueKey('learn-videos-empty'),
            icon: data.videosOff
                ? Icons.lock_clock_rounded
                : Icons.video_library_outlined,
            message: data.videosOff
                ? tr(
                    context,
                    'Videos are not open yet. Your centre opens them for '
                        'your course.',
                    'वीडियो अभी खुले नहीं हैं। आपका सेंटर आपके कोर्स के लिए '
                        'इन्हें खोलता है।',
                  )
                : tr(
                    context,
                    'No videos yet. Your centre adds them as the course '
                        'goes on.',
                    'अभी कोई वीडियो नहीं। कोर्स के साथ आपका सेंटर इन्हें जोड़ता '
                        'है।',
                  ),
          ),
      ],
    );
  }

  /// The search, Continue watching and the grouped library.
  List<Widget> _library(
    BuildContext context,
    _LearnData data,
    List<Map<String, dynamic>> videos,
  ) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final searching = _query.trim().isNotEmpty;
    final started = searching
        ? const <Map<String, dynamic>>[]
        : videoList(data.continueWatching).take(continueShown).toList();
    final found = videos.where((video) => videoMatches(video, _query)).toList();
    final groups = groupVideos(context, found);
    final manyCourses = groups.length > 1;
    Widget row(Map<String, dynamic> video, {bool showModule = false}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
          child: VideoListRow(
            video: video,
            showModule: showModule,
            onTap: () => _open(video),
          ),
        );
    return [
      StudentField(
        key: const ValueKey('learn-video-search-field'),
        label: tr(context, 'Search videos', 'वीडियो खोजें'),
        child: TextField(
          key: const ValueKey('learn-video-search'),
          controller: _search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: searching
                ? IconButton(
                    tooltip: tr(context, 'Clear the search', 'खोज हटाएँ'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
      ),
      const SizedBox(height: StudentPageBody.gap),
      if (started.isNotEmpty) ...[
        WholeWordsText(
          tr(context, 'Continue watching', 'आगे देखें'),
          key: const ValueKey('learn-continue'),
          style: text.titleLarge,
        ),
        const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
        for (final video in started) row(video, showModule: true),
        const SizedBox(height: StudentPageBody.gap - RvmSpacing.sm),
      ],
      WholeWordsText(
        searching
            ? tr(
                context,
                found.length == 1
                    ? '1 video found'
                    : '${found.length} videos found',
                '${found.length} वीडियो मिले',
              )
            : tr(context, 'All videos', 'सभी वीडियो'),
        style: text.titleLarge,
      ),
      const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
      if (found.isEmpty)
        StudentSectionEmpty(
          key: const ValueKey('learn-videos-no-match'),
          icon: Icons.search_off_rounded,
          message: tr(
            context,
            'No video matches "${_query.trim()}". Try another word.',
            '"${_query.trim()}" से कोई वीडियो नहीं मिला। दूसरा शब्द आज़माएँ।',
          ),
        )
      else
        for (final group in groups) ...[
          if (manyCourses) ...[
            WholeWordsText(group.course, style: text.titleMedium),
            const SizedBox(height: RvmSpacing.sm),
          ],
          for (final module in group.modules) ...[
            WholeWordsText(
              '${module.module} · ${tr(context, module.videos.length == 1 ? '1 video' : '${module.videos.length} videos', '${module.videos.length} वीडियो')}',
              style: text.labelLarge?.copyWith(color: palette.fg2),
            ),
            const SizedBox(height: RvmSpacing.sm),
            for (final video in module.videos) row(video),
            const SizedBox(height: RvmSpacing.xs),
          ],
        ],
      const SizedBox(height: RvmSpacing.xs),
      StudentNote(
        tr(
          context,
          'A view counts after the first 5%. If the app closes, you can '
              'carry on within 60 minutes. Need a video again? Open it and '
              'ask your centre for one more view.',
          'पहले 5% के बाद एक व्यू गिना जाता है। ऐप बंद हो जाए तो 60 मिनट '
              'में आगे देख सकते हैं। वीडियो फिर चाहिए? उसे खोलें और सेंटर से '
              'एक और व्यू माँगें।',
        ),
      ),
    ];
  }

  Widget _testsTab(BuildContext context, _LearnData data) {
    final scores = data.scores;
    final tests = (scores?['tests'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final courses = (scores?['courses'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final overall = scores?['overall_pct'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tests.isNotEmpty || courses.isNotEmpty) ...[
          Text(
            tr(context, 'Tests', 'टेस्ट'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          StudentListCard(
            children: [
              if (tests.isNotEmpty)
                for (final (i, test) in tests.indexed)
                  StudentListRow(
                    title:
                        '${test['module_name'] ?? ''} · ${test['marks'] ?? 0} '
                        '${tr(context, 'of', 'में से')} ${test['max_marks'] ?? 0}',
                    lines: [if (test['pct'] != null) '${test['pct']}%'],
                    showDivider: i < tests.length - 1,
                  )
              else
                for (final (i, course) in courses.indexed)
                  StudentListRow(
                    title:
                        '${course['name'] ?? ''} · ${course['score_pct'] ?? 0}%',
                    showDivider: i < courses.length - 1,
                  ),
            ],
          ),
          const SizedBox(height: StudentPageBody.gap),
        ],
        StudentListCard(
          children: [
            StudentListRow(
              title: tr(context, 'All my marks', 'मेरे सभी अंक'),
              lines: [
                if (overall != null)
                  tr(
                    context,
                    'Course score ${overall is num ? overall.round() : overall}',
                    'कोर्स स्कोर ${overall is num ? overall.round() : overall}',
                  ),
              ],
              onTap: () => context.push(Routes.testMarks),
            ),
            const Divider(height: 1),
            StudentListRow(
              title: tr(context, 'Interview prep', 'इंटरव्यू तैयारी'),
              lines: [
                tr(
                  context,
                  'Packs, quiz of the day, mock quizzes',
                  'पैक, आज की क्विज़, मॉक क्विज़',
                ),
              ],
              onTap: () => context.push(Routes.interviewPrep),
            ),
          ],
        ),
      ],
    );
  }

  Widget _interviewTab(BuildContext context, _LearnData data) {
    final packs = (data.packs?['roles'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final roles = (data.mock?['roles'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentListCard(
          children: [
            StudentListRow(
              title: tr(context, 'Quiz of the day', 'आज की क्विज़'),
              onTap: () => context.push(Routes.dailyQuiz),
            ),
            const Divider(height: 1),
            for (final role in packs)
              for (final pack
                  in (role['packs'] as List<dynamic>? ?? const [])
                      .whereType<Map<String, dynamic>>())
                StudentListRow(
                  title: '${pack['title'] ?? ''}',
                  lines: ['${role['name'] ?? ''}'],
                  onTap: () => _openPack(pack),
                ),
          ],
        ),
        if (roles.isNotEmpty) ...[
          const SizedBox(height: StudentPageBody.gap),
          Text(
            tr(context, 'Mock quizzes', 'मॉक क्विज़'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: RvmSpacing.sm),
          for (final role in roles)
            Padding(
              padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
              child: ModuleCard(
                onTap: () => context.push(Routes.mockQuiz, extra: role),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${role['name'] ?? ''}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    FilledButton(
                      style: StudentButtonStyles.dark(
                        context,
                        size: StudentButtonSize.md,
                        expand: false,
                      ),
                      onPressed: () =>
                          context.push(Routes.mockQuiz, extra: role),
                      child: Text(tr(context, 'Start', 'शुरू करें')),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _LearnData {
  const _LearnData({
    this.videos,
    this.videosOff = false,
    this.scores,
    this.packs,
    this.daily,
    this.mock,
    this.continueWatching,
  });

  final Map<String, dynamic>? videos;

  /// `/v1/me/videos` answered 503 `MODULE_OFF`: videos are not open yet.
  final bool videosOff;
  final Map<String, dynamic>? scores;
  final Map<String, dynamic>? packs;
  final Map<String, dynamic>? daily;
  final Map<String, dynamic>? mock;

  /// `GET /v1/me/videos/continue`: started and not finished, newest first.
  final Map<String, dynamic>? continueWatching;

  bool get any =>
      videos != null ||
      scores != null ||
      packs != null ||
      daily != null ||
      mock != null;
}

/// The dark Learn block: the name, the switch and the video counts.
class _LearnHero extends StatelessWidget {
  const _LearnHero({
    required this.tab,
    required this.watched,
    required this.left,
    required this.openTill,
    required this.onTab,
  });

  final int tab;
  final int watched;
  final int left;
  final String openTill;
  final ValueChanged<int> onTab;

  static const _labels = [
    ('Videos', 'वीडियो'),
    ('Tests', 'टेस्ट'),
    ('Interview prep', 'इंटरव्यू तैयारी'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        StudentPageBody.side,
        RvmSpacing.md,
        StudentPageBody.side,
        RvmSpacing.md,
      ),
      decoration: BoxDecoration(
        color: palette.shell,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(StudentRadii.hero),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: StudentPageBody.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(context, 'Learn', 'लर्निंग'),
                style: text.headlineMedium?.copyWith(color: palette.onShell),
              ),
              const SizedBox(height: RvmSpacing.md),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: palette.shellSurface,
                  borderRadius: BorderRadius.circular(StudentRadii.full),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < _labels.length; i++)
                      Expanded(
                        child: Semantics(
                          selected: i == tab,
                          button: true,
                          child: GestureDetector(
                            onTap: () => onTab(i),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: i == tab ? palette.onShell : null,
                                borderRadius: BorderRadius.circular(
                                  StudentRadii.full,
                                ),
                              ),
                              // Whole words at any text size (#121's
                              // large-text check): smaller, never cut.
                              child: WholeWordsText(
                                tr(context, _labels[i].$1, _labels[i].$2),
                                textAlign: TextAlign.center,
                                style: text.labelSmall?.copyWith(
                                  color: i == tab
                                      ? palette.shell
                                      : palette.shellMuted,
                                  fontWeight: i == tab
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: RvmSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _HeroCount(
                      value: '$watched',
                      label: tr(context, 'Watched', 'देखे'),
                    ),
                  ),
                  Container(width: 1, height: 40, color: palette.shellBorder),
                  Expanded(
                    child: _HeroCount(
                      value: '$left',
                      label: tr(context, 'Left to watch', 'देखने बाकी'),
                    ),
                  ),
                  if (openTill.isNotEmpty) ...[
                    Container(width: 1, height: 40, color: palette.shellBorder),
                    Expanded(
                      child: _HeroCount(
                        value: openTill,
                        label: tr(context, 'Open till', 'तक खुला'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroCount extends StatelessWidget {
  const _HeroCount({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: RvmSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WholeWordsText(
            value,
            style: text.headlineMedium?.copyWith(color: palette.onShell),
          ),
          WholeWordsText(
            label,
            style: text.labelSmall?.copyWith(color: palette.shellMuted),
          ),
        ],
      ),
    );
  }
}

/// "7 Aug" for a date-only server value, or '' when it is missing.
String _shortDate(BuildContext context, Object? value) {
  if (value is! String || value.trim().isEmpty) return '';
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return '';
  final locale = Localizations.localeOf(context).toLanguageTag();
  try {
    return DateFormat('d MMM', locale).format(parsed);
  } catch (_) {
    return DateFormat('d MMM').format(parsed);
  }
}
