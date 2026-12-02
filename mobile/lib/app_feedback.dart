import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';

import 'l10n/l10n.dart';
import 'widgets/states.dart';

/// The one messenger every screen shares, so an error raised outside a
/// screen's own `BuildContext` (a bloc, a zone, the Flutter framework) can
/// still reach the student as a message instead of a crash or a silent
/// failure.
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

String? _lastMessage;
DateTime? _lastAt;

/// Shows a short, student-readable message. The same line inside two seconds
/// is dropped, so one failed request cannot stack several snack bars.
void showAppMessage(String message) {
  final text = message.trim();
  if (text.isEmpty) return;
  final now = DateTime.now();
  // A build/zone error may repeat every frame. Keep the fallback line quiet
  // for a while instead of showing it again and again.
  final window = text.startsWith('Something went wrong')
      ? const Duration(seconds: 30)
      : const Duration(seconds: 2);
  if (_lastMessage == text &&
      _lastAt != null &&
      now.difference(_lastAt!) < window) {
    return;
  }
  _lastMessage = text;
  _lastAt = now;
  try {
    final messenger = rootScaffoldMessengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
      );
  } catch (_) {
    // Reporting must never become the crash it is reporting.
  }
}

/// Shows the app's own line for a [Failure], or the generic line for anything
/// else. Used by the global handlers for errors no screen caught.
void showAppFailure(Object error) {
  final context = rootScaffoldMessengerKey.currentContext;
  final AppLocalizations l10n;
  try {
    l10n = context == null
        ? lookupAppLocalizations(const Locale('en'))
        : Localizations.of<AppLocalizations>(context, AppLocalizations) ??
              lookupAppLocalizations(const Locale('en'));
  } catch (_) {
    return;
  }
  if (error is Failure) {
    showAppMessage(failureLine(error, l10n));
    return;
  }
  showAppMessage(l10n.fatalErrorBody);
}
