import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Set-up for every test in test/features/modules/ (student_app #102,
/// Modules A review): a tap whose finder does not get the hit (another
/// widget covers it, or it is off screen) fails the test instead of only
/// printing a warning, so a check that follows a missed tap (a sheet that
/// never opened, a field that was never focused) cannot pass.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  WidgetController.hitTestWarningShouldBeFatal = true;
  await testMain();
}
