import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_crash.dart';
import 'app_feedback.dart';
import 'core/crash/crash_log.dart';

/// Last line of defence for a bloc event whose handler threw something a
/// screen did not catch. The student sees the app's own line for a [Failure]
/// (or the generic line), and the error is still kept in the crash log.
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    unawaited(CrashLog.record(error, stackTrace, kind: CrashKind.bloc));
    unawaited(
      CrashReporter.record(
        error,
        stackTrace,
        reason: 'bloc:${bloc.runtimeType}',
      ),
    );
    CrashReporter.note(
      'last_user_message',
      error is Failure ? error.message : 'Something went wrong.',
    );
    showAppFailure(error);
  }
}
