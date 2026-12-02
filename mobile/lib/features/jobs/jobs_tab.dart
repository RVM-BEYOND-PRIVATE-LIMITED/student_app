import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_reveal.dart';
import '../home/home_parts.dart';
import 'bloc/jobs_bloc.dart';

/// The Jobs tab (student_app #2, items 7, 8 and 11), drawn as the rvm-ds@1
/// shell draws it (#102): the tab's name and paragraph in the working area,
/// then Open Jobs or, when Jobs is closed, why. The gate is asked on every
/// open; a closed answer says why and the next step, and no hand-off is
/// requested. An open answer asks for the one-minute link and loads it in
/// the in-app web view; the link is never stored, logged or shown.
///
/// Loading is the shell's skeleton and a failed gate the shell's error with
/// Try again (C01). The design's steps list and its card under them are not
/// drawn: they carry new claims that wait for sign-off (plan question
/// Q-S10). Today's "What you can do" takes the steps' place.
/// The jobs gate as a full screen, reached from "Bada Bhai se miliye" on
/// Home and More (Pack 03: there is no Jobs tab). It is the same gate and
/// hand-off the old tab used, with the shell's app bar above it.
class JobsScreen extends StatelessWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Bada Bhai', 'बड़ा भाई'))),
      body: const JobsTab(),
    );
  }
}

class JobsTab extends StatelessWidget {
  const JobsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JobsBloc>(
      create: (_) => JobsBloc(getIt<StudentApi>())..add(const JobsStarted()),
      child: const _JobsView(),
    );
  }
}

class _JobsView extends StatelessWidget {
  const _JobsView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<JobsBloc, JobsState>(
      listenWhen: (p, c) => p.handoffUrl != c.handoffUrl,
      listener: (context, state) {
        final url = state.handoffUrl;
        if (url == null) return;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!context.mounted) return;
          await context.push<void>(Routes.campus, extra: url);
          if (!context.mounted) return;
          context.read<JobsBloc>().add(const JobsRetried());
        });
      },
      builder: (context, state) {
        final access = state.access;
        final (look, body) = switch (state) {
          JobsState(loading: true) => (_Look.loading, const TabSkeleton()),
          JobsState(:final failure?, access: null) => (
            _Look.error,
            StudentErrorState(
              failure: failure,
              onRetry: () => context.read<JobsBloc>().add(const JobsRetried()),
            ),
          ),
          JobsState(access: null) => (_Look.none, const SizedBox.shrink()),
          _ when !access!.allowed => (_Look.closed, _Closed(access: access)),
          _ => (
            _Look.allowed,
            _Allowed(
              header: state.header,
              requesting: state.requesting,
              failure: state.failure,
            ),
          ),
        };
        // From the skeleton to what it shows, a 200 ms fade (none with less
        // motion); a change inside one look (a request running) does not
        // fade.
        return StudentReveal(stateKey: look, child: body);
      },
    );
  }
}

/// What the Jobs tab shows: each is one look of the hand-drawn shell.
enum _Look { loading, error, none, closed, allowed }

/// Jobs is open (the hand-drawn shell's Jobs tab): its name and the
/// paragraph, Open Jobs as the screen's one fade (C03, the main action in
/// its largest size), where it opens, and what the student can do there.
/// The paragraph and the strip are the server's (`Config.jobs_header`) when
/// it sets them.
class _Allowed extends StatelessWidget {
  const _Allowed({
    required this.header,
    required this.requesting,
    required this.failure,
  });

  final JobsHeader? header;
  final bool requesting;
  final Failure? failure;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final benefits = [
      (
        icon: Icons.search_rounded,
        title: tr(
          context,
          'Search and apply to verified jobs',
          'सत्यापित नौकरियाँ खोजें और आवेदन करें',
        ),
        body: tr(
          context,
          'Companies on BadaBhai post their openings for RVM students.',
          'BadaBhai की कंपनियाँ RVM छात्रों के लिए अपनी नौकरियाँ डालती हैं।',
        ),
      ),
      (
        icon: Icons.event_available_rounded,
        title: tr(
          context,
          'See campus drives for your branch',
          'अपनी ब्रांच की कैंपस ड्राइव देखें',
        ),
        body: tr(
          context,
          'Placement drives appear here with the company and date.',
          'प्लेसमेंट ड्राइव यहाँ कंपनी और तारीख के साथ दिखती हैं।',
        ),
      ),
      (
        icon: Icons.track_changes_rounded,
        title: tr(context, 'Track every application', 'हर आवेदन पर नज़र रखें'),
        body: tr(
          context,
          'Your applications and their status stay in one place.',
          'आपके आवेदन और उनकी स्थिति एक ही जगह रहती है।',
        ),
      ),
    ];
    return ListView(
      children: [
        HomeBody(
          children: [
            HomeSection(
              child: TabHeading(
                title: l10n.tabJobs,
                display: true,
                intro: header?.subtitle ?? l10n.jobsOpenBody,
              ),
            ),
            if (failure != null)
              HomeSection(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    failureLine(failure!, l10n),
                    style: text.bodyMedium?.copyWith(color: palette.danger),
                  ),
                ),
              ),
            HomeSection(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StudentFadeButton(
                    onPressed: () => context.read<JobsBloc>().add(
                      const JobsHandoffRequested(),
                    ),
                    busy: requesting,
                    size: StudentButtonSize.xl,
                    icon: Icons.arrow_forward_rounded,
                    iconAlignment: IconAlignment.end,
                    child: Text(l10n.jobsOpenButton),
                  ),
                  const SizedBox(height: RvmSpacing.sm),
                  Text(
                    tr(
                      context,
                      'Opens inside the app. You stay signed in and do not need another password.',
                      'ऐप के अंदर खुलेगा। आप साइन इन रहेंगे और दूसरा पासवर्ड नहीं चाहिए।',
                    ),
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            HomeSection(child: _CampusStrip(header: header)),
            HomeSection(
              child: HomeSectionTitle(
                title: tr(context, 'What you can do', 'आप क्या कर सकते हैं'),
              ),
            ),
            HomeSection(
              child: StudentCard(
                padding: const EdgeInsets.all(RvmSpacing.sm),
                child: Column(
                  children: [
                    for (final (i, benefit) in benefits.indexed)
                      StudentModuleTile(
                        icon: benefit.icon,
                        title: benefit.title,
                        detail: benefit.body,
                        detailMaxLines: null,
                        showDivider: i < benefits.length - 1,
                        fitTitlesWith: [for (final b in benefits) b.title],
                        fitDetailsWith: [for (final b in benefits) b.body],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Where Open Jobs goes: the server's title for the Jobs strip and, when it
/// sends them, the logos with "Powered by BadaBhai". The words go under the
/// logos when they do not fit beside them (a narrow phone, large text).
class _CampusStrip extends StatelessWidget {
  const _CampusStrip({required this.header});

  final JobsHeader? header;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final h = header;
    final logos = [
      for (final logo in h?.logos ?? const <JobLogo>[])
        if (logo.uri != null) logo,
    ];
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          h?.title.isNotEmpty == true ? h!.title : l10n.jobsOpenTitle,
          style: text.titleSmall,
        ),
        if (logos.isNotEmpty)
          Text(
            tr(context, 'Powered by BadaBhai', 'BadaBhai द्वारा'),
            style: text.labelSmall,
          ),
      ],
    );
    return StudentCard(
      child: logos.isEmpty
          ? words
          : Wrap(
              spacing: RvmSpacing.sm + RvmSpacing.xs,
              runSpacing: RvmSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, logo) in logos.indexed) ...[
                      if (i > 0) const SizedBox(width: RvmSpacing.sm),
                      _Logo(logo: logo),
                    ],
                  ],
                ),
                words,
              ],
            ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.logo});

  final JobLogo logo;

  @override
  Widget build(BuildContext context) {
    final uri = logo.uri;
    if (uri == null) return const SizedBox.shrink();
    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(RvmSpacing.xs),
      decoration: BoxDecoration(
        color: context.palette.surface2,
        borderRadius: BorderRadius.circular(StudentRadii.md),
      ),
      child: Image.network(
        uri.toString(),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          Icons.business_rounded,
          size: StudentSizes.iconMd,
          color: context.palette.fg2,
        ),
      ),
    );
  }
}

/// Jobs is closed for this student: its name and why, in a card with what
/// to do next and Check again (C02, the outline pill at the medium size).
/// Open Jobs is not offered; the server decides access.
class _Closed extends StatelessWidget {
  const _Closed({required this.access});

  final JobsAccess access;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final reason = access.reason;
    return ListView(
      children: [
        HomeBody(
          children: [
            HomeSection(
              child: TabHeading(
                title: l10n.tabJobs,
                display: true,
                intro: tr(
                  context,
                  'One check stands between you and the jobs feed.',
                  'नौकरियों की सूची से पहले एक जाँच बाकी है।',
                ),
              ),
            ),
            HomeSection(
              child: StudentCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        // Something the student must do: the attention
                        // tint (plan question Q-S3b).
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.warningSoft,
                            borderRadius: BorderRadius.circular(
                              StudentRadii.md,
                            ),
                          ),
                          child: Icon(
                            Icons.lock_outline_rounded,
                            size: StudentSizes.iconMd,
                            color: palette.fg1,
                          ),
                        ),
                        const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.jobsClosedTitle,
                              style: text.titleLarge,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                    Text(
                      _reasonCopy(reason, l10n),
                      style: text.bodyMedium?.copyWith(color: palette.fg2),
                    ),
                    if (access.reasons.length > 1) ...[
                      const SizedBox(height: RvmSpacing.sm),
                      for (final other in access.reasons.where(
                        (r) => r != reason,
                      ))
                        Padding(
                          padding: const EdgeInsets.only(top: RvmSpacing.xs),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 7),
                                child: Icon(
                                  Icons.circle,
                                  size: 6,
                                  color: palette.fg2,
                                ),
                              ),
                              const SizedBox(width: RvmSpacing.sm),
                              Expanded(
                                child: Text(
                                  _reasonCopy(other, l10n),
                                  style: text.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: RvmSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(
                        RvmSpacing.sm + RvmSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface2,
                        borderRadius: BorderRadius.circular(StudentRadii.md),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.jobsClosedNext, style: text.titleSmall),
                          const SizedBox(height: RvmSpacing.xs),
                          Text(
                            _nextStep(reason, l10n),
                            style: text.bodyMedium?.copyWith(
                              color: palette.fg2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: RvmSpacing.md),
                    OutlinedButton.icon(
                      style: StudentButtonStyles.outline(
                        context,
                        size: StudentButtonSize.md,
                      ),
                      onPressed: () =>
                          context.read<JobsBloc>().add(const JobsRetried()),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(l10n.jobsCheckAgain),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _reasonCopy(JobsReason? reason, AppLocalizations l10n) =>
      switch (reason) {
        JobsReason.notLinked => l10n.jobsReasonNotLinked,
        JobsReason.feePending => l10n.jobsReasonFeePending,
        JobsReason.consentMissing => l10n.jobsReasonConsentMissing,
        JobsReason.ageNotConfirmed => l10n.jobsReasonAge,
        JobsReason.accountBlocked => l10n.jobsReasonBlocked,
        JobsReason.notOpenYet => l10n.jobsReasonNotOpen,
        null => l10n.jobsReasonUnknown,
      };

  static String _nextStep(JobsReason? reason, AppLocalizations l10n) =>
      switch (reason) {
        JobsReason.notLinked => l10n.jobsNextNotLinked,
        JobsReason.feePending => l10n.jobsNextFeePending,
        JobsReason.consentMissing => l10n.jobsNextConsentMissing,
        JobsReason.ageNotConfirmed => l10n.jobsNextAge,
        JobsReason.accountBlocked => l10n.jobsNextBlocked,
        JobsReason.notOpenYet => l10n.jobsNextNotOpen,
        null => l10n.jobsNextUnknown,
      };
}
