import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/home/home_parts.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/headline_text.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../support/screen.dart';

/// student_app #102 (Tabs review, finding 6): at three times text on a 320
/// phone a word is never split across lines ("Appear|ance"). A row's title
/// and line, a pill, a section heading and a headline grow with the phone's
/// text size until their longest word fills the line, and stop there; a
/// pill wraps between words instead of cutting its label.
///
/// The test font draws every letter as a square as wide as the text size,
/// so the widths below are letters x size.
void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double textScale = 3,
    double width = 320,
  }) async {
    useSurface(tester, Size(width, 900));
    await tester.pumpWidget(
      localized(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: child,
              ),
            ),
          ),
        ),
        theme: StudentTheme.light(),
      ),
    );
  }

  TextScaler scalerOf(WidgetTester tester, String text) => tester
      .widget<RichText>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      )
      .textScaler;

  group('wholeWordsScaler', () {
    Future<TextScaler> scalerFor(
      WidgetTester tester, {
      required List<String> texts,
      required double width,
      double textScale = 3,
    }) async {
      late TextScaler found;
      await pump(
        tester,
        Builder(
          builder: (context) {
            found = wholeWordsScaler(
              context,
              texts: texts,
              style: const TextStyle(fontSize: 10),
              width: width,
            );
            return const SizedBox();
          },
        ),
        textScale: textScale,
      );
      return found;
    }

    testWidgets('the phone\'s own size while the widest word fits', (
      tester,
    ) async {
      // "Fees" at 30 px is 120 wide.
      final scaler = await scalerFor(tester, texts: ['Fees'], width: 120);
      expect(scaler, const TextScaler.linear(3));
    });

    testWidgets('smaller once the widest word would not fit, so it does', (
      tester,
    ) async {
      // "Appearance" at 30 px is 300 wide; 150 takes it to 1.47x.
      final scaler = await scalerFor(
        tester,
        texts: ['My', 'Appearance'],
        width: 150,
      );
      expect(scaler.scale(10) * 10, lessThanOrEqualTo(150));
      expect(scaler.scale(10) / 10, closeTo(1.47, 0.01));
    });

    testWidgets('never under the normal size, and never larger than the '
        'phone asks', (tester) async {
      expect(
        (await scalerFor(tester, texts: ['Appearance'], width: 40)).scale(10),
        10,
      );
      expect(
        await scalerFor(tester, texts: ['Appearance'], width: 40, textScale: 1),
        TextScaler.noScaling,
      );
    });

    for (final spacing in [-2.0, 3.0]) {
      testWidgets('letter spacing ($spacing) does not grow with the text '
          'size, and the word still fits', (tester) async {
        await pump(
          tester,
          SizedBox(
            width: 150,
            child: WholeWordsText(
              'Appearance',
              style: TextStyle(fontSize: 10, letterSpacing: spacing),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(wordsSplitOnScreen(tester), isEmpty);
        // 10 letters: 100 a size, plus 10 spacings that stay as they are.
        final size = scalerOf(tester, 'Appearance').scale(10) / 10;
        expect(size, closeTo((147 - 10 * spacing) / 100, 0.01));
      });
    }

    testWidgets('a word ends at a space or after a hyphen', (tester) async {
      // "class-" is the widest piece: 6 letters, 180 at 30 px.
      final scaler = await scalerFor(
        tester,
        texts: ['class-by-class  record'],
        width: 180,
      );
      expect(scaler, const TextScaler.linear(3));
    });

    testWidgets('a hyphen with a digit after it does not end a word', (
      tester,
    ) async {
      // The line breaker keeps "C-2612-00012" whole (a hyphen before a
      // number is no break), so it is one 12-letter word: 360 at 30 px,
      // where its pieces would each have fitted 180.
      final scaler = await scalerFor(
        tester,
        texts: ['C-2612-00012'],
        width: 180,
      );
      expect(scaler.scale(10) * 12, lessThanOrEqualTo(180));
      expect(scaler.scale(10) / 10, closeTo(1.47, 0.01));
    });
  });

  testWidgets('a row\'s title and line, a pill and a section heading at '
      'three times text on a 320 phone: no word is split, and a short '
      'word keeps the phone\'s size', (tester) async {
    await pump(
      tester,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const HomeSectionTitle(title: 'Contact preferences'),
          const SizedBox(height: 16),
          StudentCard(
            child: Column(
              children: [
                StudentModuleTile(
                  icon: Icons.dark_mode_outlined,
                  title: 'Appearance',
                  detail: 'Polls, posts and campus conversations',
                  onTap: () {},
                  showDivider: true,
                ),
                StudentModuleTile(
                  icon: Icons.payments_outlined,
                  title: 'Fee',
                  onTap: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const TabHeading(title: 'Jobs', display: true, intro: 'Browse jobs'),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(wordsSplitOnScreen(tester), isEmpty);
    // "Fee" at 45 px fits the row's 150; "Appearance" does not.
    expect(scalerOf(tester, 'Fee'), const TextScaler.linear(3));
    expect(scalerOf(tester, 'Appearance').scale(10), lessThan(30));
    expect(scalerOf(tester, 'Appearance').scale(10), greaterThanOrEqualTo(10));
  });

  testWidgets('the rows of one list share one size at large text, and a '
      'row\'s line never outgrows its title', (tester) async {
    // The test font's letters are as wide as the text size: a row's 150
    // takes "Notices" (7 x 15) at the normal size, not at three times.
    const titles = ['Fee', 'Notices'];
    const lines = ['Pay', 'Records'];
    await pump(
      tester,
      Column(
        children: [
          StudentCard(
            child: Column(
              children: [
                for (final (i, title) in titles.indexed)
                  StudentModuleTile(
                    icon: Icons.payments_outlined,
                    title: title,
                    detail: lines[i],
                    onTap: () {},
                    fitTitlesWith: titles,
                    fitDetailsWith: lines,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Alone: a short title over a long line.
          StudentCard(
            child: StudentModuleTile(
              icon: Icons.schedule_rounded,
              title: 'Due',
              detail: 'corrections',
              onTap: () {},
            ),
          ),
          const SizedBox(height: 16),
          const HomeSectionTitle(title: 'Notifications', caption: 'Seen'),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(wordsSplitOnScreen(tester), isEmpty);
    // "Fee" alone would keep 3x; in the list it takes the list's size.
    final listSize = scalerOf(tester, 'Notices');
    expect(listSize.scale(10), lessThan(30));
    for (final text in [...titles, ...lines]) {
      expect(scalerOf(tester, text), listSize, reason: text);
    }
    // The lone row: its title takes its line's smaller size.
    expect(scalerOf(tester, 'Due'), scalerOf(tester, 'corrections'));
    expect(scalerOf(tester, 'Due').scale(10), lessThan(30));
    // A heading and its caption: one size.
    expect(scalerOf(tester, 'Seen'), scalerOf(tester, 'Notifications'));
    expect(scalerOf(tester, 'Notifications').scale(10), lessThan(30));
  });

  for (final (scale, under) in [(1.0, false), (3.0, true)]) {
    testWidgets(
      'at ${scale}x a row\'s words go ${under ? 'under its icon '
                'box, the row\'s full width, when they would shrink beside it' : 'beside its icon box'}; '
      'the box and the chevron stay',
      (tester) async {
        await pump(
          tester,
          StudentCard(
            child: StudentModuleTile(
              icon: Icons.dark_mode_outlined,
              title: 'Appearance',
              detail: 'Dark',
              onTap: () {},
            ),
          ),
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expect(wordsSplitOnScreen(tester), isEmpty);
        final box = tester.getRect(find.byType(StudentIconBox));
        final chevron = tester.getRect(
          find.byIcon(Icons.chevron_right_rounded),
        );
        final title = tester.getRect(find.text('Appearance'));
        expect(box.size, const Size(40, 40));
        expect(chevron.left, greaterThan(box.right));
        if (under) {
          expect(title.top, greaterThan(box.bottom));
          expect(title.left, box.left);
          // Wider than the room beside the box would give: 320 less the
          // page's 20 a side, the card's 16 and the row's 8, less the box,
          // the chevron and their gaps.
          const beside = 320 - 40 - 32 - 16 - 40 - 12 - 12 - 18;
          expect(title.width, greaterThan(beside));
          expect(chevron.top, lessThan(box.bottom));
        } else {
          expect(title.left, greaterThan(box.right));
          expect(scalerOf(tester, 'Appearance'), TextScaler.noScaling);
        }
      },
    );
  }

  testWidgets('a pill that does not fit one line wraps between words and '
      'shows its whole label; its ends are as round as one line is high', (
    tester,
  ) async {
    await pump(
      tester,
      const Wrap(
        children: [
          StudentPill(label: 'Admission linked', icon: Icons.link_rounded),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(wordsSplitOnScreen(tester), isEmpty);
    final label = find.descendant(
      of: find.text('Admission linked'),
      matching: find.byType(RichText),
    );
    final paragraph = tester.renderObject<RenderParagraph>(label);
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(tester.widget<RichText>(label).overflow, TextOverflow.clip);
    expect(tester.widget<RichText>(label).maxLines, isNull);
    // Two lines: "Admission" and "linked".
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: TextDirection.ltr,
      textScaler: paragraph.textScaler,
    )..layout();
    final oneLine = painter.height;
    painter.dispose();
    expect(paragraph.size.height, closeTo(2 * oneLine, 0.5));
    final box =
        tester
                .widget<Container>(
                  find
                      .descendant(
                        of: find.byType(StudentPill),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;
    expect(box.borderRadius, BorderRadius.circular(oneLine / 2));
  });

  testWidgets('a pill that fits one line stays 24 high and round', (
    tester,
  ) async {
    await pump(
      tester,
      const Wrap(children: [StudentPill(label: 'Fee paid')]),
      textScale: 1,
    );
    final pill = find.byType(StudentPill);
    expect(tester.getSize(pill).height, 24);
    final box =
        tester
                .widget<Container>(
                  find.descendant(of: pill, matching: find.byType(Container)),
                )
                .decoration!
            as BoxDecoration;
    expect(box.borderRadius, BorderRadius.circular(StudentRadii.full));
  });
}
