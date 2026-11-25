import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rvm_student/core/app_info.dart';
import 'package:rvm_student/features/startup/bloc/startup_bloc.dart';
import 'package:rvm_student/features/update_required/update_required_screen.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';

class _MockStartup extends MockBloc<StartupEvent, StartupState>
    implements StartupBloc {}

/// student_app #102, Update required's rvm-ds@1 template pass, in the
/// design's order: the dark app bar with the title (no way back), the
/// heading, the versions line, how to get the new version as a row in a
/// card, and Check again as the one fade.
void main() {
  setUpAll(() async {
    await loadBundledFonts();
    registerFallbackValue(const StartupStarted());
  });

  Future<_MockStartup> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
    bool rechecking = false,
  }) async {
    useLook(tester, look);
    final startup = _MockStartup();
    whenListen(
      startup,
      const Stream<StartupState>.empty(),
      initialState: StartupState(
        status: StartupStatus.updateRequired,
        minimumVersion: '0.2.0',
        rechecking: rechecking,
      ),
    );
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: const AppInfo(version: '0.1.0', buildNumber: '1'),
        child: BlocProvider<StartupBloc>.value(
          value: startup,
          child: lookApp(tester, look, const UpdateRequiredScreen()),
        ),
      ),
    );
    await tester.pump();
    return startup;
  }

  testWidgets('the design\'s order, under the dark app bar with no way back', (
    tester,
  ) async {
    await open(tester);
    double top(Finder f) => tester.getRect(f).top;
    final bar = find.byType(AppBar);
    final heading = find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.text('Update required'),
    );
    final versions = find.text(
      'This version of the app (0.1.0) can no longer be used. Version 0.2.0 '
      'or newer is needed.',
    );
    final how = find.byType(StudentModuleTile);
    final fade = find.byType(StudentFadeButton);

    expect(
      find.descendant(of: bar, matching: find.text('Update required')),
      findsOneWidget,
    );
    expect(find.byType(BackButton), findsNothing);
    expect(
      Theme.of(tester.element(bar)).appBarTheme.backgroundColor,
      StudentPalette.light.shell,
    );
    expect(top(heading), lessThan(top(versions)));
    expect(top(versions), lessThan(top(how)));
    expect(top(how), lessThan(top(fade)));
    expect(
      find.ancestor(of: how, matching: find.byType(StudentCard)),
      findsOneWidget,
    );
    expect(find.text('How to get the new version'), findsOneWidget);
    expect(
      find.text(
        'Ask the RVM staff at your centre to install the latest version of '
        'the app on your phone.',
      ),
      findsOneWidget,
    );
    expect(find.byType(StudentFadeButton), findsOneWidget);
  });

  testWidgets('Check again asks once more; while it runs, the fade spins', (
    tester,
  ) async {
    final startup = await open(tester);
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pump();
    final sent = verify(() => startup.add(captureAny())).captured.single;
    expect(sent, isA<StartupRetried>());

    await open(tester, rechecking: true);
    expect(
      find.descendant(
        of: find.byType(StudentFadeButton),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the back gesture does not leave', (tester) async {
    await open(tester);
    final scope = tester.widget<PopScope>(
      find.byWidgetPredicate((widget) => widget is PopScope),
    );
    expect(scope.canPop, isFalse);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(tester, look: look);
      await tester.pumpAndSettle();
      await expectPageFits(tester, look);
    });
  }
}
