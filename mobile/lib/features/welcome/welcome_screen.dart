import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/env/student_env.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/photo_block.dart';

/// Where the app lands after the language choice: the hand-drawn rvm-ds@1
/// Welcome (student_app #102). It is dark whatever the app's theme: the
/// whole screen is the shell, with the photo block on top, the words, then
/// Sign in (the one fade), Change language and, in a dev build, the
/// Developer menu.
///
/// It keeps today's words. The design's shop-floor video, its three
/// claims (4 centres, the starting pay, free placement) and their Hindi
/// wait for sign-off (student_app #102); until then the photo block is
/// the plain block with the logo and "Student", and today's three
/// benefits stand where the claims will go.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static final _dark = StudentTheme.dark();
  static final _darkHindi = StudentTheme.dark(devanagari: true);

  /// The photo block (for tests).
  @visibleForTesting
  static const photoKey = ValueKey('welcome-photo');

  @override
  Widget build(BuildContext context) {
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    return Theme(data: hindi ? _darkHindi : _dark, child: const _WelcomeView());
  }
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView();

  /// The screen's sides and the gaps between its parts (space-5).
  static const _side = 20.0;

  /// The widest the content grows on a tablet.
  static const _maxWidth = 560.0;

  /// From this width a screen wider than it is tall sets the photo block
  /// beside the words.
  static const _twoColumns = 560.0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: palette.shell,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              Widget centred(
                Widget child, {
                Alignment alignment = Alignment.topCenter,
              }) => Align(
                alignment: alignment,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: child,
                ),
              );
              // The words, then the footer: at the bottom when there is
              // room, after the words when there is not.
              List<Widget> wordsAndFooter({Widget? photo}) => [
                SliverToBoxAdapter(
                  child: centred(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ?photo,
                        const SizedBox(height: _side),
                        const _Words(),
                      ],
                    ),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: centred(
                    const _Footer(),
                    alignment: Alignment.bottomCenter,
                  ),
                ),
              ];

              // A turned phone or a wide screen: the photo block on the
              // left, the words and the actions beside it, so Sign in is
              // not pushed under a short screen's fold.
              if (constraints.maxWidth >= _twoColumns &&
                  constraints.maxWidth > constraints.maxHeight) {
                final height = constraints.maxHeight - 2 * _side;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          _side,
                          _side,
                          0,
                          _side,
                        ),
                        child: _Photo(height: height),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: CustomScrollView(slivers: wordsAndFooter()),
                    ),
                  ],
                );
              }

              // A phone held upright: the design's block on top. It is 330
              // high on a 390 phone in the design, sized for the video.
              // Until the video is signed off the block is still (no
              // picture), so it is shorter: 234 on a 390 phone, never more
              // than about a third of the height. Sign in and Change
              // language then both show on a common phone without a
              // scroll.
              final width = math.min(constraints.maxWidth, _maxWidth);
              final photo = math
                  .min(width * 0.6, constraints.maxHeight * 0.32)
                  .clamp(96.0, 300.0);
              return CustomScrollView(
                slivers: wordsAndFooter(photo: _Photo(height: photo)),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The photo block, static for now: the logo top left (84 wide) and the
/// product name at its foot, the brand lockup the header used to carry.
// TODO(student_app#102): the silent shop-floor video plays here once it,
// its Hindi and the claims below have sign-off.
class _Photo extends StatelessWidget {
  const _Photo({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return StudentPhotoBlock(
      key: WelcomeScreen.photoKey,
      height: height,
      child: Stack(
        children: [
          const Positioned(
            top: _WelcomeView._side,
            left: _WelcomeView._side,
            child: RvmMark(size: 84),
          ),
          Positioned(
            left: _WelcomeView._side,
            right: _WelcomeView._side,
            bottom: RvmSpacing.md,
            // The name is part of the logo lockup: it shrinks to fit the
            // block rather than wrap or spill at large text.
            height: math.min(40, height / 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.bottomStart,
              child: StudentWordmark(size: 26, color: context.palette.onPhoto),
            ),
          ),
        ],
      ),
    );
  }
}

/// The caption, the headline and the three facts (today's three benefits
/// until the design's claims are signed off).
class _Words extends StatelessWidget {
  const _Words();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final caption = tr(
      context,
      'Learn a trade. Build a career.',
      'एक हुनर सीखें। करियर बनाएँ।',
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _WelcomeView._side),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            // English captions are capitals; Hindi has none.
            hindi ? caption : caption.toUpperCase(),
            style: text.labelSmall?.copyWith(color: palette.shellMuted),
          ),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          Semantics(
            header: true,
            child: HeadlineText(
              l10n.welcomeTitle,
              style: text.displaySmall?.copyWith(color: palette.onShell),
            ),
          ),
          const SizedBox(height: RvmSpacing.md),
          // TODO(student_app#102): the three claims (4 centres, starting
          // pay, free placement) replace these once signed off.
          _Fact(
            icon: Icons.badge_outlined,
            title: tr(context, 'Your admission and fees', 'आपका एडमिशन और फीस'),
            body: tr(
              context,
              'See your course, batch and fee status at a glance.',
              'अपना कोर्स, बैच और फीस की स्थिति एक नज़र में देखें।',
            ),
          ),
          _Fact(
            icon: Icons.calendar_month_outlined,
            title: tr(context, 'Classes and attendance', 'कक्षाएँ और उपस्थिति'),
            body: tr(
              context,
              'Today’s classes, timetable and your attendance record.',
              'आज की कक्षाएँ, समय-सारिणी और आपका उपस्थिति रिकॉर्ड।',
            ),
          ),
          _Fact(
            icon: Icons.work_outline_rounded,
            title: tr(context, 'Jobs and placement', 'नौकरियाँ और प्लेसमेंट'),
            body: tr(
              context,
              'Apply to verified jobs and follow campus drives.',
              'सत्यापित नौकरियों पर आवेदन करें और कैंपस ड्राइव देखें।',
            ),
            last: true,
          ),
        ],
      ),
    );
  }
}

/// One fact on the shell: the orange icon in the shell's grey box, a title
/// and a muted line, split from the next by the shell's hairline (the
/// stats' dividers, laid down the screen so they wrap on a narrow phone).
class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.title,
    required this.body,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: RvmSpacing.sm + 4),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: palette.shellBorder)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.shellSurface2,
              borderRadius: BorderRadius.circular(StudentRadii.md),
            ),
            child: Icon(
              icon,
              size: StudentSizes.iconMd,
              // Orange marks icons on the shell (rvm-ds@1).
              color: palette.accent,
            ),
          ),
          const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.titleSmall?.copyWith(color: palette.onShell),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: text.bodySmall?.copyWith(color: palette.shellMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The footer: the line under the facts, Sign in (the fade, 58, with the
/// arrow), Change language (the outline pill on the shell, a globe) and,
/// in a dev build, the Developer menu as a small text button.
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final isDev = context.read<StudentEnv>().isDev;
    const gap = SizedBox(height: RvmSpacing.sm + RvmSpacing.xs);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _WelcomeView._side,
        _WelcomeView._side,
        _WelcomeView._side,
        RvmSpacing.lg,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.welcomeBody,
            style: text.bodySmall?.copyWith(color: palette.shellMuted),
          ),
          gap,
          StudentFadeButton(
            onPressed: () => context.push(Routes.signIn),
            size: StudentButtonSize.xl,
            icon: Icons.arrow_forward_rounded,
            iconAlignment: IconAlignment.end,
            child: Text(l10n.welcomeSignIn),
          ),
          gap,
          OutlinedButton.icon(
            style: StudentButtonStyles.outlineOnShell(context),
            onPressed: () => context.push(Routes.language),
            icon: const Icon(Icons.language_rounded),
            label: Text(l10n.changeLanguage),
          ),
          gap,
          Text(
            tr(
              context,
              'One mobile number. One code. No password.',
              'एक मोबाइल नंबर। एक कोड। कोई पासवर्ड नहीं।',
            ),
            textAlign: TextAlign.center,
            style: text.labelSmall?.copyWith(color: palette.shellMuted),
          ),
          if (isDev)
            Center(
              child: TextButton(
                // `.btn-text` on the shell takes the shell's text colour.
                style: TextButton.styleFrom(
                  foregroundColor: palette.onShell,
                  textStyle: StudentButtonSize.sm
                      .labelStyle(text)
                      ?.copyWith(decoration: TextDecoration.underline),
                ),
                onPressed: () => context.push(Routes.devMenu),
                child: Text(l10n.openDeveloperMenu),
              ),
            ),
        ],
      ),
    );
  }
}
