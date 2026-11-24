import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/brand_mark.dart';
import '../auth/bloc/auth_bloc.dart';
import '../jobs/jobs_tab.dart';
import '../modules/more_tab.dart';
import '../profile/profile_tab.dart';
import 'home_tab.dart';

/// The signed-in shell (student_app #2, item 6): Home, Jobs, More and Profile.
/// The server's stage decides what each tab says; the Alumni label comes
/// from `Me.is_alumni`.
///
/// Only the selected tab is built, so the Jobs gate runs again every time
/// the tab opens, as the contract asks.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _eyebrows = <String>[
    'Your campus',
    'Placement',
    'Explore',
    'Account',
  ];
  static const _hiEyebrows = <String>[
    'आपका कैंपस',
    'प्लेसमेंट',
    'खोजें',
    'खाता',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final alumni = context.select(
      (AuthBloc bloc) => bloc.state.account?.isAlumni ?? false,
    );
    final titles = [l10n.tabHome, l10n.tabJobs, l10n.tabMore, l10n.tabProfile];
    final subtitles = [
      tr(
        context,
        'Classes, fees and everything due today',
        'कक्षाएँ, फीस और आज के काम',
      ),
      tr(
        context,
        'See jobs and campus drives open to you',
        'अपने लिए खुली नौकरियाँ और कैंपस ड्राइव',
      ),
      tr(
        context,
        'All your campus services in one place',
        'आपकी सभी कैंपस सेवाएँ एक जगह',
      ),
      tr(
        context,
        'Your details, language and preferences',
        'आपकी जानकारी, भाषा और पसंद',
      ),
    ];
    return Scaffold(
      body: Column(
        children: [
          _ShellHeader(
            eyebrow: tr(context, _eyebrows[_index], _hiEyebrows[_index]),
            title: titles[_index],
            subtitle: subtitles[_index],
            alumni: alumni,
            alumniLabel: l10n.alumniLabel,
          ),
          Expanded(
            child: switch (_index) {
              1 => const JobsTab(),
              2 => const MoreTab(),
              3 => const ProfileTab(),
              _ => const HomeTab(),
            },
          ),
        ],
      ),
      bottomNavigationBar: _StudentNavigation(
        index: _index,
        onSelected: (index) => setState(() => _index = index),
      ),
    );
  }
}

class _ShellHeader extends StatelessWidget {
  const _ShellHeader({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.alumni,
    required this.alumniLabel,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final bool alumni;
  final String alumniLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(RvmRadii.xl + 6),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.headerGradient,
          ),
        ),
        child: CustomPaint(
          painter: GridPaperPainter(color: palette.headerGrid, gap: 28),
          child: SizedBox(
            width: double.infinity,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  RvmSpacing.lg,
                  RvmSpacing.md,
                  RvmSpacing.lg,
                  RvmSpacing.lg + 4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const RvmMark(size: 44),
                        const SizedBox(width: RvmSpacing.sm + 2),
                        Expanded(
                          child: Text(
                            context.l10n.appTitle,
                            style: text.titleSmall?.copyWith(
                              color: palette.white,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        if (alumni)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: RvmSpacing.sm,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(
                                RvmRadii.xs + 4,
                              ),
                              border: Border.all(
                                color: palette.white.withValues(alpha: 0.20),
                              ),
                            ),
                            child: Text(
                              alumniLabel,
                              style: text.labelSmall?.copyWith(
                                color: palette.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: RvmSpacing.lg),
                    Text(
                      eyebrow.toUpperCase(),
                      style: text.labelSmall?.copyWith(
                        color: palette.white.withValues(alpha: 0.66),
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: text.headlineMedium?.copyWith(
                        color: palette.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(
                        color: palette.white.withValues(alpha: 0.76),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentNavigation extends StatelessWidget {
  const _StudentNavigation({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: palette.surface,
            surfaceTintColor: Colors.transparent,
            indicatorColor: palette.accentTint,
            height: 66,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => Theme.of(context).textTheme.labelSmall?.copyWith(
                color: states.contains(WidgetState.selected)
                    ? palette.accentDark
                    : palette.fg2,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                size: 23,
                color: states.contains(WidgetState.selected)
                    ? palette.accentDark
                    : palette.fg2,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: onSelected,
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home_rounded),
                label: l10n.tabHome,
              ),
              NavigationDestination(
                icon: const Icon(Icons.work_outline_rounded),
                selectedIcon: const Icon(Icons.work_rounded),
                label: l10n.tabJobs,
              ),
              NavigationDestination(
                icon: const Icon(Icons.grid_view_outlined),
                selectedIcon: const Icon(Icons.grid_view_rounded),
                label: l10n.tabMore,
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline_rounded),
                selectedIcon: const Icon(Icons.person_rounded),
                label: l10n.tabProfile,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
