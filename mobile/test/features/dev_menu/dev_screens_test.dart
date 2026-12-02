import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rvm_student/core/crash/crash_log.dart';
import 'package:rvm_student/core/security/secure_screen.dart';
import 'package:rvm_student/core/security/secure_window.dart';
import 'package:rvm_student/features/connectivity/offline_banner.dart';
import 'package:rvm_student/features/dev_menu/capture_guard_screen.dart';
import 'package:rvm_student/features/dev_menu/crash_log_screen.dart';
import 'package:rvm_student/features/dev_menu/dev_menu_screen.dart';
import 'package:rvm_student/features/dev_menu/states_gallery_screen.dart';
import 'package:rvm_student/features/language/language_store.dart';
import 'package:rvm_student/features/theme/theme_store.dart';
import 'package:rvm_student/router/app_router.dart';
import 'package:rvm_student/theme/student_tokens.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../../support/app_harness.dart';
import '../../support/bundled_fonts.dart';
import '../../support/fakes.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';

/// student_app #102, the developer screens. Shared states and the capture
/// guard get the rvm-ds@1 template look: the states' tabs in the working
/// area as the design system's grey pill track, the chosen state under
/// them; the guard test is the shared centred state on a marked screen.
/// The Developer menu and the crash log only take the theme (plan section
/// 4, "do not redesign"): they are checked to draw with nothing
/// overflowing in every look.
void main() {
  setUpAll(loadBundledFonts);

  const channel = MethodChannel(SecureWindow.channelName);
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('Shared states', () {
    Future<void> open(WidgetTester tester, PageLook look) async {
      useLook(tester, look);
      // The skeleton stands still, so a frame can settle.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        lookApp(tester, look, const StatesGalleryScreen()),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the tabs in the working area as the grey pill track, the '
        'chosen tab the page colour; a tab shows its state', (tester) async {
      await open(tester, PageLook.phone);
      final palette = StudentPalette.light;
      final bar = find.byType(TabBar);
      expect(
        find.descendant(of: find.byType(AppBar), matching: bar),
        findsNothing,
      );
      final track = tester.widget<Container>(
        find.ancestor(of: bar, matching: find.byType(Container)).first,
      );
      final decoration = track.decoration! as BoxDecoration;
      expect(decoration.color, palette.surface);
      expect(decoration.borderRadius, BorderRadius.circular(StudentRadii.full));
      expect(tester.getRect(bar).left, StudentPageBody.side + 4);
      expect(
        (tester.widget<TabBar>(bar).indicator! as BoxDecoration).color,
        palette.bg,
      );
      expect(tester.getSize(find.byType(Tab).first).height, 40);

      expect(find.byType(SkeletonList), findsOneWidget);
      for (final (label, shows) in [
        ('Empty', StudentEmptyState),
        ('Error', StudentErrorState),
        ('Offline', OfflineBar),
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.byType(shows), findsWidgets, reason: label);
      }
      expect(find.text(StatesGalleryScreen.sampleRequestId), findsNothing);
      await tester.tap(find.text('Error'));
      await tester.pumpAndSettle();
      expect(find.text(StatesGalleryScreen.sampleRequestId), findsOneWidget);
    });

    testWidgets('the tabs share the track evenly when their labels fit, '
        'and scroll at their own widths when not', (tester) async {
      for (final (look, even) in [
        (PageLook.phone, true),
        (PageLook.tablet, true),
        (PageLook.englishLarge, false),
        (PageLook.hindiLarge, false),
        (PageLook.longLarge, false),
      ]) {
        await open(tester, look);
        final bar = tester.widget<TabBar>(find.byType(TabBar));
        expect(bar.isScrollable, !even, reason: look.label);
        if (!even) continue;
        expect(bar.tabAlignment, TabAlignment.fill, reason: look.label);
        final track = tester.getRect(find.byType(TabBar));
        // Each tab's press area: its share of the track.
        final tabs = [
          for (final tab
              in find
                  .descendant(
                    of: find.byType(TabBar),
                    matching: find.byType(InkWell),
                  )
                  .evaluate())
            tester.getRect(find.byWidget(tab.widget)),
        ];
        expect(tabs, hasLength(4));
        expect(tabs.first.left, closeTo(track.left, 0.5), reason: look.label);
        expect(tabs.last.right, closeTo(track.right, 0.5), reason: look.label);
        for (final tab in tabs) {
          expect(tab.width, closeTo(track.width / 4, 0.5), reason: look.label);
        }
        // Each label whole on its line.
        expect(textsCutOnScreen(tester), isEmpty, reason: look.label);
      }
    });

    for (final look in PageLook.values) {
      testWidgets('every tab fits: ${look.label}', (tester) async {
        await open(tester, look);
        for (var i = 0; i < 4; i++) {
          DefaultTabController.of(
            tester.element(find.byType(TabBar)),
          ).animateTo(i);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'tab $i');
          await expectPageFits(tester, look);
        }
      });
    }
  });

  group('Capture guard test', () {
    for (final look in PageLook.values) {
      testWidgets('a marked screen with the centred state; fits: '
          '${look.label}', (tester) async {
        useLook(tester, look);
        await tester.pumpWidget(
          lookApp(tester, look, const CaptureGuardScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SecureScreen), findsOneWidget);
        expect(find.byType(StudentEmptyState), findsOneWidget);
        await expectPageFits(tester, look);
      });
    }
  });

  group('the Developer menu and the crash log take the theme', () {
    for (final (name, look, language, dark) in [
      ('English on a 360 x 640 phone', PageLook.phone, 'en', false),
      ('English at 3x on 320 x 568', PageLook.englishLarge, 'en', false),
      ('Hindi at 3x on 320 x 568', PageLook.hindiLarge, 'hi', false),
      ('Dark at 3x on 320 x 568', PageLook.darkLarge, 'en', true),
      ('the keyboard open on 320 x 568', PageLook.keyboard, 'en', false),
      ('Hindi on a tablet', PageLook.tablet, 'hi', false),
    ]) {
      testWidgets('nothing overflows: $name', (tester) async {
        useLook(tester, look);
        final crashLog = MemoryCrashLogStore();
        await crashLog.append(
          CrashRecord(
            at: DateTime.utc(2026, 11, 25, 9, 30),
            kind: CrashKind.flutter,
            summary: 'A RenderFlex overflowed by 12 pixels on the bottom.',
            stack: '#0 main (package:rvm_student/main.dart:10:3)',
          ),
        );
        await AppHarness(
          store: FakeSecureStore({
            LanguageStore.key: language,
            if (dark) ...{
              ThemeStore.choiceKey: 'dark',
              ThemeStore.openKey: 'true',
            },
          }),
          crashLog: crashLog,
        ).launch(tester);

        Future<void> visit(String route, Type screen) async {
          final context = tester.element(find.byType(Navigator).first);
          unawaited(GoRouter.of(context).push(route));
          await tester.pumpAndSettle();
          expect(find.byType(screen), findsOneWidget);
          expect(tester.takeException(), isNull, reason: '$route, top');
          final scrollables = find.descendant(
            of: find.byType(screen),
            matching: find.byType(Scrollable),
          );
          if (scrollables.evaluate().isNotEmpty) {
            final position = tester
                .state<ScrollableState>(scrollables.first)
                .position;
            position.jumpTo(position.maxScrollExtent);
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull, reason: '$route, end');
        }

        await visit(Routes.devMenu, DevMenuScreen);
        await visit(Routes.devCrashLog, CrashLogScreen);
        expect(
          find.text('A RenderFlex overflowed by 12 pixels on the bottom.'),
          findsOneWidget,
        );
      });
    }
  });
}
