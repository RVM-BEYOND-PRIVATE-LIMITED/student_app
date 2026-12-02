import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/features/home/home_tab.dart';
import 'package:rvm_student/features/home/student_tab_bar.dart';
import 'package:rvm_student/features/modules/core_modules_screens.dart';
import 'package:rvm_student/features/modules/pack_screens.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/screen.dart';
import 'home_harness.dart';

/// student_app #102, step 15: Home for a linked student, the hand-drawn
/// rvm-ds@1 Home. The summary block holds the greeting from the admission,
/// today's class with Full timetable (N07) and two numbers (N08) as the
/// server sends them; the body holds the server's cards (C12-C16) and the
/// shortcuts kept from today's Home. N09 is not built.
void main() {
  setUpAll(loadBundledFonts);

  const admissionPath = '/v1/me/admission';
  const todayPath = '/v1/me/today';

  Map<String, Reply> replies({
    Reply? admission,
    Reply? attendance,
    Reply? today,
    Reply? prompts,
    Reply? requests,
  }) => {
    admissionPath:
        admission ??
        const Reply.ok({
          'admission_number': 'A-1',
          'name': 'Asha Verma',
          'courses': ['AutoCAD'],
          'branch': {'id': 1, 'name': 'Faridabad'},
          'paid_figures': 'current',
          'total_fees_paise': 3000000,
          'total_paid_paise': 1000000,
          'remaining_due_paise': 2000000,
          'plan': <Object>[],
        }),
    StudentApi.attendancePath:
        attendance ??
        const Reply.ok({
          'from': '2026-10-01',
          'to': '2026-11-24',
          'overall': {'present': 18, 'marked': 20, 'percent': 90},
          'batches': <Object>[],
          'sessions': <Object>[],
        }),
    todayPath:
        today ??
        const Reply.ok({
          'date': '2026-11-24',
          'classes': [
            {
              'date': '2026-11-24',
              'batch_id': 'b1',
              'start_time': '11:00',
              'end_time': '13:00',
              'faculty_name': 'Ravi',
              'courses': ['AutoCAD'],
            },
          ],
          'fee_hold': {'on_hold': false, 'since': null},
        }),
    StudentApi.placementPromptsPath:
        prompts ??
        const Reply.ok({
          'prompts': [
            {
              'id': 'p1',
              'company_name': 'Tata',
              'job_title': 'CNC operator',
              'status': 'open',
            },
          ],
        }),
    StudentApi.consentRequestsPath:
        requests ??
        const Reply.ok({
          'requests': [
            {
              'id': 'c1',
              'company_name': 'Tata',
              'job_title': 'CNC operator',
              'question': 'Tata wants to see your profile. Share it?',
              'text_version': 1,
              'status': 'pending',
            },
          ],
        }),
  };

  final hero = find.byKey(HomeTab.heroKey);
  Finder inHero(Finder finder) => find.descendant(of: hero, matching: finder);
  final light = StudentPalette.light;

  testWidgets('the summary block: the greeting, the admission, the fee '
      'pill, today\'s class, Full timetable and the two numbers', (
    tester,
  ) async {
    await launchSignedIn(tester, account: accountJson(), replies: replies());
    expect(tester.takeException(), isNull);

    // Home draws its own block, right under the app bar.
    expect(
      tester.getRect(hero).top,
      tester.getRect(find.byType(AppBar)).bottom,
    );
    final block =
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(of: hero, matching: find.byType(DecoratedBox))
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(block.color, light.shell);
    expect(
      block.borderRadius,
      const BorderRadius.vertical(bottom: Radius.circular(StudentRadii.hero)),
    );
    expect(tester.getRect(hero).top, StudentSizes.appBar);

    for (final text in [
      'Namaste',
      'Asha Verma',
      'AutoCAD · Faridabad',
      'TODAY',
      'AutoCAD',
      '11:00 – 13:00',
      'with Ravi',
      'Full timetable',
      '90%',
      'Attendance',
      'Test score',
      'Day streak',
    ]) {
      expect(inHero(find.text(text)), findsOneWidget, reason: text);
    }
    expect(
      tester.widget<Text>(inHero(find.text('Asha Verma'))).style?.color,
      light.onShell,
    );
    // The order drawn: greeting, today's class, the numbers.
    double top(String text) => tester.getRect(inHero(find.text(text))).top;
    expect(top('Namaste'), lessThan(top('Asha Verma')));
    expect(top('Asha Verma'), lessThan(top('TODAY')));
    expect(top('Full timetable'), lessThan(top('90%')));
    // The three labels line up.
    expect(top('Attendance'), top('Test score'));
    expect(top('Test score'), top('Day streak'));

    // The fee pill: a balance is danger on its tint.
    final pill = find.widgetWithText(StudentPill, 'Fee balance');
    expect(inHero(pill), findsOneWidget);

    // N07 is the outline pill on the shell, 44 high.
    final timetable = find.ancestor(
      of: find.text('Full timetable'),
      matching: find.bySubtype<OutlinedButton>(),
    );
    final layer = tester.widget<StudentPillLayer>(
      find.descendant(of: timetable, matching: find.byType(StudentPillLayer)),
    );
    expect(layer.color, light.shellSurface);
    expect(
      tester
          .getSize(
            find.descendant(
              of: timetable,
              matching: find.byType(StudentPillLayer),
            ),
          )
          .height,
      StudentSizes.controlMd,
    );

    // N08 has no "Videos left": the server sends no total.
    expect(inHero(find.textContaining('Videos')), findsNothing);
    // N09 is not built.
    expect(find.text('Continue watching'), findsNothing);
  });

  testWidgets('the body: the proof card wears the one fade, the consent '
      'card has Yes and No, then today\'s shortcuts', (tester) async {
    await launchSignedIn(tester, account: accountJson(), replies: replies());

    expect(find.byType(StudentFadeButton), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(StudentFadeButton),
        matching: find.text('Upload proof'),
      ),
      findsOneWidget,
    );
    // The spec's one copy change: the long text is the heading now.
    expect(find.text('Upload your proof'), findsNothing);
    final yes = find.ancestor(
      of: find.text('Yes'),
      matching: find.byType(FilledButton),
    );
    expect(
      tester
          .widget<StudentPillLayer>(
            find.descendant(of: yes, matching: find.byType(StudentPillLayer)),
          )
          .color,
      light.secondary,
    );
    expect(
      find.ancestor(of: find.text('No'), matching: find.byType(OutlinedButton)),
      findsOneWidget,
    );
    double top(Finder finder) => tester
        .getRect(find.descendant(of: find.byType(HomeTab), matching: finder))
        .top;
    expect(
      top(find.text('You were selected')),
      greaterThan(tester.getRect(hero).bottom),
    );
    expect(
      top(find.text('You were selected')),
      lessThan(top(find.text('A company is asking'))),
    );
    await tester.scrollUntilVisible(
      find.text('Bada Bhai se miliye'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Bada Bhai se miliye'), findsOneWidget);
    expect(find.text('Timetable'), findsOneWidget);
  });

  testWidgets('loading: shell-grey bars in the block and a skeleton in the '
      'body, never a spinner', (tester) async {
    final hold = Completer<void>();
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(
        admission: Reply(200, const {'name': 'x'}, hold: hold),
        attendance: Reply(200, const <String, Object>{}, hold: hold),
        today: Reply(200, const <String, Object>{}, hold: hold),
      ),
    );
    expect(find.text('Namaste'), findsOneWidget);
    final bars = tester.widgetList<ShimmerBox>(inHero(find.byType(ShimmerBox)));
    expect(bars, isNotEmpty);
    expect(bars.every((bar) => bar.onShell), isTrue);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('90%'), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a refused admission and attendance: the stage line and three '
      'dashes, read out by their labels; the rest stays', (tester) async {
    final semantics = tester.ensureSemantics();
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(
        admission: refusal(404, 'NOT_FOUND'),
        attendance: refusal(403, 'STAGE_REQUIRED'),
      ),
    );
    expect(inHero(find.text('Registered student')), findsOneWidget);
    expect(inHero(find.text('—')), findsNWidgets(3));
    expect(find.semantics.byLabel('Attendance'), findsOne);
    expect(find.semantics.byLabel('Test score'), findsOne);
    expect(find.semantics.byLabel('Day streak'), findsOne);
    expect(inHero(find.text('TODAY')), findsOneWidget);
    expect(find.text('You were selected'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the cards cannot be read: the error with Try again, which '
      'reads the summary again', (tester) async {
    final answers = replies(
      admission: refusal(503, 'SERVER_ERROR'),
      prompts: refusal(500, 'SERVER_ERROR', requestId: 'req-cards'),
      requests: const Reply.ok({'requests': <Object>[]}),
    );
    final adapter = await launchSignedIn(
      tester,
      account: accountJson(),
      replies: answers,
    );
    expect(find.byType(StudentSectionError), findsOneWidget);
    expect(find.text('req-cards'), findsOneWidget);
    expect(inHero(find.text('Registered student')), findsOneWidget);
    final admissionCalls = callsTo(adapter, admissionPath);

    final fresh = replies();
    answers
      ..[StudentApi.placementPromptsPath] =
          fresh[StudentApi.placementPromptsPath]!
      ..[admissionPath] = fresh[admissionPath]!;
    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(StudentSectionError), findsNothing);
    expect(find.text('You were selected'), findsOneWidget);
    expect(callsTo(adapter, admissionPath), admissionCalls + 1);
    expect(inHero(find.text('Asha Verma')), findsOneWidget);
  });

  testWidgets('fees on hold: classes are paused, Pay fees as the light pill', (
    tester,
  ) async {
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(
        today: const Reply.ok({
          'date': '2026-11-24',
          'classes': <Object>[],
          'fee_hold': {'on_hold': true, 'since': '2026-11-01'},
        }),
      ),
    );
    expect(inHero(find.text('Classes are paused')), findsOneWidget);
    final pay = find.ancestor(
      of: find.text('Pay fees'),
      matching: find.byType(FilledButton),
    );
    expect(
      tester
          .widget<StudentPillLayer>(
            find.descendant(of: pay, matching: find.byType(StudentPillLayer)),
          )
          .color,
      light.onShell,
    );
    expect(find.text('Full timetable'), findsNothing);
    await tester.tap(find.text('Pay fees'));
    await tester.pumpAndSettle();
    expect(find.byType(FeesScreen), findsOneWidget);
  });

  testWidgets('no classes today: the line and Full timetable, which opens '
      'the timetable', (tester) async {
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(
        today: const Reply.ok({
          'date': '2026-11-24',
          'classes': <Object>[],
          'fee_hold': {'on_hold': false, 'since': null},
        }),
      ),
    );
    expect(inHero(find.text('No classes today.')), findsOneWidget);
    await tester.tap(find.text('Full timetable'));
    await tester.pumpAndSettle();
    expect(find.byType(TimetableScreen), findsOneWidget);
  });

  testWidgets('each number opens its screen', (tester) async {
    await launchSignedIn(tester, account: accountJson(), replies: replies());
    await tester.tap(find.text('90%'));
    await tester.pumpAndSettle();
    expect(find.byType(AttendanceScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test score'));
    await tester.pumpAndSettle();
    expect(find.byType(TestMarksScreen), findsOneWidget);
  });

  testWidgets('a paid fee is the yellow pill; a pending link says so', (
    tester,
  ) async {
    await launchSignedIn(
      tester,
      account: accountJson(
        stage: 'fully_paid',
        feeFullyPaid: true,
        linkState: 'requested',
      ),
      replies: replies(),
    );
    final pill = tester.widget<StudentPill>(
      find.widgetWithText(StudentPill, 'Fully paid'),
    );
    expect(pill.background, light.yellow);
    expect(pill.color, light.onYellow);
    expect(
      inHero(find.text('Your centre has your request to link this admission.')),
      findsOneWidget,
    );
  });

  for (final (name, language, dark) in [
    ('English', 'en', false),
    ('Hindi', 'hi', false),
    ('English, dark', 'en', true),
    ('Hindi, dark', 'hi', true),
  ]) {
    testWidgets('$name at 320 x 568 and three times text: nothing overflows '
        'and every part scrolls into view', (tester) async {
      await launchSignedIn(
        tester,
        account: accountJson(),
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
        expect(
          (tester
                      .widget<DecoratedBox>(
                        find
                            .descendant(
                              of: hero,
                              matching: find.byType(DecoratedBox),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration)
              .color,
          StudentPalette.dark.shell,
        );
      }
      final scroller = find
          .descendant(
            of: find.byType(HomeTab),
            matching: find.byType(Scrollable),
          )
          .first;
      final barTop = tester.getRect(find.byType(StudentTabBar)).top;
      for (final target in [
        find.text('90%'),
        find.byType(StudentFadeButton),
        find.byType(OutlinedButton).last,
      ]) {
        await tester.scrollUntilVisible(target, 120, scrollable: scroller);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final rect = tester.getRect(target);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        expect(rect.top, lessThan(barTop));
      }
      if (language == 'hi') {
        // C13's button, the draft Hindi for "Upload proof" (Q-S10).
        expect(
          find.descendant(
            of: find.byType(StudentFadeButton),
            matching: find.text('प्रमाण अपलोड करें'),
          ),
          findsOneWidget,
        );
        expect(
          englishOnScreen(
            tester,
            // The server's own words: names, the course, the company's
            // question.
            allowed: {
              'RVM',
              'AutoCAD',
              'Faridabad',
              'Ravi',
              'Asha',
              'Verma',
              'Tata',
              'CNC operator',
              'wants to see your profile. Share it?',
            },
          ),
          isEmpty,
        );
      }
    });
  }

  for (final (name, language) in [('English', 'en'), ('Hindi', 'hi')]) {
    testWidgets('$name at 320 x 568 and three times text, fees on hold: the '
        'paused card fits and Pay fees scrolls into view', (tester) async {
      await launchSignedIn(
        tester,
        account: accountJson(),
        replies: replies(
          today: const Reply.ok({
            'date': '2026-11-24',
            'classes': <Object>[],
            'fee_hold': {'on_hold': true, 'since': '2026-11-01'},
          }),
        ),
        language: language,
        size: const Size(320, 568),
        textScale: 3,
      );
      expect(tester.takeException(), isNull);
      final hindi = language == 'hi';
      final paused = find.text(
        hindi ? 'क्लास रुकी हुई हैं' : 'Classes are paused',
      );
      final pay = find.ancestor(
        of: find.text(hindi ? 'फ़ीस जमा करें' : 'Pay fees'),
        matching: find.byType(FilledButton),
      );
      final scroller = find
          .descendant(
            of: find.byType(HomeTab),
            matching: find.byType(Scrollable),
          )
          .first;
      final barTop = tester.getRect(find.byType(StudentTabBar)).top;
      for (final target in [paused, pay]) {
        await tester.scrollUntilVisible(target, 120, scrollable: scroller);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final rect = tester.getRect(target);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        expect(rect.top, lessThan(barTop));
      }
      // Inside the block, the light pill, at least 48 high.
      expect(inHero(pay), findsOneWidget);
      expect(tester.getSize(pay).height, greaterThanOrEqualTo(48));
      if (hindi) {
        expect(
          englishOnScreen(
            tester,
            allowed: {
              'RVM',
              'AutoCAD',
              'Faridabad',
              'Asha',
              'Verma',
              'Tata',
              'CNC operator',
              'wants to see your profile. Share it?',
            },
          ),
          isEmpty,
        );
      }
      await tester.tap(pay);
      await tester.pumpAndSettle();
      expect(find.byType(FeesScreen), findsOneWidget);
    });
  }

  testWidgets('a tablet: the block runs edge to edge, its content keeps to '
      '640', (tester) async {
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(),
      size: const Size(1024, 1366),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getRect(hero).width, 1024);
    final card = tester.getRect(
      find
          .ancestor(of: find.text('TODAY'), matching: find.byType(Container))
          .first,
    );
    expect(card.width, 640);
  });

  testWidgets('today\'s class: batch, mode, "in N min" and Join on Meet when '
      'the server allows it', (tester) async {
    final launched = recordLaunches(tester);
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(
        today: const Reply.ok({
          'date': '2026-12-01',
          'classes': [
            {
              'date': '2026-12-01',
              'batch_id': 'b1',
              'start_time': '10:00',
              'end_time': '12:00',
              'faculty_name': 'Ravi',
              'courses': ['AutoCAD'],
              'batch_name': 'CAD Mon-Wed-Fri',
              'mode': 'hybrid',
              'can_join': true,
              'join_reason': null,
              'join_link': 'https://meet.example.org/abc-defg-hij',
              'starts_in_min': 15,
            },
          ],
          'fee_hold': {'on_hold': false, 'since': null},
        }),
      ),
    );

    expect(inHero(find.text('CAD Mon-Wed-Fri · Hybrid')), findsOneWidget);
    expect(inHero(find.text('in 15 min')), findsOneWidget);
    final join = find.text('Join on Meet');
    expect(inHero(join), findsOneWidget);
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(launched, ['https://meet.example.org/abc-defg-hij']);
  });

  testWidgets('today\'s class: the server\'s join reason when it cannot be '
      'joined', (tester) async {
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(
        today: const Reply.ok({
          'date': '2026-12-01',
          'classes': [
            {
              'date': '2026-12-01',
              'batch_id': 'b1',
              'start_time': '10:00',
              'end_time': '12:00',
              'courses': ['AutoCAD'],
              'mode': 'online',
              'can_join': false,
              'join_reason': 'fee_hold',
              'join_link': null,
              'starts_in_min': 0,
            },
          ],
          'fee_hold': {'on_hold': false, 'since': null},
        }),
      ),
    );
    expect(inHero(find.text('Join on Meet')), findsNothing);
    expect(
      inHero(find.text('Join opens when the fee is paid.')),
      findsOneWidget,
    );
    expect(inHero(find.text('Started')), findsOneWidget);
  });
}
