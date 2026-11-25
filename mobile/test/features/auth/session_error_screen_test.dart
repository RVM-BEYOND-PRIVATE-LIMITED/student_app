import 'package:bloc_test/bloc_test.dart';
import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/auth/session_error_screen.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/states.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

/// student_app #102: the session-error screen under the dark app bar with
/// the app's name, and the shared error state (the real cause, the request
/// id, Try again). Nothing is signed out; Try again asks again.
void main() {
  setUpAll(() async {
    await loadBundledFonts();
    registerFallbackValue(const AuthStarted());
  });

  Future<_MockAuth> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
  }) async {
    useLook(tester, look);
    final auth = _MockAuth();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: const AuthState(
        status: AuthStatus.failure,
        failure: ServerFailure.status(
          500,
          code: 'INTERNAL',
          message: 'Internal error',
          requestId: '6f1c2b3a-4d5e-4f60-8a7b-9c0d1e2f3a4b',
        ),
      ),
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(tester, look, const SessionErrorScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return auth;
  }

  testWidgets('the app\'s name on the dark bar, the cause and Try again', (
    tester,
  ) async {
    final auth = await open(tester);
    final bar = find.byType(AppBar);
    expect(
      find.descendant(of: bar, matching: find.text('RVM Student')),
      findsOneWidget,
    );
    expect(
      Theme.of(tester.element(bar)).appBarTheme.backgroundColor,
      StudentPalette.light.shell,
    );
    expect(find.byType(StudentErrorState), findsOneWidget);
    expect(find.text('6f1c2b3a-4d5e-4f60-8a7b-9c0d1e2f3a4b'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    final sent = verify(() => auth.add(captureAny())).captured.single;
    expect(sent, isA<AuthRetried>());
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(tester, look: look);
      await expectPageFits(tester, look);
    });
  }
}
