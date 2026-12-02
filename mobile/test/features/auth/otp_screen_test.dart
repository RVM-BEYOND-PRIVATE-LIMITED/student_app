import 'package:bloc_test/bloc_test.dart';
import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/features/auth/bloc/auth_bloc.dart';
import 'package:rvm_student/features/auth/otp_screen.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/student_form.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

/// The code was sent on WhatsApp, the SMS fallback and the resend both
/// [wait] from now.
AuthState _codeSent({
  Duration wait = const Duration(seconds: 90),
  bool pilot = false,
  Failure? failure,
}) {
  final at = DateTime.now().add(wait);
  return AuthState(
    status: AuthStatus.signedOut,
    phase: AuthPhase.codeSent,
    phone: '9876543210',
    failure: failure,
    challenge: OtpChallenge(
      challengeId: '22222222-2222-4222-8222-222222222222',
      channel: 'whatsapp',
      expiresAt: at.add(const Duration(minutes: 5)),
      resendAvailableAt: at,
      pilot: pilot,
      smsFallbackAt: pilot ? null : at,
    ),
  );
}

const _deviceChange = BadResponseFailure(
  'This account is on another phone.',
  statusCode: 409,
  code: 'DEVICE_CHANGE_NEEDS_CENTRE',
);

/// student_app #102, the code screen's rvm-ds@1 template pass: where the
/// code went as the heading, the SMS fallback and what to do as lines, the
/// code as a field with its label above (the design system's 56 px box,
/// the digits in JetBrains Mono), Sign in as the one fade, Send again as
/// the text button with the server's countdown kept, and Ask your centre
/// as the outline pill when the account is on another phone.
void main() {
  setUpAll(() async {
    await loadBundledFonts();
    registerFallbackValue(const AuthStarted());
  });

  Future<_MockAuth> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
    AuthState? state,
  }) async {
    useLook(tester, look);
    final auth = _MockAuth();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: state ?? _codeSent(),
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: lookApp(
          tester,
          look,
          const OtpScreen(),
          routes: const ['/sign-in', '/already-paid'],
        ),
      ),
    );
    await tester.pump();
    return auth;
  }

  testWidgets('the design\'s order: where it went, the lines, the field '
      'with its label above, Sign in, Send again', (tester) async {
    await open(tester);
    double top(Finder f) => tester.getRect(f).top;
    final heading = find.text('We sent a code on WhatsApp to ••••••3210.');
    final fallback = find.textContaining('we will send it by SMS in');
    final what = find.text('Enter the six-digit code to continue.');
    final label = find.text('6-digit code');
    final box = find.byType(TextField);
    final fade = find.byType(StudentFadeButton);
    final resend = find.byType(TextButton);

    expect(top(heading), lessThan(top(fallback)));
    expect(top(fallback), lessThan(top(what)));
    expect(top(what), lessThan(top(label)));
    expect(
      top(box) - tester.getRect(label).bottom,
      closeTo(StudentField.labelGap, 0.01),
    );
    expect(top(box), lessThan(top(fade)));
    expect(top(fade), lessThan(top(resend)));
    expect(find.byType(StudentFadeButton), findsOneWidget);
    // No Ask your centre unless the account is on another phone.
    expect(find.byType(OutlinedButton), findsNothing);
    expect(
      tester.getSemantics(heading),
      matchesSemantics(
        label: 'We sent a code on WhatsApp to ••••••3210.',
        isHeader: true,
      ),
    );
  });

  testWidgets('the code box: 56 high, six digits in JetBrains Mono, centred, '
      'named by its label', (tester) async {
    final semantics = tester.ensureSemantics();
    final auth = await open(tester);
    final field = tester.widget<TextField>(find.byType(TextField));

    expect(tester.getSize(find.byType(TextField)).height, StudentSizes.field);
    expect(field.style?.fontFamily, StudentFonts.mono);
    expect(field.style?.fontSize, OtpCodeField.fontSize);
    expect(field.textAlign, TextAlign.center);
    expect(field.maxLength, 6);
    expect(
      tester.getSemantics(find.byType(TextField)).label,
      contains('6-digit code'),
    );

    // Letters do not go in; six digits send the code.
    await tester.enterText(find.byType(TextField), '48a2913');
    await tester.pump();
    expect(field.controller!.text, '482913');
    final sent = verify(() => auth.add(captureAny())).captured.single;
    expect((sent as AuthOtpSubmitted).code, '482913');
    semantics.dispose();
  });

  testWidgets('the resend wait counts down each second and sends nothing '
      'early', (tester) async {
    final auth = await open(tester);
    String label() => tester
        .widget<Text>(
          find.descendant(
            of: find.byType(TextButton),
            matching: find.byType(Text),
          ),
        )
        .data!;

    final before = label();
    expect(before, matches(RegExp(r'^Send again in 1:[23]\d$')));
    expect(
      tester.widget<TextButton>(find.byType(TextButton)).onPressed,
      isNull,
    );

    // The wait is the server's moment, read from the clock: let a real
    // second pass, then the screen's one-second tick.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(label(), isNot(before));
    expect(label(), matches(RegExp(r'^Send again in 1:[23]\d$')));
    await tester.tap(find.byType(TextButton), warnIfMissed: false);
    verifyNever(() => auth.add(any()));
  });

  testWidgets('once the wait is over, Send the code again sends it', (
    tester,
  ) async {
    final auth = await open(tester, state: _codeSent(wait: Duration.zero));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Send the code again'), findsOneWidget);
    await tester.tap(find.text('Send the code again'));
    await tester.pump();
    final sent = verify(() => auth.add(captureAny())).captured.single;
    expect(sent, isA<AuthOtpResent>());
  });

  testWidgets('an account on another phone: the line in the danger colour '
      'and Ask your centre as the outline pill', (tester) async {
    await open(tester, state: _codeSent(failure: _deviceChange));
    final line = tester.widget<Text>(
      find.text(
        'This account is on another phone. Ask your centre to move it to '
        'this one.',
      ),
    );
    expect(line.style?.color, StudentPalette.light.danger);
    final ask = find.widgetWithText(OutlinedButton, 'Ask your centre');
    expect(ask, findsOneWidget);
    expect(
      tester.getRect(ask).top,
      greaterThan(tester.getRect(find.byType(TextButton)).top),
    );
    expect(find.byType(StudentFadeButton), findsOneWidget);
  });

  testWidgets('Ask your centre opens "I have already paid"', (tester) async {
    await open(tester, state: _codeSent(failure: _deviceChange));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Ask your centre'));
    await tester.pumpAndSettle();
    expect(find.text('/already-paid'), findsOneWidget);
    expect(find.byType(OtpScreen), findsNothing);
  });

  testWidgets('at three times text the six digits still fit the box on one '
      'line', (tester) async {
    await open(tester, look: PageLook.englishLarge);
    await tester.scrollUntilVisible(
      find.byType(TextField),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextField), '888888');
    await tester.pump();
    final editable = tester.renderObject<RenderEditable>(
      find.descendant(
        of: find.byType(TextField),
        matching: find.byWidgetPredicate(
          (widget) => widget.runtimeType.toString() == '_Editable',
        ),
      ),
    );
    final digits = editable.getMaxIntrinsicWidth(double.infinity);
    expect(digits, lessThanOrEqualTo(editable.size.width));
    // And they grew with the text: larger than at the normal size.
    expect(
      editable.textScaler.scale(OtpCodeField.fontSize),
      greaterThan(OtpCodeField.fontSize),
    );
  });

  for (final look in [PageLook.hindiLarge, PageLook.longLarge]) {
    testWidgets('the code box takes the focus as the screen opens, also '
        '${look.label}', (tester) async {
      await open(tester, look: look);
      await tester.pumpAndSettle();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
    });
  }

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await open(tester, look: look);
      await tester.pumpAndSettle();
      await expectPageFits(tester, look);
    });
  }

  testWidgets('fits with Ask your centre, in the long-text locale at 3x', (
    tester,
  ) async {
    await open(
      tester,
      look: PageLook.longLarge,
      state: _codeSent(failure: _deviceChange),
    );
    await tester.pumpAndSettle();
    await expectPageFits(tester, PageLook.longLarge);
    expect(find.byType(OutlinedButton), findsOneWidget);
  });
}
