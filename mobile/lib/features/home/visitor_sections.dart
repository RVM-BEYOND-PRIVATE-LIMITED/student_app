import 'dart:math' as math;

import 'package:core_bloc/core_bloc.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/format/display_format.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/photo_block.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_reveal.dart';
import '../visitor/placement_stories_screen.dart';
import '../visitor/public_video_card.dart';
import '../visitor/visitor_actions.dart';
import '../visitor/visitor_quiz_screen.dart';
import 'home_copy.dart';
import 'home_parts.dart';

/// The visitor's Home (student_app #103): the story circles (N01), the
/// summary block with the two doors, the free lessons (N02), "Before you
/// join" with the course quiz (N03) and a visit (N04), the next batches
/// (N05) and the placement stories (N06). Each part loads on its own, with
/// a skeleton, an error with Try again and an empty state; a part the
/// server has switched off (the `student_visitor`, `website_batches` or
/// `website_content` switch) hides.
///
/// The design's closing note card, at the foot of the visitor's Home,
/// carries a new claim that waits for sign-off (student_app#102; plan
/// question Q-S10), so it is not drawn.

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
        const StoryCirclesSection(),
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

/// N01: the story circles, one per centre that has a video in
/// `GET /v1/public/videos`. A circle opens the first video for that centre
/// in the website's order. The row hides when the `website_content` switch
/// is off, when there are no centre videos, or when the read fails: it is
/// a way in, not the content of the page.
class StoryCirclesSection extends StatelessWidget {
  const StoryCirclesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final api = getIt<StudentApi>();
    return BlocProvider(
      create: (_) => LoadBloc<_StoryCircles>(
        () => _readStories(api),
        isEmpty: (data) => data.circles.isEmpty,
      )..add(const LoadRequested()),
      child: const _Stories(),
    );
  }
}

class _StoryCircles {
  const _StoryCircles({required this.circles});

  final List<_StoryCircle> circles;
}

class _StoryCircle {
  const _StoryCircle({
    required this.centreId,
    required this.label,
    required this.videos,
  });

  final int centreId;
  final String label;
  final List<PublicVideo> videos;
}

Future<_StoryCircles> _readStories(StudentApi api) async {
  final (videoRead, branchRead) = await (
    api.publicVideosResult(),
    api.publicBranchesResult(),
  ).wait;
  final videos = await orThrow(Future.value(videoRead));
  final branches = await orThrow(Future.value(branchRead));
  if (!videos.enabled) return const _StoryCircles(circles: []);
  final names = {
    for (final branch in branches) branch.id: branch.name.trim(),
  };
  final groups = <int, List<PublicVideo>>{};
  for (final video in videos.videos) {
    for (final centre in video.centreIds) {
      final name = names[centre];
      if (name == null || name.isEmpty) continue;
      (groups[centre] ??= <PublicVideo>[]).add(video);
    }
  }
  final circles = <_StoryCircle>[];
  for (final branch in branches) {
    final group = groups[branch.id];
    final name = names[branch.id];
    if (group == null || group.isEmpty || name == null || name.isEmpty) {
      continue;
    }
    circles.add(
      _StoryCircle(centreId: branch.id, label: name, videos: group),
    );
  }
  return _StoryCircles(circles: circles);
}

class _Stories extends StatelessWidget {
  const _Stories();

  @override
  Widget build(BuildContext context) {
    final data = context.watch<LoadBloc<_StoryCircles>>().state.data;
    if (data == null || data.circles.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: RvmSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, circle) in data.circles.indexed) ...[
              if (index > 0) const SizedBox(width: RvmSpacing.md),
              _StoryButton(circle: circle),
            ],
          ],
        ),
      ),
    );
  }
}

class _StoryButton extends StatelessWidget {
  const _StoryButton({required this.circle});

  final _StoryCircle circle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    final poster = circle.videos.first.posterUrl?.trim();
    return SizedBox(
      width: 76,
      child: StudentPressable(
        onTap: () => openPublicVideo(circle.videos.first),
        borderRadius: BorderRadius.circular(40),
        ink: palette.onShell,
        semanticLabel: circle.label,
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.shellSurface2,
                border: Border.all(color: palette.accent, width: 2),
              ),
              child: poster != null && poster.isNotEmpty
                  ? Image.network(
                      poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.play_arrow_rounded,
                        color: palette.onShell,
                      ),
                    )
                  : Icon(
                      Icons.play_arrow_rounded,
                      color: palette.onShell,
                    ),
            ),
            const SizedBox(height: RvmSpacing.xs),
            Text(
              circle.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: text.labelSmall?.copyWith(color: palette.onShell),
            ),
          ],
        ),
      ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: HomeSectionTitle(
                  title: HomeCopy.freeLessons(context),
                  caption: HomeCopy.noPaymentNeeded(context),
                ),
              ),
              TextButton(
                onPressed: () => context.push(Routes.freeLessons),
                child: Text(tr(context, 'All lessons', 'सभी लेक्चर')),
              ),
            ],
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
/// at one of the centres from `GET /v1/public/branches`. N05 "Next
/// batches" is its own section under this card.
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

/// N05: "Next batches" from `GET /v1/public/batches`, with the website's
/// rows and badges. Every date, count and flag is the server's; a row's
/// "Request this seat" sends the same `seat_request` enquiry the website
/// sends. The section hides while the `website_batches` switch is off
/// (`enabled: false`), and shows the server's empty line when it is on but
/// no batch is open.
class NextBatchesSection extends StatelessWidget {
  const NextBatchesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final api = getIt<StudentApi>();
    return BlocProvider(
      create: (_) => LoadBloc<PublicBatchFeed>(
        () => orThrow(api.publicBatchesResult()),
        isEmpty: (feed) => feed.items.isEmpty,
      )..add(const LoadRequested()),
      child: const _NextBatches(),
    );
  }
}

class _NextBatches extends StatelessWidget {
  const _NextBatches();

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<LoadBloc<PublicBatchFeed>>();
    final state = bloc.state;
    final feed = state.data;
    if (feed != null && !feed.enabled) return const SizedBox.shrink();
    if (feed == null && isSwitchedOff(state.failure)) {
      return const SizedBox.shrink();
    }
    final Widget body;
    final Object key;
    if (feed == null || state.status == LoadStatus.empty) {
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
            icon: Icons.event_busy_outlined,
            message: HomeCopy.noBatches(context),
          );
        case LoadStatus.initial:
        case LoadStatus.loading:
        case LoadStatus.success:
          key = 'loading';
          body = const _RowsSkeleton();
      }
    } else {
      key = 'data';
      body = _BatchRows(items: feed.items);
    }
    return HomeSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeSectionTitle(title: HomeCopy.nextBatches(context)),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          StudentReveal(stateKey: key, child: body),
        ],
      ),
    );
  }
}

class _BatchRows extends StatelessWidget {
  const _BatchRows({required this.items});

  final List<PublicBatch> items;

  @override
  Widget build(BuildContext context) {
    return StudentCard(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: Column(
        children: [
          for (final (index, batch) in items.indexed)
            _BatchRow(
              batch: batch,
              showDivider: index < items.length - 1,
            ),
        ],
      ),
    );
  }
}

class _BatchRow extends StatelessWidget {
  const _BatchRow({required this.batch, required this.showDivider});

  final PublicBatch batch;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final locale = context.l10n.localeName;
    final centre = batch.centre?.trim();
    final start = batch.startDate;
    final closes = batch.joiningCloses;
    final timing = _timing(locale);
    final badges = _badges(context);
    Future<void> ask() async {
      final sent = await requestSeat(context, batch);
      if (!sent || !context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(HomeCopy.seatRequestSent(context))));
    }

    final row = Padding(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: RvmSpacing.sm,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(batch.familyName, style: text.titleSmall),
              if (centre != null && centre.isNotEmpty)
                Text(
                  centre,
                  style: text.bodySmall?.copyWith(color: palette.fg2),
                ),
            ],
          ),
          if (start != null) ...[
            const SizedBox(height: 2),
            Text(
              HomeCopy.batchStarts(context, IstTime.date(start, locale)),
              style: text.bodySmall?.copyWith(color: palette.fg2),
            ),
          ],
          if (closes != null) ...[
            const SizedBox(height: 2),
            Text(
              HomeCopy.joiningCloses(context, IstTime.date(closes, locale)),
              style: text.bodySmall?.copyWith(color: palette.fg2),
            ),
          ],
          if (timing != null) ...[
            const SizedBox(height: 2),
            Text(
              timing,
              style: text.bodySmall?.copyWith(color: palette.fg2),
            ),
          ],
          if (badges.isNotEmpty) ...[
            const SizedBox(height: RvmSpacing.sm),
            Wrap(
              spacing: RvmSpacing.xs,
              runSpacing: RvmSpacing.xs,
              children: badges,
            ),
          ],
          if (batch.requestable) ...[
            const SizedBox(height: RvmSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: ask,
                child: WholeWordsText(
                  HomeCopy.requestThisSeat(context),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    if (!showDivider) return row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: RvmSpacing.sm),
          child: Divider(),
        ),
      ],
    );
  }

  List<Widget> _badges(BuildContext context) {
    final label = batch.label?.trim();
    return [
      if (batch.projected)
        StudentPill(
          label: label != null && label.isNotEmpty
              ? label
              : HomeCopy.regularTiming(context),
        ),
      if (batch.isNew) StudentPill(label: HomeCopy.newBatch(context)),
      if (batch.filling)
        StudentPill(
          label: HomeCopy.fillingFast(context),
          tone: StudentPillTone.good,
        ),
      if (batch.seatsLeft case final seats?)
        StudentPill(
          label: HomeCopy.seatsLeft(context, seats),
          tone: StudentPillTone.good,
        ),
      if (batch.full)
        StudentPill(
          label: HomeCopy.fullBatch(context),
          tone: StudentPillTone.bad,
        ),
    ];
  }

  String? _timing(String locale) {
    final days = batch.days.isEmpty
        ? const <String>[]
        : [
            for (final day in batch.days)
              if (day >= 0 && day <= 6)
                DateFormat.E(
                  locale,
                ).format(DateTime(2023, 1, day + 1)),
          ];
    final start = batch.startTime?.trim();
    final end = batch.endTime?.trim();
    final clock = start == null || start.isEmpty
        ? null
        : end == null || end.isEmpty
        ? start
        : '$start–$end';
    final parts = [
      if (days.isNotEmpty) days.join(', '),
      ?clock,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// N06: the placement stories from `GET /v1/public/videos`, the first
/// three as thumbnails with "See all" for the rest. The section hides when
/// the `website_content` switch is off, when no video carries the
/// `placement` tag, or when the read fails (the next part still loads).
class PlacementStoriesSection extends StatelessWidget {
  const PlacementStoriesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final api = getIt<StudentApi>();
    return BlocProvider(
      create: (_) => LoadBloc<List<PublicVideo>>(
        () => _readPlacementVideos(api),
        isEmpty: (videos) => videos.isEmpty,
      )..add(const LoadRequested()),
      child: const _PlacementStories(),
    );
  }
}

Future<List<PublicVideo>> _readPlacementVideos(StudentApi api) async {
  final feed = await orThrow(api.publicVideosResult());
  if (!feed.enabled) return const [];
  return [
    for (final video in feed.videos)
      if (video.isPlacement) video,
  ];
}

class _PlacementStories extends StatelessWidget {
  const _PlacementStories();

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<LoadBloc<List<PublicVideo>>>();
    final state = bloc.state;
    final videos = state.data;
    if (videos == null && isSwitchedOff(state.failure)) {
      return const SizedBox.shrink();
    }
    if (videos != null && videos.isEmpty) return const SizedBox.shrink();
    if (videos == null && state.status == LoadStatus.empty) {
      return const SizedBox.shrink();
    }
    final Widget body;
    final Object key;
    if (videos == null) {
      if (state.status == LoadStatus.failure) return const SizedBox.shrink();
      key = 'loading';
      body = const _StoriesSkeleton();
    } else {
      key = 'data';
      final shown = videos.take(3).toList();
      body = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, video) in shown.indexed) ...[
              if (index > 0) const SizedBox(width: RvmSpacing.md),
              PublicVideoCard(
                width: 156,
                video: video,
                onTap: () => openPublicVideo(video),
              ),
            ],
          ],
        ),
      );
    }
    final text = Theme.of(context).textTheme;
    return HomeSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: RvmSpacing.sm + RvmSpacing.xs,
            runSpacing: 2,
            children: [
              Semantics(
                header: true,
                child: Text(
                  HomeCopy.placementStories(context),
                  style: text.titleLarge,
                ),
              ),
              TextButton(
                onPressed: videos == null
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              PlacementStoriesScreen(videos: videos),
                        ),
                      ),
                child: WholeWordsText(HomeCopy.seeAll(context)),
              ),
            ],
          ),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          StudentReveal(stateKey: key, child: body),
        ],
      ),
    );
  }
}

class _StoriesSkeleton extends StatelessWidget {
  const _StoriesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: RvmSpacing.md),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(
                      width: 156,
                      height: 124,
                      radius: StudentRadii.card,
                    ),
                    SizedBox(height: RvmSpacing.sm),
                    ShimmerBox(width: 120, height: 12),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
