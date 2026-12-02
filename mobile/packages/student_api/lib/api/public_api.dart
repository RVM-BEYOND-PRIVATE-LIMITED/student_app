//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class PublicApi {
  PublicApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// An enquiry from the website or the app (no sign-in)
  ///
  /// Stored first, then delivered to the CRM (one lead per phone: created or merged, with the page, form type and UTM fields). 202 means it is stored. The same phone, form type and page again within 10 minutes is the same enquiry. 5 an hour per phone, 20 per address. Form type `company` (a company that wants to hire) goes to the placement team, never the CRM. Each form type opens on its own (switch `website_enquiries`, then the setting's list of open forms); a closed one answers 503 `MODULE_OFF`. Leave `company_website` out: it is a trap field for bots. 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [EnquiryCreate] enquiryCreate (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> createEnquiryWithHttpInfo(String idempotencyKey, EnquiryCreate enquiryCreate, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/public/enquiries';

    // ignore: prefer_final_locals
    Object? postBody = enquiryCreate;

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

  /// An enquiry from the website or the app (no sign-in)
  ///
  /// Stored first, then delivered to the CRM (one lead per phone: created or merged, with the page, form type and UTM fields). 202 means it is stored. The same phone, form type and page again within 10 minutes is the same enquiry. 5 an hour per phone, 20 per address. Form type `company` (a company that wants to hire) goes to the placement team, never the CRM. Each form type opens on its own (switch `website_enquiries`, then the setting's list of open forms); a closed one answers 503 `MODULE_OFF`. Leave `company_website` out: it is a trap field for bots. 
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   A new random value for each action (a UUID is fine), reused only to retry that same action.
  ///
  /// * [EnquiryCreate] enquiryCreate (required):
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<EnquiryReceived?> createEnquiry(String idempotencyKey, EnquiryCreate enquiryCreate, { String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await createEnquiryWithHttpInfo(idempotencyKey, enquiryCreate, xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'EnquiryReceived',) as EnquiryReceived;
    
    }
    return null;
  }

  /// Batches people can still join (no sign-in)
  ///
  /// The same list the website shows under \"Batches you can still join\" (#695): real batches starting from 3 days ago (still joinable) to 30 days ahead, offline or hybrid, each in one of 15 course families, and each centre's regular weekly timings for weeks with no batch yet (`projected: true`, \"Regular timing\": no batch id and no seat, fill or demand badge). Every number is a real count (seats from the roster, enquiries, admissions); `seats_left` only at 3 or fewer free seats, `asked_today` only from 3 enquiries. Never a faculty name, a batch name or anyone on a roster. Switch `website_batches` not on: `enabled` false and no items. Cached 1 minute. 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  ///
  /// * [String] family:
  ///   One family's batches, by its slug (see `families`).
  ///
  /// * [int] branchId:
  ///   One centre's batches.
  Future<Response> listPublicBatchesWithHttpInfo({ String? xAppVersion, String? family, int? branchId, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/public/batches';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (family != null) {
      queryParams.addAll(_queryParams('', 'family', family));
    }
    if (branchId != null) {
      queryParams.addAll(_queryParams('', 'branch_id', branchId));
    }

    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Batches people can still join (no sign-in)
  ///
  /// The same list the website shows under \"Batches you can still join\" (#695): real batches starting from 3 days ago (still joinable) to 30 days ahead, offline or hybrid, each in one of 15 course families, and each centre's regular weekly timings for weeks with no batch yet (`projected: true`, \"Regular timing\": no batch id and no seat, fill or demand badge). Every number is a real count (seats from the roster, enquiries, admissions); `seats_left` only at 3 or fewer free seats, `asked_today` only from 3 enquiries. Never a faculty name, a batch name or anyone on a roster. Switch `website_batches` not on: `enabled` false and no items. Cached 1 minute. 
  ///
  /// Parameters:
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  ///
  /// * [String] family:
  ///   One family's batches, by its slug (see `families`).
  ///
  /// * [int] branchId:
  ///   One centre's batches.
  Future<PublicBatchFeed?> listPublicBatches({ String? xAppVersion, String? family, int? branchId, Future<void>? abortTrigger, }) async {
    final response = await listPublicBatchesWithHttpInfo(xAppVersion: xAppVersion, family: family, branchId: branchId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PublicBatchFeed',) as PublicBatchFeed;
    
    }
    return null;
  }

  /// The branches (no sign-in)
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> listPublicBranchesWithHttpInfo({ String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/public/branches';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// The branches (no sign-in)
  ///
  /// Parameters:
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<PublicBranchList?> listPublicBranches({ String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await listPublicBranchesWithHttpInfo(xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PublicBranchList',) as PublicBranchList;
    
    }
    return null;
  }

  /// Courses, prices and next batches (no sign-in)
  ///
  /// For the website and the app's visitor area. Every course on sale (all of them unless one is hidden), with the price in paise read live from the price list, and the next batches per branch: start date, weekdays (0 = Sunday) and timings only. Never a faculty name or a seat count. Cached 2 minutes. Since 0.39.0 (#695, with migration 20261231000126): a course lists the batches that name it among 1 to 3 courses or that are in its course family, from 3 days ago (still joinable), full batches left out, each with its `batch_id`. 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<Response> listPublicCoursesWithHttpInfo({ String? xAppVersion, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/public/courses';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Courses, prices and next batches (no sign-in)
  ///
  /// For the website and the app's visitor area. Every course on sale (all of them unless one is hidden), with the price in paise read live from the price list, and the next batches per branch: start date, weekdays (0 = Sunday) and timings only. Never a faculty name or a seat count. Cached 2 minutes. Since 0.39.0 (#695, with migration 20261231000126): a course lists the batches that name it among 1 to 3 courses or that are in its course family, from 3 days ago (still joinable), full batches left out, each with its `batch_id`. 
  ///
  /// Parameters:
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  Future<PublicCourseList?> listPublicCourses({ String? xAppVersion, Future<void>? abortTrigger, }) async {
    final response = await listPublicCoursesWithHttpInfo(xAppVersion: xAppVersion, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PublicCourseList',) as PublicCourseList;
    
    }
    return null;
  }

  /// The website's videos, for the app (no sign-in)
  ///
  /// The video library Marketing keeps in Website > Content (#697): student stories, placement and course videos, YouTube Shorts and Instagram reels, in the website's order (pinned first). Filter by tag (e.g. story, placement), course family or branch. Title, caption, poster and links only. Switch `website_content` not on: `enabled` false and no videos. Cached 1 minute. 
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  ///
  /// * [String] tag:
  ///   One tag, e.g. story or placement.
  ///
  /// * [String] family:
  ///   One course family slug (see /v1/public/batches families).
  ///
  /// * [int] branchId:
  Future<Response> listPublicVideosWithHttpInfo({ String? xAppVersion, String? tag, String? family, int? branchId, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/public/videos';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (tag != null) {
      queryParams.addAll(_queryParams('', 'tag', tag));
    }
    if (family != null) {
      queryParams.addAll(_queryParams('', 'family', family));
    }
    if (branchId != null) {
      queryParams.addAll(_queryParams('', 'branch_id', branchId));
    }

    if (xAppVersion != null) {
      headerParams[r'X-App-Version'] = parameterToString(xAppVersion);
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// The website's videos, for the app (no sign-in)
  ///
  /// The video library Marketing keeps in Website > Content (#697): student stories, placement and course videos, YouTube Shorts and Instagram reels, in the website's order (pinned first). Filter by tag (e.g. story, placement), course family or branch. Title, caption, poster and links only. Switch `website_content` not on: `enabled` false and no videos. Cached 1 minute. 
  ///
  /// Parameters:
  ///
  /// * [String] xAppVersion:
  ///   The app's version, for example 1.2.0. The web version sends none.
  ///
  /// * [String] tag:
  ///   One tag, e.g. story or placement.
  ///
  /// * [String] family:
  ///   One course family slug (see /v1/public/batches families).
  ///
  /// * [int] branchId:
  Future<PublicVideoList?> listPublicVideos({ String? xAppVersion, String? tag, String? family, int? branchId, Future<void>? abortTrigger, }) async {
    final response = await listPublicVideosWithHttpInfo(xAppVersion: xAppVersion, tag: tag, family: family, branchId: branchId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PublicVideoList',) as PublicVideoList;
    
    }
    return null;
  }
}
