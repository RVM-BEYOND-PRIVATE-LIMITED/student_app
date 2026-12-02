import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_info.dart';
import '../../l10n/l10n.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';
import '../startup/bloc/startup_bloc.dart';

/// Update required (student_app #1, item 10): the server no longer serves
/// this build, so the app stays here.
///
/// The app is not on the Play Store yet, so there is no store page to open:
/// the screen says how to get the new build instead. "Check again" runs the
/// check once more, for a phone that was updated meanwhile.
///
/// The rvm-ds@1 template look (#102), in the design's order: the dark app
/// bar with the title (no way back: the app stays here), the heading, the
/// versions line, how to get the new version as a row in a card, and Check
/// again as the screen's one fade.
class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final installed = context.read<AppInfo>().version;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.updateRequiredTitle),
          automaticallyImplyLeading: false,
        ),
        body: BlocBuilder<StartupBloc, StartupState>(
          builder: (context, state) {
            return StudentPageBody(
              children: [
                StudentHeading(l10n.updateRequiredTitle),
                StudentParagraph(
                  l10n.updateRequiredBody(
                    installed,
                    state.minimumVersion ?? '',
                  ),
                ),
                StudentCard(
                  padding: const EdgeInsets.all(RvmSpacing.sm),
                  child: StudentModuleTile(
                    icon: Icons.storefront_outlined,
                    title: l10n.updateRequiredHowTitle,
                    detail: l10n.updateRequiredHowBody,
                    // The whole line: it is the answer, not a hint.
                    detailMaxLines: null,
                  ),
                ),
                // The screen's one main action; a spinner while the check
                // runs again.
                StudentFadeButton(
                  onPressed: () =>
                      context.read<StartupBloc>().add(const StartupRetried()),
                  busy: state.rechecking,
                  icon: Icons.refresh_rounded,
                  child: Text(l10n.updateRequiredCheckAgain),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
