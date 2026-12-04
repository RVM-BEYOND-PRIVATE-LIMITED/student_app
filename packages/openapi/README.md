# The Student API contract

`openapi.yaml` is the contract the RVM Student app (`mobile/`) and its web version are built
against. It is a **copy**: the Student API is built in the backend repository, and the backend's
contract is the source of truth. This copy never leads.

**Status: 0.47.0 is published** (4 Dec 2026): the whole Stage 1A, Stage 3 and Stage 4 `/v1`
surface. This copy adds the student portal gaps (0.47.0: each batch's faculty, courses, name and
timing with the attendance, the course so far, the fee follow-ups and monthly feedback on the
faculty, course, centre and app), password sign-in, the username and web passkeys (0.46.0), the students'
feedback on recorded videos (0.45.0: stars and a comment under the video, with RVM's reply,
private to RVM) and the handset move (0.44.1). It also carries recorded videos from Cloudflare
R2 storage (0.44.0: a description and a
picture on each video, a poster on the playback, and a `stream_url` that may be a time-limited
storage link), the pilot phone change (0.43.1) and the Pack 03 web gaps (0.43.0, #832: any fee
amount from Rs 1, qualification, ID document sides and community search). It also carries the
Pack 03 shapes (0.42.0, #784): coins, leaderboard, the home class
card, video access end, planned tests, interview prep, course family and short names, the profile
batch/email/admission date, and the community photo, share and in-post moderation. It also carries
the public batches, videos and seat-request forms (0.39.0 to 0.41.0, student_app #103), continue
watching (0.38.0), the sign-in flags (0.36.0 and 0.37.0), Play Integrity (0.33.0), the admission
history (0.34.0), and the payment terms, the joining amount and the referral rows (0.35.0,
student_app #89). Each route says
`x-status: live` (served now) or `planned` (contract only, 404 until its backend issue ships).

## Publishing a new version

Each publish is one pull request in this repository that:

1. replaces `openapi.yaml` with the backend's contract, `/v1` paths for the app and the web
   version only;
2. raises `info.version` (additive change: minor; fix to wording or examples: patch);
3. sets `info.x-source-commit` to the backend commit the file was copied from;
4. adds a line to `CHANGELOG.md`.

`contract-ci` checks every pull request that touches this folder: the file lints, a change
comes with a higher version, every path is under `/v1`, and a published contract names its
source commit.

## Rules for the contract

- Every reply has a typed schema. Errors use one shape: `code`, `message`, `details`,
  `request_id`.
- Every mutating call documents the `Idempotency-Key` header. Every call from the app
  documents `X-App-Version`.
- Money fields are integer paise and their names end in `_paise`.
- Named examples exist for every state the app shell needs.

## Checking it locally

```bash
npx @redocly/cli@1.34.5 lint --config packages/openapi/redocly.yaml packages/openapi/openapi.yaml
node packages/openapi/tools/check-contract.mjs
node --test packages/openapi/tools/check-contract.test.mjs
```

## A mock server from the examples

A mock server answers from the examples:

```bash
npx @stoplight/prism-cli@5 mock packages/openapi/openapi.yaml --port 4010
```

Pick a named example with the `Prefer` header, for example
`Prefer: example=visitor`. Point the app at it with the dev configuration described in
`mobile/README.md`.

## Generating the Dart client

The generator and its command are decided with the app foundation (student_app #1) and are
written in `mobile/README.md`. The client is generated from this file with no hand edits.
