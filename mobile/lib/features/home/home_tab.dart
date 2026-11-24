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
import '../auth/bloc/auth_bloc.dart';
import 'bloc/home_bloc.dart';

/// Home (student_app #2, items 4 and 12): the two doors for a student who has
/// not linked an admission, the status of a linked one, and the two in-app
/// cards the server sends.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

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
    final today = context.watch<HomeBloc>().state.today;
    if (account == null) return const SizedBox.shrink();
    final unlinked = account.stage == StudentStage.visitor;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.xl,
      ),
      children: [
        if (unlinked) ...[
          const _DoorsHero(),
          const SizedBox(height: RvmSpacing.md),
          const _TwoDoors(),
        ] else ...[
          _StatusCard(account: account),
          const SizedBox(height: RvmSpacing.md),
          if (today != null) ...[
            _AtAGlance(account: account, today: today),
            const SizedBox(height: RvmSpacing.md),
            _TodayCard(today: today),
          ] else
            _AtAGlance(account: account),
          const SizedBox(height: RvmSpacing.md),
          _QuickActions(unlinked: unlinked),
        ],
        const SizedBox(height: RvmSpacing.md),
        const _Cards(),
        const SizedBox(height: RvmSpacing.lg),
        const _ExploreModules(),
      ],
    );
  }
}

class _DoorsHero extends StatelessWidget {
  const _DoorsHero();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return StudentHero(
      eyebrow: tr(context, 'Start here', 'यहाँ से शुरू करें'),
      title: l10n.doorsTitle,
      subtitle: l10n.doorsIntro,
      showMark: true,
    );
  }
}

class _TwoDoors extends StatelessWidget {
  const _TwoDoors();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DoorCard(
          step: '01',
          icon: Icons.receipt_long_rounded,
          title: l10n.doorPaidTitle,
          body: l10n.doorPaidBody,
          action: tr(context, 'Find my admission', 'मेरा एडमिशन खोजें'),
          tone: context.palette.accentDark,
          onTap: () => context.push(Routes.alreadyPaid),
        ),
        const SizedBox(height: RvmSpacing.md),
        _DoorCard(
          step: '02',
          icon: Icons.school_rounded,
          title: l10n.doorJoinTitle,
          body: l10n.doorJoinBody,
          action: tr(context, 'See courses and join', 'कोर्स देखें और जुड़ें'),
          tone: context.palette.info,
          onTap: () => context.push(Routes.joinHolding),
        ),
      ],
    );
  }
}

class _DoorCard extends StatelessWidget {
  const _DoorCard({
    required this.step,
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.tone,
    required this.onTap,
  });

  final String step;
  final IconData icon;
  final String title;
  final String body;
  final String action;
  final Color tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(RvmRadii.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(RvmRadii.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(RvmSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(RvmRadii.lg),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(RvmRadii.md),
                ),
                child: Icon(icon, color: tone, size: 23),
              ),
              const SizedBox(width: RvmSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          step,
                          style: text.labelSmall?.copyWith(
                            color: palette.fg3,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: tone,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(title, style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: text.bodySmall?.copyWith(color: palette.fg2),
                    ),
                    const SizedBox(height: RvmSpacing.sm),
                    Text(
                      action,
                      style: text.labelMedium?.copyWith(
                        color: tone,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.account});

  final StudentAccount account;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final stage = account.stage;
    final feeLine = account.feeFullyPaid ? l10n.homeFeePaid : l10n.homeFeeDue;
    final stageLine = stage == StudentStage.alumni
        ? l10n.homeStageAlumni
        : stage == StudentStage.fullyPaid
        ? l10n.homeStageFullyPaid
        : l10n.homeStageRegistered;
    return StudentHero(
      eyebrow: tr(context, 'RVM Student', 'आरवीएम स्टूडेंट'),
      title: l10n.homeHello,
      subtitle: stageLine,
      trailing: CircleAvatar(
        radius: 24,
        backgroundColor: palette.white.withValues(alpha: 0.12),
        child: Icon(
          stage == StudentStage.alumni
              ? Icons.workspace_premium_rounded
              : Icons.school_rounded,
          color: palette.white,
          size: 24,
        ),
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            account.phoneMasked,
            style: text.labelMedium?.copyWith(
              color: palette.white.withValues(alpha: 0.72),
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: RvmSpacing.sm),
          Wrap(
            spacing: RvmSpacing.sm,
            runSpacing: RvmSpacing.sm,
            children: [
              StudentPill(
                icon: account.feeFullyPaid
                    ? Icons.verified_rounded
                    : Icons.schedule_rounded,
                label: account.feeFullyPaid
                    ? tr(context, 'Fee paid', 'फीस जमा')
                    : tr(context, 'Fee balance', 'फीस बाकी'),
                // Good news is a yellow fill with ink on it; yellow and
                // green are never text. A balance is danger on its tint,
                // which passes in both themes (rvm-ds@1).
                color: account.feeFullyPaid ? palette.onYellow : palette.danger,
                background: account.feeFullyPaid
                    ? palette.yellow
                    : palette.dangerSoft,
              ),
              StudentPill(
                icon: account.linkState == LinkState.linked
                    ? Icons.link_rounded
                    : Icons.link_off_rounded,
                label: switch (account.linkState) {
                  LinkState.linked => tr(
                    context,
                    'Admission linked',
                    'एडमिशन जुड़ा',
                  ),
                  LinkState.requested => tr(
                    context,
                    'Link requested',
                    'लिंक का अनुरोध',
                  ),
                  LinkState.unlinked => tr(context, 'Not linked', 'जुड़ा नहीं'),
                },
                color: palette.navy,
                background: palette.white,
              ),
            ],
          ),
          const SizedBox(height: RvmSpacing.sm),
          Text(
            feeLine,
            style: text.bodySmall?.copyWith(
              color: palette.white.withValues(alpha: 0.82),
            ),
          ),
          if (account.linkState == LinkState.requested) ...[
            const SizedBox(height: 2),
            Text(
              l10n.homeLinkRequested,
              style: text.bodySmall?.copyWith(
                color: palette.white.withValues(alpha: 0.72),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AtAGlance extends StatelessWidget {
  const _AtAGlance({required this.account, this.today});

  final StudentAccount account;
  final Today? today;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final classes = today?.classes ?? const <TodayClass>[];
    final next = classes.isEmpty ? null : classes.first;
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentSectionHeading(
            eyebrow: tr(context, 'At a glance', 'एक नज़र में'),
            title: tr(context, 'Your day', 'आपका दिन'),
          ),
          const SizedBox(height: RvmSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StudentStat(
                icon: Icons.menu_book_rounded,
                value: '${classes.length}',
                label: tr(context, 'classes today', 'आज की कक्षाएँ'),
                tone: palette.accentDark,
              ),
              const SizedBox(width: RvmSpacing.md),
              StudentStat(
                icon: Icons.schedule_rounded,
                value: next == null ? '—' : next.startTime,
                label: tr(context, 'next class', 'अगली कक्षा'),
                tone: palette.info,
              ),
              const SizedBox(width: RvmSpacing.md),
              StudentStat(
                icon: account.feeFullyPaid
                    ? Icons.verified_rounded
                    : Icons.account_balance_wallet_rounded,
                value: account.feeFullyPaid
                    ? tr(context, 'Clear', 'पूरी')
                    : tr(context, 'Due', 'बाकी'),
                label: tr(context, 'course fee', 'कोर्स फीस'),
                tone: account.feeFullyPaid ? palette.fg1 : palette.danger,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.unlinked});

  final bool unlinked;

  @override
  Widget build(BuildContext context) {
    final items = unlinked
        ? <
            ({
              IconData icon,
              String title,
              String detail,
              String route,
              Color tone,
            })
          >[
            (
              icon: Icons.receipt_long_rounded,
              title: tr(context, 'Already paid?', 'पहले से भुगतान?'),
              detail: tr(context, 'Find your admission', 'अपना एडमिशन खोजें'),
              route: Routes.alreadyPaid,
              tone: context.palette.accentDark,
            ),
            (
              icon: Icons.school_rounded,
              title: tr(context, 'Want to join?', 'जुड़ना चाहते हैं?'),
              detail: tr(context, 'Courses and batches', 'कोर्स और बैच'),
              route: Routes.joinHolding,
              tone: context.palette.info,
            ),
            (
              icon: Icons.translate_rounded,
              title: tr(context, 'Language', 'भाषा'),
              detail: tr(context, 'English or हिन्दी', 'English या हिन्दी'),
              route: Routes.language,
              tone: context.palette.accentDark,
            ),
            (
              icon: Icons.explore_outlined,
              title: tr(context, 'Visit a centre', 'सेंटर देखें'),
              detail: tr(
                context,
                'Book a free visit',
                'मुफ़्त विज़िट बुक करें',
              ),
              route: Routes.visitor,
              tone: context.palette.info,
            ),
          ]
        : <
            ({
              IconData icon,
              String title,
              String detail,
              String route,
              Color tone,
            })
          >[
            (
              icon: Icons.receipt_long_rounded,
              title: tr(context, 'Fees and receipts', 'फीस और रसीदें'),
              detail: tr(
                context,
                'Pay and download receipts',
                'भुगतान और रसीद डाउनलोड',
              ),
              route: Routes.fees,
              tone: context.palette.accentDark,
            ),
            (
              icon: Icons.fact_check_outlined,
              title: tr(context, 'Attendance', 'उपस्थिति'),
              detail: tr(context, 'Your class record', 'आपका क्लास रिकॉर्ड'),
              route: Routes.attendance,
              tone: context.palette.accentDark,
            ),
            (
              icon: Icons.calendar_month_outlined,
              title: tr(context, 'Timetable', 'समय-सारिणी'),
              detail: tr(
                context,
                'This week at a glance',
                'इस हफ़्ते का पूरा शेड्यूल',
              ),
              route: Routes.timetable,
              tone: context.palette.info,
            ),
            (
              icon: Icons.notifications_outlined,
              title: tr(context, 'Notifications', 'सूचनाएँ'),
              detail: tr(context, 'Alerts and updates', 'अलर्ट और अपडेट'),
              route: Routes.notifications,
              tone: context.palette.info,
            ),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StudentSectionHeading(
          eyebrow: tr(context, 'Shortcuts', 'शॉर्टकट'),
          title: tr(context, 'Get there faster', 'सीधे पहुँचें'),
        ),
        const SizedBox(height: RvmSpacing.sm + 2),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = RvmSpacing.sm + 2;
            final width = (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final item in items)
                  SizedBox(
                    width: width,
                    child: StudentActionTile(
                      icon: item.icon,
                      title: item.title,
                      detail: item.detail,
                      tone: item.tone,
                      onTap: () => context.push(item.route),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ExploreModules extends StatelessWidget {
  const _ExploreModules();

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
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentSectionHeading(
            eyebrow: tr(context, 'More for you', 'आपके लिए और'),
            title: tr(context, 'Explore', 'खोजें'),
          ),
          const SizedBox(height: RvmSpacing.xs),
          for (final (index, (icon, title, detail, route, tone))
              in items.indexed)
            StudentModuleTile(
              icon: icon,
              title: title,
              detail: detail,
              tone: tone,
              onTap: () => context.push(route),
              showDivider: index < items.length - 1,
            ),
        ],
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        if (state.loading) {
          return Column(
            children: const [
              SkeletonCard(),
              SizedBox(height: RvmSpacing.md),
              SkeletonCard(),
            ],
          );
        }
        if (state.failure != null &&
            state.prompts.isEmpty &&
            state.consentRequests.isEmpty) {
          return StudentErrorState(
            failure: state.failure!,
            onRetry: () => context.read<HomeBloc>().add(const HomeStarted()),
          );
        }
        if (state.prompts.isEmpty && state.consentRequests.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final prompt in state.prompts) ...[
              _PromptCard(prompt: prompt),
              const SizedBox(height: RvmSpacing.md),
            ],
            for (final request in state.consentRequests) ...[
              _ConsentCard(request: request),
              const SizedBox(height: RvmSpacing.md),
            ],
          ],
        );
      },
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.today});

  final Today today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final hold = today.feeHold.onHold;
    if (hold) {
      return StudentCard(
        tint: palette.dangerSoft,
        borderColor: palette.danger.withValues(alpha: 0.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_outline_rounded, color: palette.danger),
                const SizedBox(width: RvmSpacing.sm),
                Expanded(
                  child: Text(l10n.todayFeeHold, style: text.titleSmall),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.todayFeeHoldBody,
              style: text.bodyMedium?.copyWith(color: palette.fg2),
            ),
            const SizedBox(height: RvmSpacing.sm),
            FilledButton(
              onPressed: () => context.push(Routes.fees),
              child: Text(l10n.todayPayFees),
            ),
          ],
        ),
      );
    }
    if (today.classes.isEmpty) {
      return StudentCard(
        child: Row(
          children: [
            Icon(Icons.event_available_rounded, color: palette.fg3),
            const SizedBox(width: RvmSpacing.sm),
            Expanded(
              child: Text(
                l10n.todayNoClasses,
                style: text.bodyMedium?.copyWith(color: palette.fg2),
              ),
            ),
          ],
        ),
      );
    }
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentSectionHeading(
            eyebrow: tr(context, 'Today', 'आज'),
            title: l10n.todayTitle,
            action: TextButton(
              onPressed: () => context.push(Routes.timetable),
              child: Text(tr(context, 'Timetable', 'समय-सारिणी')),
            ),
          ),
          const SizedBox(height: RvmSpacing.sm),
          for (var i = 0; i < today.classes.length; i++)
            _ClassRow(
              session: today.classes[i],
              last: i == today.classes.length - 1,
            ),
        ],
      ),
    );
  }
}

class _ClassRow extends StatelessWidget {
  const _ClassRow({required this.session, required this.last});

  final TodayClass session;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 5),
                decoration: BoxDecoration(
                  color: palette.accent,
                  shape: BoxShape.circle,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 1.4,
                    color: palette.border,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                  ),
                ),
            ],
          ),
          const SizedBox(width: RvmSpacing.sm + 2),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : RvmSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${session.startTime} – ${session.endTime}',
                    style: text.labelMedium?.copyWith(
                      color: palette.accentDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    session.courses.isEmpty
                        ? tr(context, 'Class', 'कक्षा')
                        : session.courses.join(', '),
                    style: text.titleSmall,
                  ),
                  if (session.facultyName != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      tr(
                        context,
                        'with ${session.facultyName}',
                        '${session.facultyName} के साथ',
                      ),
                      style: text.bodySmall?.copyWith(color: palette.fg2),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.prompt});

  final PlacementPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return StudentCard(
      tint: palette.accentSoft,
      borderColor: palette.accent.withValues(alpha: 0.30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium_rounded, color: palette.accentDark),
              const SizedBox(width: RvmSpacing.sm),
              Expanded(
                child: Text(l10n.proofPromptTitle, style: text.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: RvmSpacing.xs),
          Text(
            l10n.proofPromptBody(prompt.companyName, prompt.jobTitle),
            style: text.bodyMedium?.copyWith(color: palette.fg2),
          ),
          const SizedBox(height: RvmSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => context.push(Routes.placement, extra: true),
                  child: Text(l10n.proofUpload),
                ),
              ),
              const SizedBox(width: RvmSpacing.sm),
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

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({required this.request});

  final ConsentRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final bloc = context.read<HomeBloc>();
    return StudentCard(
      tint: palette.infoSoft,
      borderColor: palette.info.withValues(alpha: 0.30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.privacy_tip_outlined, color: palette.info),
              const SizedBox(width: RvmSpacing.sm),
              Expanded(
                child: Text(l10n.consentQuestionTitle, style: text.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: RvmSpacing.xs),
          Text(
            request.question,
            style: text.bodyMedium?.copyWith(color: palette.fg2),
          ),
          const SizedBox(height: RvmSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () =>
                      bloc.add(HomeConsentAnswered(id: request.id, yes: true)),
                  child: Text(l10n.answerYes),
                ),
              ),
              const SizedBox(width: RvmSpacing.sm),
              Expanded(
                child: OutlinedButton(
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
