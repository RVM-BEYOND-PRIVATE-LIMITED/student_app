import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/widgets/student_reveal.dart';

import '../support/screen.dart';

/// student_app #102 (Tabs review; moved to lib/widgets in the Modules A
/// review): StudentReveal, the fade from a part's grey blocks to what it
/// shows, on Home, Jobs, Profile and the module screens.
void main() {
  Widget reveal(bool loaded) => localized(
    Scaffold(
      body: StudentReveal(
        stateKey: loaded,
        child: Text(loaded ? 'Shown' : 'Loading'),
      ),
    ),
  );

  testWidgets('a state that comes back while its last copies are still '
      'fading out (a quick Try again, two switches flicked): no fault, and '
      'the last state is what stays', (tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pumpWidget(reveal(i.isOdd));
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.takeException(), isNull, reason: 'change $i');
    }
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
    expect(find.text('Shown'), findsOneWidget);
    expect(find.text('Loading'), findsNothing);
  });

  testWidgets('the fade takes 200 ms', (tester) async {
    await tester.pumpWidget(reveal(false));
    await tester.pumpWidget(reveal(true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Loading'), findsOneWidget);
    expect(find.text('Shown'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Loading'), findsNothing);
  });

  testWidgets('with less motion the part just changes', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(reveal(false));
    await tester.pumpWidget(reveal(true));
    await tester.pump();
    expect(find.text('Loading'), findsNothing);
    expect(find.text('Shown'), findsOneWidget);
  });
}
