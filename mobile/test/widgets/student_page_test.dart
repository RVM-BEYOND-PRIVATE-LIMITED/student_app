import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../support/screen.dart';

/// student_app #102 (Modules A review): a page under a RefreshIndicator
/// (StudentPageBody with its physics) takes all the height it is given,
/// also where its parent lets it be smaller (the Scaffold's body, the
/// layers of a state's fade), so a pull that starts on the blank space
/// under short content reads the page again, as on the content.
void main() {
  Widget page({required Future<void> Function() onRefresh}) => localized(
    Scaffold(
      appBar: AppBar(title: const Text('Announcements')),
      // A loose parent, as the layers of a state's fade are.
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: onRefresh,
            child: const StudentPageBody(
              physics: AlwaysScrollableScrollPhysics(),
              children: [Text('One short line')],
            ),
          ),
        ],
      ),
    ),
  );

  testWidgets('the scroll runs to the bottom of the body', (tester) async {
    useSurface(tester, const Size(360, 640));
    await tester.pumpWidget(page(onRefresh: () async {}));
    final scroll = tester.getRect(find.byType(SingleChildScrollView));
    expect(scroll.top, 56);
    expect(scroll.bottom, 640);
  });

  testWidgets('a pull from the blank space under the content refreshes', (
    tester,
  ) async {
    useSurface(tester, const Size(360, 640));
    var pulls = 0;
    await tester.pumpWidget(page(onRefresh: () async => pulls++));
    final start = tester
        .getRect(find.text('One short line'))
        .bottomCenter
        .translate(0, 200);
    await tester.flingFrom(start, const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(pulls, 1);
  });

  testWidgets('with the keyboard open the scroll ends at its top', (
    tester,
  ) async {
    useSurface(tester, const Size(320, 568));
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(page(onRefresh: () async {}));
    expect(
      tester.getRect(find.byType(SingleChildScrollView)).bottom,
      568 - 260,
    );
    expect(tester.takeException(), isNull);
  });
}
