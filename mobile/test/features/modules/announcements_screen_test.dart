import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _path = '/v1/me/announcements';

const _announcements = {
  'announcements': [
    {
      'id': 'a1',
      'title': 'Holiday on Friday',
      'message':
          'The centre is closed on Friday for Guru Nanak Jayanti. Classes '
          'resume on Saturday.',
      'scope': 'all',
      'batch_id': null,
      'created_at': '2026-11-25T10:00:00Z',
    },
    {
      'id': 'a2',
      'title': 'Lab timings',
      'message': 'Lab 2 opens at 9 from Monday.',
      'scope': 'batch',
      'batch_id': 'b1',
      'created_at': '2026-11-20T10:00:00Z',
    },
  ],
};

ModuleApi _api([ModuleReply? reply]) =>
    ModuleApi({_path: reply ?? const ModuleReply.ok(_announcements)});

/// student_app #102, Announcements' rvm-ds@1 template pass: each
/// announcement a card (the title at 700, the message, the date), the
/// empty state in the middle of the screen, grey blocks while they load.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('each announcement a card: its title, message and date', (
    tester,
  ) async {
    await openModule(tester, const AnnouncementsScreen(), _api());

    expect(find.byType(StudentCard), findsNWidgets(2));
    final first = find.byType(StudentCard).first;
    for (final words in [
      'Holiday on Friday',
      'The centre is closed on Friday for Guru Nanak Jayanti. Classes '
          'resume on Saturday.',
      '25/11/2026',
    ]) {
      expect(
        find.descendant(of: first, matching: find.text(words)),
        findsOneWidget,
      );
    }
    expect(
      topOf(tester, find.text('Holiday on Friday')),
      lessThan(topOf(tester, find.text('25/11/2026'))),
    );
    expect(
      topOf(tester, find.text('25/11/2026')),
      lessThan(topOf(tester, find.text('Lab timings'))),
    );
  });

  testWidgets('none: the empty state in the middle of the screen', (
    tester,
  ) async {
    await openModule(
      tester,
      const AnnouncementsScreen(),
      _api(const ModuleReply.ok({'announcements': <Object>[]})),
    );
    expect(find.byType(StudentEmptyState), findsOneWidget);
    final words = tester.getRect(find.text('No announcements.'));
    final body = tester.getRect(find.byType(Scaffold));
    expect(words.center.dy, greaterThan(body.height / 3));
  });

  testWidgets('a pull reads them again', (tester) async {
    final api = await openModule(tester, const AnnouncementsScreen(), _api());
    await tester.fling(find.text('Lab timings'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(api.readsOf(_path), 2);
  });

  testWidgets('a pull that starts on the blank space under one announcement '
      'reads them again too', (tester) async {
    final api = await openModule(
      tester,
      const AnnouncementsScreen(),
      _api(
        const ModuleReply.ok({
          'announcements': [
            {
              'id': 'a2',
              'title': 'Lab timings',
              'message': 'Lab 2 opens at 9 from Monday.',
              'scope': 'batch',
              'batch_id': 'b1',
              'created_at': '2026-11-20T10:00:00Z',
            },
          ],
        }),
      ),
    );
    await pullFromUnder(tester, find.byType(StudentCard));
    expect(api.readsOf(_path), 2);
  });

  testWidgets('grey blocks while they load, never a spinner; a refusal shows '
      'the error state and Try again reads again', (tester) async {
    final hold = Completer<void>();
    final api = await openModule(
      tester,
      const AnnouncementsScreen(),
      _api(ModuleReply.refused(const NoConnectionFailure(), hold: hold)),
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(StudentErrorState), findsOneWidget);

    api.replies[_path] = const ModuleReply.ok(_announcements);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.readsOf(_path), 2);
    expect(find.text('Lab timings'), findsOneWidget);
  });

  for (final look in PageLook.values) {
    testWidgets('fits: ${look.label}', (tester) async {
      await openModule(tester, const AnnouncementsScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });
  }
}
