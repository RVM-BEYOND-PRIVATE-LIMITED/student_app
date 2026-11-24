import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/env/student_env.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/student_cards.dart';

/// Where the app lands after the language choice, until sign-in
/// (student_app #2) takes this place. It says so plainly, offers the
/// language switch, and in a dev build the Developer menu.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final isDev = context.read<StudentEnv>().isDev;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Column(
          children: [
            const _Header(),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    RvmSpacing.lg,
                    RvmSpacing.lg,
                    RvmSpacing.lg,
                    RvmSpacing.xl,
                  ),
                  children: [
                    Text(l10n.welcomeTitle, style: text.headlineMedium),
                    const SizedBox(height: RvmSpacing.sm),
                    Text(
                      l10n.welcomeBody,
                      style: text.bodyLarge?.copyWith(color: palette.fg2),
                    ),
                    const SizedBox(height: RvmSpacing.lg),
                    StudentCard(
                      child: Column(
                        children: [
                          _Benefit(
                            icon: Icons.badge_outlined,
                            title: tr(
                              context,
                              'Your admission and fees',
                              'आपका एडमिशन और फीस',
                            ),
                            body: tr(
                              context,
                              'See your course, batch and fee status at a glance.',
                              'अपना कोर्स, बैच और फीस की स्थिति एक नज़र में देखें।',
                            ),
                          ),
                          const SizedBox(height: RvmSpacing.sm + 2),
                          _Benefit(
                            icon: Icons.calendar_month_outlined,
                            title: tr(
                              context,
                              'Classes and attendance',
                              'कक्षाएँ और उपस्थिति',
                            ),
                            body: tr(
                              context,
                              'Today’s classes, timetable and your attendance record.',
                              'आज की कक्षाएँ, समय-सारिणी और आपका उपस्थिति रिकॉर्ड।',
                            ),
                          ),
                          const SizedBox(height: RvmSpacing.sm + 2),
                          _Benefit(
                            icon: Icons.work_outline_rounded,
                            title: tr(
                              context,
                              'Jobs and placement',
                              'नौकरियाँ और प्लेसमेंट',
                            ),
                            body: tr(
                              context,
                              'Apply to verified jobs and follow campus drives.',
                              'सत्यापित नौकरियों पर आवेदन करें और कैंपस ड्राइव देखें।',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: RvmSpacing.lg),
                    FilledButton(
                      onPressed: () => context.push(Routes.signIn),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: Text(l10n.welcomeSignIn),
                    ),
                    const SizedBox(height: RvmSpacing.sm + 2),
                    OutlinedButton.icon(
                      onPressed: () => context.push(Routes.language),
                      icon: const Icon(Icons.translate_rounded, size: 20),
                      label: Text(l10n.changeLanguage),
                    ),
                    const SizedBox(height: RvmSpacing.sm + 4),
                    Text(
                      tr(
                        context,
                        'One mobile number. One code. No password.',
                        'एक मोबाइल नंबर। एक कोड। कोई पासवर्ड नहीं।',
                      ),
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(color: palette.fg3),
                    ),
                    if (isDev) ...[
                      const SizedBox(height: RvmSpacing.sm),
                      TextButton.icon(
                        onPressed: () => context.push(Routes.devMenu),
                        icon: const Icon(
                          Icons.developer_mode_rounded,
                          size: 20,
                        ),
                        label: Text(l10n.openDeveloperMenu),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: palette.accentSoft,
            borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
          ),
          child: Icon(icon, size: 20, color: palette.accentDark),
        ),
        const SizedBox(width: RvmSpacing.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.titleSmall),
              const SizedBox(height: 2),
              Text(body, style: text.bodySmall?.copyWith(color: palette.fg2)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The Ironwood header with the faint grid, the rvm mark and the product name.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.headerGradient,
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(RvmRadii.xl + 6),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(RvmRadii.xl + 6),
        ),
        child: CustomPaint(
          painter: GridPaperPainter(color: palette.headerGrid, gap: 24),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                RvmSpacing.lg,
                RvmSpacing.lg,
                RvmSpacing.lg,
                RvmSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const RvmMark(size: 88),
                  const SizedBox(height: RvmSpacing.md),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: const StudentWordmark(size: 26),
                  ),
                  const SizedBox(height: RvmSpacing.sm),
                  Text(
                    tr(
                      context,
                      'Learn a trade. Build a career.',
                      'एक हुनर सीखें। करियर बनाएँ।',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.white.withValues(alpha: 0.78),
                    ),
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
