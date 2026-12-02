import 'package:core_bloc/core_bloc.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/photo_block.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';
import '../home/home_parts.dart' show orThrow;
import 'visitor_actions.dart';

/// Pack 03 `student.free_lessons` as its own screen: sample lectures on
/// AutoCAD, SolidWorks, CNC and more, free and unlimited. [topic] is the
/// lesson's family (the server sends it), shown as the pack's filter chips.
/// A lesson plays where it sits through the normal player and is recorded
/// as a visitor event; none of them carry the one-view rule.
class FreeLessonsScreen extends StatefulWidget {
  const FreeLessonsScreen({super.key});

  @override
  State<FreeLessonsScreen> createState() => _FreeLessonsScreenState();
}

class _FreeLessonsScreenState extends State<FreeLessonsScreen> {
  String _topic = '';
  bool _booking = false;

  Future<void> _bookDemo() async {
    if (_booking) return;
    setState(() => _booking = true);
    try {
      final (branches, failure) =
          await getIt<StudentApi>().publicBranchesResult();
      if (!mounted) return;
      if (failure != null || branches == null || branches.isEmpty) {
        if (failure != null) showFailureSnackBar(context, failure);
        return;
      }
      await bookVisit(context, branches);
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = getIt<StudentApi>();
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Free lessons', 'मुफ़्त लेक्चर'))),
      body: BlocProvider(
        create: (_) => LoadBloc<List<FreeLecture>>(
          () => orThrow(api.freeLecturesResult()),
          isEmpty: (lectures) => lectures.isEmpty,
        )..add(const LoadRequested()),
        child: _FreeLessonsView(
          topic: _topic,
          onTopic: (topic) => setState(() => _topic = topic),
          onBook: _booking ? null : _bookDemo,
          booking: _booking,
        ),
      ),
    );
  }
}

class _FreeLessonsView extends StatelessWidget {
  const _FreeLessonsView({
    required this.topic,
    required this.onTopic,
    required this.onBook,
    required this.booking,
  });

  final String topic;
  final ValueChanged<String> onTopic;
  final VoidCallback? onBook;
  final bool booking;

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<LoadBloc<List<FreeLecture>>>();
    final state = bloc.state;
    final lectures = state.data;
    if (lectures == null || state.status == LoadStatus.empty) {
      switch (state.status) {
        case LoadStatus.failure:
          return StudentErrorState(
            failure: state.failure!,
            onRetry: () => bloc.add(const LoadRefreshed()),
          );
        case LoadStatus.empty:
          return StudentEmptyState(
            icon: Icons.play_circle_outline_rounded,
            title: tr(context, 'Free lessons', 'मुफ़्त लेक्चर'),
            message: tr(
              context,
              'No free lessons yet. Check back soon.',
              'अभी कोई मुफ़्त लेक्चर नहीं। जल्द देखें।',
            ),
          );
        case LoadStatus.initial:
        case LoadStatus.loading:
        case LoadStatus.success:
          return const SkeletonList(count: 3);
      }
    }

    final topics = <String>[];
    for (final lecture in lectures) {
      final value = lecture.topic.trim();
      if (value.isNotEmpty && !topics.contains(value)) topics.add(value);
    }
    final shown = topic.isEmpty
        ? lectures
        : lectures.where((l) => l.topic.trim() == topic).toList();

    return StudentPageBody(
      children: [
        if (topics.isNotEmpty)
          Wrap(
            spacing: RvmSpacing.sm,
            runSpacing: RvmSpacing.xs,
            children: [
              ChoiceChip(
                selected: topic.isEmpty,
                onSelected: (_) => onTopic(''),
                label: Text(tr(context, 'All', 'सभी')),
              ),
              for (final value in topics)
                ChoiceChip(
                  selected: topic == value,
                  onSelected: (_) => onTopic(value),
                  label: Text(value),
                ),
            ],
          ),
        if (shown.isEmpty)
          StudentSectionEmpty(
            icon: Icons.play_circle_outline_rounded,
            message: tr(
              context,
              'No free lessons in this family yet.',
              'इस श्रेणी में अभी कोई मुफ़्त लेक्चर नहीं।',
            ),
          )
        else
          _Lessons(lectures: shown, onWatched: () => bloc.add(const LoadRefreshed())),
        StudentFadeButton(
          onPressed: onBook,
          busy: booking,
          icon: Icons.event_available_rounded,
          child: Text(tr(context, 'Book a free demo class', 'मुफ़्त डेमो क्लास बुक करें')),
        ),
      ],
    );
  }
}

class _Lessons extends StatelessWidget {
  const _Lessons({required this.lectures, required this.onWatched});

  final List<FreeLecture> lectures;
  final VoidCallback onWatched;

  @override
  Widget build(BuildContext context) {
    final first = lectures.first;
    final rest = lectures.skip(1).toList();
    Future<void> open(FreeLecture lecture) async {
      if (await openFreeLecture(lecture)) onWatched();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentVideoCard(
          title: first.title,
          caption: _caption(context, first),
          onTap: () => open(first),
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          StudentCard(
            padding: const EdgeInsets.all(RvmSpacing.sm),
            child: Column(
              children: [
                for (final (i, lecture) in rest.indexed)
                  StudentModuleTile(
                    icon: Icons.play_circle_outline_rounded,
                    title: lecture.title,
                    detail: _caption(context, lecture),
                    onTap: () => open(lecture),
                    showDivider: i < rest.length - 1,
                    fitTitlesWith: [for (final l in rest) l.title],
                    fitDetailsWith: [
                      for (final l in rest) ?_caption(context, l),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String? _caption(BuildContext context, FreeLecture lecture) {
    final minutes = lecture.durationMinutes;
    final parts = [
      if (lecture.topic.trim().isNotEmpty) lecture.topic.trim(),
      if (minutes != null) '$minutes ${tr(context, 'min', 'मिनट')}',
      if (lecture.watched) tr(context, 'Watched', 'देखा'),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
