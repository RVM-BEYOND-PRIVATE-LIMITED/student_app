import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';

import '../support/contrast.dart';
import '../support/screen.dart';

/// student_app #102: the fade button, the one main action on a screen
/// (rvm-ds@1 `.btn-primary`): the orange fade left to right with ink text,
/// a pill at 58/52/44/36, a 0.97 press in 120 ms with no ripple, surface-2
/// when disabled, the fade kept while busy, and a real button to the screen
/// reader.
void main() {
  final themes = [
    ('Light', StudentTheme.light(), StudentPalette.light, english),
    (
      'Light, Hindi',
      StudentTheme.light(devanagari: true),
      StudentPalette.light,
      hindi,
    ),
    ('Dark', StudentTheme.dark(), StudentPalette.dark, english),
  ];

  Future<void> pumpOnPage(
    WidgetTester tester,
    Widget child, {
    ThemeData? theme,
    Locale locale = english,
    double textScale = 1,
    bool reduceMotion = false,
    Size size = const Size(360, 640),
  }) async {
    useSurface(tester, size);
    await tester.pumpWidget(
      localized(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: child,
              ),
            ),
          ),
        ),
        locale: locale,
        theme: theme ?? StudentTheme.light(),
      ),
    );
  }

  final button = find.byType(StudentFadeButton);
  Finder pill([Finder? of]) => find.descendant(
    of: of ?? button,
    matching: find.byType(StudentPillLayer),
  );

  ShapeDecoration fillOf(WidgetTester tester, [Finder? of]) =>
      find
              .descendant(of: pill(of), matching: find.byType(DecoratedBox))
              .evaluate()
              .map((e) => e.widget as DecoratedBox)
              .firstWhere((b) => b.position == DecorationPosition.background)
              .decoration
          as ShapeDecoration;

  double scaleOf(WidgetTester tester) => tester
      .widget<ScaleTransition>(
        find.descendant(of: pill(), matching: find.byType(ScaleTransition)),
      )
      .scale
      .value;

  Color colourOf(WidgetTester tester, String label) => tester
      .widget<RichText>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      )
      .text
      .style!
      .color!;

  for (final (name, theme, p, locale) in themes) {
    testWidgets('$name: the orange fade, left to right, with ink text', (
      tester,
    ) async {
      await pumpOnPage(
        tester,
        StudentFadeButton(onPressed: () {}, child: const Text('Send code')),
        theme: theme,
        locale: locale,
      );
      final fill = fillOf(tester);
      final fade = fill.gradient! as LinearGradient;
      expect(fade.colors, [p.primaryFrom, p.primaryTo]);
      expect(fade.begin, Alignment.centerLeft);
      expect(fade.end, Alignment.centerRight);
      expect(fill.color, isNull);
      final shape = fill.shape as RoundedRectangleBorder;
      expect(
        shape.borderRadius,
        BorderRadius.circular(StudentSizes.controlLg / 2),
      );
      expect(shape.side, BorderSide.none);

      expect(colourOf(tester, 'Send code'), p.onAccent);
      for (final end in [p.primaryFrom, p.primaryTo]) {
        expect(contrastRatio(p.onAccent, end), greaterThanOrEqualTo(4.5));
      }
      expect(tester.getSize(pill()).height, StudentSizes.controlLg);
      // A full-width button by default.
      expect(tester.getSize(button).width, 360 - 32);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('no ripple: the Material is clear and splashes nothing', (
    tester,
  ) async {
    await pumpOnPage(
      tester,
      StudentFadeButton(onPressed: () {}, child: const Text('Send code')),
    );
    final style = tester.widget<FilledButton>(find.byType(FilledButton)).style!;
    expect(style.splashFactory, NoSplash.splashFactory);
    for (final state in [
      WidgetState.pressed,
      WidgetState.hovered,
      WidgetState.focused,
    ]) {
      expect(style.overlayColor?.resolve({state}), Colors.transparent);
    }
    expect(style.backgroundColor?.resolve({}), Colors.transparent);
  });

  testWidgets('the four sizes: 58, 52, 44 and 36, never under a 48 tap', (
    tester,
  ) async {
    await pumpOnPage(
      tester,
      Column(
        children: [
          for (final size in StudentButtonSize.values)
            StudentFadeButton(
              key: ValueKey(size),
              size: size,
              onPressed: () {},
              child: Text(size.name),
            ),
        ],
      ),
    );
    for (final (size, height, font) in [
      (StudentButtonSize.xl, 58.0, 17.0),
      (StudentButtonSize.lg, 52.0, 15.0),
      (StudentButtonSize.md, 44.0, 14.0),
      (StudentButtonSize.sm, 36.0, 13.0),
    ]) {
      final one = find.byKey(ValueKey(size));
      expect(tester.getSize(pill(one)).height, height, reason: '$size');
      expect(
        tester.getSize(one).height,
        greaterThanOrEqualTo(StudentSizes.tapMin),
        reason: '$size tap',
      );
      final style = tester
          .widget<RichText>(
            find.descendant(
              of: find.text(size.name),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      expect(style.fontSize, font, reason: '$size');
      expect(style.fontWeight, FontWeight.w700, reason: '$size');
      final shape = fillOf(tester, one).shape as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(height / 2));
    }
  });

  testWidgets('a press scales it to 0.97 in 120 ms, then back', (tester) async {
    var taps = 0;
    await pumpOnPage(
      tester,
      StudentFadeButton(onPressed: () => taps++, child: const Text('Go')),
    );
    final animated = tester.widget<AnimatedScale>(
      find.descendant(of: pill(), matching: find.byType(AnimatedScale)),
    );
    expect(animated.duration, StudentMotion.fast);
    expect(animated.curve, StudentMotion.easing);

    final gesture = await tester.startGesture(tester.getCenter(button));
    await tester.pump(kPressTimeout);
    await tester.pump(const Duration(milliseconds: 40));
    final midway = scaleOf(tester);
    expect(midway, lessThan(1));
    expect(midway, greaterThan(StudentPillLayer.pressedScale));
    await tester.pump(StudentMotion.fast);
    expect(scaleOf(tester), closeTo(0.97, 0.0001));

    await gesture.up();
    await tester.pump();
    await tester.pump(StudentMotion.fast);
    expect(scaleOf(tester), 1);
    expect(taps, 1);
  });

  testWidgets('with less motion a press tints and never scales', (
    tester,
  ) async {
    await pumpOnPage(
      tester,
      StudentFadeButton(onPressed: () {}, child: const Text('Go')),
      reduceMotion: true,
    );
    final gesture = await tester.startGesture(tester.getCenter(button));
    await tester.pump(kPressTimeout);
    await tester.pump(StudentMotion.fast);
    expect(scaleOf(tester), 1);
    final tints = find
        .descendant(of: pill(), matching: find.byType(DecoratedBox))
        .evaluate()
        .map((e) => e.widget as DecoratedBox)
        .where((b) => b.position == DecorationPosition.foreground);
    expect(tints, hasLength(1));
    await gesture.up();
    await tester.pump();
  });

  for (final (name, theme, p, locale) in themes) {
    testWidgets('$name: disabled is surface-2 with muted text, no fade', (
      tester,
    ) async {
      await pumpOnPage(
        tester,
        const StudentFadeButton(onPressed: null, child: Text('Send code')),
        theme: theme,
        locale: locale,
      );
      final fill = fillOf(tester);
      expect(fill.gradient, isNull);
      expect(fill.color, p.surface2);
      expect(colourOf(tester, 'Send code'), p.fg2);
      expect(contrastRatio(p.fg2, p.surface2), greaterThanOrEqualTo(4.5));
    });
  }

  testWidgets('a disabled button reads as a button that is off', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpOnPage(
      tester,
      const StudentFadeButton(onPressed: null, child: Text('Send code')),
    );
    expect(
      tester.getSemantics(find.byType(FilledButton)),
      containsSemantics(
        label: 'Send code',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    semantics.dispose();
  });

  testWidgets('a working button reads as a button with its label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await pumpOnPage(
      tester,
      StudentFadeButton(onPressed: () => taps++, child: const Text('Pay')),
    );
    expect(
      tester.getSemantics(find.byType(FilledButton)),
      containsSemantics(
        label: 'Pay',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(button);
    expect(taps, 1);
    semantics.dispose();
  });

  group('busy', () {
    testWidgets('keeps the fade and its width, shows a spinner, takes no '
        'taps and says it is loading', (tester) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      Widget fade({required bool busy}) => StudentFadeButton(
        onPressed: () => taps++,
        busy: busy,
        expand: false,
        child: const Text('Send code'),
      );
      await pumpOnPage(tester, fade(busy: false));
      final idleSize = tester.getSize(pill());

      await pumpOnPage(tester, fade(busy: true));
      final p = StudentPalette.light;
      expect(fillOf(tester).gradient, isA<LinearGradient>());
      expect(tester.getSize(pill()), idleSize, reason: 'no jump in layout');
      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, p.onAccent);
      expect(spinner.backgroundColor, Colors.transparent, reason: 'no track');
      expect(spinner.value, isNull, reason: 'it turns');
      expect(
        tester.getSemantics(find.byType(FilledButton)),
        containsSemantics(
          label: 'Send code\nLoading',
          isButton: true,
          isEnabled: false,
        ),
      );

      await tester.tap(button, warnIfMissed: false);
      expect(taps, 0);
      semantics.dispose();
    });

    testWidgets('with less motion the spinner is a still arc', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpOnPage(
        tester,
        StudentFadeButton(
          onPressed: () {},
          busy: true,
          child: const Text('Send code'),
        ),
        reduceMotion: true,
      );
      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.value, isNotNull);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.binding.hasScheduledFrame, isFalse);
      // Read as loading, not as a percentage.
      expect(
        tester.getSemantics(find.byType(FilledButton)),
        containsSemantics(label: 'Send code\nLoading'),
      );
      expect(
        tester.getSemantics(find.byType(FilledButton)).value,
        isNot(contains('%')),
      );
      semantics.dispose();
    });
  });

  testWidgets('an icon sits before the label, or after it', (tester) async {
    await pumpOnPage(
      tester,
      Column(
        children: [
          StudentFadeButton(
            onPressed: () {},
            icon: Icons.login_rounded,
            child: const Text('Sign in'),
          ),
          StudentFadeButton(
            onPressed: () {},
            icon: Icons.arrow_forward_rounded,
            iconAlignment: IconAlignment.end,
            child: const Text('Open Jobs'),
          ),
        ],
      ),
    );
    final p = StudentPalette.light;
    final before = find.byIcon(Icons.login_rounded);
    final after = find.byIcon(Icons.arrow_forward_rounded);
    expect(
      tester.getCenter(before).dx,
      lessThan(tester.getCenter(find.text('Sign in')).dx),
    );
    expect(
      tester.getCenter(after).dx,
      greaterThan(tester.getCenter(find.text('Open Jobs')).dx),
    );
    for (final icon in [before, after]) {
      expect(IconTheme.of(tester.element(icon)).color, p.onAccent);
      expect(IconTheme.of(tester.element(icon)).size, 18);
    }
  });

  testWidgets('expand: false is as wide as its label', (tester) async {
    await pumpOnPage(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: StudentFadeButton(
          onPressed: () {},
          expand: false,
          child: const Text('Go'),
        ),
      ),
    );
    expect(tester.getSize(button).width, lessThan(360 - 32));
    expect(
      tester.getSize(button).width,
      greaterThanOrEqualTo(StudentSizes.tapMin),
    );
  });

  for (final (name, theme, _, locale) in themes) {
    for (final busy in [false, true]) {
      testWidgets('$name${busy ? ', busy' : ''}: a long label at three times '
          'text fits a 320 phone', (tester) async {
        final label = locale == hindi
            ? 'अपने सेंटर से एडमिशन जोड़ने को कहें'
            : 'Ask your centre to link your admission';
        await pumpOnPage(
          tester,
          Column(
            children: [
              for (final size in StudentButtonSize.values)
                StudentFadeButton(
                  size: size,
                  busy: busy,
                  icon: Icons.link_rounded,
                  onPressed: () {},
                  child: Text(label),
                ),
            ],
          ),
          theme: theme,
          locale: locale,
          textScale: 3,
          size: const Size(320, 568),
        );
        expect(tester.takeException(), isNull);
        final buttons = find.byType(StudentFadeButton);
        for (var i = 0; i < StudentButtonSize.values.length; i++) {
          final size = tester.getSize(buttons.at(i));
          expect(size.width, lessThanOrEqualTo(320 - 32));
          expect(
            tester.getSize(pill(buttons.at(i))).height,
            greaterThanOrEqualTo(StudentButtonSize.values[i].height),
          );
        }
      });
    }
  }
}
