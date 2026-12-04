/// The Student API's replies, as `packages/openapi/openapi.yaml` (0.1.0)
/// defines them. Nothing here is private to this app: the contract is the
/// source of truth, and every field is read from the server's reply.
library;

/// A decoded JSON object, or an empty one when the reply is not an object.
Map<String, dynamic> asMap(Object? value) =>
    value is Map<String, dynamic> ? value : <String, dynamic>{};

List<dynamic> asList(Object? value) =>
    value is List<dynamic> ? value : const [];

String asString(Object? value, [String fallback = '']) =>
    value is String ? value : fallback;

String? asStringOrNull(Object? value) => value is String ? value : null;

int asInt(Object? value, [int fallback = 0]) =>
    value is num ? value.toInt() : int.tryParse('${value ?? ''}') ?? fallback;

bool asBool(Object? value, [bool fallback = false]) =>
    value is bool ? value : fallback;

DateTime? asDateOrNull(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// `/v1/config`.
class StudentConfig {
  const StudentConfig({
    required this.minSupportedVersion,
    required this.latestVersion,
    required this.storeUrl,
    required this.maintenanceActive,
    required this.maintenanceMessage,
    required this.jobsHeader,
    this.passwordSignIn = false,
  });

  factory StudentConfig.fromJson(Map<String, dynamic> json) {
    final maintenance = asMap(json['maintenance']);
    return StudentConfig(
      minSupportedVersion: asString(json['min_supported_version']),
      latestVersion: asString(json['latest_version']),
      storeUrl: asStringOrNull(json['store_url']),
      maintenanceActive: asBool(maintenance['active']),
      maintenanceMessage: asStringOrNull(maintenance['message']),
      jobsHeader: JobsHeader.fromJson(asMap(json['jobs_header'])),
      passwordSignIn: asBool(json['password_sign_in']),
    );
  }

  final String minSupportedVersion;
  final String latestVersion;
  final String? storeUrl;
  final bool maintenanceActive;
  final String? maintenanceMessage;
  final JobsHeader jobsHeader;

  /// Contract 0.46.0: true when students may sign in with a password, so the
  /// sign-in screen opens on the password form. False (and absent from an
  /// older server) keeps today's SMS code sign-in only.
  final bool passwordSignIn;
}

/// The strip above the Jobs tab, set on the server.
class JobsHeader {
  const JobsHeader({
    required this.title,
    required this.subtitle,
    required this.logos,
  });

  factory JobsHeader.fromJson(Map<String, dynamic> json) => JobsHeader(
    title: asString(json['title']),
    subtitle: asStringOrNull(json['subtitle']),
    logos: [
      for (final logo in asList(json['logos'])) JobLogo.fromJson(asMap(logo)),
    ],
  );

  final String title;
  final String? subtitle;
  final List<JobLogo> logos;
}

class JobLogo {
  const JobLogo({required this.key, required this.url});

  factory JobLogo.fromJson(Map<String, dynamic> json) =>
      JobLogo(key: asString(json['key']), url: asString(json['url']));

  final String key;
  final String url;

  Uri? get uri => Uri.tryParse(url);
}

/// `/v1/auth/otp/request` and `/v1/auth/otp/resend`.
class OtpChallenge {
  const OtpChallenge({
    required this.challengeId,
    required this.channel,
    required this.expiresAt,
    required this.resendAvailableAt,
    this.pilot = false,
    this.smsFallbackAt,
  });

  factory OtpChallenge.fromJson(Map<String, dynamic> json) => OtpChallenge(
    challengeId: asString(json['challenge_id']),
    channel: asString(json['channel'], 'sms'),
    expiresAt: asDateOrNull(json['expires_at']),
    resendAvailableAt: asDateOrNull(json['resend_available_at']),
    pilot: asBool(json['pilot']),
    smsFallbackAt: asDateOrNull(json['sms_fallback_at']),
  );

  final String challengeId;
  final String channel;
  final DateTime? expiresAt;
  final DateTime? resendAvailableAt;

  /// Contract 0.30.0 (Scheduler_Backend #570): true while the app is open only
  /// to a pilot list. The reply is then the same for every number, whether a
  /// code was sent or not, so the screen must not say "we sent a code".
  final bool pilot;

  /// Contract 0.30.0 (Scheduler_Backend #203): when the code went on WhatsApp
  /// and the automatic SMS fallback is on, the time the same code goes by SMS
  /// unless WhatsApp has confirmed delivery. Null otherwise.
  final DateTime? smsFallbackAt;

  bool get byWhatsApp => channel == 'whatsapp';
}

/// `/v1/auth/otp/verify`.
class SignedIn {
  const SignedIn({
    required this.tokens,
    required this.account,
    required this.created,
  });

  factory SignedIn.fromJson(Map<String, dynamic> json) => SignedIn(
    tokens: TokenPair.fromJson(asMap(json['tokens'])),
    account: StudentAccount.fromJson(asMap(json['account'])),
    created: asBool(json['created']),
  );

  final TokenPair tokens;
  final StudentAccount account;
  final bool created;
}

class TokenPair {
  const TokenPair({
    required this.accessToken,
    required this.refreshToken,
    required this.sessionId,
  });

  factory TokenPair.fromJson(Map<String, dynamic> json) => TokenPair(
    accessToken: asString(json['access_token']),
    refreshToken: asString(json['refresh_token']),
    sessionId: asString(json['session_id']),
  );

  final String accessToken;
  final String refreshToken;
  final String sessionId;

  bool get hasRefreshToken => refreshToken.isNotEmpty;
}

/// `Me`: the signed-in student.
class StudentAccount {
  const StudentAccount({
    required this.id,
    required this.phoneMasked,
    required this.language,
    required this.stage,
    required this.feeFullyPaid,
    required this.isAlumni,
    required this.linkState,
    required this.ageConfirmed,
    required this.requiredConsentGiven,
    required this.placementPrompts,
    required this.consentRequests,
    this.signIn,
  });

  factory StudentAccount.fromJson(Map<String, dynamic> json) {
    final onboarding = asMap(json['onboarding']);
    final counts = asMap(json['counts']);
    final signIn = json['sign_in'];
    return StudentAccount(
      id: asString(json['id']),
      phoneMasked: asString(json['phone_masked']),
      language: asString(json['language'], 'en'),
      stage: StudentStage.fromWire(asString(json['stage'])),
      feeFullyPaid: asBool(json['fee_fully_paid']),
      isAlumni: asBool(json['is_alumni']),
      linkState: LinkState.fromWire(asString(json['link_state'])),
      ageConfirmed: asBool(onboarding['age_confirmed']),
      requiredConsentGiven: asBool(onboarding['required_consent_given']),
      placementPrompts: asInt(counts['placement_prompts']),
      consentRequests: asInt(counts['consent_requests']),
      signIn: signIn is Map<String, dynamic>
          ? SignInFacts.fromJson(signIn)
          : null,
    );
  }

  final String id;
  final String phoneMasked;
  final String language;
  final StudentStage stage;
  final bool feeFullyPaid;
  final bool isAlumni;
  final LinkState linkState;
  final bool ageConfirmed;
  final bool requiredConsentGiven;
  final int placementPrompts;
  final int consentRequests;

  /// Contract 0.46.0 `Me.sign_in`: the password and the username. Null while
  /// the server's password switch is closed to this student (or from an
  /// older server): then the app shows no password screen or setting.
  final SignInFacts? signIn;

  bool get onboardingComplete => ageConfirmed && requiredConsentGiven;

  /// The same account with [signIn] in place of its own, for a change the
  /// app made itself (a password or username saved) before the next read.
  StudentAccount withSignIn(SignInFacts signIn) => StudentAccount(
    id: id,
    phoneMasked: phoneMasked,
    language: language,
    stage: stage,
    feeFullyPaid: feeFullyPaid,
    isAlumni: isAlumni,
    linkState: linkState,
    ageConfirmed: ageConfirmed,
    requiredConsentGiven: requiredConsentGiven,
    placementPrompts: placementPrompts,
    consentRequests: consentRequests,
    signIn: signIn,
  );
}

/// `MeSignIn` (contract 0.46.0): how this student signs in.
class SignInFacts {
  const SignInFacts({
    this.passwordSet = false,
    this.username,
    this.needsPassword = false,
    this.passkeys = 0,
  });

  factory SignInFacts.fromJson(Map<String, dynamic> json) => SignInFacts(
    passwordSet: asBool(json['password_set']),
    username: asStringOrNull(json['username']),
    needsPassword: asBool(json['needs_password']),
    passkeys: asInt(json['passkeys']),
  );

  final bool passwordSet;

  /// The username the student chose (lower case), or null.
  final String? username;

  /// True when the student must create a password before anything else (the
  /// first sign-in with a code, while the switch is open).
  final bool needsPassword;

  /// Fingerprint/face keys saved in the web version; the app has none.
  final int passkeys;

  SignInFacts copyWith({
    bool? passwordSet,
    String? username,
    bool? needsPassword,
  }) => SignInFacts(
    passwordSet: passwordSet ?? this.passwordSet,
    username: username ?? this.username,
    needsPassword: needsPassword ?? this.needsPassword,
    passkeys: passkeys,
  );
}

/// `PUT /v1/me/password`'s reply.
class PasswordChanged {
  const PasswordChanged({required this.changed, required this.otherSessionsEnded});

  factory PasswordChanged.fromJson(Map<String, dynamic> json) =>
      PasswordChanged(
        changed: asBool(json['changed']),
        otherSessionsEnded: asInt(json['other_sessions_ended']),
      );

  /// True when a password was replaced (false the first time one is set).
  final bool changed;

  /// The other sessions the change signed out (the web version, say).
  final int otherSessionsEnded;
}

/// The theme a student picks, or System to follow the phone (Scheduler_Backend #450).
enum ThemeChoice {
  light,
  dark,
  system;

  static ThemeChoice fromWire(String value) => switch (value) {
    'dark' => ThemeChoice.dark,
    'system' => ThemeChoice.system,
    _ => ThemeChoice.light,
  };
}

/// `GET` and `PUT /v1/me/preferences`.
class ThemePreference {
  const ThemePreference({required this.theme, required this.themeOpen});

  factory ThemePreference.fromJson(Map<String, dynamic> json) =>
      ThemePreference(
        theme: ThemeChoice.fromWire(asString(json['theme'], 'light')),
        themeOpen: asBool(json['theme_open']),
      );

  final ThemeChoice theme;

  /// Whether the `theme` switch is open to this student. Closed or unknown
  /// keeps the app on Light.
  final bool themeOpen;
}

enum StudentStage {
  visitor,
  registered,
  fullyPaid,
  alumni;

  static StudentStage fromWire(String value) => switch (value) {
    'registered' => StudentStage.registered,
    'fully_paid' => StudentStage.fullyPaid,
    'alumni' => StudentStage.alumni,
    _ => StudentStage.visitor,
  };
}

enum LinkState {
  unlinked,
  requested,
  linked;

  static LinkState fromWire(String value) => switch (value) {
    'requested' => LinkState.requested,
    'linked' => LinkState.linked,
    _ => LinkState.unlinked,
  };
}

/// `/v1/branches`.
class Branch {
  const Branch({
    required this.id,
    required this.name,
    required this.callNumber,
  });

  factory Branch.fromJson(Map<String, dynamic> json) => Branch(
    id: asInt(json['id']),
    name: asString(json['name']),
    callNumber: asStringOrNull(json['call_number']),
  );

  final int id;
  final String name;
  final String? callNumber;

  Uri? get phoneUri {
    final number = callNumber;
    if (number == null || number.trim().isEmpty) return null;
    final digits = number.replaceAll(RegExp(r'[^0-9+]'), '');
    return digits.isEmpty ? null : Uri(scheme: 'tel', path: digits);
  }
}

/// `GET /v1/public/batches`: the batches people can still join, with the
/// website's badges. [enabled] false means the `website_batches` switch is
/// off: hide the section rather than show an empty or error state. Every
/// number and flag is the server's; the app computes nothing.
class PublicBatchFeed {
  const PublicBatchFeed({
    required this.enabled,
    required this.version,
    required this.items,
    required this.families,
  });

  factory PublicBatchFeed.fromJson(Map<String, dynamic> json) =>
      PublicBatchFeed(
        enabled: asBool(json['enabled']),
        version: asInt(json['version']),
        items: [
          for (final row in asList(json['items']))
            PublicBatch.fromJson(asMap(row)),
        ],
        families: [
          for (final row in asList(json['families']))
            PublicBatchFamily.fromJson(asMap(row)),
        ],
      );

  final bool enabled;
  final int version;
  final List<PublicBatch> items;
  final List<PublicBatchFamily> families;
}

/// One row of `GET /v1/public/batches`. [projected] is a centre's regular
/// weekly timing for a week with no batch yet: it has [label] and no batch
/// id, seat count or demand badge.
class PublicBatch {
  const PublicBatch({
    required this.batchId,
    required this.projected,
    required this.label,
    required this.family,
    required this.familyName,
    required this.centreId,
    required this.centre,
    required this.startDate,
    required this.joiningCloses,
    required this.days,
    required this.startTime,
    required this.endTime,
    required this.mode,
    required this.isNew,
    required this.full,
    required this.filling,
    required this.seatsLeft,
  });

  factory PublicBatch.fromJson(Map<String, dynamic> json) => PublicBatch(
    batchId: asStringOrNull(json['batch_id']),
    projected: asBool(json['projected']),
    label: asStringOrNull(json['label']),
    family: asString(json['family']),
    familyName: asString(json['family_name']),
    centreId: asInt(json['centre_id']),
    centre: asStringOrNull(json['centre']),
    startDate: _dateOnly(json['start_date']),
    joiningCloses: _dateOnly(json['joining_closes']),
    days: [
      for (final day in asList(json['days']))
        if (day is num) day.toInt(),
    ],
    startTime: asStringOrNull(json['start_time']),
    endTime: asStringOrNull(json['end_time']),
    mode: asString(json['mode']),
    isNew: asBool(json['is_new']),
    full: asBool(json['full']),
    filling: asBool(json['filling']),
    seatsLeft: json['seats_left'] is num ? asInt(json['seats_left']) : null,
  );

  final String? batchId;
  final bool projected;
  final String? label;
  final String family;
  final String familyName;
  final int centreId;
  final String? centre;
  final DateTime? startDate;
  final DateTime? joiningCloses;
  final List<int> days;
  final String? startTime;
  final String? endTime;
  final String mode;

  /// The batch was created in the last few days (the server's flag).
  final bool isNew;
  final bool full;

  /// At least half the seats are taken (the server's setting).
  final bool filling;

  /// Only at three or fewer free seats; null otherwise.
  final int? seatsLeft;

  /// A batch a person can ask for a seat in. A regular timing is a plan,
  /// not a batch, so it carries no id for the enquiry.
  bool get requestable => batchId != null && !projected;
}

class PublicBatchFamily {
  const PublicBatchFamily({
    required this.slug,
    required this.name,
    required this.defaultCourseId,
  });

  factory PublicBatchFamily.fromJson(Map<String, dynamic> json) =>
      PublicBatchFamily(
        slug: asString(json['slug']),
        name: asString(json['name']),
        defaultCourseId: asStringOrNull(json['default_course_id']),
      );

  final String slug;
  final String name;
  final String? defaultCourseId;
}

/// `GET /v1/public/videos`: the website's video library. [enabled] false
/// means the `website_content` switch is off: hide the sections.
class PublicVideoFeed {
  const PublicVideoFeed({
    required this.enabled,
    required this.version,
    required this.videos,
  });

  factory PublicVideoFeed.fromJson(Map<String, dynamic> json) =>
      PublicVideoFeed(
        enabled: asBool(json['enabled']),
        version: asInt(json['version']),
        videos: [
          for (final row in asList(json['videos']))
            PublicVideo.fromJson(asMap(row)),
        ],
      );

  final bool enabled;
  final int version;
  final List<PublicVideo> videos;
}

/// One video of `GET /v1/public/videos`. [url] is where it plays (YouTube,
/// a Short or an Instagram reel); [embedUrl] is the player to embed.
class PublicVideo {
  const PublicVideo({
    required this.id,
    required this.platform,
    required this.videoId,
    required this.isShort,
    required this.title,
    required this.caption,
    required this.posterUrl,
    required this.url,
    required this.embedUrl,
    required this.tags,
    required this.families,
    required this.centreIds,
    required this.pinned,
  });

  factory PublicVideo.fromJson(Map<String, dynamic> json) => PublicVideo(
    id: asString(json['id']),
    platform: asString(json['platform']),
    videoId: asString(json['video_id']),
    isShort: asBool(json['is_short']),
    title: asString(json['title']),
    caption: asStringOrNull(json['caption']),
    posterUrl: asStringOrNull(json['poster_url']),
    url: asString(json['url']),
    embedUrl: asString(json['embed_url']),
    tags: [
      for (final tag in asList(json['tags']))
        if (tag is String) tag,
    ],
    families: [
      for (final family in asList(json['families']))
        if (family is String) family,
    ],
    centreIds: [
      for (final centre in asList(json['centre_ids']))
        if (centre is num) centre.toInt(),
    ],
    pinned: asBool(json['pinned']),
  );

  final String id;
  final String platform;
  final String videoId;
  final bool isShort;
  final String title;
  final String? caption;
  final String? posterUrl;
  final String url;
  final String embedUrl;
  final List<String> tags;
  final List<String> families;
  final List<int> centreIds;
  final bool pinned;

  bool get isPlacement => tags.contains('placement');

  Uri? get uri => Uri.tryParse(url);
}

/// A date the contract sends as `yyyy-mm-dd` (no time and no zone). Read
/// as UTC midnight, so showing it in IST keeps the same day whatever
/// timezone the phone is set to.
DateTime? _dateOnly(Object? value) {
  if (value is! String) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(value.trim());
  if (match == null) return null;
  return DateTime.utc(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
}

/// `POST /v1/me/link/auto` and `/v1/me/link/request`.
class LinkResult {
  const LinkResult({required this.state, required this.account});

  factory LinkResult.fromJson(Map<String, dynamic> json) => LinkResult(
    state: LinkResultState.fromWire(asString(json['state'])),
    account: StudentAccount.fromJson(asMap(json['account'])),
  );

  final LinkResultState state;
  final StudentAccount account;
}

enum LinkResultState {
  linked,
  needsCentre,
  requested;

  static LinkResultState fromWire(String value) => switch (value) {
    'linked' => LinkResultState.linked,
    'requested' => LinkResultState.requested,
    _ => LinkResultState.needsCentre,
  };
}

/// `/v1/me/admission`.
class Admission {
  const Admission({
    required this.admissionNumber,
    required this.name,
    required this.courses,
    required this.branchId,
    required this.branchName,
    required this.paidFigures,
    required this.totalFeesPaise,
    required this.totalPaidPaise,
    required this.remainingDuePaise,
    required this.plan,
    this.dateOfAdmission,
    this.email,
    this.batch,
  });

  factory Admission.fromJson(Map<String, dynamic> json) {
    final branch = asMap(json['branch']);
    final rawBatch = json['batch'];
    return Admission(
      admissionNumber: asString(json['admission_number']),
      name: asString(json['name']),
      courses: [for (final course in asList(json['courses'])) '$course'],
      branchId: asInt(branch['id']),
      branchName: asString(branch['name']),
      paidFigures: asString(json['paid_figures'], 'current'),
      totalFeesPaise: asInt(json['total_fees_paise']),
      totalPaidPaise: json['total_paid_paise'] == null
          ? null
          : asInt(json['total_paid_paise']),
      remainingDuePaise: asInt(json['remaining_due_paise']),
      plan: [
        for (final row in asList(json['plan']))
          Installment.fromJson(asMap(row)),
      ],
      // Contract 0.42.0. A missing or null value stays null: the app never
      // invents an admission date, an email or a batch.
      dateOfAdmission: _dateOnly(json['date_of_admission']),
      email: asStringOrNull(json['email']),
      batch: rawBatch is Map<String, dynamic>
          ? AdmissionBatch.fromJson(rawBatch)
          : null,
    );
  }

  final String admissionNumber;
  final String name;
  final List<String> courses;
  final int branchId;
  final String branchName;
  final String paidFigures;
  final int totalFeesPaise;
  final int? totalPaidPaise;
  final int remainingDuePaise;
  final List<Installment> plan;

  /// The day the admission was made (0.42.0), null when the Scheduler has
  /// no date on it.
  final DateTime? dateOfAdmission;

  /// The registration email (0.42.0); null for a centre-made or old-portal
  /// admission with no registration.
  final String? email;

  /// The student's batch (0.42.0), null when the admission has none.
  final AdmissionBatch? batch;

  bool get figuresAreLegacy => paidFigures == 'legacy';
}

/// The batch on an [Admission] (contract 0.42.0).
class AdmissionBatch {
  const AdmissionBatch({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
  });

  factory AdmissionBatch.fromJson(Map<String, dynamic> json) => AdmissionBatch(
    id: asString(json['id']),
    name: asString(json['name']),
    startDate: _dateOnly(json['start_date']),
    endDate: _dateOnly(json['end_date']),
  );

  final String id;
  final String name;
  final DateTime? startDate;
  final DateTime? endDate;
}

class Installment {
  const Installment({
    required this.dueDate,
    required this.amountPaise,
    required this.balanceDuePaise,
    required this.status,
  });

  factory Installment.fromJson(Map<String, dynamic> json) => Installment(
    dueDate: asDateOrNull(json['due_date']),
    amountPaise: asInt(json['amount_paise']),
    balanceDuePaise: asInt(json['balance_due_paise']),
    status: asString(json['status'], 'pending'),
  );

  final DateTime? dueDate;
  final int amountPaise;
  final int balanceDuePaise;
  final String status;
}

/// `GET /v1/me/attendance`, its `overall` summary: the % of marked sessions
/// by the rule of record (default: the last 60 days). [percent] is the
/// server's number, null while nothing is marked; the app never works it
/// out.
class AttendanceOverall {
  const AttendanceOverall({
    required this.present,
    required this.marked,
    required this.percent,
  });

  factory AttendanceOverall.fromJson(Map<String, dynamic> json) {
    final overall = asMap(json['overall']);
    final percent = overall['percent'];
    return AttendanceOverall(
      present: asInt(overall['present']),
      marked: asInt(overall['marked']),
      percent: percent is num ? percent : null,
    );
  }

  final int present;
  final int marked;
  final num? percent;
}

/// `GET /v1/visitor/lectures`: one free lecture (an unlisted YouTube video
/// for now), open to every stage, with whether this student watched it.
class FreeLecture {
  const FreeLecture({
    required this.id,
    required this.topic,
    required this.title,
    required this.description,
    required this.youtubeId,
    required this.durationMinutes,
    required this.watched,
  });

  factory FreeLecture.fromJson(Map<String, dynamic> json) => FreeLecture(
    id: asString(json['id']),
    topic: asString(json['topic']),
    title: asString(json['title']),
    description: asStringOrNull(json['description']),
    youtubeId: asString(json['video_youtube_id']),
    durationMinutes: json['duration_minutes'] is num
        ? asInt(json['duration_minutes'])
        : null,
    watched: asBool(json['watched']),
  );

  final String id;
  final String topic;
  final String title;
  final String? description;
  final String youtubeId;
  final int? durationMinutes;
  final bool watched;

  /// Where the lecture plays.
  Uri get youtubeUri => Uri.parse('https://www.youtube.com/watch?v=$youtubeId');
}

/// `GET /v1/visitor/quizzes`: one quiz. [questions] is how many it has.
class VisitorQuiz {
  const VisitorQuiz({
    required this.id,
    required this.kind,
    required this.title,
    required this.description,
    required this.questions,
  });

  factory VisitorQuiz.fromJson(Map<String, dynamic> json) => VisitorQuiz(
    id: asString(json['id']),
    kind: asString(json['kind']),
    title: asString(json['title']),
    description: asStringOrNull(json['description']),
    questions: asInt(json['questions']),
  );

  final String id;
  final String kind;
  final String title;
  final String? description;
  final int questions;

  /// The course quiz: its attempt names a course on sale.
  bool get suggestsCourse => kind == 'course_suggestion';
}

/// `/v1/consent-texts`.
class ConsentText {
  const ConsentText({
    required this.purpose,
    required this.version,
    required this.language,
    required this.text,
    required this.required,
  });

  factory ConsentText.fromJson(Map<String, dynamic> json) => ConsentText(
    purpose: asString(json['purpose']),
    version: asInt(json['version']),
    language: asString(json['language'], 'en'),
    text: asString(json['text']),
    required: asBool(json['required']),
  );

  final String purpose;
  final int version;
  final String language;
  final String text;
  final bool required;
}

/// `/v1/me/consents`.
class ConsentRecord {
  const ConsentRecord({
    required this.purpose,
    required this.granted,
    required this.textVersion,
    required this.grantedAt,
    required this.withdrawnAt,
  });

  factory ConsentRecord.fromJson(Map<String, dynamic> json) => ConsentRecord(
    purpose: asString(json['purpose']),
    granted: asBool(json['granted']),
    textVersion: json['text_version'] == null
        ? null
        : asInt(json['text_version']),
    grantedAt: asDateOrNull(json['granted_at']),
    withdrawnAt: asDateOrNull(json['withdrawn_at']),
  );

  final String purpose;
  final bool granted;
  final int? textVersion;
  final DateTime? grantedAt;
  final DateTime? withdrawnAt;
}

/// `/v1/me/jobs-access`.
class JobsAccess {
  const JobsAccess({
    required this.allowed,
    required this.reason,
    required this.reasons,
    required this.stage,
    required this.checkedAt,
  });

  factory JobsAccess.fromJson(Map<String, dynamic> json) => JobsAccess(
    allowed: asBool(json['allowed']),
    reason: JobsReason.fromWire(asStringOrNull(json['reason'])),
    reasons: [
      for (final reason in asList(json['reasons']))
        ?JobsReason.fromWire(asStringOrNull(reason)),
    ],
    stage: StudentStage.fromWire(asString(json['stage'])),
    checkedAt: asDateOrNull(json['checked_at']),
  );

  final bool allowed;
  final JobsReason? reason;
  final List<JobsReason> reasons;
  final StudentStage stage;
  final DateTime? checkedAt;
}

enum JobsReason {
  notLinked,
  feePending,
  consentMissing,
  ageNotConfirmed,
  accountBlocked,
  notOpenYet;

  static JobsReason? fromWire(String? value) => switch (value) {
    'not_linked' => JobsReason.notLinked,
    'fee_pending' => JobsReason.feePending,
    'consent_missing' => JobsReason.consentMissing,
    'age_not_confirmed' => JobsReason.ageNotConfirmed,
    'account_blocked' => JobsReason.accountBlocked,
    'not_open_yet' => JobsReason.notOpenYet,
    _ => null,
  };
}

/// `GET /v1/me/today`: today's classes and the fee-hold flag.
class Today {
  const Today({
    required this.date,
    required this.classes,
    required this.feeHold,
  });

  factory Today.fromJson(Map<String, dynamic> json) {
    final hold = asMap(json['fee_hold']);
    return Today(
      date: asString(json['date']),
      classes: [
        for (final row in asList(json['classes']))
          TodayClass.fromJson(asMap(row)),
      ],
      feeHold: FeeHold(
        onHold: asBool(hold['on_hold']),
        since: asDateOrNull(hold['since']),
      ),
    );
  }

  final String date;
  final List<TodayClass> classes;
  final FeeHold feeHold;
}

class TodayClass {
  const TodayClass({
    required this.date,
    required this.batchId,
    required this.startTime,
    required this.endTime,
    required this.facultyName,
    required this.courses,
    this.batchName,
    this.mode,
    this.canJoin = false,
    this.joinReason,
    this.joinLink,
    this.startsInMin,
  });

  factory TodayClass.fromJson(Map<String, dynamic> json) => TodayClass(
    date: asString(json['date']),
    batchId: asString(json['batch_id']),
    startTime: asString(json['start_time']),
    endTime: asString(json['end_time']),
    facultyName: asStringOrNull(json['faculty_name']),
    courses: [for (final course in asList(json['courses'])) '$course'],
    batchName: asStringOrNull(json['batch_name']),
    mode: asStringOrNull(json['mode']),
    canJoin: asBool(json['can_join']),
    joinReason: asStringOrNull(json['join_reason']),
    joinLink: asStringOrNull(json['join_link']),
    startsInMin: json['starts_in_min'] is num
        ? asInt(json['starts_in_min'])
        : null,
  );

  final String date;
  final String batchId;
  final String startTime;
  final String endTime;
  final String? facultyName;
  final List<String> courses;

  /// Contract 0.42.0: the batch's name, the mode, whether Join on Meet may
  /// be used now (and why not, when it may not), the Meet link and the
  /// minutes to the start. Each is null when the server does not send it.
  final String? batchName;
  final String? mode;
  final bool canJoin;
  final String? joinReason;
  final String? joinLink;
  final int? startsInMin;

  /// The link only when the server allows joining; a reason is never
  /// turned into a link on the phone.
  Uri? get joinUri {
    if (!canJoin) return null;
    final link = joinLink;
    if (link == null || link.trim().isEmpty) return null;
    return Uri.tryParse(link);
  }
}

class FeeHold {
  const FeeHold({required this.onHold, required this.since});

  final bool onHold;
  final DateTime? since;
}

/// `POST /v1/me/campus-handoff`.
class CampusHandoff {
  const CampusHandoff({required this.url, required this.expiresAt});

  factory CampusHandoff.fromJson(Map<String, dynamic> json) => CampusHandoff(
    url: asString(json['url']),
    expiresAt: asDateOrNull(json['expires_at']),
  );

  final String url;
  final DateTime? expiresAt;

  Uri? get uri => Uri.tryParse(url);
}

/// `/v1/me/placement-prompts`.
class PlacementPrompt {
  const PlacementPrompt({
    required this.id,
    required this.companyName,
    required this.jobTitle,
    required this.status,
    required this.receivedAt,
  });

  factory PlacementPrompt.fromJson(Map<String, dynamic> json) =>
      PlacementPrompt(
        id: asString(json['id']),
        companyName: asString(json['company_name']),
        jobTitle: asString(json['job_title']),
        status: asString(json['status'], 'open'),
        receivedAt: asDateOrNull(json['received_at']),
      );

  final String id;
  final String companyName;
  final String jobTitle;
  final String status;
  final DateTime? receivedAt;
}

/// `/v1/me/consent-requests`.
class ConsentRequest {
  const ConsentRequest({
    required this.id,
    required this.companyName,
    required this.jobTitle,
    required this.question,
    required this.textVersion,
    required this.status,
    required this.expiresAt,
  });

  factory ConsentRequest.fromJson(Map<String, dynamic> json) => ConsentRequest(
    id: asString(json['id']),
    companyName: asString(json['company_name']),
    jobTitle: asString(json['job_title']),
    question: asString(json['question']),
    textVersion: asInt(json['text_version']),
    status: asString(json['status'], 'pending'),
    expiresAt: asDateOrNull(json['expires_at']),
  );

  final String id;
  final String companyName;
  final String jobTitle;
  final String question;
  final int textVersion;
  final String status;
  final DateTime? expiresAt;
}

/// `/v1/courses` and a registration's courses.
class JoiningCourse {
  const JoiningCourse({
    required this.id,
    required this.name,
    required this.pricePaise,
    this.shortName,
    this.family,
    this.familyName,
  });

  factory JoiningCourse.fromJson(Map<String, dynamic> json) => JoiningCourse(
    id: asString(json['id']),
    name: asString(json['name']),
    pricePaise: asInt(json['price_paise']),
    shortName: asStringOrNull(json['short_name']),
    family: asStringOrNull(json['family']),
    familyName: asStringOrNull(json['family_name']),
  );

  final String id;
  final String name;
  final int pricePaise;

  /// Contract 0.42.0: a short label (null means use [name]), and the
  /// course family's slug and name (null when the course is in no family).
  final String? shortName;
  final String? family;
  final String? familyName;

  String get label {
    final short = shortName?.trim();
    return short == null || short.isEmpty ? name : short;
  }
}

/// `/v1/undertaking/current`.
class Undertaking {
  const Undertaking({
    required this.version,
    required this.videoYoutubeId,
    required this.videoSeconds,
    required this.terms,
  });

  factory Undertaking.fromJson(Map<String, dynamic> json) {
    final video = asMap(json['video']);
    return Undertaking(
      version: asInt(json['version']),
      videoYoutubeId: asString(video['youtube_id']),
      videoSeconds: video['seconds'] is num ? asInt(video['seconds']) : null,
      terms: [
        for (final term in asList(json['terms']))
          UndertakingTerm.fromJson(asMap(term)),
      ],
    );
  }

  final int version;
  final String videoYoutubeId;
  final int? videoSeconds;
  final List<UndertakingTerm> terms;

  Uri get videoUri =>
      Uri.parse('https://www.youtube.com/watch?v=$videoYoutubeId');
}

class UndertakingTerm {
  const UndertakingTerm({
    required this.key,
    required this.text,
    required this.required,
  });

  factory UndertakingTerm.fromJson(Map<String, dynamic> json) =>
      UndertakingTerm(
        key: asString(json['key']),
        text: asString(json['text']),
        required: asBool(json['required']),
      );

  final String key;
  final String text;
  final bool required;
}

/// `POST`/`PUT /v1/me/registrations` fields. Only what is set is sent.
class RegistrationFields {
  const RegistrationFields({
    this.branchId,
    this.studentName,
    this.email,
    this.dateOfBirth,
    this.currentAddress,
    this.permanentAddress,
    this.fatherName,
    this.fatherPhone,
    this.idType,
    this.courseIds,
  });

  final int? branchId;
  final String? studentName;
  final String? email;
  final String? dateOfBirth;
  final String? currentAddress;
  final String? permanentAddress;
  final String? fatherName;
  final String? fatherPhone;
  final String? idType;
  final List<String>? courseIds;

  Map<String, dynamic> toJson() => {
    if (branchId != null) 'branch_id': branchId,
    if (studentName != null) 'student_name': studentName,
    if (email != null) 'email': email,
    if (dateOfBirth != null) 'date_of_birth': dateOfBirth,
    if (currentAddress != null) 'current_address': currentAddress,
    if (permanentAddress != null) 'permanent_address': permanentAddress,
    if (fatherName != null) 'father_name': fatherName,
    if (fatherPhone != null) 'father_phone': fatherPhone,
    if (idType != null) 'id_type': idType,
    if (courseIds != null) 'course_ids': courseIds,
  };
}

/// `/v1/me/registrations`.
class Registration {
  const Registration({
    required this.id,
    required this.status,
    required this.branchId,
    required this.studentName,
    required this.email,
    required this.dateOfBirth,
    required this.currentAddress,
    required this.permanentAddress,
    required this.fatherName,
    required this.fatherPhone,
    required this.idType,
    required this.courses,
    required this.totalPaise,
    required this.videoStartedAt,
    required this.videoCompletedAt,
    required this.termsAccepted,
    required this.idDocumentLast4,
    required this.submittedAt,
    required this.missing,
    this.joiningPayment,
  });

  factory Registration.fromJson(Map<String, dynamic> json) {
    final undertaking = asMap(json['undertaking']);
    final idDocument = json['id_document'] == null
        ? null
        : asMap(json['id_document']);
    return Registration(
      id: asString(json['id']),
      status: asString(json['status'], 'draft'),
      branchId: json['branch_id'] is num ? asInt(json['branch_id']) : null,
      studentName: asStringOrNull(json['student_name']),
      email: asStringOrNull(json['email']),
      dateOfBirth: asStringOrNull(json['date_of_birth']),
      currentAddress: asStringOrNull(json['current_address']),
      permanentAddress: asStringOrNull(json['permanent_address']),
      fatherName: asStringOrNull(json['father_name']),
      fatherPhone: asStringOrNull(json['father_phone']),
      idType: asStringOrNull(json['id_type']),
      courses: [
        for (final course in asList(json['courses']))
          JoiningCourse.fromJson(asMap(course)),
      ],
      totalPaise: asInt(json['total_paise']),
      videoStartedAt: asDateOrNull(undertaking['video_started_at']),
      videoCompletedAt: asDateOrNull(undertaking['video_completed_at']),
      termsAccepted: [
        for (final key in asList(undertaking['terms_accepted']))
          if (key is String) key,
      ],
      idDocumentLast4: idDocument == null
          ? null
          : asStringOrNull(idDocument['last4']),
      submittedAt: asDateOrNull(json['submitted_at']),
      missing: [
        for (final item in asList(json['missing']))
          if (item is String) item,
      ],
      joiningPayment: JoiningPayment.fromJsonOrNull(json['joining_payment']),
    );
  }

  final String id;
  final String status;
  final int? branchId;
  final String? studentName;
  final String? email;
  final String? dateOfBirth;
  final String? currentAddress;
  final String? permanentAddress;
  final String? fatherName;
  final String? fatherPhone;
  final String? idType;
  final List<JoiningCourse> courses;
  final int totalPaise;
  final DateTime? videoStartedAt;
  final DateTime? videoCompletedAt;
  final List<String> termsAccepted;
  final String? idDocumentLast4;
  final DateTime? submittedAt;
  final List<String> missing;

  /// The joining payment the server worked out (contract 0.35.0), or null
  /// once the account has an admission (the fee is then on Fees) or the
  /// registration is closed. Null also when the reply has no usable object:
  /// the app then offers no joining payment rather than work one out.
  final JoiningPayment? joiningPayment;

  bool get videoDone => videoCompletedAt != null;
  bool get idUploaded => idDocumentLast4 != null;
  bool get submitted => status == 'submitted' || status == 'admitted';
  bool get admitted => status == 'admitted';
}

/// `Registration.joining_payment` (contract 0.35.0, student_app #89 and
/// #102): an applied referral's discount is already off the fee, so the first
/// payment is from [minPaise] to [payablePaise]. The app shows these numbers
/// and checks the typed amount against them; it never subtracts anything
/// itself (hard rule 6).
class JoiningPayment {
  const JoiningPayment({
    required this.referralDiscountPaise,
    required this.payablePaise,
    required this.minPaise,
  });

  /// The object when every required field is a whole number, otherwise
  /// null. A partial object is not filled in with guesses: a missing limit
  /// would let the app offer an amount the server never named.
  static JoiningPayment? fromJsonOrNull(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final discount = value['referral_discount_paise'];
    final payable = value['payable_paise'];
    final min = value['min_paise'];
    if (discount is! int || payable is! int || min is! int) return null;
    return JoiningPayment(
      referralDiscountPaise: discount,
      payablePaise: payable,
      minPaise: min,
    );
  }

  final int referralDiscountPaise;
  final int payablePaise;
  final int minPaise;

  /// Whether a first payment can be made at all: something is payable and
  /// the server's minimum is not above it.
  bool get canPay => payablePaise >= 1 && minPaise <= payablePaise;
}

/// `GET /v1/me/payment-terms` (contract 0.35.0): the line shown beside the
/// non-refundable tick before every payment, in the account's language, and
/// its [version], which a payment order sends as `text_version`.
class PaymentTerms {
  const PaymentTerms({
    required this.version,
    required this.language,
    required this.text,
  });

  factory PaymentTerms.fromJson(Map<String, dynamic> json) => PaymentTerms(
    version: asInt(json['version']),
    language: asString(json['language'], 'en'),
    text: asString(json['text']).trim(),
  );

  final int version;
  final String language;
  final String text;

  /// The contract's minimum: a version of at least 1 and a text to show. A
  /// tick beside no text, or an order with a made-up version, is never sent.
  bool get usable => version >= 1 && text.isNotEmpty;
}

/// `/v1/me/batches`.
class BatchOption {
  const BatchOption({
    required this.batchId,
    required this.courseId,
    required this.courseName,
    required this.startDate,
    required this.endDate,
    required this.daysOfWeek,
    required this.startTime,
    required this.endTime,
  });

  factory BatchOption.fromJson(Map<String, dynamic> json) {
    final course = asMap(json['course']);
    return BatchOption(
      batchId: asString(json['batch_id']),
      courseId: asString(course['id']),
      courseName: asString(course['name']),
      startDate: asStringOrNull(json['start_date']),
      endDate: asStringOrNull(json['end_date']),
      daysOfWeek: [
        for (final day in asList(json['days_of_week']))
          if (day is String) day,
      ],
      startTime: asStringOrNull(json['start_time']),
      endTime: asStringOrNull(json['end_time']),
    );
  }

  final String batchId;
  final String courseId;
  final String courseName;
  final String? startDate;
  final String? endDate;
  final List<String> daysOfWeek;
  final String? startTime;
  final String? endTime;
}

/// `POST /v1/me/payment-orders`.
class PaymentOrderCreated {
  const PaymentOrderCreated({
    required this.id,
    required this.purpose,
    required this.amountPaise,
    required this.mode,
    required this.status,
  });

  factory PaymentOrderCreated.fromJson(Map<String, dynamic> json) =>
      PaymentOrderCreated(
        id: asString(json['id']),
        purpose: asString(json['purpose']),
        amountPaise: asInt(json['amount_paise']),
        mode: asString(json['mode'], 'dry_run'),
        status: asString(json['status'], 'created'),
      );

  final String id;
  final String purpose;
  final int amountPaise;
  final String mode;
  final String status;

  bool get isDryRun => mode == 'dry_run';
}

/// One course of `GET /v1/public/courses` (contract 0.42.0): its name and
/// short label, price, the course family, and the next batches. A missing
/// short name means use [name]; a missing family leaves the course out of
/// the family chips rather than guessing one.
class PublicCourse {
  const PublicCourse({
    required this.id,
    required this.name,
    required this.pricePaise,
    required this.shortName,
    required this.summary,
    required this.duration,
    required this.family,
    required this.familyName,
    required this.nextBatches,
  });

  factory PublicCourse.fromJson(Map<String, dynamic> json) => PublicCourse(
    id: asString(json['id']),
    name: asString(json['name']),
    pricePaise: asInt(json['price_paise']),
    shortName: asStringOrNull(json['short_name']),
    summary: asStringOrNull(json['summary']),
    duration: asStringOrNull(json['duration']),
    family: asStringOrNull(json['family']),
    familyName: asStringOrNull(json['family_name']),
    nextBatches: [
      for (final row in asList(json['next_batches']))
        PublicCourseBatch.fromJson(asMap(row)),
    ],
  );

  final String id;
  final String name;
  final int pricePaise;
  final String? shortName;
  final String? summary;
  final String? duration;
  final String? family;
  final String? familyName;
  final List<PublicCourseBatch> nextBatches;

  String get label {
    final short = shortName?.trim();
    return short == null || short.isEmpty ? name : short;
  }

  /// The family shown on a chip: its name when the server sends one, else
  /// its slug. Null when the course is in no family.
  String? get familyLabel {
    final name = familyName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final slug = family?.trim();
    return slug == null || slug.isEmpty ? null : slug;
  }
}

class PublicCourseBatch {
  const PublicCourseBatch({
    required this.branch,
    required this.startDate,
    required this.days,
    required this.startTime,
    required this.endTime,
  });

  factory PublicCourseBatch.fromJson(Map<String, dynamic> json) =>
      PublicCourseBatch(
        branch: asStringOrNull(json['branch']),
        startDate: asStringOrNull(json['start_date']),
        days: [
          for (final day in asList(json['days']))
            if (day is num) day.toInt(),
        ],
        startTime: asStringOrNull(json['start_time']),
        endTime: asStringOrNull(json['end_time']),
      );

  final String? branch;
  final String? startDate;
  final List<int> days;
  final String? startTime;
  final String? endTime;
}

/// `GET /v1/me/coins` (contract 0.42.0): the balance and level, the streak
/// and the ledger. Every value is the server's; a missing part is null and
/// the screen leaves it out rather than inventing a number.
class CoinSummary {
  const CoinSummary({
    required this.balance,
    required this.level,
    required this.levelName,
    required this.nextLevelPoints,
    required this.streak,
    required this.ledger,
  });

  factory CoinSummary.fromJson(Map<String, dynamic> json) {
    final rawStreak = json['streak'];
    return CoinSummary(
      balance: asInt(json['balance']),
      level: asInt(json['level'], 1),
      levelName: asString(json['level_name']),
      nextLevelPoints: json['next_level_points'] is num
          ? asInt(json['next_level_points'])
          : null,
      streak: rawStreak is Map<String, dynamic>
          ? CoinStreak.fromJson(rawStreak)
          : null,
      ledger: [
        for (final row in asList(json['ledger']))
          CoinLedgerEntry.fromJson(asMap(row)),
      ],
    );
  }

  final int balance;
  final int level;
  final String levelName;
  final int? nextLevelPoints;
  final CoinStreak? streak;
  final List<CoinLedgerEntry> ledger;
}

class CoinStreak {
  const CoinStreak({
    required this.days,
    required this.todayAnswered,
    required this.todayCorrect,
  });

  factory CoinStreak.fromJson(Map<String, dynamic> json) => CoinStreak(
    days: asInt(json['days']),
    todayAnswered: asBool(json['today_answered']),
    todayCorrect: asBool(json['today_correct']),
  );

  final int days;
  final bool todayAnswered;
  final bool todayCorrect;
}

class CoinLedgerEntry {
  const CoinLedgerEntry({
    required this.id,
    required this.reason,
    required this.points,
    required this.createdAt,
  });

  factory CoinLedgerEntry.fromJson(Map<String, dynamic> json) =>
      CoinLedgerEntry(
        id: asString(json['id']),
        reason: asString(json['reason']),
        points: asInt(json['points']),
        createdAt: asDateOrNull(json['created_at']),
      );

  final String id;
  final String reason;
  final int points;
  final DateTime? createdAt;
}

/// `GET /v1/me/leaderboard` (contract 0.42.0): the week in the student's
/// batch, the top rows and the student's own rank when the server sends it.
class Leaderboard {
  const Leaderboard({
    required this.weekStart,
    required this.batch,
    required this.rows,
    required this.me,
  });

  factory Leaderboard.fromJson(Map<String, dynamic> json) {
    final rawBatch = json['batch'];
    final rawMe = json['me'];
    return Leaderboard(
      weekStart: _dateOnly(json['week_start']),
      batch: rawBatch is Map<String, dynamic>
          ? LeaderboardBatch.fromJson(rawBatch)
          : null,
      rows: [
        for (final row in asList(json['rows']))
          LeaderboardRow.fromJson(asMap(row)),
      ],
      me: rawMe is Map<String, dynamic> ? LeaderboardMe.fromJson(rawMe) : null,
    );
  }

  final DateTime? weekStart;
  final LeaderboardBatch? batch;
  final List<LeaderboardRow> rows;
  final LeaderboardMe? me;
}

class LeaderboardBatch {
  const LeaderboardBatch({required this.id, required this.name});

  factory LeaderboardBatch.fromJson(Map<String, dynamic> json) =>
      LeaderboardBatch(id: asString(json['id']), name: asString(json['name']));

  final String id;
  final String name;
}

class LeaderboardRow {
  const LeaderboardRow({
    required this.rank,
    required this.name,
    required this.points,
    required this.isMe,
  });

  factory LeaderboardRow.fromJson(Map<String, dynamic> json) => LeaderboardRow(
    rank: asInt(json['rank']),
    name: asString(json['name']),
    points: asInt(json['points']),
    isMe: asBool(json['is_me']),
  );

  final int rank;
  final String name;
  final int points;
  final bool isMe;
}

class LeaderboardMe {
  const LeaderboardMe({required this.rank, required this.points});

  factory LeaderboardMe.fromJson(Map<String, dynamic> json) =>
      LeaderboardMe(rank: asInt(json['rank']), points: asInt(json['points']));

  final int rank;
  final int points;
}

/// `GET/PUT /v1/videos/{id}/feedback` (0.45.0): my feedback on a recorded
/// video and RVM's reply. Private to RVM staff: only my own comes back.
class MyVideoFeedback {
  const MyVideoFeedback({required this.canGive, this.feedback});

  factory MyVideoFeedback.fromJson(Map<String, dynamic> json) =>
      MyVideoFeedback(
        canGive: asBool(json['can_give']),
        feedback: json['feedback'] is Map<String, dynamic>
            ? VideoFeedback.fromJson(asMap(json['feedback']))
            : null,
      );

  /// True once I have opened the video: only then are the stars offered.
  final bool canGive;

  /// Mine; null until I have given it.
  final VideoFeedback? feedback;
}

class VideoFeedback {
  const VideoFeedback({
    required this.rating,
    this.comment,
    this.reply,
    this.repliedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory VideoFeedback.fromJson(Map<String, dynamic> json) => VideoFeedback(
    rating: asInt(json['rating']).clamp(1, 5),
    comment: asStringOrNull(json['comment']),
    reply: asStringOrNull(json['reply']),
    repliedAt: asDateOrNull(json['replied_at']),
    createdAt: asDateOrNull(json['created_at']),
    updatedAt: asDateOrNull(json['updated_at']),
  );

  /// 1 to 5 stars.
  final int rating;
  final String? comment;

  /// RVM's answer, shown under mine with its date; null until RVM replies.
  final String? reply;
  final DateTime? repliedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
