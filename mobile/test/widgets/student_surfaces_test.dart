import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/api_list_screen.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../support/contrast.dart';
import '../support/screen.dart';

/// student_app #102: the shared surfaces in the rvm-ds@1 look. A card
/// (`.card`) is the card grey at radius 18 with no border or shadow; a list
/// row (`.row`) is at least 56 high with its icon in a 40 x 40 grey box; a
/// pill (`.pill`) is 24 high and round; the loading state is grey blocks
/// (`.sk`, `.sk.big`). Each fits a 320 phone at three times text, in Hindi.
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

  BoxDecoration boxOf(WidgetTester tester, Finder of) =>
      tester
              .widget<Container>(
                find.descendant(of: of, matching: find.byType(Container)).first,
              )
              .decoration!
          as BoxDecoration;

  Color colourOf(WidgetTester tester, String label) => tester
      .widget<RichText>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      )
      .text
      .style!
      .color!;

  group('StudentCard', () {
    for (final (name, theme, p, _) in themes) {
      testWidgets('$name: the card grey, radius 18, no border, no shadow', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          const StudentCard(child: Text('Today')),
          theme: theme,
        );
        final box = boxOf(tester, find.byType(StudentCard));
        expect(box.color, p.surface);
        expect(box.borderRadius, BorderRadius.circular(StudentRadii.card));
        expect(box.border, isNull);
        expect(box.boxShadow, isNull);
      });
    }

    testWidgets('a tint makes the highlight card', (tester) async {
      final p = StudentPalette.light;
      await pumpOnPage(
        tester,
        StudentCard(tint: p.accentTint, child: const Text('You were selected')),
        theme: StudentTheme.light(),
      );
      expect(boxOf(tester, find.byType(StudentCard)).color, p.accentTint);
    });
  });

  group('ModuleCard', () {
    for (final (name, theme, p, _) in themes) {
      testWidgets('$name: a card; one that opens something ends in a '
          'chevron and shows the tap', (tester) async {
        var taps = 0;
        await pumpOnPage(
          tester,
          Column(
            children: [
              const ModuleCard(child: Text('Plain')),
              const SizedBox(height: 12),
              ModuleCard(onTap: () => taps++, child: const Text('Opens')),
            ],
          ),
          theme: theme,
        );
        final plain = boxOf(
          tester,
          find.ancestor(
            of: find.text('Plain'),
            matching: find.byType(ModuleCard),
          ),
        );
        expect(plain.color, p.surface);
        expect(plain.borderRadius, BorderRadius.circular(StudentRadii.card));
        expect(plain.border, isNull);
        expect(
          find.descendant(
            of: find.ancestor(
              of: find.text('Plain'),
              matching: find.byType(ModuleCard),
            ),
            matching: find.byIcon(Icons.chevron_right_rounded),
          ),
          findsNothing,
        );

        final opens = find.ancestor(
          of: find.text('Opens'),
          matching: find.byType(ModuleCard),
        );
        // The fill is the card's own; a clear Material lies over it, so the
        // press and the keyboard focus show on the card (not under it).
        final fill = boxOf(tester, opens);
        expect(fill.color, p.surface);
        expect(fill.borderRadius, BorderRadius.circular(StudentRadii.card));
        final material = tester.widget<Material>(
          find.descendant(of: opens, matching: find.byType(Material)).first,
        );
        expect(material.type, MaterialType.transparency);
        final ink = tester.widget<InkWell>(
          find.descendant(of: opens, matching: find.byType(InkWell)),
        );
        expect(ink.borderRadius, BorderRadius.circular(StudentRadii.card));
        // At least a list row (56) in the tight card (8 above and below).
        expect(
          tester.getSize(opens).height,
          greaterThanOrEqualTo(ModuleCard.minHeight),
        );
        expect(ModuleCard.minHeight, 72);
        final chevron = find.descendant(
          of: opens,
          matching: find.byIcon(Icons.chevron_right_rounded),
        );
        expect(chevron, findsOneWidget);
        expect(
          contrastRatio(
            IconTheme.of(tester.element(chevron)).color ??
                tester.widget<Icon>(chevron).color!,
            p.surface,
          ),
          greaterThanOrEqualTo(3),
        );
        await tester.tap(find.text('Opens'));
        expect(taps, 1);
      });
    }
  });

  group('StudentPill', () {
    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: 24 high, round, 12 px at 700, the four tones', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StudentPill(label: 'ITI'),
              StudentPill(label: 'Fully paid', tone: StudentPillTone.good),
              StudentPill(label: 'Overdue', tone: StudentPillTone.bad),
              StudentPill(label: 'In progress', tone: StudentPillTone.inverse),
            ],
          ),
          theme: theme,
          locale: locale,
        );
        for (final (label, fill, ink) in [
          ('ITI', p.surface2, p.fg1),
          ('Fully paid', p.yellowTint, p.fg1),
          ('Overdue', p.dangerSoft, p.danger),
          ('In progress', p.secondary, p.onSecondary),
        ]) {
          final pill = find.ancestor(
            of: find.text(label),
            matching: find.byType(StudentPill),
          );
          final box = boxOf(tester, pill);
          expect(box.color, fill, reason: label);
          expect(
            box.borderRadius,
            BorderRadius.circular(StudentRadii.full),
            reason: label,
          );
          expect(colourOf(tester, label), ink, reason: label);
          expect(
            contrastRatio(ink, fill),
            greaterThanOrEqualTo(4.5),
            reason: label,
          );
          if (locale == english) {
            expect(tester.getSize(pill).height, 24, reason: label);
          }
          final style = tester
              .widget<RichText>(
                find.descendant(
                  of: find.text(label),
                  matching: find.byType(RichText),
                ),
              )
              .text
              .style!;
          expect(style.fontSize, 12, reason: label);
          expect(style.fontWeight, FontWeight.w700, reason: label);
        }
      });
    }

    testWidgets('a pill keeps the colours its screen gives it', (tester) async {
      final p = StudentPalette.light;
      await pumpOnPage(
        tester,
        StudentPill(
          label: 'Fee paid',
          icon: Icons.verified_rounded,
          color: p.onYellow,
          background: p.yellow,
        ),
        theme: StudentTheme.light(),
      );
      expect(boxOf(tester, find.byType(StudentPill)).color, p.yellow);
      expect(colourOf(tester, 'Fee paid'), p.onYellow);
    });
  });

  group('list rows', () {
    for (final (name, theme, p, locale) in themes) {
      testWidgets('$name: a row is at least 56, its icon in a 40 box, '
          'a hairline between rows', (tester) async {
        await pumpOnPage(
          tester,
          StudentCard(
            child: Column(
              children: [
                StudentModuleTile(
                  icon: Icons.schedule_rounded,
                  title: 'Timetable',
                  detail: 'Your classes this week',
                  onTap: () {},
                  showDivider: true,
                ),
                StudentModuleTile(
                  icon: Icons.payments_outlined,
                  title: 'Fees',
                  detail: 'Instalments and receipts',
                  onTap: () {},
                ),
              ],
            ),
          ),
          theme: theme,
          locale: locale,
        );
        final rows = find.byType(StudentModuleTile);
        for (var i = 0; i < 2; i++) {
          expect(tester.getSize(rows.at(i)).height, greaterThanOrEqualTo(56));
        }
        final iconBox = find.byType(StudentIconBox).first;
        expect(tester.getSize(iconBox), const Size(40, 40));
        final box = boxOf(tester, iconBox);
        expect(box.color, p.surface2);
        expect(box.borderRadius, BorderRadius.circular(StudentRadii.md));
        expect(
          tester
              .widget<Icon>(
                find.descendant(of: iconBox, matching: find.byType(Icon)),
              )
              .color,
          p.fg1,
        );
        expect(
          find.descendant(of: rows.at(0), matching: find.byType(Divider)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: rows.at(1), matching: find.byType(Divider)),
          findsNothing,
        );
        expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(2));
        expect(colourOf(tester, 'Your classes this week'), p.fg2);
        expect(contrastRatio(p.fg2, p.surface), greaterThanOrEqualTo(4.5));
      });
    }

    for (final (name, theme, p, _) in themes) {
      testWidgets('$name: a shortcut tile is a card with the icon box', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          SizedBox(
            width: 160,
            child: StudentActionTile(
              icon: Icons.payments_outlined,
              title: 'Fees',
              detail: 'Pay an instalment',
              onTap: () {},
            ),
          ),
          theme: theme,
        );
        final material = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(StudentActionTile),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(material.color, p.surface);
        expect(material.borderRadius, BorderRadius.circular(StudentRadii.card));
        expect(find.byType(StudentIconBox), findsOneWidget);
      });
    }

    testWidgets('rows, tiles and pills fit a 320 phone at three times text '
        'in Hindi', (tester) async {
      final p = StudentPalette.light;
      await pumpOnPage(
        tester,
        Column(
          children: [
            StudentCard(
              child: StudentModuleTile(
                icon: Icons.event_available_outlined,
                title: 'विज़िट और मुफ़्त लेक्चर',
                detail: 'सेंटर पर डेमो क्लास या काउंसलर से बात बुक करें',
                onTap: () {},
              ),
            ),
            const SizedBox(height: 12),
            StudentActionTile(
              icon: Icons.payments_outlined,
              title: 'फीस और रसीदें',
              detail: 'किस्त भरें और रसीद डाउनलोड करें',
              onTap: () {},
            ),
            const SizedBox(height: 12),
            ModuleCard(
              onTap: () {},
              child: const Text('शिकायत: क्लास का समय बदल गया है'),
            ),
            const SizedBox(height: 12),
            StudentPill(
              label: 'फीस बाकी',
              icon: Icons.schedule_rounded,
              color: p.danger,
              background: p.dangerSoft,
            ),
          ],
        ),
        theme: StudentTheme.light(devanagari: true),
        locale: hindi,
        textScale: 3,
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('SkeletonCard (state: loading)', () {
    for (final (name, theme, p, _) in themes) {
      testWidgets('$name: a short line, a card block and a longer line', (
        tester,
      ) async {
        await pumpOnPage(
          tester,
          const SkeletonCard(),
          theme: theme,
          reduceMotion: true,
        );
        final boxes = find.byType(ShimmerBox);
        expect(boxes, findsNWidgets(3));
        final width = tester.getSize(find.byType(SkeletonCard)).width;
        for (final (i, height, radius, share) in [
          (0, 16.0, StudentRadii.sm, 0.55),
          (1, 88.0, StudentRadii.card, 1.0),
          (2, 16.0, StudentRadii.sm, 0.8),
        ]) {
          final size = tester.getSize(boxes.at(i));
          expect(size.height, height, reason: 'block $i');
          expect(size.width, closeTo(width * share, 0.5), reason: 'block $i');
          final box = boxOf(tester, boxes.at(i));
          expect(box.borderRadius, BorderRadius.circular(radius));
          // With less motion: the plain grey block, no band.
          expect(box.color, p.surface2);
          expect(box.gradient, isNull);
        }
        // Blocks sit 16 apart, as the design system's loading state lays
        // them in the working area.
        expect(
          tester.getTopLeft(boxes.at(1)).dy -
              tester.getBottomLeft(boxes.at(0)).dy,
          16,
        );
      });
    }

    double opacityOf(WidgetTester tester, Finder box) => tester
        .widget<FadeTransition>(
          find.descendant(of: box, matching: find.byType(FadeTransition)),
        )
        .opacity
        .value;

    testWidgets('the grey blocks pulse (rvm-ds@1 "grey blocks pulse while '
        'data arrives"): to half strength and back, every 1.6 s, together', (
      tester,
    ) async {
      final p = StudentPalette.light;
      await pumpOnPage(
        tester,
        const SkeletonCard(),
        theme: StudentTheme.light(),
      );
      final block = find.byType(ShimmerBox).at(1);
      // One flat grey block, no band.
      expect(boxOf(tester, block).color, p.surface2);
      expect(boxOf(tester, block).gradient, isNull);
      expect(opacityOf(tester, block), 1);
      await tester.pump(ShimmerBox.halfPulse);
      expect(opacityOf(tester, block), closeTo(ShimmerBox.dimmest, 0.01));
      // Every block of the card is at the same point of the pulse.
      for (var i = 0; i < 3; i++) {
        expect(
          opacityOf(tester, find.byType(ShimmerBox).at(i)),
          closeTo(ShimmerBox.dimmest, 0.01),
        );
      }
      await tester.pump(ShimmerBox.halfPulse);
      expect(opacityOf(tester, block), closeTo(1, 0.01));
      expect(tester.binding.hasScheduledFrame, isTrue);
    });

    testWidgets('with less motion the shimmer stands still', (tester) async {
      await pumpOnPage(
        tester,
        const SkeletonCard(),
        theme: StudentTheme.light(),
        reduceMotion: true,
      );
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      // The plain grey blocks, at full strength: no fade over them.
      expect(
        find.descendant(
          of: find.byType(SkeletonCard),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
    });
  });
}
