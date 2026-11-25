import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/widgets/data_text.dart';

const english = Locale('en');
const hindi = Locale('hi');

/// What the repaint boundary at or above [finder] draws now, as RGBA bytes,
/// to tell whether a press or a keyboard focus changed anything on screen.
Future<List<int>> pixelsOf(WidgetTester tester, Finder finder) async {
  final bytes = await tester.runAsync(() async {
    final image = await captureImage(finder.evaluate().single);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List().toList();
  });
  return bytes!;
}

/// How many pixels differ between two [pixelsOf] captures of one place.
int pixelsChanged(List<int> before, List<int> after) {
  expect(after.length, before.length, reason: 'the same place, the same size');
  var changed = 0;
  for (var i = 0; i < before.length; i += 4) {
    if (before[i] != after[i] ||
        before[i + 1] != after[i + 1] ||
        before[i + 2] != after[i + 2] ||
        before[i + 3] != after[i + 3]) {
      changed++;
    }
  }
  return changed;
}

/// A small phone, so a widget that overflows on cheap hardware fails here.
const smallPhone = Size(320, 640);

/// Wraps [child] in the app's theme and translations for [locale]. [theme]
/// replaces the light theme, for example `StudentTheme.dark()`.
Widget localized(Widget child, {Locale locale = english, ThemeData? theme}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme ?? StudentTheme.forLanguageCode(locale.languageCode),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: child,
  );
}

/// Sets the test surface to [size] logical pixels for this test.
void useSurface(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// Every piece of text on screen that contains Latin letters (English),
/// except what [allowed] lists and technical values shown as [DataText].
///
/// Covers drawn text, tooltips and screen-reader labels, so a Hindi screen
/// passes only when nothing a student can see or hear is still English
/// (student_app #1, check 2).
List<String> englishOnScreen(
  WidgetTester tester, {
  Set<String> allowed = const {'RVM'},
}) {
  final latin = RegExp(r'[A-Za-z]');
  final found = <String>[];

  bool insideData(Element element) {
    var inside = false;
    element.visitAncestorElements((ancestor) {
      if (ancestor.widget is DataText) {
        inside = true;
        return false;
      }
      return true;
    });
    return inside;
  }

  void check(String text) {
    var rest = text;
    for (final word in allowed) {
      rest = rest.replaceAll(word, '');
    }
    if (latin.hasMatch(rest)) found.add(text);
  }

  for (final element in find.byType(RichText).evaluate()) {
    if (insideData(element)) continue;
    check((element.widget as RichText).text.toPlainText());
  }
  for (final element in find.byType(Tooltip).evaluate()) {
    final message = (element.widget as Tooltip).message;
    if (message != null) check(message);
  }
  for (final element in find.byType(Semantics).evaluate()) {
    if (insideData(element)) continue;
    final label = (element.widget as Semantics).properties.label;
    if (label != null && label.isNotEmpty) check(label);
  }
  return found;
}

/// Every piece of text under [within] (the whole screen when null) whose
/// lines break inside a word: a letter or a digit on both sides of a line
/// break, as "Appear|ance". Large text on a narrow phone may wrap a line
/// between words, never through one.
///
/// Each paragraph is laid out again as it was drawn (its text, text size,
/// width and line limit), so the breaks are the ones on screen. A line cut
/// short by an ellipsis is not a break; a text that is too long for its
/// lines is the job of the ellipsis.
List<String> wordsSplitOnScreen(WidgetTester tester, {Finder? within}) {
  final word = RegExp(r'[\p{L}\p{M}\p{N}]', unicode: true);
  final texts = within == null
      ? find.byType(RichText)
      : find.descendant(of: within, matching: find.byType(RichText));
  final found = <String>[];
  for (final element in texts.evaluate()) {
    final paragraph = element.renderObject;
    if (paragraph is! RenderParagraph || !paragraph.hasSize) continue;
    final text = paragraph.text.toPlainText(includeSemanticsLabels: false);
    final wraps =
        paragraph.softWrap || paragraph.overflow == TextOverflow.ellipsis;
    final painter =
        TextPainter(
          text: paragraph.text,
          textAlign: paragraph.textAlign,
          textDirection: paragraph.textDirection,
          textScaler: paragraph.textScaler,
          maxLines: paragraph.maxLines,
          ellipsis: paragraph.overflow == TextOverflow.ellipsis ? '…' : null,
          locale: paragraph.locale,
          strutStyle: paragraph.strutStyle,
          textWidthBasis: paragraph.textWidthBasis,
          textHeightBehavior: paragraph.textHeightBehavior,
        )..layout(
          minWidth: paragraph.constraints.minWidth,
          maxWidth: wraps ? paragraph.constraints.maxWidth : double.infinity,
        );
    for (var i = 1; i < text.length; i++) {
      if (!word.hasMatch(text[i - 1]) || !word.hasMatch(text[i])) continue;
      // A line starts inside a word.
      if (painter.getLineBoundary(TextPosition(offset: i)).start == i) {
        found.add('"${text.substring(0, i)}|${text.substring(i)}"');
      }
    }
    painter.dispose();
  }
  return found;
}

/// Every piece of text on screen cut short at its line limit (more words
/// than its lines hold), except the app bar's title: the design system's
/// app bar keeps its title to one line and ends a long one with an
/// ellipsis.
List<String> textsCutOnScreen(WidgetTester tester) {
  final found = <String>[];
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject;
    if (paragraph is! RenderParagraph || !paragraph.hasSize) continue;
    if (element.findAncestorWidgetOfExactType<AppBar>() != null) continue;
    if (paragraph.didExceedMaxLines) {
      found.add(paragraph.text.toPlainText(includeSemanticsLabels: false));
    }
  }
  return found;
}

/// The URLs the app hands to the phone (url_launcher's `launchUrl`) while
/// this test runs, in order; the phone answers that each one opened.
List<String> recordLaunches(WidgetTester tester) {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final launched = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method == 'launch') {
      launched.add((call.arguments as Map<Object?, Object?>)['url']! as String);
      return true;
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return launched;
}
