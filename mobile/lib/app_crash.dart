import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app_feedback.dart';
import 'core/crash/crash_log.dart';
import 'core/redact/student_redact.dart';
import 'firebase_bootstrap.dart';
import 'l10n/gen/app_localizations.dart';
import 'theme/student_tokens.dart';

/// Sends every error to Firebase Crashlytics, if Firebase is configured.
///
/// A report carries the cleaned error text, its stack, a reason and the last
/// API call, plus the device/build keys below. Nothing personal is sent:
/// [StudentRedact] masks phone numbers, OTPs, emails, tokens and named values
/// before anything leaves the phone.
///
/// Firebase is on by default. A build without the config stays local-only; a
/// developer can switch it off deliberately with
/// `--dart-define=USE_FIREBASE=false`.
abstract final class CrashReporter {
  static bool _available = false;

  /// True once Firebase Crashlytics initialised successfully.
  static bool get available => _available;

  static const _useFirebase = bool.fromEnvironment(
    'USE_FIREBASE',
    defaultValue: true,
  );

  static Future<void> init() async {
    if (!_useFirebase) {
      debugPrint('Crashlytics disabled (USE_FIREBASE=false).');
      return;
    }
    try {
      await ensureFirebase();
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      _available = true;
      await _setContextKeys();
      await FirebaseCrashlytics.instance.log('RVM Student started');
    } catch (_) {
      // No google-services.json / no Firebase project: stay local-only.
      _available = false;
    }
  }

  static Future<void> _setContextKeys() async {
    try {
      final pkg = await PackageInfo.fromPlatform();
      await FirebaseCrashlytics.instance.setCustomKey(
        'app_version',
        pkg.version,
      );
      await FirebaseCrashlytics.instance.setCustomKey(
        'app_build',
        pkg.buildNumber,
      );
      await FirebaseCrashlytics.instance.setCustomKey(
        'app_package',
        pkg.packageName,
      );
      final plugin = DeviceInfoPlugin();
      if (defaultTargetPlatform == TargetPlatform.android) {
        final info = await plugin.androidInfo;
        await FirebaseCrashlytics.instance.setCustomKey(
          'device_model',
          StudentRedact.text(info.model),
        );
        await FirebaseCrashlytics.instance.setCustomKey(
          'device_brand',
          StudentRedact.text(info.brand),
        );
        await FirebaseCrashlytics.instance.setCustomKey('os_name', 'Android');
        await FirebaseCrashlytics.instance.setCustomKey(
          'os_version',
          '${info.version.release} (SDK ${info.version.sdkInt})',
        );
      }
    } catch (_) {
      // Context keys are nice-to-have; never block startup on them.
    }
  }

  /// Remembers context shown next to a crash (the last API call, the message
  /// the student saw). Never throws.
  static void note(String key, String value) {
    if (!_available) return;
    try {
      FirebaseCrashlytics.instance.setCustomKey(key, StudentRedact.text(value));
    } catch (_) {}
  }

  static Future<void> recordFlutterError(FlutterErrorDetails details) async {
    if (!_available) return;
    try {
      await FirebaseCrashlytics.instance.recordError(
        StudentRedact.text(details.exceptionAsString()),
        details.stack,
        reason: details.context == null
            ? null
            : StudentRedact.text('${details.context}'),
        printDetails: false,
      );
    } catch (_) {}
  }

  static Future<void> record(
    Object error,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {
    if (!_available) return;
    try {
      final summary = StudentRedact.text(reason ?? '$error');
      await FirebaseCrashlytics.instance.setCustomKey('reason', _clip(summary));
      await FirebaseCrashlytics.instance.recordError(
        StudentRedact.text('$error'),
        stack,
        reason: reason == null ? null : StudentRedact.text(reason),
        fatal: fatal,
        printDetails: false,
      );
    } catch (_) {}
  }

  /// A deliberate fatal test report from the Developer menu. It never kills
  /// the process; Crashlytics records it with the reason `crash-test-button`.
  static Future<bool> testCrash() async {
    const reason = 'crash-test-button';
    const message = 'RVM Student test crash from the Developer menu';
    final stack = StackTrace.current;
    debugPrint('RVM test crash requested: $message');
    if (!_available) {
      debugPrint(
        'Crashlytics is not enabled in this build. Build with Firebase config or --dart-define=USE_FIREBASE=true.',
      );
      return false;
    }
    try {
      await FirebaseCrashlytics.instance.log(
        'RVM Student test crash requested',
      );
      await FirebaseCrashlytics.instance.setCustomKey('reason', reason);
      await FirebaseCrashlytics.instance.setCustomKey('crash_test', 'true');
      await FirebaseCrashlytics.instance.recordError(
        StateError(message),
        stack,
        reason: reason,
        fatal: true,
        printDetails: false,
      );
      return true;
    } catch (error, stack) {
      debugPrint('RVM test crash could not be sent: $error\n$stack');
      return false;
    }
  }

  static String _clip(String value) =>
      value.length <= 1000 ? value : '${value.substring(0, 1000)}…';

  /// `METHOD /path` with id-like segments redacted. Safe for the dashboard.
  static String apiLine(String method, String path) {
    final redacted = path
        .split('/')
        .map((s) {
          if (s.isEmpty) return s;
          final isId =
              RegExp(r'^[0-9a-fA-F-]{20,}$').hasMatch(s) ||
              (RegExp(r'^\d+$').hasMatch(s) && s.length >= 4);
          return isId ? '{id}' : s;
        })
        .join('/');
    return '$method $redacted';
  }
}

/// Sends every uncaught error to [CrashLog] (student_app #1, item 12) and
/// [CrashReporter] (Firebase Crashlytics):
///
/// * `FlutterError.onError` for framework errors;
/// * `PlatformDispatcher.onError` for errors no zone caught;
/// * the `runZonedGuarded` handler in `main.dart`, through [recordZoneError];
/// * the bloc observer in `app_bloc_observer.dart`.
///
/// A debug build also prints framework errors in full, as Flutter does by
/// default. Release builds print nothing: the record is cleaned and kept on
/// the phone and the redacted copy goes to Crashlytics.
void installCrashCapture(CrashLogStore store) {
  CrashLog.store = store;
  FlutterError.onError = (details) {
    if (kDebugMode) FlutterError.presentError(details);
    unawaited(
      CrashLog.record(
        details.exception,
        details.stack,
        kind: CrashKind.flutter,
      ),
    );
    unawaited(CrashReporter.recordFlutterError(details));
    // A typed refusal that reached the framework is still shown in the app's
    // own words. A widget that fails to build is covered by SafeErrorView.
    if (details.exception is Failure) showAppFailure(details.exception);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(CrashLog.record(error, stack, kind: CrashKind.platform));
    unawaited(CrashReporter.record(error, stack, fatal: true));
    showAppFailure(error);
    return true;
  };
  ErrorWidget.builder = (_) => const SafeErrorView();
}

/// The `runZonedGuarded` handler.
void recordZoneError(Object error, StackTrace stack) {
  unawaited(CrashLog.record(error, stack, kind: CrashKind.zone));
  unawaited(CrashReporter.record(error, stack, fatal: true));
  // No screen caught this, so nothing on screen would have said why. Show the
  // app's line (or the generic one) and keep the app running.
  showAppFailure(error);
}

/// Shown in place of Flutter's red error screen when a widget fails to build.
class SafeErrorView extends StatelessWidget {
  const SafeErrorView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: context.palette.bg,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 40,
                  color: context.palette.danger,
                ),
                const SizedBox(height: 12),
                Text(
                  // Outside the app's localizations (a failure high in the
                  // tree) there is no chosen language to read.
                  l10n?.fatalErrorBody ??
                      'Something went wrong. Please close the app and open it '
                          'again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: StudentFonts.sans,
                    fontFamilyFallback: StudentFonts.fallback,
                    // The design system's body: 15/22, 500.
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    height: 22 / 15,
                    color: context.palette.fg1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
