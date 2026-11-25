import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';
import 'bloc/language_bloc.dart';

/// Language (student_app #1, item 8): English or Hindi.
///
/// Shown before anything else on the first launch, and from the welcome
/// screen or the Developer menu later. A tap switches the whole app at once
/// and saves the choice; Continue moves on.
///
/// The rvm-ds@1 template look (#102): the dark app bar, the heading and its
/// line, the two languages as check rows in one card (the chosen one's
/// round mark filled), and Continue as the screen's one fade. The back
/// arrow shows only when there is somewhere to go back to.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canGoBack = context.canPop();
    return BlocBuilder<LanguageBloc, LanguageState>(
      builder: (context, state) {
        final names = [
          for (final language in AppLanguage.values) language.endonym,
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.profileLanguage),
            automaticallyImplyLeading: canGoBack,
          ),
          body: StudentPageBody(
            children: [
              StudentHeading(l10n.languageTitle),
              StudentParagraph(l10n.languageSubtitle),
              StudentCard(
                padding: const EdgeInsets.all(RvmSpacing.sm),
                child: Column(
                  children: [
                    for (final (i, language) in AppLanguage.values.indexed)
                      LanguageOption(
                        language: language,
                        selected: state.language == language,
                        selectedLabel: l10n.languageSelected,
                        fitWith: names,
                        showDivider: i < AppLanguage.values.length - 1,
                        onTap: () => context.read<LanguageBloc>().add(
                          LanguageSelected(language),
                        ),
                      ),
                  ],
                ),
              ),
              // The screen's one main action.
              StudentFadeButton(
                onPressed: () => _continue(context, state),
                child: Text(l10n.languageContinue),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _continue(BuildContext context, LanguageState state) async {
    final bloc = context.read<LanguageBloc>();
    if (!bloc.state.hasChosen) {
      // The language the phone suggested becomes the student's choice. Wait
      // for it to land: the router only lets a student past this screen once
      // a language is chosen.
      bloc.add(LanguageSelected(state.language));
      await bloc.stream.firstWhere((s) => s.hasChosen);
    }
    if (!context.mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.welcome);
    }
  }
}

/// One language as a check row (rvm-ds@1 `.row` with `.check.radio`): its
/// own name at 700 and, at the end, the round mark, filled for the chosen
/// language. It is read as one button in a group of which one is chosen,
/// "Selected" for the chosen one.
@visibleForTesting
class LanguageOption extends StatelessWidget {
  const LanguageOption({
    super.key,
    required this.language,
    required this.selected,
    required this.selectedLabel,
    required this.onTap,
    this.fitWith,
    this.showDivider = false,
  });

  final AppLanguage language;
  final bool selected;
  final String selectedLabel;
  final VoidCallback onTap;

  /// The names this one shares its size with at large text.
  final Iterable<String>? fitWith;

  /// A hairline under the row, for every row but the last.
  final bool showDivider;

  /// The round mark's size: the design system's `.check.radio`, 24 with a
  /// 2 px ring. The check rows use the theme's Material check box, 18 (its
  /// corners scaled from the 24 px `.check`), so a language's mark is the
  /// larger of the two (open, Q-S24).
  static const markSize = 24.0;

  @override
  Widget build(BuildContext context) {
    Widget row = Padding(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: ConstrainedBox(
        // 56 with the padding above and below.
        constraints: const BoxConstraints(minHeight: 56 - 2 * RvmSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: WholeWordsText(
                language.endonym,
                style: Theme.of(context).textTheme.titleSmall,
                fitWith: fitWith,
              ),
            ),
            const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
            _RadioMark(selected: selected),
          ],
        ),
      ),
    );
    if (showDivider) {
      row = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: RvmSpacing.sm),
            child: Divider(),
          ),
        ],
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: language.endonym,
      value: selected ? selectedLabel : null,
      excludeSemantics: true,
      // The row's own tap is left out with the rest of its reading, so the
      // screen reader's tap is given here.
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StudentRadii.md),
        child: row,
      ),
    );
  }
}

/// The round mark (`.check.radio`): a 2 px ring on the page colour, and for
/// the chosen language a dot inside. Both are in the focus ring's colour,
/// which reaches 3:1 on the card: ink on light (the orange is 2.74:1 on
/// white), the orange on dark.
class _RadioMark extends StatelessWidget {
  const _RadioMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ink = selected ? palette.focusRing : palette.fg1;
    return Container(
      width: LanguageOption.markSize,
      height: LanguageOption.markSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.bg,
        border: Border.all(color: ink, width: 2),
      ),
      child: selected
          ? Container(
              width: LanguageOption.markSize / 2,
              height: LanguageOption.markSize / 2,
              decoration: BoxDecoration(shape: BoxShape.circle, color: ink),
            )
          : null,
    );
  }
}
