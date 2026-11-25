import 'dart:math' as math;

import 'package:core_bloc/core_bloc.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/photo_block.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_reveal.dart';
import '../visitor/visitor_actions.dart';
import '../visitor/visitor_quiz_screen.dart';
import 'home_copy.dart';
import 'home_parts.dart';

/// The visitor's Home (student_app #103), the parts that have a backend
/// today: the summary block with the two doors, the free lessons (N02) and
/// "Before you join" with the course quiz (N03) and a visit (N04). Each
/// part loads on its own, with a skeleton, an error with Try again and an
/// empty state; a part the server has switched off (the `student_visitor`
/// module) hides.
///
/// Not built here, because the server has nothing to fill them yet:
/// * N01 story circles and N06 placement stories need the public videos
///   (Scheduler_Backend#697);
/// * N05 "Next batches" stays hidden until the public batches with their
///   badges are published (Scheduler_Backend#695);
/// * the design's closing note card, at the foot of the visitor's Home,
///   carries a new claim that waits for sign-off (student_app#102; plan
///   question Q-S10).

/// The summary block for a visitor: "Where are you today?", the line under
/// it and the two doors, "I have already paid" as the light pill (C10) and
/// "I want to join" as the fade (C11), the screen's one fade.
class VisitorHero extends StatelessWidget {
  const VisitorHero({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return HomeHero(
      key: HomeLayout.heroKey,
      children: [
        // N01 (story circles per centre) goes here once the public videos
        // exist (Scheduler_Backend#697).
        Semantics(
          header: true,
          child: HeadlineText(
            l10n.doorsTitle,
            style: text.headlineMedium?.copyWith(color: palette.onShell),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.doorsIntro,
          style: text.bodySmall?.copyWith(color: palette.shellMuted),
        ),
        const HomeSection(child: _Doors()),
      ],
    );
  }
}

/// The two doors, side by side as drawn when both labels fit on one line
/// at equal widths; otherwise one under the other, full width. Each keeps
/// today's line about where it leads, read out after its label.
class _Doors extends StatelessWidget {
  const _Doors();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final paid = FilledButton(
      style: StudentButtonStyles.darkOnShell(
        context,
        size: StudentButtonSize.md,
      ),
      onPressed: () => context.push(Routes.alreadyPaid),
      child: Semantics(
        hint: l10n.doorPaidBody,
        child: Text(l10n.doorPaidTitle),
      ),
    );
    final join = StudentFadeButton(
      size: StudentButtonSize.md,
      onPressed: () => context.push(Routes.joinHolding),
      child: Semantics(
        hint: l10n.doorJoinBody,
        child: Text(l10n.doorJoinTitle),
      ),
    );
    const gap = RvmSpacing.sm;
    return LayoutBuilder(
      builder: (context, constraints) {
        final label = StudentButtonSize.md.labelStyle(
          Theme.of(context).textTheme,
        );
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        double needs(String text) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: label),
            textScaler: scaler,
            textDirection: direction,
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width + 2 * StudentButtonSize.md.sidePadding + 2;
        }

        final widest = math.max(
          needs(l10n.doorPaidTitle),
          needs(l10n.doorJoinTitle),
        );
        if (2 * widest + gap <= constraints.maxWidth) {
          return Row(
            children: [
              Expanded(child: paid),
              const SizedBox(width: gap),
              Expanded(child: join),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            paid,
            const SizedBox(height: gap),
            join,
          ],
        );
      },
    );
  }
}

/// N02: the free lessons from `GET /v1/visitor/lectures`, restyled. The
/// first is the video card; the rest are rows under it. A lesson opens
/// where it plays and is marked watched, as on the Visits screen.
class FreeLessonsSection extends StatelessWidget {
  const FreeLessonsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final api = getIt<StudentApi>();
    return BlocProvider(
      create: (_) => LoadBloc<List<FreeLecture>>(
        () => orThrow(api.freeLecturesResult()),
        isEmpty: (lectures) => lectures.isEmpty,
      )..add(const LoadRequested()),
      child: const _FreeLessons(),
    );
  }
}

class _FreeLessons extends StatelessWidget {
  const _FreeLessons();

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<LoadBloc<List<FreeLecture>>>();
    final state = bloc.state;
    final lectures = state.data;
    if (lectures == null && isSwitchedOff(state.failure)) {
      return const SizedBox.shrink();
    }
    final Widget body;
    final Object key;
    if (lectures == null || state.status == LoadStatus.empty) {
      switch (state.status) {
        case LoadStatus.failure:
          key = 'error';
          body = StudentSectionError(
            failure: state.failure!,
            onRetry: () => bloc.add(const LoadRefreshed()),
          );
        case LoadStatus.empty:
          key = 'empty';
          body = StudentSectionEmpty(
            icon: Icons.play_circle_outline_rounded,
            message: HomeCopy.noFreeLessons(context),
          );
        case LoadStatus.initial:
        case LoadStatus.loading:
        case LoadStatus.success:
          key = 'loading';
          body = const _VideoSkeleton();
      }
    } else {
      key = 'data';
      body = _Lessons(
        lectures: lectures,
        onWatched: () => bloc.add(const LoadRefreshed()),
      );
    }
    return HomeSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeSectionTitle(
            title: HomeCopy.freeLessons(context),
            caption: HomeCopy.noPaymentNeeded(context),
          ),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          StudentReveal(stateKey: key, child: body),
        ],
      ),
    );
  }
}

class _Lessons extends StatelessWidget {
  const _Lessons({required this.lectures, required this.onWatched});

  final List<FreeLecture> lectures;

  /// Called after a lesson opened, to show it as watched.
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
                    // At large text every row takes one size.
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

  /// "[topic] · [n] min · Watched", from what the server sends.
  static String? _caption(BuildContext context, FreeLecture lecture) {
    final minutes = lecture.durationMinutes;
    final parts = [
      if (lecture.topic.trim().isNotEmpty) lecture.topic.trim(),
      if (minutes != null) HomeCopy.minutes(context, minutes),
      if (lecture.watched) HomeCopy.watched(context),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// The video card's loading look: the block and two lines, in grey.
class _VideoSkeleton extends StatelessWidget {
  const _VideoSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(
                height: (constraints.maxWidth / 2).clamp(140.0, 280.0),
                radius: StudentRadii.card,
              ),
              const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
              const FractionallySizedBox(
                widthFactor: 0.6,
                child: ShimmerBox(height: 16),
              ),
              const SizedBox(height: RvmSpacing.sm),
              const FractionallySizedBox(
                widthFactor: 0.4,
                child: ShimmerBox(height: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What "Before you join" shows: the course quizzes and the centres a
/// visit can be booked at.
class _JoinHelp {
  const _JoinHelp({required this.quizzes, required this.branches});

  final List<VisitorQuiz> quizzes;
  final List<Branch> branches;
}

/// "Before you join": N03, the course quiz from `GET /v1/visitor/quizzes`
/// (each course-suggestion quiz under its own title), and N04, "Visit a
/// centre", which books a demo class, a centre visit or a counsellor call
/// at one of the centres from `GET /v1/public/branches`.
///
/// N05 "Next batches" is not here: it stays hidden until the public
/// batches with their badges are published (Scheduler_Backend#695).
class BeforeYouJoinSection extends StatelessWidget {
  const BeforeYouJoinSection({super.key});

  @override
  Widget build(BuildContext context) {
    final api = getIt<StudentApi>();
    return BlocProvider(
      create: (_) => LoadBloc<_JoinHelp>(
        () => _readJoinHelp(api),
        isEmpty: (help) => help.quizzes.isEmpty && help.branches.isEmpty,
      )..add(const LoadRequested()),
      child: const _BeforeYouJoin(),
    );
  }
}

/// Reads the quizzes and the centres together; neither read throws. The
/// quizzes' refusal comes first: MODULE_OFF there means the visitor module
/// is off, and the part hides.
Future<_JoinHelp> _readJoinHelp(StudentApi api) async {
  final (quizRead, branchRead) = await (
    api.visitorQuizzesResult(),
    api.publicBranchesResult(),
  ).wait;
  final quizzes = await orThrow(Future.value(quizRead));
  final branches = await orThrow(Future.value(branchRead));
  return _JoinHelp(
    quizzes: [
      for (final quiz in quizzes)
        if (quiz.suggestsCourse) quiz,
    ],
    branches: branches,
  );
}

class _BeforeYouJoin extends StatelessWidget {
  const _BeforeYouJoin();

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<LoadBloc<_JoinHelp>>();
    final state = bloc.state;
    final help = state.data;
    if (help == null && isSwitchedOff(state.failure)) {
      return const SizedBox.shrink();
    }
    final Widget body;
    final Object key;
    if (help == null || state.status == LoadStatus.empty) {
      switch (state.status) {
        case LoadStatus.failure:
          key = 'error';
          body = StudentSectionError(
            failure: state.failure!,
            onRetry: () => bloc.add(const LoadRefreshed()),
          );
        case LoadStatus.empty:
          key = 'empty';
          body = StudentSectionEmpty(
            icon: Icons.event_available_outlined,
            message: HomeCopy.nothingToTryYet(context),
          );
        case LoadStatus.initial:
        case LoadStatus.loading:
        case LoadStatus.success:
          key = 'loading';
          body = const _RowsSkeleton();
      }
    } else {
      key = 'data';
      body = _JoinRows(help: help);
    }
    return HomeSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeSectionTitle(title: HomeCopy.beforeYouJoin(context)),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          StudentReveal(stateKey: key, child: body),
        ],
      ),
    );
  }
}

class _JoinRows extends StatelessWidget {
  const _JoinRows({required this.help});

  final _JoinHelp help;

  @override
  Widget build(BuildContext context) {
    String quizLine(VisitorQuiz quiz) =>
        (quiz.description?.trim().isNotEmpty ?? false)
        ? quiz.description!.trim()
        : HomeCopy.questions(context, quiz.questions);
    // At large text every row takes one size.
    final titles = [
      for (final quiz in help.quizzes) quiz.title,
      if (help.branches.isNotEmpty) HomeCopy.visitACentre(context),
    ];
    final lines = [
      for (final quiz in help.quizzes) quizLine(quiz),
      if (help.branches.isNotEmpty) HomeCopy.demoOrCall(context),
    ];
    final rows = <Widget Function(bool last)>[
      for (final quiz in help.quizzes)
        (last) => StudentModuleTile(
          icon: Icons.quiz_outlined,
          title: quiz.title,
          detail: quizLine(quiz),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => VisitorQuizScreen(id: quiz.id, title: quiz.title),
            ),
          ),
          showDivider: !last,
          fitTitlesWith: titles,
          fitDetailsWith: lines,
        ),
      if (help.branches.isNotEmpty)
        (last) => StudentModuleTile(
          icon: Icons.storefront_outlined,
          title: HomeCopy.visitACentre(context),
          detail: HomeCopy.demoOrCall(context),
          fitTitlesWith: titles,
          fitDetailsWith: lines,
          onTap: () async {
            final booked = await bookVisit(context, help.branches);
            if (!booked || !context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(HomeCopy.visitBooked(context))),
              );
          },
          showDivider: !last,
        ),
      // N05 "Next batches" waits for Scheduler_Backend#695.
    ];
    return StudentCard(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) row(i == rows.length - 1),
        ],
      ),
    );
  }
}

/// The list rows' loading look: two rows of an icon box and two lines.
class _RowsSkeleton extends StatelessWidget {
  const _RowsSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget row() => const Padding(
      padding: EdgeInsets.all(RvmSpacing.sm),
      child: Row(
        children: [
          ShimmerBox(width: 40, height: 40, radius: StudentRadii.md),
          SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(
                  widthFactor: 0.7,
                  child: ShimmerBox(height: 14),
                ),
                SizedBox(height: RvmSpacing.sm),
                FractionallySizedBox(
                  widthFactor: 0.45,
                  child: ShimmerBox(height: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: context.l10n.loading,
      child: ExcludeSemantics(
        child: StudentCard(
          padding: const EdgeInsets.all(RvmSpacing.sm),
          child: Column(children: [row(), row()]),
        ),
      ),
    );
  }
}
