# RVM Student web version (student_app #7)

A dependency-free web client for iPhone and laptop students. It uses the same
published Student API contract (`packages/openapi/openapi.yaml`) and the CEO's
Pack 03 kit (`design_refe/RVM-Pack-03-student-app-2026-11-30/kit/tokens.css`
plus the shared styles from the pack's `web/*.html`, applied verbatim; only the
pack's dev/state switcher rules are removed). It is served as static files;
there is no build step.

Open `index.html` from a static server (for example
`python3 -m http.server` from the repository root) or add a host in front of
it. `localStorage.student.api` overrides the API base; the default is
`https://student-api.rvmcad.org`.

Sign-in follows the API's web session: the long-lived refresh token is an
httpOnly cookie scoped to `/v1/auth`, and the short-lived access token is held
in memory only. A reload, or any 401, renews it from that cookie once.

Built: phone/OTP sign-in with the web session cookie; Home (today's class,
attendance, test score, day streak, coin balance, fees, videos, quiz, notices,
the Jobs hand-off); timetable and attendance, week by week; Learn with the
protected one-view video player (a Start screen, Back to videos, up next);
fees and receipts (PDF download); Join (course, details, undertaking, payment
with amount choices, batch); community (groups, posts, polls, comments,
report and undo report); complaints (raise, thread, reply, reopen); Rewards
(referral, placement proof,
UPI or bank cash account, coins, level, day streak and the weekly batch
leaderboard); profile, language and theme.

Deployment is not screen work: the host's DNS record, `STUDENT_WEB_HOST`, the
`SERVER_*` secrets and the API's `STUDENT_CORS_ORIGINS` (see the deployment
note below). The backend side is raised with KP on Scheduler_Backend#831.

Four Pack 03 web controls still need a Student API shape, raised on
Scheduler_Backend#832: Fees "Another amount" (a partial fee payment), Join
"Qualification", ID front and back, and community search across the student's
groups. Everything else in the Pack 03 web section is built.

## Checks and hosting (student_app #20 items 11 and 12)

- `web-ci` runs on every pull request that touches the web version or the contract: the scripts
  parse, every `/v1` path the web version calls is in the published contract
  (`apps/web/tool/check-paths.mjs`), and the files the host serves are all there.
- `web-deploy` publishes the web version on its own host on every push to `main` that touches it.
  `apps/web/deploy/build.sh` copies the three files, `robots.txt` and the design tokens into one folder.
  The host is never indexed (student_app #102): `robots.txt` disallows every path (a real file, so the
  page's fallback no longer answers it), the page carries `<meta name="robots" content="noindex,nofollow">`
  and both nginx sites send `X-Robots-Tag: noindex, nofollow`. On the
  server: an HTTP-only site until certbot has the certificate, then HTTPS; `nginx -t` before every
  reload, and a failing test removes only this site.
- It deploys nothing until Prakash has added the host's DNS record (proposed `app.rvmcad.org`),
  the repository variable `STUDENT_WEB_HOST` (a secret of that name works too), and the secrets `SERVER_HOST`, `SERVER_USER` and
  `SERVER_SSH_KEY_BASE64` (the private key base64-encoded, or pasted as it is). The Student API must also allow the host as a browser origin (the
  backend's `STUDENT_CORS_ORIGINS`).
