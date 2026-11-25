import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/student_form.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../support/bundled_fonts.dart';
import '../support/screen.dart';

/// student_app #102: the rvm-ds@1 field (its label above the box) and check
/// row (the box at the end, the whole row one tap) of the template passes,
/// and the working area they sit in.
void main() {
  setUpAll(loadBundledFonts);

  Future<void> pump(
    WidgetTester tester,
    List<Widget> children, {
    Size size = const Size(360, 640),
    double textScale = 1,
    Locale locale = english,
  }) async {
    useSurface(tester, size);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      localized(
        Scaffold(body: StudentPageBody(children: children)),
        locale: locale,
      ),
    );
    await tester.pumpAndSettle();
  }

  group('StudentField', () {
    testWidgets('the label sits 6 above the 56 px box, at 13/16 700 in ink', (
      tester,
    ) async {
      await pump(tester, [
        const StudentField(label: 'Mobile number', child: TextField()),
      ]);
      final label = tester.getRect(find.text('Mobile number'));
      final box = tester.getRect(find.byType(TextField));

      expect(box.top - label.bottom, closeTo(StudentField.labelGap, 0.01));
      expect(box.height, StudentSizes.field);
      final style = tester.widget<Text>(find.text('Mobile number')).style!;
      expect(style.fontSize, 13);
      expect(style.fontWeight, FontWeight.w700);
      expect(style.color, StudentPalette.light.fg1);
    });

    testWidgets('the label names the field for the screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, [
        const StudentField(
          label: 'Email',
          child: TextField(decoration: InputDecoration(hintText: 'name@x.in')),
        ),
      ]);
      await tester.enterText(find.byType(TextField), 'a@b.in');
      await tester.pump();

      final data = tester
          .getSemantics(find.byType(TextField))
          .getSemanticsData();
      expect(data.label, contains('Email'));
      expect(data.value, 'a@b.in');
      expect(data.flagsCollection.isTextField, isTrue);
      expect(find.bySemanticsLabel(RegExp('Email')), findsOneWidget);
      semantics.dispose();
    });
  });

  group('StudentCheckRow', () {
    testWidgets('a tap anywhere on the row flips it; the box is at the end', (
      tester,
    ) async {
      var value = false;
      await pump(tester, [
        StatefulBuilder(
          builder: (context, setState) => StudentCheckRow(
            value: value,
            onChanged: (next) => setState(() => value = next),
            title: 'Morning batch',
            detail: '9:00 to 11:00',
          ),
        ),
      ]);
      final row = tester.getRect(find.byType(StudentCheckRow));
      expect(row.height, greaterThanOrEqualTo(56));
      expect(
        tester.getRect(find.byType(Checkbox)).right,
        greaterThan(row.center.dx),
      );

      await tester.tap(find.text('9:00 to 11:00'));
      await tester.pump();
      expect(value, isTrue);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(value, isFalse);
    });

    testWidgets('one check box with its words for the screen reader; none '
        'when disabled', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, [
        StudentCheckRow(value: true, onChanged: (_) {}, title: 'Evening batch'),
        const StudentCheckRow(
          value: false,
          onChanged: null,
          title: 'Closed batch',
        ),
      ]);
      final on = tester
          .getSemantics(find.byType(StudentCheckRow).first)
          .getSemanticsData();
      expect(on.label, 'Evening batch');
      expect(on.flagsCollection.isChecked, isTrue);
      expect(on.hasAction(SemanticsAction.tap), isTrue);
      final off = tester
          .getSemantics(find.byType(StudentCheckRow).last)
          .getSemanticsData();
      expect(off.hasAction(SemanticsAction.tap), isFalse);
      semantics.dispose();
    });

    testWidgets('rows of one list share one size at large text', (
      tester,
    ) async {
      const titles = ['Morning', 'Apprenticeships'];
      await pump(
        tester,
        [
          for (final title in titles)
            StudentCheckRow(
              value: false,
              onChanged: (_) {},
              title: title,
              fitTitlesWith: titles,
            ),
        ],
        size: const Size(320, 568),
        textScale: 3,
      );
      final scales = {
        for (final text in tester.widgetList<Text>(
          find.descendant(
            of: find.byType(StudentCheckRow),
            matching: find.byType(Text),
          ),
        ))
          text.textScaler!.scale(10),
      };
      expect(scales, hasLength(1));
      expect(wordsSplitOnScreen(tester), isEmpty);
    });

    testWidgets('at three times text on a 320 phone no word is split and '
        'nothing overflows', (tester) async {
      await pump(
        tester,
        [
          StudentCheckRow(
            value: false,
            onChanged: (_) {},
            title: 'Share my profile with companies',
            detail: 'Placement interviews and apprenticeships',
          ),
        ],
        size: const Size(320, 568),
        textScale: 3,
      );
      expect(tester.takeException(), isNull);
      expect(wordsSplitOnScreen(tester), isEmpty);
    });
  });

  testWidgets('the working area: 20 at the sides, 16 between its parts, at '
      'most 640 wide on a tablet', (tester) async {
    await pump(tester, [
      const SizedBox(height: 40, child: Placeholder()),
      const SizedBox(height: 40, child: Placeholder()),
    ]);
    final first = tester.getRect(find.byType(Placeholder).first);
    final second = tester.getRect(find.byType(Placeholder).last);
    expect(first.left, StudentPageBody.side);
    expect(first.top, StudentPageBody.side);
    expect(second.top - first.bottom, StudentPageBody.gap);

    await pump(tester, [
      const SizedBox(height: 40, child: Placeholder()),
    ], size: const Size(1024, 768));
    final wide = tester.getRect(find.byType(Placeholder));
    expect(wide.width, StudentPageBody.maxWidth);
    expect(wide.center.dx, closeTo(512, 0.5));
  });
}
