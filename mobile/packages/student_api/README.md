# student_api
The `/v1` surface of Stage 1A: sign-in, linking a student to their admission, consents and
the age tick, Jobs access, the Campus hand-off and the prompts that come back from Campus.

Changes in 0.48.0 (captions for our own videos, student_app #123, 5 Dec 2026; migration 20261231000211):
  - `PlaybackStarted` gains `captions` when `provider` is `self`: one item per language the video has, each with
    `lang` (`en` or `hi`), `label` (the language's own name, to show in the on/off control) and `vtt` (the
    captions as WebVTT text, at most 512 KB). An empty list: the video has no captions. Load the text as the
    player's caption track; the student turns it on and off. Absent for `vdocipher` (VdoCipher shows its own).
Additive: older apps ignore the new field.

Changes in 0.47.0 (the student portal gaps, KP 4 Dec 2026; migration 20261231000196; the switch `student_feedback`):
  - `GET /v1/me/attendance`: each item of `batches` gains the batch's `batch_name`, `faculty_name`, `courses`,
    `start_date`, `end_date`, `start_time`, `end_time`, `days`, `mode`, `room`, `branch_name`, `joined_on` and
    `to_date` (the batch's figures from its start to today), and every batch that ran in the range is listed even
    with no session in it. New `course_to_date`: the figures for the whole course so far. The range rule is
    unchanged (at most 62 days a request): show a month at a time and move by month.
  - `GET /v1/me/fees` gains `follow_ups`: how many times RVM followed up the fees, how many were answered, the
    last date, and each one's date, channel (`call`, `whatsapp`, `message`, `visit`) and outcome (`answered`,
    `not_answered`, `called`). Never the staff's notes or names.
  - New `GET`/`PUT /v1/me/feedback`: the student rates each current batch's faculty and course, the centre and
    the app (1 to 5 stars, a comment of at most 500 characters), once a calendar month per target; saving again
    in the month edits it. Private to RVM staff; the student sees their own and RVM's reply. 409
    `NOT_YOUR_BATCH`, 409 `NO_FACULTY`, 409 `NOT_LINKED`; 503 `MODULE_OFF` while the switch is off.
  - `POST /v1/me/payment-orders`: the description now says what 0.43.0 made true: an instalment or balance order
    takes any `amount_paise` from Rs 1 up to the balance.
All additive: older apps ignore the new fields.

Changes in 0.46.0 (password sign-in, KP 4 Dec 2026; migration 20261231000187; the switch `student_password`):
a student signs in with a password, using the phone number or a username they choose, so the SMS code is needed
only for the first sign-in, a new phone, and a forgotten password. In the web version a student can also sign
in with fingerprint or face (a passkey).
  - `POST /v1/auth/password/sign-in` replies as `POST /v1/auth/otp/verify` does (`SignedIn`; the web version's
    refresh token in the cookie). A wrong login, an unknown one and an account with no password all answer
    401 `INVALID_LOGIN`. Five wrong passwords lock password sign-in for 15 minutes: 429 `PASSWORD_LOCKED`
    (`details.retry_after`); the SMS code still works. On a phone that is not the account's handset the right
    password answers 409 `NEEDS_SMS_CODE`: sign in with a code, which moves the account to this phone as today.
  - `POST /v1/auth/passkey/options` and `POST /v1/auth/passkey/sign-in`: the web version's fingerprint or face
    sign-in (WebAuthn; pass `options` to `navigator.credentials.get`).
  - `Me.sign_in` (present while the switch is open for the account): `needs_password` true means the student
    signed in with a code and has no password yet; the app and the web version ask for one before anything else.
  - `PUT /v1/me/password` (no current password needed for the first one, or within 15 minutes of a sign-in with
    an SMS code: \"Forgot password?\"), `PUT /v1/me/username`, and `/v1/me/passkeys` in the web version.
  - `Config` gains `password_sign_in` and `passkey_sign_in`: which sign-in forms to show.
Additive: older apps keep signing in with codes, and every new route answers 404 until the switch is open.

Changes in 0.45.0 (feedback on recorded videos, 4 Dec 2026): `GET /v1/videos/{id}/feedback` and
`PUT /v1/videos/{id}/feedback`. A student rates a video they have opened (1 to 5 stars) with an optional comment
of at most 500 characters; saving again edits it. The answer carries `can_give` (false until the video has been
opened once) and the student's own feedback with RVM's reply, if any. Feedback is private to RVM staff: no
student sees another's. A video never opened answers 409 `NOT_WATCHED`. Additive: older apps keep working.

Changes in 0.44.1 (4 Dec 2026): `POST /v1/auth/otp/verify` no longer answers 409
`DEVICE_CHANGE_NEEDS_CENTRE` to anyone once migration 20261231000192 is applied: a student who signs in on a
new phone, or reinstalls the app, moves the account to it at once, and the old phone's app session ends.
The code stays in the list for older servers; apps keep handling it. Nothing else changes.

Changes in 0.44.0 (recorded videos from storage, 3 Dec 2026): every `VideoLibrary` item gains
`description` and `thumbnail_url` (a picture of the video; a link valid for a few hours, null when there is
none). `PlaybackStarted` gains `thumbnail_url` (the poster to show while the video loads), and its
`stream_url` may now be a time-limited storage link rather than our own address: play it the same way. When a
link lapses (a long pause) or the connection fails, start the playback again: within the resume window it spends
no view, and `last_position_s` says where to carry on. Additive: older apps keep working.

Changes in 0.43.1 (3 Dec 2026): `POST /v1/auth/otp/verify` no longer answers 409
`DEVICE_CHANGE_NEEDS_CENTRE` to a phone on the pilot list while the app is in pilot: the new phone
replaces the old one (migration 20261231000183). Nothing else changes.

Changes in 0.43.0 (#832, Pack 03 web gaps): `PaymentOrderCreate.amount_paise` is honoured for
every fee purpose, from Rs 1 up to the balance; `RegistrationFields` and `Registration` gain
`qualification`; `POST /v1/me/registrations/{id}/id-document` takes an optional `side`
(`front`/`back`) and `Registration` lists `id_documents`; new `GET /v1/community/search?q=`
searches the signed-in student's own groups and returns `CommunityFeed`. Additive: older
replies and apps are unchanged.

Changes in 0.42.0 (#784, Pack 03): new `GET /v1/me/coins` (balance, level, day streak and the
ledger) and `GET /v1/me/leaderboard` (the week in my batch). `ClassItem` gains `batch_name`,
`mode`, `can_join`, `join_reason`, `join_link` and `starts_in_min`; `VideoLibrary` gains
`access_ends_on`; `TestScores` gains `tests_taken`, `tests_planned` and `upcoming`;
`MockRoles` gains `question_count`, `minutes`, `attempts` and `last_attempt`, with
`GET /v1/quizzes/mock/attempts/{id}` for the result and `GET /v1/interview-packs/{id}/download`
for an offline copy. `Course` and `PublicCourseList` gain `family`, `family_name` and
`short_name`; `Admission` gains `date_of_admission`, `email` and `batch`. The community
gains a photo upload, `media` on a post, a share link that still needs a signed-in member,
`my_report`/`can_moderate`, undo report and `GET /v1/community/posts/{id}`. Additive: older
replies and older apps are unchanged.

Changes in 0.41.0 (#696): `EnquiryCreate` gains `seat_request`, `demo_class` and `centre_visit`
form types and the optional `batch_id`, `preferred_slot`, `start_when`, `qualification` and
`preferred_date`. They are stored on the enquiry and carried into the Sales CRM lead
(centre, batch, slot, \"can start this week\", qualification, hot tag). Additive: the five
original forms and their replies are unchanged.

Changes in 0.38.0 (#698, \"Continue watching\"): every `VideoLibrary` item gains `last_position_s` (the second
the student last stopped at; null when the video was never started) and `last_watched_at`. New
`GET /v1/me/videos/continue`: the started and unfinished videos, newest first. `PlaybackStarted` gains
`last_position_s`: where the player starts from. `POST /v1/playback/sessions/{id}/end` takes an optional body
`{ position_s }`. The heartbeat's `position_s` is where the player IS (the server keeps the furthest second
itself), and the app also sends one beat on pause. Additive: an app from before 0.38.0 keeps working.

Changes in 0.37.0 (#686): `Config` gains `sign_in_public`, true only while the `student_app` switch is on for
everyone. During a pilot `sign_in_open` is true (the app shows its sign-in form; listed phones get a code) and
`sign_in_public` is false, so the website's student links and the web version stay closed to the public. The same
value for every caller. An addition; older apps ignore it.

Changes in 0.36.0: `Config` gains `sign_in_open`, true while the student app is open for sign-in (the
`student_app` switch is on or in pilot). While it is false every sign-in answers `MODULE_OFF`, so the web version
and the website show that the app is not open yet instead of a sign-in form. The same value for every caller; it
says nothing about pilot phones. An addition; older apps ignore it.

Changes in 0.35.1: the descriptions of `Referral.reward_paise` and `friend_discount_paise` are quoted (an
unquoted comma split one into a stray property). No change to any route or reply.

Changes in 0.35.0 (student_app #89): `GET /v1/me/payment-terms` gives the non-refundable line to show with the
tick before paying, in the account's language, and its `version`: the `text_version` a payment order sends. A
new text comes with a new version; an order that sends an older one is refused `ACCEPTANCE_REQUIRED`, and the
app reads the terms again. `Registration` gains `joining_payment` (`referral_discount_paise`, `payable_paise`,
`min_paise`): the server takes an applied referral's discount off the fee, so the first payment is from
`min_paise` to `payable_paise` and the app never subtracts anything; null once the account has an admission.
`Referral` gains `items` (one per friend, newest first, at most 100: the friend's phone masked, `applied`,
`joined` or `rewarded`, and the reward with its amount, payout status and `paid_at`), `reward_paise` and
`friend_discount_paise`. All additions; older apps ignore them.

Changes in 0.34.0: a student who left a course midway and came back on an add-on admission (20 Nov 2026).
`GET /v1/me/admissions/history` lists the student's earlier admissions, read-only: courses, how each closed
(`midway_dropout`, `dropout`, `old_portal`), the fees, what was paid and what was written off, its batches and
receipts. The account is linked to the add-on by the centre, so every other route already serves the new course.
`Complaint` gains an optional `earlier_course` (on the list only): raised under the earlier admission. Older apps
ignore both.

Changes in 0.33.0: Play Integrity (#639). The Android app sends an optional `integrity_token` in `device` at
`POST /v1/auth/otp/verify` and in the body of `POST /v1/playback/sessions`: the token Google Play Integrity gives
for the nonce base64url(SHA-256(\"rvm-integrity:v1:<kind>:<id>:<install_id>\")) without padding, where kind and id
are `sign_in` and the challenge_id, or `playback` and the video_id. While the server enforces the check, a phone
that fails it (rooted, an emulator, an app not from Play, a stale, reused or missing token) gets 409
`DEVICE_INTEGRITY_FAILED` with `details.reason`: device, app, stale, request, invalid, replayed or missing.
`DEVICE_NOT_TRUSTED` (not the bound phone) is unchanged. Older apps send no token and are refused only once the
check is enforced for them. The web version and iOS are not checked.

Changes in 0.30.0: the sign-in code reply (`OtpChallenge`) has two optional fields (#570, #203). `pilot: true`
while the app is open only to a pilot list: the reply is then the same for every number, sent or not, so the app
shows wording that is true either way instead of \"we sent a code\". `sms_fallback_at`, when the code went on
WhatsApp and the automatic SMS fallback is on: unless WhatsApp has confirmed delivery by then, the same code goes
by SMS. A number outside the pilot is answered with the channel a real request would use now, never WhatsApp
when WhatsApp cannot be sent. Older apps ignore both fields.

Changes in 0.29.0: the admission-number request of 0.28.0 is a field, not a state. `POST /v1/me/link/auto` answers
`needs_centre` with `admission_number_required: true` (a new optional field) instead of the state
`needs_admission_number`, which is removed again: a new response enum value breaks clients built on an older
contract, and an app that does not know the field shows \"Ask your centre\". No other change.

Changes in 0.28.0: `POST /v1/me/link/auto` takes an optional body `{admission_number}` (#211; off unless set).

Changes in 0.27.0: posting and commenting in the community answer 403 `COMMUNITY_MUTED` with `details.until` while
the member is muted after repeated upheld reports (#296; off unless the centre sets it). No new path or field.

Changes in 0.25.0: `POST /v1/public/enquiries` takes `consent_version`, the version of the consent line's text; the
CRM keeps it with the tick on the lead (#276). Picked up by the website's form and the student app.

Changes in 0.24.0: `GET` and `PUT /v1/me/preferences`, the theme (`ThemePreference`, `ThemeChoice`, #450),
reachable before onboarding is finished. Picked up by the student app's generated client and the web version.

Rules every reply follows:

* Errors have one shape, `Error`: `code` is what the app branches on; `message` is English
  for a log or a fallback line and is never shown as the only text.
* Every POST, PUT, PATCH and DELETE needs an `Idempotency-Key` header. The same key with the
  same body replays the first reply (header `Idempotent-Replayed: true`); the same key with
  another body is a 409. A reply that carries tokens is never stored: a replay mints a fresh
  pair for the same session.
* The app sends `X-App-Version`. Below the minimum the server answers 426
  `UPGRADE_REQUIRED` on every route except `GET /v1/config`. The web version sends no
  version and is never gated.
* Money is integer paise (`*_paise`). Phone numbers are never returned in full except the
  student's own, masked, in `phone_masked`.
* Every reply carries `X-Request-Id`; quote it when reporting a problem.
* Onboarding: until the student has ticked \"I am 18 or above\" and given the required consent
  line once, every signed-in route except `/v1/me`, `/v1/me/language`, `/v1/me/sessions`, the
  consent routes, `/v1/me/age-confirmation` and `/v1/me/jobs-access` answers 403
  `ONBOARDING_INCOMPLETE`.
  Withdrawing the line later does not lock the app; it closes Jobs only.
* Stages (plan 8.2): `visitor`, `registered`, `fully_paid`, `alumni`, read live on every call.
  A route that needs a later stage answers 403 `STAGE_REQUIRED` with `details.stage` and
  `details.needed`; a Jobs route answers 403 `JOBS_CLOSED` with `details.reasons`.

Mock server, for building the app before the API is live:

    npx @stoplight/prism-cli@5 mock docs/api/student-api.openapi.yaml

Prism answers each route with its first named example; send `Prefer: example=<name>` to pick
another one (for example `Prefer: example=needs_centre`).

Status of each route on the server is in `x-status`: `live` routes are served today, `planned`
routes are contract only and answer 404 until their issue ships.


This Dart package is automatically generated by the [OpenAPI Generator](https://openapi-generator.tech) project:

- API version: 0.48.0
- Generator version: 7.27.0
- Build package: org.openapitools.codegen.languages.DartClientCodegen

## Requirements

Dart 2.17 or later

## Installation & Usage

### Github
If this Dart package is published to Github, add the following dependency to your pubspec.yaml
```
dependencies:
  student_api:
    git: https://github.com/GIT_USER_ID/GIT_REPO_ID.git
```

### Local
To use the package in your local drive, add the following dependency to your pubspec.yaml
```
dependencies:
  student_api:
    path: /path/to/student_api
```

## Tests

TODO

## Getting Started

Please follow the [installation procedure](#installation--usage) and then run the following:

```dart
import 'package:student_api/api.dart';

// TODO Configure HTTP Bearer authorization: studentBearer
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('studentBearer').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('studentBearer').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AuthApi();
final idempotencyKey = idempotencyKey_example; // String | A new random value for each action (a UUID is fine), reused only to retry that same action.
final xAppVersion = xAppVersion_example; // String | The app's version, for example 1.2.0. The web version sends none.

try {
    api_instance.logout(idempotencyKey, xAppVersion);
} catch (e) {
    print('Exception when calling AuthApi->logout: $e\n');
}

```

## Documentation for API Endpoints

All URIs are relative to *http://127.0.0.1:4010*

Class | Method | HTTP request | Description
------------ | ------------- | ------------- | -------------
*AuthApi* | [**logout**](doc//AuthApi.md#logout) | **POST** /v1/auth/logout | End this session
*AuthApi* | [**passkeySignInOptions**](doc//AuthApi.md#passkeysigninoptions) | **POST** /v1/auth/passkey/options | A challenge for fingerprint or face sign-in (web)
*AuthApi* | [**refreshSession**](doc//AuthApi.md#refreshsession) | **POST** /v1/auth/refresh | Swap a refresh token for a new pair
*AuthApi* | [**requestOtp**](doc//AuthApi.md#requestotp) | **POST** /v1/auth/otp/request | Send a sign-in code to a phone
*AuthApi* | [**resendOtp**](doc//AuthApi.md#resendotp) | **POST** /v1/auth/otp/resend | Send the same code again by SMS
*AuthApi* | [**signInWithPasskey**](doc//AuthApi.md#signinwithpasskey) | **POST** /v1/auth/passkey/sign-in | Sign in with fingerprint or face (web)
*AuthApi* | [**signInWithPassword**](doc//AuthApi.md#signinwithpassword) | **POST** /v1/auth/password/sign-in | Sign in with the phone number or username and a password
*AuthApi* | [**verifyOtp**](doc//AuthApi.md#verifyotp) | **POST** /v1/auth/otp/verify | Sign in with the code
*CampusApi* | [**answerConsentRequest**](doc//CampusApi.md#answerconsentrequest) | **POST** /v1/me/consent-requests/{id}/answer | Say yes or no to one company
*CampusApi* | [**createCampusHandoff**](doc//CampusApi.md#createcampushandoff) | **POST** /v1/me/campus-handoff | A one-minute link that opens Campus signed in
*CampusApi* | [**dismissPlacementPrompt**](doc//CampusApi.md#dismissplacementprompt) | **POST** /v1/me/placement-prompts/{id}/dismiss | Hide a placement prompt
*CampusApi* | [**listConsentRequests**](doc//CampusApi.md#listconsentrequests) | **GET** /v1/me/consent-requests | Companies asking to see my profile
*CampusApi* | [**listPlacementPrompts**](doc//CampusApi.md#listplacementprompts) | **GET** /v1/me/placement-prompts | \"You were selected: upload your proof\" prompts
*ClassesApi* | [**listMyOnlineClasses**](doc//ClassesApi.md#listmyonlineclasses) | **GET** /v1/me/online-classes | My online classes
*CommunityApi* | [**addCommunityReaction**](doc//CommunityApi.md#addcommunityreaction) | **PUT** /v1/community/posts/{id}/reaction | React to a post (once)
*CommunityApi* | [**createCommunityComment**](doc//CommunityApi.md#createcommunitycomment) | **POST** /v1/community/posts/{id}/comments | Comment on a post
*CommunityApi* | [**createCommunityPost**](doc//CommunityApi.md#createcommunitypost) | **POST** /v1/community/groups/{id}/posts | Post in a group
*CommunityApi* | [**getCommunityPost**](doc//CommunityApi.md#getcommunitypost) | **GET** /v1/community/posts/{id} | One post
*CommunityApi* | [**hideCommunityComment**](doc//CommunityApi.md#hidecommunitycomment) | **POST** /v1/community/mod/comments/{id}/hide | Hide a comment (moderators)
*CommunityApi* | [**hideCommunityPost**](doc//CommunityApi.md#hidecommunitypost) | **POST** /v1/community/mod/posts/{id}/hide | Hide a post (moderators)
*CommunityApi* | [**listCommunityCommentReports**](doc//CommunityApi.md#listcommunitycommentreports) | **GET** /v1/community/mod/comment-reports | Comment review queue (student moderators)
*CommunityApi* | [**listCommunityComments**](doc//CommunityApi.md#listcommunitycomments) | **GET** /v1/community/posts/{id}/comments | A post's comments
*CommunityApi* | [**listCommunityGroups**](doc//CommunityApi.md#listcommunitygroups) | **GET** /v1/community/groups | My community groups
*CommunityApi* | [**listCommunityPosts**](doc//CommunityApi.md#listcommunityposts) | **GET** /v1/community/groups/{id}/posts | A group's feed
*CommunityApi* | [**listCommunityReports**](doc//CommunityApi.md#listcommunityreports) | **GET** /v1/community/mod/reports | Review queue (student moderators)
*CommunityApi* | [**openSharedCommunityPost**](doc//CommunityApi.md#opensharedcommunitypost) | **GET** /v1/community/shared/{token} | Open a shared post
*CommunityApi* | [**removeCommunityReaction**](doc//CommunityApi.md#removecommunityreaction) | **DELETE** /v1/community/posts/{id}/reaction | Take my reaction back
*CommunityApi* | [**reportCommunityComment**](doc//CommunityApi.md#reportcommunitycomment) | **POST** /v1/community/comments/{id}/report | Report a comment
*CommunityApi* | [**reportCommunityPost**](doc//CommunityApi.md#reportcommunitypost) | **POST** /v1/community/posts/{id}/report | Report a post
*CommunityApi* | [**restoreCommunityComment**](doc//CommunityApi.md#restorecommunitycomment) | **POST** /v1/community/mod/comments/{id}/restore | Restore a hidden comment (moderators)
*CommunityApi* | [**restoreCommunityPost**](doc//CommunityApi.md#restorecommunitypost) | **POST** /v1/community/mod/posts/{id}/restore | Restore a hidden post (moderators)
*CommunityApi* | [**searchCommunityPosts**](doc//CommunityApi.md#searchcommunityposts) | **GET** /v1/community/search | Search my community groups
*CommunityApi* | [**shareCommunityPost**](doc//CommunityApi.md#sharecommunitypost) | **POST** /v1/community/posts/{id}/share | A post's share link
*CommunityApi* | [**uploadCommunityMedia**](doc//CommunityApi.md#uploadcommunitymedia) | **POST** /v1/community/media | Upload one photo for a post
*CommunityApi* | [**voteCommunityPoll**](doc//CommunityApi.md#votecommunitypoll) | **POST** /v1/community/posts/{id}/vote | Vote in a poll (once)
*CommunityApi* | [**warnCommunityMember**](doc//CommunityApi.md#warncommunitymember) | **POST** /v1/community/mod/members/{id}/warn | Warn a member (moderators)
*CommunityApi* | [**withdrawCommunityReport**](doc//CommunityApi.md#withdrawcommunityreport) | **DELETE** /v1/community/posts/{id}/report | Undo my report
*ComplaintsApi* | [**addComplaintMessage**](doc//ComplaintsApi.md#addcomplaintmessage) | **POST** /v1/me/complaints/{id}/messages | Write in the thread
*ComplaintsApi* | [**getComplaint**](doc//ComplaintsApi.md#getcomplaint) | **GET** /v1/me/complaints/{id} | One complaint and its thread
*ComplaintsApi* | [**listComplaintCategories**](doc//ComplaintsApi.md#listcomplaintcategories) | **GET** /v1/complaint-categories | What a complaint can be about
*ComplaintsApi* | [**listComplaints**](doc//ComplaintsApi.md#listcomplaints) | **GET** /v1/me/complaints | My complaints
*ComplaintsApi* | [**raiseComplaint**](doc//ComplaintsApi.md#raisecomplaint) | **POST** /v1/me/complaints | Raise a complaint
*ComplaintsApi* | [**reopenComplaint**](doc//ComplaintsApi.md#reopencomplaint) | **POST** /v1/me/complaints/{id}/reopen | Reopen a resolved complaint
*ConfigApi* | [**getConfig**](doc//ConfigApi.md#getconfig) | **GET** /v1/config | App settings read at start-up
*ConsentsApi* | [**confirmAge**](doc//ConsentsApi.md#confirmage) | **POST** /v1/me/age-confirmation | Tick \"I am 18 or above\"
*ConsentsApi* | [**getConsents**](doc//ConsentsApi.md#getconsents) | **GET** /v1/me/consents | What I have agreed to, with dates
*ConsentsApi* | [**listConsentTexts**](doc//ConsentsApi.md#listconsenttexts) | **GET** /v1/consent-texts | The consent lines, current version, both languages
*ConsentsApi* | [**setConsents**](doc//ConsentsApi.md#setconsents) | **PUT** /v1/me/consents | Give or withdraw each consent line
*JobsApi* | [**getJobsAccess**](doc//JobsApi.md#getjobsaccess) | **GET** /v1/me/jobs-access | Whether the Jobs tab opens, and why not
*JoiningApi* | [**acceptUndertakingTerms**](doc//JoiningApi.md#acceptundertakingterms) | **PUT** /v1/me/registrations/{id}/terms | Accept terms
*JoiningApi* | [**chooseBatch**](doc//JoiningApi.md#choosebatch) | **POST** /v1/me/batch-choices | Take a seat in a batch
*JoiningApi* | [**completeUndertakingVideo**](doc//JoiningApi.md#completeundertakingvideo) | **POST** /v1/me/registrations/{id}/video-complete | The video finished
*JoiningApi* | [**getRegistration**](doc//JoiningApi.md#getregistration) | **GET** /v1/me/registrations | My registration (the open one, or the last)
*JoiningApi* | [**getUndertaking**](doc//JoiningApi.md#getundertaking) | **GET** /v1/undertaking/current | The undertaking to show before joining
*JoiningApi* | [**getUndertakingPdf**](doc//JoiningApi.md#getundertakingpdf) | **GET** /v1/me/registrations/{id}/undertaking | My signed undertaking as a PDF
*JoiningApi* | [**listBatches**](doc//JoiningApi.md#listbatches) | **GET** /v1/me/batches | Batches I can choose for my courses
*JoiningApi* | [**listCourses**](doc//JoiningApi.md#listcourses) | **GET** /v1/courses | The courses the app sells, with prices
*JoiningApi* | [**startRegistration**](doc//JoiningApi.md#startregistration) | **POST** /v1/me/registrations | Start joining
*JoiningApi* | [**startUndertakingVideo**](doc//JoiningApi.md#startundertakingvideo) | **POST** /v1/me/registrations/{id}/video-start | The video started
*JoiningApi* | [**submitRegistration**](doc//JoiningApi.md#submitregistration) | **POST** /v1/me/registrations/{id}/submit | Submit for payment
*JoiningApi* | [**updateRegistration**](doc//JoiningApi.md#updateregistration) | **PUT** /v1/me/registrations/{id} | Change the draft
*JoiningApi* | [**uploadIdDocument**](doc//JoiningApi.md#uploadiddocument) | **POST** /v1/me/registrations/{id}/id-document | Upload the ID
*LearningApi* | [**downloadInterviewPack**](doc//LearningApi.md#downloadinterviewpack) | **GET** /v1/interview-packs/{id}/download | Keep a pack for offline reading
*LearningApi* | [**getDailyQuiz**](doc//LearningApi.md#getdailyquiz) | **GET** /v1/quizzes/daily | The quiz of the day
*LearningApi* | [**getMockAttempt**](doc//LearningApi.md#getmockattempt) | **GET** /v1/quizzes/mock/attempts/{id} | A submitted mock result
*LearningApi* | [**getMyTestScores**](doc//LearningApi.md#getmytestscores) | **GET** /v1/me/test-scores | My test scores
*LearningApi* | [**listInterviewPacks**](doc//LearningApi.md#listinterviewpacks) | **GET** /v1/interview-packs | Interview packs by job role
*LearningApi* | [**listMockRoles**](doc//LearningApi.md#listmockroles) | **GET** /v1/quizzes/mock/roles | Roles with a mock quiz
*LearningApi* | [**openInterviewPack**](doc//LearningApi.md#openinterviewpack) | **GET** /v1/interview-packs/{id}/file | Open a pack
*LearningApi* | [**startMockQuiz**](doc//LearningApi.md#startmockquiz) | **POST** /v1/quizzes/mock/attempts | Start a mock quiz
*LearningApi* | [**submitDailyQuiz**](doc//LearningApi.md#submitdailyquiz) | **POST** /v1/quizzes/daily/submit | Answer today's quiz
*LearningApi* | [**submitMockQuiz**](doc//LearningApi.md#submitmockquiz) | **POST** /v1/quizzes/attempts/{id}/submit | Submit a mock quiz
*LinkingApi* | [**getAdmission**](doc//LinkingApi.md#getadmission) | **GET** /v1/me/admission | My admission and fee plan
*LinkingApi* | [**getAdmissionHistory**](doc//LinkingApi.md#getadmissionhistory) | **GET** /v1/me/admissions/history | My earlier admissions, read-only
*LinkingApi* | [**getFees**](doc//LinkingApi.md#getfees) | **GET** /v1/me/fees | My fees, plan and fee hold
*LinkingApi* | [**linkAutomatically**](doc//LinkingApi.md#linkautomatically) | **POST** /v1/me/link/auto | \"I have already paid\": find my admission by my phone
*LinkingApi* | [**listBranches**](doc//LinkingApi.md#listbranches) | **GET** /v1/branches | Centres and the number to call
*LinkingApi* | [**requestLink**](doc//LinkingApi.md#requestlink) | **POST** /v1/me/link/request | Ask the centre to link my admission
*MeApi* | [**addPasskey**](doc//MeApi.md#addpasskey) | **POST** /v1/me/passkeys | Turn on fingerprint or face sign-in on this device (web)
*MeApi* | [**getAttendance**](doc//MeApi.md#getattendance) | **GET** /v1/me/attendance | My attendance
*MeApi* | [**getMe**](doc//MeApi.md#getme) | **GET** /v1/me | The signed-in student
*MeApi* | [**getMyCoins**](doc//MeApi.md#getmycoins) | **GET** /v1/me/coins | My coins, level and day streak
*MeApi* | [**getMyFeedback**](doc//MeApi.md#getmyfeedback) | **GET** /v1/me/feedback | What I may rate this month, and what I gave
*MeApi* | [**getMyLeaderboard**](doc//MeApi.md#getmyleaderboard) | **GET** /v1/me/leaderboard | This week's leaderboard in my batch
*MeApi* | [**getMyPreferences**](doc//MeApi.md#getmypreferences) | **GET** /v1/me/preferences | The student's theme (Light, Dark or System) and whether the theme switch is open to them (#450)
*MeApi* | [**getProfile**](doc//MeApi.md#getprofile) | **GET** /v1/me/profile | My profile
*MeApi* | [**getTimetable**](doc//MeApi.md#gettimetable) | **GET** /v1/me/timetable | My classes
*MeApi* | [**getToday**](doc//MeApi.md#gettoday) | **GET** /v1/me/today | Today's classes
*MeApi* | [**listAnnouncements**](doc//MeApi.md#listannouncements) | **GET** /v1/me/announcements | Notices from my centre and my batches
*MeApi* | [**listAttendanceCorrections**](doc//MeApi.md#listattendancecorrections) | **GET** /v1/me/attendance-corrections | My correction requests
*MeApi* | [**listNotifications**](doc//MeApi.md#listnotifications) | **GET** /v1/me/notifications | My notices
*MeApi* | [**listPasskeys**](doc//MeApi.md#listpasskeys) | **GET** /v1/me/passkeys | Fingerprint or face sign-ins (web passkeys)
*MeApi* | [**listPracticeSlots**](doc//MeApi.md#listpracticeslots) | **GET** /v1/me/practice-slots | Practice timings at every centre for the next 7 days
*MeApi* | [**listSessions**](doc//MeApi.md#listsessions) | **GET** /v1/me/sessions | Where this account is signed in
*MeApi* | [**markNotificationsRead**](doc//MeApi.md#marknotificationsread) | **POST** /v1/me/notifications/read | Mark notices read
*MeApi* | [**passkeyAddOptions**](doc//MeApi.md#passkeyaddoptions) | **POST** /v1/me/passkeys/options | A challenge for turning on fingerprint or face sign-in (web)
*MeApi* | [**removePasskey**](doc//MeApi.md#removepasskey) | **DELETE** /v1/me/passkeys/{id} | Turn off one fingerprint or face sign-in
*MeApi* | [**requestAttendanceCorrection**](doc//MeApi.md#requestattendancecorrection) | **POST** /v1/me/attendance-corrections | Ask to correct a missed class
*MeApi* | [**requestDeletion**](doc//MeApi.md#requestdeletion) | **POST** /v1/me/deletion-request | Ask to delete my account
*MeApi* | [**saveMyFeedback**](doc//MeApi.md#savemyfeedback) | **PUT** /v1/me/feedback | Rate a faculty member, a course, the centre or the app
*MeApi* | [**setLanguage**](doc//MeApi.md#setlanguage) | **PUT** /v1/me/language | Choose English or Hindi
*MeApi* | [**setMyPreferences**](doc//MeApi.md#setmypreferences) | **PUT** /v1/me/preferences | Save the student's theme (#450)
*MeApi* | [**setPassword**](doc//MeApi.md#setpassword) | **PUT** /v1/me/password | Make or change the password
*MeApi* | [**setPushToken**](doc//MeApi.md#setpushtoken) | **PUT** /v1/me/push-token | Register this handset for push
*MeApi* | [**setUsername**](doc//MeApi.md#setusername) | **PUT** /v1/me/username | Choose, change or clear the username
*MeApi* | [**updateProfile**](doc//MeApi.md#updateprofile) | **PATCH** /v1/me/profile | Change my language or contact preferences
*PaymentsApi* | [**createPaymentOrder**](doc//PaymentsApi.md#createpaymentorder) | **POST** /v1/me/payment-orders | Start a payment
*PaymentsApi* | [**getPaymentOrder**](doc//PaymentsApi.md#getpaymentorder) | **GET** /v1/me/payment-orders/{id} | A payment's status
*PaymentsApi* | [**getPaymentTerms**](doc//PaymentsApi.md#getpaymentterms) | **GET** /v1/me/payment-terms | The payment terms to show with the non-refundable tick
*PaymentsApi* | [**getReceiptPdf**](doc//PaymentsApi.md#getreceiptpdf) | **GET** /v1/me/receipts/{id}/pdf | One receipt as a PDF
*PaymentsApi* | [**listReceipts**](doc//PaymentsApi.md#listreceipts) | **GET** /v1/me/receipts | My receipts
*PublicApi* | [**createEnquiry**](doc//PublicApi.md#createenquiry) | **POST** /v1/public/enquiries | An enquiry from the website or the app (no sign-in)
*PublicApi* | [**listPublicBatches**](doc//PublicApi.md#listpublicbatches) | **GET** /v1/public/batches | Batches people can still join (no sign-in)
*PublicApi* | [**listPublicBranches**](doc//PublicApi.md#listpublicbranches) | **GET** /v1/public/branches | The branches (no sign-in)
*PublicApi* | [**listPublicCourses**](doc//PublicApi.md#listpubliccourses) | **GET** /v1/public/courses | Courses, prices and next batches (no sign-in)
*PublicApi* | [**listPublicVideos**](doc//PublicApi.md#listpublicvideos) | **GET** /v1/public/videos | The website's videos, for the app (no sign-in)
*RewardsApi* | [**applyReferralCode**](doc//RewardsApi.md#applyreferralcode) | **POST** /v1/me/referral-code | Apply a friend's referral code
*RewardsApi* | [**getPayoutAccount**](doc//RewardsApi.md#getpayoutaccount) | **GET** /v1/me/payout-account | Where my rewards go
*RewardsApi* | [**getReferral**](doc//RewardsApi.md#getreferral) | **GET** /v1/me/referral | My referral code and how it is doing
*RewardsApi* | [**listPlacementProofs**](doc//RewardsApi.md#listplacementproofs) | **GET** /v1/me/placement-proofs | My placement proofs
*RewardsApi* | [**setPayoutAccount**](doc//RewardsApi.md#setpayoutaccount) | **PUT** /v1/me/payout-account | Set my UPI ID or bank account
*RewardsApi* | [**submitPlacementProof**](doc//RewardsApi.md#submitplacementproof) | **POST** /v1/me/placement-proofs | Send proof of a job
*VideosApi* | [**endPlayback**](doc//VideosApi.md#endplayback) | **POST** /v1/playback/sessions/{id}/end | Close a playback
*VideosApi* | [**getMyVideoFeedback**](doc//VideosApi.md#getmyvideofeedback) | **GET** /v1/videos/{id}/feedback | My feedback on a video, and RVM's reply
*VideosApi* | [**listContinueWatching**](doc//VideosApi.md#listcontinuewatching) | **GET** /v1/me/videos/continue | Continue watching
*VideosApi* | [**listMyVideos**](doc//VideosApi.md#listmyvideos) | **GET** /v1/me/videos | My video library
*VideosApi* | [**playbackHeartbeat**](doc//VideosApi.md#playbackheartbeat) | **POST** /v1/playback/sessions/{id}/heartbeat | Report the position every 15 seconds
*VideosApi* | [**requestExtraView**](doc//VideosApi.md#requestextraview) | **POST** /v1/videos/{id}/extra-view-requests | Ask my centre for another view of a video
*VideosApi* | [**setMyVideoFeedback**](doc//VideosApi.md#setmyvideofeedback) | **PUT** /v1/videos/{id}/feedback | Give or edit my feedback on a video
*VideosApi* | [**startPlayback**](doc//VideosApi.md#startplayback) | **POST** /v1/playback/sessions | Start playing a video
*VideosApi* | [**streamPlayback**](doc//VideosApi.md#streamplayback) | **GET** /v1/playback/sessions/{id}/stream | The video of an open playback, range by range (own storage)
*VisitorApi* | [**bookVisit**](doc//VisitorApi.md#bookvisit) | **POST** /v1/visitor/visits | Book a demo class, a centre visit or a counsellor call
*VisitorApi* | [**getQuiz**](doc//VisitorApi.md#getquiz) | **GET** /v1/visitor/quizzes/{id} | A quiz's questions (never the answers)
*VisitorApi* | [**listFreeLectures**](doc//VisitorApi.md#listfreelectures) | **GET** /v1/visitor/lectures | Free lectures
*VisitorApi* | [**listQuizzes**](doc//VisitorApi.md#listquizzes) | **GET** /v1/visitor/quizzes | Quizzes
*VisitorApi* | [**listVisits**](doc//VisitorApi.md#listvisits) | **GET** /v1/visitor/visits | My booked visits
*VisitorApi* | [**markLectureWatched**](doc//VisitorApi.md#marklecturewatched) | **POST** /v1/visitor/lectures/{id}/watched | I watched this lecture
*VisitorApi* | [**recordVisitorEvent**](doc//VisitorApi.md#recordvisitorevent) | **POST** /v1/visitor/events | \"I want to join\" or a course purchase started
*VisitorApi* | [**submitQuizAttempt**](doc//VisitorApi.md#submitquizattempt) | **POST** /v1/visitor/quizzes/{id}/attempts | Send my answers; the server scores them


## Documentation For Models

 - [Admission](doc//Admission.md)
 - [AdmissionBatch](doc//AdmissionBatch.md)
 - [AdmissionBranch](doc//AdmissionBranch.md)
 - [AdmissionHistory](doc//AdmissionHistory.md)
 - [AdmissionHistoryAdmissionsInner](doc//AdmissionHistoryAdmissionsInner.md)
 - [AdmissionHistoryAdmissionsInnerBatchesInner](doc//AdmissionHistoryAdmissionsInnerBatchesInner.md)
 - [AdmissionHistoryAdmissionsInnerReceiptsInner](doc//AdmissionHistoryAdmissionsInnerReceiptsInner.md)
 - [AdmissionPlanInner](doc//AdmissionPlanInner.md)
 - [AnnouncementList](doc//AnnouncementList.md)
 - [AnnouncementListAnnouncementsInner](doc//AnnouncementListAnnouncementsInner.md)
 - [Attendance](doc//Attendance.md)
 - [AttendanceBatch](doc//AttendanceBatch.md)
 - [AttendanceCourseToDate](doc//AttendanceCourseToDate.md)
 - [AttendanceSessionsInner](doc//AttendanceSessionsInner.md)
 - [AttendanceSummary](doc//AttendanceSummary.md)
 - [BatchChoice](doc//BatchChoice.md)
 - [BatchChosen](doc//BatchChosen.md)
 - [BatchOption](doc//BatchOption.md)
 - [BatchOptionCourse](doc//BatchOptionCourse.md)
 - [Branch](doc//Branch.md)
 - [CampusHandoff](doc//CampusHandoff.md)
 - [ClassItem](doc//ClassItem.md)
 - [CoinSummary](doc//CoinSummary.md)
 - [CoinSummaryLedgerInner](doc//CoinSummaryLedgerInner.md)
 - [CoinSummaryStreak](doc//CoinSummaryStreak.md)
 - [CommunityComment](doc//CommunityComment.md)
 - [CommunityCommentCreate](doc//CommunityCommentCreate.md)
 - [CommunityCommentCreated](doc//CommunityCommentCreated.md)
 - [CommunityCommentList](doc//CommunityCommentList.md)
 - [CommunityCommentReportQueue](doc//CommunityCommentReportQueue.md)
 - [CommunityCommentReportQueueReportsInner](doc//CommunityCommentReportQueueReportsInner.md)
 - [CommunityFeed](doc//CommunityFeed.md)
 - [CommunityGroup](doc//CommunityGroup.md)
 - [CommunityGroupList](doc//CommunityGroupList.md)
 - [CommunityHide](doc//CommunityHide.md)
 - [CommunityMediaUploaded](doc//CommunityMediaUploaded.md)
 - [CommunityModerated](doc//CommunityModerated.md)
 - [CommunityPoll](doc//CommunityPoll.md)
 - [CommunityPollOption](doc//CommunityPollOption.md)
 - [CommunityPost](doc//CommunityPost.md)
 - [CommunityPostCreate](doc//CommunityPostCreate.md)
 - [CommunityPostMedia](doc//CommunityPostMedia.md)
 - [CommunityReaction](doc//CommunityReaction.md)
 - [CommunityReportCreate](doc//CommunityReportCreate.md)
 - [CommunityReportQueue](doc//CommunityReportQueue.md)
 - [CommunityReportQueueReportsInner](doc//CommunityReportQueueReportsInner.md)
 - [CommunityReportWithdrawn](doc//CommunityReportWithdrawn.md)
 - [CommunityReported](doc//CommunityReported.md)
 - [CommunityRestore](doc//CommunityRestore.md)
 - [CommunityShare](doc//CommunityShare.md)
 - [CommunityVote](doc//CommunityVote.md)
 - [CommunityWarn](doc//CommunityWarn.md)
 - [CommunityWarned](doc//CommunityWarned.md)
 - [Complaint](doc//Complaint.md)
 - [ComplaintCategory](doc//ComplaintCategory.md)
 - [ComplaintCategoryList](doc//ComplaintCategoryList.md)
 - [ComplaintList](doc//ComplaintList.md)
 - [ComplaintMessage](doc//ComplaintMessage.md)
 - [ComplaintMessageBody](doc//ComplaintMessageBody.md)
 - [ComplaintRaise](doc//ComplaintRaise.md)
 - [ComplaintReopen](doc//ComplaintReopen.md)
 - [ComplaintThread](doc//ComplaintThread.md)
 - [Config](doc//Config.md)
 - [ConfigMaintenance](doc//ConfigMaintenance.md)
 - [ConsentAnswer](doc//ConsentAnswer.md)
 - [ConsentChoice](doc//ConsentChoice.md)
 - [ConsentChoiceTextVersions](doc//ConsentChoiceTextVersions.md)
 - [ConsentPurpose](doc//ConsentPurpose.md)
 - [ConsentRequest](doc//ConsentRequest.md)
 - [ConsentText](doc//ConsentText.md)
 - [Consents](doc//Consents.md)
 - [ConsentsConsentsInner](doc//ConsentsConsentsInner.md)
 - [Correction](doc//Correction.md)
 - [CorrectionList](doc//CorrectionList.md)
 - [CorrectionRequest](doc//CorrectionRequest.md)
 - [Course](doc//Course.md)
 - [DailyQuiz](doc//DailyQuiz.md)
 - [DailyQuizQuestionsInner](doc//DailyQuizQuestionsInner.md)
 - [DailyQuizQuestionsInnerOptionsInner](doc//DailyQuizQuestionsInnerOptionsInner.md)
 - [DeletionRequested](doc//DeletionRequested.md)
 - [Device](doc//Device.md)
 - [EnquiryCreate](doc//EnquiryCreate.md)
 - [EnquiryReceived](doc//EnquiryReceived.md)
 - [Error](doc//Error.md)
 - [ExtraViewRequest](doc//ExtraViewRequest.md)
 - [ExtraViewRequested](doc//ExtraViewRequested.md)
 - [FeeFollowUps](doc//FeeFollowUps.md)
 - [FeeFollowUpsItemsInner](doc//FeeFollowUpsItemsInner.md)
 - [FeedbackMine](doc//FeedbackMine.md)
 - [FeedbackSave](doc//FeedbackSave.md)
 - [Fees](doc//Fees.md)
 - [FreeLectureList](doc//FreeLectureList.md)
 - [FreeLectureListLecturesInner](doc//FreeLectureListLecturesInner.md)
 - [InterviewPackLink](doc//InterviewPackLink.md)
 - [InterviewPacks](doc//InterviewPacks.md)
 - [InterviewPacksRolesInner](doc//InterviewPacksRolesInner.md)
 - [InterviewPacksRolesInnerPacksInner](doc//InterviewPacksRolesInnerPacksInner.md)
 - [JobsAccess](doc//JobsAccess.md)
 - [JobsHeader](doc//JobsHeader.md)
 - [JobsHeaderLogosInner](doc//JobsHeaderLogosInner.md)
 - [JobsReason](doc//JobsReason.md)
 - [LanguageChoice](doc//LanguageChoice.md)
 - [Leaderboard](doc//Leaderboard.md)
 - [LeaderboardBatch](doc//LeaderboardBatch.md)
 - [LeaderboardMe](doc//LeaderboardMe.md)
 - [LeaderboardRowsInner](doc//LeaderboardRowsInner.md)
 - [LectureWatched](doc//LectureWatched.md)
 - [LinkAutomaticallyRequest](doc//LinkAutomaticallyRequest.md)
 - [LinkRequest](doc//LinkRequest.md)
 - [LinkResult](doc//LinkResult.md)
 - [ListBatches200Response](doc//ListBatches200Response.md)
 - [ListBranches200Response](doc//ListBranches200Response.md)
 - [ListConsentRequests200Response](doc//ListConsentRequests200Response.md)
 - [ListConsentTexts200Response](doc//ListConsentTexts200Response.md)
 - [ListCourses200Response](doc//ListCourses200Response.md)
 - [ListPlacementPrompts200Response](doc//ListPlacementPrompts200Response.md)
 - [ListPracticeSlots200Response](doc//ListPracticeSlots200Response.md)
 - [ListSessions200Response](doc//ListSessions200Response.md)
 - [MarkNotificationsReadRequest](doc//MarkNotificationsReadRequest.md)
 - [Me](doc//Me.md)
 - [MeCounts](doc//MeCounts.md)
 - [MeOnboarding](doc//MeOnboarding.md)
 - [MeSignIn](doc//MeSignIn.md)
 - [MockAttempt](doc//MockAttempt.md)
 - [MockAttemptQuestionsInner](doc//MockAttemptQuestionsInner.md)
 - [MockRoles](doc//MockRoles.md)
 - [MockRolesRolesInner](doc//MockRolesRolesInner.md)
 - [MockRolesRolesInnerLastAttempt](doc//MockRolesRolesInnerLastAttempt.md)
 - [MockStart](doc//MockStart.md)
 - [MockStarted](doc//MockStarted.md)
 - [NotificationList](doc//NotificationList.md)
 - [NotificationListNotificationsInner](doc//NotificationListNotificationsInner.md)
 - [Ok](doc//Ok.md)
 - [OnlineClasses](doc//OnlineClasses.md)
 - [OnlineClassesClassesInner](doc//OnlineClassesClassesInner.md)
 - [OtpChallenge](doc//OtpChallenge.md)
 - [OtpRequest](doc//OtpRequest.md)
 - [OtpResend](doc//OtpResend.md)
 - [OtpVerify](doc//OtpVerify.md)
 - [Passkey](doc//Passkey.md)
 - [PasskeyAdd](doc//PasskeyAdd.md)
 - [PasskeyChallenge](doc//PasskeyChallenge.md)
 - [PasskeyList](doc//PasskeyList.md)
 - [PasskeyOptionsRequest](doc//PasskeyOptionsRequest.md)
 - [PasskeySignIn](doc//PasskeySignIn.md)
 - [PasswordChange](doc//PasswordChange.md)
 - [PasswordChanged](doc//PasswordChanged.md)
 - [PasswordSignIn](doc//PasswordSignIn.md)
 - [PaymentOrder](doc//PaymentOrder.md)
 - [PaymentOrderCreate](doc//PaymentOrderCreate.md)
 - [PaymentOrderCreated](doc//PaymentOrderCreated.md)
 - [PaymentOrderCreatedCheckout](doc//PaymentOrderCreatedCheckout.md)
 - [PaymentTerms](doc//PaymentTerms.md)
 - [PayoutAccountReply](doc//PayoutAccountReply.md)
 - [PayoutAccountReplyAccount](doc//PayoutAccountReplyAccount.md)
 - [PayoutAccountSet](doc//PayoutAccountSet.md)
 - [PlacementPrompt](doc//PlacementPrompt.md)
 - [PlacementProofCreated](doc//PlacementProofCreated.md)
 - [PlacementProofList](doc//PlacementProofList.md)
 - [PlacementProofListProofsInner](doc//PlacementProofListProofsInner.md)
 - [PlacementProofListProofsInnerReward](doc//PlacementProofListProofsInnerReward.md)
 - [PlaybackBeat](doc//PlaybackBeat.md)
 - [PlaybackBeatReply](doc//PlaybackBeatReply.md)
 - [PlaybackCaption](doc//PlaybackCaption.md)
 - [PlaybackEnd](doc//PlaybackEnd.md)
 - [PlaybackEnded](doc//PlaybackEnded.md)
 - [PlaybackStart](doc//PlaybackStart.md)
 - [PlaybackStarted](doc//PlaybackStarted.md)
 - [PracticeSlot](doc//PracticeSlot.md)
 - [PracticeSlotBranch](doc//PracticeSlotBranch.md)
 - [Profile](doc//Profile.md)
 - [ProfileContactPreferences](doc//ProfileContactPreferences.md)
 - [ProfilePatch](doc//ProfilePatch.md)
 - [PublicBatchFeed](doc//PublicBatchFeed.md)
 - [PublicBatchFeedDemandValue](doc//PublicBatchFeedDemandValue.md)
 - [PublicBatchFeedFamiliesInner](doc//PublicBatchFeedFamiliesInner.md)
 - [PublicBatchFeedItemsInner](doc//PublicBatchFeedItemsInner.md)
 - [PublicBatchFeedTotals](doc//PublicBatchFeedTotals.md)
 - [PublicBatchFeedWindow](doc//PublicBatchFeedWindow.md)
 - [PublicBranchList](doc//PublicBranchList.md)
 - [PublicCourseList](doc//PublicCourseList.md)
 - [PublicCourseListCoursesInner](doc//PublicCourseListCoursesInner.md)
 - [PublicCourseListCoursesInnerNextBatchesInner](doc//PublicCourseListCoursesInnerNextBatchesInner.md)
 - [PublicVideoList](doc//PublicVideoList.md)
 - [PublicVideoListVideosInner](doc//PublicVideoListVideosInner.md)
 - [Quiz](doc//Quiz.md)
 - [QuizAnswers](doc//QuizAnswers.md)
 - [QuizAttemptCreate](doc//QuizAttemptCreate.md)
 - [QuizAttemptResult](doc//QuizAttemptResult.md)
 - [QuizAttemptResultSuggestedCourse](doc//QuizAttemptResultSuggestedCourse.md)
 - [QuizList](doc//QuizList.md)
 - [QuizListQuizzesInner](doc//QuizListQuizzesInner.md)
 - [QuizQuestionsInner](doc//QuizQuestionsInner.md)
 - [QuizQuestionsInnerOptionsInner](doc//QuizQuestionsInnerOptionsInner.md)
 - [QuizResult](doc//QuizResult.md)
 - [ReceiptList](doc//ReceiptList.md)
 - [ReceiptListReceiptsInner](doc//ReceiptListReceiptsInner.md)
 - [ReceiptPdf](doc//ReceiptPdf.md)
 - [Referral](doc//Referral.md)
 - [ReferralApplied](doc//ReferralApplied.md)
 - [ReferralApply](doc//ReferralApply.md)
 - [ReferralItemsInner](doc//ReferralItemsInner.md)
 - [ReferralItemsInnerReward](doc//ReferralItemsInnerReward.md)
 - [ReferralReferrals](doc//ReferralReferrals.md)
 - [RefreshRequest](doc//RefreshRequest.md)
 - [Registration](doc//Registration.md)
 - [RegistrationFields](doc//RegistrationFields.md)
 - [RegistrationIdDocument](doc//RegistrationIdDocument.md)
 - [RegistrationIdDocumentsInner](doc//RegistrationIdDocumentsInner.md)
 - [RegistrationJoiningPayment](doc//RegistrationJoiningPayment.md)
 - [RegistrationUndertaking](doc//RegistrationUndertaking.md)
 - [RequestDeletionRequest](doc//RequestDeletionRequest.md)
 - [Session](doc//Session.md)
 - [SetPushTokenRequest](doc//SetPushTokenRequest.md)
 - [SignedIn](doc//SignedIn.md)
 - [Stage](doc//Stage.md)
 - [StudentFeedback](doc//StudentFeedback.md)
 - [StudentFeedbackEarlierInner](doc//StudentFeedbackEarlierInner.md)
 - [StudentFeedbackTargetsInner](doc//StudentFeedbackTargetsInner.md)
 - [TermsAccepted](doc//TermsAccepted.md)
 - [TestScores](doc//TestScores.md)
 - [TestScoresCoursesInner](doc//TestScoresCoursesInner.md)
 - [TestScoresTestsInner](doc//TestScoresTestsInner.md)
 - [TestScoresUpcomingInner](doc//TestScoresUpcomingInner.md)
 - [ThemeChoice](doc//ThemeChoice.md)
 - [ThemePreference](doc//ThemePreference.md)
 - [Timetable](doc//Timetable.md)
 - [Today](doc//Today.md)
 - [TodayFeeHold](doc//TodayFeeHold.md)
 - [TokenPair](doc//TokenPair.md)
 - [Undertaking](doc//Undertaking.md)
 - [UndertakingTermsInner](doc//UndertakingTermsInner.md)
 - [UndertakingVideo](doc//UndertakingVideo.md)
 - [Username](doc//Username.md)
 - [UsernameChoice](doc//UsernameChoice.md)
 - [VideoFeedback](doc//VideoFeedback.md)
 - [VideoFeedbackMine](doc//VideoFeedbackMine.md)
 - [VideoFeedbackPut](doc//VideoFeedbackPut.md)
 - [VideoLibrary](doc//VideoLibrary.md)
 - [VideoLibraryVideosInner](doc//VideoLibraryVideosInner.md)
 - [VideoLibraryVideosInnerCourse](doc//VideoLibraryVideosInnerCourse.md)
 - [Visit](doc//Visit.md)
 - [VisitCreate](doc//VisitCreate.md)
 - [VisitList](doc//VisitList.md)
 - [VisitorEventCreate](doc//VisitorEventCreate.md)


## Documentation For Authorization


Authentication schemes defined for the API:
### studentBearer

- **Type**: HTTP Bearer authentication


## Author



