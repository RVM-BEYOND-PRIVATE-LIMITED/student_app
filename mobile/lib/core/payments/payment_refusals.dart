import 'package:core_network/core_network.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/tr.dart';

/// The payment-order refusals the app explains in its own words (student_app
/// #102).
///
/// `POST /v1/me/payment-orders` refuses an order whose `text_version` is not
/// the current payment terms (`ACCEPTANCE_REQUIRED`, 409), and a joining
/// amount above the registration's `payable_paise` (`AMOUNT_ABOVE_DUE`, 400)
/// or below its `min_paise` (`AMOUNT_TOO_SMALL`, 400). The contract's
/// `Error.code` list (0.35.1) does not name these codes yet; the backend sends
/// them (Scheduler_Backend `student/routes/payments.js`, `REFUSALS`).
abstract final class PaymentRefusal {
  static const acceptanceRequired = 'ACCEPTANCE_REQUIRED';
  static const amountAboveDue = 'AMOUNT_ABOVE_DUE';
  static const amountTooSmall = 'AMOUNT_TOO_SMALL';

  /// The app's own line for [failure] when it is one of these refusals, in
  /// the student's language, otherwise null (the caller then uses its usual
  /// failure line).
  ///
  /// Never the server's `message`, as for every failure (`failureLine` in
  /// `lib/widgets/states.dart`): it is English only, and its numbers can be
  /// stale (AMOUNT_TOO_SMALL's text names a fixed minimum, while the real one
  /// is a server setting). The current limits come from reading the
  /// registration again, and the amount field's helper shows them.
  static String? line(BuildContext context, Failure failure) {
    final (String en, String hi)? copy = switch (failure.code) {
      acceptanceRequired => (
        'Read and accept the current payment terms first.',
        'भुगतान की मौजूदा शर्तें पहले पढ़ें और स्वीकार करें।',
      ),
      amountAboveDue => (
        'That is more than the course fee.',
        'यह राशि कोर्स फ़ीस से ज़्यादा है।',
      ),
      amountTooSmall => (
        'That is less than the first payment\'s minimum.',
        'यह राशि पहले भुगतान की न्यूनतम राशि से कम है।',
      ),
      _ => null,
    };
    if (copy == null) return null;
    return tr(context, copy.$1, copy.$2);
  }
}
