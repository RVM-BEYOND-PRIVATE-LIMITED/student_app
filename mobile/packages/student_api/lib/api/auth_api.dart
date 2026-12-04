//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class AuthApi {
  AuthApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// End this session
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> logoutWithHttpInfo(String idempotencyKey, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/auth/logout';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// End this session
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<void> logout(String idempotencyKey, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await logoutWithHttpInfo(idempotencyKey, xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// A challenge for fingerprint or face sign-in (web)
  ///
  /// 0.46.0. The web version only. Pass `options` to the browser (`navigator.credentials.get`); the browser shows the student's passkeys for this site, so nothing is typed. 404 while passkeys are off (`Config.passkey_sign_in` false). 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  ///
  /// * [Map<String, Object?>] requestBody:
  Future<Response> passkeySignInOptionsWithHttpInfo(String idempotencyKey, { String? xAppVersion, Map<String, Object?>? requestBody, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/auth/passkey/options';

    // ignore: prefer_final_locals
    Object? postBody = requestBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// A challenge for fingerprint or face sign-in (web)
  ///
  /// 0.46.0. The web version only. Pass `options` to the browser (`navigator.credentials.get`); the browser shows the student's passkeys for this site, so nothing is typed. 404 while passkeys are off (`Config.passkey_sign_in` false). 
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  ///
  /// * [Map<String, Object?>] requestBody:
  Future<PasskeyChallenge?> passkeySignInOptions(String idempotencyKey, { String? xAppVersion, Map<String, Object?>? requestBody, Future<void>? abortTrigger, }) async {
    final response = await passkeySignInOptionsWithHttpInfo(idempotencyKey, xAppVersion: xAppVersion, requestBody: requestBody, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PasskeyChallenge',) as PasskeyChallenge;
    
    }
    return null;
  }

  /// Swap a refresh token for a new pair
  ///
  /// Every refresh token is used once. Sending an old one again ends every session of that sign-in. If the reply to a refresh is lost on a bad network, sending the same token again from the same install shortly afterwards still works once.  The web version sends no body: the cookie carries the token, and the request must come from an allowed origin. 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  ///
  /// * [RefreshRequest] refreshRequest:
  Future<Response> refreshSessionWithHttpInfo(String idempotencyKey, { String? xAppVersion, RefreshRequest? refreshRequest, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/auth/refresh';

    // ignore: prefer_final_locals
    Object? postBody = refreshRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Swap a refresh token for a new pair
  ///
  /// Every refresh token is used once. Sending an old one again ends every session of that sign-in. If the reply to a refresh is lost on a bad network, sending the same token again from the same install shortly afterwards still works once.  The web version sends no body: the cookie carries the token, and the request must come from an allowed origin. 
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  ///
  /// * [RefreshRequest] refreshRequest:
  Future<TokenPair?> refreshSession(String idempotencyKey, { String? xAppVersion, RefreshRequest? refreshRequest, Future<void>? abortTrigger, }) async {
    final response = await refreshSessionWithHttpInfo(idempotencyKey, xAppVersion: xAppVersion, refreshRequest: refreshRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'TokenPair',) as TokenPair;
    
    }
    return null;
  }

  /// Send a sign-in code to a phone
  ///
  /// The code goes on WhatsApp; if that cannot be sent it goes by SMS at once. The reply is the same whether or not the phone already has an account. While the app is open only to a pilot, a phone outside it gets the same reply and no message; every reply then carries `pilot: true`, so the app should not say that a code was sent. When the app is closed to everyone the reply is 503 `MODULE_OFF`. 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [OtpRequest] otpRequest (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> requestOtpWithHttpInfo(String idempotencyKey, OtpRequest otpRequest, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/auth/otp/request';

    // ignore: prefer_final_locals
    Object? postBody = otpRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Send a sign-in code to a phone
  ///
  /// The code goes on WhatsApp; if that cannot be sent it goes by SMS at once. The reply is the same whether or not the phone already has an account. While the app is open only to a pilot, a phone outside it gets the same reply and no message; every reply then carries `pilot: true`, so the app should not say that a code was sent. When the app is closed to everyone the reply is 503 `MODULE_OFF`. 
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [OtpRequest] otpRequest (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<OtpChallenge?> requestOtp(String idempotencyKey, OtpRequest otpRequest, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await requestOtpWithHttpInfo(idempotencyKey, otpRequest, xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'OtpChallenge',) as OtpChallenge;
    
    }
    return null;
  }

  /// Send the same code again by SMS
  ///
  /// Once per challenge, after `resend_available_at`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [OtpResend] otpResend (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> resendOtpWithHttpInfo(String idempotencyKey, OtpResend otpResend, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/auth/otp/resend';

    // ignore: prefer_final_locals
    Object? postBody = otpResend;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Send the same code again by SMS
  ///
  /// Once per challenge, after `resend_available_at`.
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [OtpResend] otpResend (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<OtpChallenge?> resendOtp(String idempotencyKey, OtpResend otpResend, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await resendOtpWithHttpInfo(idempotencyKey, otpResend, xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'OtpChallenge',) as OtpChallenge;
    
    }
    return null;
  }

  /// Sign in with fingerprint or face (web)
  ///
  /// 0.46.0. The browser's answer to the challenge. Replies as a code sign-in does, always as the web version (the refresh token in the cookie). 401 `PASSKEY_FAILED`: the challenge was used or expired, the passkey was removed, or the check failed; offer the password. 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [PasskeySignIn] passkeySignIn (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> signInWithPasskeyWithHttpInfo(String idempotencyKey, PasskeySignIn passkeySignIn, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/auth/passkey/sign-in';

    // ignore: prefer_final_locals
    Object? postBody = passkeySignIn;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Sign in with fingerprint or face (web)
  ///
  /// 0.46.0. The browser's answer to the challenge. Replies as a code sign-in does, always as the web version (the refresh token in the cookie). 401 `PASSKEY_FAILED`: the challenge was used or expired, the passkey was removed, or the check failed; offer the password. 
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [PasskeySignIn] passkeySignIn (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<SignedIn?> signInWithPasskey(String idempotencyKey, PasskeySignIn passkeySignIn, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await signInWithPasskeyWithHttpInfo(idempotencyKey, passkeySignIn, xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SignedIn',) as SignedIn;
    
    }
    return null;
  }

  /// Sign in with the phone number or username and a password
  ///
  /// 0.46.0 (KP, 4 Dec 2026). Replies as a code sign-in does: the account, and the pair (the web version's refresh token in the cookie). One app session and one web session per account, as with a code.  - 401 `INVALID_LOGIN`: not this password, an unknown phone or username, or an account with no password yet.   The reply is the same for each, so it never says which accounts exist. Offer \"Sign in with an SMS code\". - 429 `PASSWORD_LOCKED` (`details.retry_after`, seconds): five wrong passwords in a row lock password sign-in   for 15 minutes. The SMS code still works. - 409 `NEEDS_SMS_CODE`: the password is right, but this phone is not the account's handset (a new phone,   a reinstall, or the first time in the app). Sign in once with a code; that moves the account here as   today, and the password works on this phone from then on. - 404 `NOT_FOUND`: password sign-in is off (`Config.password_sign_in` false). 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [PasswordSignIn] passwordSignIn (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> signInWithPasswordWithHttpInfo(String idempotencyKey, PasswordSignIn passwordSignIn, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/auth/password/sign-in';

    // ignore: prefer_final_locals
    Object? postBody = passwordSignIn;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Sign in with the phone number or username and a password
  ///
  /// 0.46.0 (KP, 4 Dec 2026). Replies as a code sign-in does: the account, and the pair (the web version's refresh token in the cookie). One app session and one web session per account, as with a code.  - 401 `INVALID_LOGIN`: not this password, an unknown phone or username, or an account with no password yet.   The reply is the same for each, so it never says which accounts exist. Offer \"Sign in with an SMS code\". - 429 `PASSWORD_LOCKED` (`details.retry_after`, seconds): five wrong passwords in a row lock password sign-in   for 15 minutes. The SMS code still works. - 409 `NEEDS_SMS_CODE`: the password is right, but this phone is not the account's handset (a new phone,   a reinstall, or the first time in the app). Sign in once with a code; that moves the account here as   today, and the password works on this phone from then on. - 404 `NOT_FOUND`: password sign-in is off (`Config.password_sign_in` false). 
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [PasswordSignIn] passwordSignIn (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<SignedIn?> signInWithPassword(String idempotencyKey, PasswordSignIn passwordSignIn, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await signInWithPasswordWithHttpInfo(idempotencyKey, passwordSignIn, xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SignedIn',) as SignedIn;
    
    }
    return null;
  }

  /// Sign in with the code
  ///
  /// Finds or creates the account, binds this device and opens a session. The app keeps the refresh token in secure storage. The web version gets the refresh token as an httpOnly cookie instead, and `refresh_token` is absent from the reply.  One phone at a time: signing in on a new phone (or after a reinstall, which makes a new `install_id`) replaces the old one at once, for every account, linked to an admission or not. The old phone's app session ends and an open handset request for that account is cancelled (0.44.1, migration 20261231000192). Before that migration a linked student got 409 `DEVICE_CHANGE_NEEDS_CENTRE` and the centre approved the new phone.  0.33.0 (#639): on Android, `device.integrity_token` is checked while Play Integrity is enforced; a phone that fails it gets 409 `DEVICE_INTEGRITY_FAILED` (`details.reason`) and nothing is signed in. 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [OtpVerify] otpVerify (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> verifyOtpWithHttpInfo(String idempotencyKey, OtpVerify otpVerify, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/auth/otp/verify';

    // ignore: prefer_final_locals
    Object? postBody = otpVerify;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Sign in with the code
  ///
  /// Finds or creates the account, binds this device and opens a session. The app keeps the refresh token in secure storage. The web version gets the refresh token as an httpOnly cookie instead, and `refresh_token` is absent from the reply.  One phone at a time: signing in on a new phone (or after a reinstall, which makes a new `install_id`) replaces the old one at once, for every account, linked to an admission or not. The old phone's app session ends and an open handset request for that account is cancelled (0.44.1, migration 20261231000192). Before that migration a linked student got 409 `DEVICE_CHANGE_NEEDS_CENTRE` and the centre approved the new phone.  0.33.0 (#639): on Android, `device.integrity_token` is checked while Play Integrity is enforced; a phone that fails it gets 409 `DEVICE_INTEGRITY_FAILED` (`details.reason`) and nothing is signed in. 
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [OtpVerify] otpVerify (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<SignedIn?> verifyOtp(String idempotencyKey, OtpVerify otpVerify, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await verifyOtpWithHttpInfo(idempotencyKey, otpVerify, xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SignedIn',) as SignedIn;
    
    }
    return null;
  }
}
