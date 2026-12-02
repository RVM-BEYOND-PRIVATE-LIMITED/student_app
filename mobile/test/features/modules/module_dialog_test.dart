import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_form.dart';

import '../../goldens/pseudo_locale.dart';
import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

/// What the dialog answered, once it closed.
class _Closed {
  bool done = false;
  bool? answer;
}

/// The dialog's words in [look]'s language: English, Hindi, or Hindi made
/// longer in the long-text look (the words the module screens write with
/// `tr` stay Hindi in that locale, so its look gets them lengthened here).
({String title, String label, String terms, String cancel, String confirm})
_words(PageLook look) {
  final hindi = (
    title: 'सुधार के लिए कहें',
    label: 'आप इस क्लास में क्यों थे?',
    terms: 'हर भुगतान कोर्स फीस का हिस्सा है और वापस नहीं होता।',
    cancel: 'रद्द',
    confirm: 'भेजें',
  );
  String long(String text) => PseudoLongLocalizations.lengthen(text);
  return switch (look.locale.languageCode) {
    'hi' when look == PageLook.longLarge => (
      title: long(hindi.title),
      label: long(hindi.label),
      terms: long(hindi.terms),
      cancel: long(hindi.cancel),
      confirm: long(hindi.confirm),
    ),
    'hi' => hindi,
    _ => (
      title: 'Ask for a correction',
      label: 'Why were you in this class?',
      terms: 'Every payment is part of the course fee and is not refundable.',
      cancel: 'Cancel',
      confirm: 'Send',
    ),
  };
}

/// student_app #102: the module screens' dialog. Its fields keep their
/// labels above and their words whole (parts an AlertDialog could not
/// hold: it asks for their intrinsic width), and at three times text on a
/// small phone with the keyboard open the whole dialog scrolls, its two
/// answers with it. It answers true for its confirm and false for Cancel.
void main() {
  setUpAll(loadBundledFonts);

  /// Opens the dialog in [look]; what it answers lands in the result once
  /// it closes.
  Future<_Closed> open(
    WidgetTester tester, {
    PageLook look = PageLook.phone,
    bool canConfirm = true,
  }) async {
    final closed = _Closed();
    final words = _words(look);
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
                  closed.answer = await showDialog<bool>(
                    context: context,
                    builder: (_) => ModuleDialog(
                      title: words.title,
                      cancel: words.cancel,
                      confirm: words.confirm,
                      canConfirm: canConfirm,
                      children: [
                        StudentField(
                          label: words.label,
                          child: const TextField(minLines: 2, maxLines: 4),
                        ),
                        StudentCard(
                          child: StudentCheckRow(
                            value: false,
                            onChanged: (_) {},
                            title: words.terms,
                          ),
                        ),
                      ],
                    ),
                  );
                  closed.done = true;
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
    expect(find.byType(ModuleDialog), findsOneWidget);
    return closed;
  }

  testWidgets('the title, the parts and the two answers; Send answers true', (
    tester,
  ) async {
    final closed = await open(tester);
    expect(tester.takeException(), isNull);
    final title = tester.getRect(find.text('Ask for a correction'));
    final label = tester.getRect(find.text('Why were you in this class?'));
    final send = tester.getRect(find.widgetWithText(FilledButton, 'Send'));
    expect(title.bottom, lessThan(label.top));
    expect(label.bottom, lessThan(send.top));
    expect(closed.done, isFalse);
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsNothing);
    expect(closed.done, isTrue);
    expect(closed.answer, isTrue);
  });

  testWidgets('Cancel answers false', (tester) async {
    final closed = await open(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsNothing);
    expect(closed.done, isTrue);
    expect(closed.answer, isFalse);
  });

  testWidgets('a confirm that waits for a tick is greyed out and does not '
      'answer', (tester) async {
    final closed = await open(tester, canConfirm: false);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Send'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsOneWidget);
    expect(closed.done, isFalse);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ModuleDialog), findsNothing);
    expect(closed.answer, isFalse);
  });

  for (final look in [
    PageLook.englishLarge,
    PageLook.hindiLarge,
    PageLook.longLarge,
    PageLook.darkLarge,
  ]) {
    testWidgets('${look.label} with the keyboard open: it scrolls, nothing '
        'overflows, no word is split, its confirm answers', (tester) async {
      final closed = await open(tester, look: look);
      final words = _words(look);
      await tester.showKeyboard(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(
        bottom: PageLook.keyboardHeight,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(wordsSplitOnScreen(tester), isEmpty);
      expect(textsCutOnScreen(tester), isEmpty);
      final confirm = find.widgetWithText(FilledButton, words.confirm);
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      final send = tester.getRect(confirm);
      expect(send.bottom, lessThanOrEqualTo(568 - PageLook.keyboardHeight));
      expect(send.height, greaterThanOrEqualTo(48));
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(closed.answer, isTrue);
    });
  }
}
