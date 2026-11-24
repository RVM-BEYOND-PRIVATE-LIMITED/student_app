import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rvm_student/features/language/bloc/language_bloc.dart';
import 'package:rvm_student/features/language/language_screen.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';

import '../../support/contrast.dart';
import '../../support/fakes.dart';
import '../../support/screen.dart';

/// student_app #102: the chosen language shows by its border and its tick.
/// The orange is 2.74:1 on white, so both are accentDark (ink on light, the
/// orange on dark) and reach the 3:1 WCAG 1.4.11 asks of a state.
void main() {
  for (final (name, theme, p) in [
    ('Light', StudentTheme.light(), StudentPalette.light),
    ('Dark', StudentTheme.dark(), StudentPalette.dark),
  ]) {
    testWidgets('$name: the chosen language border and tick reach 3:1', (
      tester,
    ) async {
      useSurface(tester, const Size(320, 568));
      final language = LanguageBloc(
        store: LanguageStore(FakeSecureStore()),
        deviceDefault: AppLanguage.en,
        saved: AppLanguage.en,
      );
      addTearDown(language.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: language,
          child: MaterialApp.router(
            theme: theme,
            locale: english,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) => const LanguageScreen(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tick = tester.widget<Icon>(find.byIcon(Icons.check_circle_rounded));
      final option = tester.widget<Material>(
        find
            .ancestor(
              of: find.byIcon(Icons.check_circle_rounded),
              matching: find.byType(Material),
            )
            .first,
      );
      final border = (option.shape! as RoundedRectangleBorder).side.color;

      expect(option.color, p.accentTint);
      expect(
        contrastRatio(tick.color!, p.accentTint),
        greaterThanOrEqualTo(3),
        reason: 'the tick on the chosen option',
      );
      expect(
        contrastRatio(border, p.bg),
        greaterThanOrEqualTo(3),
        reason: 'the chosen border on the screen',
      );
      expect(
        contrastRatio(border, p.accentTint),
        greaterThanOrEqualTo(3),
        reason: 'the chosen border against its own fill',
      );
    });
  }
}
