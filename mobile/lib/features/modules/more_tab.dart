import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/student_cards.dart';

/// The Stage 3/4 entry points. The server's stage and each screen's own API
/// decide what is open; this tab only lists the places.
class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final groups = <({String title, String note, List<_Module> modules})>[
      (
        title: tr(context, 'Fees and records', 'फीस और रिकॉर्ड'),
        note: tr(
          context,
          'Payments, attendance and your class schedule',
          'भुगतान, उपस्थिति और कक्षा का शेड्यूल',
        ),
        modules: [
          _Module(
            Icons.receipt_long_rounded,
            tr(context, 'Fees and receipts', 'फीस और रसीदें'),
            tr(
              context,
              'See what is due, pay and download receipts',
              'बाकी राशि देखें, भुगतान करें और रसीद डाउनलोड करें',
            ),
            Routes.fees,
            palette.accentDark,
          ),
          _Module(
            Icons.fact_check_outlined,
            tr(context, 'Attendance', 'उपस्थिति'),
            tr(
              context,
              'Your class-by-class record and corrections',
              'कक्षा-वार रिकॉर्ड और सुधार',
            ),
            Routes.attendance,
            palette.accentDark,
          ),
          _Module(
            Icons.calendar_month_outlined,
            tr(context, 'Timetable', 'समय-सारिणी'),
            tr(
              context,
              'This week’s classes, rooms and faculty',
              'इस हफ़्ते की कक्षाएँ, कमरे और फैकल्टी',
            ),
            Routes.timetable,
            palette.info,
          ),
        ],
      ),
      (
        title: tr(context, 'Stay informed', 'जानकारी पाएँ'),
        note: tr(
          context,
          'Notices from your centre and the app',
          'आपके सेंटर और ऐप से सूचनाएँ',
        ),
        modules: [
          _Module(
            Icons.campaign_outlined,
            tr(context, 'Announcements', 'घोषणाएँ'),
            tr(
              context,
              'Notices, holidays and campus updates',
              'सूचनाएँ, छुट्टियाँ और कैंपस अपडेट',
            ),
            Routes.announcements,
            palette.info,
          ),
          _Module(
            Icons.notifications_outlined,
            tr(context, 'Notifications', 'सूचनाएँ'),
            tr(
              context,
              'Everything the app has sent you',
              'ऐप ने आपको जो भी भेजा है',
            ),
            Routes.notifications,
            palette.accentDark,
          ),
        ],
      ),
      (
        title: tr(context, 'Support and community', 'सहायता और समुदाय'),
        note: tr(
          context,
          'Get help and stay connected',
          'मदद लें और जुड़े रहें',
        ),
        modules: [
          _Module(
            Icons.support_agent_rounded,
            tr(context, 'Complaints', 'शिकायतें'),
            tr(
              context,
              'Raise an issue and follow its reply',
              'समस्या दर्ज करें और उसका जवाब देखें',
            ),
            Routes.complaints,
            palette.danger,
          ),
          _Module(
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
          _Module(
            Icons.explore_outlined,
            tr(context, 'Visits and free lectures', 'विज़िट और मुफ़्त लेक्चर'),
            tr(
              context,
              'Book a centre visit or try a free class',
              'सेंटर विज़िट बुक करें या मुफ़्त क्लास आज़माएँ',
            ),
            Routes.visitor,
            palette.accentDark,
          ),
        ],
      ),
      (
        title: tr(context, 'Career and learning', 'करियर और लर्निंग'),
        note: tr(
          context,
          'Your next step after the course',
          'कोर्स के बाद आपका अगला कदम',
        ),
        modules: [
          _Module(
            Icons.workspace_premium_outlined,
            tr(context, 'Placement and referral', 'प्लेसमेंट और रेफ़रल'),
            tr(
              context,
              'Placement proof, payout account and referrals',
              'प्लेसमेंट प्रमाण, भुगतान खाता और रेफ़रल',
            ),
            Routes.placement,
            palette.accentDark,
          ),
          _Module(
            Icons.play_circle_outline_rounded,
            tr(context, 'Learning', 'लर्निंग'),
            tr(
              context,
              'Online classes, recordings, quizzes and interviews',
              'ऑनलाइन कक्षाएँ, रिकॉर्डिंग, क्विज़ और इंटरव्यू',
            ),
            Routes.learning,
            palette.accentDark,
          ),
        ],
      ),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StudentHero(
            eyebrow: tr(context, 'Campus services', 'कैंपस सेवाएँ'),
            title: tr(context, 'Everything in one place', 'सब कुछ एक जगह'),
            subtitle: tr(
              context,
              'Fees, classes, support and your career — choose where to go.',
              'फीस, कक्षाएँ, सहायता और करियर — जहाँ जाना है चुनें।',
            ),
          ),
          for (final group in groups) ...[
            const SizedBox(height: RvmSpacing.lg),
            StudentSectionHeading(title: group.title),
            const SizedBox(height: 2),
            Text(
              group.note,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: palette.fg2),
            ),
            const SizedBox(height: RvmSpacing.sm),
            StudentCard(
              padding: const EdgeInsets.symmetric(
                horizontal: RvmSpacing.sm,
                vertical: RvmSpacing.xs,
              ),
              child: Column(
                children: [
                  for (final module in group.modules)
                    StudentModuleTile(
                      icon: module.icon,
                      title: module.title,
                      detail: module.detail,
                      tone: module.tone,
                      onTap: () => context.push(module.route),
                      showDivider: module != group.modules.last,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Module {
  const _Module(this.icon, this.title, this.detail, this.route, this.tone);

  final IconData icon;
  final String title;
  final String detail;
  final String route;
  final Color tone;
}
