import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rvm_student/features/modules/more_tab.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/router/app_router.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/long_tabs_locale.dart';
import '../../support/screen.dart';

/// Pack 03 `student.more`: the one jobs door at the top, then Classes,
/// Learning, Rewards and Help, each a group of rows with their icons and a
/// chevron. A row's line is a short fixed note, not a live figure.
void main() {
  setUpAll(loadBundledFonts);

  const titles = [
    'Timetable',
    'Attendance',
    'Notices',
    'Fees',
    'Videos',
    'Test marks',
    'Interview prep',
    'Coins',
    'Placement and cash back',
    'Refer and earn',
    'Complaints',
    'Notifications',
    'All courses',
  ];
  const routes = [
    Routes.timetable,
    Routes.attendance,
    Routes.announcements,
    Routes.fees,
    Routes.learning,
    Routes.testMarks,
    Routes.interviewPrep,
    Routes.coins,
    Routes.placement,
    Routes.referral,
    Routes.complaints,
    Routes.notifications,
    Routes.courses,
  ];
  const groups = ['Classes', 'Learning', 'Rewards', 'Help'];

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
        GoRoute(
          path: Routes.jobs,
          builder: (_, _) => Scaffold(body: Text('opened ${Routes.jobs}')),
        ),
        for (final route in routes.toSet())
          GoRoute(
            path: route,
            builder: (_, _) => Scaffold(body: Text('opened $route')),
          ),
      ],
    ),
  );

  final light = StudentPalette.light;

  testWidgets('the jobs door, then four groups of rows in the pack\'s order', (
    tester,
  ) async {
    useSurface(tester, const Size(390, 1600));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.byType(BadaBhaiCard), findsOneWidget);
    for (final group in groups) {
      expect(find.text(group), findsOneWidget, reason: group);
    }

    final rows = find.byType(StudentModuleTile);
    expect(rows, findsNWidgets(titles.length));
    expect(
      tester
          .widgetList<StudentModuleTile>(rows)
          .map((row) => row.title)
          .toList(),
      titles,
    );
    // The jobs door sits above the first group.
    expect(
      tester.getRect(find.byType(BadaBhaiCard)).bottom,
      lessThan(tester.getRect(find.text('Classes')).top),
    );
    // Four group cards, split by hairlines inside each.
    expect(find.byType(StudentCard), findsNWidgets(4));
    expect(find.byType(Divider), findsNWidgets(titles.length - groups.length));
    for (final row in tester.widgetList<StudentModuleTile>(rows)) {
      final found = find.byWidget(row);
      expect(tester.getSize(found).height, greaterThanOrEqualTo(56));
      expect(row.detail, isNotEmpty);
      expect(
        find.descendant(
          of: found,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsOneWidget,
      );
    }
    final ink = tester.widget<Icon>(
      find.descendant(
        of: find.byType(StudentIconBox).first,
        matching: find.byType(Icon),
      ),
    );
    expect(ink.color, light.fg1);
  });

  testWidgets('the jobs door opens the gate', (tester) async {
    useSurface(tester, const Size(390, 1600));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BadaBhaiCard));
    await tester.pumpAndSettle();
    expect(find.text('opened ${Routes.jobs}'), findsOneWidget);
  });

  testWidgets('each row opens its screen', (tester) async {
    useSurface(tester, const Size(390, 1600));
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

  testWidgets('Hindi: the groups and rows in Hindi', (tester) async {
    useSurface(tester, const Size(390, 1600));
    await tester.pumpWidget(app(locale: hindi));
    await tester.pumpAndSettle();
    for (final heading in ['कक्षाएँ', 'लर्निंग', 'इनाम', 'मदद']) {
      expect(find.text(heading), findsOneWidget, reason: heading);
    }
    for (final title in ['समय-सारिणी', 'फीस', 'वीडियो', 'शिकायतें']) {
      expect(find.text(title), findsOneWidget, reason: title);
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
      expect(wordsSplitOnScreen(tester), isEmpty);
      final last = find.byType(StudentModuleTile).last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      final box = tester.getRect(last);
      expect(box.bottom, lessThanOrEqualTo(568));
      expect(box.height, greaterThanOrEqualTo(56));
      expect(tester.takeException(), isNull);
    });
  }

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

  testWidgets('a tablet: the groups keep to the working area\'s width, '
      'centred', (tester) async {
    useSurface(tester, const Size(1024, 1366));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byType(StudentCard).first);
    expect(card.width, lessThanOrEqualTo(640));
    expect(card.center.dx, closeTo(512, 0.5));
  });
}
