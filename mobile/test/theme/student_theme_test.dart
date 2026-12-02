import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';

import '../support/contrast.dart';
import '../support/screen.dart';

/// student_app #102: the rvm-ds@1 components and rules in the theme. Each
/// check names the kit rule it holds the theme to.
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

  /// [child] on a page of the app in [theme], at [textScale], optionally
  /// with the phone asking for less motion.
  Future<void> pumpOnPage(
    WidgetTester tester,
    Widget child, {
    required ThemeData theme,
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
        theme: theme,
      ),
    );
  }

  /// The pill a button draws under its label.
  Finder pillOf(Finder button) =>
      find.descendant(of: button, matching: find.byType(StudentPillLayer));

  /// The pill's fill and border.
  ShapeDecoration fillOf(WidgetTester tester, Finder button) {
    final boxes = find
        .descendant(of: pillOf(button), matching: find.byType(DecoratedBox))
        .evaluate()
        .map((e) => e.widget as DecoratedBox)
        .where((box) => box.position == DecorationPosition.background);
    return boxes.first.decoration as ShapeDecoration;
  }

  double scaleOf(WidgetTester tester, Finder button) => tester
      .widget<ScaleTransition>(
        find.descendant(
          of: pillOf(button),
          matching: find.byType(ScaleTransition),
        ),
      )
      .scale
      .value;

  /// The colour [label] is drawn in.
  Color labelColour(WidgetTester tester, String label) => tester
      .widget<RichText>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      )
      .text
      .style!
      .color!;

  /// The pill's corners: half its one-line [height], a full pill.
  void expectPillShape(ShapeBorder shape, double height, {String? reason}) {
    expect(shape, isA<RoundedRectangleBorder>(), reason: reason);
    expect(
      (shape as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(height / 2),
      reason: reason,
    );
  }

  group('app bar (.appbar): the dark shell in both themes', () {
    for (final (name, theme, p, locale) in themes) {
      testWidgets(name, (tester) async {
        useSurface(tester, const Size(360, 640));
        await tester.pumpWidget(
          localized(
            Scaffold(
              appBar: AppBar(
                leading: const BackButton(),
                title: const Text('Fees and receipts'),
                actions: [
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: () {},
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),
            locale: locale,
            theme: theme,
          ),
        );

        final bar = find.byType(AppBar);
        final material = tester.widget<Material>(
          find.descendant(of: bar, matching: find.byType(Material)).first,
        );
        expect(material.color, p.shell);
        expect(tester.getSize(bar).height, StudentSizes.appBar);

        final title = DefaultTextStyle.of(
          tester.element(find.text('Fees and receipts')),
        ).style;
        expect(title.fontFamily, StudentFonts.sans);
        expect(title.fontSize, 17);
        expect(title.fontWeight, FontWeight.w700);
        expect(title.color, p.onShell);
        if (locale == english) expect(title.height! * 17, closeTo(22, 0.01));
        expect(contrastRatio(p.onShell, p.shell), greaterThanOrEqualTo(4.5));

        for (final icon in [Icons.arrow_back, Icons.refresh_rounded]) {
          final colour = IconTheme.of(tester.element(find.byIcon(icon))).color;
          expect(colour, p.onShell, reason: '$icon');
        }

        expect(
          theme.appBarTheme.systemOverlayStyle?.statusBarIconBrightness,
          Brightness.light,
          reason: 'light status-bar icons on the shell',
        );
        expect(tester.takeException(), isNull);
      });
    }

    test('a tab bar in the shell reads on it', () {
      for (final (name, theme, p, _) in themes) {
        final tabs = theme.tabBarTheme;
        for (final colour in [tabs.labelColor!, tabs.unselectedLabelColor!]) {
          expect(
            contrastRatio(colour, p.shell),
            greaterThanOrEqualTo(4.5),
            reason: name,
          );
        }
      }
    });
  });

  group('buttons (.btn): pills, no ripple, disabled on surface-2', () {
    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: Filled is the dark pill, Outlined the outline pill, '
          'Text the underlined text button', (tester) async {
        await pumpOnPage(
          tester,
          Column(
            children: [
              FilledButton(onPressed: () {}, child: const Text('Dark')),
              OutlinedButton(onPressed: () {}, child: const Text('Outline')),
              TextButton(onPressed: () {}, child: const Text('Text')),
            ],
          ),
          theme: theme,
          locale: locale,
        );

        final dark = fillOf(tester, find.byType(FilledButton));
        expect(dark.color, p.secondary);
        expectPillShape(dark.shape, StudentSizes.controlLg);
        expect((dark.shape as RoundedRectangleBorder).side, BorderSide.none);
        expect(labelColour(tester, 'Dark'), p.onSecondary);

        final outline = fillOf(tester, find.byType(OutlinedButton));
        expect(outline.color, p.surface);
        expectPillShape(outline.shape, StudentSizes.controlLg);
        final outlineSide = (outline.shape as RoundedRectangleBorder).side;
        expect(outlineSide.color, p.border);
        expect(outlineSide.width, 1);
        expect(labelColour(tester, 'Outline'), p.fg1);

        final text = fillOf(tester, find.byType(TextButton));
        expect(text.color, isNull);
        expect(text.gradient, isNull);
        expectPillShape(text.shape, StudentSizes.tapMin);
        expect(labelColour(tester, 'Text'), p.accentDark);

        for (final (label, ground) in [
          ('Dark', p.secondary),
          ('Outline', p.surface),
          ('Text', p.bg),
        ]) {
          final style = DefaultTextStyle.of(
            tester.element(find.text(label)),
          ).style;
          expect(style.fontSize, 15, reason: label);
          expect(style.fontWeight, FontWeight.w700, reason: label);
          expect(
            contrastRatio(style.color!, ground),
            greaterThanOrEqualTo(4.5),
            reason: label,
          );
        }

        // The standard height is 52; the text button is the 48 tap target.
        expect(
          tester.getSize(pillOf(find.byType(FilledButton))).height,
          StudentSizes.controlLg,
        );
        expect(
          tester.getSize(pillOf(find.byType(OutlinedButton))).height,
          StudentSizes.controlLg,
        );
        expect(
          tester.getSize(pillOf(find.byType(TextButton))).height,
          StudentSizes.tapMin,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('$name: a disabled button is surface-2 with muted text', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          const Column(
            children: [
              FilledButton(onPressed: null, child: Text('Dark')),
              OutlinedButton(onPressed: null, child: Text('Outline')),
              TextButton(onPressed: null, child: Text('Text')),
            ],
          ),
          theme: theme,
          locale: locale,
        );
        expect(fillOf(tester, find.byType(FilledButton)).color, p.surface2);
        expect(fillOf(tester, find.byType(OutlinedButton)).color, p.surface2);
        // A text button has no fill to grey.
        expect(fillOf(tester, find.byType(TextButton)).color, isNull);
        for (final label in ['Dark', 'Outline', 'Text']) {
          expect(labelColour(tester, label), p.fg2, reason: label);
        }
        expect(contrastRatio(p.fg2, p.surface2), greaterThanOrEqualTo(4.5));
      });
    }

    test('no ripple and no Material fill: the pill paints itself', () {
      final theme = StudentTheme.light();
      for (final (name, style) in [
        ('Filled', theme.filledButtonTheme.style!),
        ('Outlined', theme.outlinedButtonTheme.style!),
        ('Text', theme.textButtonTheme.style!),
      ]) {
        expect(style.splashFactory, NoSplash.splashFactory, reason: name);
        for (final state in [
          WidgetState.pressed,
          WidgetState.hovered,
          WidgetState.focused,
        ]) {
          expect(
            style.overlayColor?.resolve({state}),
            Colors.transparent,
            reason: '$name $state',
          );
        }
        expect(style.backgroundColor?.resolve({}), Colors.transparent);
        expectPillShape(
          style.shape!.resolve({})!,
          name == 'Text' ? StudentSizes.tapMin : StudentSizes.controlLg,
          reason: name,
        );
        expect(style.backgroundBuilder, isNotNull, reason: name);
        // The icon follows the label colour, also a button's own.
        expect(style.iconColor, isNull, reason: name);
      }
    });

    for (final (kind, build) in <(String, Widget Function(VoidCallback))>[
      (
        'Filled',
        (tap) => FilledButton(onPressed: tap, child: const Text('Go')),
      ),
      (
        'Outlined',
        (tap) => OutlinedButton(onPressed: tap, child: const Text('Go')),
      ),
      ('Text', (tap) => TextButton(onPressed: tap, child: const Text('Go'))),
    ]) {
      testWidgets('$kind: a press scales the pill to 0.97 in 120 ms', (
        tester,
      ) async {
        var taps = 0;
        await pumpOnPage(
          tester,
          build(() => taps++),
          theme: StudentTheme.light(),
        );
        final button = find.bySubtype<ButtonStyleButton>();
        final animated = tester.widget<AnimatedScale>(
          find.descendant(
            of: pillOf(button),
            matching: find.byType(AnimatedScale),
          ),
        );
        expect(animated.duration, StudentMotion.fast);
        expect(animated.curve, StudentMotion.easing);
        expect(scaleOf(tester, button), 1);

        final gesture = await tester.startGesture(tester.getCenter(button));
        await tester.pump(kPressTimeout);
        await tester.pump(StudentMotion.fast);
        expect(scaleOf(tester, button), closeTo(0.97, 0.0001));

        await gesture.up();
        await tester.pump();
        await tester.pump(StudentMotion.fast);
        expect(scaleOf(tester, button), 1);
        expect(taps, 1);
      });

      testWidgets('$kind: with less motion a press tints, never scales', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          build(() {}),
          theme: StudentTheme.light(),
          reduceMotion: true,
        );
        final button = find.bySubtype<ButtonStyleButton>();
        final gesture = await tester.startGesture(tester.getCenter(button));
        await tester.pump(kPressTimeout);
        await tester.pump(StudentMotion.fast);
        expect(scaleOf(tester, button), 1);
        final tint = find
            .descendant(of: pillOf(button), matching: find.byType(DecoratedBox))
            .evaluate()
            .map((e) => e.widget as DecoratedBox)
            .where((box) => box.position == DecorationPosition.foreground);
        expect(tint, hasLength(1), reason: 'the press still shows');
        await gesture.up();
        await tester.pump();
      });
    }

    testWidgets('a keyboard focus draws a ring in the label colour', (
      tester,
    ) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await pumpOnPage(
        tester,
        FilledButton(
          focusNode: focus,
          onPressed: () {},
          child: const Text('Go'),
        ),
        theme: StudentTheme.light(),
      );
      focus.requestFocus();
      await tester.pump();
      final rings = find
          .descendant(
            of: pillOf(find.byType(FilledButton)),
            matching: find.byType(DecoratedBox),
          )
          .evaluate()
          .map((e) => (e.widget as DecoratedBox).decoration)
          .whereType<ShapeDecoration>()
          .where((d) => d.color == null && d.gradient == null);
      expect(rings, hasLength(1));
      final ring = rings.single.shape as RoundedRectangleBorder;
      // 3 inside the edge, so it follows the pill's corners.
      expect(
        ring.borderRadius,
        BorderRadius.circular(StudentSizes.controlLg / 2 - 3),
      );
      final side = ring.side;
      expect(side.color, StudentPalette.light.onSecondary);
      expect(side.width, 2);
    });

    /// The focus ring a button's pill draws, if any.
    List<BorderSide> ringsOf(Finder button) => find
        .descendant(of: pillOf(button), matching: find.byType(DecoratedBox))
        .evaluate()
        .map((e) => (e.widget as DecoratedBox).decoration)
        .whereType<ShapeDecoration>()
        .where((d) => d.color == null && d.gradient == null)
        .map((d) => (d.shape as RoundedRectangleBorder).side)
        .where((side) => side != BorderSide.none)
        .toList();

    /// The reduce-motion press tint a button's pill draws, if any.
    List<Color?> tintsOf(Finder button) => find
        .descendant(of: pillOf(button), matching: find.byType(DecoratedBox))
        .evaluate()
        .map((e) => e.widget as DecoratedBox)
        .where((box) => box.position == DecorationPosition.foreground)
        .map((box) => (box.decoration as ShapeDecoration).color)
        .toList();

    for (final (name, theme, p, locale) in themes) {
      for (final reduceMotion in [false, true]) {
        testWidgets(
          '$name${reduceMotion ? ', less motion' : ''}: a text button in its '
          'own colour on the shell app bar rings and tints in that colour',
          (tester) async {
            FocusManager.instance.highlightStrategy =
                FocusHighlightStrategy.alwaysTraditional;
            addTearDown(
              () => FocusManager.instance.highlightStrategy =
                  FocusHighlightStrategy.automatic,
            );
            final focus = FocusNode();
            addTearDown(focus.dispose);
            useSurface(tester, const Size(360, 640));
            await tester.pumpWidget(
              localized(
                Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(disableAnimations: reduceMotion),
                    child: Scaffold(
                      appBar: AppBar(
                        title: const Text('Notifications'),
                        actions: [
                          // As Notifications "Read all" and the dev crash
                          // log's "Clear" do.
                          TextButton(
                            focusNode: focus,
                            onPressed: () {},
                            style: TextButton.styleFrom(
                              foregroundColor: context.palette.onShell,
                            ),
                            child: const Text('Read all'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                locale: locale,
                theme: theme,
              ),
            );
            final button = find.byType(TextButton);
            expect(labelColour(tester, 'Read all'), p.onShell);

            focus.requestFocus();
            await tester.pump();
            final rings = ringsOf(button);
            expect(rings, hasLength(1));
            expect(rings.single.color, p.onShell, reason: 'the label colour');
            expect(rings.single.width, 2);
            expect(
              contrastRatio(p.onShell, p.shell),
              greaterThanOrEqualTo(3),
              reason: 'the ring reads on the shell',
            );

            final gesture = await tester.startGesture(tester.getCenter(button));
            await tester.pump(kPressTimeout);
            await tester.pump(StudentMotion.fast);
            if (reduceMotion) {
              expect(scaleOf(tester, button), 1);
              expect(tintsOf(button), [p.onShell.withValues(alpha: 0.12)]);
            } else {
              expect(scaleOf(tester, button), closeTo(0.97, 0.0001));
              expect(tintsOf(button), isEmpty);
            }
            await gesture.up();
            await tester.pump();
          },
        );
      }
    }

    testWidgets('the ring follows touch and keyboard with the focus kept', (
      tester,
    ) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await pumpOnPage(
        tester,
        OutlinedButton(
          focusNode: focus,
          onPressed: () {},
          child: const Text('Go'),
        ),
        theme: StudentTheme.light(),
      );
      final button = find.byType(OutlinedButton);
      focus.requestFocus();
      await tester.pump();
      expect(ringsOf(button), hasLength(1));

      // A touch on the screen: the focus stays, the ring goes.
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTouch;
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      expect(ringsOf(button), isEmpty);

      // A key press: the ring comes back.
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      await tester.pump();
      expect(ringsOf(button), hasLength(1));
      expect(ringsOf(button).single.color, StudentPalette.light.fg1);
    });

    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: the danger outline is crimson on the page', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          Builder(
            builder: (context) => OutlinedButton(
              style: StudentButtonStyles.dangerOutline(context),
              onPressed: () {},
              child: const Text('Delete'),
            ),
          ),
          theme: theme,
          locale: locale,
        );
        final button = find.byType(OutlinedButton);
        final fill = fillOf(tester, button);
        expect(fill.color, p.bg);
        expectPillShape(fill.shape, StudentSizes.controlLg);
        final side = (fill.shape as RoundedRectangleBorder).side;
        expect(side.color, p.danger);
        expect(side.width, 1.5);
        expect(labelColour(tester, 'Delete'), p.danger);
        expect(contrastRatio(p.danger, p.bg), greaterThanOrEqualTo(4.5));
        expect(tester.getSize(pillOf(button)).height, StudentSizes.controlLg);
      });
    }

    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: in the summary block the dark pill is the cream '
          'pill and the outline pill the shell card', (tester) async {
        await pumpOnPage(
          tester,
          Builder(
            builder: (context) => ColoredBox(
              color: context.palette.shell,
              child: Column(
                children: [
                  FilledButton(
                    style: StudentButtonStyles.darkOnShell(
                      context,
                      size: StudentButtonSize.md,
                    ),
                    onPressed: () {},
                    child: const Text('Paid'),
                  ),
                  OutlinedButton(
                    style: StudentButtonStyles.outlineOnShell(context),
                    onPressed: () {},
                    child: const Text('Language'),
                  ),
                ],
              ),
            ),
          ),
          theme: theme,
          locale: locale,
        );
        final dark = find.byType(FilledButton);
        final darkFill = fillOf(tester, dark);
        expect(darkFill.color, p.onShell);
        expectPillShape(darkFill.shape, StudentSizes.controlMd);
        expect(labelColour(tester, 'Paid'), p.shell);
        expect(contrastRatio(p.shell, p.onShell), greaterThanOrEqualTo(4.5));
        expect(tester.getSize(pillOf(dark)).height, StudentSizes.controlMd);
        expect(
          tester.getSize(dark).height,
          greaterThanOrEqualTo(StudentSizes.tapMin),
        );

        final outline = find.byType(OutlinedButton);
        final outlineFill = fillOf(tester, outline);
        expect(outlineFill.color, p.shellSurface);
        expect(
          (outlineFill.shape as RoundedRectangleBorder).side.color,
          p.shellBorder,
        );
        expect(labelColour(tester, 'Language'), p.onShell);
        expect(
          contrastRatio(p.onShell, p.shellSurface),
          greaterThanOrEqualTo(4.5),
        );
        expect(tester.getSize(pillOf(outline)).height, StudentSizes.controlLg);
      });
    }

    testWidgets('the four sizes: 36, 44, 52 and 58, never under a 48 tap', (
      tester,
    ) async {
      await pumpOnPage(
        tester,
        Builder(
          builder: (context) => Column(
            children: [
              for (final size in StudentButtonSize.values)
                FilledButton(
                  key: ValueKey(size),
                  style: StudentButtonStyles.dark(context, size: size),
                  onPressed: () {},
                  child: Text(size.name),
                ),
            ],
          ),
        ),
        theme: StudentTheme.light(),
      );
      for (final (size, height, font) in [
        (StudentButtonSize.sm, 36.0, 13.0),
        (StudentButtonSize.md, 44.0, 14.0),
        (StudentButtonSize.lg, 52.0, 15.0),
        (StudentButtonSize.xl, 58.0, 17.0),
      ]) {
        expect(size.height, height);
        final button = find.byKey(ValueKey(size));
        expect(tester.getSize(pillOf(button)).height, height, reason: '$size');
        expect(
          tester.getSize(button).height,
          greaterThanOrEqualTo(StudentSizes.tapMin),
          reason: '$size tap',
        );
        final style = DefaultTextStyle.of(
          tester.element(find.text(size.name)),
        ).style;
        expect(style.fontSize, font, reason: '$size');
        // Every size keeps the 22 px button line.
        expect(style.height! * font, closeTo(22, 0.01), reason: '$size');
      }
    });

    for (final (name, theme, _, locale) in themes) {
      testWidgets('$name: long labels at three times text fit a 320 phone', (
        tester,
      ) async {
        final label = locale == hindi
            ? 'फीस खोलें, फिर किस्तों की योजना देखें'
            : 'Open Fees, then check the instalment plan';
        await pumpOnPage(
          tester,
          Builder(
            builder: (context) => Column(
              children: [
                FilledButton(onPressed: () {}, child: Text(label)),
                OutlinedButton(onPressed: () {}, child: Text(label)),
                TextButton(onPressed: () {}, child: Text(label)),
                OutlinedButton(
                  style: StudentButtonStyles.dangerOutline(context),
                  onPressed: () {},
                  child: Text(label),
                ),
              ],
            ),
          ),
          theme: theme,
          locale: locale,
          textScale: 3,
          size: const Size(320, 568),
        );
        expect(tester.takeException(), isNull);
        final buttons = find.bySubtype<ButtonStyleButton>();
        expect(buttons, findsNWidgets(4));
        for (var i = 0; i < 4; i++) {
          final size = tester.getSize(buttons.at(i));
          expect(size.width, lessThanOrEqualTo(320 - 32));
          expect(size.height, greaterThanOrEqualTo(StudentSizes.tapMin));
        }
      });
    }
  });

  group('fields (.input): 56 high, radius 16, grey with a hairline', () {
    for (final (name, theme, p, locale) in themes) {
      testWidgets(name, (tester) async {
        final fields = theme.inputDecorationTheme;
        expect(fields.filled, isTrue);
        expect(fields.fillColor, p.surface);
        for (final (what, border, colour, width) in [
          ('enabled', fields.enabledBorder, p.border, 1.0),
          ('border', fields.border, p.border, 1.0),
          ('focused', fields.focusedBorder, p.focusRing, 2.0),
          ('error', fields.errorBorder, p.danger, 1.0),
          ('focused error', fields.focusedErrorBorder, p.danger, 2.0),
        ]) {
          final outline = border as OutlineInputBorder;
          expect(
            outline.borderRadius,
            BorderRadius.circular(StudentRadii.field),
            reason: what,
          );
          expect(outline.borderSide.color, colour, reason: what);
          expect(outline.borderSide.width, width, reason: what);
        }

        await pumpOnPage(
          tester,
          const TextField(decoration: InputDecoration(hintText: 'Type here')),
          theme: theme,
          locale: locale,
        );
        expect(
          tester.getSize(find.byType(TextField)).height,
          greaterThanOrEqualTo(StudentSizes.field),
        );
        if (locale == english) {
          expect(tester.getSize(find.byType(TextField)).height, 56);
        }
        expect(
          contrastRatio(p.fg2, p.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'the hint on the field',
        );
      });
    }

    testWidgets('a labelled field at three times text in Hindi fits 320', (
      tester,
    ) async {
      await pumpOnPage(
        tester,
        const TextField(
          decoration: InputDecoration(
            labelText: 'मोबाइल नंबर',
            helperText: 'वही नंबर जो आपके सेंटर के पास है',
            helperMaxLines: 4,
          ),
        ),
        theme: StudentTheme.light(devanagari: true),
        locale: hindi,
        textScale: 3,
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('cards, rows and pills', () {
    for (final (name, theme, p, _) in themes) {
      test(
        '$name: a card is radius 18, the card grey, no border or shadow',
        () {
          final card = theme.cardTheme;
          expect(card.color, p.surface);
          expect(card.elevation, 0);
          final shape = card.shape! as RoundedRectangleBorder;
          expect(shape.borderRadius, BorderRadius.circular(StudentRadii.card));
          expect(shape.side, BorderSide.none);
        },
      );
    }

    testWidgets('a list row is at least 56 high and stays ink when chosen', (
      tester,
    ) async {
      final theme = StudentTheme.light();
      expect(theme.listTileTheme.selectedColor, StudentPalette.light.fg1);
      await pumpOnPage(
        tester,
        const ListTile(title: Text('Appearance'), selected: true),
        theme: theme,
      );
      expect(
        tester.getSize(find.byType(ListTile)).height,
        greaterThanOrEqualTo(56),
      );
      expect(labelColour(tester, 'Appearance'), StudentPalette.light.fg1);
    });

    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: a chip is a 36 pill; chosen is the dark pill', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          Wrap(
            children: [
              FilterChip(
                label: const Text('All'),
                selected: true,
                onSelected: (_) {},
              ),
              FilterChip(
                label: const Text('Follow-up'),
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
          theme: theme,
          locale: locale,
        );
        final chips = theme.chipTheme;
        expect(chips.color?.resolve({WidgetState.selected}), p.secondary);
        expect(chips.color?.resolve({}), p.bg);
        expect(chips.shape, isA<StadiumBorder>());
        expect(chips.showCheckmark, isFalse);
        expect(labelColour(tester, 'All'), p.onSecondary);
        expect(labelColour(tester, 'Follow-up'), p.fg1);
        expect(
          contrastRatio(p.onSecondary, p.secondary),
          greaterThanOrEqualTo(4.5),
        );
        final chip = find.ancestor(
          of: find.text('All'),
          matching: find.byType(Material),
        );
        if (locale == english) {
          expect(tester.getSize(chip.first).height, StudentSizes.controlSm);
        }
        expect(
          tester.getSize(find.byType(FilterChip).first).height,
          greaterThanOrEqualTo(StudentSizes.tapMin),
        );
      });
    }

    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: segmented tabs are a grey pill track', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('English')),
              ButtonSegment(value: 1, label: Text('हिन्दी')),
            ],
            selected: const {0},
            onSelectionChanged: (_) {},
          ),
          theme: theme,
          locale: locale,
        );
        final style = theme.segmentedButtonTheme.style!;
        expect(style.backgroundColor?.resolve({WidgetState.selected}), p.bg);
        expect(style.backgroundColor?.resolve({}), p.surface);
        expect(style.shape?.resolve({}), isA<StadiumBorder>());
        final side = style.side!.resolve({})!;
        expect(side.color, p.surface);
        expect(side.width, 4);
        final label = DefaultTextStyle.of(
          tester.element(find.text('English')),
        ).style;
        expect(label.fontSize, 14);
        expect(label.fontWeight, FontWeight.w700);
        expect(label.color, p.fg1);
        expect(
          tester.getSize(find.byType(SegmentedButton<int>)).height,
          greaterThanOrEqualTo(StudentSizes.tapMin),
        );
        expect(tester.takeException(), isNull);
      });
    }

    for (final (name, theme, p, _) in themes) {
      test('$name: switch, check and radio', () {
        const on = {WidgetState.selected};
        const off = <WidgetState>{};
        final switches = theme.switchTheme;
        expect(switches.trackColor?.resolve(on), p.accent);
        expect(switches.trackColor?.resolve(off), p.surface2);
        expect(switches.thumbColor?.resolve(on), p.onAccent);
        expect(switches.thumbColor?.resolve(off), p.outline);
        expect(switches.trackOutlineColor?.resolve(off), p.outline);
        // The off thumb and outline show the state on the page (3:1).
        expect(contrastRatio(p.outline, p.bg), greaterThanOrEqualTo(3));
        expect(contrastRatio(p.outline, p.surface2), greaterThanOrEqualTo(3));
        // The on thumb shows on the orange track.
        expect(contrastRatio(p.onAccent, p.accent), greaterThanOrEqualTo(3));

        final check = theme.checkboxTheme;
        final rest = WidgetStateProperty.resolveAs<BorderSide?>(
          check.side,
          off,
        )!;
        expect(rest.color, p.fg1);
        expect(rest.width, 2);
        expect(
          (check.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(StudentRadii.sm * 18 / 24),
        );
        expect(theme.radioTheme.fillColor?.resolve(off), p.fg1);
      });
    }
  });

  group('snack bar, sheet and dialog', () {
    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: a snack bar is the shell with its text', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Copied'),
                  action: SnackBarAction(label: 'Undo', onPressed: () {}),
                ),
              ),
              child: const Text('Show'),
            ),
          ),
          theme: theme,
          locale: locale,
        );
        await tester.tap(find.text('Show'));
        await tester.pumpAndSettle();

        final snack = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(SnackBar),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(snack.color, p.shell);
        expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
        expect(labelColour(tester, 'Copied'), p.onShell);
        expect(contrastRatio(p.onShell, p.shell), greaterThanOrEqualTo(4.5));
        expect(
          contrastRatio(theme.snackBarTheme.actionTextColor!, p.shell),
          greaterThanOrEqualTo(4.5),
        );
      });
    }

    test('sheets and dialogs take the page colour and radius 22', () {
      for (final (name, theme, p, _) in themes) {
        final sheet = theme.bottomSheetTheme;
        expect(sheet.modalBackgroundColor, p.bg, reason: name);
        expect(
          (sheet.shape! as RoundedRectangleBorder).borderRadius,
          const BorderRadius.vertical(top: Radius.circular(StudentRadii.xl)),
        );
        final dialog = theme.dialogTheme;
        expect(dialog.backgroundColor, p.bg, reason: name);
        expect(
          (dialog.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(StudentRadii.xl),
        );
      }
    });

    for (final reduceMotion in [false, true]) {
      testWidgets(
        reduceMotion
            ? 'with less motion a sheet just appears'
            : 'a bottom sheet opens in 320 ms',
        (tester) async {
          await pumpOnPage(
            tester,
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  sheetAnimationStyle: StudentTheme.sheetAnimation(context),
                  builder: (_) => const SizedBox(
                    height: 200,
                    child: Center(child: Text('Sheet')),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
            theme: StudentTheme.light(),
            reduceMotion: reduceMotion,
          );
          final style = StudentTheme.sheetAnimation(
            tester.element(find.text('Open')),
          );
          if (reduceMotion) {
            expect(style.duration, Duration.zero);
          } else {
            expect(style.duration, StudentMotion.slow);
            expect(style.reverseDuration, StudentMotion.slow);
          }

          await tester.tap(find.text('Open'));
          await tester.pump();
          double progress() => ModalRoute.of(
            tester.element(find.text('Sheet')),
          )!.animation!.value;
          if (reduceMotion) {
            await tester.pump();
            expect(progress(), 1);
          } else {
            await tester.pump(const Duration(milliseconds: 300));
            expect(progress(), lessThan(1));
            await tester.pump(const Duration(milliseconds: 21));
            expect(progress(), 1);
          }
        },
      );
    }
  });

  group('screen change: a 200 ms slide', () {
    test('every platform slides in 200 ms', () {
      final builders = StudentTheme.light().pageTransitionsTheme.builders;
      expect(
        builders[TargetPlatform.android],
        isA<StudentPageTransitionsBuilder>(),
      );
      expect(
        builders[TargetPlatform.android]!.transitionDuration,
        StudentMotion.base,
      );
      expect(
        builders[TargetPlatform.android]!.reverseTransitionDuration,
        StudentMotion.base,
      );
    });

    for (final reduceMotion in [false, true]) {
      testWidgets(
        reduceMotion
            ? 'with less motion the next screen just appears'
            : 'the next screen slides in from the side',
        (tester) async {
          useSurface(tester, const Size(360, 640));
          await tester.pumpWidget(
            MaterialApp(
              theme: StudentTheme.light(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduceMotion),
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const Scaffold(
                            body: Align(
                              alignment: Alignment.topLeft,
                              child: Text('Second'),
                            ),
                          ),
                        ),
                      ),
                      child: const Text('Next'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Next'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 60));
          final x = tester.getTopLeft(find.text('Second')).dx;
          if (reduceMotion) {
            expect(x, 0);
          } else {
            expect(x, greaterThan(0));
            expect(x, lessThan(360));
          }
          await tester.pump(const Duration(milliseconds: 141));
          expect(tester.getTopLeft(find.text('Second')).dx, 0);
          expect(
            ModalRoute.of(
              tester.element(find.text('Second')),
            )!.transitionDuration,
            StudentMotion.base,
          );
        },
      );
    }
  });

  test('light status-bar icons on the shell in both themes', () {
    for (final (name, theme, _, _) in themes) {
      expect(
        theme.appBarTheme.systemOverlayStyle,
        SystemUiOverlayStyle.light,
        reason: name,
      );
    }
  });
}
