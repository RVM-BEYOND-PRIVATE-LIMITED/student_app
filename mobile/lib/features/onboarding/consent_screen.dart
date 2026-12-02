import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_page.dart';
import '../auth/bloc/auth_bloc.dart';
import 'bloc/consent_bloc.dart';

/// The 18+ tick and the server's consent lines, shown once after the first
/// sign-in and again whenever the required line is missing (student_app #2,
/// item 2). Nothing is hard-coded: the text and its version come from
/// `/v1/consent-texts`, and the app sends back the versions it showed.
///
/// The rvm-ds@1 template look (#102): the intro line, each tick as a check
/// row in its own card (what it is at 700, the line under it, the box at
/// the end; the whole row ticks), and Continue as the screen's one fade.
/// Grey blocks while the lines load.
class ConsentScreen extends StatelessWidget {
  const ConsentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.select((AuthBloc bloc) => bloc.state.account);
    if (account == null) return const SizedBox.shrink();
    return BlocProvider<ConsentBloc>(
      create: (_) => ConsentBloc(getIt<StudentApi>())
        ..add(
          ConsentStarted(
            language: Localizations.localeOf(context).languageCode,
            account: account,
          ),
        ),
      child: const _ConsentView(),
    );
  }
}

class _ConsentView extends StatelessWidget {
  const _ConsentView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return BlocListener<ConsentBloc, ConsentState>(
      listenWhen: (p, c) => c.savedAccount != null && p.savedAccount == null,
      listener: (context, state) {
        context.read<AuthBloc>().add(AuthAccountUpdated(state.savedAccount!));
      },
      child: BlocBuilder<ConsentBloc, ConsentState>(
        builder: (context, state) {
          final bloc = context.read<ConsentBloc>();
          final shareProfile = state.shareProfileText;
          final marketing = state.marketingText;
          // The ticks are one list: at large text they share one size.
          final titles = [
            l10n.consentAgeTitle,
            if (shareProfile != null) l10n.consentRequired,
            if (marketing != null) l10n.consentOptional,
          ];
          final lines = [
            l10n.consentAgeBody,
            ?shareProfile?.text,
            ?marketing?.text,
          ];
          return Scaffold(
            appBar: AppBar(title: Text(l10n.consentTitle)),
            body: state.loading
                ? const SkeletonList(count: 3)
                : state.texts.isEmpty
                ? StudentErrorState(
                    failure: state.failure ?? const UnknownFailure(),
                    onRetry: () => bloc.add(
                      ConsentStarted(
                        language: Localizations.localeOf(context).languageCode,
                        account: context.read<AuthBloc>().state.account!,
                      ),
                    ),
                  )
                : StudentPageBody(
                    children: [
                      StudentParagraph(l10n.consentIntro),
                      ConsentTick(
                        value: state.ageConfirmed,
                        onChanged: (value) =>
                            bloc.add(ConsentAgeChanged(value)),
                        title: l10n.consentAgeTitle,
                        subtitle: l10n.consentAgeBody,
                        fitTitlesWith: titles,
                        fitLinesWith: lines,
                      ),
                      if (shareProfile != null)
                        ConsentTick(
                          value: state.shareProfile,
                          onChanged: (value) =>
                              bloc.add(ConsentShareProfileChanged(value)),
                          title: l10n.consentRequired,
                          subtitle: shareProfile.text,
                          fitTitlesWith: titles,
                          fitLinesWith: lines,
                        ),
                      if (marketing != null)
                        ConsentTick(
                          value: state.marketingStory,
                          onChanged: (value) =>
                              bloc.add(ConsentMarketingChanged(value)),
                          title: l10n.consentOptional,
                          subtitle: marketing.text,
                          fitTitlesWith: titles,
                          fitLinesWith: lines,
                        ),
                      if (state.failure != null)
                        Semantics(
                          liveRegion: true,
                          child: WholeWordsText(
                            failureLine(state.failure!, l10n),
                            style: text.bodyMedium?.copyWith(
                              color: context.palette.danger,
                            ),
                          ),
                        ),
                      // The screen's one main action: disabled until the
                      // required lines are ticked, a spinner while saving.
                      StudentFadeButton(
                        onPressed: state.canSubmit
                            ? () => bloc.add(const ConsentSubmitted())
                            : null,
                        busy: state.saving,
                        child: Text(l10n.consentContinue),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

/// One tick (the 18+ line or a server line) as a check row in its own card:
/// [title] at 700, [subtitle] under it as body text (the server's line in
/// full), and the box at the end.
@visibleForTesting
class ConsentTick extends StatelessWidget {
  const ConsentTick({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    required this.subtitle,
    this.fitTitlesWith,
    this.fitLinesWith,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String title;
  final String subtitle;

  /// The other ticks' words, so that at large text all share one size.
  final Iterable<String>? fitTitlesWith;
  final Iterable<String>? fitLinesWith;

  @override
  Widget build(BuildContext context) {
    return StudentCard(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: StudentCheckRow(
        value: value,
        onChanged: onChanged,
        title: title,
        detail: subtitle,
        fitTitlesWith: fitTitlesWith,
        fitDetailsWith: fitLinesWith,
        // The line is what the student agrees to: body size, not the row's
        // 13 px hint.
        detailStyle: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: context.palette.fg2),
      ),
    );
  }
}
