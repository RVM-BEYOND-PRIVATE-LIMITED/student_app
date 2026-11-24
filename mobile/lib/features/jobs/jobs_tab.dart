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
import '../../theme/student_tokens.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import 'bloc/jobs_bloc.dart';

/// The Jobs tab (student_app #2, items 7, 8 and 11). The gate is asked on
/// every open; a closed answer says why and the next step, and no hand-off is
/// requested. An open answer asks for the one-minute link and loads it in the
/// in-app web view; the link is never stored, logged or shown.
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
        if (state.loading) return const SkeletonList(count: 3);
        if (state.failure != null && state.access == null) {
          return StudentErrorState(
            failure: state.failure!,
            onRetry: () => context.read<JobsBloc>().add(const JobsRetried()),
          );
        }
        final access = state.access;
        if (access == null) return const SizedBox.shrink();
        if (!access.allowed) {
          return _Closed(access: access);
        }
        return _Allowed(
          header: state.header,
          requesting: state.requesting,
          failure: state.failure,
        );
      },
    );
  }
}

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
    final palette = context.palette;
    final h = header;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.xl,
      ),
      children: [
        StudentHero(
          eyebrow: tr(context, 'Placement', 'प्लेसमेंट'),
          title: h?.title.isNotEmpty == true ? h!.title : l10n.jobsOpenTitle,
          subtitle: h?.subtitle ?? l10n.jobsOpenBody,
          showMark: true,
          footer: Wrap(
            spacing: RvmSpacing.sm,
            runSpacing: RvmSpacing.sm,
            children: [
              StudentPill(
                icon: Icons.check_circle_rounded,
                label: tr(context, 'Full access', 'पूरा एक्सेस'),
                // Good news is a yellow fill with ink on it (rvm-ds@1).
                color: palette.onYellow,
                background: palette.yellow,
              ),
              StudentPill(
                icon: Icons.login_rounded,
                label: tr(context, 'Already signed in', 'पहले से साइन इन'),
                color: palette.navy,
                background: palette.white,
              ),
            ],
          ),
        ),
        if (h != null && h.logos.isNotEmpty) ...[
          const SizedBox(height: RvmSpacing.md),
          StudentCard(
            child: Row(
              children: [
                for (final logo in h.logos) ...[
                  _Logo(logo: logo),
                  const SizedBox(width: RvmSpacing.sm),
                ],
                const Spacer(),
                Text(
                  tr(context, 'Powered by BadaBhai', 'BadaBhai द्वारा'),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: palette.fg2),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: RvmSpacing.md),
        StudentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StudentSectionHeading(
                eyebrow: tr(context, 'Inside Jobs', 'जॉब्स के अंदर'),
                title: tr(context, 'What you can do', 'आप क्या कर सकते हैं'),
              ),
              const SizedBox(height: RvmSpacing.sm),
              const _Benefit(
                icon: Icons.search_rounded,
                titleEn: 'Search and apply to verified jobs',
                titleHi: 'सत्यापित नौकरियाँ खोजें और आवेदन करें',
                bodyEn:
                    'Companies on BadaBhai post their openings for RVM students.',
                bodyHi:
                    'BadaBhai की कंपनियाँ RVM छात्रों के लिए अपनी नौकरियाँ डालती हैं।',
              ),
              const _Benefit(
                icon: Icons.event_available_rounded,
                titleEn: 'See campus drives for your branch',
                titleHi: 'अपनी ब्रांच की कैंपस ड्राइव देखें',
                bodyEn:
                    'Placement drives appear here with the company and date.',
                bodyHi:
                    'प्लेसमेंट ड्राइव यहाँ कंपनी और तारीख के साथ दिखती हैं।',
              ),
              const _Benefit(
                icon: Icons.track_changes_rounded,
                titleEn: 'Track every application',
                titleHi: 'हर आवेदन पर नज़र रखें',
                bodyEn: 'Your applications and their status stay in one place.',
                bodyHi: 'आपके आवेदन और उनकी स्थिति एक ही जगह रहती है।',
              ),
            ],
          ),
        ),
        if (failure != null) ...[
          const SizedBox(height: RvmSpacing.md),
          Text(
            failureLine(failure!, l10n),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: palette.danger),
          ),
        ],
        const SizedBox(height: RvmSpacing.lg),
        FilledButton.icon(
          onPressed: requesting
              ? null
              : () =>
                    context.read<JobsBloc>().add(const JobsHandoffRequested()),
          icon: requesting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.open_in_new_rounded),
          label: Text(l10n.jobsOpenButton),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
        const SizedBox(height: RvmSpacing.sm),
        Text(
          tr(
            context,
            'Opens inside the app. You stay signed in and do not need another password.',
            'ऐप के अंदर खुलेगा। आप साइन इन रहेंगे और दूसरा पासवर्ड नहीं चाहिए।',
          ),
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: palette.fg2),
        ),
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.icon,
    required this.titleEn,
    required this.titleHi,
    required this.bodyEn,
    required this.bodyHi,
  });

  final IconData icon;
  final String titleEn;
  final String titleHi;
  final String bodyEn;
  final String bodyHi;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: RvmSpacing.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.successSoft,
              borderRadius: BorderRadius.circular(RvmRadii.xs + 2),
            ),
            child: Icon(icon, size: 18, color: palette.fg1),
          ),
          const SizedBox(width: RvmSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(context, titleEn, titleHi), style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  tr(context, bodyEn, bodyHi),
                  style: text.bodySmall?.copyWith(color: palette.fg2),
                ),
              ],
            ),
          ),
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
      width: 36,
      height: 36,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.palette.surface2,
        borderRadius: BorderRadius.circular(RvmRadii.xs + 2),
      ),
      child: Image.network(
        uri.toString(),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Icon(Icons.business_rounded, size: 24),
      ),
    );
  }
}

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
      padding: const EdgeInsets.fromLTRB(
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.xl,
      ),
      children: [
        StudentHero(
          eyebrow: tr(context, 'Placement', 'प्लेसमेंट'),
          title: l10n.jobsOpenTitle,
          subtitle: tr(
            context,
            'One check stands between you and the jobs feed.',
            'नौकरियों की सूची से पहले एक जाँच बाकी है।',
          ),
          showMark: true,
        ),
        const SizedBox(height: RvmSpacing.md),
        StudentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.warningSoft,
                      borderRadius: BorderRadius.circular(RvmRadii.md),
                    ),
                    child: Icon(Icons.lock_outline_rounded, color: palette.fg1),
                  ),
                  const SizedBox(width: RvmSpacing.sm + 2),
                  Expanded(
                    child: Text(l10n.jobsClosedTitle, style: text.titleLarge),
                  ),
                ],
              ),
              const SizedBox(height: RvmSpacing.sm),
              Text(
                _reasonCopy(reason, l10n),
                style: text.bodyMedium?.copyWith(color: palette.fg2),
              ),
              if (access.reasons.length > 1) ...[
                const SizedBox(height: RvmSpacing.sm),
                for (final other in access.reasons.where((r) => r != reason))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.circle, size: 6, color: palette.fg3),
                        const SizedBox(width: RvmSpacing.sm),
                        Expanded(
                          child: Text(
                            _reasonCopy(other, l10n),
                            style: text.bodySmall?.copyWith(color: palette.fg2),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: RvmSpacing.md),
              Container(
                padding: const EdgeInsets.all(RvmSpacing.sm + 4),
                decoration: BoxDecoration(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(RvmRadii.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.jobsClosedNext, style: text.titleSmall),
                    const SizedBox(height: 4),
                    Text(
                      _nextStep(reason, l10n),
                      style: text.bodyMedium?.copyWith(color: palette.fg2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: RvmSpacing.md),
              OutlinedButton.icon(
                onPressed: () =>
                    context.read<JobsBloc>().add(const JobsRetried()),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n.jobsCheckAgain),
              ),
            ],
          ),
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
