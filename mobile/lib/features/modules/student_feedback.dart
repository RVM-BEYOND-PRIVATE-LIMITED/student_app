import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import 'attendance_parts.dart';

/// `GET`/`PUT /v1/me/feedback` (contract 0.47.0, KP 4 Dec 2026).
const studentFeedbackPath = '/v1/me/feedback';

/// The most characters a comment may have (the contract's limit).
const studentFeedbackCommentMax = 500;

/// Whether a failed read means feedback is switched off for this student
/// (the card and the screen then stay away).
bool feedbackIsOff(Failure? failure) =>
    failure?.code == 'MODULE_OFF' || failure?.code == 'NOT_READY';

/// The app's words for a refused save (409 NOT_YOUR_BATCH, NO_FACULTY,
/// NOT_LINKED; 503 MODULE_OFF), or the general line for anything else.
String feedbackRefusal(BuildContext context, Failure failure) =>
    switch (failure.code) {
      'NOT_YOUR_BATCH' => tr(
        context,
        'This batch is no longer one of yours. Pull down to see your batches '
            'now.',
        'यह बैच अब आपका नहीं है। अपने अभी के बैच देखने के लिए नीचे खींचें।',
      ),
      'NO_FACULTY' => tr(
        context,
        'This batch has no faculty member set yet. Try again later.',
        'इस बैच के लिए अभी फ़ैकल्टी तय नहीं है। बाद में कोशिश करें।',
      ),
      'NOT_LINKED' => tr(
        context,
        'Link your account to your admission first.',
        'पहले अपना खाता अपने एडमिशन से जोड़ें।',
      ),
      'MODULE_OFF' || 'NOT_READY' => tr(
        context,
        'Feedback is not open yet.',
        'राय देना अभी खुला नहीं है।',
      ),
      _ => failureLine(failure, context.l10n),
    };

/// "December" for a period `2026-12`, or the period as sent.
String periodMonth(BuildContext context, String period) {
  final month = int.tryParse(period.length >= 7 ? period.substring(5, 7) : '');
  if (month == null || month < 1 || month > 12) return period;
  return AttendanceMonths.monthOnly(context, month);
}

/// What a target is, in the app's words: "Faculty · Ravi Kumar", "Course ·
/// AutoCAD", "Centre · Faridabad", "The app".
String targetTitle(BuildContext context, Map<String, dynamic> target) {
  final topic = '${target['topic'] ?? ''}';
  String named(String label, Object? name) {
    final value = '${name ?? ''}'.trim();
    return value.isEmpty ? label : '$label · $value';
  }

  final courses = target['courses'] is List
      ? (target['courses'] as List).map((c) => '$c').join(', ')
      : null;
  return switch (topic) {
    'faculty' => named(
      tr(context, 'Faculty', 'फ़ैकल्टी'),
      target['faculty_name'],
    ),
    'course' => named(tr(context, 'Course', 'कोर्स'), courses),
    'centre' => named(tr(context, 'Centre', 'सेंटर'), target['branch_name']),
    _ => tr(context, 'The app', 'ऐप'),
  };
}

/// Rate your classes: once a calendar month, each current batch's faculty
/// and course, the centre and the app, 1 to 5 stars and a comment of at
/// most 500 characters; saving again in the month changes it. RVM's reply
/// shows under each, and the earlier months below. Only RVM sees it.
class StudentFeedbackScreen extends StatefulWidget {
  const StudentFeedbackScreen({super.key});

  @override
  State<StudentFeedbackScreen> createState() => _StudentFeedbackScreenState();
}

class _StudentFeedbackScreenState extends State<StudentFeedbackScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = _read();

  /// The latest answer from a save, shown in place of the first read.
  Map<String, dynamic>? _saved;

  Future<(Map<String, dynamic>?, Failure?)> _read() =>
      getIt<StudentApi>().tryGetJsonResult(studentFeedbackPath).observed();

  void _reload() => setState(() {
    _saved = null;
    _future = _read();
  });

  /// Saves one target; true when the server took it.
  Future<bool> _save(Map<String, dynamic> body) async {
    final (data, failure) = await getIt<StudentApi>().tryPutJson(
      studentFeedbackPath,
      body,
    );
    if (!mounted) return false;
    if (failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(feedbackRefusal(context, failure))),
      );
      return false;
    }
    final period = '${data?['period'] ?? ''}';
    setState(() => _saved = data);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(
            context,
            'Thank you. Saved for ${periodMonth(context, period)}.',
            'धन्यवाद। ${periodMonth(context, period)} के लिए सेव हुई।',
          ),
        ),
      ),
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Rate your classes', 'अपनी कक्षाओं को आँकें')),
      ),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 4),
            ),
            _ when feedbackIsOff(failure) => (
              'off',
              StudentEmptyState(
                icon: Icons.lock_clock_rounded,
                title: tr(
                  context,
                  'Feedback is not open yet',
                  'राय देना अभी खुला नहीं है',
                ),
                message: tr(
                  context,
                  'Your centre will open it.',
                  'आपका सेंटर इसे खोलेगा।',
                ),
              ),
            ),
            _ when failure?.code == 'NOT_LINKED' => (
              'not-linked',
              StudentEmptyState(
                icon: Icons.link_off_rounded,
                title: context.l10n.errorNotLinkedTitle,
                message: context.l10n.errorNotLinkedBody,
              ),
            ),
            _ when failure != null => (
              'failure',
              StudentErrorState(failure: failure, onRetry: _reload),
            ),
            _ => (
              'feedback',
              _content(_saved ?? data ?? const <String, dynamic>{}),
            ),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(Map<String, dynamic> json) {
    final period = '${json['period'] ?? ''}';
    final targets = (json['targets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final earlier = (json['earlier'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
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
          StudentParagraph(
            tr(
              context,
              'Once a month, tell RVM how ${periodMonth(context, period)} is '
                  'going. You can change it until the month ends. Only RVM '
                  'sees it, and RVM may reply here.',
              'महीने में एक बार RVM को बताएँ कि ${periodMonth(context, period)} '
                  'कैसा जा रहा है। महीना खत्म होने तक बदल सकते हैं। इसे केवल RVM '
                  'देखता है, और जवाब यहीं आता है।',
            ),
          ),
          for (final target in targets)
            FeedbackTargetCard(
              key: ValueKey(
                'feedback-${target['topic']}-${target['batch_id'] ?? ''}',
              ),
              target: target,
              period: period,
              onSave: _save,
            ),
          if (earlier.isNotEmpty) ...[
            StudentSectionTitle(tr(context, 'Earlier months', 'पिछले महीने')),
            for (final item in earlier) _EarlierCard(item: item),
          ],
        ],
      ),
    );
  }
}

/// One thing to rate: its name (and the batch under it), the stars, the
/// comment and Save; once given this month, what I gave with Change, and
/// RVM's reply.
class FeedbackTargetCard extends StatefulWidget {
  const FeedbackTargetCard({
    super.key,
    required this.target,
    required this.period,
    required this.onSave,
  });

  final Map<String, dynamic> target;
  final String period;
  final Future<bool> Function(Map<String, dynamic> body) onSave;

  @override
  State<FeedbackTargetCard> createState() => _FeedbackTargetCardState();
}

class _FeedbackTargetCardState extends State<FeedbackTargetCard> {
  final _comment = TextEditingController();
  int _rating = 0;
  bool _editing = false;
  bool _saving = false;

  Map<String, dynamic>? get _mine {
    final mine = widget.target['mine'];
    return mine is Map<String, dynamic> ? mine : null;
  }

  @override
  void initState() {
    super.initState();
    _fill();
    _editing = _mine == null;
  }

  @override
  void didUpdateWidget(FeedbackTargetCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target['mine'] != widget.target['mine'] && !_saving) {
      _fill();
      _editing = _mine == null;
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _fill() {
    final mine = _mine;
    _rating = (mine?['rating'] as num?)?.toInt() ?? 0;
    _comment.text = '${mine?['comment'] ?? ''}';
  }

  Future<void> _save() async {
    if (_rating < 1 || _saving) return;
    setState(() => _saving = true);
    final comment = _comment.text.trim();
    final topic = '${widget.target['topic']}';
    final ok = await widget.onSave({
      'topic': topic,
      if (topic == 'faculty' || topic == 'course')
        'batch_id': widget.target['batch_id'],
      'rating': _rating,
      if (comment.isNotEmpty) 'comment': comment,
    });
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) _editing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final target = widget.target;
    final batch = '${target['batch_name'] ?? ''}'.trim();
    final mine = _mine;
    final reply = '${mine?['reply'] ?? ''}'.trim();
    return StudentCard(
      child: StudentStack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WholeWordsText(
                targetTitle(context, target),
                style: text.titleSmall?.copyWith(color: palette.fg1),
              ),
              if (batch.isNotEmpty) ...[
                const SizedBox(height: 2),
                WholeWordsText(
                  batch,
                  style: text.bodySmall?.copyWith(color: palette.fg2),
                ),
              ],
            ],
          ),
          if (_editing || mine == null)
            ..._form(context)
          else
            ..._given(context, mine),
          if (reply.isNotEmpty) FeedbackReply(reply: reply),
        ],
      ),
    );
  }

  List<Widget> _form(BuildContext context) => [
    FeedbackStarPicker(
      rating: _rating,
      enabled: !_saving,
      onChanged: (value) => setState(() => _rating = value),
    ),
    if (_rating > 0)
      StudentField(
        label: tr(context, 'Comment (optional)', 'टिप्पणी (वैकल्पिक)'),
        child: TextField(
          controller: _comment,
          enabled: !_saving,
          minLines: 2,
          maxLines: 5,
          maxLength: studentFeedbackCommentMax,
          textInputAction: TextInputAction.newline,
        ),
      ),
    Wrap(
      spacing: RvmSpacing.sm,
      runSpacing: RvmSpacing.sm,
      alignment: WrapAlignment.end,
      children: [
        if (_mine != null)
          TextButton(
            onPressed: _saving
                ? null
                : () => setState(() {
                    _fill();
                    _editing = false;
                  }),
            child: Text(tr(context, 'Cancel', 'रद्द')),
          ),
        FilledButton(
          onPressed: _rating < 1 || _saving ? null : _save,
          style: StudentButtonStyles.dark(
            context,
            size: StudentButtonSize.md,
            expand: false,
          ),
          child: Text(
            _saving
                ? tr(context, 'Saving…', 'सेव हो रहा है…')
                : tr(context, 'Save', 'सेव करें'),
          ),
        ),
      ],
    ),
  ];

  List<Widget> _given(BuildContext context, Map<String, dynamic> mine) {
    final text = Theme.of(context).textTheme;
    final comment = '${mine['comment'] ?? ''}'.trim();
    return [
      FeedbackStars(rating: (mine['rating'] as num?)?.toInt() ?? 0),
      if (comment.isNotEmpty) WholeWordsText(comment, style: text.bodyMedium),
      Row(
        children: [
          Expanded(
            child: WholeWordsText(
              tr(
                context,
                'Saved for ${periodMonth(context, widget.period)}',
                '${periodMonth(context, widget.period)} के लिए सेव',
              ),
              style: text.labelSmall?.copyWith(color: context.palette.fg2),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _editing = true),
            child: Text(tr(context, 'Change', 'बदलें')),
          ),
        ],
      ),
    ];
  }
}

/// Five star buttons, each read out with its number ("3 stars").
class FeedbackStarPicker extends StatelessWidget {
  const FeedbackStarPicker({
    super.key,
    required this.rating,
    required this.enabled,
    required this.onChanged,
  });

  final int rating;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Wrap(
      children: [
        for (var n = 1; n <= 5; n++)
          IconButton(
            tooltip: n == 1
                ? tr(context, '1 star', '1 स्टार')
                : tr(context, '$n stars', '$n स्टार'),
            isSelected: n <= rating,
            onPressed: enabled ? () => onChanged(n) : null,
            icon: Icon(
              n <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              color: n <= rating ? palette.accent : palette.fg3,
              size: 30,
            ),
          ),
      ],
    );
  }
}

/// The stars given, read out once as "4 of 5 stars".
class FeedbackStars extends StatelessWidget {
  const FeedbackStars({super.key, required this.rating, this.size = 22});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: tr(context, '$rating of 5 stars', '5 में से $rating स्टार'),
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var n = 1; n <= 5; n++)
            Icon(
              n <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              color: n <= rating ? context.palette.accent : context.palette.fg3,
              size: size,
            ),
        ],
      ),
    ),
  );
}

/// RVM's reply, on the orange tint.
class FeedbackReply extends StatelessWidget {
  const FeedbackReply({super.key, required this.reply});

  final String reply;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(RvmSpacing.sm + RvmSpacing.xs),
      decoration: BoxDecoration(
        color: palette.accentTint,
        borderRadius: BorderRadius.circular(StudentRadii.md),
        border: Border.all(color: palette.accentSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WholeWordsText(
            tr(context, 'Reply from RVM', 'RVM का जवाब'),
            style: text.labelSmall?.copyWith(
              color: palette.fg2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: RvmSpacing.xs),
          WholeWordsText(reply, style: text.bodyMedium),
        ],
      ),
    );
  }
}

/// One earlier month's feedback: what it was about, the stars, the comment
/// and RVM's reply.
class _EarlierCard extends StatelessWidget {
  const _EarlierCard({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final period = '${item['period'] ?? ''}';
    final year = period.length >= 4 ? period.substring(0, 4) : '';
    final comment = '${item['comment'] ?? ''}'.trim();
    final reply = '${item['reply'] ?? ''}'.trim();
    final batch = '${item['batch_name'] ?? ''}'.trim();
    return StudentCard(
      child: StudentStack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WholeWordsText(
                targetTitle(context, item),
                style: text.titleSmall?.copyWith(color: palette.fg1),
              ),
              const SizedBox(height: 2),
              WholeWordsText(
                [
                  '${periodMonth(context, period)} $year'.trim(),
                  if (batch.isNotEmpty) batch,
                ].join(' · '),
                style: text.bodySmall?.copyWith(color: palette.fg2),
              ),
            ],
          ),
          FeedbackStars(rating: (item['rating'] as num?)?.toInt() ?? 0),
          if (comment.isNotEmpty) WholeWordsText(comment, style: text.bodyMedium),
          if (reply.isNotEmpty) FeedbackReply(reply: reply),
        ],
      ),
    );
  }
}

/// Home's "Rate your classes" card, while feedback is open: how many of
/// this month's are given, a line when RVM replied, and the button that
/// opens the screen.
class HomeFeedbackCard extends StatelessWidget {
  const HomeFeedbackCard({super.key, required this.feedback, this.onClosed});

  /// `GET /v1/me/feedback`'s answer.
  final Map<String, dynamic> feedback;

  /// Called when the screen it opened is closed (Home reads again).
  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final targets = (feedback['targets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (targets.isEmpty) return const SizedBox.shrink();
    final given = targets.where((t) => t['mine'] is Map).length;
    final replied = targets.any(
      (t) => '${asMap(t['mine'])['reply'] ?? ''}'.trim().isNotEmpty,
    );
    final month = periodMonth(context, '${feedback['period'] ?? ''}');
    final line = given == targets.length
        ? tr(
            context,
            'Thank you. All given for $month.',
            'धन्यवाद। $month के लिए सब दे दिया।',
          )
        : tr(
            context,
            '$given of ${targets.length} given for $month. Tell RVM how your '
                'faculty, course, centre and app are doing.',
            '$month के लिए ${targets.length} में से $given दिए। RVM को बताएँ कि '
                'फ़ैकल्टी, कोर्स, सेंटर और ऐप कैसे हैं।',
          );
    return StudentCard(
      key: const ValueKey('home-feedback-card'),
      child: StudentStack(
        children: [
          Row(
            children: [
              Icon(
                Icons.star_outline_rounded,
                size: StudentSizes.iconMd,
                color: palette.fg1,
              ),
              const SizedBox(width: RvmSpacing.xs),
              Expanded(
                child: WholeWordsText(
                  tr(context, 'Rate your classes', 'अपनी कक्षाओं को आँकें'),
                  style: text.titleSmall,
                ),
              ),
            ],
          ),
          WholeWordsText(
            line,
            style: text.bodySmall?.copyWith(color: palette.fg2),
          ),
          if (replied)
            StudentNote(
              tr(context, 'RVM replied to you.', 'RVM ने आपको जवाब दिया।'),
              tone: StudentNoteTone.good,
            ),
          OutlinedButton(
            style: StudentButtonStyles.outline(
              context,
              size: StudentButtonSize.md,
            ),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const StudentFeedbackScreen(),
                ),
              );
              onClosed?.call();
            },
            child: Text(
              given == targets.length
                  ? tr(context, 'See or change', 'देखें या बदलें')
                  : tr(context, 'Rate now', 'अभी आँकें'),
            ),
          ),
        ],
      ),
    );
  }
}
