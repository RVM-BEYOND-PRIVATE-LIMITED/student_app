import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/async/observed_future.dart';
import '../../core/payments/razorpay_checkout.dart';
import '../../core/api/student_api.dart';
import '../../core/security/secure_screen.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/date_field.dart';
import '../../widgets/states.dart';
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
  int? _discountPaise;
  int? _videoSeconds;
  Duration _videoLeft = Duration.zero;
  Timer? _videoClock;
  bool _paymentsOff = false;
  final _payAmount = TextEditingController();
  bool _nonRefundableAccepted = false;
  bool _amountInitialized = false;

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
    return (courses, undertaking, registration, branches, batches);
  }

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
    if (!_amountInitialized) {
      final payable = registration.totalPaise - (_discountPaise ?? 0);
      _payAmount.text =
          ((payable > 0 ? payable : registration.totalPaise) / 100)
              .round()
              .toString();
      _amountInitialized = true;
    }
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
    final discount = (result['discount_paise'] as num?)?.toInt();
    setState(() => _discountPaise = discount);
    final total = _registration?.totalPaise;
    if (total != null && discount != null) {
      final payable = (total - discount).clamp(0, total).toInt();
      _payAmount.text = (payable / 100).round().toString();
      _amountInitialized = true;
    }
    _toast(
      result['applied'] == true
          ? tr(context, 'Referral code applied.', 'रेफ़रल कोड लागू हुआ।')
          : tr(
              context,
              'This code could not be applied.',
              'यह कोड लागू नहीं हो सका।',
            ),
    );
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
  }

  Future<void> _pay() async {
    final registration = _registration;
    if (registration == null) return;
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
    final maxPaise = (registration.totalPaise - (_discountPaise ?? 0))
        .clamp(0, registration.totalPaise)
        .toInt();
    if (maxPaise < 1) {
      _toast(tr(context, 'No amount is due.', 'कोई राशि बाकी नहीं है।'));
      return;
    }
    final minPaise = maxPaise < 100000 ? maxPaise : 100000;
    final rupees = int.tryParse(_payAmount.text.trim());
    final amountPaise = (rupees ?? 0) * 100;
    if (amountPaise < minPaise || amountPaise > maxPaise) {
      _toast(
        tr(
          context,
          'Enter an amount between ₹${(minPaise / 100).round()} and ₹${(maxPaise / 100).round()}.',
          '₹${(minPaise / 100).round()} से ₹${(maxPaise / 100).round()} के बीच राशि भरें।',
        ),
      );
      return;
    }
    try {
      final api = getIt<StudentApi>();
      final orderResult = await api.tryPostJson('/v1/me/payment-orders', {
        'purpose': 'joining',
        'amount_paise': amountPaise,
        'accept_non_refundable': true,
        'text_version': 1,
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
        _error(failure);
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
                final maxPayPaise = registration == null
                    ? 0
                    : (registration.totalPaise - (_discountPaise ?? 0))
                          .clamp(0, registration.totalPaise)
                          .toInt();
                final minPayPaise = maxPayPaise == 0
                    ? 0
                    : (maxPayPaise < 100000 ? maxPayPaise : 100000);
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
                          // is invalid beside the Expanded text field.
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          child: Text(tr(context, 'Apply', 'लागू करें')),
                        ),
                      ],
                    ),
                    if (_discountPaise != null)
                      Text(
                        '${tr(context, 'Discount', 'छूट')}: ${money(_discountPaise!)}',
                        style: TextStyle(color: context.palette.success),
                      ),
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
                      FilledButton(
                        onPressed: _busy || _courses.isEmpty ? null : _save,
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
                          child: Text(
                            tr(
                              context,
                              'Watch the full video: ${_mmss(_videoLeft)} left.',
                              'पूरा वीडियो देखें: ${_mmss(_videoLeft)} बाकी।',
                            ),
                            style: TextStyle(color: context.palette.warning),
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
                      if (registration.missing.isNotEmpty)
                        Text(
                          _missingMessage(registration.missing),
                          style: TextStyle(color: context.palette.warning),
                        ),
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
                        Text(
                          '${tr(context, 'Total', 'कुल')}: ${money(registration.totalPaise)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (_discountPaise != null)
                          Text(
                            '${tr(context, 'Referral discount', 'रेफ़रल छूट')}: ${money(_discountPaise!)}',
                            style: TextStyle(color: context.palette.success),
                          ),
                        const SizedBox(height: RvmSpacing.sm),
                        TextField(
                          controller: _payAmount,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr(
                              context,
                              'Amount to pay (₹)',
                              'भुगतान राशि (₹)',
                            ),
                            helperText: tr(
                              context,
                              'Minimum ₹${(minPayPaise / 100).round()}, up to ₹${(maxPayPaise / 100).round()}.',
                              'कम से कम ₹${(minPayPaise / 100).round()}, अधिकतम ₹${(maxPayPaise / 100).round()}।',
                            ),
                          ),
                        ),
                        CheckboxListTile(
                          value: _nonRefundableAccepted,
                          onChanged: (value) => setState(
                            () => _nonRefundableAccepted = value ?? false,
                          ),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            tr(
                              context,
                              'Every payment is part of the course fee and is non-refundable and non-transferable in every case.',
                              'हर भुगतान कोर्स फ़ीस का हिस्सा है और किसी भी स्थिति में वापस नहीं होगा और न ही हस्तांतरित होगा।',
                            ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        if (_paymentsOff)
                          Text(
                            tr(
                              context,
                              'Payments are not open yet. Your centre will confirm your admission.',
                              'भुगतान अभी खुला नहीं है। आपका सेंटर आपके एडमिशन की पुष्टि करेगा।',
                            ),
                            style: TextStyle(color: context.palette.warning),
                          )
                        else
                          FilledButton(
                            onPressed: _nonRefundableAccepted ? _pay : null,
                            child: Text(tr(context, 'Pay', 'भुगतान')),
                          ),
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

  Widget _field(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
    ),
  );
}
