# Contract changelog

Additive changes stay in v1: new paths, new optional fields, new enum values the app already
tolerates. A breaking change is never made in place: it gets a new path and a raised minimum
app version, and the old path keeps working until that version is enforced.

## 0.48.0 (5 Dec 2026)

Copied from Scheduler_Backend at commit `76c27b5f` (branch `hotfix/lms-captions`, PR #896; migration
`20261231000211`). Additive; older apps ignore what they do not know.

- `POST /v1/playback/sessions`: a playback of an own video (`provider: self`) gains `captions` (new schema
  `PlaybackCaption`): at most two, English (`en`) first, then Hindi (`hi`), each with its `label` to show and
  its `vtt` text (plain WebVTT, at most 512 KB, only `<i>`, `<b>` and `<u>` as markup). Empty when the video has
  none, and on a server before the migration. VdoCipher playbacks keep VdoCipher's own captions (student_app #123).

## 0.47.0 (4 Dec 2026)

Copied from Scheduler_Backend at commit `47415167` (branch `hotfix/student-portal-gaps`, PR #866; migration
`20261231000196`). Additive; older apps ignore what they do not know.

- `GET /v1/me/attendance`: each item of `batches` (new schema `AttendanceBatch`) gains the batch's `batch_name`,
  `faculty_name`, `courses`, `start_date`, `end_date`, `start_time`, `end_time`, `days` (Monday first), `mode`,
  `room`, `branch_name`, `joined_on` and `to_date` (the batch's figures from its start to today). Every batch that
  ran in the range is listed, even with no session in it. New `course_to_date`: the whole course so far. Still at
  most 62 days a request, so the screens move a month at a time.
- `GET /v1/me/fees` gains `follow_ups` (`FeeFollowUps`): how many times RVM followed up the fees, how many were
  answered, the last date, and each one's date, channel (`call`, `whatsapp`, `message`, `visit`) and outcome
  (`answered`, `not_answered`, `called`). Never the staff's notes or names.
- New `GET`/`PUT /v1/me/feedback` (`getMyFeedback`, `saveMyFeedback`), behind the backend switch `student_feedback`
  (503 `MODULE_OFF` while off): once a calendar month the student rates each current batch's faculty and course,
  the centre and the app (1 to 5 stars, a comment of at most 500 characters); saving again in the month edits it.
  RVM's reply comes back in `mine.reply`. New error codes `NOT_YOUR_BATCH` and `NO_FACULTY`.
- `POST /v1/me/payment-orders`: the description now states the 0.43.0 rule (any `amount_paise` from Rs 1 up to
  the balance for an instalment or balance order).

## 0.46.0 (4 Dec 2026)

Copied from Scheduler_Backend at commit `0b012d9f` (branch `hotfix/student-password-sign-in`
after it took the backend's main, so the file carries 0.45.0 below as well: the video feedback
routes and `NOT_WATCHED` sit beside the password codes in `Error.code`). Additive; older apps
ignore what they do not know.

- Password sign-in, so the SMS code is needed only for the first sign-in, a new phone and a
  forgotten password. New `POST /v1/auth/password/sign-in` takes `login` (the phone number or the
  username the student chose), `password`, `install_id` and `platform`, and answers like the code
  sign-in. Refusals: 401 `INVALID_LOGIN` (one answer for a wrong password, an unknown login and an
  account with no password), 429 `PASSWORD_LOCKED` (five wrong in a row lock it for 15 minutes;
  the SMS code still works), 409 `NEEDS_SMS_CODE` (the right password on a phone that is not the
  account's: sign in with the code, which moves the account as today). On Android the request
  carries a Play Integrity token whose nonce binds the request's `Idempotency-Key`.
- `Me.sign_in` (optional; absent while the backend switch is closed): `password_set`, `username`,
  `needs_password` (show "Create your password" before anything else) and `passkeys`.
- `PUT /v1/me/password` sets or changes the password. Changing it needs `current_password`, or a
  sign-in with an SMS code in the last 15 minutes ("Forgot password?"); it ends the account's
  other session. `PUT /v1/me/username` chooses a username (4 to 20 characters, starting with a
  letter).
- Web passkeys (fingerprint, face or screen lock in the browser): `POST /v1/auth/passkey/options`,
  `POST /v1/auth/passkey/sign-in`, `GET`/`POST /v1/me/passkeys`, `POST /v1/me/passkeys/options`
  and `DELETE /v1/me/passkeys/{id}`. The app does not call them.
- `Config` gains `password_sign_in` and `passkey_sign_in`.

The generated Dart client is regenerated.

## 0.45.0 (4 Dec 2026)

Copied from Scheduler_Backend at commit `7d738b44` (branch `hotfix/lms-video-feedback`, KP's
students' feedback on recorded videos). It covers 0.44.1 and 0.45.0. Additive; older apps ignore
what they do not know.

- 0.45.0 (feedback on recorded videos): new `GET /v1/videos/{id}/feedback` and
  `PUT /v1/videos/{id}/feedback`, with the schemas `VideoFeedbackMine`, `VideoFeedback` and
  `VideoFeedbackPut`. A student rates a video they have opened (1 to 5 stars) with an optional
  comment of at most 500 characters; saving again edits it. The answer carries `can_give` (false
  until the video has been opened once) and the student's own feedback with RVM's reply, if any.
  Feedback is private to RVM staff: no student sees another's. A video never opened answers 409
  `NOT_WATCHED`, which joins the `Error.code` list.
- 0.44.1: `POST /v1/auth/otp/verify` no longer answers 409 `DEVICE_CHANGE_NEEDS_CENTRE` once the
  backend's handset move is applied: a new phone or a reinstall moves the account at once.

## 0.44.0 (3 Dec 2026)

Copied from Scheduler_Backend at commit `7ed1e65e` (branch `feat/lms-video-pipeline`, the LMS
video upload work). It covers 0.43.0, 0.43.1 and 0.44.0. Additive; older apps ignore what they do
not know.

- 0.44.0 (recorded videos from storage): every `VideoLibrary` item gains `description` and
  `thumbnail_url` (a JPEG link valid for a few hours, null when there is none). `PlaybackStarted`
  gains `thumbnail_url`, the poster to show until the first picture is ready. Its `stream_url`
  may now be a time-limited Cloudflare R2 link to the one file rather than our own address: play
  it the same way, and when it stops working start the playback again and seek to
  `last_position_s` (within the resume window this spends no view).
- 0.43.1: `POST /v1/auth/otp/verify` no longer answers 409 `DEVICE_CHANGE_NEEDS_CENTRE` to a phone
  on the pilot list while the app is in pilot.
- 0.43.0 (#832, Pack 03 web gaps): `PaymentOrderCreate.amount_paise` is honoured for every fee
  purpose, from Rs 1 up to the balance; `RegistrationFields` and `Registration` gain
  `qualification`; `POST /v1/me/registrations/{id}/id-document` takes an optional `side`
  (`front`/`back`) and `Registration` lists `id_documents`; new `GET /v1/community/search?q=`.

The generated Dart client is regenerated.

## 0.42.0 (1 Dec 2026)

Copied from Scheduler_Backend at commit `712aa87` (PR #795, the Pack 03 work of #784, promoted by
#803). Additive; older apps ignore what they do not know.

- `GET /v1/me/coins` (balance, level, day streak and the ledger) and
  `GET /v1/me/leaderboard` (the week in my batch).
- `ClassItem` gains `batch_name`, `mode`, `can_join`, `join_reason`, `join_link` and
  `starts_in_min`. `VideoLibrary` gains `access_ends_on`. `TestScores` gains `tests_taken`,
  `tests_planned` and `upcoming`. `MockRoles` gains `question_count`, `minutes`, `attempts` and
  `last_attempt`, with `GET /v1/quizzes/mock/attempts/{id}` and
  `GET /v1/interview-packs/{id}/download`.
- `Course` and `PublicCourseList` gain `family`, `family_name` and `short_name`. `Admission`
  gains `date_of_admission`, `email` and `batch`.
- Community gains a photo upload and `media` on a post, a share link and
  `GET /v1/community/shared/{token}`, `my_report`/`can_moderate`, undo report and
  `GET /v1/community/posts/{id}`.

The generated Dart client is regenerated.

## 0.41.0 (26 Nov 2026)

Copied from Scheduler_Backend at commit 8f975af (releases #709, #710 and the seat-request work). Additive; older
apps ignore what they do not know.

- 0.41.0 (Scheduler_Backend #696): `EnquiryCreate.form_type` gains `seat_request`, `demo_class` and `centre_visit`,
  with optional `batch_id`, `preferred_slot`, `start_when`, `qualification` and `preferred_date`. They are stored on
  the enquiry and carried into the Sales CRM lead.
- 0.40.0 (Scheduler_Backend #697): `GET /v1/public/videos`, the website's videos (student stories, placement and
  course videos, Shorts and reels) with their tags, course families, centres, poster and links. Switch
  `website_content` off: `enabled: false` and no videos.
- 0.39.0 (Scheduler_Backend #695): `GET /v1/public/batches`, the website's joinable batches with the same badges
  (joining closes, last seats, filling fast, full, regular timing) and per-family demand counts. Switch
  `website_batches` off: `enabled: false` and no items. `PublicCourse.next_batches` rows gain an optional `batch_id`.
- 0.38.0 (Scheduler_Backend #698): "Continue watching". `VideoLibrary` items gain `last_position_s` and
  `last_watched_at`, `PlaybackStarted` gains `last_position_s`, and `GET /v1/me/videos/continue` lists the started,
  unfinished videos. `POST /v1/playback/sessions/{id}/end` takes an optional `{ position_s }`.
- 0.37.0 and 0.36.0 (Scheduler_Backend #686): `Config` gains `sign_in_public` and `sign_in_open`, so the app and web
  version know whether the `student_app` switch is open to everyone or only to a pilot.

The generated Dart client is regenerated.

## 0.35.1 (21 Nov 2026)

Copied from Scheduler_Backend at commit 3528c4b (release #662, live in production). All additions; older apps ignore them.

- 0.35.1: two descriptions quoted (an unquoted comma had split them); no route or reply change.

**One accepted breaking change (from 0.31.0, 17 Nov 2026).** `PlaybackStarted.otp` and `playback_info` may be null
since recorded videos moved to our own storage (Scheduler_Backend #192: `provider: self` plays `stream_url` and has no
VdoCipher OTP). It was made in place because no student app build was in students' hands (the app is not on Play yet),
and the app already plays `provider: self` (#85). The two lines are in `tools/breaking-accepted.txt`, which the
breaking-change check skipped until `contract-v0.35.1` was released (21 Nov 2026); the file is empty again.

- 0.35.0 (student_app #89): `GET /v1/me/payment-terms` gives the non-refundable line to show with the tick before
  paying, in the account's language, and its `version`, which is the `text_version` a payment order sends. A new
  text comes with a new version; an order with an older one is refused `ACCEPTANCE_REQUIRED`. `Registration` gains
  `joining_payment` (`referral_discount_paise`, `payable_paise`, `min_paise`): the server already takes an applied
  referral's discount off, so the first payment is from `min_paise` to `payable_paise` and the app subtracts
  nothing. `Referral` gains `items` (one row per friend: phone masked, status, and the reward with its amount,
  payout status and `paid_at`), `reward_paise` and `friend_discount_paise`.
- 0.34.0: `GET /v1/me/admissions/history` (a student who left a course midway and came back on an add-on
  admission) and an optional `earlier_course` on complaints.
- 0.33.0 (Scheduler_Backend #639): Play Integrity. The Android app sends an optional `integrity_token` in `device`
  at `POST /v1/auth/otp/verify` and in the body of `POST /v1/playback/sessions`, for the nonce described in the
  contract's description. While the server enforces the check, a phone that fails it gets 409
  `DEVICE_INTEGRITY_FAILED` with `details.reason`. `DEVICE_NOT_TRUSTED` (not the bound phone) is unchanged. The
  check is switched off on the server today.

The generated Dart client is regenerated.

## 0.32.0 (19 Nov 2026)

Copied from Scheduler_Backend at commit a69f3e9. Adds the self-hosted video stream
(`GET /v1/playback/sessions/{id}/stream`), `provider` and `watermark_text` on `PlaybackStarted`,
comment reports and comment moderation for student moderators, and the signed undertaking PDF
(`GET /v1/me/registrations/{id}/undertaking`).

## 0.30.0 (17 Nov 2026)

Copied unchanged from Scheduler_Backend at commit b83ee8a. Two optional fields on the sign-in code reply
(`OtpChallenge`), both ignored by older apps:

- `pilot: true` while the app is open only to a pilot list (Scheduler_Backend #570). The reply is then the same for
  every number, whether a code was sent or not, so the code screen says "If this number is on the pilot list, your
  code is on its way" instead of "We sent a code on WhatsApp". A number outside the pilot is now answered with the
  channel a real send would use, never WhatsApp when WhatsApp cannot be sent.
- `sms_fallback_at` when the code went on WhatsApp and the automatic SMS fallback is on (Scheduler_Backend #203,
  off until Gallabox and its webhook are configured): unless WhatsApp has confirmed delivery by then, the same code
  goes by SMS. The code screen counts down to it.

The generated Dart client is regenerated; no path is added or removed.

## 0.29.0 (16 Nov 2026)

Copied unchanged from Scheduler_Backend at commit 33d31e4. Additive changes, all off until the centre sets them:

- 0.27.0: posting and commenting in the community may answer 403 `COMMUNITY_MUTED` with `details.until`, while a member
  is muted after repeated upheld reports (Scheduler_Backend #296). No new path or field.
- 0.28.0 and 0.29.0: `POST /v1/me/link/auto` takes an optional body `{admission_number}` and, while the centre asks
  for the admission number as a second proof (Scheduler_Backend #211), answers `needs_centre` with
  `admission_number_required: true` (a new optional field; 0.28.0's state `needs_admission_number` was never
  published here, because a new response enum value is a breaking change). An app that does not know the field shows
  "Ask your centre"; asking for the number on the "I have already paid" screen is the app's follow-up.

The generated Dart client is regenerated; no path is added or removed.

## 0.26.0 (16 Nov 2026)

Copied unchanged from Scheduler_Backend at commit 9ee0905. Adds `GET /v1/me/registrations/{id}/undertaking`: the
signed undertaking PDF of the student's own registration, kept privately by the server (Scheduler_Backend #256). The
generated Dart client gains the call on `JoiningApi`; nothing else changes.

## 0.25.0 (15 Nov 2026)

The full Student API surface, copied unchanged from Scheduler_Backend at commit 12e8df2:
105 live operations across Stage 1A, Stage 3 and Stage 4, including joining, fees, payments,
receipts, attendance, complaints, community, visitor features, placement proof, referral,
learning, recorded videos and quizzes. This is the contract the generated Dart client is built
from. Later backend changes arrive as a new publish with a version bump and its source commit.

## 0.6.0 (15 Nov 2026)

The student's theme, from Scheduler_Backend #450 (commit 0cccfc7). Adds `GET` and `PUT
/v1/me/preferences` with `ThemePreference` and `ThemeChoice`, reachable before onboarding is
finished. The response says whether the `theme` switch is open to the student; while it is closed
the reply is `light` / `false`. This copy carries the `/v1` surface the app has implemented;
later Stage 3 paths are published when the app reaches them.

## 0.5.0 (14 Nov 2026)

All of Stage 1A is live (Scheduler_Backend #160 to #162, commit 5ef5ad5). The last `planned` routes move to `x-status: live`: branches, linking, the admission and fee plan, consent texts and choices, the age tick, Jobs access, the Campus hand-off, placement prompts and consent requests. The contract adds the onboarding and stage error rules and the `ConsentConflict`/`AnswerConflict` replies; paths and schemas are otherwise unchanged, so the app client needs no change. Versions 0.3.0 and 0.4.0 were published between this copy and the backend's; this file records the copy at 0.5.0.

## 0.2.0 (14 Nov 2026)

Sign-in is live (Scheduler_Backend #159, commit 31ad01e). The six sign-in routes (`/v1/auth/otp/request`, `/otp/resend`, `/otp/verify`, `/v1/auth/refresh`, `/v1/auth/logout`) move to `x-status: live`, with their error replies tightened. Paths and schemas are otherwise unchanged, so the app client needs no change. Linking, consents, the age tick, Jobs access, the hand-off and the prompts are still `planned` (#160 to #162).

## 0.1.0 (14 Nov 2026)

First published contract, from the Student API foundation (Scheduler_Backend #158, commit
8aa49d1). The whole Stage 1A `/v1` surface: config, sign-in, me, linking, consents and the age
tick, Jobs access, the Campus hand-off, placement prompts and consent requests. Named examples for
every state the app shell needs. Live on the server today: `GET /v1/config`, `GET /v1/me`,
`PUT /v1/me/language` (`x-status: live`); the rest answer 404 until their backend issue ships.

## 0.0.0

Nothing published. The scaffold's generated file (28 October 2026) was removed: it described
a design that was replaced.
