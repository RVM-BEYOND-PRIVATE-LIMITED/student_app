import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../widgets/student_cards.dart';
import '../home/home_parts.dart';

/// The More tab (rvm-ds@1 `student.home_shell`, #102): its name as h1 and
/// one list of the Stage 3/4 places, each a row with its icon in a box, a
/// line about it and a chevron (C04). The server's stage and each screen's
/// own API decide what is open; this tab only lists the places.
///
/// The rows follow the design's order with today's words: Timetable, Fees,
/// Attendance, Learning (where the design has Recorded videos, which live
/// in Learning), Complaints, Community, Announcements, Placement. Three
/// rows the design does not draw stay until the design owner says whether
/// they go (#102): Notifications (beside Announcements), Visits and free
/// lectures, and Learning itself. Each line is today's fixed note, not the
/// design's live figures (next class, next due date, this month's
/// attendance, the latest notice), which would cost a request per row.
class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context) {
    final rows = <({IconData icon, String title, String note, String route})>[
      (
        icon: Icons.calendar_month_outlined,
        title: tr(context, 'Timetable', 'समय-सारिणी'),
        note: tr(
          context,
          'This week’s classes, rooms and faculty',
          'इस हफ़्ते की कक्षाएँ, कमरे और फैकल्टी',
        ),
        route: Routes.timetable,
      ),
      (
        icon: Icons.receipt_long_rounded,
        title: tr(context, 'Fees and receipts', 'फीस और रसीदें'),
        note: tr(
          context,
          'See what is due, pay and download receipts',
          'बाकी राशि देखें, भुगतान करें और रसीद डाउनलोड करें',
        ),
        route: Routes.fees,
      ),
      (
        icon: Icons.fact_check_outlined,
        title: tr(context, 'Attendance', 'उपस्थिति'),
        note: tr(
          context,
          'Your class-by-class record and corrections',
          'कक्षा-वार रिकॉर्ड और सुधार',
        ),
        route: Routes.attendance,
      ),
      (
        icon: Icons.play_circle_outline_rounded,
        title: tr(context, 'Learning', 'लर्निंग'),
        note: tr(
          context,
          'Online classes, recordings, quizzes and interviews',
          'ऑनलाइन कक्षाएँ, रिकॉर्डिंग, क्विज़ और इंटरव्यू',
        ),
        route: Routes.learning,
      ),
      (
        icon: Icons.support_agent_rounded,
        title: tr(context, 'Complaints', 'शिकायतें'),
        note: tr(
          context,
          'Raise an issue and follow its reply',
          'समस्या दर्ज करें और उसका जवाब देखें',
        ),
        route: Routes.complaints,
      ),
      (
        icon: Icons.forum_outlined,
        title: tr(context, 'Community', 'समुदाय'),
        note: tr(
          context,
          'Polls, posts and campus conversations',
          'पोल, पोस्ट और कैंपस की बातचीत',
        ),
        route: Routes.community,
      ),
      (
        icon: Icons.campaign_outlined,
        title: tr(context, 'Announcements', 'घोषणाएँ'),
        note: tr(
          context,
          'Notices, holidays and campus updates',
          'सूचनाएँ, छुट्टियाँ और कैंपस अपडेट',
        ),
        route: Routes.announcements,
      ),
      (
        icon: Icons.notifications_outlined,
        title: tr(context, 'Notifications', 'सूचनाएँ'),
        note: tr(
          context,
          'Everything the app has sent you',
          'ऐप ने आपको जो भी भेजा है',
        ),
        route: Routes.notifications,
      ),
      (
        icon: Icons.workspace_premium_outlined,
        title: tr(context, 'Placement and referral', 'प्लेसमेंट और रेफ़रल'),
        note: tr(
          context,
          'Placement proof, payout account and referrals',
          'प्लेसमेंट प्रमाण, भुगतान खाता और रेफ़रल',
        ),
        route: Routes.placement,
      ),
      (
        icon: Icons.explore_outlined,
        title: tr(
          context,
          'Visits and free lectures',
          'विज़िट और मुफ़्त लेक्चर',
        ),
        note: tr(
          context,
          'Book a centre visit or try a free class',
          'सेंटर विज़िट बुक करें या मुफ़्त क्लास आज़माएँ',
        ),
        route: Routes.visitor,
      ),
    ];
    // At large text every row takes one size (StudentModuleTile).
    final titles = [for (final row in rows) row.title];
    final notes = [for (final row in rows) row.note];
    return ListView(
      children: [
        HomeBody(
          children: [
            HomeSection(child: TabHeading(title: context.l10n.tabMore)),
            HomeSection(
              // `.card.tight`: 8 above and below, 16 at the sides with the
              // rows' own 8.
              child: StudentCard(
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
            ),
          ],
        ),
      ],
    );
  }
}
