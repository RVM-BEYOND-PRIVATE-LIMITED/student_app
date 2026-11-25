import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rvm_student/features/modules/more_tab.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/router/app_router.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/long_tabs_locale.dart';
import '../../support/screen.dart';

/// student_app #102, step 17: the More tab as the rvm-ds@1 shell draws it,
/// its name as h1 and one list card of rows (C04), each with its icon in a
/// box, today's line and a chevron. The design's eight rows come in its
/// order with today's words; Notifications, Visits and free lectures, and
/// Learning stay (#102 asks before any goes).
void main() {
  setUpAll(loadBundledFonts);

  const titles = [
    'Timetable',
    'Fees and receipts',
    'Attendance',
    'Learning',
    'Complaints',
    'Community',
    'Announcements',
    'Notifications',
    'Placement and referral',
    'Visits and free lectures',
  ];
  const routes = [
    Routes.timetable,
    Routes.fees,
    Routes.attendance,
    Routes.learning,
    Routes.complaints,
    Routes.community,
    Routes.announcements,
    Routes.notifications,
    Routes.placement,
    Routes.visitor,
  ];

  /// More at '/', every place it opens a page that names its path.
  Widget app({Locale locale = english, ThemeData? theme}) => MaterialApp.router(
    theme: theme ?? StudentTheme.forLanguageCode(locale.languageCode),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    routerConfig: GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: MoreTab()),
        ),
        for (final route in routes)
          GoRoute(
            path: route,
            builder: (_, _) => Scaffold(body: Text('opened $route')),
          ),
      ],
    ),
  );

  final light = StudentPalette.light;

  testWidgets('More as h1, then one card of rows in the design\'s order with '
      'today\'s words; the three kept rows stay', (tester) async {
    useSurface(tester, const Size(390, 1400));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    final heading = find.text('More');
    expect(heading, findsOneWidget);
    expect(tester.widget<Text>(heading).style?.fontSize, 28);
    expect(
      tester.getSemantics(heading),
      matchesSemantics(label: 'More', isHeader: true),
    );

    final rows = find.byType(StudentModuleTile);
    expect(rows, findsNWidgets(titles.length));
    expect(
      tester
          .widgetList<StudentModuleTile>(rows)
          .map((row) => row.title)
          .toList(),
      titles,
    );
    expect(
      tester.getRect(heading).bottom,
      lessThan(tester.getRect(rows.first).top),
    );
    // One list card, the rows split by hairlines.
    expect(find.byType(StudentCard), findsOneWidget);
    expect(find.byType(Divider), findsNWidgets(titles.length - 1));
    for (final row in tester.widgetList<StudentModuleTile>(rows)) {
      final found = find.byWidget(row);
      expect(tester.getSize(found).height, greaterThanOrEqualTo(56));
      // The icon in its box, in ink; a chevron at the end.
      final box = tester.widget<StudentIconBox>(
        find.descendant(of: found, matching: find.byType(StudentIconBox)),
      );
      expect(box.color, isNull, reason: row.title);
      expect(
        find.descendant(
          of: found,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsOneWidget,
      );
      expect(row.detail, isNotEmpty);
    }
    final ink = tester.widget<Icon>(
      find.descendant(
        of: find.byType(StudentIconBox).first,
        matching: find.byType(Icon),
      ),
    );
    expect(ink.color, light.fg1);
    // No main action on More: no fade.
    expect(find.byType(StudentFadeButton), findsNothing);
  });

  testWidgets('each row opens its screen', (tester) async {
    useSurface(tester, const Size(390, 1400));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    for (final (i, title) in titles.indexed) {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('opened ${routes[i]}'), findsOneWidget, reason: title);
      GoRouter.of(tester.element(find.text('opened ${routes[i]}'))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(MoreTab), findsOneWidget);
    }
  });

  testWidgets('Hindi: the same rows in Hindi', (tester) async {
    useSurface(tester, const Size(390, 1400));
    await tester.pumpWidget(app(locale: hindi));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(hindi);
    expect(find.text(l10n.tabMore), findsOneWidget);
    for (final title in [
      'फीस और रसीदें',
      'सूचनाएँ',
      'विज़िट और मुफ़्त लेक्चर',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(englishOnScreen(tester), isEmpty);
  });

  for (final (name, locale, dark) in [
    ('English', english, false),
    ('Hindi', hindi, false),
    ('Hindi, dark', hindi, true),
  ]) {
    testWidgets('$name at 320 x 568 and three times text: nothing overflows '
        'and the last row can be reached', (tester) async {
      useSurface(tester, const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        app(
          locale: locale,
          theme: dark ? StudentTheme.dark(devanagari: locale == hindi) : null,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Every row is laid out (the list is one block): no title or line
      // has a word split across lines ("Timeta|ble" before), and every
      // row's title and line share one size, so the list stays even.
      expect(wordsSplitOnScreen(tester), isEmpty);
      final sizes = {
        for (final row in tester.widgetList<StudentModuleTile>(
          find.byType(StudentModuleTile),
        ))
          for (final text in [row.title, row.detail!])
            tester
                .widget<RichText>(
                  find.descendant(
                    of: find.text(text),
                    matching: find.byType(RichText),
                  ),
                )
                .textScaler,
      };
      expect(sizes, hasLength(1));
      final last = find.byType(StudentModuleTile).last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      final box = tester.getRect(last);
      expect(box.bottom, lessThanOrEqualTo(568));
      expect(box.height, greaterThanOrEqualTo(56));
      expect(tester.takeException(), isNull);
    });
  }

  // The long-text locale lengthens the tab's name; its rows are the tab's
  // own words, in Hindi.
  for (final dark in [false, true]) {
    testWidgets('the long-text locale${dark ? ', dark' : ''} at 320 x 568 '
        'and three times text: nothing overflows and the last row can be '
        'reached', (tester) async {
      useSurface(tester, const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        longLocalized(
          const Scaffold(body: MoreTab()),
          theme: dark ? StudentTheme.dark(devanagari: true) : null,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(LongTabsLocalizations().tabMore), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(MoreTab))).brightness,
        dark ? Brightness.dark : Brightness.light,
      );
      final last = find.byType(StudentModuleTile).last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(568));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a tablet: the list keeps to the working area\'s width, '
      'centred', (tester) async {
    useSurface(tester, const Size(1024, 1366));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byType(StudentCard));
    expect(card.width, lessThanOrEqualTo(640));
    expect(card.center.dx, closeTo(512, 0.5));
  });
}
