import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_list.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../support/bundled_fonts.dart';
import '../support/screen.dart';

/// student_app #102: the module screens' list row (rvm-ds@1 `.row` with no
/// icon box), the state pill, and the main action held under a page.
void main() {
  setUpAll(loadBundledFonts);

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(360, 640),
    double textScale = 1,
    Locale locale = english,
  }) async {
    useSurface(tester, size);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      localized(
        Scaffold(body: StudentPageBody(children: [child])),
        locale: locale,
        theme: StudentTheme.light(devanagari: locale == hindi),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('StudentListRow', () {
    testWidgets('its title, lines and pill, 56 or more high, the action at '
        'its end', (tester) async {
      var paid = 0;
      await pump(
        tester,
        StudentListCard(
          children: [
            StudentListRow(
              title: '15/11/2026',
              lines: const ['Due: ₹10000'],
              pill: const StudentStatusPill('overdue'),
              end: Builder(
                builder: (context) => FilledButton(
                  onPressed: () => paid++,
                  style: StudentButtonStyles.dark(
                    context,
                    size: StudentButtonSize.md,
                    expand: false,
                  ),
                  child: const Text('Pay'),
                ),
              ),
              showDivider: true,
            ),
            const StudentListRow(title: '01/12/2026'),
          ],
        ),
      );
      final title = tester.getRect(find.text('15/11/2026'));
      final line = tester.getRect(find.text('Due: ₹10000'));
      final pill = tester.getRect(find.byType(StudentPill));
      final pay = tester.getRect(find.byType(FilledButton));
      expect(title.bottom, lessThanOrEqualTo(line.top));
      expect(line.bottom, lessThanOrEqualTo(pill.top));
      expect(pay.left, greaterThan(title.right));
      expect(find.byType(Divider), findsOneWidget);
      for (final row in find.byType(StudentListRow).evaluate()) {
        expect(
          (row.renderObject! as RenderBox).size.height,
          greaterThanOrEqualTo(56),
        );
      }
      await tester.tap(find.text('Pay'));
      expect(paid, 1);
    });

    testWidgets('a row that opens something ends in a chevron and is one '
        'button for the screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      var opened = 0;
      await pump(
        tester,
        StudentListCard(
          children: [
            StudentListRow(
              title: 'Class moved',
              lines: const ['Tomorrow’s class starts at 11.'],
              onTap: () => opened++,
            ),
          ],
        ),
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(StudentListRow)),
        matchesSemantics(
          label: 'Class moved\nTomorrow’s class starts at 11.',
          isButton: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      await tester.tap(find.text('Class moved'));
      expect(opened, 1);
      handle.dispose();
    });

    testWidgets('at three times text on a 320 phone the action goes under '
        'the words, no word is split, and the rows of one list share one '
        'size', (tester) async {
      const titles = ['C-2612-00012 · Classes', 'C-2611-00004 · Fees'];
      await pump(
        tester,
        StudentListCard(
          children: [
            for (final (i, title) in titles.indexed)
              StudentListRow(
                title: title,
                lines: const ['The lab was closed.'],
                end: TextButton(onPressed: () {}, child: const Text('Ask')),
                showDivider: i == 0,
                fitTitlesWith: titles,
              ),
          ],
        ),
        size: const Size(320, 1200),
        textScale: 3,
      );
      expect(tester.takeException(), isNull);
      expect(wordsSplitOnScreen(tester), isEmpty);
      final title = tester.getRect(find.text(titles.first));
      final ask = tester.getRect(find.text('Ask').first);
      expect(ask.top, greaterThan(title.bottom));
      final scales = {
        for (final title in titles)
          tester
              .widget<RichText>(
                find.descendant(
                  of: find.text(title),
                  matching: find.byType(RichText),
                ),
              )
              .textScaler
              .scale(10),
      };
      expect(scales, hasLength(1));
    });

    testWidgets('at large text the pill never outgrows the row\'s title', (
      tester,
    ) async {
      // A long reference shrinks the title to fit; the pill follows it.
      await pump(
        tester,
        const StudentListCard(
          children: [
            StudentListRow(
              title: 'C-2612-00012 · Classes',
              pill: StudentStatusPill('in_progress'),
            ),
          ],
        ),
        size: const Size(320, 1200),
        textScale: 3,
      );
      double scaleOf(String text) => tester
          .widget<RichText>(
            find.descendant(
              of: find.text(text),
              matching: find.byType(RichText),
            ),
          )
          .textScaler
          .scale(10);
      expect(scaleOf('C-2612-00012 · Classes'), lessThan(30));
      expect(
        scaleOf('In progress'),
        lessThanOrEqualTo(scaleOf('C-2612-00012 · Classes')),
      );
      expect(wordsSplitOnScreen(tester), isEmpty);
    });
  });

  group('StudentStatusPill', () {
    test('good news yellow, bad news crimson, in progress dark, the rest '
        'neutral', () {
      for (final value in ['paid', 'present', 'approved', 'resolved']) {
        expect(StudentStatusPill.toneOf(value), StudentPillTone.good);
      }
      for (final value in ['overdue', 'absent', 'rejected']) {
        expect(StudentStatusPill.toneOf(value), StudentPillTone.bad);
      }
      expect(StudentStatusPill.toneOf('in_progress'), StudentPillTone.inverse);
      for (final value in ['open', 'pending', 'not_marked', 'closed', 'new']) {
        expect(StudentStatusPill.toneOf(value), StudentPillTone.neutral);
      }
    });

    testWidgets('the app\'s words for the value, in Hindi too; an unknown '
        'value as it comes', (tester) async {
      await pump(
        tester,
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StudentStatusPill('absent'),
            StudentStatusPill('waitlisted'),
          ],
        ),
        locale: hindi,
      );
      expect(find.text('अनुपस्थित'), findsOneWidget);
      expect(find.text('waitlisted'), findsOneWidget);
    });
  });

  group('StudentBottomAction', () {
    Future<Rect> buttonOn(WidgetTester tester, Size size) async {
      useSurface(tester, size);
      await tester.pumpWidget(
        localized(
          Scaffold(
            body: const StudentPageBody(children: [Text('List')]),
            bottomNavigationBar: StudentBottomAction(
              child: FilledButton(onPressed: () {}, child: const Text('New')),
            ),
          ),
        ),
      );
      return tester.getRect(find.byType(FilledButton));
    }

    testWidgets('the page\'s 20 sides on a phone, the parts\' 640 on a '
        'tablet', (tester) async {
      final phone = await buttonOn(tester, const Size(360, 640));
      expect(phone.left, StudentPageBody.side);
      expect(phone.right, 360 - StudentPageBody.side);
      expect(phone.bottom, lessThanOrEqualTo(640 - 16));

      final tablet = await buttonOn(tester, const Size(1024, 768));
      expect(tablet.width, StudentPageBody.maxWidth);
      expect(tablet.center.dx, 512);
    });
  });
}
