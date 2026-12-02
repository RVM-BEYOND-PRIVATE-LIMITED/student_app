import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/student_cards.dart';
import '../home/home_parts.dart';

/// The More tab (Pack 03 `student.more`): the one jobs door at the top and
/// every module in four groups, each a row with its icon, a line about it
/// and a chevron: Classes, Learning, Rewards and Help.
///
/// A row's line is a short fixed note, not the pack's live figure (next
/// class, amount due, this month's attendance), which would cost a request
/// per row.
class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context) {
    final classes = <_MoreRow>[
      _MoreRow(
        icon: Icons.calendar_month_outlined,
        title: tr(context, 'Timetable', 'समय-सारिणी'),
        note: tr(
          context,
          'This week’s classes and rooms',
          'इस हफ़्ते की कक्षाएँ और कमरे',
        ),
        route: Routes.timetable,
      ),
      _MoreRow(
        icon: Icons.check_circle_outline_rounded,
        title: tr(context, 'Attendance', 'उपस्थिति'),
        note: tr(context, 'Your class-by-class record', 'कक्षा-वार रिकॉर्ड'),
        route: Routes.attendance,
      ),
      _MoreRow(
        icon: Icons.campaign_outlined,
        title: tr(context, 'Notices', 'सूचनाएँ'),
        note: tr(context, 'News from your centre', 'आपके सेंटर की ख़बरें'),
        route: Routes.announcements,
      ),
      _MoreRow(
        icon: Icons.receipt_long_rounded,
        title: tr(context, 'Fees', 'फीस'),
        note: tr(
          context,
          'What is due and your receipts',
          'बाकी राशि और आपकी रसीदें',
        ),
        route: Routes.fees,
      ),
    ];
    final learning = <_MoreRow>[
      _MoreRow(
        icon: Icons.videocam_outlined,
        title: tr(context, 'Videos', 'वीडियो'),
        note: tr(
          context,
          'Recorded classes and course videos',
          'रिकॉर्डेड कक्षाएँ और कोर्स वीडियो',
        ),
        route: Routes.learning,
      ),
      _MoreRow(
        icon: Icons.bar_chart_rounded,
        title: tr(context, 'Test marks', 'टेस्ट अंक'),
        note: tr(
          context,
          'Each module and course score',
          'हर मॉड्यूल और कोर्स स्कोर',
        ),
        route: Routes.testMarks,
      ),
      _MoreRow(
        icon: Icons.article_outlined,
        title: tr(context, 'Interview prep', 'इंटरव्यू तैयारी'),
        note: tr(context, 'Packs and mock quizzes', 'पैक और मॉक क्विज़'),
        route: Routes.interviewPrep,
      ),
    ];
    final rewards = <_MoreRow>[
      _MoreRow(
        icon: Icons.stars_outlined,
        title: tr(context, 'Coins', 'कॉइन'),
        note: tr(
          context,
          'Your points, streak and this week’s rank',
          'आपके अंक, स्ट्रीक और इस हफ़्ते की रैंक',
        ),
        route: Routes.coins,
      ),
      _MoreRow(
        icon: Icons.business_center_outlined,
        title: tr(context, 'Placement and cash back', 'प्लेसमेंट और कैश बैक'),
        note: tr(
          context,
          '₹1,000 per verified job',
          'सत्यापित नौकरी पर ₹1,000',
        ),
        route: Routes.placement,
      ),
      _MoreRow(
        icon: Icons.card_giftcard_rounded,
        title: tr(context, 'Refer and earn', 'रेफ़र करें और कमाएँ'),
        note: tr(context, 'Your code and friends', 'आपका कोड और दोस्त'),
        route: Routes.referral,
      ),
    ];
    final help = <_MoreRow>[
      _MoreRow(
        icon: Icons.help_outline_rounded,
        title: tr(context, 'Complaints', 'शिकायतें'),
        note: tr(
          context,
          'Raise an issue and follow its reply',
          'समस्या दर्ज करें और जवाब देखें',
        ),
        route: Routes.complaints,
      ),
      _MoreRow(
        icon: Icons.notifications_none_rounded,
        title: tr(context, 'Notifications', 'सूचनाएँ'),
        note: tr(
          context,
          'Everything the app has sent you',
          'ऐप ने आपको जो भेजा है',
        ),
        route: Routes.notifications,
      ),
      _MoreRow(
        icon: Icons.grid_view_rounded,
        title: tr(context, 'All courses', 'सभी कोर्स'),
        note: tr(context, 'Prices and next batches', 'कीमतें और अगले बैच'),
        route: Routes.courses,
      ),
    ];
    final groups = <(String, List<_MoreRow>)>[
      (tr(context, 'Classes', 'कक्षाएँ'), classes),
      (tr(context, 'Learning', 'लर्निंग'), learning),
      (tr(context, 'Rewards', 'इनाम'), rewards),
      (tr(context, 'Help', 'मदद'), help),
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: RvmSpacing.md),
      children: [
        HomeBody(
          children: [
            const HomeSection(child: BadaBhaiCard()),
            for (final (heading, rows) in groups)
              HomeSection(
                child: _MoreGroup(heading: heading, rows: rows),
              ),
          ],
        ),
      ],
    );
  }
}

/// One row of More: its icon, title, note and the place it opens.
class _MoreRow {
  const _MoreRow({
    required this.icon,
    required this.title,
    required this.note,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String note;
  final String route;
}

/// A titled group of rows in one soft grey card, as the pack draws More.
class _MoreGroup extends StatelessWidget {
  const _MoreGroup({required this.heading, required this.rows});

  final String heading;
  final List<_MoreRow> rows;

  @override
  Widget build(BuildContext context) {
    final titles = [for (final row in rows) row.title];
    final notes = [for (final row in rows) row.note];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(heading, style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
        StudentCard(
          padding: const EdgeInsets.all(RvmSpacing.sm),
          child: Column(
            children: [
              for (final (i, row) in rows.indexed)
                StudentModuleTile(
                  icon: row.icon,
                  title: row.title,
                  detail: row.note,
                  onTap: () => context.push(row.route),
                  showDivider: i < rows.length - 1,
                  fitTitlesWith: titles,
                  fitDetailsWith: notes,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The one small jobs door (Pack 03: "Bada Bhai se miliye"): a dark card
/// with the bag in its box, the title and the line about when it opens, and
/// a lock at the end. It opens the same gate on every stage; the gate asks
/// the server whether the student may go in.
class BadaBhaiCard extends StatelessWidget {
  const BadaBhaiCard({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Material(
      color: palette.shell,
      borderRadius: BorderRadius.circular(StudentRadii.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.jobs),
        child: Padding(
          padding: const EdgeInsets.all(RvmSpacing.md),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.shellSurface2,
                  borderRadius: BorderRadius.circular(StudentRadii.md),
                ),
                child: Icon(
                  Icons.work_outline_rounded,
                  color: palette.accent,
                  size: StudentSizes.iconLg,
                ),
              ),
              const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'Bada Bhai se miliye', 'बड़ा भाई से मिलिए'),
                      style: text.titleMedium?.copyWith(color: palette.onShell),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(
                        context,
                        'Opens when your full fee is paid',
                        'पूरी फीस जमा होने पर खुलेगा',
                      ),
                      style: text.bodySmall?.copyWith(
                        color: palette.shellMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: RvmSpacing.sm),
              Icon(
                Icons.lock_outline_rounded,
                color: palette.onShell,
                size: StudentSizes.iconMd,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
