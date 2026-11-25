import 'package:bloc_test/bloc_test.dart';
import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/auth/sign_in_screen.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/student_form.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

/// student_app #102, the sign-in screen's rvm-ds@1 template pass: under the
/// dark app bar, the heading "Your mobile number" and its line, the number
/// as a field with its label above, Send code as the one fade, and the
/// privacy line. The number rule and the sending are as before.
void main() {
  setUpAll(() async {
    await loadBundledFonts();
    registerFallbackValue(const AuthStarted());
  });

  Future<_MockAuth> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
    AuthState state = const AuthState(status: AuthStatus.signedOut),
  }) async {
    useLook(tester, look);
    final auth = _MockAuth();
    whenListen(auth, const Stream<AuthState>.empty(), initialState: state);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(
          tester,
          look,
          const SignInScreen(),
          routes: const ['/sign-in/code'],
        ),
      ),
    );
    await tester.pumpAndSettle();
    return auth;
  }

  testWidgets('the design\'s order: heading, line, the field with its label '
      'above, Send code, the privacy line', (tester) async {
    await open(tester);
    double top(Finder f) => tester.getRect(f).top;
    final heading = find.text('Your mobile number');
    final line = find.text(
      'Use your own number. This is the number your centre knows you by.',
    );
    final label = find.text('Mobile number');
    final box = find.byType(TextFormField);
    final fade = find.byType(StudentFadeButton);
    final privacy = find.text(
      'We use this number only for your RVM student account.',
    );

    // "Your mobile number" is said once, as the heading.
    expect(heading, findsOneWidget);
    expect(top(heading), lessThan(top(line)));
    expect(top(line), lessThan(top(label)));
    // The label sits 6 above the box, outside it.
    expect(
      top(box) - tester.getRect(label).bottom,
      closeTo(StudentField.labelGap, 0.01),
    );
    expect(tester.getSize(box).height, StudentSizes.field);
    expect(top(box), lessThan(top(fade)));
    expect(top(fade), lessThan(top(privacy)));
    expect(find.byType(StudentFadeButton), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Sign in')),
      findsOneWidget,
    );
  });

  testWidgets('the label is the field\'s name for the screen reader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);

    final node = tester.getSemantics(find.byType(TextFormField));
    expect(node.label, contains('Mobile number'));
    expect(node.getSemanticsData().flagsCollection.isTextField, isTrue);
    expect(
      tester.getSemantics(find.text('Your mobile number')),
      matchesSemantics(label: 'Your mobile number', isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('a wrong number is refused under the field and nothing is sent', (
    tester,
  ) async {
    final auth = await open(tester);
    await tester.enterText(find.byType(TextFormField), '12345');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a 10-digit mobile number starting with 6, 7, 8 or 9.'),
      findsOneWidget,
    );
    verifyNever(() => auth.add(any()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a good number is sent as ten digits', (tester) async {
    final auth = await open(tester);
    await tester.enterText(find.byType(TextFormField), '+91 98765 43210');
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pump();

    final sent = verify(() => auth.add(captureAny())).captured.single;
    expect((sent as AuthOtpRequested).phone, '9876543210');
  });

  testWidgets('a refusal is said in the danger colour under the field', (
    tester,
  ) async {
    await open(
      tester,
      state: const AuthState(
        status: AuthStatus.signedOut,
        failure: NoConnectionFailure(),
      ),
    );
    final line = tester.widget<Text>(
      find.text('Check your mobile data or Wi-Fi, then try again.'),
    );
    expect(line.style?.color, StudentPalette.light.danger);
    double top(Finder f) => tester.getRect(f).top;
    expect(top(find.byType(TextFormField)), lessThan(top(find.byWidget(line))));
    expect(
      top(find.byWidget(line)),
      lessThan(top(find.byType(StudentFadeButton))),
    );
  });

  for (final look in [PageLook.hindiLarge, PageLook.longLarge]) {
    testWidgets('the number field takes the focus as the screen opens, also '
        '${look.label}', (tester) async {
      await open(tester, look: look);
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
    });
  }

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(tester, look: look);
      await expectPageFits(tester, look);
    });
  }

  testWidgets('fits with the refusal shown, at 3x in Hindi', (tester) async {
    await open(
      tester,
      look: PageLook.hindiLarge,
      state: const AuthState(
        status: AuthStatus.signedOut,
        failure: NoConnectionFailure(),
      ),
    );
    // At three times text the field starts below the fold.
    await tester.scrollUntilVisible(
      find.byType(TextFormField),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextFormField), '12');
    await tester.scrollUntilVisible(
      find.byType(StudentFadeButton),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byType(StudentFadeButton));
    await tester.pumpAndSettle();
    await expectPageFits(tester, PageLook.hindiLarge);
  });

  for (final look in [
    PageLook.englishLarge,
    PageLook.hindiLarge,
    PageLook.longLarge,
  ]) {
    testWidgets('a wrong number\'s refusal shows whole, ${look.label}', (
      tester,
    ) async {
      await open(tester, look: look);
      // At three times text the field starts below the fold.
      await tester.scrollUntilVisible(
        find.byType(TextFormField),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextFormField), '12');
      await tester.scrollUntilVisible(
        find.byType(StudentFadeButton),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byType(StudentFadeButton));
      await tester.pumpAndSettle();

      final refusal = find.text(
        tester.element(find.byType(SignInScreen)).l10n.signInPhoneInvalid,
      );
      expect(refusal, findsOneWidget);
      // Whole: the first digits it allows, at its end, are not cut off.
      expect(
        tester.renderObject<RenderParagraph>(refusal).didExceedMaxLines,
        isFalse,
      );
      await expectPageFits(tester, look);
    });
  }
}
