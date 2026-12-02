import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/brand_mark.dart';
import 'package:rvm_student/widgets/data_text.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../support/bundled_fonts.dart';
import '../support/page_looks.dart';
import '../support/screen.dart';

/// student_app #102, the shared components' rvm-ds@1 template pass:
/// DataText, RvmMark, StudentWordmark, ScrollableCenter, SkeletonCard,
/// SkeletonList, StudentEmptyState and StudentErrorState (ModuleCard is in
/// student_surfaces_test). Each state is checked in every page look: a
/// common phone, 3x text on 320 x 568 in English, Hindi, the long-text
/// locale and Dark, the keyboard open, and a tablet.
void main() {
  setUpAll(loadBundledFonts);

  Widget screen(Widget body) => Scaffold(
    appBar: AppBar(title: const Text('States')),
    body: body,
  );

  group('DataText', () {
    testWidgets('JetBrains Mono at the caption size (12) and 700, '
        'selectable, the same in every language', (tester) async {
      await tester.pumpWidget(
        localized(const Scaffold(body: DataText('req-7f3a')), locale: hindi),
      );
      final text = tester.widget<SelectableText>(find.byType(SelectableText));
      expect(text.style?.fontFamily, StudentFonts.mono);
      expect(text.style?.fontSize, 12);
      expect(text.style?.fontWeight, FontWeight.w700);
      expect(text.style?.color, StudentPalette.light.fg1);
    });
  });

  group('RvmMark and StudentWordmark', () {
    testWidgets('the mark in the logo orange, its height from the drawing; '
        'never under the design system\'s 56', (tester) async {
      await tester.pumpWidget(
        localized(const Scaffold(body: Center(child: RvmMark(size: 60)))),
      );
      final size = tester.getSize(find.byType(RvmMark));
      expect(size.width, 60);
      expect(size.height, closeTo(60 * 123.41 / 495.83, 0.01));
      expect(RvmMark.minWidth, 56);
      expect(() => RvmMark(size: RvmMark.minWidth - 1), throwsAssertionError);
    });

    for (final (name, locale, theme) in [
      ('Light', english, StudentTheme.light()),
      ('Dark, Hindi', hindi, StudentTheme.dark(devanagari: true)),
    ]) {
      testWidgets('$name: "Student" as the strong body text (Inter 700, '
          'no tracking) in the shell\'s cream, read as the app\'s name', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          localized(
            const Scaffold(body: Center(child: StudentWordmark(size: 26))),
            locale: locale,
            theme: theme,
          ),
        );
        final l10n = await AppLocalizations.delegate.load(locale);
        final text = tester.widget<Text>(find.text(l10n.brandStudent));
        final palette = theme.extension<StudentPalette>()!;
        expect(text.style?.fontFamily, StudentFonts.sans);
        expect(text.style?.fontWeight, FontWeight.w700);
        expect(text.style?.fontSize, 26);
        expect(text.style?.letterSpacing, 0);
        expect(text.style?.color, palette.onShell);
        expect(find.bySemanticsLabel(l10n.appTitle), findsOneWidget);
        semantics.dispose();
      });
    }
  });

  group('the centred states (`.center`)', () {
    testWidgets('empty: the icon in a 64 round on the card grey, the h2, '
        'the muted line and the screen\'s own action', (tester) async {
      useSurface(tester, const Size(360, 640));
      var taps = 0;
      await tester.pumpWidget(
        localized(
          screen(
            StudentEmptyState(
              icon: Icons.inbox_outlined,
              title: 'Nothing here yet.',
              message: 'When there is something to show, it appears here.',
              action: OutlinedButton(
                onPressed: () => taps++,
                child: const Text('Check again'),
              ),
            ),
          ),
        ),
      );
      final light = StudentPalette.light;
      final round = tester
          .widgetList<Container>(
            find.ancestor(
              of: find.byIcon(Icons.inbox_outlined),
              matching: find.byType(Container),
            ),
          )
          .first;
      final decoration = round.decoration! as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, light.surface);
      expect(tester.getSize(find.byWidget(round)), const Size.square(64));
      expect(
        tester.widget<Text>(find.text('Nothing here yet.')).style?.fontSize,
        22,
      );
      final line = tester.widget<Text>(
        find.text('When there is something to show, it appears here.'),
      );
      expect(line.style?.fontSize, 13);
      expect(line.style?.color, light.fg2);
      // Centred in the working area, the parts 12 apart.
      final title = tester.getRect(find.text('Nothing here yet.'));
      expect(title.center.dx, closeTo(180, 1));
      expect(
        title.top - tester.getRect(find.byWidget(round)).bottom,
        StudentStack.gap,
      );
      await tester.tap(find.text('Check again'));
      expect(taps, 1);
    });

    testWidgets('error: the reference as a caption over the mono id, Copy '
        'reference ID as the outline pill at 44 and Try again as the dark '
        'pill at 44, both centred under the words', (tester) async {
      useSurface(tester, const Size(360, 640));
      await tester.pumpWidget(
        localized(
          screen(
            StudentErrorState(
              failure: const ServerFailure.status(503, requestId: 'req-9'),
              onRetry: () {},
            ),
          ),
        ),
      );
      final l10n = await AppLocalizations.delegate.load(english);
      expect(
        tester.widget<Text>(find.text(l10n.requestIdLabel)).style?.fontSize,
        12,
      );
      expect(
        tester
            .widget<SelectableText>(find.byType(SelectableText))
            .style
            ?.fontFamily,
        StudentFonts.mono,
      );
      final copy = find.ancestor(
        of: find.text(l10n.copyRequestId),
        matching: find.bySubtype<OutlinedButton>(),
      );
      final retry = find.ancestor(
        of: find.text(l10n.retry),
        matching: find.bySubtype<FilledButton>(),
      );
      for (final button in [copy, retry]) {
        final layer = find.descendant(
          of: button,
          matching: find.byType(StudentPillLayer),
        );
        expect(tester.getSize(layer).height, StudentSizes.controlMd);
        expect(tester.getRect(button).center.dx, closeTo(180, 1));
      }
      expect(
        tester.widget<StudentPillLayer>(
          find.descendant(of: copy, matching: find.byType(StudentPillLayer)),
        ).color,
        StudentPalette.light.surface,
      );
      // The reference comes before Try again.
      expect(
        tester.getRect(copy).bottom,
        lessThan(tester.getRect(retry).top),
      );
    });

    testWidgets('a short screen scrolls the state rather than overflow; a '
        'tall one centres it', (tester) async {
      useSurface(tester, const Size(320, 300));
      await tester.pumpWidget(
        localized(
          screen(
            StudentErrorState(
              failure: const ServerFailure.status(503, requestId: 'req-9'),
              onRetry: () {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final scroll = find
          .descendant(
            of: find.byType(ScrollableCenter),
            matching: find.byType(Scrollable),
          )
          .first;
      expect(
        tester.state<ScrollableState>(scroll).position.maxScrollExtent,
        greaterThan(0),
      );

      // On a tall screen it is centred, with nothing to scroll.
      useSurface(tester, const Size(360, 900));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(scroll).position.maxScrollExtent,
        0,
      );
    });
  });

  group('SkeletonList (`state` loading)', () {
    testWidgets('its cards in the working area: 20 around and 16 apart on a '
        'phone, the working area\'s width on a tablet', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      useSurface(tester, const Size(360, 640));
      await tester.pumpWidget(
        localized(screen(const SkeletonList(count: 2))),
      );
      final cards = find.byType(SkeletonCard);
      expect(tester.getRect(cards.first).left, StudentPageBody.side);
      expect(tester.getRect(cards.first).right, 360 - StudentPageBody.side);
      expect(
        tester.getRect(cards.at(1)).top - tester.getRect(cards.first).bottom,
        StudentPageBody.gap,
      );

      useSurface(tester, const Size(1024, 768));
      await tester.pumpWidget(
        localized(screen(const SkeletonList(count: 2))),
      );
      expect(
        tester.getSize(find.byType(SkeletonCard).first).width,
        StudentPageBody.maxWidth,
      );
    });
  });

  for (final look in PageLook.values) {
    for (final (name, body) in <(String, Widget)>[
      ('loading', const SkeletonList()),
      (
        'empty',
        const StudentEmptyState(
          icon: Icons.inbox_outlined,
          title: 'Nothing here yet.',
          message: 'When there is something to show, it appears here.',
        ),
      ),
      (
        'error',
        StudentErrorState(
          failure: const ServerFailure.status(
            503,
            requestId: 'req-2026-11-25-0001',
          ),
          onRetry: () {},
        ),
      ),
    ]) {
      testWidgets('$name fits: ${look.label}', (tester) async {
        useLook(tester, look);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(lookApp(tester, look, screen(body)));
        await tester.pumpAndSettle();
        await expectPageFits(tester, look);
      });
    }
  }
}
