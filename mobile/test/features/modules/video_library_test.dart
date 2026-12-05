import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/learn_tab.dart';
import 'package:rvm_student/features/modules/video_detail_screen.dart';
import 'package:rvm_student/features/modules/video_library.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

Map<String, dynamic> _video(
  String id, {
  String title = '',
  String course = 'AutoCAD',
  String? module = 'Module 1',
  int duration = 900,
  int views = 1,
  int? at,
  String? locked,
  String? accessEnds,
  String? description,
}) => {
  'id': id,
  'kind': 'course',
  'title': title.isEmpty ? 'Video $id' : title,
  'course': {'id': 'c-$course', 'name': course},
  'module_name': module,
  'batch_id': null,
  'duration_s': duration,
  'views_left': views,
  'locked_reason': locked,
  'access_ends_on': accessEnds,
  'last_position_s': at,
  'last_watched_at': at == null ? null : '2026-12-05T06:00:00Z',
  'description': description,
  'thumbnail_url': null,
};

ModuleApi _learnApi(
  List<Map<String, dynamic>> videos, {
  List<Map<String, dynamic>> started = const [],
}) => ModuleApi({
  '/v1/me/videos': ModuleReply.ok({'videos': videos}),
  '/v1/me/videos/continue': ModuleReply.ok({'videos': started}),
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

final _library = [
  _video('1', title: 'Sketch constraints', at: 300),
  _video('2', title: 'Dimensions', module: 'Module 2'),
  _video(
    '3',
    title: 'Sheet metal basics',
    course: 'SolidWorks',
    module: 'Sheet metal',
    description: 'Flanges and bends.',
  ),
];

/// student_app #121 (KP, 5 Dec 2026): find a video (search, Continue
/// watching, groups by course and module), its own page with the view rules
/// in plain words, the one main action, and my feedback with RVM's reply.
void main() {
  setUpAll(loadBundledFonts);

  group('the library helpers', () {
    test('a search matches every word, in any case, across the title, '
        'course, module and description', () {
      final video = _video(
        'x',
        title: 'Sketch constraints',
        description: 'Fix a sketch with relations',
      );
      expect(videoMatches(video, ''), isTrue);
      expect(videoMatches(video, 'SKETCH'), isTrue);
      expect(videoMatches(video, 'autocad module'), isTrue);
      expect(videoMatches(video, 'relations sketch'), isTrue);
      expect(videoMatches(video, 'sketch solidworks'), isFalse);
    });

    test('how far I got: none before a start, capped at the end', () {
      expect(videoProgress(_video('a')), isNull);
      expect(videoProgress(_video('a', at: 450)), 0.5);
      expect(videoProgress(_video('a', at: 5000)), 1.0);
      expect(videoProgress(_video('a', at: 30, duration: 0)), isNull);
    });

    test('playable, and when one more view can be asked for', () {
      expect(videoPlayable(_video('a')), isTrue);
      expect(videoPlayable(_video('a', views: 0)), isFalse);
      expect(videoPlayable(_video('a', locked: 'FEE_PENDING')), isFalse);
      expect(videoNeedsView(_video('a', views: 0)), isTrue);
      expect(
        videoNeedsView(_video('a', views: 0, locked: 'NO_VIEWS_LEFT')),
        isTrue,
      );
      expect(
        videoNeedsView(_video('a', views: 0, locked: 'FEE_PENDING')),
        isFalse,
      );
      expect(videoNeedsView(_video('a')), isFalse);
    });

    testWidgets('groups keep the server order of courses, modules and '
        'videos', (tester) async {
      late List<VideoCourseGroup> groups;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              groups = groupVideos(context, [
                _video('1'),
                _video('2', course: 'SolidWorks'),
                _video('3', module: 'Module 2'),
                _video('4'),
                _video('5', module: null),
              ]);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(groups.map((g) => g.course), ['AutoCAD', 'SolidWorks']);
      final autocad = groups.first.modules;
      expect(autocad.map((m) => m.module), [
        'Module 1',
        'Module 2',
        'More videos',
      ]);
      expect(autocad.first.videos.map((v) => v['id']), ['1', '4']);
    });
  });

  group('Learn, finding a video', () {
    testWidgets('Continue watching, then every video by course and module, '
        'each with its state', (tester) async {
      await openModule(
        tester,
        const Scaffold(body: LearnTab()),
        _learnApi(_library, started: [_library.first]),
      );
      expect(find.byKey(const ValueKey('learn-continue')), findsOneWidget);
      expect(find.text('All videos'), findsOneWidget);
      // Two courses: each is named, and its modules under it.
      expect(find.text('AutoCAD'), findsOneWidget);
      expect(find.text('SolidWorks'), findsOneWidget);
      expect(find.text('Module 2 · 1 video'), findsOneWidget);
      expect(find.text('Sheet metal · 1 video'), findsOneWidget);
      // The started video is in Continue watching and in its module.
      expect(find.text('Sketch constraints'), findsNWidgets(2));
      expect(find.textContaining('Stopped at 5:00'), findsWidgets);
      expect(find.text('1 view left'), findsWidgets);
    });

    testWidgets('a search narrows the list and hides Continue watching; '
        'nothing found says so; clearing brings all back', (tester) async {
      await openModule(
        tester,
        const Scaffold(body: LearnTab()),
        _learnApi(_library, started: [_library.first]),
      );
      await tester.enterText(
        find.byKey(const ValueKey('learn-video-search')),
        'flanges',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 video found'), findsOneWidget);
      expect(find.text('Sheet metal basics'), findsOneWidget);
      expect(find.text('Dimensions'), findsNothing);
      expect(find.byKey(const ValueKey('learn-continue')), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('learn-video-search')),
        'welding',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('learn-videos-no-match')),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Clear the search'));
      await tester.pumpAndSettle();
      expect(find.text('All videos'), findsOneWidget);
      expect(find.text('Dimensions'), findsOneWidget);
    });

    testWidgets('a video opens its own page, not the player', (tester) async {
      await openModule(
        tester,
        const Scaffold(body: LearnTab()),
        _learnApi(_library),
      );
      await tester.tap(find.text('Dimensions'));
      await tester.pumpAndSettle();
      expect(find.byType(VideoDetailScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('video-rules')), findsOneWidget);
    });

    for (final look in PageLook.values) {
      testWidgets('fits: ${look.label}', (tester) async {
        await openModule(
          tester,
          const Scaffold(body: LearnTab()),
          _learnApi(_library, started: [_library.first]),
          look: look,
        );
        await expectPageFits(tester, look);
      });
    }
  });

  group('the video page', () {
    Future<ModuleApi> openPage(
      WidgetTester tester,
      Map<String, dynamic> video, {
      Map<String, ModuleReply> more = const {},
      PageLook look = PageLook.phone,
    }) => openModule(
      tester,
      VideoDetailScreen(video: video),
      ModuleApi({...more}),
      look: look,
      routes: ['/fees'],
    );

    testWidgets('a playable video: the description, the rules in plain '
        'words and Play', (tester) async {
      await openPage(
        tester,
        _video(
          '3',
          title: 'Sheet metal basics',
          description: 'Flanges and bends.',
          accessEnds: '2027-08-07',
        ),
      );
      expect(find.text('Sheet metal basics'), findsOneWidget);
      expect(find.text('AutoCAD · Module 1 · 15 min'), findsOneWidget);
      expect(find.text('Flanges and bends.'), findsOneWidget);
      expect(
        find.text(
          'You have 1 view left. A view is used once 5% has played.',
        ),
        findsOneWidget,
      );
      expect(find.text('Open till 7 Aug 2027.'), findsOneWidget);
      expect(find.byKey(const ValueKey('video-page-play')), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
    });

    testWidgets('a started video says where I stopped and carries on', (
      tester,
    ) async {
      await openPage(tester, _video('1', at: 300));
      expect(
        find.text('You stopped at 5:00. Playing carries on from there.'),
        findsOneWidget,
      );
      expect(find.text('Carry on watching'), findsOneWidget);
    });

    testWidgets('fees due: why, and Pay fees as the action', (tester) async {
      await openPage(tester, _video('1', locked: 'FEE_PENDING'));
      expect(find.text('Opens when fees are paid'), findsOneWidget);
      expect(find.text('Clear your fees to watch this.'), findsOneWidget);
      expect(find.byKey(const ValueKey('video-page-play')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('video-page-pay')));
      await tester.pumpAndSettle();
      expect(find.text('/fees'), findsOneWidget);
    });

    testWidgets('no views left: ask for one more, once', (tester) async {
      final api = await openPage(
        tester,
        _video('1', views: 0, locked: 'NO_VIEWS_LEFT'),
      );
      expect(find.text('No views left'), findsOneWidget);
      expect(find.text('No views are left for this video.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('video-page-ask')));
      await tester.pumpAndSettle();
      expect(api.bodiesTo('/v1/videos/1/extra-view-requests'), [
        {'reason': 'I need one more view.'},
      ]);
      expect(find.text('Asked. Your centre will answer.'), findsOneWidget);
      final button = tester.widget<ButtonStyleButton>(
        find.descendant(
          of: find.byKey(const ValueKey('video-page-ask')),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('another lock: why, and no action', (tester) async {
      await openPage(tester, _video('1', locked: 'ACCESS_ENDED'));
      expect(find.text('Access ended'), findsOneWidget);
      expect(
        find.text('Your access to this video has ended.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('video-page-play')), findsNothing);
      expect(find.byKey(const ValueKey('video-page-ask')), findsNothing);
    });

    testWidgets('my feedback and RVM\'s reply show before playing', (
      tester,
    ) async {
      await openPage(
        tester,
        _video('1', at: 300),
        more: {
          '/v1/videos/1/feedback': const ModuleReply.ok({
            'can_give': true,
            'feedback': {
              'rating': 4,
              'comment': 'Clear steps.',
              'reply': 'Thank you, we added a practice file.',
              'replied_at': '2026-12-05T08:00:00Z',
              'created_at': '2026-12-04T12:00:00Z',
              'updated_at': '2026-12-04T12:00:00Z',
            },
          }),
        },
      );
      await tester.scrollUntilVisible(
        find.text('Thank you, we added a practice file.'),
        200,
      );
      expect(find.text('Your feedback'), findsOneWidget);
      expect(find.text('Clear steps.'), findsOneWidget);
    });

    for (final look in PageLook.values) {
      testWidgets('fits: ${look.label}', (tester) async {
        await openPage(
          tester,
          _video(
            '1',
            at: 300,
            accessEnds: '2027-08-07',
            description: 'Flanges and bends.',
          ),
          look: look,
        );
        await expectPageFits(tester, look);
      });
      testWidgets('fits with no views left: ${look.label}', (tester) async {
        await openPage(
          tester,
          _video('1', views: 0, locked: 'NO_VIEWS_LEFT'),
          look: look,
        );
        await expectPageFits(tester, look);
      });
    }
  });
}
