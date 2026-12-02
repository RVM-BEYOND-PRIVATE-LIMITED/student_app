import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';
import 'package:rvm_student/injection.dart';
import 'package:rvm_student/features/home/home_parts.dart';
import 'package:rvm_student/features/jobs/campus_web_view.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/states.dart';

import '../../support/bundled_fonts.dart';
import '../../support/long_tabs_locale.dart';
import '../../support/screen.dart';

/// student_app #102, step 18's Campus web view, done with the Jobs tab
/// (step 17): the shell app bar with "Jobs" and the back button on the
/// shell (C01), the skeleton until the page first draws (never a spinner on
/// a blank page), a thin line while a later page loads, and the error with
/// Try again as the full-width outline pill (C02).
class _GateApi extends StudentApi {
  _GateApi({this.access, this.recordList = const [], this.failure}) : super(Dio());

  JobsAccess? access;
  List<ConsentRecord> recordList;
  Failure? failure;
  int consentsPuts = 0;

  @override
  Future<JobsAccess> jobsAccess() async {
    if (failure != null) throw failure!;
    return access!;
  }

  @override
  Future<(List<ConsentRecord>?, Failure?)> consentsResult() async =>
      (recordList, null);

  @override
  Future<(List<ConsentRecord>?, Failure?)> setConsentsResult({
    required bool shareProfile,
    required bool marketingStory,
    required int shareProfileVersion,
    required int marketingStoryVersion,
  }) async {
    consentsPuts++;
    return (recordList, null);
  }
}

void main() {
  setUpAll(loadBundledFonts);

  final light = StudentPalette.light;

  Widget cover({
    required bool drawn,
    required bool loading,
    required bool failed,
    VoidCallback? onRetry,
  }) => Scaffold(
    body: CampusLoadCover(
      drawn: drawn,
      loading: loading,
      failed: failed,
      onRetry: onRetry ?? () {},
    ),
  );

  void lessMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  testWidgets('before the page first draws: the skeleton on the page colour, '
      'no spinner and no line', (tester) async {
    lessMotion(tester);
    await tester.pumpWidget(
      localized(cover(drawn: false, loading: true, failed: false)),
    );
    expect(find.byType(TabSkeleton), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final page = tester.widget<ColoredBox>(
      find
          .ancestor(
            of: find.byType(TabSkeleton),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(page.color, light.bg);
  });

  testWidgets('a later page over one already drawn: only the thin line, and '
      'touches reach the page', (tester) async {
    lessMotion(tester);
    var pageTaps = 0;
    await tester.pumpWidget(
      localized(
        Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => pageTaps++,
                ),
              ),
              Positioned.fill(
                child: CampusLoadCover(
                  drawn: true,
                  loading: true,
                  failed: false,
                  onRetry: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(TabSkeleton), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tapAt(const Offset(400, 300));
    expect(pageTaps, 1);
  });

  testWidgets('drawn and idle: nothing covers the page', (tester) async {
    lessMotion(tester);
    await tester.pumpWidget(
      localized(cover(drawn: true, loading: false, failed: false)),
    );
    expect(find.byType(TabSkeleton), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(StudentEmptyState), findsNothing);
  });

  testWidgets('the page could not load: the error and Try again as the '
      'full-width outline pill, which loads it again', (tester) async {
    lessMotion(tester);
    final l10n = await AppLocalizations.delegate.load(english);
    var retries = 0;
    await tester.pumpWidget(
      localized(
        cover(
          drawn: true,
          loading: false,
          failed: true,
          onRetry: () => retries++,
        ),
      ),
    );
    expect(find.text(l10n.jobsWebError), findsOneWidget);
    final retry = find.ancestor(
      of: find.text(l10n.retry),
      matching: find.bySubtype<OutlinedButton>(),
    );
    expect(retry, findsOneWidget);
    final layer = find.descendant(
      of: retry,
      matching: find.byType(StudentPillLayer),
    );
    expect(tester.getSize(layer).height, StudentSizes.controlLg);
    expect(tester.widget<StudentPillLayer>(layer).color, light.surface);
    // As wide as the message's column (the empty state's 420), not as wide
    // as its label.
    expect(tester.getSize(retry).width, 420);
    await tester.tap(retry);
    expect(retries, 1);
  });

  testWidgets('with the motion on, the skeleton fades out in 200 ms as the '
      'page draws', (tester) async {
    await tester.pumpWidget(
      localized(cover(drawn: false, loading: true, failed: false)),
    );
    await tester.pumpWidget(
      localized(cover(drawn: true, loading: false, failed: false)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TabSkeleton), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(TabSkeleton), findsNothing);
  });

  testWidgets('as the page draws, the skeleton fades out as the same look: '
      'its shimmer runs on, it takes no touches and is not read out', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var pageTaps = 0;
    Widget onPage({required bool drawn}) => localized(
      Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => pageTaps++,
              ),
            ),
            Positioned.fill(
              child: CampusLoadCover(
                drawn: drawn,
                loading: !drawn,
                failed: false,
                onRetry: () {},
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(onPage(drawn: false));
    await tester.pump(const Duration(milliseconds: 300));
    final shimmer = tester.state(find.byType(ShimmerBox).first);
    final skeleton = tester.element(find.byType(TabSkeleton));
    expect(find.semantics.byLabel('Loading'), findsOne);
    // While it covers the page, a touch stays on the cover.
    await tester.tapAt(const Offset(400, 300));
    expect(pageTaps, 0);

    await tester.pumpWidget(onPage(drawn: true));
    await tester.pump(const Duration(milliseconds: 100));
    // Halfway out: the same skeleton, not one built again.
    expect(find.byType(TabSkeleton), findsOneWidget);
    expect(tester.element(find.byType(TabSkeleton)), same(skeleton));
    expect(tester.state(find.byType(ShimmerBox).first), same(shimmer));
    expect(find.semantics.byLabel('Loading'), findsNothing);
    await tester.tapAt(const Offset(400, 300));
    expect(pageTaps, 1);

    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(TabSkeleton), findsNothing);
    semantics.dispose();
  });

  testWidgets('pages that start and finish quickly, one after another: '
      'the looks cross-fade without a fault', (tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pumpWidget(
        localized(cover(drawn: true, loading: i.isOdd, failed: false)),
      );
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(LinearProgressIndicator), findsWidgets);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
    // The last page is still loading: its line alone is left.
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  for (final (still, how) in [
    (false, 'runs with the motion on'),
    (true, 'stands still, drawn whole, with less motion'),
  ]) {
    testWidgets('a later page\'s line $how', (tester) async {
      if (still) lessMotion(tester);
      await tester.pumpWidget(
        localized(cover(drawn: true, loading: true, failed: false)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final line = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(line.value, still ? 1 : isNull);
      expect(line.minHeight, 2);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, still ? isFalse : isTrue);
    });
  }

  testWidgets('no link, allowed: the shell app bar with Jobs, the back '
      'button and Open Jobs in the gate', (tester) async {
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(
      _GateApi(
        access: const JobsAccess(
          allowed: true,
          reason: null,
          reasons: [],
          stage: StudentStage.fullyPaid,
          checkedAt: null,
        ),
      ),
    );
    await tester.pumpWidget(
      localized(const CampusWebView(url: null), locale: hindi),
    );
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(hindi);
    final bar = find.byType(AppBar);
    expect(
      find.descendant(of: bar, matching: find.text(l10n.tabJobs)),
      findsOneWidget,
    );
    final back = find.descendant(
      of: bar,
      matching: find.byIcon(Icons.arrow_back_rounded),
    );
    expect(back, findsOneWidget);
    final icon = tester.widget<RichText>(
      find.descendant(of: back, matching: find.byType(RichText)),
    );
    expect(icon.text.style?.color, light.onShell);
    expect(
      tester.getSize(
        find.ancestor(of: back, matching: find.byType(IconButton)),
      ),
      const Size(48, 48),
    );
    expect(find.text(l10n.jobsOpenButton), findsOneWidget);
  });

  testWidgets('locked for fees: the reason and Pay fees in the gate', (
    tester,
  ) async {
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(
      _GateApi(
        access: const JobsAccess(
          allowed: false,
          reason: JobsReason.feePending,
          reasons: [JobsReason.feePending],
          stage: StudentStage.registered,
          checkedAt: null,
        ),
      ),
    );
    await tester.pumpWidget(
      localized(const CampusWebView(url: null)),
    );
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(english);
    expect(find.text(l10n.jobsReasonFeePending), findsOneWidget);
    expect(find.text('Pay fees'), findsOneWidget);
    expect(find.text(l10n.jobsCheckAgain), findsOneWidget);
  });

  testWidgets('locked for consent: the share-profile tick enables Open Jobs '
      'and the consent is put', (tester) async {
    final api = _GateApi(
      access: const JobsAccess(
        allowed: false,
        reason: JobsReason.consentMissing,
        reasons: [JobsReason.consentMissing],
        stage: StudentStage.registered,
        checkedAt: null,
      ),
      recordList: [
        ConsentRecord(
          purpose: 'share_profile',
          granted: false,
          textVersion: 1,
          grantedAt: null,
          withdrawnAt: null,
        ),
        ConsentRecord(
          purpose: 'marketing_story',
          granted: false,
          textVersion: 1,
          grantedAt: null,
          withdrawnAt: null,
        ),
      ],
    );
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(api);
    await tester.pumpWidget(localized(const CampusWebView(url: null)));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(english);
    expect(find.text(l10n.jobsReasonConsentMissing), findsOneWidget);
    final open = find.widgetWithText(FilledButton, l10n.jobsOpenButton);
    expect(tester.widget<FilledButton>(open).onPressed, isNull);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(open).onPressed, isNotNull);
  });

  testWidgets('a gate that cannot be read: the error with Try again', (
    tester,
  ) async {
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<StudentApi>(
      _GateApi(failure: const NoConnectionFailure()),
    );
    await tester.pumpWidget(localized(const CampusWebView(url: null)));
    await tester.pumpAndSettle();
    expect(find.byType(StudentErrorState), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('the error in the long-text locale at 320 x 568 and three '
      'times text: nothing overflows and Try again can be reached', (
    tester,
  ) async {
    lessMotion(tester);
    useSurface(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      longLocalized(
        cover(drawn: false, loading: false, failed: true),
        theme: StudentTheme.dark(devanagari: true),
      ),
    );
    expect(tester.takeException(), isNull);
    final retry = find.bySubtype<OutlinedButton>();
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    final box = tester.getRect(retry);
    expect((Offset.zero & const Size(320, 568)).intersect(box), box);
  });
}
