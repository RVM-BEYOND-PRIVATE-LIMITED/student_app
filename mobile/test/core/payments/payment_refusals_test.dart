import 'package:core_network/core_network.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/payments/payment_refusals.dart';

import '../../support/screen.dart';

/// The line [PaymentRefusal.line] gives for [failure] in [locale].
Future<String?> _line(
  WidgetTester tester,
  Failure failure, {
  Locale locale = english,
}) async {
  String? line;
  await tester.pumpWidget(
    localized(
      Builder(
        builder: (context) {
          line = PaymentRefusal.line(context, failure);
          return const SizedBox();
        },
      ),
      locale: locale,
    ),
  );
  return line;
}

/// A refusal whose server text is not the app's line, so a test can tell
/// which one is shown.
Failure _refusal(String code) => BadResponseFailure(
  'The first payment is at least Rs 1,000.',
  statusCode: code == PaymentRefusal.acceptanceRequired ? 409 : 400,
  code: code,
);

void main() {
  const lines = {
    PaymentRefusal.acceptanceRequired: (
      'Read and accept the current payment terms first.',
      'भुगतान की मौजूदा शर्तें पहले पढ़ें और स्वीकार करें।',
    ),
    PaymentRefusal.amountAboveDue: (
      'That is more than the course fee.',
      'यह राशि कोर्स फ़ीस से ज़्यादा है।',
    ),
    PaymentRefusal.amountTooSmall: (
      'That is less than the first payment\'s minimum.',
      'यह राशि पहले भुगतान की न्यूनतम राशि से कम है।',
    ),
  };

  for (final MapEntry(key: code, value: (en, hi)) in lines.entries) {
    testWidgets('$code: the app\'s own line in English and Hindi', (
      tester,
    ) async {
      // Never the server's English message, which can name a stale amount.
      expect(await _line(tester, _refusal(code)), en);
      expect(await _line(tester, _refusal(code), locale: hindi), hi);
    });
  }

  testWidgets('any other failure has no refusal line', (tester) async {
    expect(await _line(tester, _refusal('NOTHING_DUE')), isNull);
    expect(await _line(tester, const NoConnectionFailure()), isNull);
  });
}
