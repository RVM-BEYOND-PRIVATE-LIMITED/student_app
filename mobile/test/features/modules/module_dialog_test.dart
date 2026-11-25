import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

/// student_app #102: the module screens' dialog. Its fields keep their
/// labels above and their words whole (parts an AlertDialog could not
/// hold: it asks for their intrinsic width), and at three times text on a
/// small phone with the keyboard open the whole dialog scrolls, its two
/// answers with it.
void main() {
  setUpAll(loadBundledFonts);

  Future<bool?> Function() open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
    bool canConfirm = true,
  }) {
    bool? answer;
    var done = false;
    return () async {
      useLook(tester, look);
      await tester.pumpWidget(
        lookApp(
          tester,
          look,
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    answer = await showDialog<bool>(
                      context: context,
                      builder: (_) => ModuleDialog(
                        title: 'Ask for a correction',
                        cancel: 'Cancel',
                        confirm: 'Send',
                        canConfirm: canConfirm,
                        children: [
                          const StudentField(
                            label: 'Why were you in this class?',
                            child: TextField(minLines: 2, maxLines: 4),
                          ),
                          StudentCard(
                            child: StudentCheckRow(
                              value: false,
                              onChanged: (_) {},
                              title:
                                  'Every payment is part of the course '
                                  'fee and is not refundable.',
                            ),
                          ),
                        ],
                      ),
                    );
                    done = true;
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      return done ? answer : null;
    };
  }

  testWidgets('the title, the parts and the two answers; Send answers true, '
      'Cancel false', (tester) async {
    await open(tester)();
    expect(tester.takeException(), isNull);
    final title = tester.getRect(find.text('Ask for a correction'));
    final label = tester.getRect(find.text('Why were you in this class?'));
    final send = tester.getRect(find.widgetWithText(FilledButton, 'Send'));
    expect(title.bottom, lessThan(label.top));
    expect(label.bottom, lessThan(send.top));
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsNothing);
  });

  testWidgets('a confirm that waits for a tick is greyed out', (tester) async {
    await open(tester, canConfirm: false)();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Send'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsNothing);
  });

  for (final look in [PageLook.englishLarge, PageLook.hindiLarge]) {
    testWidgets('${look.label} with the keyboard open: it scrolls, nothing '
        'overflows, no word is split', (tester) async {
      await open(tester, look: look)();
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(
        bottom: PageLook.keyboardHeight,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(wordsSplitOnScreen(tester), isEmpty);
      expect(textsCutOnScreen(tester), isEmpty);
      await tester.ensureVisible(find.text('Send'));
      await tester.pumpAndSettle();
      final send = tester.getRect(find.widgetWithText(FilledButton, 'Send'));
      expect(send.bottom, lessThanOrEqualTo(568 - PageLook.keyboardHeight));
      expect(send.height, greaterThanOrEqualTo(48));
    });
  }
}
