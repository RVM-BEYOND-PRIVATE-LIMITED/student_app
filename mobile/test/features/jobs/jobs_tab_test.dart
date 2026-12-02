import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:go_router/go_router.dart';
import 'package:rvm_student/features/home/home_parts.dart';
import 'package:rvm_student/features/home/home_shell.dart';
import 'package:rvm_student/features/jobs/jobs_tab.dart';
import 'package:rvm_student/router/app_router.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';

import '../../support/bundled_fonts.dart';
import '../../support/app_harness.dart';
import '../../support/long_tabs_locale.dart';
import '../../support/screen.dart';
import '../home/home_harness.dart';

/// student_app #102, step 17: the Jobs tab as the rvm-ds@1 shell draws it.
/// Open: its name and paragraph, Open Jobs as the one fade (C03, 58 high),
/// where it opens and what the student can do there. Closed: why, what to
/// do next and Check again as the outline pill (C02). Loading: the
/// skeleton. A gate that cannot be read: the error with Try again as the
/// dark pill (C01).
void main() {
  setUpAll(loadBundledFonts);

  const configPath = StudentApi.configPath;
  const accessPath = StudentApi.jobsAccessPath;
  const handoffPath = StudentApi.campusHandoffPath;

  Map<String, Object?> config({
    String? subtitle,
    List<Object> logos = const [],
  }) => {
    'min_supported_version': '0.1.0',
    'latest_version': '0.1.0',
    'store_url': null,
    'maintenance': {'active': false, 'message': null},
    'jobs_header': {
      'title': 'Jobs on BadaBhai Campus',
      'subtitle': subtitle,
      'logos': logos,
    },
  };

  // The contract's two logos (Config.jobs_header.logos).
  const twoLogos = <Object>[
    {'key': 'rvm', 'url': 'https://cdn.example.org/logos/rvm.png'},
    {'key': 'campus', 'url': 'https://cdn.example.org/logos/campus.png'},
  ];

  const open = Reply.ok({
    'allowed': true,
    'reason': null,
    'reasons': <Object>[],
    'stage': 'fully_paid',
    'checked_at': '2026-11-25T10:00:00Z',
  });
  const closed = Reply.ok({
    'allowed': false,
    'reason': 'fee_pending',
    'reasons': ['fee_pending', 'consent_missing'],
    'stage': 'registered',
    'checked_at': '2026-11-25T10:00:00Z',
  });

  Map<String, Reply> replies({
    Reply access = open,
    String? subtitle,
    List<Object> logos = const [],
  }) => {
    configPath: Reply.ok(config(subtitle: subtitle, logos: logos)),
    accessPath: access,
  };

  Finder inJobs(Finder finder) =>
      find.descendant(of: find.byType(JobsTab), matching: finder);

  // Pack 03 has no Jobs tab: the one jobs door is "Bada Bhai se miliye" on
  // Home and More, which opens the gate as its own screen.
  Future<void> openJobs(WidgetTester tester, {String? label}) async {
    final context = tester.element(find.byType(HomeShell));
    unawaited(GoRouter.of(context).push(Routes.jobs));
    await tester.pumpAndSettle();
  }

  final light = StudentPalette.light;

  testWidgets('open: the name, the paragraph, Open Jobs as the one fade, '
      'where it opens and what you can do, in the design\'s order', (
    tester,
  ) async {
    await launchSignedIn(
      tester,
      account: accountJson(stage: 'fully_paid', feeFullyPaid: true),
      replies: replies(),
    );
    await openJobs(tester);
    final l10n = await l10nFor(english);
    double top(Finder finder) => tester.getRect(finder).top;

    final title = inJobs(find.text('Jobs'));
    final intro = inJobs(find.text(l10n.jobsOpenBody));
    final button = inJobs(find.byType(StudentFadeButton));
    final note = inJobs(
      find.text(
        'Opens inside the app. You stay signed in and do not need another '
        'password.',
      ),
    );
    final strip = inJobs(find.text('Jobs on BadaBhai Campus'));
    final heading = inJobs(find.text('What you can do'));
    final first = inJobs(find.text('Search and apply to verified jobs'));
    final order = [title, intro, button, note, strip, heading, first];
    for (final finder in order) {
      expect(finder, findsOneWidget);
    }
    for (var i = 1; i < order.length; i++) {
      expect(top(order[i]), greaterThan(top(order[i - 1])), reason: '$i');
    }

    // The display line, read as a heading.
    final style = tester.widget<Text>(title).style!;
    expect(style.fontSize, 40);
    expect(style.color, light.fg1);
    expect(
      tester.getSemantics(title),
      matchesSemantics(label: 'Jobs', isHeader: true),
    );
    // The one fade on the tab, the main action at its largest (58).
    expect(button, findsOneWidget);
    expect(tester.getSize(button).height, StudentSizes.controlXl);
    expect(
      find.descendant(of: button, matching: find.text(l10n.jobsOpenButton)),
      findsOneWidget,
    );
    // Rows of the design's list card: an icon box each, every detail whole.
    expect(inJobs(find.byType(StudentModuleTile)), findsNWidgets(3));
    // Today's dark band and its pills are gone from the tab.
    expect(inJobs(find.text('PLACEMENT')), findsNothing);
    expect(inJobs(find.text('Full access')), findsNothing);
  });

  testWidgets('open: the server\'s own paragraph, when it sets one', (
    tester,
  ) async {
    await launchSignedIn(
      tester,
      account: accountJson(stage: 'fully_paid', feeFullyPaid: true),
      replies: replies(subtitle: 'Jobs for RVM students'),
    );
    await openJobs(tester);
    expect(inJobs(find.text('Jobs for RVM students')), findsOneWidget);
  });

  testWidgets('open: Open Jobs keeps the fade while it asks, and a refusal '
      'shows its reason in crimson', (tester) async {
    final hold = Completer<void>();
    final adapter = await launchSignedIn(
      tester,
      account: accountJson(stage: 'fully_paid', feeFullyPaid: true),
      replies: {
        ...replies(),
        handoffPath: Reply(503, {
          'code': 'MODULE_OFF',
          'message': 'off',
          'details': null,
          'request_id': 'req-h',
        }, hold: hold),
      },
    );
    await openJobs(tester);
    final l10n = await l10nFor(english);
    final fade = inJobs(find.byType(StudentFadeButton));

    await tester.tap(fade);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(callsTo(adapter, handoffPath), 1);
    expect(tester.widget<StudentFadeButton>(fade).busy, isTrue);
    expect(
      find.descendant(
        of: fade,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    // A second tap while it runs asks nothing more.
    await tester.tap(fade, warnIfMissed: false);
    await tester.pump();
    expect(callsTo(adapter, handoffPath), 1);

    hold.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<StudentFadeButton>(fade).busy, isFalse);
    final line = find.descendant(
      of: find.byType(JobsTab),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.style?.color == light.danger &&
            (widget.data ?? '').isNotEmpty,
      ),
    );
    expect(line, findsOneWidget);
    // It sits between the paragraph and Open Jobs.
    expect(
      tester.getRect(line).top,
      greaterThan(tester.getRect(inJobs(find.text(l10n.jobsOpenBody))).top),
    );
    expect(tester.getRect(line).bottom, lessThan(tester.getRect(fade).top));
  });

  testWidgets('closed: why, the other reason, what to do next and Check '
      'again as the outline pill at 44, which asks again; no fade', (
    tester,
  ) async {
    final adapter = await launchSignedIn(
      tester,
      account: accountJson(),
      replies: replies(access: closed),
    );
    await openJobs(tester);
    final l10n = await l10nFor(english);
    double top(Finder finder) => tester.getRect(finder).top;

    final order = [
      inJobs(find.text('Jobs')),
      inJobs(find.text('One check stands between you and the jobs feed.')),
      inJobs(find.text(l10n.jobsClosedTitle)),
      inJobs(find.text(l10n.jobsReasonFeePending)),
      inJobs(find.text(l10n.jobsReasonConsentMissing)),
      inJobs(find.text(l10n.jobsClosedNext)),
      inJobs(find.text(l10n.jobsNextFeePending)),
      inJobs(find.text(l10n.jobsCheckAgain)),
    ];
    for (final finder in order) {
      expect(finder, findsOneWidget);
    }
    for (var i = 1; i < order.length; i++) {
      expect(top(order[i]), greaterThan(top(order[i - 1])), reason: '$i');
    }
    expect(inJobs(find.byType(StudentFadeButton)), findsNothing);
    expect(inJobs(find.text(l10n.jobsOpenButton)), findsNothing);

    final check = find.ancestor(
      of: inJobs(find.text(l10n.jobsCheckAgain)),
      matching: find.bySubtype<OutlinedButton>(),
    );
    expect(check, findsOneWidget);
    final checkPill = find.descendant(
      of: check,
      matching: find.byType(StudentPillLayer),
    );
    expect(tester.getSize(checkPill).height, StudentSizes.controlMd);
    expect(tester.widget<StudentPillLayer>(checkPill).color, light.surface);
    expect(tester.getSize(check).height, greaterThanOrEqualTo(48));
    final asked = callsTo(adapter, accessPath);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(callsTo(adapter, accessPath), asked + 1);
    expect(inJobs(find.text(l10n.jobsClosedTitle)), findsOneWidget);
  });

  testWidgets('loading: the skeleton, read as Loading, never a spinner', (
    tester,
  ) async {
    final hold = Completer<void>();
    await launchSignedIn(
      tester,
      account: accountJson(),
      replies: {
        configPath: Reply.ok(config()),
        accessPath: Reply(200, closed.body, hold: hold),
      },
    );
    await openJobs(tester);

    expect(inJobs(find.byType(TabSkeleton)), findsOneWidget);
    expect(inJobs(find.byType(CircularProgressIndicator)), findsNothing);
    expect(
      find.descendant(
        of: find.byType(JobsTab),
        matching: find.bySemanticsLabel('Loading'),
      ),
      findsOneWidget,
    );
    // A block, a line at 70 %, a block and a line at 45 %, every line from
    // the blocks' start edge (the design's lines are not centred).
    final grey = inJobs(find.byType(ShimmerBox));
    expect(grey, findsNWidgets(4));
    final block = tester.getRect(grey.at(0));
    expect(block.width, 390 - 2 * HomeLayout.side);
    for (final (i, share) in [(1, 0.7), (2, 1.0), (3, 0.45)]) {
      final box = tester.getRect(grey.at(i));
      expect(box.left, block.left, reason: 'line $i');
      expect(box.width, closeTo(block.width * share, 0.5), reason: 'line $i');
    }
    hold.complete();
    await tester.pumpAndSettle();
    expect(inJobs(find.byType(TabSkeleton)), findsNothing);
  });

  testWidgets('the gate cannot be read: the shell\'s error with the '
      'reference and Try again as the dark pill, which asks again', (
    tester,
  ) async {
    final adapter = await launchSignedIn(
      tester,
      account: accountJson(),
      replies: {
        configPath: Reply.ok(config()),
        accessPath: refusal(503, 'UNAVAILABLE', requestId: 'req-jobs-1'),
      },
    );
    await openJobs(tester);
    final l10n = await l10nFor(english);

    final error = inJobs(find.byType(StudentErrorState));
    expect(error, findsOneWidget);
    expect(inJobs(find.text('req-jobs-1')), findsOneWidget);
    final retry = find.ancestor(
      of: inJobs(find.text(l10n.retry)),
      matching: find.bySubtype<FilledButton>(),
    );
    expect(retry, findsOneWidget);
    final retryPill = find.descendant(
      of: retry,
      matching: find.byType(StudentPillLayer),
    );
    expect(tester.getSize(retryPill).height, StudentSizes.controlMd);
    expect(tester.widget<StudentPillLayer>(retryPill).color, light.secondary);
    expect(tester.getSize(retry).height, greaterThanOrEqualTo(48));
    // The title is the shell's h2.
    expect(
      tester
          .widget<Text>(inJobs(find.text(l10n.errorServerTitle)))
          .style
          ?.fontSize,
      22,
    );

    final asked = callsTo(adapter, accessPath);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(callsTo(adapter, accessPath), asked + 1);
  });

  testWidgets('the strip with the server\'s two logos: "Powered by '
      'BadaBhai" beside them on a phone, under them at three times text on '
      'a 320 phone, nothing overflowing', (tester) async {
    await launchSignedIn(
      tester,
      account: accountJson(stage: 'fully_paid', feeFullyPaid: true),
      replies: replies(logos: twoLogos),
    );
    await openJobs(tester);
    expect(tester.takeException(), isNull);
    final logos = inJobs(find.byType(Image));
    final powered = inJobs(find.text('Powered by BadaBhai'));
    final title = inJobs(find.text('Jobs on BadaBhai Campus'));
    expect(logos, findsNWidgets(2));
    expect(powered, findsOneWidget);
    expect(title, findsOneWidget);
    // Side by side, then the words beside them, as one line of the strip.
    final first = tester.getRect(logos.at(0));
    final second = tester.getRect(logos.at(1));
    expect(second.left, greaterThan(first.right));
    expect(second.top, first.top);
    expect(tester.getRect(title).left, greaterThan(second.right));
    expect(tester.getRect(powered).top, greaterThan(tester.getRect(title).top));
  });

  for (final (name, language) in [('English', 'en'), ('Hindi', 'hi')]) {
    testWidgets('$name, the two logos at 320 x 568 and three times text: '
        'the words go under the logos, whole, and nothing overflows', (
      tester,
    ) async {
      await launchSignedIn(
        tester,
        account: accountJson(
          stage: 'fully_paid',
          feeFullyPaid: true,
          language: language,
        ),
        replies: replies(logos: twoLogos),
        language: language,
        size: const Size(320, 568),
        textScale: 3,
      );
      final l10n = await l10nFor(Locale(language));
      await openJobs(tester, label: l10n.tabJobs);
      final powered = inJobs(
        find.text(language == 'en' ? 'Powered by BadaBhai' : 'BadaBhai द्वारा'),
      );
      await tester.ensureVisible(powered);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final logos = inJobs(find.byType(Image));
      expect(logos, findsNWidgets(2));
      final title = inJobs(find.text('Jobs on BadaBhai Campus'));
      final logoBottom = tester.getRect(logos.at(0)).bottom;
      expect(tester.getRect(title).top, greaterThan(logoBottom));
      expect(
        tester.getRect(powered).top,
        greaterThan(tester.getRect(title).top),
      );
      // The strip's card keeps to the working area.
      final card = tester.getRect(
        find.ancestor(of: title, matching: find.byType(StudentCard)),
      );
      expect(card.left, HomeLayout.side);
      expect(card.right, 320 - HomeLayout.side);
      for (final text in [title, powered]) {
        expect(tester.getRect(text).right, lessThanOrEqualTo(card.right));
      }
      expect(wordsSplitOnScreen(tester, within: find.byType(JobsTab)), isEmpty);
    });
  }

  for (final (name, language) in [('English', 'en'), ('Hindi', 'hi')]) {
    for (final (state, access) in [('open', open), ('closed', closed)]) {
      testWidgets('$name, $state, three times text on a 320 phone: no word '
          'is split across lines', (tester) async {
        // Tall, so every part of the tab is built at once.
        await launchSignedIn(
          tester,
          account: accountJson(language: language),
          replies: replies(access: access),
          language: language,
          size: const Size(320, 2600),
          textScale: 3,
        );
        final l10n = await l10nFor(Locale(language));
        await openJobs(tester, label: l10n.tabJobs);
        expect(tester.takeException(), isNull);
        expect(
          wordsSplitOnScreen(tester, within: find.byType(JobsTab)),
          isEmpty,
        );
      });
    }
  }

  for (final (name, language, dark) in [
    ('English', 'en', false),
    ('Hindi', 'hi', false),
    ('Hindi, dark', 'hi', true),
  ]) {
    for (final (state, access) in [
      ('open', open),
      ('closed', closed),
      ('error', refusal(503, 'UNAVAILABLE')),
    ]) {
      testWidgets('$name, $state, at 320 x 568 and three times text: nothing '
          'overflows and every button can be reached and tapped', (
        tester,
      ) async {
        await launchSignedIn(
          tester,
          account: accountJson(language: language),
          replies: replies(access: access),
          language: language,
          dark: dark,
          size: const Size(320, 568),
          textScale: 3,
        );
        final l10n = await l10nFor(Locale(language));
        await openJobs(tester, label: l10n.tabJobs);
        expect(tester.takeException(), isNull);

        final buttons = inJobs(find.bySubtype<ButtonStyleButton>());
        expect(buttons, findsWidgets);
        final screen = Offset.zero & const Size(320, 568);
        for (final element in buttons.evaluate().toList()) {
          final button = find.byWidget(element.widget);
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          final box = tester.getRect(button);
          expect(box.height, greaterThanOrEqualTo(48));
          expect(screen.intersect(box), box, reason: '$box on screen');
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  // The long-text locale lives under test/ only, so the tab is shown alone.
  for (final dark in [false, true]) {
    for (final (state, access) in [
      ('open', _access(allowed: true)),
      ('closed', _access(allowed: false)),
    ]) {
      testWidgets('the long-text locale${dark ? ', dark' : ''}, $state, 320 '
          'x 568 and three times text: nothing overflows', (tester) async {
        await getIt.reset();
        addTearDown(getIt.reset);
        getIt.registerSingleton<StudentApi>(_FakeJobsApi(access));
        useSurface(tester, const Size(320, 568));
        tester.platformDispatcher.textScaleFactorTestValue = 3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(
          longLocalized(
            const Scaffold(body: JobsTab()),
            theme: dark ? StudentTheme.dark(devanagari: true) : null,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final long = LongTabsLocalizations();
        expect(find.text(long.tabJobs), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text(allowedLabel(access, long)),
          200,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}

String allowedLabel(JobsAccess access, AppLocalizations l10n) =>
    access.allowed ? l10n.jobsOpenButton : l10n.jobsCheckAgain;

JobsAccess _access({required bool allowed}) => JobsAccess(
  allowed: allowed,
  reason: allowed ? null : JobsReason.feePending,
  reasons: allowed
      ? const []
      : const [JobsReason.feePending, JobsReason.consentMissing],
  stage: StudentStage.registered,
  checkedAt: null,
);

class _FakeJobsApi extends StudentApi {
  _FakeJobsApi(this.access) : super(Dio());

  final JobsAccess access;

  @override
  Future<StudentConfig> config() async => const StudentConfig(
    minSupportedVersion: '0.1.0',
    latestVersion: '0.1.0',
    storeUrl: null,
    maintenanceActive: false,
    maintenanceMessage: null,
    jobsHeader: JobsHeader(
      title: 'Jobs on BadaBhai Campus',
      subtitle: null,
      logos: [],
    ),
  );

  @override
  Future<JobsAccess> jobsAccess() async => access;
}
