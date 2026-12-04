import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/home/home_pack.dart';
import 'package:rvm_student/features/modules/learn_tab.dart';
import 'package:rvm_student/widgets/student_list.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _videosPath = '/v1/me/videos';

Map<String, dynamic> _video(String id, {int? at, String? locked}) => {
  'id': id,
  'title': 'Video $id',
  'module_name': 'Module 1',
  'duration_s': 900,
  'views_left': 1,
  'locked_reason': locked,
  'last_position_s': at,
  'access_ends_on': null,
};

ModuleApi _learnApi(ModuleReply videos) => ModuleApi({
  _videosPath: videos,
  '/v1/me/test-scores': const ModuleReply.ok({
    'overall_pct': null,
    'courses': <Object>[],
    'tests': <Object>[],
  }),
  '/v1/interview-packs': const ModuleReply.ok({'roles': <Object>[]}),
  '/v1/quizzes/daily': const ModuleReply.ok({
    'available': false,
    'questions': <Object>[],
  }),
  '/v1/quizzes/mock/roles': const ModuleReply.ok({'roles': <Object>[]}),
});

Widget _home(HomeExtras extras) => Scaffold(
  body: ListView(
    padding: const EdgeInsets.all(20),
    children: [HomeVideosCard(extras: extras)],
  ),
);

/// KP, 4 Dec 2026: Learn says why there are no videos, and Home shows the
/// recorded videos when there are some.
void main() {
  setUpAll(loadBundledFonts);

  group('Learn, Videos', () {
    testWidgets('switched off: videos are not open yet', (tester) async {
      await openModule(
        tester,
        const Scaffold(body: LearnTab()),
        _learnApi(
          const ModuleReply.refused(
            ServerFailure.status(503, code: 'MODULE_OFF'),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('learn-videos-empty')), findsOneWidget);
      expect(
        find.text(
          'Videos are not open yet. Your centre opens them for your course.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('open with none yet: no videos yet', (tester) async {
      await openModule(
        tester,
        const Scaffold(body: LearnTab()),
        _learnApi(const ModuleReply.ok({'videos': <Object>[]})),
      );
      expect(
        find.text('No videos yet. Your centre adds them as the course goes on.'),
        findsOneWidget,
      );
    });

    testWidgets('with videos: the list, and no empty line', (tester) async {
      await openModule(
        tester,
        const Scaffold(body: LearnTab()),
        _learnApi(ModuleReply.ok({'videos': [_video('1')]})),
      );
      expect(find.text('Video 1'), findsOneWidget);
      expect(find.byKey(const ValueKey('learn-videos-empty')), findsNothing);
    });
  });

  group('Home, videos', () {
    testWidgets('started ones first, as Continue watching, at most three', (
      tester,
    ) async {
      await openModule(
        tester,
        _home(
          HomeExtras(
            continueWatching: {
              'videos': [
                _video('1', at: 250),
                _video('2', at: 60),
                _video('3', at: 30),
                _video('4', at: 10),
              ],
            },
            videos: {
              'videos': [_video('9')],
            },
          ),
        ),
        ModuleApi({}),
      );
      expect(find.text('Continue watching'), findsOneWidget);
      expect(find.text('See all'), findsOneWidget);
      final rows = tester
          .widgetList<StudentListRow>(find.byType(StudentListRow))
          .toList();
      expect(rows.map((row) => row.title), ['Video 1', 'Video 2', 'Video 3']);
      expect(rows.first.lines, ['Module 1 · Stopped at 5 min']);
    });

    testWidgets('none started: the library, as Your videos', (tester) async {
      await openModule(
        tester,
        _home(
          HomeExtras(
            continueWatching: const {'videos': <Object>[]},
            videos: {
              'videos': [_video('1'), _video('2', locked: 'FEE_PENDING')],
            },
          ),
        ),
        ModuleApi({}),
      );
      expect(find.text('Your videos'), findsOneWidget);
      final rows = tester
          .widgetList<StudentListRow>(find.byType(StudentListRow))
          .toList();
      expect(rows.map((row) => row.lines), [
        ['Module 1 · 15 min'],
        ['Module 1 · 15 min · Locked'],
      ]);
    });

    testWidgets('no videos, or videos switched off: no card', (tester) async {
      await openModule(tester, _home(const HomeExtras()), ModuleApi({}));
      expect(find.byKey(const ValueKey('home-videos-card')), findsNothing);
    });

    for (final look in PageLook.values) {
      testWidgets('fits: ${look.label}', (tester) async {
        await openModule(
          tester,
          _home(
            HomeExtras(
              continueWatching: {
                'videos': [_video('1', at: 250), _video('2', at: 60)],
              },
            ),
          ),
          ModuleApi({}),
          look: look,
        );
        await expectPageFits(tester, look);
      });
    }
  });
}
