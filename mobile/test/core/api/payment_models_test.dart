import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/api/models.dart';
import 'package:rvm_student/core/api/student_api.dart';

import '../../support/fakes.dart';

/// Contract 0.35.0 (student_app #89, #102): `Registration.joining_payment`
/// and `GET /v1/me/payment-terms`, as the app reads them.
void main() {
  const registration = {
    'id': '11111111-1111-4111-8111-111111111111',
    'status': 'submitted',
    'branch_id': 2,
    'student_name': 'Test Student',
    'email': 'student@example.com',
    'date_of_birth': '2004-01-01',
    'current_address': 'Lane 1, Pune',
    'permanent_address': 'Lane 1, Pune',
    'father_name': 'Test Father',
    'father_phone': null,
    'id_type': 'aadhaar',
    'courses': [
      {'id': 'course-1', 'name': 'AutoCAD', 'price_paise': 1500000},
    ],
    'total_paise': 1500000,
    'undertaking': {
      'version': 1,
      'video_started_at': null,
      'video_completed_at': null,
      'terms_accepted': <String>[],
    },
    'id_document': null,
    'submitted_at': '2026-11-20T10:00:00Z',
    'missing': <String>[],
  };

  group('Registration.joining_payment', () {
    test('reads the server\'s discount, payable and minimum as given', () {
      final r = Registration.fromJson({
        ...registration,
        'joining_payment': {
          'referral_discount_paise': 100000,
          'payable_paise': 1400000,
          'min_paise': 50000,
        },
      });
      final payment = r.joiningPayment!;
      expect(payment.referralDiscountPaise, 100000);
      expect(payment.payablePaise, 1400000);
      expect(payment.minPaise, 50000);
      expect(payment.canPay, isTrue);
      // The total stays the course fee: nothing is taken off in the app.
      expect(r.totalPaise, 1500000);
    });

    test('null on the wire (an admission exists, or closed) is null', () {
      final r = Registration.fromJson({
        ...registration,
        'status': 'admitted',
        'joining_payment': null,
      });
      expect(r.joiningPayment, isNull);
      expect(r.admitted, isTrue);
    });

    test('an older reply without the field has no joining payment', () {
      expect(Registration.fromJson(registration).joiningPayment, isNull);
    });

    test('a partial or mistyped object is not filled in with guesses', () {
      for (final broken in <Object?>[
        {'referral_discount_paise': 0, 'payable_paise': 1500000},
        {'referral_discount_paise': 0, 'min_paise': 100000},
        {
          'referral_discount_paise': 0,
          'payable_paise': '1500000',
          'min_paise': 100000,
        },
        'not an object',
        <Object>[],
      ]) {
        final r = Registration.fromJson({
          ...registration,
          'joining_payment': broken,
        });
        expect(r.joiningPayment, isNull, reason: '$broken');
      }
    });

    test('nothing payable, or a minimum above it, cannot be paid', () {
      const none = JoiningPayment(
        referralDiscountPaise: 1500000,
        payablePaise: 0,
        minPaise: 100000,
      );
      const inverted = JoiningPayment(
        referralDiscountPaise: 0,
        payablePaise: 50000,
        minPaise: 100000,
      );
      expect(none.canPay, isFalse);
      expect(inverted.canPay, isFalse);
    });
  });

  group('PaymentTerms', () {
    test('reads version, language and text', () {
      final terms = PaymentTerms.fromJson({
        'version': 3,
        'language': 'hi',
        'text': 'हर भुगतान कोर्स फ़ीस का हिस्सा है।',
      });
      expect(terms.version, 3);
      expect(terms.language, 'hi');
      expect(terms.text, 'हर भुगतान कोर्स फ़ीस का हिस्सा है।');
      expect(terms.usable, isTrue);
    });

    test('no version or no text is not usable', () {
      expect(PaymentTerms.fromJson({'text': 'Terms.'}).usable, isFalse);
      expect(
        PaymentTerms.fromJson({'version': 0, 'text': 'Terms.'}).usable,
        isFalse,
      );
      expect(
        PaymentTerms.fromJson({'version': 2, 'text': '   '}).usable,
        isFalse,
      );
    });
  });

  group('StudentApi.paymentTermsResult', () {
    StudentApi api(ScriptedAdapter adapter) => StudentApi(
      Dio(BaseOptions(baseUrl: 'http://127.0.0.1:3000'))
        ..httpClientAdapter = adapter,
    );

    test('GETs /v1/me/payment-terms and returns the terms', () async {
      final adapter = ScriptedAdapter(
        (options, _) => jsonReply(200, {
          'version': 2,
          'language': 'en',
          'text': 'Every payment is non-refundable.',
        }),
      );
      final (terms, failure) = await api(adapter).paymentTermsResult();

      expect(failure, isNull);
      expect(terms?.version, 2);
      expect(terms?.text, 'Every payment is non-refundable.');
      expect(adapter.seen.single.method, 'GET');
      expect(adapter.seen.single.uri.path, '/v1/me/payment-terms');
      expect(StudentApi.paths, contains(StudentApi.paymentTermsPath));
    });

    test('payments closed comes back as MODULE_OFF, not a throw', () async {
      final adapter = ScriptedAdapter(
        (options, _) => jsonReply(503, {
          'code': 'MODULE_OFF',
          'message': 'Payments are not open yet.',
          'details': null,
          'request_id': 'req-terms-1',
        }),
      );
      final (terms, failure) = await api(adapter).paymentTermsResult();

      expect(terms, isNull);
      expect(failure, isA<ServerFailure>());
      expect(failure?.code, 'MODULE_OFF');
    });

    test('a reply without a text is a parse failure', () async {
      final adapter = ScriptedAdapter(
        (options, _) => jsonReply(200, {'version': 2, 'language': 'en'}),
      );
      final (terms, failure) = await api(adapter).paymentTermsResult();

      expect(terms, isNull);
      expect(failure, isA<ParseFailure>());
    });
  });
}
