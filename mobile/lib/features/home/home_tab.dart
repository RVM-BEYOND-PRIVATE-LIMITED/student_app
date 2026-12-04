import 'package:core_bloc/core_bloc.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/format/server_text.dart';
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
import '../auth/bloc/auth_bloc.dart';
import 'bloc/home_bloc.dart';
import '../modules/more_tab.dart';
import '../modules/student_feedback.dart';
import 'home_copy.dart';
import 'home_pack.dart';
import 'home_parts.dart';
import 'visitor_sections.dart';

/// Home (student_app #2, items 4 and 12; the hand-drawn rvm-ds@1 Home of
/// #102 and #103): the two doors for a student who has not linked an
/// admission, the summary of a linked one, and the two in-app cards the
/// server sends.
///
/// The summary block (the hero) is the first thing in the tab's scroll,
/// right under the shell's app bar, so the shell shows no summary of its
/// own on Home. Every number on it comes from the server as it is sent;
/// nothing is counted or worked out on the phone.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  /// The summary block (for tests).
  @visibleForTesting
  static const heroKey = HomeLayout.heroKey;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  @override
  void initState() {
    super.initState();
    // The fee and stage are read live by the server. Re-read them when Home
    // opens, so a payment recorded by the centre does not leave the old
    // "your course fee still has a balance" line on screen until a restart.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthAccountRefreshed());
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HomeBloc>(
      create: (_) => HomeBloc(getIt<StudentApi>())..add(const HomeStarted()),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AuthBloc>().state.account;
    if (account == null) return const SizedBox.shrink();
    if (account.stage == StudentStage.visitor) return const _VisitorHome();
    return _LinkedHome(account: account);
  }
}

/* ── Visitor (#103: step 16) ───────────────────────────────────────────── */

/// Home for a visitor (not linked to an admission): the story circles, the
/// summary block with the two doors, the free lessons, "Before you join",
/// the next batches and the placement stories, each loading on its own
/// (visitor_sections.dart), then the server's cards and the Explore list
/// kept from today's Home.
class _VisitorHome extends StatelessWidget {
  const _VisitorHome();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: RvmSpacing.md),
      children: const [
        VisitorHero(),
        HomeBody(
          children: [
            FreeLessonsSection(),
            BeforeYouJoinSection(),
            NextBatchesSection(),
            PlacementStoriesSection(),
            // The visitor's Home draws no cards; when the server sends one
            // it shows here, after the drawn parts, with no skeleton.
            _Cards(fade: false, quietWhileLoading: true),
            _Explore(),
          ],
        ),
      ],
    );
  }
}

/* ── Linked student (#102: step 15) ─────────────────────────────────────── */

/// Home for a linked student: the summary block (greeting, today's class,
/// two numbers), then the cards the server sends and the shortcuts.
///
/// The admission (name, course, centre, fees due) and the attendance each
/// load on their own, so one slow or refused read leaves the rest in
/// place.
class _LinkedHome extends StatelessWidget {
  const _LinkedHome({required this.account});

  final StudentAccount account;

  @override
  Widget build(BuildContext context) {
    final api = getIt<StudentApi>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              LoadBloc<Admission>(() => orThrow(api.admissionResult()))
                ..add(const LoadRequested()),
        ),
        BlocProvider(
          create: (_) =>
              LoadBloc<AttendanceOverall>(() => orThrow(api.attendanceResult()))
                ..add(const LoadRequested()),
        ),
        BlocProvider(
          create: (_) =>
              LoadBloc<HomeExtras>(() => loadHomeExtras(api))
                ..add(const LoadRequested()),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.only(bottom: RvmSpacing.md),
        children: [
          account.isAlumni
              ? _AlumniHero(account: account)
              : _LinkedHero(account: account),
          const HomeBody(children: [_HomeExtrasBody(), _Cards(fade: true)]),
        ],
      ),
    );
  }
}

/// The parts under the summary block, each from the real routes and each
/// left out when it has nothing (Pack 03 Home).
class _HomeExtrasBody extends StatelessWidget {
  const _HomeExtrasBody();

  @override
  Widget build(BuildContext context) {
    final extras = context.watch<LoadBloc<HomeExtras>>().state.data;
    if (extras == null) return const SizedBox.shrink();
    void refresh() =>
        context.read<LoadBloc<HomeExtras>>().add(const LoadRefreshed());
    final feedback = extras.feedback;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (extras.totalDue > 0 || extras.onHold)
          HomeSection(child: HomeFeeCard(extras: extras, fade: false)),
        const HomeSection(child: BadaBhaiCard()),
        if (extras.quiz != null)
          HomeSection(child: HomeQuizCard(quiz: extras.quiz)),
        if ((extras.continueWatching?['videos'] as List?)?.isNotEmpty == true ||
            (extras.videos?['videos'] as List?)?.isNotEmpty == true)
          HomeSection(
            child: HomeVideosCard(extras: extras, onPlayed: refresh),
          ),
        if ((feedback?['targets'] as List?)?.isNotEmpty == true)
          HomeSection(
            child: HomeFeedbackCard(feedback: feedback!, onClosed: refresh),
          ),
        const HomeSection(child: HomeTileGrid()),
        if (extras.communityPost != null)
          HomeSection(
            child: HomeCommunityCard(
              post: extras.communityPost,
              groupName: extras.communityGroupName,
            ),
          ),
        if (extras.referral != null &&
            '${extras.referral!['code'] ?? ''}'.isNotEmpty &&
            context.select(
              (AuthBloc bloc) => bloc.state.account?.isAlumni ?? false,
            ))
          HomeSection(
            child: HomeReferralCard(code: '${extras.referral!['code']}'),
          ),
      ],
    );
  }
}

class _LinkedHero extends StatelessWidget {
  const _LinkedHero({required this.account});

  final StudentAccount account;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final extras = context.watch<LoadBloc<HomeExtras>>().state.data;
    return HomeHero(
      key: HomeLayout.heroKey,
      children: [
        HomeEndOrBelow(
          main: _Greeting(account: account),
          end: _FeePill(account: account),
        ),
        if (extras != null) HomeSection(child: HomeCoinsPill(extras: extras)),
        if (account.linkState == LinkState.requested)
          HomeSection(
            child: Text(
              l10n.homeLinkRequested,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: palette.shellMuted),
            ),
          ),
        const _TodayClass(),
        const HomeSection(child: _HeroNumbers()),
      ],
    );
  }
}

/// The alumnus summary block (Pack 03): the greeting and the Alumni pill,
/// then the "Got a job?" cash-back card.
class _AlumniHero extends StatelessWidget {
  const _AlumniHero({required this.account});

  final StudentAccount account;

  @override
  Widget build(BuildContext context) {
    final extras = context.watch<LoadBloc<HomeExtras>>().state.data;
    return HomeHero(
      key: HomeLayout.heroKey,
      children: [
        HomeEndOrBelow(
          main: _Greeting(account: account),
          end: _FeePill(account: account),
        ),
        if (extras != null) HomeSection(child: HomeCoinsPill(extras: extras)),
        const HomeSection(child: HomeAlumniCta()),
      ],
    );
  }
}

/// "Welcome back", the student's name and "[Course] · [Centre]" from the
/// admission. While it loads the two lines are shell-grey bars; when it
/// cannot be read the stage line takes the name's place.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.account});

  final StudentAccount account;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final stageLine = switch (account.stage) {
      StudentStage.alumni => l10n.homeStageAlumni,
      StudentStage.fullyPaid => l10n.homeStageFullyPaid,
      _ => l10n.homeStageRegistered,
    };
    final state = context.watch<LoadBloc<Admission>>().state;
    final admission = state.data;
    final loading =
        admission == null &&
        (state.status == LoadStatus.initial ||
            state.status == LoadStatus.loading);
    final name = admission?.name.trim() ?? '';
    final where = admission == null
        ? ''
        : [
            admission.courses.join(', '),
            admission.branchName,
          ].where((part) => part.trim().isNotEmpty).join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(context, 'Namaste', 'नमस्ते'),
          style: text.bodySmall?.copyWith(color: palette.shellMuted),
        ),
        const SizedBox(height: 2),
        if (loading)
          Semantics(
            label: l10n.loading,
            child: const ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 4),
                  FractionallySizedBox(
                    widthFactor: 0.6,
                    child: ShimmerBox(height: 26, onShell: true),
                  ),
                  SizedBox(height: RvmSpacing.sm),
                  FractionallySizedBox(
                    widthFactor: 0.45,
                    child: ShimmerBox(height: 14, onShell: true),
                  ),
                ],
              ),
            ),
          )
        else ...[
          Semantics(
            header: true,
            child: HeadlineText(
              name.isEmpty ? stageLine : name,
              style: text.headlineMedium?.copyWith(color: palette.onShell),
            ),
          ),
          if (where.isNotEmpty)
            Text(
              where,
              style: text.bodySmall?.copyWith(color: palette.shellMuted),
            ),
        ],
      ],
    );
  }
}

/// The fee pill: good news (the yellow pill with ink) when the course fee is
/// paid, the danger pill while it has a balance. From `Me.fee_fully_paid`.
class _FeePill extends StatelessWidget {
  const _FeePill({required this.account});

  final StudentAccount account;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final paid = account.feeFullyPaid;
    return StudentPill(
      icon: paid ? Icons.verified_rounded : Icons.schedule_rounded,
      label: paid
          ? tr(context, 'Fully paid', 'पूरी फीस जमा')
          : tr(context, 'Fee balance', 'फीस बाकी'),
      // Good news is a yellow fill with ink on it; yellow is never text. On
      // the shell a balance is the shell pill with the shell's danger text
      // (rvm-ds@1 `.hero .pill` / `.hero .bad`).
      color: paid ? palette.onYellow : palette.dangerOnShell,
      background: paid ? palette.yellow : palette.shellSurface2,
    );
  }
}

/// Today's class card on the shell (from `/v1/me/today`): each class with
/// its time, and Full timetable (N07). While fees are on hold it says
/// classes are paused, with Pay fees. Nothing shows when the route is not
/// open to this student.
class _TodayClass extends StatelessWidget {
  const _TodayClass();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final state = context.watch<HomeBloc>().state;
    final today = state.today;
    if (today == null) {
      if (!state.loading) return const SizedBox.shrink();
      return HomeSection(
        child: HomeShellCard(
          child: Semantics(
            label: l10n.loading,
            child: const ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.3,
                    child: ShimmerBox(height: 12, onShell: true),
                  ),
                  SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                  FractionallySizedBox(
                    widthFactor: 0.7,
                    child: ShimmerBox(height: 22, onShell: true),
                  ),
                  SizedBox(height: RvmSpacing.sm),
                  FractionallySizedBox(
                    widthFactor: 0.5,
                    child: ShimmerBox(height: 12, onShell: true),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (today.feeHold.onHold) {
      return HomeSection(
        child: HomeShellCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    color: palette.dangerOnShell,
                    size: StudentSizes.iconMd,
                  ),
                  const SizedBox(width: RvmSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.todayFeeHold,
                      style: text.titleSmall?.copyWith(color: palette.onShell),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: RvmSpacing.xs),
              Text(
                l10n.todayFeeHoldBody,
                style: text.bodySmall?.copyWith(color: palette.shellMuted),
              ),
              const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
              FilledButton(
                style: StudentButtonStyles.darkOnShell(
                  context,
                  size: StudentButtonSize.md,
                  expand: false,
                ),
                onPressed: () => context.push(Routes.fees),
                child: Text(l10n.todayPayFees),
              ),
            ],
          ),
        ),
      );
    }
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    return HomeSection(
      child: HomeShellCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              // English captions are capitals; Hindi has none.
              hindi ? l10n.todayTitle : l10n.todayTitle.toUpperCase(),
              style: text.labelSmall?.copyWith(color: palette.shellMuted),
            ),
            const SizedBox(height: RvmSpacing.xs),
            if (today.classes.isEmpty)
              Text(
                l10n.todayNoClasses,
                style: text.bodyMedium?.copyWith(color: palette.onShell),
              ),
            for (final (i, session) in today.classes.indexed) ...[
              if (i > 0) const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
              _ClassLines(session: session),
            ],
            const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
            OutlinedButton.icon(
              style: StudentButtonStyles.outlineOnShell(
                context,
                size: StudentButtonSize.md,
                expand: false,
              ),
              onPressed: () => context.push(Routes.timetable),
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(HomeCopy.fullTimetable(context)),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of today's classes: its courses (h2), the time in mono, the batch
/// and mode, who teaches it, the minutes to the start, and Join on Meet when
/// the server allows it (or why it does not). Every line is drawn only when
/// the server sends it.
class _ClassLines extends StatelessWidget {
  const _ClassLines({required this.session});

  final TodayClass session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final faculty = session.facultyName;
    final time = [
      session.startTime,
      session.endTime,
    ].where((part) => part.isNotEmpty).join(' – ');
    final batchLine = [
      session.batchName,
      _modeName(context, session.mode),
    ].whereType<String>().where((part) => part.isNotEmpty).join(' · ');
    final startsIn = session.startsInMin;
    final joinUri = session.joinUri;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          session.courses.isEmpty
              ? tr(context, 'Class', 'कक्षा')
              : session.courses.join(', '),
          style: text.headlineSmall?.copyWith(color: palette.onShell),
        ),
        if (batchLine.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            batchLine,
            style: text.bodySmall?.copyWith(color: palette.shellMuted),
          ),
        ],
        if (time.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(time, style: StudentType.data(color: palette.shellMuted)),
        ],
        if (faculty != null && faculty.isNotEmpty)
          Text(
            tr(context, 'with $faculty', '$faculty के साथ'),
            style: text.bodySmall?.copyWith(color: palette.shellMuted),
          ),
        if (startsIn != null)
          Text(
            startsIn > 0
                ? tr(context, 'in $startsIn min', '$startsIn मिनट में')
                : tr(context, 'Started', 'शुरू हो गई'),
            style: text.bodySmall?.copyWith(color: palette.shellMuted),
          ),
        if (joinUri != null) ...[
          const SizedBox(height: RvmSpacing.sm),
          FilledButton.icon(
            style: StudentButtonStyles.darkOnShell(
              context,
              size: StudentButtonSize.md,
              expand: false,
            ),
            onPressed: () =>
                launchUrl(joinUri, mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.videocam_rounded),
            label: Text(tr(context, 'Join on Meet', 'Meet पर जुड़ें')),
          ),
        ] else if (session.joinReason != null) ...[
          const SizedBox(height: 2),
          Text(
            _joinReason(context, session.joinReason!),
            style: text.bodySmall?.copyWith(color: palette.dangerOnShell),
          ),
        ],
      ],
    );
  }

  static String? _modeName(BuildContext context, String? mode) =>
      switch (mode) {
        'online' => tr(context, 'Online', 'ऑनलाइन'),
        'offline' => tr(context, 'Offline', 'ऑफ़लाइन'),
        'hybrid' => tr(context, 'Hybrid', 'हाइब्रिड'),
        _ => null,
      };

  static String _joinReason(BuildContext context, String reason) =>
      switch (reason) {
        'fee_hold' => tr(
          context,
          'Join opens when the fee is paid.',
          'फीस जमा होने पर जुड़ पाएँगे।',
        ),
        'cancelled' => tr(
          context,
          'This class is cancelled.',
          'यह क्लास रद्द है।',
        ),
        'not_ready' => tr(
          context,
          'Join opens a little before the class.',
          'क्लास से थोड़ा पहले जुड़ पाएँगे।',
        ),
        _ => serverText(context, reason),
      };
}

/// The numbers under today's class (N08): attendance from
/// `/v1/me/attendance` (`overall.percent`) and fees due from the admission
/// (`remaining_due_paise`), each as the server sends it and each opening
/// its screen. A number that cannot be read shows a dash; its screen says
/// why.
///
/// "Videos left" is not shown: the server sends views left per video, not
/// a total, and the app does not add them up (plan question Q-S6).
class _HeroNumbers extends StatelessWidget {
  const _HeroNumbers();

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<LoadBloc<AttendanceOverall>>().state;
    final extras = context.watch<LoadBloc<HomeExtras>>().state;
    bool loading(LoadState<Object> state) =>
        state.data == null &&
        (state.status == LoadStatus.initial ||
            state.status == LoadStatus.loading);
    final percent = attendance.data?.percent;
    final score = extras.data?.testScore;
    final streak = extras.data?.streakDays;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _HeroNumber(
              value: percent == null ? null : '$percent%',
              loading: loading(attendance),
              label: HomeCopy.attendance(context),
              onTap: () => context.push(Routes.attendance),
              first: true,
            ),
          ),
          Expanded(
            child: _HeroNumber(
              value: score == null ? null : '$score',
              loading: loading(extras),
              label: tr(context, 'Test score', 'टेस्ट स्कोर'),
              onTap: () => context.push(Routes.testMarks),
            ),
          ),
          Expanded(
            child: _HeroNumber(
              value: streak == null ? null : '$streak',
              loading: loading(extras),
              label: tr(context, 'Day streak', 'दिन की लय'),
              onTap: () => context.push(Routes.coins),
            ),
          ),
        ],
      ),
    );
  }
}

/// One number on the shell (`.stat`): the value in the display face at 30,
/// the label under it, a hairline on its left after the first.
class _HeroNumber extends StatelessWidget {
  const _HeroNumber({
    required this.value,
    required this.loading,
    required this.label,
    required this.onTap,
    this.first = false,
  });

  final String? value;
  final bool loading;
  final String label;
  final VoidCallback onTap;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final number = value;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(left: BorderSide(color: palette.shellBorder)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: first ? 0 : RvmSpacing.xs),
        child: StudentPressable(
          onTap: onTap,
          ink: palette.onShell,
          borderRadius: BorderRadius.circular(StudentRadii.md),
          // A missing number reads as its label alone, not as "dash".
          semanticLabel: number == null && !loading ? label : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: StudentSizes.tapMin),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                first ? 0 : RvmSpacing.sm,
                RvmSpacing.xs,
                RvmSpacing.sm,
                RvmSpacing.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading)
                    Semantics(
                      label: context.l10n.loading,
                      child: const ExcludeSemantics(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: ShimmerBox(
                            width: 72,
                            height: 26,
                            onShell: true,
                          ),
                        ),
                      ),
                    )
                  else
                    // A long amount at large text shrinks to its column
                    // rather than spill or wrap mid-number.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        number ?? '—',
                        maxLines: 1,
                        // One line height whatever font draws a glyph (the
                        // rupee sign comes from the fallback font), so the
                        // labels line up.
                        strutStyle: const StrutStyle(
                          fontSize: 30,
                          height: 34 / 30,
                          forceStrutHeight: true,
                        ),
                        style: text.headlineMedium?.copyWith(
                          fontSize: 30,
                          height: 34 / 30,
                          color: palette.onShell,
                        ),
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: text.labelSmall?.copyWith(color: palette.shellMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ── The cards the server sends (C12-C16) ──────────────────────────────── */

/// The two in-app cards of Stage 1A: "You were selected" with Upload proof
/// (C13, C14) and a company's consent question (C15, C16). While they load
/// a skeleton holds their place; when they cannot be read, the error with
/// Try again (C12), which reads the whole summary again.
///
/// [fade]: the first proof card's Upload wears the screen's one fade (on
/// the visitor's Home the "I want to join" door already has it).
class _Cards extends StatelessWidget {
  const _Cards({required this.fade, this.quietWhileLoading = false});

  final bool fade;

  /// No skeleton while the cards load (where cards are rare, a skeleton
  /// that vanishes would make the page jump).
  final bool quietWhileLoading;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<HomeBloc>().state;
    if (state.loading) {
      if (quietWhileLoading) return const SizedBox.shrink();
      return HomeSection(
        child: Semantics(
          label: context.l10n.loading,
          child: const ExcludeSemantics(child: SkeletonCard()),
        ),
      );
    }
    if (state.failure != null &&
        state.prompts.isEmpty &&
        state.consentRequests.isEmpty) {
      return HomeSection(
        child: StudentSectionError(
          failure: state.failure!,
          onRetry: () {
            context.read<HomeBloc>().add(const HomeStarted());
            for (final bloc in [
              context.read<LoadBloc<Admission>?>(),
              context.read<LoadBloc<AttendanceOverall>?>(),
            ]) {
              if (bloc?.state.status == LoadStatus.failure) {
                bloc!.add(const LoadRefreshed());
              }
            }
          },
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, prompt) in state.prompts.indexed)
          HomeSection(
            child: _PromptCard(prompt: prompt, fade: fade && i == 0),
          ),
        for (final request in state.consentRequests)
          HomeSection(child: _ConsentCard(request: request)),
      ],
    );
  }
}

/// C13, C14: the highlight card (the orange tint) with "You were selected"
/// as its heading, the line, Upload proof and Dismiss (the spec's one copy
/// change: the long button text became the heading, the button "Upload
/// proof").
class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.prompt, required this.fade});

  final PlacementPrompt prompt;
  final bool fade;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    void upload() => context.push(Routes.placement, extra: true);
    return StudentCard(
      tint: palette.accentTint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.proofPromptTitle, style: text.titleLarge),
          const SizedBox(height: RvmSpacing.xs),
          Text(
            l10n.proofPromptBody(prompt.companyName, prompt.jobTitle),
            style: text.bodySmall?.copyWith(color: palette.fg1),
          ),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          Wrap(
            spacing: RvmSpacing.sm,
            runSpacing: RvmSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (fade)
                StudentFadeButton(
                  onPressed: upload,
                  size: StudentButtonSize.md,
                  expand: false,
                  icon: Icons.upload_rounded,
                  child: Text(l10n.proofUpload),
                )
              else
                FilledButton.icon(
                  style: StudentButtonStyles.dark(
                    context,
                    size: StudentButtonSize.md,
                    expand: false,
                  ),
                  onPressed: upload,
                  icon: const Icon(Icons.upload_rounded),
                  label: Text(l10n.proofUpload),
                ),
              TextButton(
                onPressed: () => context.read<HomeBloc>().add(
                  HomePromptDismissed(prompt.id),
                ),
                child: Text(l10n.dismiss),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// C15, C16: a company's question, Yes as the dark pill and No as the
/// outline pill, side by side.
class _ConsentCard extends StatelessWidget {
  const _ConsentCard({required this.request});

  final ConsentRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final bloc = context.read<HomeBloc>();
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.consentQuestionTitle, style: text.labelSmall),
          const SizedBox(height: 6),
          Text(request.question, style: text.titleSmall),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: StudentButtonStyles.dark(
                    context,
                    size: StudentButtonSize.md,
                  ),
                  onPressed: () =>
                      bloc.add(HomeConsentAnswered(id: request.id, yes: true)),
                  child: Text(l10n.answerYes),
                ),
              ),
              const SizedBox(width: RvmSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  style: StudentButtonStyles.outline(
                    context,
                    size: StudentButtonSize.md,
                  ),
                  onPressed: () =>
                      bloc.add(HomeConsentAnswered(id: request.id, yes: false)),
                  child: Text(l10n.answerNo),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/* ── Kept from today's Home ─────────────────────────────────────────────── */

// The hand-drawn Home does not draw today's Shortcuts and Explore. They
// stay, after the drawn parts, until the design owner says whether Home
// drops them (as #102 asks for the More tab's Notifications, Visits and
// Learning).

/// Today's Explore list: Learning, Placement and referral, Community, and
/// Visits and free lectures, as list rows in a card.
class _Explore extends StatelessWidget {
  const _Explore();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final items = [
      (
        Icons.play_circle_outline_rounded,
        tr(context, 'Learning', 'लर्निंग'),
        tr(
          context,
          'Classes, recorded videos, quizzes and mock interviews',
          'कक्षाएँ, रिकॉर्डेड वीडियो, क्विज़ और मॉक इंटरव्यू',
        ),
        Routes.learning,
        palette.accentDark,
      ),
      (
        Icons.workspace_premium_outlined,
        tr(context, 'Placement and referral', 'प्लेसमेंट और रेफ़रल'),
        tr(
          context,
          'Your placement proof, payout account and referral',
          'आपका प्लेसमेंट प्रमाण, भुगतान खाता और रेफ़रल',
        ),
        Routes.placement,
        palette.accentDark,
      ),
      (
        Icons.forum_outlined,
        tr(context, 'Community', 'समुदाय'),
        tr(
          context,
          'Polls, posts and campus conversations',
          'पोल, पोस्ट और कैंपस की बातचीत',
        ),
        Routes.community,
        palette.info,
      ),
      (
        Icons.explore_outlined,
        tr(context, 'Visits and free lectures', 'विज़िट और मुफ़्त लेक्चर'),
        tr(
          context,
          'See a centre, try a free lecture or a quiz',
          'सेंटर देखें, मुफ़्त लेक्चर या क्विज़ आज़माएँ',
        ),
        Routes.visitor,
        palette.info,
      ),
    ];
    return HomeSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StudentSectionHeading(
            eyebrow: tr(context, 'More for you', 'आपके लिए और'),
            title: tr(context, 'Explore', 'खोजें'),
          ),
          const SizedBox(height: RvmSpacing.sm + 2),
          StudentCard(
            padding: const EdgeInsets.all(RvmSpacing.sm),
            child: Column(
              children: [
                for (final (index, (icon, title, detail, route, tone))
                    in items.indexed)
                  StudentModuleTile(
                    icon: icon,
                    title: title,
                    detail: detail,
                    tone: tone,
                    onTap: () => context.push(route),
                    showDivider: index < items.length - 1,
                    // At large text every row takes one size.
                    fitTitlesWith: [for (final item in items) item.$2],
                    fitDetailsWith: [for (final item in items) item.$3],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
