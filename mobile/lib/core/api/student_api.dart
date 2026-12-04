import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';

import '../network/student_auth_interceptor.dart';
import 'models.dart';
import 'upload_type.dart';

/// The Stage 1A Student API (`packages/openapi/openapi.yaml` 0.41.0), called
/// through the one client [StudentDio] builds: the host guard, the
/// Idempotency-Key, the app version and language headers, retries, the session
/// token and its renewal, and the typed [Failure] all live there, so nothing
/// is rebuilt here.
///
/// Paths and bodies mirror the contract exactly. `test/core/api/
/// student_api_contract_test.dart` reads the published contract and fails when
/// this class and the contract drift apart.
class StudentApi {
  StudentApi(this._dio);

  final Dio _dio;

  static const configPath = '/v1/config';
  static const otpRequestPath = '/v1/auth/otp/request';
  static const otpResendPath = '/v1/auth/otp/resend';
  static const otpVerifyPath = '/v1/auth/otp/verify';
  static const refreshPath = '/v1/auth/refresh';
  static const logoutPath = '/v1/auth/logout';
  static const passwordSignInPath = '/v1/auth/password/sign-in';
  static const passwordPath = '/v1/me/password';
  static const usernamePath = '/v1/me/username';
  static const mePath = '/v1/me';
  static const todayPath = '/v1/me/today';
  static const languagePath = '/v1/me/language';
  static const preferencesPath = '/v1/me/preferences';
  static const sessionsPath = '/v1/me/sessions';
  static const branchesPath = '/v1/branches';
  static const linkAutoPath = '/v1/me/link/auto';
  static const linkRequestPath = '/v1/me/link/request';
  static const admissionPath = '/v1/me/admission';
  static const consentTextsPath = '/v1/consent-texts';
  static const consentsPath = '/v1/me/consents';
  static const ageConfirmationPath = '/v1/me/age-confirmation';
  static const jobsAccessPath = '/v1/me/jobs-access';
  static const campusHandoffPath = '/v1/me/campus-handoff';
  static const placementPromptsPath = '/v1/me/placement-prompts';
  static const consentRequestsPath = '/v1/me/consent-requests';
  static const pushTokenPath = '/v1/me/push-token';
  static const paymentTermsPath = '/v1/me/payment-terms';
  static const attendancePath = '/v1/me/attendance';
  static const visitorLecturesPath = '/v1/visitor/lectures';
  static const visitorQuizzesPath = '/v1/visitor/quizzes';
  static const publicBranchesPath = '/v1/public/branches';
  static const publicBatchesPath = '/v1/public/batches';
  static const publicVideosPath = '/v1/public/videos';
  static const publicEnquiriesPath = '/v1/public/enquiries';

  /// `GET`/`PUT /v1/videos/{id}/feedback` (0.45.0).
  static String videoFeedbackPath(String videoId) =>
      '/v1/videos/${Uri.encodeComponent(videoId)}/feedback';

  /// The most characters a feedback comment may have (the contract's limit).
  static const videoFeedbackCommentMax = 500;

  /// The paths this client calls, for the contract drift test.
  static const paths = {
    '/v1/auth/logout',
    '/v1/auth/otp/request',
    '/v1/auth/otp/resend',
    '/v1/auth/otp/verify',
    '/v1/auth/password/sign-in',
    // 0.46.0: passkeys are for the web version only; the app never calls these.
    '/v1/auth/passkey/options',
    '/v1/auth/passkey/sign-in',
    '/v1/auth/refresh',
    '/v1/branches',
    '/v1/community/groups',
    '/v1/community/media',
    '/v1/community/comments/{id}/report',
    '/v1/community/groups/{id}/posts',
    '/v1/community/mod/comment-reports',
    '/v1/community/mod/comments/{id}/hide',
    '/v1/community/mod/comments/{id}/restore',
    '/v1/community/mod/members/{id}/warn',
    '/v1/community/mod/posts/{id}/hide',
    '/v1/community/mod/posts/{id}/restore',
    '/v1/community/mod/reports',
    '/v1/community/posts/{id}',
    '/v1/community/posts/{id}/comments',
    '/v1/community/posts/{id}/share',
    '/v1/community/posts/{id}/reaction',
    '/v1/community/posts/{id}/report',
    '/v1/community/posts/{id}/vote',
    // 0.43.0: in the contract; neither the app nor the web version searches
    // the community yet.
    '/v1/community/search',
    '/v1/community/shared/{token}',
    '/v1/complaint-categories',
    '/v1/config',
    '/v1/consent-texts',
    '/v1/courses',
    '/v1/interview-packs',
    '/v1/interview-packs/{id}/file',
    '/v1/interview-packs/{id}/download',
    '/v1/me',
    '/v1/me/admission',
    '/v1/me/admissions/history',
    '/v1/me/age-confirmation',
    '/v1/me/announcements',
    '/v1/me/attendance',
    '/v1/me/attendance-corrections',
    '/v1/me/batch-choices',
    '/v1/me/batches',
    '/v1/me/campus-handoff',
    '/v1/me/coins',
    '/v1/me/complaints',
    '/v1/me/complaints/{id}',
    '/v1/me/complaints/{id}/messages',
    '/v1/me/complaints/{id}/reopen',
    '/v1/me/consent-requests',
    '/v1/me/consent-requests/{id}/answer',
    '/v1/me/consents',
    '/v1/me/deletion-request',
    '/v1/me/feedback',
    '/v1/me/fees',
    '/v1/me/jobs-access',
    '/v1/me/language',
    '/v1/me/leaderboard',
    '/v1/me/link/auto',
    '/v1/me/link/request',
    '/v1/me/notifications',
    '/v1/me/notifications/read',
    '/v1/me/online-classes',
    '/v1/me/passkeys',
    '/v1/me/passkeys/options',
    '/v1/me/passkeys/{id}',
    '/v1/me/password',
    '/v1/me/payment-orders',
    '/v1/me/payment-orders/{id}',
    '/v1/me/payment-terms',
    '/v1/me/payout-account',
    '/v1/me/placement-prompts',
    '/v1/me/placement-prompts/{id}/dismiss',
    '/v1/me/placement-proofs',
    '/v1/me/practice-slots',
    '/v1/me/preferences',
    '/v1/me/profile',
    '/v1/me/push-token',
    '/v1/me/receipts',
    '/v1/me/receipts/{id}/pdf',
    '/v1/me/referral',
    '/v1/me/referral-code',
    '/v1/me/registrations',
    '/v1/me/registrations/{id}',
    '/v1/me/registrations/{id}/id-document',
    '/v1/me/registrations/{id}/submit',
    '/v1/me/registrations/{id}/undertaking',
    '/v1/me/registrations/{id}/terms',
    '/v1/me/registrations/{id}/video-complete',
    '/v1/me/registrations/{id}/video-start',
    '/v1/me/sessions',
    '/v1/me/test-scores',
    '/v1/me/timetable',
    '/v1/me/today',
    '/v1/me/username',
    '/v1/me/videos',
    '/v1/me/videos/continue',
    '/v1/playback/sessions',
    '/v1/playback/sessions/{id}/end',
    '/v1/playback/sessions/{id}/heartbeat',
    '/v1/playback/sessions/{id}/stream',
    '/v1/public/batches',
    '/v1/public/branches',
    '/v1/public/courses',
    '/v1/public/enquiries',
    '/v1/public/videos',
    '/v1/quizzes/attempts/{id}/submit',
    '/v1/quizzes/daily',
    '/v1/quizzes/daily/submit',
    '/v1/quizzes/mock/attempts',
    '/v1/quizzes/mock/attempts/{id}',
    '/v1/quizzes/mock/roles',
    '/v1/undertaking/current',
    '/v1/videos/{id}/extra-view-requests',
    // 0.45.0: my feedback on a recorded video (stars and a comment) and
    // RVM's reply, under the player.
    '/v1/videos/{id}/feedback',
    '/v1/visitor/events',
    '/v1/visitor/lectures',
    '/v1/visitor/lectures/{id}/watched',
    '/v1/visitor/quizzes',
    '/v1/visitor/quizzes/{id}',
    '/v1/visitor/quizzes/{id}/attempts',
    '/v1/visitor/visits',
  };

  /// A sign-in step carries no session token, and its 401 is about what it
  /// sent (a wrong code), so it never ends the session.
  static Options get _anonymous =>
      Options(extra: {StudentAuthInterceptor.skipAuthKey: true});

  Future<StudentConfig> config() async => StudentConfig.fromJson(
    asMap(await _get<dynamic>(configPath, options: _anonymous)),
  );

  Future<OtpChallenge> requestOtp(String phone) async => OtpChallenge.fromJson(
    asMap(
      await _post<dynamic>(
        otpRequestPath,
        body: {'phone': phone},
        options: _anonymous,
      ),
    ),
  );

  Future<OtpChallenge> resendOtp(String challengeId) async =>
      OtpChallenge.fromJson(
        asMap(
          await _post<dynamic>(
            otpResendPath,
            body: {'challenge_id': challengeId},
            options: _anonymous,
          ),
        ),
      );

  Future<SignedIn> verifyOtp({
    required String challengeId,
    required String code,
    required String installId,
    String? appVersion,
  }) async => SignedIn.fromJson(
    asMap(
      await _post<dynamic>(
        otpVerifyPath,
        body: {
          'challenge_id': challengeId,
          'code': code,
          'device': {
            'install_id': installId,
            'platform': 'android',
            if (appVersion != null) 'app_version': appVersion,
          },
        },
        options: _anonymous,
      ),
    ),
  );

  /// Contract 0.46.0: a sign-in with the phone number or the username and a
  /// password. It replies like [verifyOtp]. Refusals the screen branches on:
  /// 401 `INVALID_LOGIN` (one answer for a wrong password, an unknown login
  /// and an account with no password), 429 `PASSWORD_LOCKED` and 409
  /// `NEEDS_SMS_CODE` (this phone is not the account's: the code moves it).
  ///
  /// No Play Integrity token is sent, as none is with a code sign-in: the
  /// app has no Play Integrity client yet. When it gets one, the nonce for
  /// this call binds the request's Idempotency-Key and the install id
  /// (`nonceFor('sign_in', [Idempotency-Key, install_id])` on the server).
  Future<SignedIn> signInWithPassword({
    required String login,
    required String password,
    required String installId,
    String? appVersion,
  }) async => SignedIn.fromJson(
    asMap(
      await _post<dynamic>(
        passwordSignInPath,
        body: {
          'login': login,
          'password': password,
          'device': {
            'install_id': installId,
            'platform': 'android',
            if (appVersion != null) 'app_version': appVersion,
          },
        },
        options: _anonymous,
      ),
    ),
  );

  /// Sets or changes the password (contract 0.46.0). [currentPassword] is
  /// needed to change one, unless the student signed in with an SMS code in
  /// the last 15 minutes ("Forgot password?"). A wrong current password is a
  /// 401 `PASSWORD_WRONG` about what was typed, not about the session, so
  /// it neither renews nor ends the session.
  Future<(PasswordChanged?, Failure?)> setPasswordResult({
    required String password,
    String? currentPassword,
  }) async {
    final (json, failure) = await _tryJson(
      () => _dio.put<dynamic>(
        passwordPath,
        data: {
          'password': password,
          'current_password': ?currentPassword,
        },
        options: _acceptAll(
          Options(
            extra: {
              StudentAuthInterceptor.ownRefusalsKey: const {'PASSWORD_WRONG'},
            },
          ),
        ),
      ),
    );
    if (failure != null) return (null, failure);
    return (PasswordChanged.fromJson(json ?? const <String, dynamic>{}), null);
  }

  /// Chooses the username (contract 0.46.0), or clears it with null. The
  /// reply's username (lower case, or null); refusals: 400
  /// `USERNAME_INVALID`, 409 `USERNAME_TAKEN`.
  Future<(String?, Failure?)> setUsernameResult(String? username) async {
    final (json, failure) = await tryPutJson(usernamePath, {
      'username': username,
    });
    if (failure != null) return (null, failure);
    return (asStringOrNull(asMap(json)['username']), null);
  }

  Future<TokenPair> refreshSession({
    required String refreshToken,
    required String installId,
  }) async => TokenPair.fromJson(
    asMap(
      await _post<dynamic>(
        refreshPath,
        body: {'refresh_token': refreshToken, 'install_id': installId},
        options: _anonymous,
      ),
    ),
  );

  /// Best effort: the local session ends even when the server cannot be
  /// told, and a switched-off route must not throw into the app.
  Future<void> logout() async {
    try {
      await tryPostJson(logoutPath);
    } catch (_) {}
  }

  Future<StudentAccount> me() async =>
      StudentAccount.fromJson(asMap(await _get<dynamic>(mePath)));

  /// Today's classes and the fee-hold flag. Null when the route is not open
  /// to this account yet (a Visitor), never a thrown failure.
  Future<Today?> today() async {
    try {
      final (data, failure) = await tryGetJsonResult(todayPath);
      if (failure != null) return null;
      return Today.fromJson(data ?? const <String, dynamic>{});
    } catch (_) {
      // Today is an extra on Home; a slow or missing route must not hide the
      // rest of the screen.
      return null;
    }
  }

  Future<StudentAccount> setLanguage(String language) async =>
      StudentAccount.fromJson(
        asMap(await _put<dynamic>(languagePath, body: {'language': language})),
      );

  Future<(StudentAccount?, Failure?)> setLanguageResult(String language) async {
    final (json, failure) = await tryPutJson(languagePath, {
      'language': language,
    });
    if (failure != null) return (null, failure);
    return (StudentAccount.fromJson(json ?? const <String, dynamic>{}), null);
  }

  Future<ThemePreference> preferences() async =>
      ThemePreference.fromJson(asMap(await _get<dynamic>(preferencesPath)));

  /// The server's theme preference, or null while the switch is closed to
  /// this student (the route answers 404). That 404 is the normal state, not
  /// an error, so it is returned as null instead of thrown.
  Future<ThemePreference?> preferencesIfOpen() async {
    final response = await _sendResponse<dynamic>(
      () => _dio.get<dynamic>(preferencesPath, options: _acceptAll(null)),
    );
    final status = response.statusCode;
    if (status == 404) return null;
    if (status == null || status < 200 || status >= 300) {
      throw Failure.fromResponse(response);
    }
    return ThemePreference.fromJson(asMap(response.data));
  }

  Future<ThemePreference> setPreferences(ThemeChoice theme) async =>
      ThemePreference.fromJson(
        asMap(
          await _put<dynamic>(preferencesPath, body: {'theme': theme.name}),
        ),
      );

  /// Saves the theme, or returns null while the switch is closed (404). Same
  /// reason as [preferencesIfOpen]: the closed switch is not a crash.
  Future<ThemePreference?> trySetPreferences(ThemeChoice theme) async {
    final response = await _sendResponse<dynamic>(
      () => _dio.put<dynamic>(
        preferencesPath,
        data: {'theme': theme.name},
        options: _acceptAll(null),
      ),
    );
    final status = response.statusCode;
    if (status == 404) return null;
    if (status == null || status < 200 || status >= 300) {
      throw Failure.fromResponse(response);
    }
    return ThemePreference.fromJson(asMap(response.data));
  }

  /// Registers this handset's FCM token for the install that signed in
  /// (`PUT /v1/me/push-token`).
  /// Best effort: push is optional, and a switched-off push module (503
  /// MODULE_OFF) must not throw into the app.
  Future<void> setPushToken({
    required String installId,
    required String token,
  }) async {
    try {
      await tryPutJson(pushTokenPath, {
        'install_id': installId,
        'token': token,
      });
    } catch (_) {
      // The next sign-in or token refresh tries again.
    }
  }

  /// My feedback on a recorded video and RVM's reply (0.45.0). The failure
  /// comes back instead of being thrown: a server without feedback yet
  /// answers 503 and the card simply stays hidden.
  Future<(MyVideoFeedback?, Failure?)> videoFeedbackResult(
    String videoId,
  ) async {
    final (json, failure) = await tryGetJsonResult(videoFeedbackPath(videoId));
    return (json == null ? null : MyVideoFeedback.fromJson(json), failure);
  }

  /// Gives or edits my feedback (1 to 5 stars, an optional comment of at most
  /// 500 characters). Only after I have opened the video: otherwise the
  /// failure's code is `NOT_WATCHED`.
  Future<(MyVideoFeedback?, Failure?)> setVideoFeedback(
    String videoId, {
    required int rating,
    String? comment,
  }) async {
    final text = comment?.trim() ?? '';
    final (json, failure) = await tryPutJson(videoFeedbackPath(videoId), {
      'rating': rating,
      'comment': text.isEmpty ? null : text,
    });
    return (json == null ? null : MyVideoFeedback.fromJson(json), failure);
  }

  Future<List<Branch>> branches() async {
    final json = asMap(await _get<dynamic>(branchesPath));
    return [
      for (final branch in asList(json['branches']))
        Branch.fromJson(asMap(branch)),
    ];
  }

  Future<LinkResult> linkAutomatically() async =>
      LinkResult.fromJson(asMap(await _post<dynamic>(linkAutoPath)));

  /// "I have already paid", without treating "no admission yet" as an
  /// exception. A 404 is the server saying this phone has no match right now,
  /// which is the "ask your centre" answer: it is returned as null instead of
  /// a thrown [Failure], so the screen can show its next step without the
  /// debugger pausing on an expected refusal. Any other refusal still throws.
  Future<LinkResult?> tryLinkAutomatically() async {
    final response = await _sendResponse<dynamic>(
      () => _dio.post<dynamic>(linkAutoPath, options: _acceptAll(null)),
    );
    final status = response.statusCode;
    if (status == 404) return null;
    if (status == null || status < 200 || status >= 300) {
      throw Failure.fromResponse(response);
    }
    return LinkResult.fromJson(asMap(response.data));
  }

  Future<LinkResult> requestLink({
    required int branchId,
    required String name,
    String? admissionNumber,
  }) async => LinkResult.fromJson(
    asMap(
      await _post<dynamic>(
        linkRequestPath,
        body: {
          'branch_id': branchId,
          'name': name,
          if (admissionNumber != null && admissionNumber.isNotEmpty)
            'admission_number': admissionNumber,
        },
      ),
    ),
  );

  Future<Admission> admission() async =>
      Admission.fromJson(asMap(await _get<dynamic>(admissionPath)));

  /// The linked admission, or null when the server says this account is not
  /// linked yet. That 404 is an expected answer on the "I have already paid"
  /// screen, so it is returned as null instead of a thrown [Failure]; a
  /// thrown exception pauses the debugger and reads as a crash. Any other
  /// refusal still throws.
  Future<Admission?> admissionIfLinked() async {
    final response = await _sendResponse<dynamic>(
      () => _dio.get<dynamic>(admissionPath, options: _acceptAll(null)),
    );
    final status = response.statusCode;
    if (status == 404) return null;
    if (status == null || status < 200 || status >= 300) {
      throw Failure.fromResponse(response);
    }
    return Admission.fromJson(asMap(response.data));
  }

  /// The linked admission, or the refusal, never thrown: Home shows the
  /// rest of the student's summary either way (a 404 before the admission
  /// is linked, a slow network).
  Future<(Admission?, Failure?)> admissionResult() async {
    final (data, failure) = await tryGetJsonResult(admissionPath);
    if (failure != null) return (null, failure);
    return (Admission.fromJson(data ?? const <String, dynamic>{}), null);
  }

  /// The attendance summary of the last 60 days (the server's default), or
  /// the refusal, never thrown.
  Future<(AttendanceOverall?, Failure?)> attendanceResult() async {
    final (data, failure) = await tryGetJsonResult(attendancePath);
    if (failure != null) return (null, failure);
    return (
      AttendanceOverall.fromJson(data ?? const <String, dynamic>{}),
      null,
    );
  }

  /// The free lectures (`student_visitor` module), or the refusal, never
  /// thrown.
  Future<(List<FreeLecture>?, Failure?)> freeLecturesResult() async {
    final (data, failure) = await tryGetJsonResult(visitorLecturesPath);
    if (failure != null) return (null, failure);
    return (
      [
        for (final row in asList(data?['lectures']))
          FreeLecture.fromJson(asMap(row)),
      ],
      null,
    );
  }

  /// The visitor quizzes (`student_visitor` module), or the refusal, never
  /// thrown.
  Future<(List<VisitorQuiz>?, Failure?)> visitorQuizzesResult() async {
    final (data, failure) = await tryGetJsonResult(visitorQuizzesPath);
    if (failure != null) return (null, failure);
    return (
      [
        for (final row in asList(data?['quizzes']))
          VisitorQuiz.fromJson(asMap(row)),
      ],
      null,
    );
  }

  /// The centres anyone may see (id and name), for booking a visit, or the
  /// refusal, never thrown.
  Future<(List<Branch>?, Failure?)> publicBranchesResult() async {
    final (data, failure) = await tryGetJsonResult(publicBranchesPath);
    if (failure != null) return (null, failure);
    return (
      [
        for (final row in asList(data?['branches']))
          Branch.fromJson(asMap(row)),
      ],
      null,
    );
  }

  /// The website's joinable batches and their badges, or the refusal,
  /// never thrown. `enabled: false` means the switch is off: the screen
  /// hides the section.
  Future<(PublicBatchFeed?, Failure?)> publicBatchesResult() async {
    final (data, failure) = await tryGetJsonResult(publicBatchesPath);
    if (failure != null) return (null, failure);
    return (
      PublicBatchFeed.fromJson(data ?? const <String, dynamic>{}),
      null,
    );
  }

  /// The website's videos, or the refusal, never thrown. `enabled: false`
  /// means the switch is off: the screen hides the sections.
  Future<(PublicVideoFeed?, Failure?)> publicVideosResult() async {
    final (data, failure) = await tryGetJsonResult(publicVideosPath);
    if (failure != null) return (null, failure);
    return (
      PublicVideoFeed.fromJson(data ?? const <String, dynamic>{}),
      null,
    );
  }

  /// An enquiry from this app (`POST /v1/public/enquiries`), or the
  /// refusal, never thrown. A `seat_request` sends the batch and the
  /// person's preferences; the server decides what the form opens.
  Future<(Map<String, dynamic>?, Failure?)> sendEnquiry(
    Map<String, Object?> body,
  ) => tryPostJson(publicEnquiriesPath, body);

  Future<List<ConsentText>> consentTexts() async {
    final json = asMap(await _get<dynamic>(consentTextsPath));
    return [
      for (final text in asList(json['texts']))
        ConsentText.fromJson(asMap(text)),
    ];
  }

  Future<List<ConsentRecord>> consents() async {
    final json = asMap(await _get<dynamic>(consentsPath));
    return [
      for (final record in asList(json['consents']))
        ConsentRecord.fromJson(asMap(record)),
    ];
  }

  Future<(List<ConsentRecord>?, Failure?)> consentsResult() async {
    final (json, failure) = await tryGetJsonResult(consentsPath);
    if (failure != null) return (null, failure);
    return (
      [
        for (final record in asList(json?['consents']))
          ConsentRecord.fromJson(asMap(record)),
      ],
      null,
    );
  }

  Future<List<ConsentRecord>> setConsents({
    required bool shareProfile,
    required bool marketingStory,
    required int shareProfileVersion,
    required int marketingStoryVersion,
  }) async {
    final json = asMap(
      await _put<dynamic>(
        consentsPath,
        body: {
          'share_profile': shareProfile,
          'marketing_story': marketingStory,
          'text_versions': {
            'share_profile': shareProfileVersion,
            'marketing_story': marketingStoryVersion,
          },
        },
      ),
    );
    return [
      for (final record in asList(json['consents']))
        ConsentRecord.fromJson(asMap(record)),
    ];
  }

  Future<(List<ConsentRecord>?, Failure?)> setConsentsResult({
    required bool shareProfile,
    required bool marketingStory,
    required int shareProfileVersion,
    required int marketingStoryVersion,
  }) async {
    final (json, failure) = await tryPutJson(consentsPath, {
      'share_profile': shareProfile,
      'marketing_story': marketingStory,
      'text_versions': {
        'share_profile': shareProfileVersion,
        'marketing_story': marketingStoryVersion,
      },
    });
    if (failure != null) return (null, failure);
    return (
      [
        for (final record in asList(json?['consents']))
          ConsentRecord.fromJson(asMap(record)),
      ],
      null,
    );
  }

  /// The payment terms to show beside the non-refundable tick, and the
  /// `version` a payment order sends as `text_version` (contract 0.35.0).
  /// Read each time a payment screen opens. The refusal comes back as data:
  /// while payments are closed the route answers 503 `MODULE_OFF`, which a
  /// screen shows calmly instead of as a crash. A reply without a version or
  /// a text is a [ParseFailure]: the app never shows a tick beside nothing or
  /// sends a version the server did not give.
  Future<(PaymentTerms?, Failure?)> paymentTermsResult() async {
    final (json, failure) = await tryGetJsonResult(paymentTermsPath);
    if (failure != null) return (null, failure);
    final terms = PaymentTerms.fromJson(json ?? const <String, dynamic>{});
    if (!terms.usable) return (null, const ParseFailure());
    return (terms, null);
  }

  Future<StudentAccount> confirmAge() async =>
      StudentAccount.fromJson(asMap(await _post<dynamic>(ageConfirmationPath)));

  Future<JobsAccess> jobsAccess() async =>
      JobsAccess.fromJson(asMap(await _get<dynamic>(jobsAccessPath)));

  Future<CampusHandoff> campusHandoff() async =>
      CampusHandoff.fromJson(asMap(await _post<dynamic>(campusHandoffPath)));

  Future<List<PlacementPrompt>> placementPrompts() async {
    final json = asMap(await _get<dynamic>(placementPromptsPath));
    return [
      for (final prompt in asList(json['prompts']))
        PlacementPrompt.fromJson(asMap(prompt)),
    ];
  }

  /// The cards a switched-off module does not serve: returned as empty with
  /// the typed failure instead of thrown, so Home still opens.
  Future<(List<PlacementPrompt>?, Failure?)> placementPromptsResult() async {
    final (json, failure) = await tryGetJsonResult(placementPromptsPath);
    if (failure != null) return (null, failure);
    return (
      [
        for (final prompt in asList(json?['prompts']))
          PlacementPrompt.fromJson(asMap(prompt)),
      ],
      null,
    );
  }

  Future<PlacementPrompt> dismissPlacementPrompt(String id) async =>
      PlacementPrompt.fromJson(
        asMap(await _post<dynamic>('$placementPromptsPath/$id/dismiss')),
      );

  Future<Failure?> dismissPlacementPromptResult(String id) async {
    final (_, failure) = await tryPostJson(
      '$placementPromptsPath/$id/dismiss',
      {},
    );
    return failure;
  }

  Future<List<ConsentRequest>> consentRequests() async {
    final json = asMap(await _get<dynamic>(consentRequestsPath));
    return [
      for (final request in asList(json['requests']))
        ConsentRequest.fromJson(asMap(request)),
    ];
  }

  Future<(List<ConsentRequest>?, Failure?)> consentRequestsResult() async {
    final (json, failure) = await tryGetJsonResult(consentRequestsPath);
    if (failure != null) return (null, failure);
    return (
      [
        for (final request in asList(json?['requests']))
          ConsentRequest.fromJson(asMap(request)),
      ],
      null,
    );
  }

  Future<ConsentRequest> answerConsentRequest({
    required String id,
    required bool yes,
  }) async => ConsentRequest.fromJson(
    asMap(
      await _post<dynamic>(
        '$consentRequestsPath/$id/answer',
        body: {'answer': yes ? 'yes' : 'no'},
      ),
    ),
  );

  Future<Failure?> answerConsentRequestResult({
    required String id,
    required bool yes,
  }) async {
    final (_, failure) = await tryPostJson('$consentRequestsPath/$id/answer', {
      'answer': yes ? 'yes' : 'no',
    });
    return failure;
  }

  // ── The Stage 3/4 modules (#3-#6, #9) ─────────────────────────────────
  // These use the same transport as everything else (host guard, headers,
  // Idempotency-Key, session, renewer and typed Failure). They return the
  // contract's JSON shapes; screens read the keys they show.

  Future<Map<String, dynamic>> getJson(String path) async =>
      asMap(await _get<dynamic>(path));

  /// A GET whose refusal is an expected answer, not an error: null for any
  /// non-2xx reply, without throwing. Used for calls a screen keeps
  /// best-effort (for example the batches a Visitor may not read yet), so an
  /// expected 403/404 is not a crash and does not pause the debugger.
  /// A GET that returns the typed failure instead of throwing it, for a
  /// screen that wants to show the real cause without the debugger stopping.
  Future<(Map<String, dynamic>?, Failure?)> tryGetJsonResult(String path) =>
      _tryJson(() => _dio.get<dynamic>(path, options: _acceptAll(null)));

  Future<Map<String, dynamic>?> tryGetJson(String path) async =>
      (await tryGetJsonResult(path)).$1;

  Future<Map<String, dynamic>> postJson(String path, [Object? body]) async =>
      asMap(await _post<dynamic>(path, body: body));

  /// Records that this visitor opened a free lecture, for the CRM lead.
  /// Best effort: a refused event must not stop the lecture opening.
  Future<void> markVisitorLectureWatched(String id) async {
    try {
      await tryPostJson('/v1/visitor/lectures/$id/watched', {});
    } catch (_) {
      // Best effort; the lecture still opens.
    }
  }

  /// A POST whose refusal is returned instead of thrown. The write either
  /// returns the reply, or `(null, failure)`, so a 400 validation answer can
  /// be shown to the student without the debugger stopping on the throw.
  Future<(Map<String, dynamic>?, Failure?)> tryPostJson(
    String path, [
    Object? body,
  ]) => _tryJson(
    () => _dio.post<dynamic>(path, data: body, options: _acceptAll(null)),
  );

  Future<Map<String, dynamic>> putJson(String path, [Object? body]) async =>
      asMap(await _put<dynamic>(path, body: body));

  /// Same as [tryPostJson], for a PUT.
  Future<(Map<String, dynamic>?, Failure?)> tryPutJson(
    String path, [
    Object? body,
  ]) => _tryJson(
    () => _dio.put<dynamic>(path, data: body, options: _acceptAll(null)),
  );

  Future<(Map<String, dynamic>?, Failure?)> _tryJson(
    Future<Response<dynamic>> Function() call,
  ) async {
    try {
      final response = await _sendResponse(call);
      final status = response.statusCode;
      if (status == null || status < 200 || status >= 300) {
        return (null, Failure.fromResponse(response));
      }
      return (asMap(response.data), null);
    } on Failure catch (failure) {
      return (null, failure);
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  Future<Map<String, dynamic>> patchJson(String path, [Object? body]) async =>
      asMap(
        await _send<dynamic>(
          () =>
              _dio.patch<dynamic>(path, data: body, options: _acceptAll(null)),
        ),
      );

  Future<(Map<String, dynamic>?, Failure?)> tryPatchJson(
    String path, [
    Object? body,
  ]) => _tryJson(
    () => _dio.patch<dynamic>(path, data: body, options: _acceptAll(null)),
  );

  Future<void> deletePath(String path) async {
    await _send<dynamic>(
      () => _dio.delete<dynamic>(path, options: _acceptAll(null)),
    );
  }

  Future<(Map<String, dynamic>?, Failure?)> tryDeletePath(String path) =>
      _tryJson(() => _dio.delete<dynamic>(path, options: _acceptAll(null)));

  /// A multipart write with one file (the ID document, a placement proof).
  Future<Map<String, dynamic>> uploadMultipart({
    required String path,
    required Map<String, String> fields,
    required String filePath,
    String fileField = 'file',
  }) async {
    final (data, failure) = await tryUploadMultipart(
      path: path,
      fields: fields,
      filePath: filePath,
      fileField: fileField,
    );
    if (failure != null) throw failure;
    return data!;
  }

  /// The multipart write, with an HTTP refusal returned as data instead of
  /// thrown. Used where a 409/403 is an expected answer, e.g. an unlinked
  /// account uploading a placement proof.
  Future<(Map<String, dynamic>?, Failure?)> tryUploadMultipart({
    required String path,
    required Map<String, String> fields,
    required String filePath,
    String fileField = 'file',
  }) async {
    try {
      final form = FormData.fromMap({
        ...fields,
        fileField: await _file(filePath),
      });
      final response = await _sendResponse<dynamic>(
        () => _dio.post<dynamic>(path, data: form, options: _acceptAll(null)),
      );
      final status = response.statusCode;
      if (status == null || status < 200 || status >= 300) {
        return (null, Failure.fromResponse(response));
      }
      return (asMap(response.data), null);
    } on Failure catch (failure) {
      return (null, failure);
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  /// The file with the type its extension names. The servers check the MIME
  /// type (JPEG, PNG or PDF), not only the extension; without this a picked
  /// letter was sent as `application/octet-stream` and refused.
  static Future<MultipartFile> _file(String path) async =>
      MultipartFile.fromFile(path, contentType: mediaTypeForFile(path));

  /// The ID document upload: JPEG, PNG or PDF, at most 5 MB; only the last
  /// four characters of the number are sent (contract, `/id-document`).
  Future<Map<String, dynamic>> uploadIdDocument({
    required String registrationId,
    required String filePath,
    required String idType,
    required String idLast4,
  }) async {
    final form = FormData.fromMap({
      'file': await _file(filePath),
      'id_type': idType,
      'id_last4': idLast4,
    });
    return asMap(
      await _send<dynamic>(
        () => _dio.post<dynamic>(
          '/v1/me/registrations/$registrationId/id-document',
          data: form,
          options: _acceptAll(null),
        ),
      ),
    );
  }

  /// Hands a 4xx/5xx reply back as a [Response] instead of a raw
  /// [DioException], so [Failure.fromResponse] can make the typed [Failure]
  /// without an exception being thrown and paused on in the debugger.
  static Options _acceptAll(Options? options) =>
      (options ?? Options()).copyWith(validateStatus: (_) => true);

  Future<T> _get<T>(String path, {Options? options}) =>
      _send<T>(() => _dio.get<T>(path, options: _acceptAll(options)));

  Future<T> _post<T>(String path, {Object? body, Options? options}) => _send<T>(
    () => _dio.post<T>(path, data: body, options: _acceptAll(options)),
  );

  Future<T> _put<T>(String path, {Object? body, Options? options}) => _send<T>(
    () => _dio.put<T>(path, data: body, options: _acceptAll(options)),
  );

  Future<T> _send<T>(Future<Response<T>> Function() call) async {
    final response = await _sendResponse(call);
    final status = response.statusCode;
    if (status == null || status < 200 || status >= 300) {
      throw Failure.fromResponse(response);
    }
    return response.data as T;
  }

  /// The reply as dio gave it back, mapped to a typed [Failure] only for a
  /// transport error. Kept apart from [_send] for callers where a 4xx is an
  /// expected answer (for example a 404 meaning "this account is not linked
  /// yet"): they inspect the status and never throw for it.
  Future<Response<T>> _sendResponse<T>(
    Future<Response<T>> Function() call,
  ) async {
    try {
      return await call();
    } on DioException catch (error) {
      throw error.asFailure;
    }
  }
}
