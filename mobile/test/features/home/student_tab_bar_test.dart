import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/home/student_tab_bar.dart';
import 'package:rvm_student/theme/student_theme.dart';
import 'package:rvm_student/theme/student_tokens.dart';

import '../../support/screen.dart';

const _english = [
  StudentTabDestination(icon: Icons.home_outlined, label: 'Home'),
  StudentTabDestination(icon: Icons.work_outline_rounded, label: 'Jobs'),
  StudentTabDestination(icon: Icons.grid_view_outlined, label: 'More'),
  StudentTabDestination(icon: Icons.person_outline_rounded, label: 'Profile'),
];

const _hindi = [
  StudentTabDestination(icon: Icons.home_outlined, label: 'होम'),
  StudentTabDestination(icon: Icons.work_outline_rounded, label: 'नौकरियाँ'),
  StudentTabDestination(icon: Icons.grid_view_outlined, label: 'और'),
  StudentTabDestination(icon: Icons.person_outline_rounded, label: 'प्रोफ़ाइल'),
];

/// Hindi labels about 40 % longer, as the long-text pseudo-locale makes
/// them.
const _long = [
  StudentTabDestination(icon: Icons.home_outlined, label: '[होम होम होम]'),
  StudentTabDestination(
    icon: Icons.work_outline_rounded,
    label: '[नौकरियाँ नौकरियाँ]',
  ),
  StudentTabDestination(icon: Icons.grid_view_outlined, label: '[और और और]'),
  StudentTabDestination(
    icon: Icons.person_outline_rounded,
    label: '[प्रोफ़ाइल प्रोफ़ाइल]',
  ),
];

/// A screen with the bar in its bottom slot that keeps the selection, as
/// the shell does. [taps] records every tab chosen.
Widget _screen({
  List<StudentTabDestination> tabs = _english,
  List<int>? taps,
  Locale locale = english,
  ThemeData? theme,
}) => localized(
  _Host(tabs: tabs, taps: taps),
  locale: locale,
  theme: theme,
);

class _Host extends StatefulWidget {
  const _Host({required this.tabs, this.taps});

  final List<StudentTabDestination> tabs;
  final List<int>? taps;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: const SizedBox.expand(),
    bottomNavigationBar: StudentTabBar(
      destinations: widget.tabs,
      selectedIndex: _index,
      onSelected: (index) {
        widget.taps?.add(index);
        setState(() => _index = index);
      },
    ),
  );
}

Finder _tab(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Semantics &&
        widget.properties.button == true &&
        widget.properties.selected != null,
  ),
);

Color? _labelColour(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style?.color;

FontWeight? _labelWeight(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style?.fontWeight;

void _lessMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  final light = StudentPalette.light;

  group('the look (rvm-ds@1 tab bar)', () {
    testWidgets('a dark bar with rounded ends, 12 in and 4 up, tabs 62 high', (
      tester,
    ) async {
      useSurface(tester, const Size(360, 640));
      await tester.pumpWidget(_screen());

      final bar = find.descendant(
        of: find.byType(StudentTabBar),
        matching: find.byType(DecoratedBox),
      );
      final box = tester.widget<DecoratedBox>(bar.first);
      final shape = box.decoration as ShapeDecoration;
      expect(shape.color, light.shell);
      expect(
        (shape.shape as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(StudentRadii.xl),
      );
      final rect = tester.getRect(bar.first);
      expect(rect.left, StudentTabBar.sideMargin);
      expect(rect.right, 360 - StudentTabBar.sideMargin);
      expect(rect.bottom, 640 - StudentTabBar.bottomMargin);
      expect(rect.height, StudentSizes.tabBar);
      for (final tab in _english) {
        expect(tester.getSize(_tab(tab.label)).height, StudentSizes.tabBar);
      }
    });

    testWidgets('the open tab is orange at 800, the others muted at 600', (
      tester,
    ) async {
      await tester.pumpWidget(_screen());

      expect(_labelColour(tester, 'Home'), light.accent);
      expect(_labelWeight(tester, 'Home'), FontWeight.w800);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.home_outlined)).color,
        light.accent,
      );
      for (final other in ['Jobs', 'More', 'Profile']) {
        expect(_labelColour(tester, other), light.shellMuted);
        expect(_labelWeight(tester, other), FontWeight.w600);
      }
      expect(
        tester.widget<Icon>(find.byIcon(Icons.work_outline_rounded)).color,
        light.shellMuted,
      );
    });

    testWidgets('the same dark bar in the dark theme', (tester) async {
      await tester.pumpWidget(_screen(theme: StudentTheme.dark()));
      final dark = StudentPalette.dark;

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(StudentTabBar),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((box.decoration as ShapeDecoration).color, dark.shell);
      expect(_labelColour(tester, 'Home'), dark.accent);
      expect(_labelColour(tester, 'Jobs'), dark.shellMuted);
    });
  });

  group('choosing a tab', () {
    testWidgets('a tap selects it; the colours fade over 200 ms', (
      tester,
    ) async {
      final taps = <int>[];
      await tester.pumpWidget(_screen(taps: taps));

      await tester.tap(find.text('Jobs'));
      await tester.pump();
      expect(taps, [1]);

      // Half way through, both colours are between muted and orange.
      await tester.pump(const Duration(milliseconds: 100));
      final jobs = _labelColour(tester, 'Jobs')!;
      final home = _labelColour(tester, 'Home')!;
      expect(jobs, isNot(light.accent));
      expect(jobs, isNot(light.shellMuted));
      expect(home, isNot(light.accent));
      expect(home, isNot(light.shellMuted));

      await tester.pump(StudentMotion.base);
      expect(_labelColour(tester, 'Jobs'), light.accent);
      expect(_labelColour(tester, 'Home'), light.shellMuted);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('with less motion the change is instant', (tester) async {
      _lessMotion(tester);
      await tester.pumpWidget(_screen());

      await tester.tap(find.text('More'));
      await tester.pump();
      expect(_labelColour(tester, 'More'), light.accent);
      expect(_labelColour(tester, 'Home'), light.shellMuted);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a press scales the tab to 0.97, not with less motion', (
      tester,
    ) async {
      AnimatedScale scaleOf() => tester.widget<AnimatedScale>(
        find.descendant(of: _tab('Jobs'), matching: find.byType(AnimatedScale)),
      );

      await tester.pumpWidget(_screen());
      final press = await tester.startGesture(
        tester.getCenter(find.text('Jobs')),
      );
      await tester.pump();
      expect(scaleOf().scale, StudentPillLayer.pressedScale);
      expect(scaleOf().duration, StudentMotion.fast);
      await press.up();
      await tester.pumpAndSettle();
      expect(scaleOf().scale, 1);
    });

    testWidgets('the keyboard reaches each tab and Enter opens it', (
      tester,
    ) async {
      final taps = <int>[];
      await tester.pumpWidget(_screen(taps: taps));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(taps, [1]);
      expect(_labelColour(tester, 'Jobs'), light.accent);

      // A 2 px orange ring shows on the focused tab.
      final ring = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: _tab('Jobs'),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => box.decoration)
          .whereType<ShapeDecoration>()
          .map((d) => (d.shape as RoundedRectangleBorder).side)
          .where((side) => side != BorderSide.none);
      expect(ring.single.color, light.focus);
      expect(ring.single.width, 2);
    });
  });

  group('the screen reader', () {
    testWidgets('each tab is a button that says its place and if it is open', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_screen());

      expect(
        tester.getSemantics(_tab('Home')),
        containsSemantics(
          label: 'Home\nTab 1 of 4',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
          isFocusable: true,
        ),
      );
      expect(
        tester.getSemantics(_tab('Jobs')),
        containsSemantics(
          label: 'Jobs\nTab 2 of 4',
          isButton: true,
          hasSelectedState: true,
          isSelected: false,
          hasTapAction: true,
        ),
      );

      // A screen reader's double tap opens the tab.
      tester.semantics.tap(find.semantics.byLabel('Jobs\nTab 2 of 4'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(_tab('Jobs')),
        containsSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(_tab('Home')),
        containsSemantics(isSelected: false),
      );
      semantics.dispose();
    });

    testWidgets('in Hindi it says nothing in English', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_screen(tabs: _hindi, locale: hindi));

      expect(englishOnScreen(tester), isEmpty);
      final label = tester.getSemantics(_tab('नौकरियाँ')).label;
      expect(label, startsWith('नौकरियाँ\n'));
      expect(label, isNot(matches(RegExp('[A-Za-z]'))));
      semantics.dispose();
    });
  });

  group('every phone and text size', () {
    for (final (name, tabs, locale) in [
      ('English', _english, english),
      ('Hindi', _hindi, hindi),
      ('long Hindi', _long, hindi),
    ]) {
      for (final scale in [1.0, 2.0, 3.0]) {
        testWidgets('$name at 320 x 568 and ${scale}x text: one line, '
            'inside its tab, 48 or more', (tester) async {
          useSurface(tester, const Size(320, 568));
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpWidget(_screen(tabs: tabs, locale: locale));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          double? height;
          for (final tab in tabs) {
            final box = tester.getRect(_tab(tab.label));
            final label = tester.getRect(find.text(tab.label));
            expect(box.width, greaterThanOrEqualTo(48));
            expect(box.height, greaterThanOrEqualTo(StudentSizes.tabBar));
            // Every tab is as tall as the others.
            height ??= box.height;
            expect(box.height, height);
            // The label is drawn whole inside its tab.
            expect(label.left, greaterThanOrEqualTo(box.left));
            expect(label.right, lessThanOrEqualTo(box.right));
            expect(label.top, greaterThanOrEqualTo(box.top));
            expect(label.bottom, lessThanOrEqualTo(box.bottom));
          }
          // The bar stays on screen with its margins.
          final bar = tester.getRect(find.byType(StudentTabBar));
          expect(bar.bottom, 568);
          expect(bar.height, lessThan(568 / 4));
        });
      }
    }

    testWidgets('a phone inset at the bottom lifts the bar above it', (
      tester,
    ) async {
      useSurface(tester, const Size(360, 640));
      tester.view.padding = const FakeViewPadding(bottom: 24);
      await tester.pumpWidget(_screen());

      final tabs = tester.getRect(_tab('Home'));
      expect(tabs.bottom, 640 - 24 - StudentTabBar.bottomMargin);
    });
  });
}
