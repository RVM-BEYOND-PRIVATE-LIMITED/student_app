import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/async/observed_future.dart';
import '../../core/payments/payment_refusals.dart';
import '../../core/payments/razorpay_checkout.dart';
import '../../core/api/student_api.dart';
import '../../core/security/secure_screen.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../widgets/date_field.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../modules/api_list_screen.dart';

/// Joining (#3): the courses the app sells, the undertaking, the ID, the
/// payment and the batch. The server decides every amount and every step; the
/// app sends only what the contract names.
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});
  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  late Future<
    (
      List<JoiningCourse>,
      Undertaking,
      Registration?,
      List<Branch>,
      List<BatchOption>,
    )
  >
  _future = _load().observed();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _dob = TextEditingController();
  String? _dobIso;
  final _current = TextEditingController();
  final _permanent = TextEditingController();
  final _father = TextEditingController();
  final _fatherPhone = TextEditingController();
  final Set<String> _courses = {};
  int? _branchId;
  Registration? _registration;
  bool _busy = false;
  bool _termsLoaded = false;
  final Set<String> _terms = {};
  String _idType = 'aadhaar';
  final _idLast4 = TextEditingController();
  final _referral = TextEditingController();

  /// The discount the referral reply named, shown beside the code. It is
  /// never taken off anything here: the registration's `joining_payment`
  /// already has it off (contract 0.35.0).
  int? _discountPaise;
  int? _videoSeconds;
  Duration _videoLeft = Duration.zero;
  Timer? _videoClock;
  bool _paymentsOff = false;
  final _payAmount = TextEditingController();
  bool _nonRefundableAccepted = false;
  bool _amountInitialized = false;

  /// `GET /v1/me/payment-terms`: the text beside the tick and the version the
  /// order sends. Read each time the payment part opens (contract 0.35.0).
  PaymentTerms? _payTerms;
  Failure? _payTermsFailure;
  bool _payTermsLoading = false;
  bool _paying = false;

  @override
  void dispose() {
    _videoClock?.cancel();
    _name.dispose();
    _email.dispose();
    _dob.dispose();
    _current.dispose();
    _permanent.dispose();
    _father.dispose();
    _fatherPhone.dispose();
    _idLast4.dispose();
    _referral.dispose();
    _payAmount.dispose();
    super.dispose();
  }

  Future<
    (
      List<JoiningCourse>,
      Undertaking,
      Registration?,
      List<Branch>,
      List<BatchOption>,
    )
  >
  _load() async {
    final api = getIt<StudentApi>();
    final results = await Future.wait<Map<String, dynamic>?>([
      api.getJson('/v1/courses'),
      api.getJson('/v1/undertaking/current'),
      // A new student has no registration, and a Visitor cannot read batches
      // yet (403 STAGE_REQUIRED). Both are expected answers, not errors: ask
      // without throwing so the debugger does not stop on them.
      api.tryGetJson('/v1/me/registrations'),
      api.getJson('/v1/branches'),
      api.tryGetJson('/v1/me/batches'),
    ]);
    final coursesJson = results[0] ?? const <String, dynamic>{};
    final undertakingJson = results[1] ?? const <String, dynamic>{};
    final registrationJson = results[2];
    final branchesJson = results[3] ?? const <String, dynamic>{};
    final batchesJson = results[4] ?? const <String, dynamic>{};
    final courses = [
      for (final row in (coursesJson['courses'] as List<dynamic>? ?? const []))
        JoiningCourse.fromJson(asMap(row)),
    ];
    final undertaking = Undertaking.fromJson(undertakingJson);
    final registration = registrationJson == null
        ? null
        : Registration.fromJson(registrationJson);
    final branches = [
      for (final row
          in (branchesJson['branches'] as List<dynamic>? ?? const []))
        Branch.fromJson(asMap(row)),
    ];
    final batches = [
      for (final row in (batchesJson['batches'] as List<dynamic>? ?? const []))
        BatchOption.fromJson(asMap(row)),
    ];
    _videoSeconds = undertaking.videoSeconds;
    _applyRegistration(registration);
    // A new registration starts at the first centre, so branch_id is always
    // sent; the dropdown stays changeable.
    if (registration == null && _branchId == null && branches.isNotEmpty) {
      _branchId = branches.first.id;
    }
    if (_offersJoiningPayment(registration)) await _readPaymentTerms();
    return (courses, undertaking, registration, branches, batches);
  }

  /// The payment part offers Pay once the registration is submitted and the
  /// server's limits leave an amount to pay (only then are the terms read).
  static bool _offersJoiningPayment(Registration? registration) =>
      registration != null &&
      registration.submitted &&
      (registration.joiningPayment?.canPay ?? false);

  /// Why the server's limits allow no first payment: nothing is payable, or
  /// the payable amount is below the server's minimum (the server refuses
  /// every amount then: below `min_paise` or above `payable_paise`).
  String _noPaymentLine(JoiningPayment payment) => payment.payablePaise < 1
      ? tr(context, 'No amount is due.', 'कोई राशि बाकी नहीं है।')
      : tr(
          context,
          'This amount cannot be paid in the app. Ask your centre.',
          'यह राशि ऐप में नहीं चुकाई जा सकती। अपने सेंटर से पूछें।',
        );

  /// Reads the payment terms. Payments closed (503 `MODULE_OFF`) is not an
  /// error: the payment part says so calmly and offers no Pay button.
  Future<void> _readPaymentTerms() async {
    if (_payTermsLoading) return;
    if (mounted) {
      setState(() {
        _payTermsLoading = true;
        _payTermsFailure = null;
      });
    }
    final (terms, failure) = await getIt<StudentApi>().paymentTermsResult();
    if (!mounted) return;
    setState(() {
      _payTermsLoading = false;
      if (failure != null && failure.code == 'MODULE_OFF') {
        _payTerms = null;
        _paymentsOff = true;
      } else if (failure != null) {
        _payTerms = null;
        _payTermsFailure = failure;
      } else {
        // A new text needs a new tick.
        if (_payTerms?.version != terms!.version) {
          _nonRefundableAccepted = false;
        }
        _payTerms = terms;
        _paymentsOff = false;
      }
    });
  }

  /// Reads the registration again, for the server's current joining limits
  /// (after a referral code, or after the server refused an amount).
  /// [resetAmount] puts the amount back to the new `payable_paise`.
  ///
  /// Only the payment part takes the new reply ([_applyJoiningPayment]): a
  /// referral code can be applied at any time before admission, and what the
  /// student has ticked or typed and not saved yet (the undertaking terms,
  /// the ID type, the ID's last 4) must not be put back to the server's copy.
  Future<void> _rereadJoiningPayment({bool resetAmount = false}) async {
    final (json, failure) = await getIt<StudentApi>().tryGetJsonResult(
      '/v1/me/registrations',
    );
    if (!mounted) return;
    if (failure != null || json == null) {
      _error(failure ?? const UnknownFailure());
      return;
    }
    setState(
      () => _applyJoiningPayment(
        Registration.fromJson(json),
        resetAmount: resetAmount,
      ),
    );
  }

  /// Takes a fresh registration for its `joining_payment` only. The form's
  /// fields, the ticked terms, the ID type and the ID's last 4 keep what the
  /// student has on screen.
  void _applyJoiningPayment(Registration fresh, {bool resetAmount = false}) {
    _registration = fresh;
    _setPayAmount(fresh.joiningPayment, reset: resetAmount);
  }

  /// The first amount is the server's payable amount, with any referral
  /// discount already off; nothing is subtracted here. It is set once, and
  /// again only when [reset] asks for the new `payable_paise`.
  void _setPayAmount(JoiningPayment? payment, {bool reset = false}) {
    if (payment == null || (!reset && _amountInitialized)) return;
    _payAmount.text = _rupeesText(payment.payablePaise);
    _amountInitialized = true;
  }

  /// Whole rupees, or rupees and paise, as the student types them (a comma
  /// is allowed). Null for anything else. Only a unit change: the limits it
  /// is checked against come from the server.
  static final _rupeesPattern = RegExp(r'^[0-9]{1,9}(\.[0-9]{1,2})?$');

  static int? _paiseFromRupees(String text) {
    final value = text.trim().replaceAll(',', '');
    if (!_rupeesPattern.hasMatch(value)) return null;
    final parts = value.split('.');
    final paise = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
    return int.parse(parts[0]) * 100 + paise;
  }

  /// [paise] as the amount field shows it: `14000`, or `12345.50`.
  static String _rupeesText(int paise) => paise % 100 == 0
      ? '${paise ~/ 100}'
      : '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';

  Future<void> _pickDob() async {
    final picked = await PickedDate.pickDate(
      context,
      initial: _dobIso == null ? null : DateTime.tryParse(_dobIso!),
      first: DateTime(1900),
      last: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dobIso = PickedDate.isoDate(picked);
      _dob.text = PickedDate.show(context, picked);
    });
  }

  void _applyRegistration(Registration? registration) {
    _registration = registration;
    if (registration == null) return;
    _name.text = registration.studentName ?? '';
    _email.text = registration.email ?? '';
    _dobIso = registration.dateOfBirth;
    final parsedDob = DateTime.tryParse(registration.dateOfBirth ?? '');
    _dob.text = parsedDob == null
        ? (registration.dateOfBirth ?? '')
        : PickedDate.show(context, parsedDob);
    _current.text = registration.currentAddress ?? '';
    _permanent.text = registration.permanentAddress ?? '';
    _father.text = registration.fatherName ?? '';
    _fatherPhone.text = registration.fatherPhone ?? '';
    _branchId = registration.branchId;
    _courses
      ..clear()
      ..addAll(registration.courses.map((c) => c.id));
    _idType = registration.idType ?? 'aadhaar';
    _idLast4.text = registration.idDocumentLast4 ?? '';
    _terms
      ..clear()
      ..addAll(registration.termsAccepted);
    _setPayAmount(registration.joiningPayment);
    _syncVideoClock();
  }

  void _syncVideoClock() {
    _videoClock?.cancel();
    _videoClock = null;
    final registration = _registration;
    final seconds = _videoSeconds;
    final started = registration?.videoStartedAt;
    if (registration == null ||
        registration.videoCompletedAt != null ||
        seconds == null ||
        started == null) {
      _videoLeft = Duration.zero;
      return;
    }
    final elapsed = DateTime.now()
        .toUtc()
        .difference(started.toUtc())
        .inSeconds;
    final left = seconds - elapsed;
    _videoLeft = Duration(seconds: left > 0 ? left : 0);
    if (_videoLeft == Duration.zero) return;
    _videoClock = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tickVideo(),
    );
  }

  void _tickVideo() {
    final registration = _registration;
    final seconds = _videoSeconds;
    final started = registration?.videoStartedAt;
    if (registration == null ||
        registration.videoCompletedAt != null ||
        seconds == null ||
        started == null) {
      _videoClock?.cancel();
      _videoClock = null;
      if (mounted && _videoLeft != Duration.zero) {
        setState(() => _videoLeft = Duration.zero);
      }
      return;
    }
    final elapsed = DateTime.now()
        .toUtc()
        .difference(started.toUtc())
        .inSeconds;
    final left = seconds - elapsed;
    final next = Duration(seconds: left > 0 ? left : 0);
    if (mounted && next != _videoLeft) setState(() => _videoLeft = next);
    if (next == Duration.zero) {
      _videoClock?.cancel();
      _videoClock = null;
    }
  }

  /// A countdown the server gave us (`details.seconds_left`). Used when the
  /// undertaking's own length is not available, so the Finish button still
  /// unlocks when the server's wait is over.
  void _countdownVideo(Duration left) {
    _videoClock?.cancel();
    _videoClock = null;
    _videoLeft = left;
    if (mounted) setState(() {});
    _videoClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final next = _videoLeft - const Duration(seconds: 1);
      final value = next.isNegative ? Duration.zero : next;
      setState(() => _videoLeft = value);
      if (value == Duration.zero) {
        _videoClock?.cancel();
        _videoClock = null;
      }
    });
  }

  static String _mmss(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Runs a write whose refusal is data, not a throw. Returns the reply, or
  /// null after showing the app's message for the refusal.
  Future<Map<String, dynamic>?> _send(
    Future<(Map<String, dynamic>?, Failure?)> call,
  ) async {
    try {
      final (data, failure) = await call;
      if (failure != null) {
        _error(failure);
        return null;
      }
      return data;
    } catch (error) {
      _error(error);
      return null;
    }
  }

  /// A missing part as the contract names it, in the student's language.
  String _missingLabel(String key) => switch (key) {
    'branch' => tr(context, 'centre', 'सेंटर'),
    'name' => tr(context, 'full name', 'पूरा नाम'),
    'date_of_birth' => tr(context, 'date of birth', 'जन्म तिथि'),
    'current_address' => tr(context, 'current address', 'वर्तमान पता'),
    'permanent_address' => tr(context, 'permanent address', 'स्थायी पता'),
    'father_name' => tr(context, "father's name", 'पिता का नाम'),
    'father_phone' => tr(context, "father's phone", 'पिता का फोन'),
    'id_type' => tr(context, 'ID type', 'पहचान का प्रकार'),
    'courses' => tr(context, 'course', 'कोर्स'),
    'video' => tr(context, 'undertaking video', 'वचन वीडियो'),
    'terms' => tr(context, 'terms', 'शर्तें'),
    'id_document' => tr(context, 'ID document', 'पहचान पत्र'),
    _ => key,
  };

  String _missingMessage(Iterable<String> missing) {
    final labels = missing.map(_missingLabel).toList();
    return tr(
      context,
      'Still needed: ${labels.join(', ')}.',
      'अभी बाकी: ${labels.join(', ')}।',
    );
  }

  Future<void> _applyReferral() async {
    final code = _referral.text.trim();
    if (code.isEmpty) return;
    final result = await _send(
      getIt<StudentApi>().tryPostJson('/v1/me/referral-code', {'code': code}),
    );
    if (result == null || !mounted) return;
    final applied = result['applied'] == true;
    setState(
      () => _discountPaise = (result['discount_paise'] as num?)?.toInt(),
    );
    _toast(
      applied
          ? tr(context, 'Referral code applied.', 'रेफ़रल कोड लागू हुआ।')
          : tr(
              context,
              'This code could not be applied.',
              'यह कोड लागू नहीं हो सका।',
            ),
    );
    // The server takes the discount off the registration's joining payment,
    // so read its new limits instead of subtracting here.
    if (applied && _registration != null) {
      await _rereadJoiningPayment(resetAmount: true);
    }
  }

  /// A field left blank is not sent at all. Sending `''` for an optional
  /// field fails the server's minLength/email/date rules, which made "Save and
  /// continue" answer 400 VALIDATION_FAILED.
  static String? _textOrNull(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phonePattern = RegExp(r'^[6-9][0-9]{9}$');
  static final _datePattern = RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$');

  /// The first field the contract would refuse, in the student's words.
  String? _validationError({
    required String? name,
    required String? email,
    required String? dob,
    required String? current,
    required String? permanent,
    required String? father,
    required String? fatherPhone,
  }) {
    if (_courses.isEmpty) {
      return tr(
        context,
        'Choose at least one course.',
        'कम से कम एक कोर्स चुनें।',
      );
    }
    if (_branchId == null) {
      return tr(context, 'Choose a centre.', 'एक सेंटर चुनें।');
    }
    if (name != null && (name.length < 2 || name.length > 120)) {
      return tr(
        context,
        'Enter your full name (at least 2 letters).',
        'अपना पूरा नाम भरें (कम से कम 2 अक्षर)।',
      );
    }
    if (email == null) {
      return tr(
        context,
        'Enter your email address (it is needed for class invites).',
        'अपना ईमेल पता भरें (क्लास निमंत्रण के लिए ज़रूरी है)।',
      );
    }
    if (!_emailPattern.hasMatch(email)) {
      return tr(context, 'Enter a valid email address.', 'सही ईमेल पता भरें।');
    }
    if (dob != null && !_datePattern.hasMatch(dob)) {
      return tr(
        context,
        'Pick your date of birth from the calendar.',
        'कैलेंडर से अपनी जन्म तिथि चुनें।',
      );
    }
    for (final address in [current, permanent]) {
      if (address != null && (address.length < 5 || address.length > 500)) {
        return tr(
          context,
          'Enter the full address (at least 5 characters).',
          'पूरा पता भरें (कम से कम 5 अक्षर)।',
        );
      }
    }
    if (father != null && (father.length < 2 || father.length > 120)) {
      return tr(
        context,
        "Enter your father's full name.",
        'अपने पिता का पूरा नाम भरें।',
      );
    }
    if (fatherPhone != null && !_phonePattern.hasMatch(fatherPhone)) {
      return tr(
        context,
        'Enter a 10-digit phone number starting with 6, 7, 8 or 9.',
        '6, 7, 8 या 9 से शुरू होने वाला 10 अंकों का फोन नंबर भरें।',
      );
    }
    return null;
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _textOrNull(_name);
    final email = _textOrNull(_email);
    final dobValue = _dobIso?.trim();
    final dob = dobValue == null || dobValue.isEmpty ? null : dobValue;
    final current = _textOrNull(_current);
    final permanent = _textOrNull(_permanent);
    final father = _textOrNull(_father);
    final fatherPhone = _textOrNull(_fatherPhone);
    final invalid = _validationError(
      name: name,
      email: email,
      dob: dob,
      current: current,
      permanent: permanent,
      father: father,
      fatherPhone: fatherPhone,
    );
    if (invalid != null) {
      _toast(invalid);
      return;
    }
    setState(() => _busy = true);
    final fields = RegistrationFields(
      branchId: _branchId,
      studentName: name,
      email: email,
      dateOfBirth: dob,
      currentAddress: current,
      permanentAddress: permanent,
      fatherName: father,
      fatherPhone: fatherPhone,
      idType: _idType,
      courseIds: _courses.isEmpty ? null : _courses.toList(),
    );
    try {
      final api = getIt<StudentApi>();
      final result = _registration == null
          ? await api.tryPostJson('/v1/me/registrations', fields.toJson())
          : await api.tryPutJson(
              '/v1/me/registrations/${_registration!.id}',
              fields.toJson(),
            );
      final failure = result.$2;
      if (failure != null) {
        _error(failure);
        return;
      }
      final json = result.$1;
      if (json == null) {
        _error(const UnknownFailure());
        return;
      }
      if (!mounted) return;
      setState(() => _applyRegistration(Registration.fromJson(json)));
      _toast(tr(context, 'Saved.', 'सहेज लिया।'));
    } catch (error) {
      _error(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _video(Undertaking undertaking, {required bool complete}) async {
    final registration = _registration;
    if (registration == null) return;
    if (complete && _videoLeft > Duration.zero) {
      _toast(
        tr(
          context,
          'Watch the full video first: ${_mmss(_videoLeft)} left.',
          'पहले पूरा वीडियो देखें: ${_mmss(_videoLeft)} बाकी।',
        ),
      );
      return;
    }
    final api = getIt<StudentApi>();
    final path = complete ? 'video-complete' : 'video-start';
    final result = await api.tryPostJson(
      '/v1/me/registrations/${registration.id}/$path',
      {},
    );
    final failure = result.$2;
    if (failure != null) {
      final details = failure.details;
      final secondsLeft = details is Map
          ? (details['seconds_left'] as num?)?.toInt()
          : null;
      if (failure.code == 'VIDEO_TOO_SOON' && secondsLeft != null) {
        if (!mounted) return;
        final left = Duration(seconds: secondsLeft > 0 ? secondsLeft : 0);
        _countdownVideo(left);
        _toast(
          tr(
            context,
            'Watch the full video first: ${_mmss(left)} left.',
            'पहले पूरा वीडियो देखें: ${_mmss(left)} बाकी।',
          ),
        );
        return;
      }
      _error(failure);
      return;
    }
    final json = result.$1;
    if (json == null || !mounted) return;
    setState(() => _applyRegistration(Registration.fromJson(json)));
  }

  Future<void> _acceptTerms() async {
    final registration = _registration;
    if (registration == null) return;
    final json = await _send(
      getIt<StudentApi>().tryPutJson(
        '/v1/me/registrations/${registration.id}/terms',
        {'accepted': _terms.toList()},
      ),
    );
    if (json == null || !mounted) return;
    setState(() {
      _applyRegistration(Registration.fromJson(json));
      _termsLoaded = true;
    });
  }

  Future<void> _uploadId() async {
    final registration = _registration;
    if (registration == null) return;
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    final path = picked?.files.single.path;
    if (path == null) return;
    final (json, failure) = await getIt<StudentApi>().tryUploadMultipart(
      path: '/v1/me/registrations/${registration.id}/id-document',
      fields: {'id_type': _idType, 'id_last4': _idLast4.text.trim()},
      filePath: path,
    );
    if (!mounted) return;
    if (failure != null) {
      _error(failure);
      return;
    }
    if (json != null) {
      setState(() => _applyRegistration(Registration.fromJson(json)));
    }
  }

  Future<void> _submit() async {
    final registration = _registration;
    if (registration == null) return;
    if (_textOrNull(_email) == null) {
      _toast(
        tr(
          context,
          'Enter your email address (it is needed for class invites).',
          'अपना ईमेल पता भरें (क्लास निमंत्रण के लिए ज़रूरी है)।',
        ),
      );
      return;
    }
    // The server checks every part again; don't throw its 422 at the
    // debugger. Say what is still missing instead.
    if (registration.missing.isNotEmpty) {
      _toast(_missingMessage(registration.missing));
      return;
    }
    final json = await _send(
      getIt<StudentApi>().tryPostJson(
        '/v1/me/registrations/${registration.id}/submit',
        {},
      ),
    );
    if (json == null || !mounted) return;
    setState(() => _applyRegistration(Registration.fromJson(json)));
    if (_offersJoiningPayment(_registration) && _payTerms == null) {
      await _readPaymentTerms();
    }
  }

  Future<void> _pay() async {
    if (_paying) return;
    final registration = _registration;
    final payment = registration?.joiningPayment;
    final terms = _payTerms;
    if (registration == null || payment == null || terms == null) return;
    if (!_nonRefundableAccepted) {
      _toast(
        tr(
          context,
          'Tick the non-refundable payment line before paying.',
          'भुगतान से पहले गैर-वापसी वाली भुगतान पंक्ति पर टिक करें।',
        ),
      );
      return;
    }
    if (!payment.canPay) {
      _toast(_noPaymentLine(payment));
      return;
    }
    final amountPaise = _paiseFromRupees(_payAmount.text);
    if (amountPaise == null ||
        amountPaise < payment.minPaise ||
        amountPaise > payment.payablePaise) {
      _toast(
        tr(
          context,
          'Enter an amount between ${money(payment.minPaise)} and ${money(payment.payablePaise)}.',
          '${money(payment.minPaise)} से ${money(payment.payablePaise)} के बीच राशि भरें।',
        ),
      );
      return;
    }
    setState(() => _paying = true);
    try {
      final api = getIt<StudentApi>();
      final orderResult = await api.tryPostJson('/v1/me/payment-orders', {
        'purpose': 'joining',
        'amount_paise': amountPaise,
        'accept_non_refundable': true,
        'text_version': terms.version,
      });
      final failure = orderResult.$2;
      if (failure != null) {
        if (!mounted) return;
        if (failure.code == 'MODULE_OFF' || failure.code == 'NOT_READY') {
          // The payments module is not open yet. Do not offer a button that
          // can only answer 503; say what happens next instead.
          setState(() => _paymentsOff = true);
          _toast(
            tr(
              context,
              'Payments are not open yet. Your centre will confirm your admission.',
              'भुगतान अभी खुला नहीं है। आपका सेंटर आपके एडमिशन की पुष्टि करेगा।',
            ),
          );
          return;
        }
        final refusal = PaymentRefusal.line(context, failure);
        if (refusal == null) {
          _error(failure);
          return;
        }
        _toast(refusal);
        switch (failure.code) {
          case PaymentRefusal.acceptanceRequired:
            // The terms changed: show the new text and ask for a new tick.
            setState(() => _nonRefundableAccepted = false);
            await _readPaymentTerms();
          case PaymentRefusal.amountAboveDue:
            await _rereadJoiningPayment(resetAmount: true);
          default:
            await _rereadJoiningPayment();
        }
        return;
      }
      final order = orderResult.$1;
      if (order == null) {
        _error(const UnknownFailure());
        return;
      }
      if (!mounted) return;
      if (order['mode'] == 'dry_run') {
        _toast(
          tr(
            context,
            'Payment is not live yet. Your centre will confirm it.',
            'भुगतान अभी लाइव नहीं है। आपका सेंटर पुष्टि करेगा।',
          ),
        );
        return;
      }
      final checkout = order['checkout'];
      if (checkout is! Map) {
        _toast(
          tr(
            context,
            'Payment could not start. Try again.',
            'भुगतान शुरू नहीं हो सका। फिर कोशिश करें।',
          ),
        );
        return;
      }
      final result = await RazorpayCheckout.open(
        Map<String, dynamic>.from(checkout),
      );
      if (!mounted) return;
      switch (result) {
        case CheckoutResult.paid:
          final reply = await api.tryGetJson(
            '/v1/me/payment-orders/${order['id']}',
          );
          if (!mounted || reply == null) return;
          _toast(
            reply['paid'] == true
                ? tr(
                    context,
                    'Payment received. Your receipt is in Fees.',
                    'भुगतान मिल गया। रसीद फीस में है।',
                  )
                : tr(
                    context,
                    'Payment received. It shows once the bank confirms it.',
                    'भुगतान मिल गया। बैंक की पुष्टि पर दिखेगा।',
                  ),
          );
          setState(() {
            _future = _load().observed();
          });
        case CheckoutResult.cancelled:
          _toast(tr(context, 'Payment cancelled.', 'भुगतान रद्द हुआ।'));
        case CheckoutResult.failed:
        case CheckoutResult.unavailable:
          _toast(
            tr(
              context,
              'Payment did not complete. Try again.',
              'भुगतान पूरा नहीं हुआ। फिर कोशिश करें।',
            ),
          );
      }
    } catch (error) {
      _error(error);
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<void> _chooseBatch(BatchOption batch) async {
    final json = await _send(
      getIt<StudentApi>().tryPostJson('/v1/me/batch-choices', {
        'batch_id': batch.batchId,
        'course_id': batch.courseId,
      }),
    );
    if (json == null || !mounted) return;
    final state = json['state'];
    _toast(
      state == 'recorded_dry_run'
          ? tr(
              context,
              'Choice recorded; the centre will confirm it.',
              'चुनाव दर्ज हुआ; सेंटर पुष्टि करेगा।',
            )
          : tr(context, 'Seat taken.', 'सीट ले ली।'),
    );
  }

  Future<void> _shareUndertaking() async {
    final registration = _registration;
    if (registration == null) return;
    final (json, failure) = await getIt<StudentApi>().tryGetJsonResult(
      '/v1/me/registrations/${registration.id}/undertaking',
    );
    if (!mounted) return;
    if (failure != null || json == null) {
      _error(failure ?? const UnknownFailure());
      return;
    }
    final base64 = '${json['pdf_base64'] ?? ''}';
    if (base64.isEmpty) return;
    final dir = await getTemporaryDirectory();
    final name = '${json['filename'] ?? 'undertaking.pdf'}';
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(base64Decode(base64), flush: true);
    if (!mounted) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: tr(context, 'RVM undertaking', 'RVM वचन'),
      ),
    );
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _error(Object error) {
    if (!mounted) return;
    final failure = error is Failure ? error : const UnknownFailure();
    _toast(_failureMessage(failure));
  }

  /// The app's own line, or the field names the server refused when it sent
  /// them. Only paths are read from `details`; values are never shown.
  String _failureMessage(Failure failure) {
    final details = failure.details;
    if (details is Map && details['missing'] is List) {
      final missing = [for (final part in details['missing'] as List) '$part'];
      if (missing.isNotEmpty) return _missingMessage(missing);
    }
    if (failure.code == 'VIDEO_TOO_SOON' &&
        details is Map &&
        details['seconds_left'] is num) {
      final left = Duration(seconds: (details['seconds_left'] as num).toInt());
      return tr(
        context,
        'Watch the full video first: ${_mmss(left)} left.',
        'पहले पूरा वीडियो देखें: ${_mmss(left)} बाकी।',
      );
    }
    if (details is Map && details['issues'] is List) {
      final fields = <String>{
        for (final issue in details['issues'] as List)
          if (issue is Map && issue['path'] is String) issue['path'] as String,
      };
      if (fields.isNotEmpty) {
        return tr(
          context,
          'Check these details: ${fields.join(', ')}.',
          'इन जानकारियों को जाँचें: ${fields.join(', ')}।',
        );
      }
    }
    return failureLine(failure, context.l10n);
  }

  @override
  Widget build(BuildContext context) {
    return SecureScreen(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'Join RVM', 'RVM से जुड़ें'))),
        body:
            FutureBuilder<
              (
                List<JoiningCourse>,
                Undertaking,
                Registration?,
                List<Branch>,
                List<BatchOption>,
              )
            >(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SkeletonList(count: 4);
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  return StudentErrorState(
                    failure: error is Failure ? error : const UnknownFailure(),
                    onRetry: () => setState(() {
                      _future = _load().observed();
                    }),
                  );
                }
                final (courses, undertaking, _, branches, batches) =
                    snapshot.data!;
                final registration = _registration;
                Branch? selectedBranch;
                for (final branch in branches) {
                  if (branch.id == _branchId) selectedBranch = branch;
                }
                return ListView(
                  padding: const EdgeInsets.all(RvmSpacing.lg),
                  children: [
                    Text(
                      tr(context, 'Referral code', 'रेफ़रल कोड'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _referral,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              hintText: tr(
                                context,
                                'A friend\'s code',
                                'किसी मित्र का कोड',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _applyReferral,
                          // The button theme's minimum width is infinite, which
                          // is invalid beside the Expanded text field. Beside
                          // another control a pill keeps 8 either side
                          // (rvm-ds@1 `.hstack > .btn`), so it fits a narrow
                          // phone at large text.
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: RvmSpacing.sm,
                            ),
                          ),
                          child: Text(tr(context, 'Apply', 'लागू करें')),
                        ),
                      ],
                    ),
                    if (_discountPaise != null) ...[
                      const SizedBox(height: RvmSpacing.sm),
                      StudentNote(
                        '${tr(context, 'Discount', 'छूट')}: ${money(_discountPaise!)}',
                        tone: StudentNoteTone.good,
                      ),
                    ],
                    const SizedBox(height: RvmSpacing.md),
                    if (registration == null) ...[
                      Text(
                        tr(context, 'Choose a course', 'कोर्स चुनें'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final course in courses)
                        CheckboxListTile(
                          value: _courses.contains(course.id),
                          title: Text(course.name),
                          subtitle: Text(money(course.pricePaise)),
                          onChanged: (on) => setState(() {
                            if (on == true) {
                              _courses.add(course.id);
                            } else {
                              _courses.remove(course.id);
                            }
                          }),
                        ),
                      DropdownButtonFormField<int>(
                        initialValue: _branchId,
                        decoration: InputDecoration(
                          labelText: tr(context, 'Centre', 'सेंटर'),
                        ),
                        items: [
                          for (final branch in branches)
                            DropdownMenuItem(
                              value: branch.id,
                              child: Text(branch.name),
                            ),
                        ],
                        onChanged: (value) => setState(() => _branchId = value),
                      ),
                      if (selectedBranch?.phoneUri != null)
                        TextButton.icon(
                          onPressed: () => launchUrl(selectedBranch!.phoneUri!),
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: Text(
                            tr(context, 'Call the centre', 'सेंटर को कॉल करें'),
                          ),
                        ),
                      const SizedBox(height: RvmSpacing.sm),
                      _field(_name, tr(context, 'Full name', 'पूरा नाम')),
                      _field(_email, tr(context, 'Email', 'ईमेल')),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: _dob,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: tr(
                              context,
                              'Date of birth',
                              'जन्म तिथि',
                            ),
                            suffixIcon: const Icon(
                              Icons.calendar_month_rounded,
                            ),
                          ),
                          onTap: _pickDob,
                        ),
                      ),
                      _field(
                        _current,
                        tr(context, 'Current address', 'वर्तमान पता'),
                      ),
                      _field(
                        _permanent,
                        tr(context, 'Permanent address', 'स्थायी पता'),
                      ),
                      _field(
                        _father,
                        tr(context, "Father's name", 'पिता का नाम'),
                      ),
                      _field(
                        _fatherPhone,
                        tr(context, "Father's phone", 'पिता का फोन'),
                      ),
                      // The form's one main action (before there is a
                      // registration, nothing else here wears the fade).
                      StudentFadeButton(
                        onPressed: _courses.isEmpty ? null : _save,
                        busy: _busy,
                        child: Text(
                          tr(
                            context,
                            'Save and continue',
                            'सहेजें और आगे बढ़ें',
                          ),
                        ),
                      ),
                    ] else ...[
                      Text(
                        tr(context, 'Undertaking', 'वचन'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextButton.icon(
                        onPressed: () => launchUrl(undertaking.videoUri),
                        icon: const Icon(Icons.play_circle_outline_rounded),
                        label: Text(
                          tr(context, 'Watch the video', 'वीडियो देखें'),
                        ),
                      ),
                      Row(
                        children: [
                          // The button theme sets an infinite minimum width, so
                          // a button in a Row must be given a bounded share.
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  _video(undertaking, complete: false),
                              child: Text(
                                tr(context, 'Video started', 'वीडियो शुरू'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed:
                                  registration.videoStartedAt == null ||
                                      registration.videoCompletedAt != null ||
                                      _videoLeft > Duration.zero
                                  ? null
                                  : () => _video(undertaking, complete: true),
                              child: Text(
                                tr(context, 'Video finished', 'वीडियो पूरा'),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_videoLeft > Duration.zero)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: StudentNote(
                            tr(
                              context,
                              'Watch the full video: ${_mmss(_videoLeft)} left.',
                              'पूरा वीडियो देखें: ${_mmss(_videoLeft)} बाकी।',
                            ),
                          ),
                        ),
                      for (final term in undertaking.terms)
                        CheckboxListTile(
                          value: _terms.contains(term.key),
                          title: Text(term.text),
                          onChanged: (on) => setState(() {
                            if (on == true) {
                              _terms.add(term.key);
                            } else {
                              _terms.remove(term.key);
                            }
                          }),
                        ),
                      FilledButton(
                        onPressed: _termsLoaded ? null : _acceptTerms,
                        child: Text(
                          tr(context, 'Accept terms', 'शर्तें स्वीकारें'),
                        ),
                      ),
                      const SizedBox(height: RvmSpacing.md),
                      Text(
                        tr(context, 'ID document', 'पहचान पत्र'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _idType,
                        decoration: InputDecoration(
                          labelText: tr(context, 'ID type', 'पहचान का प्रकार'),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'aadhaar',
                            child: Text('Aadhaar'),
                          ),
                          DropdownMenuItem(value: 'pan', child: Text('PAN')),
                          DropdownMenuItem(
                            value: 'voter_id',
                            child: Text('Voter ID'),
                          ),
                          DropdownMenuItem(
                            value: 'driving_licence',
                            child: Text('Driving licence'),
                          ),
                          DropdownMenuItem(
                            value: 'passport',
                            child: Text('Passport'),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _idType = value ?? 'aadhaar'),
                      ),
                      _field(
                        _idLast4,
                        tr(
                          context,
                          'Last 4 characters of the ID',
                          'पहचान के अंतिम 4 अक्षर',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _uploadId,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(
                          tr(context, 'Upload ID', 'पहचान अपलोड करें'),
                        ),
                      ),
                      const SizedBox(height: RvmSpacing.md),
                      if (registration.missing.isNotEmpty) ...[
                        StudentNote(_missingMessage(registration.missing)),
                        const SizedBox(height: RvmSpacing.sm),
                      ],
                      FilledButton(
                        onPressed:
                            registration.submitted ||
                                registration.missing.isNotEmpty
                            ? null
                            : _submit,
                        child: Text(tr(context, 'Submit', 'जमा करें')),
                      ),
                      if (registration.submitted) ...[
                        const SizedBox(height: RvmSpacing.md),
                        TextButton.icon(
                          onPressed: _shareUndertaking,
                          icon: const Icon(Icons.description_outlined),
                          label: Text(
                            tr(
                              context,
                              'Signed undertaking (PDF)',
                              'हस्ताक्षरित वचन (PDF)',
                            ),
                          ),
                        ),
                        ..._joiningPayment(registration),
                        if (batches.isNotEmpty) ...[
                          const SizedBox(height: RvmSpacing.md),
                          Text(
                            tr(context, 'Choose a batch', 'बैच चुनें'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          for (final batch in batches)
                            ModuleCard(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(batch.courseName),
                                        Text(
                                          '${dateText(batch.startDate)} · ${batch.startTime ?? ''}–${batch.endTime ?? ''}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => _chooseBatch(batch),
                                    child: Text(tr(context, 'Choose', 'चुनें')),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ],
                  ],
                );
              },
            ),
      ),
    );
  }

  /// The joining payment, from the server's `joining_payment` and payment
  /// terms only: the total, the referral discount the server took off, the
  /// amount from `min_paise` to `payable_paise`, the server's terms text
  /// beside the tick, and Pay.
  List<Widget> _joiningPayment(Registration registration) {
    if (!registration.submitted) return const [];
    final payment = registration.joiningPayment;
    if (payment == null) {
      // Null once the account has an admission: the fee is on Fees now. The
      // server says so as soon as the account is linked to an admission
      // ("I have already paid"), while this registration can still read
      // 'submitted' (Scheduler_Backend `student/routes/joining.js`,
      // `joiningPayment`), so not only for an 'admitted' one.
      return [
        Text(
          tr(
            context,
            'Your fees are now on the Fees screen.',
            'आपकी फीस अब फीस स्क्रीन पर है।',
          ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => context.push(Routes.fees),
            child: Text(tr(context, 'Open Fees', 'फीस खोलें')),
          ),
        ),
      ];
    }
    final textTheme = Theme.of(context).textTheme;
    final terms = _payTerms;
    final termsFailure = _payTermsFailure;
    return [
      Text(
        '${tr(context, 'Total', 'कुल')}: ${money(registration.totalPaise)}',
        style: textTheme.titleMedium,
      ),
      if (payment.referralDiscountPaise > 0) ...[
        const SizedBox(height: RvmSpacing.sm),
        StudentNote(
          '${tr(context, 'Referral discount', 'रेफ़रल छूट')}: ${money(payment.referralDiscountPaise)}',
          tone: StudentNoteTone.good,
        ),
      ],
      const SizedBox(height: RvmSpacing.sm),
      if (!payment.canPay)
        Text(_noPaymentLine(payment), style: textTheme.bodyMedium)
      else if (_paymentsOff)
        StudentNote(
          tr(
            context,
            'Payments are not open yet. Your centre will confirm your admission.',
            'भुगतान अभी खुला नहीं है। आपका सेंटर आपके एडमिशन की पुष्टि करेगा।',
          ),
        )
      else ...[
        TextField(
          controller: _payAmount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: tr(context, 'Amount to pay (₹)', 'भुगतान राशि (₹)'),
            helperText: tr(
              context,
              'Minimum ${money(payment.minPaise)}, up to ${money(payment.payablePaise)}.',
              'कम से कम ${money(payment.minPaise)}, अधिकतम ${money(payment.payablePaise)}।',
            ),
            helperMaxLines: 3,
          ),
        ),
        if (terms != null) ...[
          CheckboxListTile(
            value: _nonRefundableAccepted,
            onChanged: (value) =>
                setState(() => _nonRefundableAccepted = value ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(terms.text, style: textTheme.bodySmall),
          ),
          // Once the registration is submitted, paying is the one main
          // action: Save and continue is gone and Submit is done, so this
          // is the only fade on screen.
          StudentFadeButton(
            onPressed: _nonRefundableAccepted ? _pay : null,
            busy: _paying,
            child: Text(tr(context, 'Pay', 'भुगतान')),
          ),
        ] else if (_payTermsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: RvmSpacing.sm),
            child: ShimmerBox(height: 48, radius: 8),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.only(top: RvmSpacing.sm),
            child: Text(
              termsFailure == null
                  ? tr(
                      context,
                      'The payment terms could not be loaded.',
                      'भुगतान की शर्तें लोड नहीं हो सकीं।',
                    )
                  : failureLine(termsFailure, context.l10n),
              style: textTheme.bodyMedium,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _readPaymentTerms,
              child: Text(context.l10n.retry),
            ),
          ),
        ],
      ],
    ];
  }

  Widget _field(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
    ),
  );
}
