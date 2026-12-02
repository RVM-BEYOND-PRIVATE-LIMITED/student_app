import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/format/display_format.dart';
import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_list.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import 'api_list_screen.dart';
import 'learning_quizzes.dart';

/// A short date for a date-only server value (a batch start, a test day):
/// "Mon 7 Dec" in English, the same shape in Hindi.
String _dayMonth(BuildContext context, String? iso) {
  final parsed = DateTime.tryParse(iso ?? '');
  if (parsed == null) return '';
  final locale = Localizations.localeOf(context).toLanguageTag();
  try {
    return DateFormat('EEE d MMM', locale).format(parsed);
  } catch (_) {
    return DateFormat('EEE d MMM').format(parsed);
  }
}

/// A dark hero block under the shell's app bar, its bottom corners rounded,
/// as Pack 03 draws the summary of Fees, Test marks and Interview prep.
class _DarkHero extends StatelessWidget {
  const _DarkHero({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        StudentPageBody.side,
        RvmSpacing.md,
        StudentPageBody.side,
        RvmSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: context.palette.shell,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(StudentRadii.hero),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: StudentPageBody.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// One labelled figure on the dark summary block: the muted caption, then
/// the value in the display face.
class _HeroFigure extends StatelessWidget {
  const _HeroFigure({
    required this.caption,
    required this.value,
    this.alignEnd = false,
  });

  final String caption;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          caption,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: text.bodySmall?.copyWith(color: palette.shellMuted),
        ),
        const SizedBox(height: 2),
        HeadlineText(
          value,
          style: text.headlineMedium?.copyWith(color: palette.onShell),
        ),
      ],
    );
  }
}

/* ── Courses ─────────────────────────────────────────────────────────── */

/// All courses and their prices (Pack 03 `student.courses`), read from
/// `/v1/public/courses`. The app shows the price the server sends and
/// never works one out. The family chips filter by the course family the
/// server sends (contract 0.42.0), and a course's short name is used on its
/// card when it sends one. The search filters the names on the phone (the
/// backend needs no call).
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = _load().observed();
  final _search = TextEditingController();
  String _query = '';
  String? _family;

  Future<(Map<String, dynamic>?, Failure?)> _load() =>
      getIt<StudentApi>().tryGetJsonResult('/v1/public/courses');

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _future = _load().observed());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'All courses', 'सभी कोर्स')),
        actions: [
          if (_search.text.isNotEmpty)
            IconButton(
              tooltip: tr(context, 'Clear search', 'खोज साफ़ करें'),
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _search.clear();
                setState(() => _query = '');
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              StudentPageBody.side,
              0,
              StudentPageBody.side,
              RvmSpacing.sm,
            ),
            child: TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: InputDecoration(
                hintText: tr(context, 'Search courses', 'कोर्स खोजें'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
        ),
      ),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final all = [
            for (final row in asList(data?['courses']))
              PublicCourse.fromJson(asMap(row)),
          ];
          final families = <String, String>{};
          for (final course in all) {
            final slug = course.family;
            final label = course.familyLabel;
            if (slug != null && slug.isNotEmpty && label != null) {
              families[slug] = label;
            }
          }
          final query = _query.toLowerCase();
          final courses = all.where((course) {
            if (_family != null && course.family != _family) return false;
            if (query.isEmpty) return true;
            return course.name.toLowerCase().contains(query) ||
                course.label.toLowerCase().contains(query);
          }).toList();
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 4),
            ),
            _ when failure != null => (
              'failure',
              StudentErrorState(failure: failure, onRetry: _reload),
            ),
            _ when all.isEmpty => (
              'empty',
              StudentEmptyState(
                icon: Icons.menu_book_outlined,
                title: tr(
                  context,
                  'No courses to show.',
                  'दिखाने के लिए कोई कोर्स नहीं।',
                ),
                action: OutlinedButton(
                  style: StudentButtonStyles.outline(
                    context,
                    size: StudentButtonSize.md,
                    expand: false,
                  ),
                  onPressed: _reload,
                  child: Text(tr(context, 'Try again', 'फिर कोशिश करें')),
                ),
              ),
            ),
            _ => ('list', _content(context, courses, families)),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(
    BuildContext context,
    List<PublicCourse> courses,
    Map<String, String> families,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        try {
          await _future;
        } catch (_) {}
      },
      child: StudentPageBody(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (families.isNotEmpty)
            Wrap(
              spacing: RvmSpacing.sm,
              runSpacing: RvmSpacing.xs,
              children: [
                ChoiceChip(
                  selected: _family == null,
                  onSelected: (_) => setState(() => _family = null),
                  label: Text(tr(context, 'All', 'सभी')),
                ),
                for (final entry in families.entries)
                  ChoiceChip(
                    selected: _family == entry.key,
                    onSelected: (_) => setState(() => _family = entry.key),
                    label: Text(entry.value),
                  ),
              ],
            ),
          // The design's long-course marketing block (Pack 03 student.courses).
          // It is the CEO's own copy, shown only beside the real course list,
          // and its action opens the same join flow as a course card.
          if (courses.isNotEmpty && _family == null && _query.isEmpty)
            const _LongCourseHero(),
          if (courses.isEmpty)
            StudentSectionEmpty(
              icon: Icons.menu_book_outlined,
              message: tr(
                context,
                'No course matches this filter.',
                'इस फ़िल्टर से कोई कोर्स नहीं मिला।',
              ),
            ),
          for (final course in courses) _CourseCard(course: course),
          StudentNote(
            tr(
              context,
              'Prices are the full course fee. Pay ₹1,000 to book your seat, '
                  'the rest in instalments your centre sets.',
              'कीमतें पूरी कोर्स फीस हैं। सीट बुक करने के लिए ₹1,000 दें, बाकी '
                  'किश्तों में जो आपका सेंटर तय करेगा।',
            ),
          ),
        ],
      ),
    );
  }
}

/// The design's long-course block (Pack 03 `student.courses`): a marketing
/// card above the real course list. Its copy and price are the CEO's design;
/// its action opens the same join flow as a course card.
class _LongCourseHero extends StatelessWidget {
  const _LongCourseHero();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(StudentRadii.card),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(RvmSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StudentPill(
              label: tr(context, 'New · long course', 'नया · लंबा कोर्स'),
            ),
            const SizedBox(height: RvmSpacing.sm),
            Text(
              tr(context, '7-month long course', '7 महीने का लंबा कोर्स'),
              style: text.titleLarge,
            ),
            const SizedBox(height: 2),
            Text(
              tr(
                context,
                'Design, CAM and machining in one programme, with more time '
                    'on the machines. First batch Mon 1 Mar 2027.',
                'डिज़ाइन, CAM और मशीनिंग एक ही प्रोग्राम में, मशीनों पर अधिक '
                    'समय के साथ। पहला बैच सोम 1 मार्च 2027।',
              ),
              style: text.bodySmall?.copyWith(color: palette.fg2),
            ),
            const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    MoneyText.fromPaise(6500000),
                    style: text.titleSmall,
                  ),
                ),
                OutlinedButton(
                  style: StudentButtonStyles.outline(
                    context,
                    size: StudentButtonSize.md,
                    expand: false,
                  ),
                  onPressed: () => context.push(Routes.joinHolding),
                  child: Text(tr(context, 'See details', 'विवरण देखें')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course});

  final PublicCourse course;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final name = course.label;
    final summary = course.summary ?? '';
    final duration = course.duration ?? '';
    final price = course.pricePaise;
    final next = course.nextBatches.isEmpty ? null : course.nextBatches.first;
    final facts = [
      if (duration.isNotEmpty) duration,
      if (summary.isNotEmpty) summary,
    ].join(' · ');
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(StudentRadii.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.joinHolding),
        child: Padding(
          padding: const EdgeInsets.all(RvmSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: text.titleLarge),
              if (facts.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  facts,
                  style: text.bodySmall?.copyWith(color: palette.fg2),
                ),
              ],
              const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
              Wrap(
                spacing: RvmSpacing.sm,
                runSpacing: RvmSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (course.familyLabel != null)
                    StudentPill(label: course.familyLabel!),
                  if (next != null && next.startDate != null)
                    StudentPill(
                      label: tr(
                        context,
                        'Next batch ${_dayMonth(context, next.startDate)}',
                        'अगला बैच ${_dayMonth(context, next.startDate)}',
                      ),
                    ),
                  Text(MoneyText.fromPaise(price), style: text.titleSmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ── Test marks ──────────────────────────────────────────────────────── */

/// Test marks (Pack 03 `student.test_marks`): the course score and how many
/// tests were taken of those planned on the dark block, the average's
/// meaning under it, each module test, the per-course "N of M", and the
/// tests coming up. A figure the server does not send is left out.
class TestMarksScreen extends StatefulWidget {
  const TestMarksScreen({super.key});

  @override
  State<TestMarksScreen> createState() => _TestMarksScreenState();
}

class _TestMarksScreenState extends State<TestMarksScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = _load().observed();

  Future<(Map<String, dynamic>?, Failure?)> _load() =>
      getIt<StudentApi>().tryGetJsonResult('/v1/me/test-scores');

  void _reload() => setState(() => _future = _load().observed());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Test marks', 'टेस्ट अंक'))),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final tests = (data?['tests'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 3),
            ),
            _ when failure != null => (
              'failure',
              StudentErrorState(failure: failure, onRetry: _reload),
            ),
            _ when tests.isEmpty => (
              'empty',
              StudentEmptyState(
                icon: Icons.bar_chart_rounded,
                title: tr(context, 'No tests yet.', 'अभी कोई टेस्ट नहीं।'),
                message: tr(
                  context,
                  'Your module tests show here once your faculty enters them.',
                  'फैकल्टी के अंक डालने पर आपके मॉड्यूल टेस्ट यहाँ दिखेंगे।',
                ),
              ),
            ),
            _ => ('marks', _content(context, data ?? const {})),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> data) {
    final tests = (data['tests'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final courses = (data['courses'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final upcoming = (data['upcoming'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final overall = data['overall_pct'];
    final score = overall is num ? '${overall.round()}' : '—';
    final fraction = overall is num ? (overall / 100).clamp(0.0, 1.0) : 0.0;
    final taken = data['tests_taken'] is num
        ? (data['tests_taken'] as num).toInt()
        : tests.length;
    final planned = data['tests_planned'] is num
        ? (data['tests_planned'] as num).toInt()
        : null;
    final takenText = planned == null ? '$taken' : '$taken of $planned';
    final palette = context.palette;
    String line(Map<String, dynamic> test) {
      final date = _dayMonth(context, '${test['test_date']}');
      final marks = test['marks'];
      final max = test['max_marks'];
      final absent = test['absent'] == true;
      final result = absent
          ? tr(context, 'Absent', 'अनुपस्थित')
          : '${marks ?? '—'} ${tr(context, 'of', 'में से')} ${max ?? '—'}';
      return [if (date.isNotEmpty) date, result].join(' · ');
    }

    String courseLine(Map<String, dynamic> course) {
      final pct = course['score_pct'];
      final testsDone = course['tests'];
      final testsPlanned = course['tests_planned'];
      final parts = <String>[
        if (pct is num) '${pct.round()}%',
        if (testsDone is num && testsPlanned is num)
          '${testsDone.toInt()} ${tr(context, 'of', 'में से')} '
              '${testsPlanned.toInt()}'
        else if (testsPlanned is num)
          '${testsPlanned.toInt()} ${tr(context, 'planned', 'नियोजित')}',
      ];
      return parts.join(' · ');
    }

    final titles = [for (final test in tests) '${test['module_name'] ?? ''}'];
    final lines = [for (final test in tests) line(test)];
    final courseTitles = [
      for (final course in courses) '${course['name'] ?? ''}',
    ];
    final courseLines = [for (final course in courses) courseLine(course)];
    final upcomingTitles = [
      for (final test in upcoming) '${test['module_name'] ?? ''}',
    ];
    final upcomingLines = [
      for (final test in upcoming)
        [
          if ('${test['course_name'] ?? ''}'.isNotEmpty)
            '${test['course_name']}',
          _dayMonth(context, '${test['test_date']}'),
          if (test['max_marks'] is num)
            '${tr(context, 'out of', 'में से')} ${test['max_marks']}',
        ].where((part) => part.isNotEmpty).join(' · '),
    ];
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _DarkHero(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _HeroFigure(
                    caption: tr(context, 'Course score', 'कोर्स स्कोर'),
                    value: score,
                  ),
                ),
                _HeroFigure(
                  caption: tr(context, 'Tests taken', 'दिए गए टेस्ट'),
                  value: takenText,
                  alignEnd: true,
                ),
              ],
            ),
            const SizedBox(height: RvmSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(StudentRadii.full),
              child: LinearProgressIndicator(
                value: fraction.toDouble(),
                minHeight: 10,
                color: palette.accent,
                backgroundColor: palette.shellSurface2,
              ),
            ),
            const SizedBox(height: RvmSpacing.md),
            Text(
              tr(
                context,
                'The average of your module tests. Companies you apply to can '
                    'see this number.',
                'यह आपके मॉड्यूल टेस्ट का औसत है। जिन कंपनियों में आप आवेदन करते '
                    'हैं, वे यह संख्या देख सकती हैं।',
              ),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.shellMuted),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(StudentPageBody.side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StudentListCard(
                children: [
                  for (var i = 0; i < tests.length; i++)
                    StudentListRow(
                      title: titles[i],
                      lines: [lines[i]],
                      showDivider: i < tests.length - 1,
                      fitTitlesWith: titles,
                      fitLinesWith: lines,
                    ),
                ],
              ),
              if (courses.isNotEmpty) ...[
                const SizedBox(height: StudentPageBody.gap),
                StudentSectionTitle(
                  tr(context, 'By course', 'कोर्स के अनुसार'),
                ),
                const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                StudentListCard(
                  children: [
                    for (var i = 0; i < courses.length; i++)
                      StudentListRow(
                        title: courseTitles[i],
                        lines: [courseLines[i]],
                        showDivider: i < courses.length - 1,
                        fitTitlesWith: courseTitles,
                        fitLinesWith: courseLines,
                      ),
                  ],
                ),
              ],
              if (upcoming.isNotEmpty) ...[
                const SizedBox(height: StudentPageBody.gap),
                StudentSectionTitle(tr(context, 'Coming up', 'आगे आने वाले')),
                const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                StudentListCard(
                  children: [
                    for (var i = 0; i < upcoming.length; i++)
                      StudentListRow(
                        title: upcomingTitles[i],
                        lines: [upcomingLines[i]],
                        showDivider: i < upcoming.length - 1,
                        fitTitlesWith: upcomingTitles,
                        fitLinesWith: upcomingLines,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: StudentPageBody.gap),
              FilledButton(
                style: StudentButtonStyles.dark(
                  context,
                  size: StudentButtonSize.lg,
                ),
                onPressed: () => context.push(Routes.mockQuiz),
                child: Text(
                  tr(
                    context,
                    'Practise with a mock quiz',
                    'मॉक क्विज़ से अभ्यास करें',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* ── Interview prep ──────────────────────────────────────────────────── */

/// Interview prep (Pack 03 `student.interview_prep`): packs by job role,
/// the quiz of the day and timed mock quizzes. Each pack opens with a
/// 5-minute link or its 24-hour "save for offline" link (`/download`). A
/// mock role shows the number of questions, the minutes, the attempts made
/// and the last attempt, whose answers open from `GET
/// /v1/quizzes/mock/attempts/{id}`.
class InterviewPrepScreen extends StatefulWidget {
  const InterviewPrepScreen({super.key});

  @override
  State<InterviewPrepScreen> createState() => _InterviewPrepScreenState();
}

class _InterviewPrepScreenState extends State<InterviewPrepScreen> {
  late Future<_PrepData> _future = _load().observed();

  Future<_PrepData> _load() async {
    final api = getIt<StudentApi>();
    final values = await Future.wait([
      api.tryGetJsonResult('/v1/interview-packs'),
      api.tryGetJsonResult('/v1/quizzes/mock/roles'),
      api.tryGetJsonResult('/v1/quizzes/daily'),
    ]);
    return _PrepData(packs: values[0], roles: values[1], daily: values[2]);
  }

  void _reload() => setState(() => _future = _load().observed());

  Future<void> _openPack(Map<String, dynamic> pack) async {
    final id = '${pack['id'] ?? ''}';
    if (id.isEmpty) return;
    final reply = await getIt<StudentApi>().tryGetJson(
      '/v1/interview-packs/$id/file',
    );
    if (!mounted) return;
    final url = Uri.tryParse('${reply?['url'] ?? ''}');
    if (url == null) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      showFailureSnackBar(context, const UnknownFailure());
    }
  }

  /// The 24-hour link (`/download`) for reading the pack later. The phone's
  /// viewer saves the copy; the app never makes its own public link.
  Future<void> _downloadPack(Map<String, dynamic> pack) async {
    final id = '${pack['id'] ?? ''}';
    if (id.isEmpty) return;
    final reply = await getIt<StudentApi>().tryGetJson(
      '/v1/interview-packs/$id/download',
    );
    if (!mounted) return;
    final url = Uri.tryParse('${reply?['url'] ?? ''}');
    if (url == null) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (!opened) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Opens for 24 hours. Save it in your viewer to read offline.',
              '24 घंटे के लिए खुलता है। ऑफ़लाइन पढ़ने के लिए इसे अपने व्यूअर में सहेजें।',
            ),
          ),
        ),
      );
  }

  /// A submitted mock attempt: its questions, the answer chosen and the
  /// right one.
  Future<void> _openAttempt(Map<String, dynamic> last) async {
    final id = '${last['id'] ?? ''}';
    if (id.isEmpty) return;
    final (attempt, failure) = await getIt<StudentApi>().tryGetJsonResult(
      '/v1/quizzes/mock/attempts/$id',
    );
    if (!mounted) return;
    if (failure != null || attempt == null) {
      showFailureSnackBar(context, failure ?? const UnknownFailure());
      return;
    }
    final questions = (attempt['questions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          '${attempt['title'] ?? tr(context, 'Mock result', 'मॉक परिणाम')}',
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${attempt['score'] ?? 0} ${tr(context, 'of', 'में से')} '
              '${attempt['max_score'] ?? 0}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: RvmSpacing.sm),
            for (final question in questions) ...[
              Text(
                '${question['prompt'] ?? ''}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                tr(
                  context,
                  'Your answer: ${question['chosen'] ?? '—'} · '
                      'Right: ${question['answer'] ?? '—'}',
                  'आपका जवाब: ${question['chosen'] ?? '—'} · '
                      'सही: ${question['answer'] ?? '—'}',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: RvmSpacing.sm),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(tr(context, 'Close', 'बंद करें')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Interview prep', 'इंटरव्यू तैयारी')),
      ),
      body: FutureBuilder<_PrepData>(
        future: _future,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final failure = data?.firstFailure ?? snapshot.error;
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 3),
            ),
            _ when failure != null && data?.anyAvailable != true => (
              'failure',
              StudentErrorState(
                failure: failure is Failure ? failure : const UnknownFailure(),
                onRetry: _reload,
              ),
            ),
            _ when data != null => ('prep', _content(context, data)),
            _ => ('loading', const SkeletonList(count: 3)),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  /// "20 questions · 15 min · 1 attempt": only what the server sent.
  String _mockFacts(BuildContext context, Map<String, dynamic> role) {
    final questions = role['question_count'];
    final minutes = role['minutes'];
    final attempts = role['attempts'];
    return [
      if (questions is num)
        tr(
          context,
          '${questions.toInt()} questions',
          '${questions.toInt()} सवाल',
        ),
      if (minutes is num)
        tr(context, '${minutes.toInt()} min', '${minutes.toInt()} मिनट'),
      if (attempts is num && attempts > 0)
        tr(
          context,
          '${attempts.toInt()} attempt${attempts == 1 ? '' : 's'}',
          '${attempts.toInt()} बार',
        ),
    ].join(' · ');
  }

  /// "Last: 7 of 10 · 20 Nov": the server's last submitted attempt, left
  /// out when there is none.
  String _lastAttemptLine(BuildContext context, Map<String, dynamic> role) {
    final last = asMap(role['last_attempt']);
    if (last.isEmpty) return '';
    final score = last['score'];
    final max = last['max_score'];
    final date = _dayMonth(context, '${last['submitted_at'] ?? ''}');
    final result = score is num && max is num
        ? '${score.toInt()} ${tr(context, 'of', 'में से')} ${max.toInt()}'
        : '';
    final parts = [
      if (result.isNotEmpty) '${tr(context, 'Last:', 'पिछला:')} $result',
      if (date.isNotEmpty) date,
    ];
    return parts.join(' · ');
  }

  Widget _content(BuildContext context, _PrepData data) {
    final palette = context.palette;
    final roles = data.roles.$1;
    final packs = data.packs.$1;
    final daily = data.daily.$1;
    final packRoles = (packs?['roles'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final mockRoles = (roles?['roles'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final quizAvailable = daily?['available'] == true;
    final prompt = (daily?['questions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .firstOrNull;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _DarkHero(
          children: [
            Text(
              tr(context, 'Interview prep', 'इंटरव्यू तैयारी'),
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(color: palette.onShell),
            ),
            const SizedBox(height: RvmSpacing.xs),
            Text(
              tr(
                context,
                'Packs by job role, a quiz every day and mock quizzes with '
                    'marks. All free, for life.',
                'नौकरी के अनुसार पैक, हर दिन एक क्विज़ और अंकों वाली मॉक '
                    'क्विज़। सब मुफ़्त, जीवनभर।',
              ),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.shellMuted),
            ),
            if (quizAvailable) ...[
              const SizedBox(height: RvmSpacing.md),
              Container(
                padding: const EdgeInsets.all(RvmSpacing.md),
                decoration: BoxDecoration(
                  color: palette.shellSurface,
                  borderRadius: BorderRadius.circular(StudentRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      tr(context, 'Quiz of the day', 'आज की क्विज़'),
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: palette.onShell),
                    ),
                    if (prompt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${tr(context, 'Today: ', 'आज: ')}${prompt['prompt'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.shellMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                    StudentFadeButton(
                      onPressed: () => context.push(Routes.dailyQuiz),
                      size: StudentButtonSize.md,
                      child: Text(
                        tr(context, 'Quiz of the day', 'आज की क्विज़'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(StudentPageBody.side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (packRoles.isNotEmpty) ...[
                StudentSectionTitle(
                  tr(context, 'Interview packs', 'इंटरव्यू पैक'),
                ),
                const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                for (final role in packRoles) ...[
                  for (final pack
                      in (role['packs'] as List<dynamic>? ?? const [])
                          .whereType<Map<String, dynamic>>())
                    Padding(
                      padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                      child: ModuleCard(
                        onTap: () => _openPack(pack),
                        child: Row(
                          children: [
                            const StudentIconBox(
                              icon: Icons.description_outlined,
                            ),
                            const SizedBox(
                              width: RvmSpacing.sm + RvmSpacing.xs,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${pack['title'] ?? ''}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                  Text(
                                    '${role['name'] ?? ''}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: palette.fg2),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: tr(
                                context,
                                'Save for offline',
                                'ऑफ़लाइन सहेजें',
                              ),
                              onPressed: () => _downloadPack(pack),
                              icon: const Icon(Icons.download_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: RvmSpacing.md),
              ],
              if (mockRoles.isNotEmpty) ...[
                StudentSectionTitle(tr(context, 'Mock quizzes', 'मॉक क्विज़')),
                const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                for (final role in mockRoles)
                  Padding(
                    padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                    child: StudentCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${role['name'] ?? ''}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          if (_mockFacts(context, role).isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              _mockFacts(context, role),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: palette.fg2),
                            ),
                          ],
                          if (_lastAttemptLine(context, role).isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              _lastAttemptLine(context, role),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: palette.fg2),
                            ),
                          ],
                          const SizedBox(height: RvmSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: StudentButtonStyles.outline(
                                    context,
                                    size: StudentButtonSize.md,
                                  ),
                                  onPressed: () => context.push(
                                    Routes.mockQuiz,
                                    extra: role,
                                  ),
                                  child: Text(
                                    tr(context, 'Start', 'शुरू करें'),
                                  ),
                                ),
                              ),
                              if (asMap(role['last_attempt'])['id'] !=
                                  null) ...[
                                const SizedBox(width: RvmSpacing.sm),
                                TextButton(
                                  onPressed: () =>
                                      _openAttempt(asMap(role['last_attempt'])),
                                  child: Text(
                                    tr(context, 'See answers', 'जवाब देखें'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PrepData {
  _PrepData({required this.packs, required this.roles, required this.daily});

  final (Map<String, dynamic>?, Failure?) packs;
  final (Map<String, dynamic>?, Failure?) roles;
  final (Map<String, dynamic>?, Failure?) daily;

  bool get anyAvailable =>
      packs.$1 != null || roles.$1 != null || daily.$1 != null;

  Failure? get firstFailure => packs.$2 ?? roles.$2 ?? daily.$2;
}

/* ── Daily quiz / mock quiz launchers ────────────────────────────────── */

/// Opens the quiz of the day: reads it, then shows the quiz's own screen.
class DailyQuizLauncherScreen extends StatefulWidget {
  const DailyQuizLauncherScreen({super.key});

  @override
  State<DailyQuizLauncherScreen> createState() =>
      _DailyQuizLauncherScreenState();
}

class _DailyQuizLauncherScreenState extends State<DailyQuizLauncherScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = getIt<StudentApi>()
      .tryGetJsonResult('/v1/quizzes/daily')
      .observed();

  void _reload() => setState(
    () => _future = getIt<StudentApi>()
        .tryGetJsonResult('/v1/quizzes/daily')
        .observed(),
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Map<String, dynamic>?, Failure?)>(
      future: _future,
      builder: (context, snapshot) {
        final (data, failure) = snapshot.data ?? (null, null);
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
              title: Text(tr(context, 'Quiz of the day', 'आज की क्विज़')),
            ),
            body: const SkeletonList(count: 3),
          );
        }
        if (failure != null) {
          return Scaffold(
            appBar: AppBar(
              title: Text(tr(context, 'Quiz of the day', 'आज की क्विज़')),
            ),
            body: StudentErrorState(failure: failure, onRetry: _reload),
          );
        }
        return DailyQuizScreen(quiz: data ?? const <String, dynamic>{});
      },
    );
  }
}

/// Opens a mock quiz: the roles list, or the quiz for the role passed in.
class MockQuizLauncherScreen extends StatefulWidget {
  const MockQuizLauncherScreen({super.key, this.role});

  final Map<String, dynamic>? role;

  @override
  State<MockQuizLauncherScreen> createState() => _MockQuizLauncherScreenState();
}

class _MockQuizLauncherScreenState extends State<MockQuizLauncherScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = getIt<StudentApi>()
      .tryGetJsonResult('/v1/quizzes/mock/roles')
      .observed();

  void _reload() => setState(
    () => _future = getIt<StudentApi>()
        .tryGetJsonResult('/v1/quizzes/mock/roles')
        .observed(),
  );

  @override
  Widget build(BuildContext context) {
    final picked = widget.role;
    if (picked != null) return MockQuizScreen(role: picked);
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Mock quiz', 'मॉक क्विज़'))),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final roles = (data?['roles'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 3),
            ),
            _ when failure != null => (
              'failure',
              StudentErrorState(failure: failure, onRetry: _reload),
            ),
            _ when roles.isEmpty => (
              'empty',
              StudentEmptyState(
                icon: Icons.quiz_outlined,
                title: tr(
                  context,
                  'No mock quizzes yet.',
                  'अभी कोई मॉक क्विज़ नहीं।',
                ),
              ),
            ),
            _ => (
              'roles',
              StudentPageBody(
                children: [
                  StudentListCard(
                    children: [
                      for (final (i, role) in roles.indexed)
                        StudentListRow(
                          title: '${role['name'] ?? ''}',
                          onTap: () =>
                              context.push(Routes.mockQuiz, extra: role),
                          showDivider: i < roles.length - 1,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }
}

/* ── Referral ────────────────────────────────────────────────────────── */

/// Refer and earn (Pack 03 `student.referral`), read from
/// `/v1/me/referral`: the code and link, Copy and Share on WhatsApp, and
/// each friend's status. A friend's phone is shown masked by the server.
class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = _load().observed();

  Future<(Map<String, dynamic>?, Failure?)> _load() =>
      getIt<StudentApi>().tryGetJsonResult('/v1/me/referral');

  void _reload() => setState(() => _future = _load().observed());

  Future<void> _copy(String code, String? link) async {
    await Clipboard.setData(ClipboardData(text: link ?? code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(tr(context, 'Copied', 'कॉपी हो गया'))),
      );
  }

  Future<void> _share(String code, String? link) async {
    final text = link == null || link.isEmpty
        ? tr(
            context,
            'Join RVM with my referral code $code.',
            'मेरे रेफ़रल कोड $code से RVM से जुड़ें।',
          )
        : tr(
            context,
            'Join RVM with my referral code $code: $link',
            'मेरे रेफ़रल कोड $code से RVM से जुड़ें: $link',
          );
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: tr(context, 'RVM referral', 'RVM रेफ़रल'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Refer and earn', 'रेफ़र करें और कमाएँ')),
      ),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 3),
            ),
            _ when failure != null => (
              'failure',
              StudentErrorState(failure: failure, onRetry: _reload),
            ),
            _ when data == null || '${data['code'] ?? ''}'.isEmpty => (
              'empty',
              StudentEmptyState(
                icon: Icons.card_giftcard_rounded,
                title: tr(
                  context,
                  'Your code comes once your admission is linked.',
                  'एडमिशन जुड़ने पर आपका कोड मिलेगा।',
                ),
                action: OutlinedButton(
                  style: StudentButtonStyles.outline(
                    context,
                    size: StudentButtonSize.md,
                    expand: false,
                  ),
                  onPressed: _reload,
                  child: Text(tr(context, 'Try again', 'फिर कोशिश करें')),
                ),
              ),
            ),
            _ => ('referral', _content(context, data)),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> data) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final code = '${data['code'] ?? ''}';
    final link = (data['link'] as String?) ?? '';
    final reward = data['reward_paise'];
    final discount = data['friend_discount_paise'];
    final items = (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final phones = [
      for (final item in items) '${item['friend_phone_masked'] ?? ''}',
    ];
    final lines = [for (final item in items) _friendLine(context, item)];
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _DarkHero(
          children: [
            Text(
              tr(context, 'Your code', 'आपका कोड'),
              style: text.bodySmall?.copyWith(color: palette.shellMuted),
            ),
            const SizedBox(height: 2),
            HeadlineText(
              code,
              style: text.headlineMedium?.copyWith(color: palette.onShell),
            ),
            if (reward is num) ...[
              const SizedBox(height: RvmSpacing.xs),
              Text(
                tr(
                  context,
                  'You earn ${MoneyText.fromPaise(reward.toInt())} once your friend’s full '
                      'fee is received.',
                  'दोस्त की पूरी फीस मिलने पर आप ${MoneyText.fromPaise(reward.toInt())} कमाते हैं।',
                ),
                style: text.bodySmall?.copyWith(color: palette.shellMuted),
              ),
            ],
            if (discount is num) ...[
              const SizedBox(height: 2),
              Text(
                tr(
                  context,
                  'Your friend gets ${MoneyText.fromPaise(discount.toInt())} off.',
                  'आपके दोस्त को ${MoneyText.fromPaise(discount.toInt())} की छूट मिलती है।',
                ),
                style: text.bodySmall?.copyWith(color: palette.shellMuted),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(StudentPageBody.side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: StudentButtonStyles.outline(
                        context,
                        size: StudentButtonSize.md,
                      ),
                      onPressed: () => _copy(code, link),
                      icon: const Icon(Icons.copy_rounded),
                      label: Text(tr(context, 'Copy', 'कॉपी')),
                    ),
                  ),
                  const SizedBox(width: RvmSpacing.sm),
                  Expanded(
                    child: FilledButton.icon(
                      style: StudentButtonStyles.dark(
                        context,
                        size: StudentButtonSize.md,
                      ),
                      onPressed: () => _share(code, link),
                      icon: const Icon(Icons.chat_rounded),
                      label: Text(
                        tr(
                          context,
                          'Share on WhatsApp',
                          'WhatsApp पर साझा करें',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: StudentPageBody.gap),
              StudentSectionTitle(tr(context, 'Friends', 'दोस्त')),
              const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
              if (items.isEmpty)
                StudentSectionEmpty(
                  icon: Icons.group_outlined,
                  message: tr(
                    context,
                    'No friend has used your code yet.',
                    'अभी किसी दोस्त ने आपका कोड नहीं इस्तेमाल किया।',
                  ),
                )
              else
                StudentListCard(
                  children: [
                    for (final (i, item) in items.indexed)
                      StudentListRow(
                        title: phones[i],
                        lines: [lines[i]],
                        pill: StudentStatusPill('${item['status'] ?? ''}'),
                        showDivider: i < items.length - 1,
                        fitTitlesWith: phones,
                        fitLinesWith: lines,
                      ),
                  ],
                ),
              const SizedBox(height: StudentPageBody.gap),
              ModuleCard(
                onTap: () => context.push(Routes.placement),
                child: Row(
                  children: [
                    const StudentIconBox(
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                    const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
                    Expanded(
                      child: Text(
                        tr(
                          context,
                          'UPI for cash rewards',
                          'कैश इनाम के लिए UPI',
                        ),
                        style: text.titleSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _friendLine(BuildContext context, Map<String, dynamic> item) {
    final applied = DateTime.tryParse('${item['applied_at'] ?? ''}');
    final reward = asMap(item['reward']);
    final amount = reward['amount_paise'];
    final parts = <String>[
      if (applied != null) _dayMonth(context, '${item['applied_at']}'),
      if (amount is num)
        tr(
          context,
          '${MoneyText.fromPaise(amount.toInt())} to you',
          'आपको ${MoneyText.fromPaise(amount.toInt())}',
        ),
    ];
    return parts.join(' · ');
  }
}
