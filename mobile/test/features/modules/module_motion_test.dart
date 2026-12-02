import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/features/modules/other_modules_screens.dart';
import 'package:rvm_student/widgets/states.dart';

import '../../support/bundled_fonts.dart';
import 'module_harness.dart';

/// One module screen whose first read is held: what it reads, what it
/// shows once the read comes, and the other reads it makes.
typedef _Case = ({
  Widget screen,
  String path,
  Map<String, dynamic> body,
  String shows,
  Map<String, ModuleReply> others,
});

final _cases = <String, _Case>{
  'Attendance': (
    screen: const AttendanceScreen(),
    path: '/v1/me/attendance',
    body: {
      'overall': {'present': 9, 'marked': 10, 'percent': 90},
      'sessions': <Object>[],
    },
    shows: '90%',
    others: {
      '/v1/me/attendance-corrections': const ModuleReply.ok({
        'requests': <Object>[],
      }),
    },
  ),
  'Timetable': (
    screen: const TimetableScreen(),
    path: '/v1/me/timetable',
    body: {
      'classes': [
        {
          'date': '2026-12-01',
          'batch_id': 'b1',
          'start_time': '10:00',
          'end_time': '12:00',
          'courses': ['AutoCAD'],
        },
      ],
    },
    shows: '01/12/2026 · 10:00–12:00',
    others: {
      '/v1/me/practice-slots': const ModuleReply.ok({'slots': <Object>[]}),
    },
  ),
  'Announcements': (
    screen: const AnnouncementsScreen(),
    path: '/v1/me/announcements',
    body: {
      'announcements': [
        {
          'id': 'a1',
          'title': 'Lab timings',
          'message': 'Lab 2 opens at 9 from Monday.',
          'created_at': '2026-11-20T10:00:00Z',
        },
      ],
    },
    shows: 'Lab timings',
    others: const {},
  ),
  'Notifications': (
    screen: const NotificationsScreen(),
    path: '/v1/me/notifications',
    body: {
      'notifications': [
        {
          'id': 'n1',
          'title': 'Class moved',
          'body': 'Tomorrow’s class starts at 11.',
          'route': null,
          'created_at': '2026-11-24T10:00:00Z',
          'read': true,
        },
      ],
    },
    shows: 'Class moved',
    others: const {},
  ),
  'Complaints': (
    screen: const ComplaintsScreen(),
    path: '/v1/me/complaints',
    body: {
      'complaints': [
        {
          'id': 'c1',
          'ref': 'C-2612-00012',
          'category_name': 'Classes',
          'status': 'open',
          'description': 'The drinking water is not working.',
        },
      ],
    },
    shows: 'C-2612-00012 · Classes',
    others: const {},
  ),
  'Community': (
    screen: const CommunityScreen(),
    path: '/v1/community/groups',
    body: {
      'groups': [
        {'id': 'g1', 'kind': 'course', 'name': 'AutoCAD'},
      ],
    },
    shows: 'AutoCAD',
    others: const {},
  ),
};

/// Turns less motion on for this test, or leaves the motion on.
void _useMotion(WidgetTester tester, {required bool less}) {
  if (!less) return;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Half way through the fade (100 of 200 ms): with the motion on the grey
/// blocks still show under the content coming in; with less motion only
/// the content is there, at full strength.
void _expectHalfWay(WidgetTester tester, Finder shows, {required bool less}) {
  expect(find.byType(SkeletonList), less ? findsNothing : findsOneWidget);
  expect(shows, findsOneWidget);
  final fade = tester.widget<FadeTransition>(
    find.ancestor(of: shows, matching: find.byType(FadeTransition)).first,
  );
  if (less) {
    expect(fade.opacity.value, 1);
  } else {
    expect(fade.opacity.value, inExclusiveRange(0, 1));
  }
}

/// student_app #102 (Modules A review): each module screen fades what it
/// shows in over its grey blocks (200 ms, the design system's easing), and
/// with less motion shows it at once (Fees has its own in
/// fees_screen_test).
void main() {
  setUpAll(loadBundledFonts);

  for (final MapEntry(key: name, value: screen) in _cases.entries) {
    for (final less in [false, true]) {
      testWidgets(
        less
            ? '$name: with less motion the content replaces the grey blocks '
                  'at once'
            : '$name: the content fades in over the grey blocks',
        (tester) async {
          _useMotion(tester, less: less);
          final hold = Completer<void>();
          await openModule(
            tester,
            screen.screen,
            ModuleApi({
              screen.path: ModuleReply.ok(screen.body, hold: hold),
              ...screen.others,
            }),
            settle: false,
          );
          expect(find.byType(SkeletonList), findsOneWidget);
          hold.complete();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          _expectHalfWay(tester, find.text(screen.shows), less: less);
          await tester.pumpAndSettle();
          expect(find.byType(SkeletonList), findsNothing);
        },
      );
    }
  }

  for (final less in [false, true]) {
    testWidgets(
      less
          ? 'a group\'s posts: with less motion they replace the grey blocks '
                'at once'
          : 'a group\'s posts fade in over the grey blocks',
      (tester) async {
        _useMotion(tester, less: less);
        final hold = Completer<void>();
        await openModule(
          tester,
          const CommunityScreen(),
          ModuleApi({
            '/v1/community/groups': ModuleReply.ok(_cases['Community']!.body),
            '/v1/community/groups/g1/posts': ModuleReply.ok(const {
              'posts': [
                {
                  'id': 'p2',
                  'group_id': 'g1',
                  'author': 'Ravi · AutoCAD · Faridabad',
                  'mine': true,
                  'body': 'Thanks for the notes!',
                  'comment_count': 0,
                  'reaction_count': 1,
                  'reacted': false,
                  'poll': null,
                },
              ],
              'next': null,
            }, hold: hold),
          }),
        );
        await tester.tap(find.text('AutoCAD'));
        await tester.pump();
        // The new page slides in (none with less motion).
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SkeletonList), findsOneWidget);
        hold.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        _expectHalfWay(tester, find.text('Thanks for the notes!'), less: less);
        await tester.pumpAndSettle();
        expect(find.byType(SkeletonList), findsNothing);
      },
    );
  }
}
