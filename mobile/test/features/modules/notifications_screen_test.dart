import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _path = '/v1/me/notifications';
const _readPath = '/v1/me/notifications/read';

const _notifications = {
  'unread': 1,
  'notifications': [
    {
      'id': 'n1',
      'category': 'fees',
      'title': 'Fee due on 1 December',
      'body': 'Your next instalment of ₹10,000 is due on 1 December.',
      'route': '/fees',
      'created_at': '2026-11-25T10:00:00Z',
      'read': false,
    },
    {
      'id': 'n2',
      'category': 'classes',
      'title': 'Class moved',
      'body': 'Tomorrow’s class starts at 11.',
      'route': null,
      'created_at': '2026-11-24T10:00:00Z',
      'read': true,
    },
  ],
};

ModuleApi _api([ModuleReply? reply]) =>
    ModuleApi({_path: reply ?? const ModuleReply.ok(_notifications)});

/// student_app #102, Notifications' rvm-ds@1 template pass: every
/// notification a row in one card (its title, the message and the date,
/// and a chevron: a tap marks it read and opens its screen), then "Read
/// all" as the text button after the list, where rvm-ds@1 puts it.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the notifications as rows that open, then Read all', (
    tester,
  ) async {
    await openModule(tester, const NotificationsScreen(), _api());

    final rows = tester
        .widgetList<StudentListRow>(find.byType(StudentListRow))
        .toList();
    expect(rows.map((row) => row.title), [
      'Fee due on 1 December',
      'Class moved',
    ]);
    expect(rows.first.lines, [
      'Your next instalment of ₹10,000 is due on 1 December.',
      '25/11/2026',
    ]);
    expect(rows.every((row) => row.onTap != null), isTrue);
    expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(2));
    // Read all is in the working area, after the list, not on the app bar.
    final readAll = find.widgetWithText(TextButton, 'Read all');
    expect(
      find.descendant(of: find.byType(AppBar), matching: readAll),
      findsNothing,
    );
    expect(
      topOf(tester, readAll),
      greaterThan(tester.getRect(find.text('24/11/2026')).bottom),
    );
  });

  testWidgets('a tap marks the notification read and opens its screen', (
    tester,
  ) async {
    final api = await openModule(
      tester,
      const NotificationsScreen(),
      _api(),
      routes: const ['/fees'],
    );
    await tester.tap(find.text('Fee due on 1 December'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_readPath), [
      {
        'ids': ['n1'],
      },
    ]);
    expect(find.text('/fees'), findsOneWidget);
  });

  testWidgets('Read all marks every one read and reads the list again', (
    tester,
  ) async {
    final api = await openModule(tester, const NotificationsScreen(), _api());
    await tester.tap(find.text('Read all'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_readPath), [<String, dynamic>{}]);
    expect(api.readsOf(_path), 2);
  });

  testWidgets('none: the empty state, and no Read all', (tester) async {
    await openModule(
      tester,
      const NotificationsScreen(),
      _api(const ModuleReply.ok({'unread': 0, 'notifications': <Object>[]})),
    );
    expect(find.byType(StudentEmptyState), findsOneWidget);
    expect(find.text('No notifications.'), findsOneWidget);
    expect(find.text('Read all'), findsNothing);
  });

  testWidgets('grey blocks while they load, never a spinner; a refusal shows '
      'the error state and Try again reads again', (tester) async {
    final hold = Completer<void>();
    final api = await openModule(
      tester,
      const NotificationsScreen(),
      _api(ModuleReply.refused(const NoConnectionFailure(), hold: hold)),
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(StudentErrorState), findsOneWidget);

    api.replies[_path] = const ModuleReply.ok(_notifications);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_path), 2);
    expect(find.text('Class moved'), findsOneWidget);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(tester, const NotificationsScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });
  }
}
