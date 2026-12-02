import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/home/home_tab.dart';
import 'package:rvm_student/features/home/student_tab_bar.dart';
import 'package:rvm_student/features/home/visitor_sections.dart';
import 'package:rvm_student/features/join/join_screen.dart';
import 'package:rvm_student/features/linking/already_paid_screen.dart';
import 'package:rvm_student/features/visitor/free_lessons_screen.dart';
import 'package:rvm_student/features/visitor/placement_stories_screen.dart';
import 'package:rvm_student/features/visitor/visitor_quiz_screen.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/photo_block.dart';
import 'package:rvm_student/widgets/states.dart';

import '../../support/bundled_fonts.dart';
import '../../support/screen.dart';
import 'home_harness.dart';

/// student_app #103: the visitor's Home. The summary block with the story
/// circles (N01), the two doors (C10 the light pill, C11 the fade), N02
/// free lessons, "Before you join" with N03 (the course quiz) and N04 (a
/// visit), N05 next batches with a seat request, and N06 placement
/// stories. Each part loads on its own, with a skeleton, an error with Try
/// again and an empty state, and hides when the server switches its module
/// or library off.
void main() {
  setUpAll(loadBundledFonts);

  const lecturesPath = StudentApi.visitorLecturesPath;
  const quizzesPath = StudentApi.visitorQuizzesPath;
  const branchesPath = StudentApi.publicBranchesPath;

  Map<String, Reply> replies({
    Reply? lectures,
    Reply? quizzes,
    Reply? branches,
    Reply? batches,
    Reply? videos,
  }) => {
    lecturesPath:
        lectures ??
        const Reply.ok({
          'lectures': [
            {
              'id': 'l1',
              'topic': 'CNC',
              'title': 'First day on the VMC',
              'description': null,
              'video_youtube_id': 'abc',
              'duration_minutes': 12,
              'watched': false,
            },
            {
              'id': 'l2',
              'topic': 'AutoCAD',
              'title': 'AutoCAD basics',
              'description': null,
              'video_youtube_id': 'def',
              'duration_minutes': 20,
              'watched': true,
            },
          ],
        }),
    quizzesPath:
        quizzes ??
        const Reply.ok({
          'quizzes': [
            {
              'id': 'q1',
              'kind': 'course_suggestion',
              'title': 'Which course suits me?',
              'description': null,
              'questions': 5,
            },
            {
              'id': 'q2',
              'kind': 'practice',
              'title': 'Practice round',
              'description': null,
              'questions': 3,
            },
          ],
        }),
    branchesPath:
        branches ??
        const Reply.ok({
          'branches': [
            {'id': 1, 'name': 'Faridabad'},
          ],
        }),
    StudentApi.publicBatchesPath:
        batches ??
        const Reply.ok({
          'enabled': false,
          'version': 0,
          'built_at': null,
          'window': null,
          'items': <Object>[],
          'families': <Object>[],
          'demand': <String, Object>{},
          'totals': null,
        }),
    StudentApi.publicVideosPath:
        videos ??
        const Reply.ok({
          'enabled': false,
          'version': 0,
          'built_at': null,
          'videos': <Object>[],
        }),
    StudentApi.placementPromptsPath: const Reply.ok({'prompts': <Object>[]}),
    StudentApi.consentRequestsPath: const Reply.ok({'requests': <Object>[]}),
  };

  final visitor = accountJson(stage: 'visitor', linkState: 'unlinked');
  final hero = find.byKey(HomeTab.heroKey);
  Finder inHero(Finder finder) => find.descendant(of: hero, matching: finder);
  final lessons = find.byType(FreeLessonsSection);
  final join = find.byType(BeforeYouJoinSection);
  final light = StudentPalette.light;

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find
          .descendant(
            of: find.byType(HomeTab),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  group('the summary block', () {
    testWidgets('"Where are you today?", the line, and the two doors: the '
        'light pill and the one fade, side by side', (tester) async {
      await launchSignedIn(tester, account: visitor, replies: replies());
      expect(tester.takeException(), isNull);
      expect(inHero(find.text('Where are you today?')), findsOneWidget);
      expect(
        inHero(
          find.text(
            'Pick the one that fits you. You can visit a centre for either.',
          ),
        ),
        findsOneWidget,
      );

      final paid = find.ancestor(
        of: find.text('I have already paid'),
        matching: find.byType(FilledButton),
      );
      final layer = find.descendant(
        of: paid,
        matching: find.byType(StudentPillLayer),
      );
      expect(tester.widget<StudentPillLayer>(layer).color, light.onShell);
      expect(tester.getSize(layer).height, StudentSizes.controlMd);
      expect(tester.getSize(paid).height, greaterThanOrEqualTo(48));

      // The one fade on the screen is "I want to join".
      expect(find.byType(StudentFadeButton), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StudentFadeButton),
          matching: find.text('I want to join'),
        ),
        findsOneWidget,
      );
      final left = tester.getRect(paid);
      final right = tester.getRect(find.byType(StudentFadeButton));
      expect(left.top, right.top);
      expect(left.width, closeTo(right.width, 0.5));
      expect(left.right, lessThan(right.left));
    });

    testWidgets('each door keeps today\'s line, read out after its label', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await launchSignedIn(tester, account: visitor, replies: replies());
      expect(
        tester.getSemantics(find.text('I have already paid')),
        matchesSemantics(
          label: 'I have already paid',
          hint: 'Link the admission you already have at your centre.',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        find.semantics.byHint('Talk to a centre about a course.'),
        findsOne,
      );
      semantics.dispose();
    });

    testWidgets('the doors open today\'s screens', (tester) async {
      await launchSignedIn(tester, account: visitor, replies: replies());
      await tester.tap(find.text('I have already paid'));
      await tester.pumpAndSettle();
      expect(find.byType(AlreadyPaidScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('I want to join'));
      await tester.pumpAndSettle();
      expect(find.byType(JoinScreen), findsOneWidget);
    });

    testWidgets('on a 320 phone in Hindi the doors stack, full width', (
      tester,
    ) async {
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(),
        language: 'hi',
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      final paid = tester.getRect(
        find.ancestor(
          of: find.text('मैंने पहले ही भुगतान कर दिया है'),
          matching: find.byType(FilledButton),
        ),
      );
      final fade = tester.getRect(find.byType(StudentFadeButton));
      expect(fade.top, greaterThan(paid.bottom));
      expect(paid.width, 320 - 40);
      expect(fade.width, 320 - 40);
    });
  });

  testWidgets('the library switches off: no story circles, next batches or '
      'placement stories, no claim, and no error', (tester) async {
    final adapter = await launchSignedIn(
      tester,
      account: visitor,
      replies: replies(),
    );
    await scrollTo(tester, find.text('Explore'));
    for (final absent in [
      'Next batches',
      'Placement stories',
      'See all',
      'Placement is free for life for every RVM student.',
    ]) {
      expect(find.text(absent), findsNothing, reason: absent);
    }
    expect(find.byType(StudentSectionError), findsNothing);
    expect(
      adapter.seen.where((r) => r.uri.path == StudentApi.publicBatchesPath),
      isNotEmpty,
    );
    expect(
      adapter.seen.where((r) => r.uri.path == StudentApi.publicVideosPath),
      isNotEmpty,
    );
  });

  group('N05 next batches', () {
    const realBatch = {
      'batch_id': 'b1',
      'projected': false,
      'family': 'solidworks',
      'family_name': 'SolidWorks',
      'centre_id': 1,
      'centre': 'Faridabad',
      'start_date': '2026-11-23',
      'joining_closes': '2026-11-26',
      'days': [1, 2, 3, 4, 5],
      'start_time': '11:00',
      'end_time': '13:00',
      'mode': 'offline',
      'created_at': '2026-11-20T06:10:00Z',
      'is_new': true,
      'full': false,
      'filling': true,
      'seats_left': 2,
    };
    const regular = {
      'batch_id': null,
      'projected': true,
      'label': 'Regular timing',
      'family': 'cnc',
      'family_name': 'CNC',
      'centre_id': 1,
      'centre': 'Faridabad',
      'start_date': '2026-11-30',
      'days': [1, 2, 3, 4, 5],
      'start_time': '10:00',
      'end_time': '12:00',
      'mode': 'offline',
      'is_new': false,
      'full': false,
      'filling': false,
      'seats_left': null,
    };
    Reply feed({bool enabled = true}) => Reply.ok({
      'enabled': enabled,
      'version': 12,
      'built_at': '2026-11-25T09:05:00Z',
      'window': {'from': '2026-11-22', 'to': '2026-12-25'},
      'items': enabled
          ? [realBatch, regular]
          : <Object>[],
      'families': <Object>[],
      'demand': <String, Object>{},
      'totals': null,
    });

    testWidgets('the website\'s rows and badges, every number from the '
        'server', (tester) async {
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(batches: feed()),
      );
      await scrollTo(tester, find.text('Next batches'));
      expect(find.text('Next batches'), findsOneWidget);
      expect(find.text('SolidWorks'), findsOneWidget);
      expect(find.text('Faridabad'), findsWidgets);
      expect(find.text('Starts Nov 23, 2026'), findsOneWidget);
      expect(find.text('Joining closes Nov 26, 2026'), findsOneWidget);
      expect(
        find.text('Mon, Tue, Wed, Thu, Fri · 11:00–13:00'),
        findsOneWidget,
      );
      expect(find.text('New'), findsOneWidget);
      expect(find.text('Filling fast'), findsOneWidget);
      expect(find.text('Only 2 seats left'), findsOneWidget);
      // The projected row is the centre's regular timing, with no request.
      expect(find.text('Regular timing'), findsOneWidget);
      expect(find.text('CNC'), findsOneWidget);
      expect(find.text('Request this seat'), findsOneWidget);
    });

    testWidgets('"Request this seat" sends the seat_request enquiry with the '
        'batch and the person\'s answers', (tester) async {
      final answers = replies(batches: feed())
        ..[StudentApi.publicEnquiriesPath] = const Reply(
          202,
          {'id': 'e1', 'status': 'received'},
        );
      final adapter = await launchSignedIn(
        tester,
        account: visitor,
        replies: answers,
      );
      await scrollTo(tester, find.text('Request this seat'));
      await tester.tap(find.text('Request this seat'));
      await tester.pumpAndSettle();
      expect(find.text('Request this seat'), findsNWidgets(2));
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Asha Verma');
      await tester.enterText(fields.at(1), '9876543210');
      await tester.pumpAndSettle();

      final dropdowns = find.byType(DropdownButtonFormField<String>);
      await tester.tap(dropdowns.at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Morning').last);
      await tester.pumpAndSettle();
      await tester.tap(dropdowns.at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('This week').last);
      await tester.pumpAndSettle();
      await tester.tap(dropdowns.at(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diploma').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      final sent = adapter.seen.lastWhere(
        (r) => r.uri.path == StudentApi.publicEnquiriesPath,
      );
      expect(sent.method, 'POST');
      final body = sent.options.data is String
          ? json.decode(sent.options.data as String) as Map<String, dynamic>
          : sent.options.data as Map<String, dynamic>;
      expect(body['name'], 'Asha Verma');
      expect(body['phone'], '9876543210');
      expect(body['form_type'], 'seat_request');
      expect(body['source'], 'student_app');
      expect(body['batch_id'], 'b1');
      expect(body['location_id'], 1);
      expect(body['preferred_slot'], 'morning');
      expect(body['start_when'], 'this_week');
      expect(body['qualification'], 'diploma');
      expect(find.text('Request sent. The centre will call you.'), findsOneWidget);
    });

    testWidgets('closing the form sends nothing', (tester) async {
      final adapter = await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(batches: feed()),
      );
      await scrollTo(tester, find.text('Request this seat'));
      await tester.tap(find.text('Request this seat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        adapter.seen.where(
          (r) =>
              r.method == 'POST' &&
              r.uri.path == StudentApi.publicEnquiriesPath,
        ),
        isEmpty,
      );
    });
  });

  group('N01 story circles and N06 placement stories', () {
    const stories = {
      'enabled': true,
      'version': 3,
      'built_at': '2026-11-25T10:20:00Z',
      'videos': [
        {
          'id': 'v1',
          'platform': 'youtube',
          'video_id': 'abc',
          'is_short': true,
          'title': 'From ITI to CNC programmer',
          'caption': null,
          'poster_url': null,
          'url': 'https://www.youtube.com/shorts/abc',
          'embed_url': 'https://www.youtube-nocookie.com/embed/abc',
          'tags': ['story'],
          'families': ['cnc'],
          'centre_ids': [1],
          'pinned': true,
        },
        {
          'id': 'v2',
          'platform': 'youtube',
          'video_id': 'def',
          'is_short': true,
          'title': 'Pune workshop tour',
          'caption': null,
          'poster_url': null,
          'url': 'https://www.youtube.com/shorts/def',
          'embed_url': 'https://www.youtube-nocookie.com/embed/def',
          'tags': ['story'],
          'families': ['solidworks'],
          'centre_ids': [2],
          'pinned': false,
        },
        {
          'id': 'v3',
          'platform': 'youtube',
          'video_id': 'ghi',
          'is_short': true,
          'title': 'Placed at a CNC shop',
          'caption': 'A real story',
          'poster_url': null,
          'url': 'https://www.youtube.com/shorts/ghi',
          'embed_url': 'https://www.youtube-nocookie.com/embed/ghi',
          'tags': ['placement'],
          'families': ['cnc'],
          'centre_ids': [1],
          'pinned': false,
        },
        {
          'id': 'v4',
          'platform': 'youtube',
          'video_id': 'jkl',
          'is_short': true,
          'title': 'From the floor to the office',
          'caption': null,
          'poster_url': null,
          'url': 'https://www.youtube.com/shorts/jkl',
          'embed_url': 'https://www.youtube-nocookie.com/embed/jkl',
          'tags': ['placement'],
          'families': ['cnc'],
          'centre_ids': [2],
          'pinned': false,
        },
      ],
    };
    const twoBranches = Reply.ok({
      'branches': [
        {'id': 1, 'name': 'Faridabad'},
        {'id': 2, 'name': 'Pune'},
        {'id': 3, 'name': 'Lucknow'},
      ],
    });

    testWidgets('a story circle per centre with a video, and only those '
        'centres', (tester) async {
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(branches: twoBranches, videos: const Reply.ok(stories)),
      );
      expect(inHero(find.text('Faridabad')), findsOneWidget);
      expect(inHero(find.text('Pune')), findsOneWidget);
      // Lucknow has no video: no circle.
      expect(inHero(find.text('Lucknow')), findsNothing);
      await tester.tap(inHero(find.text('Pune')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('N06 shows the placement videos, and See all opens the '
        'rest', (tester) async {
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(branches: twoBranches, videos: const Reply.ok(stories)),
      );
      await scrollTo(tester, find.text('Placement stories'));
      expect(find.text('Placement stories'), findsOneWidget);
      expect(find.text('See all'), findsOneWidget);
      expect(find.text('Placed at a CNC shop'), findsOneWidget);
      expect(find.text('From the floor to the office'), findsOneWidget);
      // A story that is not a placement is not in N06.
      expect(find.text('From ITI to CNC programmer'), findsNothing);
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      expect(find.byType(PlacementStoriesScreen), findsOneWidget);
      expect(find.text('Placed at a CNC shop'), findsOneWidget);
      expect(find.text('From the floor to the office'), findsOneWidget);
    });

    testWidgets('the stories library switched off hides both parts', (
      tester,
    ) async {
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(
          branches: twoBranches,
          videos: const Reply.ok({
            'enabled': false,
            'version': 0,
            'built_at': null,
            'videos': <Object>[],
          }),
        ),
      );
      await scrollTo(tester, find.text('Explore'));
      expect(inHero(find.text('Faridabad')), findsNothing);
      expect(find.text('Placement stories'), findsNothing);
      expect(find.text('See all'), findsNothing);
    });
  });

  group('N02 free lessons', () {
    testWidgets('the first lesson is the video card, the rest are rows; '
        'each line is the server\'s topic, minutes and watched', (
      tester,
    ) async {
      await launchSignedIn(tester, account: visitor, replies: replies());
      Finder inLessons(Finder finder) =>
          find.descendant(of: lessons, matching: finder);
      expect(inLessons(find.text('Free lessons')), findsOneWidget);
      expect(inLessons(find.text('No payment needed')), findsOneWidget);
      final card = inLessons(find.byType(StudentVideoCard));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('First day on the VMC')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('CNC · 12 min')),
        findsOneWidget,
      );
      // Under the block, before "Before you join".
      expect(
        tester.getRect(lessons).top,
        greaterThanOrEqualTo(tester.getRect(hero).bottom),
      );
      // Each part carries the 16 above it, so the two meet.
      expect(
        tester.getRect(lessons).bottom,
        lessThanOrEqualTo(tester.getRect(join).top),
      );
      expect(
        tester.getRect(find.text('First day on the VMC')).bottom,
        lessThan(tester.getRect(find.text('Before you join')).top),
      );
      await scrollTo(tester, inLessons(find.text('AutoCAD basics')));
      expect(
        inLessons(find.text('AutoCAD · 20 min · Watched')),
        findsOneWidget,
      );
    });

    testWidgets('All lessons opens the pack free-lessons screen: its topic '
        'chips, the lessons and Book a free demo class', (tester) async {
      await launchSignedIn(tester, account: visitor, replies: replies());
      await scrollTo(tester, find.text('All lessons'));
      await tester.tap(find.text('All lessons'));
      await tester.pumpAndSettle();
      expect(find.byType(FreeLessonsScreen), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('CNC'), findsWidgets);
      expect(
        find.widgetWithText(StudentFadeButton, 'Book a free demo class'),
        findsOneWidget,
      );
    });

    testWidgets('while it loads, a skeleton, never a spinner; the next part '
        'does not wait for it', (tester) async {
      final hold = Completer<void>();
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(
          lectures: Reply(200, const {'lectures': <Object>[]}, hold: hold),
        ),
      );
      expect(
        find.descendant(of: lessons, matching: find.byType(ShimmerBox)),
        findsWidgets,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        find.descendant(
          of: join,
          matching: find.text('Which course suits me?'),
        ),
        findsOneWidget,
      );
      hold.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('with the motion on, the skeleton fades into the lessons in '
        '200 ms on the kit easing; with less motion it just changes', (
      tester,
    ) async {
      final answers = replies(lectures: refusal(500, 'SERVER_ERROR'));
      await launchSignedIn(tester, account: visitor, replies: answers);
      // The harness asks for less motion; this test wants the motion. A
      // state keeps the timing it came in with, so the skeleton is brought
      // back with the motion on: Try again after a failure.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      await tester.pump();

      final reveal = find.descendant(
        of: lessons,
        matching: find.byType(AnimatedSwitcher),
      );
      final switcher = tester.widget<AnimatedSwitcher>(reveal);
      expect(switcher.duration, StudentMotion.base);
      expect(switcher.switchInCurve, StudentMotion.easing);
      expect(switcher.switchOutCurve, StudentMotion.easing);
      final skeleton = find.descendant(
        of: lessons,
        matching: find.byType(ShimmerBox),
      );
      final title = find.text('First day on the VMC');

      final hold = Completer<void>();
      answers[lecturesPath] = Reply(
        200,
        replies()[lecturesPath]!.body,
        hold: hold,
      );
      await tester.tap(
        find.descendant(of: lessons, matching: find.text('Try again')),
      );
      await tester.pump();
      await tester.pump(StudentMotion.base * 2);
      expect(skeleton, findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      hold.complete();
      for (var i = 0; i < 20 && title.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      expect(title, findsOneWidget);
      // The fade starts in the frame the lessons arrive. Halfway: the
      // skeleton going and the lessons coming, one over the other, each at
      // the eased opacity.
      await tester.pump(StudentMotion.base ~/ 2);
      expect(skeleton, findsWidgets);
      double opacityOf(Finder child) => tester
          .widget<FadeTransition>(
            find
                .descendant(
                  of: reveal,
                  matching: find.ancestor(
                    of: child,
                    matching: find.byType(FadeTransition),
                  ),
                )
                .first,
          )
          .opacity
          .value;
      final half = StudentMotion.easing.transform(0.5);
      expect(opacityOf(title), closeTo(half, 0.01));
      expect(opacityOf(skeleton.first), closeTo(half, 0.01));
      await tester.pump(StudentMotion.base);
      expect(skeleton, findsNothing);
      expect(opacityOf(title), 1);

      // Less motion: no fade at all.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      expect(tester.widget<AnimatedSwitcher>(reveal).duration, Duration.zero);
      await tester.pumpAndSettle();
    });

    testWidgets('with less motion a part changes from its skeleton to its '
        'lessons in one frame', (tester) async {
      final hold = Completer<void>();
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(
          lectures: Reply(200, replies()[lecturesPath]!.body, hold: hold),
        ),
      );
      final reveal = find.descendant(
        of: lessons,
        matching: find.byType(AnimatedSwitcher),
      );
      expect(tester.widget<AnimatedSwitcher>(reveal).duration, Duration.zero);
      final skeleton = find.descendant(
        of: lessons,
        matching: find.byType(ShimmerBox),
      );
      final title = find.text('First day on the VMC');
      expect(skeleton, findsWidgets);
      hold.complete();
      for (var i = 0; i < 20 && title.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      expect(title, findsOneWidget);
      await tester.pump();
      expect(skeleton, findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('a failure shows its cause and Try again, which reads them '
        'again; the other parts stay', (tester) async {
      final answers = replies(
        lectures: refusal(500, 'SERVER_ERROR', requestId: 'req-lessons'),
      );
      final adapter = await launchSignedIn(
        tester,
        account: visitor,
        replies: answers,
      );
      final error = find.descendant(
        of: lessons,
        matching: find.byType(StudentSectionError),
      );
      expect(error, findsOneWidget);
      expect(find.text('req-lessons'), findsOneWidget);
      expect(
        find.descendant(of: join, matching: find.text('Visit a centre')),
        findsOneWidget,
      );
      expect(inHero(find.text('I want to join')), findsOneWidget);

      answers[lecturesPath] = replies()[lecturesPath]!;
      final calls = callsTo(adapter, lecturesPath);
      await tester.tap(
        find.descendant(of: error, matching: find.text('Try again')),
      );
      await tester.pumpAndSettle();
      expect(callsTo(adapter, lecturesPath), calls + 1);
      expect(error, findsNothing);
      expect(find.text('First day on the VMC'), findsOneWidget);
    });

    testWidgets('none published: the empty line in its card', (tester) async {
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(lectures: const Reply.ok({'lectures': <Object>[]})),
      );
      expect(
        find.descendant(
          of: lessons,
          matching: find.text('No free lessons yet. Check back soon.'),
        ),
        findsOneWidget,
      );
      expect(find.byType(StudentVideoCard), findsNothing);
    });

    testWidgets('a lesson that cannot open records nothing', (tester) async {
      final adapter = await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(),
      );
      await tester.tap(find.byType(StudentVideoCard));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        adapter.seen.where((r) => r.uri.path.endsWith('/watched')),
        isEmpty,
      );
    });
  });

  group('Before you join (N03, N04)', () {
    testWidgets('the course quiz by its own title and question count, then '
        'Visit a centre; a practice quiz is not the course quiz', (
      tester,
    ) async {
      await launchSignedIn(tester, account: visitor, replies: replies());
      Finder inJoin(Finder finder) =>
          find.descendant(of: join, matching: finder);
      expect(inJoin(find.text('Before you join')), findsOneWidget);
      expect(inJoin(find.text('Which course suits me?')), findsOneWidget);
      expect(inJoin(find.text('5 questions')), findsOneWidget);
      expect(inJoin(find.text('Practice round')), findsNothing);
      expect(inJoin(find.text('Visit a centre')), findsOneWidget);
      expect(
        inJoin(find.text('Demo class or a counsellor call')),
        findsOneWidget,
      );
      expect(
        tester.getRect(inJoin(find.text('Which course suits me?'))).top,
        lessThan(tester.getRect(inJoin(find.text('Visit a centre'))).top),
      );
    });

    testWidgets('N03 opens the course quiz: a skeleton while it loads, '
        'never a spinner, then its questions', (tester) async {
      final hold = Completer<void>();
      final answers = replies()
        ..['/v1/visitor/quizzes/q1'] = Reply(200, const {
          'id': 'q1',
          'kind': 'course_suggestion',
          'title': 'Which course suits me?',
          'description': null,
          'questions': [
            {
              'id': 'x1',
              'prompt': 'What do you enjoy most?',
              'options': [
                {'key': 'a', 'label': 'Drawing machine parts'},
                {'key': 'b', 'label': 'Running machines'},
              ],
            },
          ],
        }, hold: hold);
      await launchSignedIn(tester, account: visitor, replies: answers);
      await scrollTo(tester, find.text('Which course suits me?'));
      await tester.tap(find.text('Which course suits me?'));
      await tester.pumpAndSettle();
      expect(find.byType(VisitorQuizScreen), findsOneWidget);
      expect(
        tester.widget<VisitorQuizScreen>(find.byType(VisitorQuizScreen)).id,
        'q1',
      );
      expect(find.byType(SkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text('What do you enjoy most?'), findsOneWidget);
    });

    testWidgets('N04 opens the booking form; closing it books nothing', (
      tester,
    ) async {
      final adapter = await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(),
      );
      await scrollTo(tester, find.text('Visit a centre'));
      await tester.tap(find.text('Visit a centre'));
      await tester.pumpAndSettle();
      expect(find.text('Book a visit'), findsOneWidget);
      expect(find.text('Faridabad'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Book a visit'), findsNothing);
      expect(
        adapter.seen.where(
          (r) => r.method == 'POST' && r.uri.path == '/v1/visitor/visits',
        ),
        isEmpty,
      );
    });

    testWidgets('a failure shows Try again; the free lessons stay', (
      tester,
    ) async {
      final answers = replies(quizzes: refusal(500, 'SERVER_ERROR'));
      await launchSignedIn(tester, account: visitor, replies: answers);
      expect(
        find.descendant(of: join, matching: find.byType(StudentSectionError)),
        findsOneWidget,
      );
      expect(find.byType(StudentVideoCard), findsOneWidget);

      answers[quizzesPath] = replies()[quizzesPath]!;
      await scrollTo(
        tester,
        find.descendant(of: join, matching: find.text('Try again')),
      );
      await tester.tap(
        find.descendant(of: join, matching: find.text('Try again')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Which course suits me?'), findsOneWidget);
    });

    testWidgets('no course quiz and no centre: the empty line', (tester) async {
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(
          quizzes: const Reply.ok({
            'quizzes': [
              {
                'id': 'q2',
                'kind': 'practice',
                'title': 'Practice round',
                'description': null,
                'questions': 3,
              },
            ],
          }),
          branches: const Reply.ok({'branches': <Object>[]}),
        ),
      );
      expect(
        find.descendant(
          of: join,
          matching: find.text('Nothing to try here yet. Check back soon.'),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('the visitor module switched off: both parts hide, without an '
      'error; the doors and Explore stay', (tester) async {
    await launchSignedIn(
      tester,
      account: visitor,
      replies: replies(
        lectures: refusal(503, 'MODULE_OFF'),
        quizzes: refusal(503, 'MODULE_OFF'),
      ),
    );
    expect(find.text('Free lessons'), findsNothing);
    expect(find.text('Before you join'), findsNothing);
    expect(find.byType(StudentSectionError), findsNothing);
    expect(inHero(find.text('I want to join')), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
  });

  for (final (name, language, dark) in [
    ('English', 'en', false),
    ('Hindi', 'hi', false),
    ('English, dark', 'en', true),
  ]) {
    testWidgets('$name at 320 x 568 and three times text: nothing overflows '
        'and every part scrolls into view', (tester) async {
      await launchSignedIn(
        tester,
        account: visitor,
        replies: replies(),
        language: language,
        dark: dark,
        size: const Size(320, 568),
        textScale: 3,
      );
      expect(tester.takeException(), isNull);
      if (dark) {
        expect(
          Theme.of(tester.element(find.byType(HomeTab))).brightness,
          Brightness.dark,
        );
        final block =
            tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: hero,
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration;
        expect(block.color, StudentPalette.dark.shell);
      }
      final barTop = tester.getRect(find.byType(StudentTabBar)).top;
      for (final target in [
        find.byType(StudentFadeButton),
        find.byType(StudentVideoCard),
        find.descendant(of: join, matching: find.byType(InkWell)).last,
      ]) {
        await scrollTo(tester, target);
        expect(tester.takeException(), isNull);
        final rect = tester.getRect(target);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        expect(rect.top, lessThan(barTop));
      }
      if (language == 'hi') {
        // One word for one thing: the heading says "लेक्चर", as Explore's
        // "विज़िट और मुफ़्त लेक्चर" does.
        expect(
          find.descendant(of: lessons, matching: find.text('मुफ़्त लेक्चर')),
          findsOneWidget,
        );
        expect(find.textContaining('लेसन'), findsNothing);
        // The server's own titles stay as sent.
        expect(
          englishOnScreen(
            tester,
            allowed: {
              'RVM',
              'First day on the VMC',
              'AutoCAD basics',
              'AutoCAD',
              'CNC',
              'Which course suits me?',
            },
          ),
          isEmpty,
        );
      }
    });
  }
}
