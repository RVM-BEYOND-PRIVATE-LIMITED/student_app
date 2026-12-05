// The RVM Student web version (student_app #7), the iPhone/laptop client the
// CEO's Pack 03 web screens draw. It uses the same published Student API
// contract as the app. The long-lived refresh token stays in the API's httpOnly
// cookie; the short-lived access token is held in memory only, never in storage.
//
// Screens (Pack 03 `web/`): sign in, home, join, fees, timetable and
// attendance, learn, the protected video player, community, complaints and
// rewards. Coins, the day streak and the weekly batch leaderboard come from
// the live coin routes (#784).
const base = localStorage.getItem('student.api') || 'https://student-api.rvmcad.org';
const app = document.getElementById('app');
const status = document.getElementById('status');
let account = null;
let current = 'home';
let quizAnswers = {};
let accessToken = null;
let refreshPromise = null;
let learnTab = 'videos';
let helpTab = 'complaints';
let timetableWeekOffset = 0;
let scrollTarget = null;

// #87 — a website link may ask for Join (with courses) or Jobs. Keep the
// request through sign-in, then remove it from the address bar so a reload
// does not repeat it.
function readIntent() {
  const params = new URLSearchParams(window.location.search);
  const go = params.get('go');
  const courses = (params.get('course') || '')
    .split(',').map((id) => id.trim()).filter(Boolean);
  if (params.has('go') || params.has('course')) {
    params.delete('go');
    params.delete('course');
    const rest = params.toString();
    history.replaceState({}, '', `${location.pathname}${rest ? `?${rest}` : ''}${location.hash}`);
  }
  return { go, courses };
}
let pendingIntent = readIntent();

const key = () => (crypto.randomUUID ? crypto.randomUUID() : `${Date.now()}-${Math.random()}`);
const json = (r) => r.json();

// The web session: the API gives a short-lived access token in the sign-in body
// and keeps the refresh token in an httpOnly cookie scoped to /v1/auth. Keep the
// access token in memory, and trade the cookie for a new one when a call says 401.
async function refreshAccess() {
  if (!refreshPromise) {
    refreshPromise = (async () => {
      try {
        const pair = await call('/v1/auth/refresh', { method: 'POST', body: {}, retry: false });
        accessToken = pair?.access_token || null;
        return Boolean(accessToken);
      } catch {
        accessToken = null;
        return false;
      } finally {
        refreshPromise = null;
      }
    })();
  }
  return refreshPromise;
}

async function call(path, { method = 'GET', body, retry = true } = {}) {
  const headers = { Accept: 'application/json' };
  if (accessToken) headers.Authorization = `Bearer ${accessToken}`;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  if (method !== 'GET') headers['Idempotency-Key'] = key();
  const res = await fetch(`${base}${path}`, {
    method, headers, credentials: 'include',
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const data = await res.json().catch(() => ({}));
  // A 401 on a signed-in call: refresh from the cookie once, then replay it.
  const isAuthPath = String(path).split('/')[2] === 'auth';
  if (res.status === 401 && retry && !isAuthPath) {
    if (await refreshAccess()) return call(path, { method, body, retry: false });
  }
  if (!res.ok) {
    let message = data?.message || data?.error?.message || `HTTP ${res.status}`;
    const details = data?.details;
    const wait = Number(details?.retry_after);
    // #766: the API says how long the tester must wait; show it instead of only "Try again later".
    if (res.status === 429 && data?.code === 'RATE_LIMITED' && String(path).includes('/auth/otp/') && Number.isFinite(wait) && wait > 0) {
      const minutes = Math.ceil(wait / 60);
      const which = details?.limit === 'phone' ? ' for this number' : details?.limit === 'network' ? ' from this network' : '';
      message = `Too many codes${which}. Try again in ${minutes} minute${minutes === 1 ? '' : 's'}.`;
    }
    const error = new Error(message);
    error.code = data?.code || data?.error?.code || null;
    error.status = res.status;
    error.details = details || null;
    throw error;
  }
  return data?.data ?? data;
}

// multipart/form-data uploads (the ID document, the placement letter): let the browser set
// the boundary, so no Content-Type header here.
async function callForm(path, form) {
  const headers = { Accept: 'application/json', 'Idempotency-Key': key() };
  const res = await fetch(`${base}${path}`, { method: 'POST', headers, credentials: 'include', body: form });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data?.message || data?.error?.message || `HTTP ${res.status}`);
  return data?.data ?? data;
}

// ── Feel (KP, 4 Dec 2026: "clicking a button should give some effect") ──────
// Every press answers at once: a button whose work takes time shows a spinner and cannot be pressed twice;
// moving to another screen lights its menu entry, dims the old screen and runs a thin bar along the top until
// the new one is ready; a new screen rises in at the top; results and errors show as a short note at the
// bottom (a toast) instead of a browser alert.
let shownScreen = null;
function view(html) {
  app.innerHTML = html;
  // A new screen rises in and starts at the top; a re-render of the same screen stays where it is.
  if (shownScreen !== current) {
    shownScreen = current;
    app.querySelector('.w-main')?.classList.add('enter');
    window.scrollTo?.(0, 0);
  }
}

const progress = (() => {
  let bar = null;
  let running = 0;
  const el = () => {
    if (!bar) { bar = document.createElement('div'); bar.id = 'nav-progress'; bar.setAttribute('aria-hidden', 'true'); document.body.append(bar); }
    return bar;
  };
  return {
    start() {
      running += 1;
      const b = el();
      b.className = '';
      void b.offsetWidth; // restart the growth from zero
      b.className = 'on';
    },
    done() {
      running = Math.max(0, running - 1);
      if (!running) el().className = 'done';
    },
  };
})();

function toast(message, kind = 'good') {
  if (!message) return;
  let box = document.getElementById('toasts');
  if (!box) {
    box = document.createElement('div');
    box.id = 'toasts';
    box.setAttribute('role', 'status');
    box.setAttribute('aria-live', 'polite');
    document.body.append(box);
  }
  const t = document.createElement('div');
  t.className = `toast ${kind}`;
  t.textContent = String(message);
  box.append(t);
  while (box.children.length > 3) box.firstElementChild.remove();
  setTimeout(() => { t.classList.add('out'); setTimeout(() => t.remove(), 260); }, kind === 'bad' ? 5200 : 3200);
}

// A press whose handler returns a promise: the button shows a spinner until it settles, cannot be pressed again
// meanwhile, and an error the handler did not catch is shown instead of being lost.
function pressed(el, result) {
  if (!result || typeof result.then !== 'function') return result;
  const isButton = Boolean(el?.matches?.('button, .btn, .row, .vid'));
  if (isButton) el.setAttribute('aria-busy', 'true');
  return result
    .catch((e) => { toast(e?.message || 'Something went wrong. Try again.', 'bad'); })
    .finally(() => { if (isButton) el.removeAttribute('aria-busy'); });
}
function withFeel(el) {
  const handler = el.onclick;
  if (!handler || el.dataset.feel) return;
  el.dataset.feel = '1';
  el.onclick = (event) => pressed(el, handler.call(el, event));
}

const SKELETON = '<div class="sk sk-hero"></div><div class="sk sk-line"></div><div class="sk sk-card"></div><div class="sk sk-card"></div>';
function escape(value) { return String(value ?? '').replace(/[&<>"']/g, (c) => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c])); }
function money(paise) { return `₹${Math.round(Number(paise || 0) / 100).toLocaleString('en-IN')}`; }
function dayText(iso) {
  const d = new Date(`${String(iso || '').slice(0, 10)}T00:00:00`);
  if (Number.isNaN(d.getTime())) return escape(iso || '');
  return d.toLocaleDateString('en-IN', { weekday: 'short', day: 'numeric', month: 'short' });
}
function timeRange(start, end) { return [start, end].filter(Boolean).join('–'); }
function isoDay(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}
function serverText(value) { return String(value ?? '').replace(/_/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase()); }
async function safeCall(path) { try { return await call(path); } catch { return null; } }
// Like safeCall, but a refusal comes back as { error: code }, so a screen can say why a list is empty.
async function callOrError(path) { try { return await call(path); } catch (e) { return { error: e.code || 'ERROR' }; } }
function videosEmpty(videos) {
  if (videos?.error === 'MODULE_OFF') return 'Videos are not open yet.';
  if (videos?.error) return 'Videos could not load. Try again later.';
  return 'No videos yet. Your centre adds them here.';
}

// What is owed and when (Fees, Home). An instalment order pays everything still due up to its date
// (the server's rule), so a plan row's amount to pay counts the earlier unpaid rows too.
function unpaidRows(fees) {
  return (fees?.plan || [])
    .filter((p) => p.status !== 'paid' && Number(p.balance_due_paise ?? p.amount_paise) > 0)
    .sort((a, b) => String(a.due_date).localeCompare(String(b.due_date)));
}
function dueUpTo(fees, date) {
  return unpaidRows(fees).filter((p) => p.due_date <= date).reduce((sum, p) => sum + Number(p.balance_due_paise ?? p.amount_paise), 0);
}
function nextFee(fees) {
  const rows = unpaidRows(fees);
  if (!rows.length) return { amount: Number(fees?.due_paise || 0), dueDate: null, date: fees?.next_due_date || null, overdue: false };
  const overdue = rows.filter((p) => p.status === 'overdue');
  // Overdue rows are paid together; otherwise the next row on its own.
  const target = overdue.length ? overdue[overdue.length - 1] : rows[0];
  return { amount: dueUpTo(fees, target.due_date), dueDate: target.due_date, date: overdue.length ? overdue[0].due_date : target.due_date, overdue: overdue.length > 0 };
}

// The Pack 03 web shell: the dark side menu (W01–W07) and the working area.
const NAV = [
  ['home', 'Home', 'M4 11l8-7 8 7v9h-5v-6H9v6H4z'],
  ['timetable', 'Timetable', 'M4 6h16v14H4zM4 10h16M8 3v4M16 3v4'],
  ['learn', 'Learn', 'M2 9l10-5 10 5-10 5zM6 11v5c3 3 9 3 12 0v-5'],
  ['fees', 'Fees', 'M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6'],
  ['community', 'Community', 'M4 5h16v11H9l-5 4z'],
  ['rewards', 'Rewards', 'M4 11h16v10H4zM3 7h18v4H3zM12 7v14M12 7c-1.5-3-5-3.5-5-1.5S10 7 12 7zM12 7c1.5-3 5-3.5 5-1.5S14 7 12 7z'],
  ['complaints', 'Complaints', 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.7.4-1 .9-1 1.7M12 17v.5'],
];
// Joining gets a menu entry second in the menu while there is something to do in it: before this, Join
// opened only from a website link, and it left the menu with the payment, so a student who left after
// paying could not get back to step 5. joinState (readJoinState) is:
//   'join'      no admission and no registration yet
//   'continue'  no admission, a registration in progress (steps 1 to 4)
//   'batch'     the joining payment made the admission and a batch can still be chosen (step 5)
//   null        nothing to do
const JOIN_LABELS = { join: 'Join a course', continue: 'Continue joining', batch: 'Choose your batch' };
const JOIN_ICON = 'M12 5v14M5 12h14';
const isVisitor = () => (account?.stage || 'visitor') === 'visitor';
let joinState; // undefined until read: the menu then shows Join to a visitor only
const joinNow =() => joinState || (isVisitor() ? 'join' : null);
const navItems = () => (joinNow() ? [NAV[0], ['join', JOIN_LABELS[joinNow()], JOIN_ICON], ...NAV.slice(1)] : NAV);

async function readJoinState({ fresh = true, registration: known } = {}) {
  if (fresh) {
    const me = await safeCall('/v1/me');
    if (me) account = { ...(account || {}), ...me };
  }
  const registration = known !== undefined ? known : await safeCall('/v1/me/registrations');
  if (isVisitor()) {
    joinState = ['draft', 'submitted'].includes(registration?.status) ? 'continue' : 'join';
  } else if (registration?.status === 'admitted') {
    const open = await safeCall('/v1/me/batches');
    joinState = (open?.batches || []).length ? 'batch' : null;
  } else {
    joinState = null;
  }
  return joinState;
}

function navLink([id, label, path]) {
  return `<a href="#${id}" class="${current === id ? 'is-on' : ''}" data-screen="${id}">
    <svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="${path}"></path></svg>
    <span>${label}</span></a>`;
}

const LOGO = `<svg class="logo" role="img" aria-label="RVM" width="84" height="20.9" viewBox="713.043 450.145 495.832 123.410"><path fill="currentColor" d="M 800.109375 450.9375 C 800.109375 450.507812 799.765625 450.160156 799.335938 450.160156 L 756.578125 450.160156 L 756.578125 450.144531 L 713.042969 450.144531 L 713.042969 572.777344 C 713.042969 573.203125 713.390625 573.550781 713.816406 573.550781 L 755.804688 573.550781 C 756.230469 573.550781 756.578125 573.203125 756.578125 572.777344 L 756.578125 494.46875 C 756.578125 494.042969 756.921875 493.695312 757.351562 493.695312 L 799.335938 493.695312 C 799.765625 493.695312 800.109375 493.347656 800.109375 492.921875 Z M 800.109375 450.9375  M 1165.34375 450.144531 L 990.023438 450.144531 C 989.597656 450.144531 989.25 450.488281 989.25 450.917969 L 989.25 572.777344 C 989.25 573.203125 989.597656 573.550781 990.023438 573.550781 L 1032.011719 573.550781 C 1032.4375 573.550781 1032.78125 573.203125 1032.78125 572.777344 L 1032.78125 494.449219 C 1032.78125 494.023438 1033.128906 493.675781 1033.558594 493.675781 L 1076.523438 493.675781 C 1076.949219 493.675781 1077.296875 494.023438 1077.296875 494.449219 L 1077.296875 572.777344 C 1077.296875 573.203125 1077.644531 573.550781 1078.070312 573.550781 L 1120.054688 573.550781 C 1120.484375 573.550781 1120.832031 573.203125 1120.832031 572.777344 L 1120.832031 494.449219 C 1120.832031 494.023438 1121.175781 493.675781 1121.601562 493.675781 L 1164.570312 493.675781 C 1164.996094 493.675781 1165.34375 494.023438 1165.34375 494.449219 L 1165.34375 572.777344 C 1165.34375 573.203125 1165.6875 573.550781 1166.117188 573.550781 L 1208.101562 573.550781 C 1208.53125 573.550781 1208.875 573.203125 1208.875 572.777344 L 1208.875 450.917969 C 1208.875 450.488281 1208.53125 450.144531 1208.101562 450.144531 Z M 1165.34375 450.144531  M 926.460938 450.144531 L 926.453125 450.164062 L 912.78125 486.113281 L 894.792969 533.421875 L 894.570312 533.421875 L 884.472656 506.875 L 884.480469 506.875 L 863.101562 450.644531 C 862.988281 450.339844 862.699219 450.144531 862.378906 450.144531 L 817.453125 450.144531 C 816.910156 450.144531 816.539062 450.6875 816.730469 451.191406 L 822.222656 465.632812 L 843.78125 522.34375 L 848 533.421875 L 863.0625 573.054688 C 863.175781 573.355469 863.464844 573.554688 863.785156 573.554688 L 925.578125 573.554688 C 925.898438 573.554688 926.1875 573.355469 926.300781 573.054688 L 937.472656 543.664062 L 953.472656 501.582031 L 967.140625 465.632812 L 972.632812 451.191406 C 972.824219 450.6875 972.453125 450.144531 971.910156 450.144531 Z M 926.460938 450.144531 "></path></svg>`;

function shell(title, action, body) {
  const name = account?.name || account?.student_name || account?.phone_masked || 'Student';
  const initial = escape(String(name).trim().charAt(0).toUpperCase() || 'S');
  const person = account?.course_name || account?.course || account?.phone_masked || '';
  return `<div class="w-app">
    <nav class="w-side" aria-label="Student">
      <div class="w-brand">${LOGO}<span>Student</span></div>
      <div class="w-nav">${navItems().map(navLink).join('')}</div>
      <div class="w-user" data-screen="profile" role="button" tabindex="0"><span class="avatar">${initial}</span><span><b>${escape(name)}</b><i>${escape(person)}</i></span></div>
    </nav>
    <main class="w-main" data-region="main">
      <div class="w-top"><h1>${escape(title)}</h1><div class="hstack keep" style="flex:1 1 300px;justify-content:flex-end">${action || ''}</div></div>
      ${body}
    </main>
  </div>`;
}

function wire() {
  document.querySelectorAll('[data-screen]').forEach((el) => {
    el.onclick = (event) => {
      event.preventDefault();
      if (el.dataset.screen === 'learn' && el.dataset.learnTab) learnTab = el.dataset.learnTab;
      if (el.dataset.screen === 'complaints' && el.dataset.helpTab) helpTab = el.dataset.helpTab;
      if (el.dataset.scroll) scrollTarget = el.dataset.scroll;
      go(el.dataset.screen);
    };
  });
  document.querySelectorAll('[data-action]').forEach((el) => { setupAction(el); withFeel(el); });
  document.querySelectorAll('[data-refresh]').forEach((el) => { el.onclick = () => go(current); });
}

function setupAction(el) {
  el.onclick = async (event) => {
    event.preventDefault();
    const action = el.dataset.action;
    const id = el.dataset.id;
    try {
      if (action === 'pay') return openPayPanel(el.dataset.due ? { purpose: 'instalment', dueDate: el.dataset.due, amount: Number(el.dataset.amount || 0) } : { purpose: 'balance', full: el.dataset.full === '1' });
      if (action === 'receipt') return downloadReceipt(id);
      if (action === 'video') return openVideo(id);
      if (action === 'extra-view') return askExtraView(el, id);
      if (action === 'group') return renderCommunityGroup(id, el.dataset.name);
      if (action === 'post') return renderCommunityPost(id, el.dataset.group, el.dataset.name);
      if (action === 'join-meet') return window.open(el.dataset.url, '_blank', 'noopener');
      if (action === 'pack') return openInterviewPack(id);
      if (action === 'jobs') return renderJobs();
      if (action === 'signout') return signOut();
      if (action === 'quiz') return submitQuiz();
    } catch (error) {
      toast(error.message, 'bad');
    }
  };
}

// ── Sign in (web.student_sign_in) ─────────────────────────────────────────
// Sign-in codes go by SMS (KP, 3 Dec 2026; WhatsApp comes later). Only the words before sending are
// fixed here: after sending, the line names the channel the API's reply gives (`channel`), so the
// move to WhatsApp needs no change to this page.
const CODE_CHANNEL = 'SMS';
// The video beside the sign-in form (KP, 4 Dec 2026): one of RVM CAD's own YouTube videos, played in place.
// To show another one, put its id here (the part after watch?v=); the video must allow embedding. The picture is
// YouTube's own, and nothing loads from YouTube until the play button is pressed.
const SIGN_IN_VIDEO = { id: 'h-cnsX0LcFg', title: 'An RVM CAD student got a design job' };
const PLAY_ICON = '<svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 4l13 8-13 8z"></path></svg>';
function signInVideo() {
  const v = SIGN_IN_VIDEO;
  return `<div class="photo sv" id="sv-box"><img class="sv-img" src="https://i.ytimg.com/vi/${encodeURIComponent(v.id)}/hqdefault.jpg" alt="" decoding="async"><span class="sv-cap">${escape(v.title)}</span><button type="button" class="play" id="sv-play" aria-label="Play the video: ${escape(v.title)}">${PLAY_ICON}</button></div>`;
}
/** Swaps the picture for YouTube's player, which starts at once (the tap is the gesture autoplay needs). */
function playSignInVideo() {
  const box = document.getElementById('sv-box');
  if (!box || box.classList.contains('is-playing')) return;
  const v = SIGN_IN_VIDEO;
  box.classList.add('is-playing');
  box.innerHTML = `<iframe src="https://www.youtube-nocookie.com/embed/${encodeURIComponent(v.id)}?autoplay=1&rel=0&playsinline=1" title="${escape(v.title)}" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>`;
}
const CHANNEL_NAMES = { sms: 'SMS', whatsapp: 'WhatsApp' };
const clock = (s) => `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
function sentLine(challenge, phone, again = false) {
  if (challenge?.pilot) return 'If this number is on the test list, the code is on its way.';
  const by = CHANNEL_NAMES[challenge?.channel] || CODE_CHANNEL;
  const to = /^\d{10}$/.test(phone) ? ` to ••${phone.slice(-4)}` : '';
  const fallback = challenge?.sms_fallback_at ? ' If it does not arrive, it comes by SMS too.' : '';
  return `${again ? 'Code sent again' : 'Code sent'} by ${by}${to}.${fallback}`;
}

// ── Passwords (Student API 0.46.0, KP 4 Dec 2026) ─────────────────────────
// A student signs in with the phone number or a username and a password, so the SMS code is needed only the first
// time, on a new phone, and to reset a forgotten password. After the first code the student must make a password
// (`Me.sign_in.needs_password`). Fingerprint or face sign-in is a passkey kept by this browser's phone or computer.
let config = null; // /v1/config, read in start()
const passwordOn = () => Boolean(config?.password_sign_in);
const passkeyOn = () => Boolean(config?.passkey_sign_in) && typeof window.PublicKeyCredential === 'function' && Boolean(navigator.credentials);
const installId = () => localStorage.getItem('student.install') || (localStorage.setItem('student.install', key()), localStorage.getItem('student.install'));
const needsPassword = () => Boolean(account?.sign_in?.needs_password);
const EYE = '<svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"></path><circle cx="12" cy="12" r="3"></circle></svg>';
const FINGERPRINT = '<svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 11v3a8 8 0 0 1-1.2 4.2M8.5 8.8A4 4 0 0 1 16 11v1.5M8 11v2a12 12 0 0 1-.8 4.3M17.9 15a16 16 0 0 1-.9 4M5.3 6.2A8 8 0 0 1 20 11v1M4 11a8 8 0 0 1 .5-2.8M4.6 15.5A12 12 0 0 0 4 13"></path></svg>';
function passwordField(id, label, autocomplete) {
  return `<label class="field"><span>${escape(label)}</span><span class="fieldrow"><input id="${id}" class="input" type="password" autocomplete="${autocomplete}" maxlength="64" /><button type="button" class="iconbtn pw-eye" data-eye="${id}" aria-label="Show the password" aria-pressed="false">${EYE}</button></span></label>`;
}
function wireEyes() {
  document.querySelectorAll('[data-eye]').forEach((b) => {
    b.onclick = () => {
      const input = document.getElementById(b.dataset.eye);
      const show = input.type === 'password';
      input.type = show ? 'text' : 'password';
      b.setAttribute('aria-pressed', String(show));
      b.setAttribute('aria-label', show ? 'Hide the password' : 'Show the password');
    };
  });
}

// WebAuthn's options and answers travel as JSON with base64url bytes. Newer browsers convert them themselves.
const fromB64u = (s) => { const b = atob(String(s).replace(/-/g, '+').replace(/_/g, '/').padEnd(Math.ceil(String(s).length / 4) * 4, '=')); return Uint8Array.from(b, (c) => c.charCodeAt(0)).buffer; };
const toB64u = (buf) => btoa(String.fromCharCode(...new Uint8Array(buf))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
function requestOptions(o) {
  if (PublicKeyCredential.parseRequestOptionsFromJSON) return PublicKeyCredential.parseRequestOptionsFromJSON(o);
  return { ...o, challenge: fromB64u(o.challenge), allowCredentials: (o.allowCredentials || []).map((c) => ({ ...c, id: fromB64u(c.id) })) };
}
function creationOptions(o) {
  if (PublicKeyCredential.parseCreationOptionsFromJSON) return PublicKeyCredential.parseCreationOptionsFromJSON(o);
  return {
    ...o, challenge: fromB64u(o.challenge), user: { ...o.user, id: fromB64u(o.user.id) },
    excludeCredentials: (o.excludeCredentials || []).map((c) => ({ ...c, id: fromB64u(c.id) })),
  };
}
function credentialJson(c) {
  if (typeof c.toJSON === 'function') return c.toJSON();
  const r = c.response;
  const response = { clientDataJSON: toB64u(r.clientDataJSON) };
  if (r.attestationObject) {
    response.attestationObject = toB64u(r.attestationObject);
    response.transports = typeof r.getTransports === 'function' ? r.getTransports() : [];
  } else {
    response.authenticatorData = toB64u(r.authenticatorData);
    response.signature = toB64u(r.signature);
    if (r.userHandle) response.userHandle = toB64u(r.userHandle);
  }
  return { id: c.id, rawId: toB64u(c.rawId), type: c.type, response, clientExtensionResults: c.getClientExtensionResults ? c.getClientExtensionResults() : {}, authenticatorAttachment: c.authenticatorAttachment || undefined };
}
/** The browser's own words when the student cancels or the device has no fingerprint or face. */
function passkeyMessage(e, fallback) {
  if (e?.name === 'NotAllowedError' || e?.name === 'AbortError') return 'Cancelled. Try again, or use your password.';
  if (e?.name === 'InvalidStateError') return 'Fingerprint or face sign-in is already on for this device.';
  if (e?.name === 'NotSupportedError' || e?.name === 'SecurityError') return 'This browser cannot use fingerprint or face sign-in here.';
  return e?.message || fallback;
}
async function platformPasskeyReady() {
  if (!passkeyOn()) return false;
  try { return await PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable(); } catch { return false; }
}

function signInLeft() {
  return `<div class="l">${LOGO.replace('width="84" height="20.9"', 'width="120" height="29.9"')}
      <h1 class="display" style="font-size:44px;line-height:48px">Your classes, fees and videos. On any phone.</h1>
      <p class="p muted">Use the number you gave at admission. The same number works in the Android app and for jobs.</p>
      ${signInVideo()}
    </div>`;
}

/** The sign-in screen: the password by default when it is on, otherwise (or when asked) the SMS code. */
function signIn(opts = {}) {
  if (opts.mode !== 'code' && passwordOn()) return passwordSignIn(opts);
  return codeSignIn(opts);
}

function passwordSignIn(opts = {}) {
  stopPlayback();
  status.textContent = 'Not signed in';
  view(`<section class="w-app"><main class="w-main" data-region="main" style="padding:0"><div class="wsign">
    ${signInLeft()}
    <div class="r">
      <h2 class="h2">Sign in</h2>
      <label class="field"><span>Mobile number or username</span><input id="login" class="input" autocomplete="username" autocapitalize="none" spellcheck="false" maxlength="40" placeholder="10-digit number or username" value="${escape(opts.login || '')}" /></label>
      ${passwordField('password', 'Password', 'current-password')}
      <button id="pw-go" class="btn btn-primary btn-xl btn-block">Sign in</button>
      ${passkeyOn() ? `<button id="pk-go" class="btn btn-outline btn-xl btn-block">${FINGERPRINT}<span>Sign in with fingerprint or face</span></button>` : ''}
      <p id="error" class="errline" aria-live="polite"></p>
      <div class="hstack wrap between"><button id="pw-forgot" class="btn btn-text">Forgot password?</button><button id="pw-code" class="btn btn-text">Sign in with an SMS code</button></div>
      <div class="card note"><p class="p sm">New here, or never made a password? Sign in with an SMS code once; then you make a password.</p></div>
    </div>
  </div></main></section>`);
  document.getElementById('sv-box').onclick = playSignInVideo;
  wireEyes();
  const err = document.getElementById('error');
  const loginBox = document.getElementById('login');
  const phoneOf = () => { const d = loginBox.value.replace(/\D+/g, ''); return /^[6-9]\d{9}$/.test(d.slice(-10)) && !/[a-z]/i.test(loginBox.value) ? d.slice(-10) : ''; };
  const goBtn = document.getElementById('pw-go');
  const submit = async () => {
    const login = loginBox.value.trim();
    const password = document.getElementById('password').value;
    if (!login || !password) { err.textContent = 'Enter your mobile number or username, and your password.'; return; }
    goBtn.disabled = true;
    err.textContent = '';
    try {
      const signed = await call('/v1/auth/password/sign-in', { method: 'POST', body: { login, password, device: { install_id: installId(), platform: 'web' } } });
      accessToken = signed?.tokens?.access_token || null;
      account = signed.account;
      await afterSignIn();
    } catch (e) {
      goBtn.disabled = false;
      err.textContent = e.message;
      if (e.code === 'INVALID_LOGIN') document.getElementById('password').value = '';
    }
  };
  goBtn.onclick = submit;
  document.getElementById('password').onkeydown = (e) => { if (e.key === 'Enter') submit(); };
  document.getElementById('pw-forgot').onclick = () => codeSignIn({ forgot: true, phone: phoneOf() });
  document.getElementById('pw-code').onclick = () => codeSignIn({ phone: phoneOf() });
  const pk = document.getElementById('pk-go');
  if (pk) pk.onclick = async () => {
    pk.disabled = true;
    err.textContent = '';
    try {
      const ch = await call('/v1/auth/passkey/options', { method: 'POST', body: {} });
      const credential = await navigator.credentials.get({ publicKey: requestOptions(ch.options) });
      const signed = await call('/v1/auth/passkey/sign-in', { method: 'POST', body: { challenge_id: ch.challenge_id, response: credentialJson(credential) } });
      accessToken = signed?.tokens?.access_token || null;
      account = signed.account;
      await afterSignIn();
    } catch (e) {
      pk.disabled = false;
      err.textContent = passkeyMessage(e, 'Fingerprint or face sign-in did not work. Use your password.');
    }
  };
  (opts.login ? document.getElementById('password') : loginBox).focus();
}

/**
 * Make the password: required after the first code (`required`), after "Forgot password?" (`forgot`, within 15
 * minutes of the code sign-in no current password is asked), or from Settings (`change`). Then, in a browser with
 * fingerprint or face, offer to turn it on.
 */
function renderSetPassword(mode, then = afterSignIn) {
  stopPlayback();
  const first = mode === 'required';
  const change = mode === 'change' && account?.sign_in?.password_set;
  const title = first ? 'Create your password' : mode === 'forgot' ? 'Choose a new password' : (change ? 'Change your password' : 'Create your password');
  const lead = first
    ? 'Next time, sign in with your number (or a username) and this password. No SMS code needed.'
    : 'At least 8 characters. A few words you will remember work well.';
  view(`<div class="w-app"><main class="w-main"><div class="card" style="max-width:560px;margin:0 auto"><div class="stack">
    <h1 class="h2">${escape(title)}</h1>
    <p class="p sm muted">${escape(lead)}</p>
    ${change ? passwordField('pw-current', 'Current password', 'current-password') : ''}
    ${passwordField('pw-new', 'New password', 'new-password')}
    ${passwordField('pw-again', 'Type it again', 'new-password')}
    <p class="cap">At least 8 characters. Not your phone number, and not a common one like 12345678.</p>
    ${first ? `<label class="field"><span>Username (optional)</span><input id="pw-user" class="input" autocomplete="username" autocapitalize="none" spellcheck="false" maxlength="20" placeholder="for example ravi.k" value="${escape(account?.sign_in?.username || '')}" /></label>
    <p class="cap">4 to 20 letters, numbers, dots or underscores, starting with a letter. Your number always works too.</p>` : ''}
    <button class="btn btn-primary btn-xl btn-block" id="pw-save">${first ? 'Save and continue' : 'Save password'}</button>
    <p id="pw-msg" class="errline" aria-live="polite"></p>
    ${mode === 'change' ? '<button class="btn btn-text" id="pw-back">Back to Settings</button>' : '<button class="btn btn-text" data-action="signout">Sign out</button>'}
  </div></div></main></div>`);
  wire();
  wireEyes();
  on('pw-back', () => go('profile'));
  on('pw-save', async () => {
    const msg = document.getElementById('pw-msg');
    const button = document.getElementById('pw-save');
    const password = document.getElementById('pw-new').value;
    if (password !== document.getElementById('pw-again').value) { msg.textContent = 'The two passwords are not the same.'; return; }
    if (password.length < 8) { msg.textContent = 'Use at least 8 characters.'; return; }
    button.disabled = true;
    msg.textContent = '';
    try {
      const username = document.getElementById('pw-user')?.value.trim();
      if (first && username && username.toLowerCase() !== (account?.sign_in?.username || '')) {
        await call('/v1/me/username', { method: 'PUT', body: { username } });
      }
      const body = { password };
      const current = document.getElementById('pw-current')?.value;
      if (change && current) body.current_password = current;
      await call('/v1/me/password', { method: 'PUT', body });
      account = { ...(account || {}), ...(await call('/v1/me')) };
      if (mode !== 'change' && await platformPasskeyReady() && !(account?.sign_in?.passkeys > 0)) return offerPasskey(then);
      await then();
    } catch (e) {
      button.disabled = false;
      msg.textContent = e.message;
    }
  });
  document.getElementById(change ? 'pw-current' : 'pw-new').focus();
}

/** Turn on fingerprint or face sign-in for this browser. Throws the browser's or the API's refusal. */
async function addPasskey(currentPassword) {
  const body = currentPassword ? { current_password: currentPassword } : {};
  const ch = await call('/v1/me/passkeys/options', { method: 'POST', body });
  const credential = await navigator.credentials.create({ publicKey: creationOptions(ch.options) });
  const ua = navigator.userAgentData?.platform || (/Android/i.test(navigator.userAgent) ? 'Android' : /iPhone|iPad/i.test(navigator.userAgent) ? 'iPhone' : /Mac/i.test(navigator.userAgent) ? 'Mac' : /Windows/i.test(navigator.userAgent) ? 'Windows' : 'This device');
  return call('/v1/me/passkeys', { method: 'POST', body: { challenge_id: ch.challenge_id, response: credentialJson(credential), label: `${ua} browser`.slice(0, 60) } });
}

function offerPasskey(then) {
  view(`<div class="w-app"><main class="w-main"><div class="card" style="max-width:560px;margin:0 auto"><div class="stack">
    <h1 class="h2">Sign in with your fingerprint or face?</h1>
    <p class="p sm muted">On this phone or computer, sign in with your fingerprint, face or screen lock instead of typing your password. Turn it on only on your own device, never on a shared or centre computer.</p>
    <button class="btn btn-primary btn-xl btn-block" id="pk-on">${FINGERPRINT}<span>Turn on</span></button>
    <button class="btn btn-outline btn-md btn-block" id="pk-later">Not now</button>
    <p id="pk-msg" class="errline" aria-live="polite"></p>
  </div></div></main></div>`);
  on('pk-later', () => then());
  on('pk-on', async () => {
    const button = document.getElementById('pk-on');
    button.disabled = true;
    try {
      await addPasskey();
      account = { ...(account || {}), ...(await call('/v1/me')) };
      await then();
    } catch (e) {
      button.disabled = false;
      document.getElementById('pk-msg').textContent = passkeyMessage(e, 'It could not be turned on. You can do it later in Settings.');
    }
  });
}

function codeSignIn(opts = {}) {
  stopPlayback();
  status.textContent = 'Not signed in';
  view(`<section class="w-app"><main class="w-main" data-region="main" style="padding:0"><div class="wsign">
    ${signInLeft()}
    <div class="r">
      <h2 class="h2">${opts.forgot ? 'Reset your password' : 'Sign in'}</h2>
      ${opts.forgot ? '<p class="p sm muted">We send a code to your number. After you enter it, you choose a new password.</p>' : ''}
      <label class="field"><span>Mobile number</span><input id="phone" class="input" inputmode="numeric" autocomplete="tel" placeholder="10-digit number" value="${escape(opts.phone || '')}" /></label>
      <button id="send" class="btn btn-primary btn-xl btn-block"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 5h16v11H9l-5 4z"></path></svg><span>Send code by ${CODE_CHANNEL}</span></button>
      <p class="cap" id="sent-line" aria-live="polite">We send a six-digit code by ${CODE_CHANNEL} to this number.</p>
      ${opts.forgot ? '' : '<div class="card note"><p class="p sm">New here? Sign in with your number, then choose Join a course.</p></div>'}
      <div id="code-box" class="stack" hidden>
        <label class="field"><span>Six-digit code</span><input id="code" class="input" inputmode="numeric" autocomplete="one-time-code" maxlength="6" placeholder="000000" style="font-family:var(--font-mono);font-size:22px;font-weight:700;letter-spacing:.4em;text-align:center" /></label>
        <button id="verify" class="btn btn-primary btn-xl btn-block">${opts.forgot ? 'Continue' : 'Sign in'}</button>
        <button id="resend" class="btn btn-text" hidden>Send again in 60s</button>
      </div>
      <p id="error" class="errline"></p>
      ${passwordOn() ? '<button id="to-password" class="btn btn-text">Sign in with your password</button>' : ''}
    </div>
  </div></main></section>`);
  document.getElementById('sv-box').onclick = playSignInVideo;
  on('to-password', () => passwordSignIn({ login: document.getElementById('phone').value.trim() }));
  const send = document.getElementById('send');
  let waitTimer = null;
  send.onclick = async () => {
    try {
      const phone = document.getElementById('phone').value.trim();
      const challenge = await call('/v1/auth/otp/request', { method: 'POST', body: { phone } });
      window._challenge = challenge.challenge_id;
      document.getElementById('sent-line').textContent = sentLine(challenge, phone);
      document.getElementById('error').textContent = '';
      document.getElementById('code-box').hidden = false;
      send.disabled = true;
      const resend = document.getElementById('resend');
      // The resend opens when the API says (resend_available_at); 60 seconds if it does not say.
      const opensAt = Date.parse(challenge.resend_available_at || '');
      let wait = Number.isFinite(opensAt) ? Math.max(1, Math.ceil((opensAt - Date.now()) / 1000)) : 60;
      resend.hidden = false;
      resend.disabled = true;
      resend.textContent = `Send again in ${clock(wait)}`;
      clearInterval(waitTimer);
      waitTimer = setInterval(() => {
        wait -= 1;
        if (wait <= 0) { clearInterval(waitTimer); resend.disabled = false; resend.textContent = 'Send again'; }
        else resend.textContent = `Send again in ${clock(wait)}`;
      }, 1000);
      resend.onclick = async () => {
        resend.disabled = true;
        try {
          const again = await call('/v1/auth/otp/resend', { method: 'POST', body: { challenge_id: window._challenge } });
          if (again?.challenge_id) window._challenge = again.challenge_id;
          document.getElementById('sent-line').textContent = sentLine(again, phone, true);
          resend.textContent = 'Code sent again';
        } catch (e) {
          resend.disabled = false;
          document.getElementById('error').textContent = e.message;
        }
      };
    } catch (e) { document.getElementById('error').textContent = e.message; }
  };
  document.getElementById('verify').onclick = async () => {
    try {
      const code = document.getElementById('code').value.trim();
      const signed = await call('/v1/auth/otp/verify', {
        method: 'POST',
        body: { challenge_id: window._challenge, code, device: { install_id: installId(), platform: 'web' } },
      });
      accessToken = signed?.tokens?.access_token || signed?.access_token || null;
      account = signed.account;
      // "Forgot password?": the code sign-in is the proof; the new password needs no old one for 15 minutes.
      if (opts.forgot && account?.sign_in) return renderSetPassword('forgot');
      await afterSignIn();
    } catch (e) {
      document.getElementById('error').textContent = e.message;
      document.getElementById('code')?.classList.add('err');
    }
  };
  document.getElementById('phone').focus();
}

async function afterSignIn() {
  status.textContent = account?.phone_masked || 'Signed in';
  await theme();
  // KP: the password is required after the first code, before anything else.
  if (needsPassword()) return renderSetPassword('required');
  if (needsFirstSteps()) return renderFirstSteps(afterSignIn);
  const intent = pendingIntent;
  pendingIntent = { go: null, courses: [] };
  if (intent.go === 'join') return renderJoin(intent.courses);
  if (intent.go === 'jobs') return renderJobs();
  return go('home');
}

// ── First steps (the app's ConsentScreen: the 18+ tick and the consent lines) ──
// Until both are done the API answers 403 ONBOARDING_INCOMPLETE ("Finish the first steps first.") to
// Join, Fees and every other screen, and the web had no screen for them: a new person signed in on
// the web could not start joining. The texts and their versions come from the server, in the account's
// language; the marketing line is optional, as in the app.
function needsFirstSteps() {
  const o = account?.onboarding;
  return Boolean(o) && !(o.age_confirmed && o.required_consent_given);
}

async function renderFirstSteps(then) {
  stopPlayback();
  const page = (inner) => view(`<div class="w-app"><main class="w-main"><div class="card" style="max-width:640px;margin:0 auto"><div class="stack">${inner}</div></div></main></div>`);
  page('<p class="p sm muted">Loading…</p>');
  let texts = [];
  try {
    const all = (await call('/v1/consent-texts')).texts || [];
    const lang = account?.language === 'hi' ? 'hi' : 'en';
    const mine = all.filter((t) => t.language === lang);
    texts = (mine.length ? mine : all.filter((t) => t.language === 'en'))
      .sort((a, b) => (a.required === b.required ? a.purpose.localeCompare(b.purpose) : (a.required ? -1 : 1)));
  } catch (e) {
    page(`<h1 class="h2">Before you continue</h1><p class="errline">${escape(e.message)}</p><button class="btn btn-primary btn-md" id="fs-retry">Try again</button>`);
    on('fs-retry', () => renderFirstSteps(then));
    return;
  }
  const share = texts.find((t) => t.purpose === 'share_profile');
  const marketing = texts.find((t) => t.purpose === 'marketing_story');
  const o = account?.onboarding || {};
  const tick = '<svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12l5 5L20 6"></path></svg>';
  const box = (id, title, text, tag, checked, disabled) => `<label class="row" style="align-items:flex-start;cursor:pointer">
      <span class="check" style="margin-top:2px"><input type="checkbox" id="${id}" ${checked ? 'checked' : ''} ${disabled ? 'disabled' : ''} />${tick}</span>
      <span class="grow"><span class="t">${escape(title)} <span class="pill">${escape(tag)}</span></span><span class="s">${escape(text)}</span></span></label>`;
  page(`<h1 class="h2">Before you continue</h1>
    <p class="p sm muted">Please read and tick the boxes. You can change the optional one later in Profile.</p>
    <div class="card tight">
      ${box('fs-age', 'I am 18 or above', 'This cannot be undone later.', 'Required', o.age_confirmed, o.age_confirmed)}
      ${share ? box('fs-share', 'Share my profile with companies', share.text, 'Required', o.required_consent_given, false) : ''}
      ${marketing ? box('fs-marketing', "Use my placement story in RVM's marketing", marketing.text, 'Optional', false, false) : ''}
    </div>
    <button class="btn btn-primary btn-xl btn-block" id="fs-continue">Continue</button>
    <p id="fs-msg" class="errline"></p>
    <button class="btn btn-text" data-action="signout">Sign out</button>`);
  wire();
  on('fs-continue', async () => {
    const msg = document.getElementById('fs-msg');
    const button = document.getElementById('fs-continue');
    if (!document.getElementById('fs-age').checked) { msg.textContent = 'Tick "I am 18 or above" to continue.'; return; }
    if (!share) { msg.textContent = 'The consent text did not load. Reload the page.'; return; }
    if (!document.getElementById('fs-share').checked) { msg.textContent = 'Tick the required line to continue.'; return; }
    button.disabled = true;
    msg.textContent = '';
    try {
      if (!o.age_confirmed) await call('/v1/me/age-confirmation', { method: 'POST', body: {} });
      await call('/v1/me/consents', { method: 'PUT', body: {
        share_profile: true,
        marketing_story: Boolean(document.getElementById('fs-marketing')?.checked),
        text_versions: { share_profile: share.version, marketing_story: marketing?.version ?? share.version },
      } });
      account = { ...(account || {}), ...(await call('/v1/me')) };
      if (needsFirstSteps()) throw new Error('The first steps were not saved. Try again.');
      await then();
    } catch (e) {
      button.disabled = false;
      msg.textContent = e.message;
    }
  });
}

async function signOut() {
  await call('/v1/auth/logout', { method: 'POST', body: {} }).catch(() => {});
  accessToken = null;
  account = null;
  joinState = undefined;
  signIn();
}

async function theme() {
  try {
    const p = await call('/v1/me/preferences');
    document.documentElement.dataset.theme = p.theme_open ? p.theme : 'light';
  } catch { /* Light stays the default. */ }
}

// ── Home (web.student_home) ───────────────────────────────────────────────
async function renderHome() {
  const [me, today, fees, attendance, tests, quiz, notices, videos, coins, jobs, registration, feedback] = await Promise.all([
    safeCall('/v1/me'), safeCall('/v1/me/today'), safeCall('/v1/me/fees'),
    safeCall('/v1/me/attendance'), safeCall('/v1/me/test-scores'),
    safeCall('/v1/quizzes/daily'), safeCall('/v1/me/announcements'), callOrError('/v1/me/videos'),
    safeCall('/v1/me/coins'), safeCall('/v1/me/jobs-access'), safeCall('/v1/me/registrations'),
    safeCall('/v1/me/feedback'),
  ]);
  if (current !== 'home') return; // left for another screen while this one loaded
  if (me) account = { ...(account || {}), ...me };
  await readJoinState({ fresh: false, registration });
  // No admission yet: no fee to show (it read "Fully paid" before), and the class card asks them to join.
  const visitor = isVisitor();
  const hold = !visitor && (today?.fee_hold?.on_hold === true || fees?.fee_hold?.on_hold === true);
  const due = Number(fees?.due_paise || 0);
  // The next instalment, not the whole balance (it showed the balance before 4 Dec 2026).
  const nf = nextFee(fees);
  const holdAmount = nf.overdue ? nf.amount : due;
  // An unread fee (the call failed) is not "Fully paid": the account's own flag says then.
  const fullyPaid = !visitor && !hold && (fees ? due === 0 : Boolean(account?.fee_fully_paid));
  const classes = today?.classes || [];
  const first = classes[0];
  const name = String(account?.name || account?.student_name || '').trim();
  const firstName = name.split(/\s+/)[0] || '';
  const title = firstName ? `Namaste, ${firstName}` : 'Namaste';

  const stat = (label, value, screen, tab, scroll) => `<button type="button" class="stat" data-screen="${screen}"${tab ? ` data-learn-tab="${tab}"` : ''}${scroll ? ` data-scroll="${scroll}"` : ''}><b>${escape(value)}</b><span>${escape(label)}</span></button>`;

  const classPart = visitor
    ? `<div class="w-last"><span class="cap muted">${joinState === 'continue' ? 'Your joining' : 'New here'}</span><br><span class="h3" style="font-size:18px">${escape(JOIN_LABELS[joinState === 'continue' ? 'continue' : 'join'])}</span><br>
        <span class="muted sm">${joinState === 'continue' ? 'Carry on from the step where you stopped.' : 'Pick a course, fill your details, watch the undertaking video, upload your ID, then pay to book your seat and choose your batch.'}</span>
        <div class="hstack" style="margin-top:10px"><button class="btn btn-primary btn-sm" data-screen="join">${escape(JOIN_LABELS[joinState === 'continue' ? 'continue' : 'join'])}</button></div></div>`
    : joinState === 'batch' && !hold
    ? `<div class="w-last"><span class="cap muted">Your seat is booked</span><br><span class="h3" style="font-size:18px">Choose your batch</span><br>
        <span class="muted sm">Pick the batch timing that suits you. A seat is checked when you confirm.</span>
        <div class="hstack" style="margin-top:10px"><button class="btn btn-primary btn-sm" data-screen="join">Choose your batch</button></div></div>`
    : hold
    ? `<div class="w-last" style="background:var(--color-danger-tint);color:var(--color-danger)"><b>Fee hold.</b> ${escape(money(holdAmount))} was due ${escape(dayText(nf.date || fees?.next_due_date) || 'now')}. You cannot attend or join online until it is paid. <button class="btn btn-primary btn-sm" data-screen="fees">Pay ${escape(money(holdAmount))}</button></div>`
    : first
    ? `<div class="w-last">
        <span class="cap muted">Today · ${escape(timeRange(first.start_time, first.end_time))}${first.mode ? ` · ${escape(serverText(first.mode))}` : ''}</span><br>
        <span class="h3" style="font-size:18px">${escape((first.courses || []).join(', ') || first.batch_name || 'Class')}</span><br>
        <span class="muted sm">${escape(first.faculty_name || 'RVM')}</span>
        ${first.can_join !== false && (first.join_link || first.meet_link || first.link) ? `<div class="hstack" style="margin-top:10px"><a class="btn btn-primary btn-sm" href="${escape(first.join_link || first.meet_link || first.link)}" target="_blank" rel="noopener"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 6h12v12H4zM16 10l5-3v10l-5-3"></path></svg><span>Join on Meet</span></a></div>` : ''}
      </div>`
    : '<div class="w-last"><span class="cap muted">Today</span><br><span class="h3" style="font-size:18px">No class today.</span><br><span class="muted sm">Check the timetable for this week.</span></div>';

  const quizCard = quiz?.available && !quiz?.answered && (quiz.questions || []).length
    ? `<h2 class="h3">Quiz of the day</h2><div class="card"><div class="stack">
        <div class="hstack between"><span class="hstack" style="gap:6px"><b>Quiz of the day</b></span><span class="cap">+10 coins</span></div>
        ${quiz.questions.map((q) => `<p class="p">${escape(q.prompt)}</p><div class="grid2">${(q.options || []).map((o, i) => `<label class="opt"><input type="radio" name="q-${escape(q.id)}" value="${escape(o.key)}" data-quiz="${escape(q.id)}" style="display:none" /><span class="k">${String.fromCharCode(65 + i)}</span><span class="grow">${escape(o.text)}</span></label>`).join('')}</div>`).join('')}
        <button class="btn btn-primary btn-md" data-action="quiz">Submit answers</button>
      </div></div>`
    : quiz?.answered ? `<h2 class="h3">Quiz of the day</h2><div class="card"><p class="cap">Done today · ${escape(quiz.score ?? 0)}/${escape(quiz.max_score ?? 0)}</p></div>` : '';

  const videoRows = (videos?.videos || []).slice(0, 3).map((v) => `<button type="button" class="vid" ${v.locked_reason ? 'disabled' : `data-action="video" data-id="${escape(v.id)}"`}>
      <span class="th">${v.locked_reason ? '' : thumbImg(v)}${v.locked_reason ? '<svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 11h12v9H6zM8 11V8a4 4 0 0 1 8 0v3"></path></svg>' : '<svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 4l13 8-13 8z"></path></svg>'}</span>
      <span class="grow"><span class="t">${escape(v.title)}</span><span class="s">${escape(v.locked_reason ? serverText(v.locked_reason) : `${v.views_left ?? 0} view${v.views_left === 1 ? '' : 's'} left`)}</span></span></button>`).join('');

  const noticeRows = (notices?.announcements || []).slice(0, 3).map((n) => `<details><summary class="row"><span class="ic"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 10v4h3l8 4V6l-8 4zM18 9a4 4 0 0 1 0 6"></path></svg></span><span class="grow"><span class="t">${escape(n.title || '')}</span><span class="s">${escape(n.message || '')}</span></span><span class="end"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"></path></svg></span></summary><p class="p sm" style="padding:0 16px 12px">${escape(n.message || '')}</p></details>`).join('');

  view(shell(title,
    `<button type="button" class="chip" data-screen="rewards" data-scroll="coins"><svg aria-hidden="true" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v10M9.5 9.5c0-1 1-1.8 2.5-1.8s2.5.8 2.5 1.8-1 1.6-2.5 1.9-2.5.9-2.5 1.9 1 1.9 2.5 1.9 2.5-.8 2.5-1.9"></path></svg><span class="mono">${escape(coins?.balance ?? 0)} coins</span></button>${fullyPaid ? '<span class="pill good">Fully paid</span>' : ''}`,
    `    <section class="w-hero" data-region="summary">
      <div class="stats">
        ${stat('Attendance', `${attendance?.course_to_date?.percent ?? attendance?.overall?.percent ?? '—'}%`, 'timetable', null, 'attendance')}
        ${stat('Test score', `${tests?.overall_pct ?? '—'}`, 'learn', 'tests')}
        ${stat('Day streak', `${coins?.streak?.days ?? '—'}`, 'rewards', null, 'coins')}
      </div>
      ${classPart}
    </section>
    <div class="w-split">
      <div class="w-wide">
        ${quizCard}
        <div class="hstack between"><h2 class="h3">Your videos</h2>${(videos?.videos || []).length > 3 ? '<button class="btn btn-text btn-sm" data-screen="learn" data-learn-tab="videos">See all</button>' : ''}</div>
        <div class="card tight">${videoRows || `<p class="p sm muted">${escape(videosEmpty(videos))}</p>`}</div>
      </div>
      <aside class="w-panel">
        ${!visitor && !hold && !fullyPaid && fees ? `<div class="card"><div class="stack">
          <span class="pill warm" style="align-self:flex-start">Next fee</span>
          <span class="big">${escape(money(nf.amount))}</span>
          <span class="cap">${nf.overdue ? 'Overdue since' : 'Due'} ${escape(dayText(nf.date) || 'now')}${nf.amount < due ? ` · ${escape(money(due))} left in all` : ''}</span>
          <button class="btn btn-primary btn-md btn-block" data-screen="fees">Pay now</button>
        </div></div>` : ''}
        ${feedbackNudge(feedback)}
        <button class="jobsbtn" data-action="jobs"><span class="ic"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 8h16v11H4zM9 8V5h6v3"></path></svg></span><span class="grow"><b>Bada Bhai se miliye</b><small>${jobs?.allowed ? 'Jobs are open for you. Free for life.' : 'Opens when your full fee is paid'}</small></span><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"></path></svg></button>
        <h2 class="h3">Notices</h2>
        <div class="card tight">${noticeRows || '<p class="p sm muted" style="padding:8px">No notices.</p>'}</div>
      </aside>
    </div>`));
  wire();
}
async function submitQuiz(after = renderHome) {
  const answers = {};
  document.querySelectorAll('input[data-quiz]:checked').forEach((input) => { answers[input.dataset.quiz] = input.value; });
  if (!Object.keys(answers).length) { toast('Answer at least one question.', 'info'); return; }
  const result = await call('/v1/quizzes/daily/submit', { method: 'POST', body: { answers } });
  toast(`Quiz done: ${result?.score ?? 0}/${result?.max_score ?? 0}`);
  after();
}

// ── Timetable and attendance (web.student_timetable) ──────────────────────
function shortDay(iso) {
  const d = new Date(`${String(iso || '').slice(0, 10)}T00:00:00`);
  if (Number.isNaN(d.getTime())) return escape(iso || '');
  return d.toLocaleDateString('en-IN', { weekday: 'short', day: 'numeric' });
}

async function renderTimetable(offset = 0) {
  timetableWeekOffset = offset;
  const startDate = new Date();
  startDate.setHours(0, 0, 0, 0);
  startDate.setDate(startDate.getDate() - ((startDate.getDay() + 6) % 7) + offset * 7);
  const endDate = new Date(startDate);
  endDate.setDate(endDate.getDate() + 6);
  const from = isoDay(startDate);
  const to = isoDay(endDate);
  const [classes, online, practice] = await Promise.all([
    safeCall(`/v1/me/timetable?from=${from}&to=${to}`), safeCall('/v1/me/online-classes'),
    safeCall('/v1/me/practice-slots'),
  ]);
  if (current !== 'timetable') return; // left for another screen while this one loaded
  const byKey = {};
  for (const c of (classes?.classes || [])) byKey[`${c.date}|${c.batch_id}`] = { ...c };
  for (const c of (online?.classes || [])) {
    if (c.date < from || c.date > to) continue;
    const id = `${c.date}|${c.batch_id}`;
    byKey[id] = { ...(byKey[id] || {}), ...c, link: c.link || c.join_link, can_join: c.can_join };
  }
  const rows = Object.values(byKey).sort((a, b) => `${a.date} ${a.start_time || a.start}`.localeCompare(`${b.date} ${b.start_time || b.start}`));
  const today = isoDay(new Date());
  const live = rows.find((c) => c.date === today && c.can_join && (c.link || c.join_link));
  const next = live || rows.find((c) => c.date >= today) || rows[0];
  const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const week = dayNames.map((label, i) => {
    const d = new Date(startDate);
    d.setDate(d.getDate() + i);
    const iso = isoDay(d);
    const list = rows.filter((c) => c.date === iso);
    const items = list.map((c) => `<div class="stack" style="gap:2px;padding:6px 0;border-bottom:1px solid var(--color-border)">
        <span class="mono">${escape(c.start_time || c.start || '')}</span>
        <b class="sm">${escape((c.courses || []).join(', ') || c.batch_name || 'Class')}</b>
        <span class="cap">${escape([c.faculty_name, c.mode ? serverText(c.mode) : ''].filter(Boolean).join(' · ') || 'RVM')}</span>
        ${c.can_join && (c.link || c.join_link) ? `<button class="btn btn-primary btn-sm" data-action="join-meet" data-url="${escape(c.link || c.join_link)}">Join on Meet</button>` : (c.reason ? `<span class="pill">${escape(serverText(c.reason))}</span>` : '')}
      </div>`).join('');
    return `<section class="w-col"><div class="w-colhead"><h2 class="h3">${label} ${d.getDate()}</h2><span class="mono muted">${iso === today ? 'today' : ''}</span></div><div class="card tight">${items || '<span class="cap muted">No class.</span>'}</div></section>`;
  }).join('');
  const practiceRows = (practice?.slots || []).map((p) => `<div class="row"><span class="grow"><span class="t">${escape(dayText(p.date))} · ${escape(timeRange(p.start_time, p.end_time))}</span><span class="s">${escape(p.lab_note || '')} · ${escape(p.branch?.name || '')}</span></span></div>`).join('');

  view(shell('This week',
    `<button class="btn btn-outline btn-sm" id="tt-prev"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 12H5M11 6l-6 6 6 6"></path></svg><span>Previous</span></button>
     <button class="btn btn-outline btn-sm" id="tt-next"><span>Next</span><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12h15M13 6l6 6-6 6"></path></svg></button>`,
    `<section class="w-hero" data-region="summary"><div class="w-last" style="flex:1 1 100%">
      ${next ? `<span class="pill inv">${next.date === today ? 'Today' : escape(dayText(next.date))} · ${escape(timeRange(next.start_time || next.start, next.end_time || next.end))}</span><br><span class="h3" style="font-size:18px">${escape((next.courses || []).join(', ') || next.batch_name || 'Class')}</span><br><span class="muted sm">${escape(next.faculty_name || 'RVM')}${next.mode ? ` · ${escape(serverText(next.mode))}` : ''}</span>` : '<span class="h3" style="font-size:18px">No class this week.</span><br><span class="muted sm">Check the next week.</span>'}
      <div class="hstack" style="margin-top:10px">
        ${next && next.can_join && (next.link || next.join_link) ? `<button class="btn btn-primary btn-sm" data-action="join-meet" data-url="${escape(next.link || next.join_link)}"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 6h12v12H4zM16 10l5-3v10l-5-3"></path></svg><span>Join on Meet</span></button>` : ''}
        <button class="btn btn-outline btn-sm" data-screen="timetable" data-scroll="practice"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2"></path></svg><span>Practice timings</span></button>
      </div>
    </div></section>
    <div class="w-cols">${week}</div>
    <h2 class="h3" id="practice">Practice timings</h2>
    <div class="card tight">${practiceRows || '<p class="p sm muted">No practice slots this week.</p>'}</div>
    <div class="hstack between wrap" style="gap:8px;margin-top:8px"><h2 class="h3" id="attendance" style="margin:0">Attendance</h2><span class="cap muted">Day by day, batch by batch</span></div>
    <div id="att-panel" class="att">${SKELETON_ATT}</div>`));
  wire();
  on('tt-prev', () => renderTimetable(timetableWeekOffset - 1));
  on('tt-next', () => renderTimetable(timetableWeekOffset + 1));
  wireAttendance();
  loadAttendance();
  if (scrollTarget === 'attendance') {
    document.getElementById('attendance')?.scrollIntoView?.({ block: 'start' });
    scrollTarget = null;
  }
  if (scrollTarget === 'practice') {
    document.getElementById('practice')?.scrollIntoView?.({ block: 'start' });
    scrollTarget = null;
  }
}
// ── Attendance, day by day (KP, 4 Dec 2026; contract 0.47.0) ──────────────
// A month at a time (the API takes at most 62 days a request): each batch with its name, faculty, courses, timing
// and branch, the course so far, a calendar coloured by each day's state, and the sessions. The chips and the
// calendar's days redraw the panel at once; only a month change asks the server. Before migration 196 the batch
// facts are absent and the cards show the figures alone.
const SKELETON_ATT = '<div class="card"><div class="sk sk-line"></div><div class="sk sk-card"></div></div>';
const ATT_DAY = { mon: 'Mon', tue: 'Tue', wed: 'Wed', thu: 'Thu', fri: 'Fri', sat: 'Sat', sun: 'Sun' };
const ATT_STATE = { present: 'Present', absent: 'Absent', not_marked: 'Not marked yet', not_counted: 'Not counted' };
const ATT_FIX = { open: 'Fix asked', approved: 'Fixed', rejected: 'Fix not approved' };
const ARROW_L = '<svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M15 5l-7 7 7 7"></path></svg>';
const ARROW_R = '<svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"></path></svg>';
const att = { month: 0, batch: 'all', state: 'all', day: null, data: null, fixes: [], fixing: null };

function attMonth(offset) {
  const now = new Date();
  const first = new Date(now.getFullYear(), now.getMonth() + offset, 1);
  const last = new Date(now.getFullYear(), now.getMonth() + offset + 1, 0);
  const today = isoDay(now);
  const end = isoDay(last);
  return {
    first, last, today, end, from: isoDay(first), to: end < today ? end : today,
    label: first.toLocaleDateString('en-IN', { month: 'long', year: 'numeric' }),
  };
}
function attDays(days) {
  const list = (days || []).map((d) => ATT_DAY[d]).filter(Boolean);
  const joined = list.join();
  if (list.length === 7) return 'Every day';
  if (joined === 'Mon,Tue,Wed,Thu,Fri,Sat') return 'Mon–Sat';
  if (joined === 'Mon,Tue,Wed,Thu,Fri') return 'Mon–Fri';
  return list.join(', ');
}
function attFigures(list) {
  const present = list.filter((s) => s.state === 'present').length;
  const absent = list.filter((s) => s.state === 'absent').length;
  const open = list.filter((s) => s.state === 'not_marked').length;
  const marked = present + absent;
  return { present, absent, open, marked, percent: marked ? Math.round((present / marked) * 1000) / 10 : null };
}
const attPct = (p) => (p === null || p === undefined ? '—' : `${p}%`);
/** One state for a calendar day: an absence shows first, then a session not marked yet, then present. */
function attDayState(list) {
  for (const s of ['absent', 'not_marked', 'present', 'not_counted']) if (list.some((x) => x.state === s)) return s;
  return 'none';
}

async function loadAttendance() {
  const panel = document.getElementById('att-panel');
  if (!panel) return;
  const m = attMonth(att.month);
  panel.classList.add('is-loading');
  progress.start();
  try {
    const [data, fixes] = await Promise.all([
      callOrError(`/v1/me/attendance?from=${m.from}&to=${m.to}`), safeCall('/v1/me/attendance-corrections'),
    ]);
    if (current !== 'timetable' || !panel.isConnected) return; // left for another screen while it loaded
    att.data = data;
    att.fixes = fixes?.requests || [];
    if (att.day && (att.day < m.from || att.day > m.end)) att.day = null;
    drawAttendance();
  } finally {
    progress.done();
    panel.classList.remove('is-loading');
  }
}

function drawAttendance() {
  const panel = document.getElementById('att-panel');
  if (!panel) return;
  const m = attMonth(att.month);
  const data = att.data;
  const head = `<div class="hstack between wrap att-head">
      <div class="hstack keep" style="gap:6px">
        <button class="btn btn-outline btn-sm att-arrow" data-att="prev" aria-label="Previous month">${ARROW_L}</button>
        <b class="att-month" aria-live="polite">${escape(m.label)}</b>
        <button class="btn btn-outline btn-sm att-arrow" data-att="next" aria-label="Next month" ${att.month >= 0 ? 'disabled' : ''}>${ARROW_R}</button>
      </div>
      ${att.month < 0 ? '<button class="btn btn-text btn-sm" data-att="this">Back to this month</button>' : ''}
    </div>`;
  if (!data || data.error) {
    panel.innerHTML = `${head}<div class="card"><p class="p sm muted">${data?.error === 'MODULE_OFF' ? 'Attendance is not open yet.' : 'Attendance could not load.'}</p><button class="btn btn-outline btn-sm" data-att="retry">Try again</button></div>`;
    return;
  }
  const batches = data.batches || [];
  const nameOf = (b) => b.batch_name || (b.courses || []).join(', ') || 'Your batch';
  const names = new Map(batches.map((b) => [b.batch_id, nameOf(b)]));
  if (att.batch !== 'all' && !names.has(att.batch)) att.batch = 'all';
  const inBatch = (data.sessions || []).filter((s) => att.batch === 'all' || s.batch_id === att.batch);
  const month = attFigures(inBatch);
  const course = data.course_to_date;
  const shown = inBatch.filter((s) => att.state === 'all' || s.state === att.state)
    .sort((a, b) => b.date.localeCompare(a.date) || String(names.get(a.batch_id)).localeCompare(String(names.get(b.batch_id))));
  const fixOf = (s) => att.fixes.find((f) => f.batch_id === s.batch_id && f.date === s.date);
  const weekAgo = isoDay(new Date(Date.now() - 7 * 86400000));
  const canFix = (s) => !fixOf(s) && s.date >= weekAgo && s.date <= m.today && s.state !== 'present';
  const statePill = (s) => `<span class="pill ${s === 'present' ? 'ok' : s === 'absent' ? 'badp' : s === 'not_marked' ? 'warm' : ''}">${escape(ATT_STATE[s] || serverText(s))}</span>`;
  const fixCell = (s) => {
    const f = fixOf(s);
    if (f) return `<span class="pill acc" title="${escape(f.note || '')}">${escape(ATT_FIX[f.status] || serverText(f.status))}</span>`;
    return canFix(s) ? `<button class="btn btn-text btn-sm" data-att="fix" data-batch="${escape(s.batch_id)}" data-day="${escape(s.date)}">Ask to fix</button>` : '';
  };

  // The batches: what each one is, and how the student is doing in it.
  const cards = batches.map((b) => {
    const pct = b.to_date?.percent ?? b.percent;
    const facts = [
      (b.courses || []).length ? `<span class="s">${escape(b.courses.join(', '))}</span>` : '',
      b.faculty_name ? `<span class="s">Faculty · <b>${escape(b.faculty_name)}</b></span>` : '',
      b.start_time || (b.days || []).length ? `<span class="s">${escape([timeRange(b.start_time, b.end_time), attDays(b.days)].filter(Boolean).join(' · '))}</span>` : '',
      b.branch_name || b.room || b.mode ? `<span class="s">${escape([b.branch_name, b.room, b.mode && b.mode !== 'offline' ? serverText(b.mode) : ''].filter(Boolean).join(' · '))}</span>` : '',
      b.start_date ? `<span class="s">${b.end_date ? `${escape(dayText(b.start_date))} to ${escape(dayText(b.end_date))}` : `Started ${escape(dayText(b.start_date))}`}</span>` : '',
    ].join('');
    return `<button type="button" class="card att-batch ${att.batch === b.batch_id ? 'is-on' : ''}" data-att="batch" data-id="${escape(b.batch_id)}" aria-pressed="${att.batch === b.batch_id}">
      <span class="hstack between" style="gap:8px"><b class="t">${escape(nameOf(b))}</b><span class="pill ${pct === null || pct === undefined ? '' : pct >= 75 ? 'ok' : 'warm'}">${escape(attPct(pct))}</span></span>
      ${facts}
      <span class="cap muted">${b.to_date ? `${escape(b.to_date.present)} of ${escape(b.to_date.marked)} since the start` : `${escape(b.present)} of ${escape(b.marked)} this month`}</span>
    </button>`;
  }).join('');

  // The calendar, Monday first.
  const lead = (m.first.getDay() + 6) % 7;
  const cells = [];
  for (let i = 0; i < lead; i += 1) cells.push('<span class="att-d blank" aria-hidden="true"></span>');
  for (let d = 1; d <= m.last.getDate(); d += 1) {
    const iso = isoDay(new Date(m.first.getFullYear(), m.first.getMonth(), d));
    const list = inBatch.filter((s) => s.date === iso);
    const st = attDayState(list);
    const future = iso > m.today;
    const label = `${dayText(iso)}: ${list.length ? (ATT_STATE[st] || st) : future ? 'later' : 'no class'}`;
    cells.push(`<button type="button" class="att-d st-${st}${iso === m.today ? ' is-today' : ''}${iso === att.day ? ' is-on' : ''}" data-att="day" data-day="${iso}" aria-label="${escape(label)}" aria-pressed="${iso === att.day}"${future ? ' disabled' : ''}><span>${d}</span>${list.length > 1 ? `<i>${list.length}</i>` : ''}</button>`);
  }
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((w) => `<span class="wd">${w}</span>`).join('');

  // The chosen day, with Ask to fix in place.
  let dayCard = '';
  if (att.day) {
    const list = inBatch.filter((s) => s.date === att.day);
    const rows = list.map((s) => {
      const key = `${s.batch_id}|${s.date}`;
      const b = batches.find((x) => x.batch_id === s.batch_id);
      const form = att.fixing === key ? `<div class="stack att-fix" style="gap:8px;width:100%">
          <label class="field"><span class="cap">What should the centre fix? (3 to 500 characters)</span><textarea id="att-reason" class="input area" rows="2" maxlength="500" placeholder="e.g. I was in class; my name was missed."></textarea></label>
          <div class="hstack wrap keep" style="gap:8px"><button class="btn btn-primary btn-sm" data-att="fix-send" data-batch="${escape(s.batch_id)}" data-day="${escape(s.date)}">Send to the centre</button><button class="btn btn-outline btn-sm" data-att="fix-cancel">Cancel</button></div>
          <p class="errline" id="att-fix-err"></p>
        </div>` : '';
      return `<div class="att-row"><span class="grow"><span class="t">${escape(names.get(s.batch_id) || 'Class')}</span><span class="s">${escape([b ? timeRange(b.start_time, b.end_time) : '', b?.faculty_name].filter(Boolean).join(' · '))}</span></span>${statePill(s.state)}${att.fixing === key ? '' : fixCell(s)}${form}</div>`;
    }).join('');
    dayCard = `<div class="card att-daycard" id="att-day">
      <div class="hstack between" style="width:100%"><b>${escape(dayText(att.day))}</b><button class="btn btn-text btn-sm" data-att="day-close">Close</button></div>
      ${rows || '<p class="p sm muted">No class on this day.</p>'}
      ${list.some((s) => s.date < weekAgo && !fixOf(s) && s.state !== 'present') ? '<p class="cap muted">A fix can be asked for within 7 days of the class.</p>' : ''}
    </div>`;
  }

  const count = (s) => inBatch.filter((x) => x.state === s).length;
  const stateChip = (id, label, n) => `<button type="button" class="chip ${att.state === id ? 'is-on' : ''}" data-att="state" data-id="${id}" aria-pressed="${att.state === id}">${escape(label)}${n === undefined ? '' : ` <b>${escape(n)}</b>`}</button>`;
  const batchChip = (id, label) => `<button type="button" class="chip ${att.batch === id ? 'is-on' : ''}" data-att="batch" data-id="${escape(id)}" aria-pressed="${att.batch === id}">${escape(label)}</button>`;
  const tableRows = shown.map((s) => `<tr><td>${escape(dayText(s.date))}</td><td><span class="t">${escape(names.get(s.batch_id) || 'Class')}</span></td><td>${statePill(s.state)}</td><td>${fixCell(s)}</td></tr>`).join('');

  panel.innerHTML = `${head}
    <div class="card"><div class="mini att-mini">
      <div><b>${escape(attPct(course?.percent))}</b><span>Course so far${course ? ` · ${escape(course.present)} of ${escape(course.marked)}` : ''}</span></div>
      <div><b>${escape(attPct(month.percent))}</b><span>${escape(m.label.split(' ')[0])}</span></div>
      <div><b>${escape(month.present)}</b><span>Present</span></div>
      <div><b class="${month.absent ? 'bad' : ''}">${escape(month.absent)}</b><span>Absent</span></div>
      <div><b>${escape(month.open)}</b><span>Not marked yet</span></div>
    </div></div>
    ${cards ? `<div class="att-batches">${cards}</div>` : '<div class="card"><p class="p sm muted">No batch in this month.</p></div>'}
    ${batches.length > 1 ? `<div class="chips" role="group" aria-label="Batch">${batchChip('all', 'All batches')}${batches.map((b) => batchChip(b.batch_id, nameOf(b))).join('')}</div>` : ''}
    <div class="att-split">
      <div class="card att-cal">
        <div class="att-grid">${weekdays}${cells.join('')}</div>
        <div class="att-legend"><span><i class="st-present"></i>Present</span><span><i class="st-absent"></i>Absent</span><span><i class="st-not_marked"></i>Not marked yet</span><span><i class="st-not_counted"></i>Not counted</span></div>
      </div>
      <div class="stack" style="gap:12px">
        ${dayCard || '<div class="card note"><p class="p sm">Tap a day to see its classes. A class marked wrong in the last 7 days can be sent to the centre to fix.</p></div>'}
        <div class="chips" role="group" aria-label="Show">${stateChip('all', 'All')}${stateChip('present', 'Present', count('present'))}${stateChip('absent', 'Absent', count('absent'))}${stateChip('not_marked', 'Not marked', count('not_marked'))}</div>
        <div class="w-scroll"><table class="w-table"><thead><tr><th>Date</th><th>Batch</th><th>State</th><th></th></tr></thead><tbody>${tableRows || '<tr><td colspan="4"><span class="cap muted">Nothing to show.</span></td></tr>'}</tbody></table></div>
      </div>
    </div>`;
  if (att.fixing) document.getElementById('att-reason')?.focus();
}

/** One listener for the whole panel: it is drawn again on every choice, so its buttons are found by data-att. */
function wireAttendance() {
  const panel = document.getElementById('att-panel');
  if (!panel || panel.dataset.wired) return;
  panel.dataset.wired = '1';
  panel.addEventListener('click', (event) => {
    const el = event.target.closest('[data-att]');
    if (!el || el.disabled || !panel.contains(el)) return;
    event.preventDefault();
    const what = el.dataset.att;
    const moveMonth = (to) => {
      att.month = to;
      att.day = null;
      att.fixing = null;
      const label = panel.querySelector('.att-month');
      if (label) label.textContent = attMonth(att.month).label; // the new month's name shows at once
      loadAttendance();
    };
    if (what === 'prev') return moveMonth(att.month - 1);
    if (what === 'next') return moveMonth(Math.min(0, att.month + 1));
    if (what === 'this') return moveMonth(0);
    if (what === 'retry') return loadAttendance();
    if (what === 'batch') { att.batch = att.batch === el.dataset.id && el.classList.contains('att-batch') ? 'all' : el.dataset.id; return drawAttendance(); }
    if (what === 'state') { att.state = el.dataset.id; return drawAttendance(); }
    if (what === 'day') { att.day = att.day === el.dataset.day ? null : el.dataset.day; att.fixing = null; drawAttendance(); return document.getElementById('att-day')?.scrollIntoView?.({ block: 'nearest', behavior: 'smooth' }); }
    if (what === 'day-close') { att.day = null; att.fixing = null; return drawAttendance(); }
    if (what === 'fix') { att.day = el.dataset.day; att.fixing = `${el.dataset.batch}|${el.dataset.day}`; drawAttendance(); return document.getElementById('att-day')?.scrollIntoView?.({ block: 'nearest', behavior: 'smooth' }); }
    if (what === 'fix-cancel') { att.fixing = null; return drawAttendance(); }
    if (what === 'fix-send') {
      const reason = (document.getElementById('att-reason')?.value || '').trim();
      const err = document.getElementById('att-fix-err');
      if (reason.length < 3) { if (err) err.textContent = 'Say in a few words what should be fixed.'; return undefined; }
      return pressed(el, (async () => {
        try {
          await call('/v1/me/attendance-corrections', { method: 'POST', body: { batch_id: el.dataset.batch, date: el.dataset.day, reason } });
        } catch (e) {
          if (err) err.textContent = e.message;
          return;
        }
        att.fixing = null;
        toast('Sent. The centre will look at it.');
        const fixes = await safeCall('/v1/me/attendance-corrections');
        att.fixes = fixes?.requests || att.fixes;
        drawAttendance();
      })());
    }
    return undefined;
  });
}

// ── Learn (web.student_learning) ──────────────────────────────────────────
async function renderLearn() {
  const [videos, tests, packs, fees, started] = await Promise.all([
    callOrError('/v1/me/videos'), safeCall('/v1/me/test-scores'),
    safeCall('/v1/interview-packs'), safeCall('/v1/me/fees'), safeCall('/v1/me/videos/continue'),
  ]);
  if (current !== 'learn') return; // left for another screen while this one loaded
  const library = videos?.videos || [];
  const locked = library.some((v) => v.locked_reason === 'FEE_PENDING');
  // Finding a video (student_app #121): every video grouped by course, then module, with its picture, how far I
  // got and its state in plain words. Every row opens the video's page, a locked one too: the page says why and
  // offers what can be done (pay, or ask for one more view, also offered here on the row).
  const groups = videoGroups(library);
  const manyCourses = groups.length > 1;
  const videoRows = groups.map((g, gi) => g.modules.map((m, mi) => {
    const key = `${gi}-${mi}`;
    const label = [manyCourses ? g.course : '', m.module].filter(Boolean).join(' · ');
    return `<tr class="vgrp" data-grp="${key}"><th colspan="4">${escape(label)} <span class="muted">· ${m.videos.length} video${m.videos.length === 1 ? '' : 's'}</span></th></tr>${m.videos.map((v) => {
      const state = videoState(v);
      const at = Number(v.last_position_s || 0);
      const p = videoProgress(v);
      const sub = at > 0 && p !== null && p < 0.95 ? `Stopped at ${videoClock(at)}` : (v.description || '');
      const ask = videoNeedsView(v) ? `<button type="button" class="btn btn-text btn-sm" data-action="extra-view" data-id="${escape(v.id)}">Ask for one more view</button>` : '';
      return `<tr data-vq="${escape(videoHaystack(v))}" data-g="${key}"><td><button type="button" class="vcell" data-action="video" data-id="${escape(v.id)}"><span class="th">${videoThumb(v)}</span><span class="grow"><span class="t">${escape(v.title)}</span>${sub ? `<span class="s">${escape(sub)}</span>` : ''}</span></button></td><td class="vlen">${escape(videoLength(v.duration_s))}</td><td><span class="pill ${state.tone}">${escape(state.label)}</span>${ask}</td><td class="vlen">${escape(v.access_ends_on ? feedbackDate(v.access_ends_on) : '—')}</td></tr>`;
    }).join('')}`;
  }).join('')).join('');
  const resume = (started?.videos || []).slice(0, 3);
  const continueCard = resume.length ? `<section id="vcont" class="stack" style="gap:8px"><h2 class="h3">Continue watching</h2><div class="card tight">${resume.map((v) => videoRow(v, `Stopped at ${videoClock(v.last_position_s)} of ${videoLength(v.duration_s)}`)).join('')}</div></section>` : '';
  const search = library.length ? `<label class="field"><span>Search videos</span><input id="vid-q" class="input" type="search" autocomplete="off" spellcheck="false" placeholder="Title, course, module or topic" /></label>` : '';
  const testRows = (tests?.tests || []).map((t) => `<tr><td><span class="t">${escape(t.module_name || 'Test')}</span><span class="s">${escape(dayText(t.test_date))}</span></td><td>${t.absent ? 'Absent' : `${escape(t.marks ?? '—')}/${escape(t.max_marks ?? '—')}`}</td><td><span class="pill">${escape(serverText(t.status || 'done'))}</span></td></tr>`).join('');
  const packRows = (packs?.roles || []).flatMap((r) => (r.packs || []).map((p) => `<button class="row" data-action="pack" data-id="${escape(p.id)}"><span class="ic"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 3h9l4 4v14H6zM14 3v5h5"></path></svg></span><span class="grow"><span class="t">${escape(p.title)}</span><span class="s">${escape(r.name)}</span></span><span class="end"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"></path></svg></span></button>`)).join('');
  const packTable = (packs?.roles || []).flatMap((r) => (r.packs || []).map((p) => `<tr><td><button type="button" style="background:none;border:0;padding:0;text-align:left" data-action="pack" data-id="${escape(p.id)}"><span class="t">${escape(p.title)}</span><span class="s">${escape(r.name)}</span></button></td><td><span class="pill">PDF</span></td></tr>`)).join('');
  const active = ['videos', 'tests', 'interview'].includes(learnTab) ? learnTab : 'videos';
  const tab = (id, label) => `<button type="button" class="tab ${active === id ? 'is-on' : ''}" data-tab="${id}">${label}</button>`;
  const pane = (id, content) => `<div data-pane="${id}" ${active === id ? '' : 'hidden'}>${content}</div>`;
  const count = (tests?.tests || []).length;

  view(shell('Learn', '',
    `<div class="w-split">
      <div class="w-wide">
        <div class="tabs">${tab('videos', 'Videos')}${tab('tests', 'Tests')}${tab('interview', 'Interview prep')}</div>
        ${pane('videos', `<div class="stack" style="gap:16px">${locked ? `<div class="card note"><div class="hstack between wrap" style="gap:12px"><span><b>Videos open at full fee.</b> ${escape(money(fees?.due_paise))} left.</span><button class="btn btn-primary btn-sm" data-screen="fees">Pay ${escape(money(fees?.due_paise))}</button></div></div>` : ''}${search}${continueCard}
          ${library.length ? '<h2 class="h3" id="vid-head">All videos</h2>' : ''}
          <div class="w-scroll"><table class="w-table" id="vid-table"><thead><tr><th>Video</th><th>Length</th><th>Views</th><th>Open till</th></tr></thead><tbody>${videoRows || `<tr><td colspan="4"><span class="cap muted">${escape(videosEmpty(videos))}</span></td></tr>`}<tr id="vid-none" hidden><td colspan="4"><span class="cap muted"></span></td></tr></tbody></table></div>
          <div class="card note"><p class="p sm"><b>How views work.</b> A view counts after the first 5%; carry on within 60 minutes after a break without using another. Need a video again? Ask your centre for one more view. On the web the same watermark and one active session apply.</p></div></div>`)}
        ${pane('tests', `<h2 class="h3">Test marks</h2><div class="card"><div class="mini"><div><b>${escape(tests?.overall_pct ?? '—')}</b><span>Course score</span></div><div><b>${escape(count)} of ${escape(tests?.tests_planned ?? count)}</b><span>Tests</span></div></div></div>
          <div class="w-scroll"><table class="w-table"><thead><tr><th>Test</th><th>Marks</th><th>Status</th></tr></thead><tbody>${testRows || '<tr><td colspan="3"><span class="cap muted">No tests yet.</span></td></tr>'}</tbody></table></div>`)}
        ${pane('interview', `<div class="w-scroll"><table class="w-table"><thead><tr><th>Interview pack</th><th></th></tr></thead><tbody>${packTable || '<tr><td colspan="2"><span class="cap muted">Interview prep opens once you are a registered student.</span></td></tr>'}</tbody></table></div>`)}
      </div>
      <aside class="w-panel">
        <h2 class="h3">Tests</h2>
        <div class="card"><div class="mini"><div><b>${escape(tests?.overall_pct ?? '—')}</b><span>Course score</span></div><div><b>${escape(count)} of ${escape(tests?.tests_planned ?? count)}</b><span>Tests</span></div></div></div>
        <h2 class="h3">Interview prep</h2>
        <div class="card tight">${packRows || '<p class="p sm muted" style="padding:8px">Opens once you are a registered student.</p>'}</div>
        <h2 class="h3">Quiz of the day</h2>
        <div class="card tight"><button class="row" data-screen="home"><span class="ic"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21c-4 0-7-2.7-7-6.5 0-3 2-5 3.5-6.5.3 2 1.3 3 2.5 3.5C11 8 12 5 14.5 3c.3 3 4.5 5.5 4.5 11 0 4-3 7-7 7z"></path></svg></span><span class="grow"><span class="t">Quiz of the day</span><span class="s">Open today's quiz</span></span><span class="end"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"></path></svg></span></button></div>
      </aside>
    </div>`));
  wire();
  const query = document.getElementById('vid-q');
  if (query) query.oninput = () => filterVideos(query.value);
  document.querySelectorAll('[data-tab]').forEach((el) => {
    el.onclick = () => {
      learnTab = el.dataset.tab;
      document.querySelectorAll('[data-tab]').forEach((t) => t.classList.toggle('is-on', t === el));
      document.querySelectorAll('[data-pane]').forEach((p) => { p.hidden = p.dataset.pane !== el.dataset.tab; });
    };
  });
}
async function openInterviewPack(id) {
  const file = await call(`/v1/interview-packs/${id}/file`);
  if (file?.url) window.open(file.url, '_blank', 'noopener');
}

// ── Fees (web.student_fees) ───────────────────────────────────────────────
async function renderFees() {
  const [fees, receipts, terms] = await Promise.all([
    safeCall('/v1/me/fees'), safeCall('/v1/me/receipts'), safeCall('/v1/me/payment-terms'),
  ]);
  if (current !== 'fees') return; // left for another screen while this one loaded
  const hold = fees?.fee_hold?.on_hold === true;
  const plan = fees?.plan || [];
  const nf = nextFee(fees);
  const nextAmount = nf.amount;
  const due = Number(fees?.due_paise || 0);
  feesTerms = terms;
  feesNow = fees;
  // Every unpaid row can be paid now, before its date (KP, 4 Dec 2026): the order pays everything due up to it.
  const payRow = (p) => {
    const amount = dueUpTo(fees, p.due_date);
    return amount > 0 ? `<button class="btn btn-outline btn-sm" data-action="pay" data-due="${escape(p.due_date)}" data-amount="${escape(amount)}">Pay ${escape(money(amount))}</button>` : '<span class="cap">Not paid</span>';
  };
  const planRows = plan.map((p) => `<tr><td>${escape(dayText(p.due_date))}</td><td>Instalment${p.status !== 'paid' && Number(p.balance_due_paise) < Number(p.amount_paise) ? `<span class="s">${escape(money(p.balance_due_paise))} left</span>` : ''}</td><td><span class="mono">${escape(money(p.amount_paise))}</span></td><td><span class="pill ${p.status === 'paid' ? 'good' : p.status === 'overdue' ? 'warm' : ''}">${escape(serverText(p.status))}</span></td><td>${p.status === 'paid' ? '<span class="cap">Paid</span>' : payRow(p)}</td></tr>`).join('');
  const receiptRows = (receipts?.receipts || []).map((r) => `<tr><td>${escape(dayText(r.payment_date))}</td><td>Receipt</td><td><span class="mono">${escape(money(r.amount_paise))}</span></td><td><span class="pill good">Paid</span></td><td><button class="btn btn-text" data-action="receipt" data-id="${escape(r.id)}"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 4v11M7 11l5 5 5-5M5 20h14"></path></svg><span>${escape(r.receipt_number)}</span></button></td></tr>`).join('');
  const rows = `${planRows}${receiptRows}`;

  view(shell('Fees', '',
    `<section class="w-hero" data-region="summary"><div class="stats">
      <div class="stat"><b>${escape(money(fees?.paid_paise))}</b><span>Paid</span></div>
      <div class="stat"><b>${escape(money(fees?.due_paise))}</b><span>Left</span></div>
      <div class="stat"><b class="${hold || nf.overdue ? 'bad' : ''}">${escape(money(nextAmount))}</b><span>Next · ${nf.overdue ? 'overdue' : escape(dayText(nf.date) || '—')}</span></div>
    </div><div class="w-last">${hold ? `<b>Fee hold.</b> Pay ${escape(money(nextAmount))} to attend class again. The hold lifts by itself after payment.` : due > 0 ? 'Pay any time before the date, or pay more to finish early. Reminders come 3 days before and on the due date.' : 'Your fee is fully paid.'}
      ${due > 0 ? `<div class="hstack wrap keep" style="margin-top:10px;gap:8px">
      <button class="btn btn-primary btn-sm" data-action="pay"${nf.dueDate ? ` data-due="${escape(nf.dueDate)}" data-amount="${escape(nextAmount)}"` : ''}><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 4h11M7 9h11M7 4c6 0 8 1.5 8 5s-3 5-8 5l8 7"></path></svg><span>Pay ${escape(money(nextAmount))}</span></button>
      ${nextAmount < due ? `<button class="btn btn-outline btn-sm" data-action="pay" data-full="1">Pay all ${escape(money(due))}</button>` : ''}
      <button class="btn btn-outline btn-sm" id="fees-another">Another amount</button>
    </div>` : ''}</div></section>
    <div class="card" id="pay-panel" hidden></div>
    <div class="w-split">
      <div class="w-wide">
        <h2 class="h3">Fee plan and receipts</h2>
        <div class="w-scroll"><table class="w-table"><thead><tr><th>Date</th><th>What</th><th>Amount</th><th>Status</th><th>Pay or receipt</th></tr></thead><tbody>${rows || '<tr><td colspan="5"><span class="cap muted">No plan yet.</span></td></tr>'}</tbody></table></div>
        ${terms?.text ? `<div class="card note"><p class="p sm">${escape(terms.text)}</p></div>` : ''}
      </div>
      <aside class="w-panel">
        <h2 class="h3">Course fee</h2>
        <div class="card">
          <div class="kv"><span>Course</span><span class="grow sm strong">${escape(account?.course_name || 'Your course')}</span></div>
          <div class="kv"><span>Fee</span><span class="grow sm strong">${escape(money(fees?.total_paise))}</span></div>
          <div class="kv"><span>Plan</span><span class="grow sm strong">${fees?.plan_pending ? 'Waiting for the centre' : 'Set by your centre'}</span></div>
          <div class="kv"><span>Videos</span><span class="grow sm strong">${hold ? 'Paused on fee hold' : 'Open at full fee'}</span></div>
          <div class="kv"><span>Jobs</span><span class="grow sm strong">${fees?.due_paise === 0 ? 'Open' : 'Open at full fee'}</span></div>
        </div>
        <div class="card note"><p class="p sm">Every payment is part of the course fee and is non-refundable and non-transferable in every case.</p></div>
        ${followUpsCard(fees?.follow_ups)}
      </aside>
    </div>`));
  wire();
  on('fees-another', () => openPayPanel({ purpose: 'balance' }));
  on('fu-more', () => {
    document.querySelectorAll('[data-fu-more]').forEach((el) => { el.hidden = false; });
    document.getElementById('fu-more')?.remove();
  });
}

// RVM's follow-ups on the fees (contract 0.47.0, KP 4 Dec 2026): how many, how many were answered, and each one's
// date, channel and outcome. Never the staff's notes. Absent before migration 196: nothing shows.
const FU_CHANNEL = { call: 'Call', whatsapp: 'WhatsApp', message: 'Message', visit: 'Visit' };
const FU_OUTCOME = { answered: ['Answered', 'good'], not_answered: ['Not answered', 'warm'], called: ['Called', ''] };
function followUpsCard(fu) {
  if (!fu) return '';
  const items = fu.items || [];
  const row = (i, n) => {
    const [label, tone] = FU_OUTCOME[i.outcome] || [serverText(i.outcome), ''];
    return `<div class="kv fu-row"${n >= 5 ? ' data-fu-more hidden' : ''}><span>${escape(dayText(i.date))}</span><span class="grow sm strong">${escape(FU_CHANNEL[i.channel] || serverText(i.channel))}</span><span class="pill ${tone}">${escape(label)}</span></div>`;
  };
  return `<h2 class="h3">Follow-ups from RVM</h2>
    <div class="card">
      <div class="mini"><div><b>${escape(fu.count)}</b><span>Follow-ups</span></div><div><b>${escape(fu.answered)}</b><span>Answered</span></div><div><b>${escape(fu.last_date ? dayText(fu.last_date) : '—')}</b><span>Last one</span></div></div>
      ${items.length ? `<div class="stack" style="gap:0;margin-top:8px">${items.map(row).join('')}</div>${items.length > 5 ? `<button class="btn btn-text btn-sm" id="fu-more">Show all ${escape(items.length)}</button>` : ''}` : '<p class="p sm muted" style="margin-top:8px">No follow-up calls about your fees.</p>'}
    </div>`;
}

// The pay panel on the Fees screen. Before 4 Dec 2026 the web's fee payment sent `text_version` from a field
// the terms reply does not have and read checkout fields the API does not send, so every order was refused;
// it now sends the terms' `version` and opens Razorpay through openCheckout, as the joining payment does.
//   instalment: everything due up to dueDate (paying a later row early pays the earlier ones with it);
//   balance:    any amount from Rs 1 up to all that is left (full: all of it).
let feesTerms = null;
let feesNow = null;
function openPayPanel({ purpose, dueDate = null, amount = 0, full = false }) {
  const panel = document.getElementById('pay-panel');
  if (!panel) { go('fees'); return; }
  const left = Number(feesNow?.due_paise || 0);
  const fixed = purpose === 'instalment' ? (amount || dueUpTo(feesNow, dueDate)) : full ? left : null;
  const row = unpaidRows(feesNow).find((p) => p.due_date === dueDate);
  const withEarlier = row && fixed > Number(row.balance_due_paise);
  const title = purpose === 'instalment'
    ? `Pay ${money(fixed)}: the fee due ${dayText(dueDate)}${withEarlier ? ' and the instalments before it' : ''}`
    : full ? `Pay all that is left: ${money(left)}` : 'Pay another amount';
  panel.innerHTML = `<div class="stack" style="gap:10px">
    <b>${escape(title)}</b>
    ${fixed === null ? `<label class="field"><span class="cap">Amount in rupees (₹1 to ${escape(money(left))})</span>
      <input class="input" id="pay-amount" type="number" inputmode="numeric" min="1" max="${escape(Math.floor(left / 100))}" step="1" placeholder="e.g. 2000" /></label>` : ''}
    ${feesTerms?.text ? `<p class="p sm">${escape(feesTerms.text)}</p>` : ''}
    <label class="hstack" style="gap:8px;align-items:flex-start"><input type="checkbox" id="pay-accept" /><span class="sm">I understand every payment is part of the course fee and is non-refundable and non-transferable.</span></label>
    <div class="hstack wrap keep" style="gap:8px">
      <button class="btn btn-primary btn-sm" id="pay-go">${fixed === null ? 'Pay with Razorpay' : `Pay ${escape(money(fixed))} with Razorpay`}</button>
      <button class="btn btn-outline btn-sm" id="pay-cancel">Cancel</button>
    </div>
    <p class="cap" id="pay-msg" role="status"></p>
  </div>`;
  panel.hidden = false;
  panel.scrollIntoView?.({ block: 'nearest' });
  const msg = document.getElementById('pay-msg');
  on('pay-cancel', () => { panel.hidden = true; panel.innerHTML = ''; });
  on('pay-go', async () => {
    if (!feesTerms?.version) { msg.textContent = 'The payment terms did not load. Open Fees again.'; return; }
    if (!document.getElementById('pay-accept').checked) { msg.textContent = 'Tick the non-refundable term first.'; return; }
    const body = { purpose, accept_non_refundable: true, text_version: feesTerms.version };
    if (purpose === 'instalment') body.due_date = dueDate;
    if (fixed === null) {
      const rupees = Number(document.getElementById('pay-amount').value || 0);
      const paise = Math.round(rupees * 100);
      if (!Number.isInteger(rupees) || paise < 100 || paise > left) { msg.textContent = `Enter a whole amount from ₹1 to ${money(left)}.`; return; }
      body.amount_paise = paise;
    } else if (purpose === 'balance') {
      body.amount_paise = fixed;
    }
    const button = document.getElementById('pay-go');
    button.disabled = true;
    msg.textContent = '';
    try {
      const order = await call('/v1/me/payment-orders', { method: 'POST', body });
      if (order.mode === 'dry_run' || !order.checkout) { msg.textContent = 'Dry run: payments are not live yet, so no money can be taken.'; button.disabled = false; return; }
      await openCheckout(order, { description: 'Course fee', after: renderFees });
      msg.textContent = 'Payment window opened. The receipt shows here once the payment is made.';
    } catch (e) {
      msg.textContent = e.message;
      button.disabled = false;
    }
  });
}

function loadScript(src) {
  return new Promise((resolve, reject) => {
    if (document.querySelector(`script[src="${src}"]`)) return resolve();
    const s = document.createElement('script'); s.src = src; s.onload = resolve; s.onerror = reject; document.head.append(s);
  });
}

async function downloadReceipt(id) {
  const pdf = await call(`/v1/me/receipts/${id}/pdf`);
  const bytes = Uint8Array.from(atob(pdf.pdf_base64), (c) => c.charCodeAt(0));
  const url = URL.createObjectURL(new Blob([bytes], { type: 'application/pdf' }));
  const a = document.createElement('a');
  a.href = url; a.download = pdf.filename || 'receipt.pdf'; a.click();
  URL.revokeObjectURL(url);
}

// ── Community (web.student_community) ─────────────────────────────────────
let communityGroupId = null;

function initials(name) {
  return String(name || 'RVM').split(/[\s·]+/).filter(Boolean).slice(0, 2).map((w) => w[0]).join('').toUpperCase();
}

async function renderCommunity() {
  const groups = await safeCall('/v1/community/groups');
  if (current !== 'community') return; // left for another screen while this one loaded
  const list = groups?.groups || [];
  const id = (list.find((g) => g.id === communityGroupId) || list[0])?.id;
  if (!id) {
    view(shell('Apne bhaichare se judiye', '', '<div class="card"><p class="p sm muted">No groups open yet.</p></div>'));
    return wire();
  }
  return renderCommunityGroup(id, null, list);
}

async function renderCommunityGroup(id, name, knownGroups) {
  communityGroupId = id;
  const [groups, posts] = await Promise.all([
    knownGroups ? Promise.resolve({ groups: knownGroups }) : safeCall('/v1/community/groups'),
    safeCall(`/v1/community/groups/${id}/posts`),
  ]);
  const list = groups?.groups || [];
  const group = list.find((g) => g.id === id);
  const title = name || group?.name || 'Community';
  const feed = (posts?.posts || []).map((p) => {
    const total = (p.poll?.options || []).reduce((n, o) => n + Number(o.vote_count || 0), 0);
    return `<div class="card"><div class="post">
      <div class="by"><span class="avatar">${escape(initials(p.author))}</span><span class="grow"><b>${escape(p.author || 'Student')}</b><span class="s">${escape(dayText(String(p.created_at || '').slice(0, 10)) || '')}</span></span>
        ${p.mine ? '' : (p.my_report ? `<button class="btn btn-text" data-undo-report="${escape(p.id)}">Undo report</button>` : `<button type="button" class="iconbtn" aria-label="Report this post" data-report-post="${escape(p.id)}"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 21V4h13l-3 4 3 4H5"></path></svg></button>`)}
      </div>
      <button type="button" class="p" style="background:none;border:0;padding:0;text-align:left;font-size:15px;line-height:22px;font-weight:500" data-action="post" data-id="${escape(p.id)}" data-group="${escape(id)}" data-name="${escape(title)}">${escape(p.body || '')}</button>
      ${p.poll ? `<div class="stack" style="gap:var(--space-2)">${(p.poll.options || []).map((o) => `<button type="button" class="pollopt ${p.poll.my_vote === o.id ? 'mine' : ''}" data-vote="${escape(p.id)}" data-option="${escape(o.id)}" ${p.poll.my_vote ? 'disabled' : ''}><i style="width:${total ? Math.round((Number(o.vote_count || 0) / total) * 100) : 0}%"></i><span>${escape(o.label)}</span><span class="mono">${total ? Math.round((Number(o.vote_count || 0) / total) * 100) : 0}%</span></button>`).join('')}</div>` : ''}
      <div class="acts">
        <button class="btn btn-text" data-react="${escape(p.id)}"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 10v10H4V10zM7 10l4-7c1.5 0 2.5 1 2.5 2.5V9H19a2 2 0 0 1 2 2.3l-1.2 7A2 2 0 0 1 17.8 20H7"></path></svg><span>${escape(p.reaction_count ?? (p.reacted ? 1 : 0))}</span></button>
        <button class="btn btn-text" data-action="post" data-id="${escape(p.id)}" data-group="${escape(id)}" data-name="${escape(title)}"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 5h16v11H9l-5 4z"></path></svg><span>${escape(p.comment_count ?? 0)}</span></button>
      </div></div></div>`;
  }).join('');
  const groupRows = list.map((g) => `<button class="row" data-action="group" data-id="${escape(g.id)}" data-name="${escape(g.name)}"><span class="ic"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 20v-1a4 4 0 0 0-8 0v1M12 12a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM20 19v-1a3 3 0 0 0-2.5-3M4 19v-1a3 3 0 0 1 2.5-3"></path></svg></span><span class="grow"><span class="t">${escape(g.name)}</span><span class="s">${escape(serverText(g.kind))}</span></span><span class="end"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"></path></svg></span></button>`).join('');

  view(shell('Apne bhaichare se judiye',
    `<div class="field"><span></span><button type="button" class="input" id="comm-search"><span>Search posts</span><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10.5 17a6.5 6.5 0 1 0 0-13 6.5 6.5 0 0 0 0 13zM15.5 15.5L21 21"></path></svg></button></div>
     <button class="btn btn-primary" id="comm-new"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"></path></svg><span>Ask or post</span></button>`,
    `<div class="w-split">
      <div class="w-wide">
        <div class="card" id="composer" hidden><div class="stack">
          <label class="field"><span>Write here</span><textarea id="np-body" class="input area" rows="3" maxlength="1000" placeholder="Ask a question or share something"></textarea></label>
          <label class="field"><span>Poll options (optional, 2 or more)</span><input id="np-poll" class="input" placeholder="One per line, up to 4" /></label>
          <button class="btn btn-primary btn-md" id="np-send">Post</button>
        </div></div>
        <p class="cap">${escape(title)} · ${escape(serverText(group?.kind || ''))}</p>
        ${feed || '<div class="card"><p class="p sm muted">No posts yet. Ask the first question.</p></div>'}
      </div>
      <aside class="w-panel">
        <h2 class="h3">Your groups</h2>
        <div class="card tight">${groupRows || '<p class="p sm muted" style="padding:8px">No groups yet.</p>'}</div>
        <div class="card note"><p class="p sm"><b>House rules.</b> No phone numbers, no buying or selling, no private messages. Report anything wrong; it is hidden at once.</p></div>
      </aside>
    </div>`));
  wire();
  on('comm-search', () => alert('Search across your groups needs the Student API (Scheduler_Backend #832).'));
  on('comm-new', () => { const c = document.getElementById('composer'); if (c) { c.hidden = false; document.getElementById('np-body')?.focus(); } });
  on('np-send', async () => {
    const body = document.getElementById('np-body').value.trim();
    const poll = document.getElementById('np-poll').value.split('\n').map((x) => x.trim()).filter(Boolean).slice(0, 4);
    if (!body) return;
    await call(`/v1/community/groups/${id}/posts`, { method: 'POST', body: { body, ...(poll.length >= 2 ? { poll_options: poll } : {}) } });
    renderCommunityGroup(id, title, list);
  });
  document.querySelectorAll('[data-react]').forEach((el) => {
    el.onclick = async () => { await call(`/v1/community/posts/${el.dataset.react}/reaction`, { method: 'PUT' }); renderCommunityGroup(id, title, list); };
  });
  document.querySelectorAll('[data-vote]').forEach((el) => {
    el.onclick = async () => { await call(`/v1/community/posts/${el.dataset.vote}/vote`, { method: 'POST', body: { option_id: el.dataset.option } }); renderCommunityGroup(id, title, list); };
  });
  document.querySelectorAll('[data-report-post]').forEach((el) => {
    el.onclick = async () => {
      const reason = prompt('Why report this post?');
      if (!reason) return;
      await call(`/v1/community/posts/${el.dataset.reportPost}/report`, { method: 'POST', body: { reason } });
      toast('Reported. The post is hidden while it is reviewed.');
      renderCommunityGroup(id, title, list);
    };
  });
  document.querySelectorAll('[data-undo-report]').forEach((el) => {
    el.onclick = async () => { await call(`/v1/community/posts/${el.dataset.undoReport}/report`, { method: 'DELETE' }); renderCommunityGroup(id, title, list); };
  });
}
async function renderCommunityPost(postId, groupId, groupName) {
  const comments = await call(`/v1/community/posts/${postId}/comments`);
  const rows = (comments?.comments || []).map((c) => `<div class="row"><span class="ic"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 20v-1a4 4 0 0 0-8 0v1M12 12a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM20 19v-1a3 3 0 0 0-2.5-3M4 19v-1a3 3 0 0 1 2.5-3"></path></svg></span><span class="grow"><span class="t">${escape(c.author || 'You')}</span><span class="s">${escape(c.body || '')}</span></span>${c.mine ? '' : `<button class="btn btn-text" data-report="${escape(c.id)}">Report</button>`}</div>`).join('');
  view(shell('Post',
    `<button class="btn btn-outline btn-sm" data-action="group" data-id="${escape(groupId)}" data-name="${escape(groupName)}"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 12H5M11 6l-6 6 6 6"></path></svg><span>Back to the group</span></button>`,
    `<div class="w-split"><div class="w-wide">
      <h2 class="h3">${escape(groupName)}</h2>
      <div class="card"><p class="p sm muted">Comments</p><div class="stack">${rows || '<p class="p sm muted">No comments yet.</p>'}</div>
        <label class="field"><span>Write a comment</span><input id="cm-body" class="input" placeholder="Add a comment" /></label>
        <button class="btn btn-primary btn-md" id="cm-send">Send</button></div>
    </div><aside class="w-panel"><h2 class="h3">House rules</h2><div class="card note"><p class="p sm">No phone numbers, no buying or selling, no private messages. Report anything wrong; it is hidden at once.</p></div></aside></div>`));
  wire();
  document.getElementById('cm-send').onclick = async () => {
    const body = document.getElementById('cm-body').value.trim();
    if (!body) return;
    await call(`/v1/community/posts/${postId}/comments`, { method: 'POST', body: { body } });
    renderCommunityPost(postId, groupId, groupName);
  };
  document.querySelectorAll('[data-report]').forEach((el) => {
    el.onclick = async () => {
      const reason = prompt('Why report this comment?');
      if (!reason) return;
      await call(`/v1/community/comments/${el.dataset.report}/report`, { method: 'POST', body: { reason } });
      toast('Reported. Thank you.');
    };
  });
}
// ── Complaints and feedback (web.student_complaints) ──────────────────────
// Two tabs in one screen: complaints (to the centre, HR for the confidential ones) and, from contract 0.47.0, the
// monthly feedback on the faculty, course, centre and app (KP, 4 Dec 2026), which RVM staff read and answer in the
// Scheduler. The Feedback tab shows only while the backend switch student_feedback is open.
async function renderComplaints() {
  const [data, categories, feedback] = await Promise.all([
    callOrError('/v1/me/complaints'), safeCall('/v1/complaint-categories'), callOrError('/v1/me/feedback'),
  ]);
  if (current !== 'complaints') return; // left for another screen while this one loaded
  const hasFeedback = !feedback?.error || feedback.error === 'NOT_LINKED';
  fb.data = feedback?.error ? null : feedback;
  fb.linked = feedback?.error !== 'NOT_LINKED';
  const active = hasFeedback && helpTab === 'feedback' ? 'feedback' : 'complaints';
  const list = data?.complaints || [];
  const cats = (categories?.categories || []).map((c) => `<option value="${escape(c.slug || c.name)}">${escape(c.name)}</option>`).join('');
  const statusPill = (st) => `<span class="pill ${st === 'resolved' ? 'good' : ''}">${escape(serverText(st))}</span>`;
  const rows = list.map((c) => `<tr><td><button class="btn btn-text" data-open="${escape(c.id)}">${escape(c.ref)}</button></td><td><span class="t">${escape(c.description || '')}</span><span class="s">${escape(c.category_name || c.category || 'General')}</span></td><td>${statusPill(c.status)}</td><td>${escape(dayText(String(c.last_activity_at || c.created_at || '').slice(0, 10)))}</td></tr>`).join('');
  const selected = list.find((c) => c.id === window._complaintId) || list[0];
  const toRate = fbToRate(fb.data);
  const tab = (id, label, badge) => `<button type="button" class="tab ${active === id ? 'is-on' : ''}" data-help="${id}" aria-pressed="${active === id}">${label}${badge ? ` <b>${escape(badge)}</b>` : ''}</button>`;
  const complaintsPane = `<div class="card" id="compl-form" hidden><div class="stack">
      <label class="field"><span>About</span><select id="c-cat" class="input">${cats || '<option value="">General</option>'}</select></label>
      <label class="field"><span>What happened?</span><textarea id="c-desc" class="input area" rows="3"></textarea></label>
      <div class="hstack wrap keep" style="gap:8px"><button class="btn btn-primary btn-md" id="c-send">Send complaint</button><button class="btn btn-outline btn-md" id="c-cancel">Cancel</button></div><p id="c-error" class="errline"></p>
    </div></div>
    <div class="w-split">
      <div class="w-wide"><div class="w-scroll"><table class="w-table"><thead><tr><th>Ref</th><th>About</th><th>Status</th><th>Updated</th></tr></thead><tbody>${rows || `<tr><td colspan="4"><span class="cap muted">${data?.error === 'MODULE_OFF' ? 'Complaints are not open yet.' : data?.error ? 'Complaints could not load. Try again later.' : 'No complaints. If something is wrong, press New complaint: it goes straight to your centre.'}</span></td></tr>`}</tbody></table></div></div>
      <aside class="w-panel" id="thread-panel"></aside>
    </div>`;

  view(shell(hasFeedback ? 'Complaints and feedback' : 'Complaints',
    active === 'complaints' && !data?.error ? `<button class="btn btn-primary" id="compl-new"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"></path></svg><span>New complaint</span></button>` : '',
    `${hasFeedback ? `<div class="tabs" style="max-width:420px">${tab('complaints', 'Complaints')}${tab('feedback', 'Feedback', toRate || '')}</div>` : ''}
    ${active === 'feedback' ? '<div id="fb-pane" class="stack" style="gap:16px"></div>' : complaintsPane}`));
  wire();
  document.querySelectorAll('[data-help]').forEach((el) => {
    el.onclick = () => { helpTab = el.dataset.help; renderComplaints(); };
  });
  if (active === 'feedback') { wireClassFeedback(); drawClassFeedback(); return; }
  on('compl-new', () => { const f = document.getElementById('compl-form'); if (f) { f.hidden = false; document.getElementById('c-desc')?.focus(); } });
  on('c-cancel', () => { const f = document.getElementById('compl-form'); if (f) f.hidden = true; });
  on('c-send', async () => {
    const description = document.getElementById('c-desc').value.trim();
    if (!description) { document.getElementById('c-error').textContent = 'Say what happened first.'; return; }
    try {
      await call('/v1/me/complaints', { method: 'POST', body: { category: document.getElementById('c-cat').value, description } });
      toast('Complaint sent to your centre.');
      renderComplaints();
    } catch (e) { document.getElementById('c-error').textContent = e.message; }
  });
  document.querySelectorAll('[data-open]').forEach((el) => {
    el.onclick = () => { window._complaintId = el.dataset.open; selectComplaint(el.dataset.open); };
  });
  if (selected) selectComplaint(selected.id);
}

// ── Feedback (contract 0.47.0) ─────────────────────────────────────────────
// Once a calendar month the student rates each current batch's faculty and course, the centre and the app: 1 to 5
// stars and a comment of at most 500 characters. Saving again in the month edits it. Stars light up at once; only
// Save asks the server.
const fb = { data: null, linked: true, draft: {}, editing: new Set() };
const FB_WORDS = ['', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];
const FB_STAR = '<svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24"><path d="M12 3.2l2.7 5.6 6.1.8-4.5 4.2 1.1 6-5.4-2.9-5.4 2.9 1.1-6L3.2 9.6l6.1-.8z"></path></svg>';
const fbKey = (t) => `${t.topic}|${t.batch_id || ''}`;
const fbToRate = (data) => (data?.targets || []).filter((t) => !t.mine).length;
const fbMonth = (period) => {
  const d = new Date(`${period || ''}-01T00:00:00`);
  return Number.isNaN(d.getTime()) ? 'this month' : d.toLocaleDateString('en-IN', { month: 'long' });
};
function fbTitle(t) {
  if (t.topic === 'faculty') return { what: 'Your faculty', name: t.faculty_name || 'Faculty', sub: t.batch_name || '' };
  if (t.topic === 'course') return { what: 'Your course', name: (t.courses || []).join(', ') || t.batch_name || 'Course', sub: t.batch_name || '' };
  if (t.topic === 'centre') return { what: 'Your centre', name: t.branch_name || 'RVM centre', sub: 'Classroom, machines, staff' };
  return { what: 'The RVM app', name: 'App and website', sub: 'Videos, fees, timetable' };
}
function fbStars(key, rating, readOnly) {
  return `<div class="stars${readOnly ? ' ro' : ''}" ${readOnly ? `aria-label="${rating} of 5 stars"` : 'role="radiogroup" aria-label="Stars"'}>${[1, 2, 3, 4, 5].map((n) => (readOnly
    ? `<span class="star ${n <= rating ? 'on' : ''}">${FB_STAR}</span>`
    : `<button type="button" class="star ${n <= rating ? 'on' : ''}" role="radio" aria-checked="${n === rating}" aria-label="${n} star${n > 1 ? 's' : ''}: ${FB_WORDS[n]}" data-fb="star" data-key="${escape(key)}" data-n="${n}">${FB_STAR}</button>`)).join('')}
    <span class="cap star-word">${escape(FB_WORDS[rating] || (readOnly ? '' : 'Tap a star'))}</span></div>`;
}
function feedbackNudge(data) {
  const left = fbToRate(data);
  if (!data || !left) return '';
  return `<div class="card fb-nudge"><div class="stack" style="gap:6px">
    <span class="pill warm" style="align-self:flex-start">Feedback</span>
    <b>How are your classes going?</b>
    <span class="cap">Rate your faculty, course, centre and the app for ${escape(fbMonth(data.period))}. ${escape(left)} left to rate.</span>
    <button class="btn btn-primary btn-md btn-block" data-screen="complaints" data-help-tab="feedback">Give feedback</button>
  </div></div>`;
}
function drawClassFeedback() {
  const pane = document.getElementById('fb-pane');
  if (!pane) return;
  if (!fb.linked) {
    pane.innerHTML = '<div class="card note"><p class="p sm">Feedback opens once your account is linked to your admission. Ask your centre if this does not happen by itself.</p></div>';
    return;
  }
  const data = fb.data || { targets: [], earlier: [] };
  const month = fbMonth(data.period);
  const cards = (data.targets || []).map((t, i) => {
    const key = fbKey(t);
    const title = fbTitle(t);
    const mine = t.mine;
    const editing = !mine || fb.editing.has(key);
    const draft = fb.draft[key] || { rating: mine?.rating || 0, comment: mine?.comment || '' };
    const body = editing
      ? `${fbStars(key, draft.rating, false)}
        <label class="field"><span class="cap">Anything to add? (optional, up to 500 characters)</span><textarea id="fb-c-${i}" class="input area" rows="2" maxlength="500" data-key="${escape(key)}" placeholder="What is going well, what should change">${escape(draft.comment || '')}</textarea></label>
        <div class="hstack wrap keep" style="gap:8px"><button class="btn btn-primary btn-sm" data-fb="save" data-key="${escape(key)}" data-i="${i}">${mine ? 'Save changes' : 'Send feedback'}</button>${mine ? `<button class="btn btn-outline btn-sm" data-fb="cancel" data-key="${escape(key)}">Cancel</button>` : ''}</div>
        <p class="errline" id="fb-err-${i}"></p>`
      : `${fbStars(key, mine.rating, true)}
        ${mine.comment ? `<p class="p sm">“${escape(mine.comment)}”</p>` : ''}
        <div class="hstack between wrap" style="gap:8px;width:100%"><span class="cap muted">Saved for ${escape(month)}</span><button class="btn btn-text btn-sm" data-fb="edit" data-key="${escape(key)}">Edit</button></div>`;
    const reply = mine?.reply ? `<div class="comment"><span class="avatar">RVM</span><div class="bub"><b>RVM replied${mine.replied_at ? ` · ${escape(dayText(String(mine.replied_at).slice(0, 10)))}` : ''}</b><p>${escape(mine.reply)}</p></div></div>` : '';
    return `<div class="card fb-card${mine && !editing ? ' is-done' : ''}" id="fb-card-${i}"><div class="stack" style="gap:8px">
      <div class="hstack between" style="gap:8px;align-items:flex-start;width:100%"><span class="stack" style="gap:2px"><span class="cap muted">${escape(title.what)}</span><b class="t">${escape(title.name)}</b>${title.sub ? `<span class="s">${escape(title.sub)}</span>` : ''}</span>${mine && !editing ? '<span class="pill good">Done</span>' : ''}</div>
      ${body}${reply}
    </div></div>`;
  }).join('');
  const earlier = (data.earlier || []).map((e) => `<div class="kv fb-earlier"><span>${escape(fbMonth(e.period))}</span><span class="grow"><span class="sm strong">${escape(fbTitle(e).what)}${e.faculty_name ? ` · ${escape(e.faculty_name)}` : e.batch_name ? ` · ${escape(e.batch_name)}` : ''}</span> ${fbStars('', e.rating, true)}${e.comment ? `<span class="s">“${escape(e.comment)}”</span>` : ''}${e.reply ? `<span class="s"><b>RVM:</b> ${escape(e.reply)}</span>` : ''}</span></div>`).join('');
  pane.innerHTML = `<div class="card note"><p class="p sm"><b>Feedback for ${escape(month)}.</b> Only RVM sees it, never your batch-mates. Your centre reads every one and may reply here. You can change it until the month ends.</p></div>
    <div class="fb-grid">${cards || '<div class="card"><p class="p sm muted">Nothing to rate this month. Feedback opens once your batch has started.</p></div>'}</div>
    ${earlier ? `<h2 class="h3">Earlier feedback</h2><div class="card">${earlier}</div>` : ''}`;
}
function wireClassFeedback() {
  const pane = document.getElementById('fb-pane');
  if (!pane || pane.dataset.wired) return;
  pane.dataset.wired = '1';
  pane.addEventListener('input', (event) => {
    const area = event.target.closest('textarea[data-key]');
    if (!area) return;
    const key = area.dataset.key;
    fb.draft[key] = { ...(fb.draft[key] || { rating: 0 }), comment: area.value };
  });
  pane.addEventListener('click', (event) => {
    const el = event.target.closest('[data-fb]');
    if (!el || !pane.contains(el)) return;
    event.preventDefault();
    const key = el.dataset.key;
    const target = (fb.data?.targets || []).find((t) => fbKey(t) === key);
    const what = el.dataset.fb;
    if (what === 'star') {
      const n = Number(el.dataset.n);
      fb.draft[key] = { comment: target?.mine?.comment || '', ...(fb.draft[key] || {}), rating: n };
      // Light the stars in place, so a comment being typed is not lost.
      const group = el.closest('.stars');
      group.querySelectorAll('.star').forEach((b) => {
        const k = Number(b.dataset.n);
        b.classList.toggle('on', k <= n);
        b.setAttribute('aria-checked', String(k === n));
      });
      group.querySelector('.star-word').textContent = FB_WORDS[n];
      return undefined;
    }
    if (what === 'edit') { fb.editing.add(key); fb.draft[key] = { rating: target?.mine?.rating || 0, comment: target?.mine?.comment || '' }; return drawClassFeedback(); }
    if (what === 'cancel') { fb.editing.delete(key); delete fb.draft[key]; return drawClassFeedback(); }
    if (what === 'save') {
      const i = el.dataset.i;
      const err = document.getElementById(`fb-err-${i}`);
      const draft = fb.draft[key] || { rating: target?.mine?.rating || 0 };
      const comment = (document.getElementById(`fb-c-${i}`)?.value || '').trim();
      if (!draft.rating) { if (err) err.textContent = 'Tap a star first: 1 is poor, 5 is excellent.'; return undefined; }
      const body = { topic: target.topic, rating: draft.rating, comment: comment || null };
      if (target.batch_id) body.batch_id = target.batch_id;
      return pressed(el, (async () => {
        try {
          fb.data = await call('/v1/me/feedback', { method: 'PUT', body });
        } catch (e) {
          if (err) err.textContent = e.message;
          return;
        }
        fb.editing.delete(key);
        delete fb.draft[key];
        toast(`Thank you. Saved for ${fbMonth(fb.data?.period)}.`);
        drawClassFeedback();
        const badge = document.querySelector('[data-help="feedback"] b');
        const left = fbToRate(fb.data);
        if (badge) { if (left) badge.textContent = String(left); else badge.remove(); }
      })());
    }
    return undefined;
  });
}

async function selectComplaint(id) {
  window._complaintId = id;
  const data = await call(`/v1/me/complaints/${id}`);
  const c = data.complaint || data;
  const messages = data.messages || [];
  const panel = document.getElementById('thread-panel');
  if (!panel) return;
  panel.innerHTML = `<h2 class="h3">${escape(c.ref)}</h2>
    <div class="stack">${messages.map((m) => `<div class="comment"><span class="avatar">${m.author === 'staff' ? 'RVM' : 'You'}</span><div class="bub"><b>${m.author === 'staff' ? 'Your centre' : 'You'} · ${escape(dayText(String(m.created_at || '').slice(0, 10)))}</b><p>${escape(m.body || '')}</p></div></div>`).join('') || '<p class="p sm muted">No messages yet.</p>'}</div>
    <label class="field"><span>Reply</span><textarea id="m-body" class="input area" rows="2" placeholder="Write a reply"></textarea></label>
    <button class="btn btn-dark btn-md btn-block" id="m-send"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12h15M13 6l6 6-6 6"></path></svg><span>Send</span></button>
    ${c.can_reopen ? '<button class="btn btn-outline btn-md btn-block" id="c-reopen">Reopen</button>' : ''}`;
  on('m-send', async () => {
    const body = document.getElementById('m-body').value.trim();
    if (!body) return;
    await call(`/v1/me/complaints/${id}/messages`, { method: 'POST', body: { body } });
    selectComplaint(id);
  });
  on('c-reopen', async () => { await call(`/v1/me/complaints/${id}/reopen`, { method: 'POST', body: { reason: prompt('Why reopen this complaint?') || 'Reopen' } }); selectComplaint(id); });
}
// ── Rewards (web.student_rewards) ─────────────────────────────────────────
// Referral, placement cash back and the cash account, plus the live coin
// balance, day streak and weekly batch leaderboard (#784).
function on(id, handler) {
  const el = document.getElementById(id);
  if (el) el.onclick = (event) => pressed(el, handler(event));
}

function joinSteps(active) {
  return `<div class="steps light">${[1, 2, 3, 4, 5].map((i) => `<i class="${i <= active ? 'on' : ''}"></i>`).join('')}</div>`;
}

function orderPanel(registration, selectedCourses, courses) {
  const jp = registration?.joining_payment;
  const picked = (courses?.courses || []).filter((c) => selectedCourses.has(String(c.id)));
  const total = registration ? registration.total_paise : picked.reduce((n, c) => n + Number(c.price_paise || 0), 0);
  const line = (label, value, strong) => `<div class="hstack between"><${strong ? 'b' : 'span'}>${escape(label)}</${strong ? 'b' : 'span'}><span class="mono">${escape(value)}</span></div>`;
  return `<div class="card"><div class="stack" style="gap:8px"><b>Your order</b>
    ${registration ? line((registration.courses || []).map((c) => c.name).join(', ') || 'Course', money(registration.total_paise)) : (picked.length ? picked.map((c) => line(c.name, money(c.price_paise))).join('') : '<span class="cap muted">Pick a course.</span>')}
    ${jp ? `${jp.referral_discount_paise ? line('Referral discount', `− ${money(jp.referral_discount_paise)}`) : ''}${line('Course fee', money(jp.payable_paise), true)}` : (registration ? line('Course fee', money(total), true) : '')}
  </div></div>
  <div class="card note"><p class="p sm">Every payment, including ₹1,000, is part of the course fee and is non-refundable and non-transferable in every case.</p></div>`;
}

async function loadRazorpay() {
  if (window.Razorpay) return;
  await new Promise((resolve, reject) => {
    const s = document.createElement('script');
    s.src = 'https://checkout.razorpay.com/v1/checkout.js';
    s.onload = resolve;
    s.onerror = () => reject(new Error('Could not open the payment window.'));
    document.body.appendChild(s);
  });
}

async function watchOrder(id, after = renderJoin) {
  for (let i = 0; i < 20; i += 1) {
    const order = await call(`/v1/me/payment-orders/${id}`);
    if (order.paid) {
      // A joining payment made the admission: the account is Registered now, and step 5 opens.
      const me = await safeCall('/v1/me');
      if (me) account = { ...(account || {}), ...me };
      await after();
      return;
    }
    await new Promise((r) => setTimeout(r, 3000));
  }
}

async function openCheckout(order, { description = 'Course fee', after = renderJoin } = {}) {
  const c = order.checkout;
  await loadRazorpay();
  new window.Razorpay({
    key: c.key_id,
    order_id: c.razorpay_order_id,
    amount: c.amount_paise,
    currency: c.currency,
    name: 'RVM',
    description,
    handler: () => { watchOrder(order.id, after); },
  }).open();
}

// ── The undertaking video (step 3) ─────────────────────────────────────────
// KP, 3 Dec 2026: the page marks the video started when it starts playing and finished when it ends,
// through the YouTube IFrame Player API, instead of two buttons the student pressed. The player has no
// seek bar and no keyboard control, so it is watched through; the server still refuses a finish before
// the video's own length has passed since the start (VIDEO_TOO_SOON with details.seconds_left), and the
// page then waits that long and tries again. Playing it again before it is finished starts the clock
// again (the server stamps a new start). If YouTube's script cannot load, the plain embed and the two
// buttons come back, so joining never stops here.
let youtubeApi = null;
let undertakingTimer = null;
function stopUndertaking() {
  if (undertakingTimer) { clearInterval(undertakingTimer); undertakingTimer = null; }
}

function loadYouTube() {
  if (window.YT?.Player) return Promise.resolve(window.YT);
  if (!youtubeApi) {
    youtubeApi = new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error('YouTube did not load.')), 12000);
      const before = window.onYouTubeIframeAPIReady;
      window.onYouTubeIframeAPIReady = () => {
        clearTimeout(timer);
        if (typeof before === 'function') before();
        resolve(window.YT);
      };
      const s = document.createElement('script');
      s.src = 'https://www.youtube.com/iframe_api';
      s.onerror = () => { clearTimeout(timer); reject(new Error('YouTube did not load.')); };
      document.head.appendChild(s);
    }).catch((e) => { youtubeApi = null; throw e; });
  }
  return youtubeApi;
}

async function mountUndertakingVideo(registration, video) {
  const id = registration.id;
  const el = (name) => document.getElementById(name);
  const say = (text) => { if (el('u-state')) el('u-state').textContent = text; };
  const bar = (pct) => { if (el('u-bar')) el('u-bar').style.width = `${Math.max(0, Math.min(100, pct))}%`; };
  let done = Boolean(registration.undertaking?.video_completed_at);
  if (!video?.youtube_id) { el('u-video').innerHTML = '<span style="padding:12px">No video on this version.</span>'; say('No video to watch.'); return; }

  let YT;
  try {
    YT = await loadYouTube();
  } catch {
    if (!el('u-video')) return;
    el('u-video').innerHTML = `<iframe width="100%" height="100%" style="border:0" src="https://www.youtube.com/embed/${escape(video.youtube_id)}?rel=0" title="Undertaking video" allowfullscreen></iframe>`;
    el('u-play').hidden = true;
    el('u-manual').hidden = false;
    say(done ? 'Watched.' : 'Press Video started, watch to the end, then press Video finished.');
    const manual = (event) => async () => {
      try {
        await call(event === 'start' ? `/v1/me/registrations/${id}/video-start` : `/v1/me/registrations/${id}/video-complete`, { method: 'POST' });
        say(event === 'start' ? 'Started. Watch to the end, then press Video finished.' : 'Watched. Now tick the undertaking terms below.');
        if (event === 'complete') bar(100);
      } catch (e) {
        const left = Number(e.details?.seconds_left);
        say(e.code === 'VIDEO_TOO_SOON' && left > 0 ? `Watch the whole video first: ${clock(left)} left.` : e.message);
      }
    };
    on('u-start', manual('start'));
    on('u-done', manual('complete'));
    return;
  }
  if (!el('u-player')) return; // The student left the page while YouTube loaded.

  let started = false; // started in this page: the server holds the start time
  let finishing = false;
  const play = el('u-play');
  const finish = async () => {
    if (done || finishing) return;
    finishing = true;
    try {
      await call(`/v1/me/registrations/${id}/video-complete`, { method: 'POST' });
      done = true;
      bar(100);
      say('Watched. Now tick the undertaking terms below.');
    } catch (e) {
      const left = Number(e.details?.seconds_left);
      if (e.code === 'VIDEO_TOO_SOON' && left > 0 && left <= 600) {
        say(`Almost done: ${clock(left)} more.`);
        setTimeout(() => { finishing = false; if (el('u-state')) finish(); }, (left + 1) * 1000);
        return;
      }
      say(e.code === 'VIDEO_NOT_STARTED' ? 'Play the video from the start and watch it to the end.' : e.message);
    }
    finishing = false;
  };

  const player = new YT.Player('u-player', {
    videoId: video.youtube_id,
    width: '100%',
    height: '100%',
    playerVars: { controls: 0, disablekb: 1, fs: 0, rel: 0, modestbranding: 1, playsinline: 1, iv_load_policy: 3 },
    events: {
      onReady: () => {
        play.disabled = false;
        if (!done) say('Press Play and watch to the end. It is marked as watched by itself.');
      },
      onError: () => { say('This video cannot play here. Reload the page or try another browser.'); },
      onStateChange: async (event) => {
        if (event.data === YT.PlayerState.PLAYING) {
          play.textContent = 'Pause';
          stopUndertaking();
          undertakingTimer = setInterval(() => {
            if (!el('u-bar')) { stopUndertaking(); return; }
            const length = player.getDuration?.() || 0;
            const at = player.getCurrentTime?.() || 0;
            if (!done && length > 0) bar((at / length) * 100);
            // A player that stalls on its last second never says ENDED: the last second counts as the end.
            if (started && !done && length > 0 && at >= length - 1) { stopUndertaking(); finish(); }
          }, 500);
          if (!started && !done) {
            started = true;
            try {
              await call(`/v1/me/registrations/${id}/video-start`, { method: 'POST' });
              say('Playing. Watch to the end; it is marked as watched by itself.');
            } catch (e) {
              started = false;
              say(e.message);
            }
          }
        } else if (event.data === YT.PlayerState.PAUSED) {
          play.textContent = 'Play';
          stopUndertaking();
          if (!done) say('Paused. Press Play to carry on.');
        } else if (event.data === YT.PlayerState.ENDED) {
          stopUndertaking();
          play.textContent = 'Watch again';
          if (started && !done) { bar(100); say('Finishing…'); await finish(); }
        }
      },
    },
  });
  on('u-play', () => {
    const state = player.getPlayerState?.();
    if (state === YT.PlayerState.PLAYING) { player.pauseVideo(); return; }
    if (state === YT.PlayerState.ENDED) {
      if (!done) started = false; // a new start time for the server
      player.seekTo(0, true);
    }
    player.playVideo();
  });
}

// ── Join (web.student_join), the same five steps as the app ───────────────
/** notice: {text, bad} shown above step 5's list, after a batch choice. */
async function renderJoin(selectedCourses = [], notice = null) {
  stopUndertaking();
  const selected = new Set(selectedCourses.map(String));
  let registration = null;
  try { registration = await call('/v1/me/registrations'); } catch { /* No registration yet. */ }
  const [courses, branches] = await Promise.all([call('/v1/courses'), call('/v1/branches')]);
  // Step 5's batches are read before the page is drawn, so the menu knows whether a choice is still open.
  let batchList = null;
  if (registration?.status === 'admitted') {
    try { batchList = (await call('/v1/me/batches')).batches || []; } catch (e) { batchList = e; }
  }
  joinState = !registration ? (isVisitor() ? 'join' : null)
    : ['draft', 'submitted'].includes(registration.status) ? 'continue'
    : registration.status === 'admitted' && Array.isArray(batchList) && batchList.length ? 'batch'
    : null;
  const branchOptions = (branches.branches || []).map((b) => `<option value="${escape(b.id)}">${escape(b.name)}</option>`).join('');
  const check = '<span class="check"><svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12l5 5L20 6"></path></svg></span>';
  let body;
  let step = 1;

  if (!registration) {
    const courseRows = (courses.courses || []).map((c) => `<tr><td><label class="check" aria-label="${escape(c.name)}"><input type="checkbox" value="${escape(c.id)}" ${selected.has(String(c.id)) ? 'checked' : ''} style="display:none" />${check}</label></td><td><span class="t">${escape(c.name)}</span><span class="s">${escape(c.family_name || c.short_name || 'Course')}</span></td><td>${escape(c.next_batches?.[0]?.start_date ? dayText(c.next_batches[0].start_date) : '—')}</td><td><span class="mono">${escape(money(c.price_paise))}</span></td></tr>`).join('');
    body = `<div class="w-split"><div class="w-wide">
      ${joinSteps(1)}<p class="cap">Step 1 of 5</p><h2 class="h2">Pick your course</h2>
      <div class="w-scroll"><table class="w-table" id="j-courses"><thead><tr><th></th><th>Course</th><th>Next batch</th><th>Fee</th></tr></thead><tbody>${courseRows || '<tr><td colspan="4"><span class="cap muted">No courses open.</span></td></tr>'}</tbody></table></div>
      <div class="field"><span>Referral code (₹1,000 off)</span><div class="fieldrow"><input id="j-ref" class="input" placeholder="A friend's code" maxlength="9" /><button class="btn btn-dark" id="j-save"><span>Continue</span></button></div></div>
      <p id="j-error" class="errline"></p>
    </div><aside class="w-panel">${orderPanel(null, selected, courses)}</aside></div>`;
  } else if (registration.status === 'draft') {
    step = 3;
    const u = registration.undertaking || {};
    const doc = registration.id_document;
    body = `<div class="w-split"><div class="w-wide">
      ${joinSteps(3)}<p class="cap">Step 2 and 3 of 5</p><h2 class="h2">Details and undertaking</h2>
      <div class="grid3">
        <label class="field"><span>Centre</span><select id="d-branch" class="input">${branchOptions}</select></label>
        <label class="field"><span>Full name (as on ID)</span><input id="d-name" class="input" value="${escape(registration.student_name || '')}" /></label>
        <label class="field"><span>Email</span><input id="d-email" class="input" type="email" value="${escape(registration.email || '')}" /></label>
        <label class="field"><span>Date of birth</span><input id="d-dob" class="input" type="date" value="${escape(registration.date_of_birth || '')}" /></label>
        <label class="field"><span>Father's name</span><input id="d-father" class="input" value="${escape(registration.father_name || '')}" /></label>
        <label class="field"><span>Father's phone</span><input id="d-father-phone" class="input" inputmode="numeric" maxlength="10" value="${escape(registration.father_phone || '')}" /></label>
        <label class="field"><span>Current address</span><input id="d-current" class="input" value="${escape(registration.current_address || '')}" /></label>
        <label class="field"><span>Permanent address</span><input id="d-permanent" class="input" value="${escape(registration.permanent_address || '')}" /></label>
      </div>
      <button class="btn btn-outline btn-md" id="d-save">Save details</button><p id="d-msg" class="errline"></p>
      <h3 class="h3">Undertaking video</h3>
      <div class="w-split" style="gap:16px">
        <div class="w-wide"><div class="photo" style="height:260px;padding:0;overflow:hidden" id="u-video"><div id="u-player" style="width:100%;height:100%"></div></div></div>
        <div class="w-panel"><div class="stack">
          <b>Watch it to the end</b>
          <div class="bar"><i id="u-bar" style="width:${u.video_completed_at ? '100%' : '0%'}"></i></div>
          <p class="cap" id="u-state" aria-live="polite">${u.video_completed_at ? 'Watched. You can watch it again any time.' : 'Loading the video…'}</p>
          <div class="hstack"><button class="btn btn-primary btn-sm" id="u-play" disabled>Play</button></div>
          <div class="hstack" id="u-manual" hidden><button class="btn btn-outline btn-sm" id="u-start">Video started</button><button class="btn btn-outline btn-sm" id="u-done">Video finished</button></div>
        </div></div>
      </div>
      <h3 class="h3">Undertaking terms</h3>
      <div class="card tight" id="u-terms"></div>
      <button class="btn btn-primary btn-md" id="u-save">Accept the terms</button><p id="u-msg" class="errline"></p>
      <h3 class="h3">ID document</h3>
      <div class="grid3">
        <label class="field"><span>ID type</span><select id="id-type" class="input"><option value="aadhaar">Aadhaar</option><option value="pan">PAN</option><option value="voter_id">Voter ID</option><option value="driving_licence">Driving licence</option><option value="passport">Passport</option></select></label>
        <label class="field"><span>Last 4 characters</span><input id="id-last4" class="input" maxlength="4" /></label>
        <label class="field"><span>Photo or PDF (max 5 MB)</span><input id="id-file" class="input" type="file" accept="image/jpeg,image/png,application/pdf" /></label>
      </div>
      ${doc ? `<p class="cap">Uploaded: ${escape(serverText(doc.id_type))} · ${escape(doc.last4)}</p>` : ''}
      <button class="btn btn-outline btn-md" id="id-save">Upload ID</button><p id="id-msg" class="errline"></p>
      <div class="card"><div class="stack"><b>Submit for payment</b><p class="p sm muted">Missing: ${escape((registration.missing || []).join(', ') || 'nothing')}</p><button class="btn btn-primary btn-xl" id="r-submit">Submit</button><p id="r-msg" class="errline"></p></div></div>
    </div><aside class="w-panel">${orderPanel(registration, selected, courses)}</aside></div>`;
  } else if (registration.status === 'submitted') {
    step = 4;
    const jp = registration.joining_payment;
    const amounts = jp ? [...new Set([jp.min_paise, 300000, 500000, jp.payable_paise])].filter((a) => a >= jp.min_paise && a <= jp.payable_paise) : [];
    const def = jp ? Math.max(jp.min_paise, Math.min(300000, jp.payable_paise)) : 0;
    body = `<div class="w-split"><div class="w-wide">
      ${joinSteps(4)}<p class="cap">Step 4 of 5</p><h2 class="h2">Pay to book your seat</h2><p class="p muted">₹1,000 or more, up to the full fee.</p>
      <div class="chips">${amounts.map((a) => `<button class="slot ${a === def ? 'is-on' : ''}" data-join-amount="${a}">${a === jp.payable_paise ? `Full ${money(a)}` : money(a)}</button>`).join('')}</div>
      <input id="p-amount" type="hidden" value="${Math.round(def / 100)}" />
      <label class="card" style="display:flex;gap:12px;align-items:flex-start"><span class="check"><input id="p-accept" type="checkbox" style="display:none" /><svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12l5 5L20 6"></path></svg></span><span class="p sm"><b>I understand</b> every payment is non-refundable and non-transferable in every case.</span></label>
      <div id="p-terms" class="cap">Loading the payment terms…</div>
      <button class="btn btn-primary btn-xl" id="p-pay"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 11h12v9H6zM8 11V8a4 4 0 0 1 8 0v3"></path></svg><span>Pay ${escape(money(def))} with Razorpay</span></button><p id="p-msg" class="errline"></p>
      <button class="btn btn-text" id="p-refresh">Check the payment again</button>
      <h2 class="h3">After you pay</h2><div class="card"><div class="timeline">
        <div class="ev"><i></i><span class="grow"><span class="t">Receipt in Fees</span><span class="s">The payment shows the moment Razorpay confirms it</span></span></div>
        <div class="ev"><i></i><span class="grow"><span class="t">Choose your batch</span><span class="s">Step 5, right after payment</span></span></div>
        <div class="ev"><i></i><span class="grow"><span class="t">Fee plan</span><span class="s">Your centre adds the instalments the same day</span></span></div>
        <div class="ev"><i></i><span class="grow"><span class="t">First class</span><span class="s">Your first instalment is due that day</span></span></div>
      </div></div>
    </div><aside class="w-panel">${orderPanel(registration, selected, courses)}</aside></div>`;
  } else if (registration.status === 'admitted') {
    step = 5;
    const rows = Array.isArray(batchList) ? batchList : [];
    const clockIcon = '<svg aria-hidden="true" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2"></path></svg>';
    const list = !Array.isArray(batchList)
      ? `<p class="errline">${escape(batchList?.message || 'The batches could not be read.')}</p>`
      : rows.length
        ? rows.map((b) => `<label class="opt"><input type="radio" name="batch" value="${escape(b.batch_id)}" data-course="${escape(b.course?.id || '')}" style="display:none" /><span class="k">${clockIcon}</span><span class="grow"><b>${escape(b.course?.name || 'Course')} · ${escape(b.start_date ? dayText(b.start_date) : 'Batch')}</b><span class="cap" style="display:block">${escape((b.days_of_week || []).join(', '))} · ${escape([b.start_time, b.end_time].filter(Boolean).join('–'))}</span></span></label>`).join('')
        : `<p class="p sm muted">${notice && !notice.bad
          ? 'Your batch is chosen. It shows in Timetable from its first class.'
          : 'No batch to choose right now. If you have already chosen one, it shows in Timetable from its first class. If not, call your centre.'}</p>`;
    body = `<div class="w-split"><div class="w-wide">
      ${joinSteps(5)}<p class="cap">Step 5 of 5</p><h2 class="h2">Choose your batch</h2><p class="p muted">You have joined. Pick a batch for each course. A seat is checked when you confirm.</p>
      ${notice ? `<div class="card ${notice.bad ? 'bad' : 'good'}"><p class="p sm"><b>${escape(notice.text)}</b></p></div>` : ''}
      <div class="grid3" id="b-list">${list}</div>
      ${rows.length
        ? '<button class="btn btn-primary btn-xl" id="b-confirm"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12l5 5L20 6"></path></svg><span>Confirm batch</span></button>'
        : '<div class="hstack"><button class="btn btn-outline btn-md" data-screen="timetable">Open Timetable</button><button class="btn btn-text" data-screen="home">Back to Home</button></div>'}
      <p id="b-msg" class="errline"></p>
    </div><aside class="w-panel">${orderPanel(registration, selected, courses)}</aside></div>`;
  } else {
    body = `<div class="card"><div class="stack"><h2 class="h3">Registration ${escape(serverText(registration.status))}</h2><p class="p sm muted">This registration is closed. Ask the centre to start a new one.</p><button class="btn btn-primary btn-md" data-screen="home">Back to Home</button></div></div>`;
  }

  view(shell('Join a course', '', body));
  wire();

  if (!registration) {
    on('j-save', async () => {
      const msg = document.getElementById('j-error');
      try {
        const course_ids = [...document.querySelectorAll('#j-courses input[type=checkbox]:checked')].map((c) => c.value);
        if (!course_ids.length) throw new Error('Choose at least one course.');
        const ref = document.getElementById('j-ref').value.trim();
        if (ref) {
          try { await call('/v1/me/referral-code', { method: 'POST', body: { code: ref } }); }
          catch (e) { msg.textContent = `Referral not applied: ${e.message} — continuing without it.`; }
        }
        await call('/v1/me/registrations', { method: 'POST', body: { course_ids } });
        await renderJoin();
      } catch (e) { msg.textContent = e.message; }
    });
    return;
  }

  if (registration.status === 'draft') {
    const id = registration.id;
    const branch = document.getElementById('d-branch');
    if (branch && registration.branch_id) branch.value = String(registration.branch_id);
    on('d-save', async () => {
      const msg = document.getElementById('d-msg');
      try {
        await call(`/v1/me/registrations/${id}`, { method: 'PUT', body: {
          branch_id: Number(document.getElementById('d-branch').value),
          student_name: document.getElementById('d-name').value.trim(),
          email: document.getElementById('d-email').value.trim(),
          date_of_birth: document.getElementById('d-dob').value.trim(),
          father_name: document.getElementById('d-father').value.trim(),
          father_phone: document.getElementById('d-father-phone').value.trim(),
          current_address: document.getElementById('d-current').value.trim(),
          permanent_address: document.getElementById('d-permanent').value.trim(),
        } });
        msg.textContent = 'Saved.';
      } catch (e) { msg.textContent = e.message; }
    });
    try {
      const u = await call('/v1/undertaking/current');
      const accepted = new Set(registration.undertaking?.terms_accepted || []);
      document.getElementById('u-terms').innerHTML = (u.terms || []).map((t) => `<label class="row"><span class="check"><input type="checkbox" value="${escape(t.key)}" ${t.required ? 'data-required="1"' : ''} ${accepted.has(t.key) ? 'checked' : ''} style="display:none" /><svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12l5 5L20 6"></path></svg></span><span class="grow sm">${escape(t.text)}${t.required ? ' *' : ''}</span></label>`).join('');
      mountUndertakingVideo(registration, u.video);
    } catch (e) {
      document.getElementById('u-video').innerHTML = `<span style="padding:12px">${escape(e.message)}</span>`;
      document.getElementById('u-state').textContent = 'The video could not be loaded. Reload the page.';
    }
    on('u-save', async () => {
      const msg = document.getElementById('u-msg');
      const accepted = [...document.querySelectorAll('#u-terms input[type=checkbox]:checked')].map((c) => c.value);
      if ([...document.querySelectorAll('#u-terms input[data-required]')].some((c) => !c.checked)) { msg.textContent = 'Tick every required term.'; return; }
      try { await call(`/v1/me/registrations/${id}/terms`, { method: 'PUT', body: { accepted } }); msg.textContent = 'Terms accepted.'; } catch (e) { msg.textContent = e.message; }
    });
    on('id-save', async () => {
      const msg = document.getElementById('id-msg');
      const file = document.getElementById('id-file').files[0];
      if (!file) { msg.textContent = 'Choose the ID file first.'; return; }
      const form = new FormData();
      form.append('file', file);
      form.append('id_type', document.getElementById('id-type').value);
      form.append('id_last4', document.getElementById('id-last4').value.trim());
      try { await callForm(`/v1/me/registrations/${id}/id-document`, form); msg.textContent = 'Uploaded.'; } catch (e) { msg.textContent = e.message; }
    });
    on('r-submit', async () => { const msg = document.getElementById('r-msg'); try { await call(`/v1/me/registrations/${id}/submit`, { method: 'POST' }); await renderJoin(); } catch (e) { msg.textContent = e.message; } });
    return;
  }

  if (registration.status === 'submitted') {
    try {
      const terms = await call('/v1/me/payment-terms');
      document.getElementById('p-terms').textContent = terms.text || '';
      window.__paymentTerms = terms;
    } catch (e) { document.getElementById('p-terms').textContent = e.message; }
    const amountInput = document.getElementById('p-amount');
    document.querySelectorAll('[data-join-amount]').forEach((el) => {
      el.onclick = () => {
        document.querySelectorAll('[data-join-amount]').forEach((x) => x.classList.toggle('is-on', x === el));
        const paise = Number(el.dataset.joinAmount);
        if (amountInput) amountInput.value = String(Math.round(paise / 100));
        document.querySelector('#p-pay span').textContent = `Pay ${money(paise)} with Razorpay`;
      };
    });
    on('p-pay', async () => {
      const msg = document.getElementById('p-msg');
      const terms = window.__paymentTerms;
      if (!terms) { msg.textContent = 'The payment terms did not load.'; return; }
      if (!document.getElementById('p-accept').checked) { msg.textContent = 'Tick the non-refundable term first.'; return; }
      const amount = Math.round(Number(document.getElementById('p-amount').value || 0) * 100);
      try {
        const order = await call('/v1/me/payment-orders', { method: 'POST', body: { purpose: 'joining', amount_paise: amount, accept_non_refundable: true, text_version: terms.version } });
        if (order.mode === 'dry_run') { msg.textContent = 'Dry run: payments are not live yet, so no money can be taken.'; return; }
        await openCheckout(order);
        msg.textContent = 'Payment window opened. It updates here once the receipt is made.';
      } catch (e) { msg.textContent = e.message; }
    });
    on('p-refresh', async () => { await renderJoin(); });
    return;
  }

  if (registration.status === 'admitted') {
    on('b-confirm', async () => {
      const msg = document.getElementById('b-msg');
      const button = document.getElementById('b-confirm');
      const pick = document.querySelector('#b-list input[name=batch]:checked');
      if (!pick) { msg.textContent = 'Pick a batch first.'; return; }
      const label = pick.closest('label')?.querySelector('b')?.textContent || 'Your batch';
      button.disabled = true;
      msg.textContent = '';
      try {
        const out = await call('/v1/me/batch-choices', { method: 'POST', body: { batch_id: pick.value, course_id: pick.dataset.course } });
        // Drawn again: a course with its batch leaves the list, another course's batches stay to be chosen.
        await renderJoin([], { text: out.state === 'recorded_dry_run' ? `${label}: recorded. The centre confirms the seat.` : `${label}: confirmed.` });
      } catch (e) {
        // A batch that filled up, or a course already chosen elsewhere: the list is read again.
        if (['BATCH_FULL', 'ALREADY_CHOSEN'].includes(e.code)) { await renderJoin([], { text: e.message, bad: true }); return; }
        button.disabled = false;
        msg.textContent = e.message;
      }
    });
  }
}
async function renderRewards() {
  const [referral, proofs, payout, coins] = await Promise.all([
    safeCall('/v1/me/referral'), safeCall('/v1/me/placement-proofs'),
    safeCall('/v1/me/payout-account'), safeCall('/v1/me/coins'),
  ]);
  if (current !== 'rewards') return; // left for another screen while this one loaded
  const r = referral || {};
  const counts = r.referrals || {};
  const account = payout?.account || null;
  const items = r.items || [];
  const cashSent = Number(counts.rewarded || 0) * Number(r.reward_paise || 0);
  const friends = Number(counts.joined || items.length || 0);
  const proofRows = (proofs?.proofs || []).map((p) => `<div class="row"><span class="grow"><span class="t">${escape(p.company_name)} · ${escape(p.role)}</span><span class="s">${escape(money(p.salary_paise))}/month · ${escape(serverText(p.status))}</span></span></div>`).join('');
  const friendRows = items.map((i) => `<tr><td>${escape(i.friend_phone_masked || 'Friend')}</td><td>—</td><td><span class="pill ${i.status === 'rewarded' ? 'good' : ''}">${escape(serverText(i.status))}</span></td><td>${i.reward ? `${escape(money(i.reward.amount_paise))} ${escape(serverText(i.reward.status))}` : 'When the full fee is paid'}</td></tr>`).join('');

  view(shell('Rewards', '',
    `<section class="w-hero" data-region="summary"><div class="stats">
      <div class="stat"><b>${escape(coins?.balance ?? 0)}</b><span>Coins · ${escape(coins?.level_name || 'Bronze')}</span></div>
      <div class="stat"><b>${escape(money(cashSent))}</b><span>Referral cash sent</span></div>
      <div class="stat"><b>${escape(friends)}</b><span>Friends</span></div>
    </div><div class="w-last">
      <span class="cap muted">Your code</span><br><span class="mono" style="font-size:22px;letter-spacing:.06em">${escape(r.code || '—')}</span> <span class="muted sm">${escape(r.link || '')}</span>
      <div class="hstack" style="margin-top:10px">
        <button class="btn btn-outline btn-sm" id="rw-copy"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M8 8h12v12H8zM4 16V4h12"></path></svg><span>Copy link</span></button>
        <a class="btn btn-whatsapp btn-sm" target="_blank" rel="noopener" href="https://wa.me/?text=${encodeURIComponent(`Join RVM with my code ${r.code || ''}: ${r.link || ''}`)}"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 5h16v11H9l-5 4z"></path></svg><span>Share on WhatsApp</span></a>
      </div>
    </div></section>
    <div class="w-split">
      <div class="w-wide">
        <div class="card"><div class="stack">
          <h3 class="h3">Got a job? Get ₹1,000 cash back.</h3>
          <p class="p sm muted">Upload your offer or joining letter. Verified within 14 days, then paid to your UPI.</p>
          <button class="btn btn-primary btn-md" id="rw-proof"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 16V4M7 9l5-5 5 5M4 20h16"></path></svg><span>Upload placement proof</span></button>
          ${proofRows || ''}
        </div></div>
        <div class="card" id="proof-form" hidden><div class="stack">
          <div class="grid2">
            <label class="field"><span>Company</span><input id="pf-company" class="input" /></label>
            <label class="field"><span>Job role</span><input id="pf-role" class="input" /></label>
            <label class="field"><span>Salary a month (₹)</span><input id="pf-salary" class="input" inputmode="numeric" /></label>
            <label class="field"><span>Joining date</span><input id="pf-date" class="input" type="date" /></label>
          </div>
          <label class="field"><span>Offer or joining letter (photo or PDF, max 5 MB)</span><input id="pf-file" class="input" type="file" accept="image/jpeg,image/png,application/pdf" /></label>
          <button class="btn btn-primary btn-md" id="pf-send">Send proof</button><p id="pf-msg" class="errline"></p>
        </div></div>
        <h2 class="h3">Your friends</h2>
        <div class="w-scroll"><table class="w-table"><thead><tr><th>Friend</th><th>Course</th><th>Status</th><th>Your cash</th></tr></thead><tbody>${friendRows || '<tr><td colspan="4"><span class="cap muted">No friend yet. Share your code.</span></td></tr>'}</tbody></table></div>
      </div>
      <aside class="w-panel">
        <h2 class="h3">Coins</h2>
        <div class="card tight">
          <div class="earn"><span class="ic"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21c-4 0-7-2.7-7-6.5 0-3 2-5 3.5-6.5.3 2 1.3 3 2.5 3.5C11 8 12 5 14.5 3c.3 3 4.5 5.5 4.5 11 0 4-3 7-7 7z"></path></svg></span><span class="grow"><span class="t">Quiz of the day</span><span class="s">Every day</span></span><span class="plus">+10</span></div>
          <div class="earn"><span class="ic"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"></path></svg></span><span class="grow"><span class="t">Best answer</span><span class="s">Community</span></span><span class="plus">+25</span></div>
          <div class="earn"><span class="ic"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12l5 5L20 6"></path></svg></span><span class="grow"><span class="t">Full week in class</span><span class="s">Mon to Sat</span></span><span class="plus">+20</span></div>
          <div class="earn"><span class="ic"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 11h16v10H4zM3 7h18v4H3zM12 7v14M12 7c-1.5-3-5-3.5-5-1.5S10 7 12 7zM12 7c1.5-3 5-3.5 5-1.5S14 7 12 7z"></path></svg></span><span class="grow"><span class="t">Friend joins</span><span class="s">With your code</span></span><span class="plus">+100</span></div>
        </div>
        <div class="card note"><p class="p sm"><b>Coins are points, not money.</b> They never pay fees and cannot be cashed.</p></div>
        <div class="card tight"><button class="row" id="rw-upi"><span class="ic"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 4h11M7 9h11M7 4c6 0 8 1.5 8 5s-3 5-8 5l8 7"></path></svg></span><span class="grow"><span class="t">UPI for cash rewards</span><span class="s">${account ? `${escape(account.holder_name)} · ${escape(serverText(account.kind))} · ••••${escape(account.last4)}` : 'Not set yet'}</span></span><span class="end"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"></path></svg></span></button></div>
        <div class="card" id="upi-form" hidden><div class="stack">
          <label class="field"><span>Kind</span><select id="pa-kind" class="input"><option value="upi">UPI</option><option value="bank">Bank account</option></select></label>
          <label class="field"><span>Holder name</span><input id="pa-holder" class="input" value="${escape(account?.holder_name || '')}" /></label>
          <label class="field" id="pa-upi-field"><span>UPI ID</span><input id="pa-upi" class="input" placeholder="name@bank" /></label>
          <label class="field" id="pa-bank-field" style="display:none"><span>Account number</span><input id="pa-number" class="input" inputmode="numeric" /></label>
          <label class="field" id="pa-ifsc-field" style="display:none"><span>IFSC</span><input id="pa-ifsc" class="input" /></label>
          <button class="btn btn-primary btn-md" id="pa-save">Save account</button><p id="pa-msg" class="errline"></p>
        </div></div>
      </aside>
    </div>`));
  wire();
  on('rw-copy', async () => {
    try { await navigator.clipboard.writeText(r.link || r.code || ''); document.getElementById('rw-copy').querySelector('span').textContent = 'Copied'; }
    catch { /* Clipboard blocked; the link is on the page. */ }
  });
  on('rw-proof', () => { const f = document.getElementById('proof-form'); if (f) { f.hidden = false; f.scrollIntoView?.({ block: 'start' }); } });
  on('rw-upi', () => { const f = document.getElementById('upi-form'); if (f) { f.hidden = false; f.scrollIntoView?.({ block: 'start' }); } });
  on('pf-send', async () => {
    const msg = document.getElementById('pf-msg');
    const file = document.getElementById('pf-file').files[0];
    if (!file) { msg.textContent = 'Choose the letter first.'; return; }
    const form = new FormData();
    form.append('company_name', document.getElementById('pf-company').value.trim());
    form.append('role', document.getElementById('pf-role').value.trim());
    form.append('salary_paise', String(Math.round(Number(document.getElementById('pf-salary').value || 0) * 100)));
    form.append('joining_date', document.getElementById('pf-date').value);
    form.append('file', file);
    try { await callForm('/v1/me/placement-proofs', form); await renderRewards(); }
    catch (e) { msg.textContent = e.message; }
  });
  const kind = document.getElementById('pa-kind');
  if (kind) kind.onchange = () => {
    const upi = kind.value === 'upi';
    document.getElementById('pa-upi-field').style.display = upi ? '' : 'none';
    document.getElementById('pa-bank-field').style.display = upi ? 'none' : '';
    document.getElementById('pa-ifsc-field').style.display = upi ? 'none' : '';
  };
  on('pa-save', async () => {
    const msg = document.getElementById('pa-msg');
    const upi = kind.value === 'upi';
    const body = upi
      ? { kind: 'upi', upi_id: document.getElementById('pa-upi').value.trim(), holder_name: document.getElementById('pa-holder').value.trim() }
      : { kind: 'bank', account_number: document.getElementById('pa-number').value.trim(), ifsc: document.getElementById('pa-ifsc').value.trim().toUpperCase(), holder_name: document.getElementById('pa-holder').value.trim() };
    try { await call('/v1/me/payout-account', { method: 'PUT', body }); await renderRewards(); }
    catch (e) { msg.textContent = e.message; }
  });
  if (scrollTarget === 'coins') { scrollTarget = null; }
}
// ── Videos (web.student_video_player) ─────────────────────────────────────
let playbackTimer = null;
let playbackElapsed = null;
let playbackSession = null;
let heartbeatTimer = null;
let currentVideoId = null;
// The own-stream player is re-opening its playback: a beat answering for the old one is ignored.
let playbackBusy = false;
let playerVisible = null;
document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible' && playerVisible) playerVisible(); });

function showPlaybackEnded(reason) {
  const host = document.getElementById('player');
  if (!host) return;
  const id = currentVideoId;
  host.innerHTML = `<div class="w-split"><div class="w-wide"><div class="player"><span class="wm" style="left:58%;top:10%">${escape(account?.name || '')}</span><span class="wm" style="left:6%;top:62%">${escape(account?.name || '')}</span><span class="wm" style="left:30%;top:86%">${escape(account?.name || '')}</span><span class="sm" style="font-weight:600">${escape(reason)}</span></div></div><aside class="w-panel"><h2 class="h3">You have watched this</h2><p class="p sm">Your centre can give one more view if you need it for a test.</p>${id ? '<button class="btn btn-primary btn-md btn-block" id="extra-view">Ask for one more view</button><p id="extra-msg" class="errline"></p>' : ''}<button class="btn btn-outline btn-md btn-block" data-screen="learn">Back to videos</button></aside></div>`;
  wire();
  const ask = document.getElementById('extra-view');
  if (ask) ask.onclick = async () => {
    const msg = document.getElementById('extra-msg');
    try {
      await call(`/v1/videos/${id}/extra-view-requests`, { method: 'POST', body: { reason: 'The view ran out in the web player.' } });
      ask.disabled = true;
      msg.textContent = 'Asked. Your centre will answer.';
    } catch (err) { msg.textContent = err.message; }
  };
}

/** The video's picture (0.44.0) behind the play mark, when it has one. */
const thumbImg = (v) => (v?.thumbnail_url ? `<img src="${escape(v.thumbnail_url)}" alt="" loading="lazy" decoding="async" referrerpolicy="no-referrer">` : '');

function videoRow(v, label) {
  return `<button type="button" class="vid" data-action="video" data-id="${escape(v.id)}"><span class="th">${videoThumb(v)}</span><span class="grow"><span class="t">${escape(v.title)}</span><span class="s">${escape(label || videoState(v).label)}</span></span></button>`;
}

// ── The video library's rules (student_app #121, KP 5 Dec 2026) ───────────
// The same words as the Android app (mobile/lib/features/modules/video_library.dart): a video's state for its pill,
// why a locked video does not play, where I stopped, and the groups by course and module. The server decides every
// rule (views, access, locks); these only say it plainly.
const VIDEO_LOCKS = {
  FEE_PENDING: ['Opens when fees are paid', 'Clear your fees to watch this.'],
  NOT_YOUR_COURSE: ['Not in your course', 'This video is for another course.'],
  ACCESS_ENDED: ['Access ended', 'Your access to this video has ended.'],
  NO_VIEWS_LEFT: ['No views left', 'No views are left for this video.'],
  NOT_LINKED: ['Link your account', 'Link your account to your admission first.'],
};
const ICON_LOCK = '<svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3"></path></svg>';
const ICON_PLAY_SM = '<svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 4l13 8-13 8z"></path></svg>';
const videoViews = (v) => Number(v?.views_left ?? 0) || 0;
const videoPlayable = (v) => !v?.locked_reason && videoViews(v) > 0;
const videoNeedsView = (v) => v?.locked_reason === 'NO_VIEWS_LEFT' || (!v?.locked_reason && videoViews(v) <= 0);
const videoLockLine = (code) => VIDEO_LOCKS[code]?.[1] || 'This video is locked.';
function videoState(v) {
  const lock = v?.locked_reason || (videoViews(v) <= 0 ? 'NO_VIEWS_LEFT' : null);
  if (lock) return { label: VIDEO_LOCKS[lock]?.[0] || 'Locked', tone: lock === 'FEE_PENDING' || lock === 'NO_VIEWS_LEFT' ? 'badp' : '' };
  const n = videoViews(v);
  return { label: `${n} view${n === 1 ? '' : 's'} left`, tone: 'good' };
}
/** How far I got, 0 to 1, or null before a start (or when the length is not known). */
function videoProgress(v) {
  const at = Number(v?.last_position_s);
  const length = Number(v?.duration_s);
  if (v?.last_position_s == null || !Number.isFinite(at) || !(length > 0)) return null;
  return Math.min(1, Math.max(0, at / length));
}
function videoClock(seconds) {
  const s = Math.max(0, Math.floor(Number(seconds) || 0));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = String(s % 60).padStart(2, '0');
  return h ? `${h}:${String(m).padStart(2, '0')}:${sec}` : `${m}:${sec}`;
}
function videoLength(seconds) {
  const n = Number(seconds || 0);
  if (!n) return '—';
  return n >= 3600 ? `${Math.round(n / 360) / 10} h` : `${Math.max(1, Math.round(n / 60))} min`;
}
const videoCourse = (v) => v?.course?.name || (v?.kind === 'class_recording' ? 'Class recordings' : 'Other videos');
const videoModule = (v) => String(v?.module_name || '').trim() || 'More videos';
const videoHaystack = (v) => [v?.title, v?.course?.name, v?.module_name, v?.description].filter(Boolean).join(' ').toLowerCase();
/** Courses, then modules, in the order the server first lists them; each keeps the server's order of its videos. */
function videoGroups(list) {
  const courses = new Map();
  for (const v of list) {
    const modules = courses.get(videoCourse(v)) || new Map();
    courses.set(videoCourse(v), modules);
    modules.set(videoModule(v), [...(modules.get(videoModule(v)) || []), v]);
  }
  return [...courses].map(([course, modules]) => ({ course, modules: [...modules].map(([module, videos]) => ({ module, videos })) }));
}
/** The picture, the play mark (a lock when it cannot play) and, once started, how far I got along its foot. */
function videoThumb(v) {
  const p = videoProgress(v);
  return `${thumbImg(v)}${videoPlayable(v) ? ICON_PLAY_SM : ICON_LOCK}${p ? `<b class="vprog" style="width:${Math.round(p * 100)}%"></b>` : ''}`;
}
/** The Learn search: every word somewhere in the title, course, module or description; empty groups hide. */
function filterVideos(text) {
  const words = String(text || '').toLowerCase().split(' ').map((w) => w.trim()).filter(Boolean);
  let shown = 0;
  const groups = new Set();
  document.querySelectorAll('#vid-table tr[data-vq]').forEach((tr) => {
    const ok = words.every((w) => tr.dataset.vq.includes(w));
    tr.hidden = !ok;
    if (ok) { shown += 1; groups.add(tr.dataset.g); }
  });
  document.querySelectorAll('#vid-table tr[data-grp]').forEach((tr) => { tr.hidden = !groups.has(tr.dataset.grp); });
  const none = document.getElementById('vid-none');
  if (none) {
    none.hidden = shown > 0;
    none.querySelector('span').textContent = `No video matches "${String(text || '').trim()}". Try another word.`;
  }
  const resume = document.getElementById('vcont');
  if (resume) resume.hidden = words.length > 0;
  const head = document.getElementById('vid-head');
  if (head) head.textContent = words.length ? `${shown} video${shown === 1 ? '' : 's'} found` : 'All videos';
}
/** Beside the player: the views left and the access end and, on the last view, the one-more-view request. */
function playerFacts(session, item) {
  const left = Number(session?.views_left ?? 1);
  const id = currentVideoId || item?.id;
  const facts = [`Views left: ${session?.views_left ?? '—'}`, item?.access_ends_on ? `Open till ${feedbackDate(item.access_ends_on)}` : ''].filter(Boolean).join(' · ');
  return `<p class="p sm">${escape(facts)}</p>${left <= 0 && id ? `<div class="card note"><p class="p sm">This is your last view of this video. Need it again for a test? Ask your centre for one more.</p></div><button class="btn btn-outline btn-md btn-block" data-action="extra-view" data-id="${escape(id)}">Ask for one more view</button>` : ''}`;
}
/** Asks the centre for one more view of a video (#185's desk decides it). An open request already counts as asked. */
async function askExtraView(button, id, reason = 'I need one more view.') {
  if (!id || !button) return;
  button.disabled = true;
  try {
    await call(`/v1/videos/${encodeURIComponent(id)}/extra-view-requests`, { method: 'POST', body: { reason } });
    button.textContent = 'Asked. Your centre will answer.';
    toast('Asked your centre. They will answer.');
  } catch (e) {
    if (e.code === 'REQUEST_OPEN') { button.textContent = 'Already asked. Your centre will answer.'; return; }
    button.disabled = false;
    toast(e.message, 'bad');
  }
}

async function openVideo(videoId, start = false, knownTitle = '') {
  currentVideoId = videoId;
  if (!start) {
    const library = await safeCall('/v1/me/videos');
    const list = library?.videos || [];
    const at = list.findIndex((v) => v.id === videoId);
    const video = at >= 0 ? list[at] : null;
    const next = at >= 0 ? list.slice(at + 1, at + 3) : [];
    const views = videoViews(video);
    const locked = video?.locked_reason;
    const playable = video ? videoPlayable(video) : false;
    const state = videoState(video);
    const p = videoProgress(video);
    const stoppedAt = Number(video?.last_position_s || 0) > 0 && p !== null && p < 0.95 ? video.last_position_s : null;
    const caption = video ? [videoCourse(video), video.module_name, video.duration_s ? videoLength(video.duration_s) : ''].filter(Boolean).join(' · ') : '';
    // The video's page (student_app #121): the view rules in plain words before anything is spent, my feedback and
    // RVM's reply (no view needed to read them), and the one main action: Start, Pay, or Ask for one more view.
    const rules = video ? `<div class="card stack" id="vrules"><h2 class="h3">How this video plays</h2><span class="pill ${state.tone}">${escape(state.label)}</span>
        ${!locked && views > 0 ? `<p class="p sm">You have ${views} view${views === 1 ? '' : 's'} left. A view is used once 5% has played.</p>` : ''}
        ${video.access_ends_on ? `<p class="p sm">Open till ${escape(feedbackDate(video.access_ends_on))}.</p>` : ''}
        ${stoppedAt !== null ? `<p class="p sm">You stopped at ${escape(videoClock(stoppedAt))}. Playing carries on from there.</p>` : ''}
        ${!locked && views > 0 ? '<p class="p sm">If the tab closes, carry on within 60 minutes without using another view.</p>' : ''}
        ${locked || views <= 0 ? `<div class="card note"><p class="p sm">${escape(videoLockLine(locked || 'NO_VIEWS_LEFT'))}</p></div>` : ''}
        ${videoNeedsView(video) ? '<p class="p sm">Need it again for a test? Ask your centre for one more view.</p>' : ''}</div>` : '';
    const action = playable
      ? `<button class="btn btn-primary btn-lg btn-block" id="video-start">${ICON_PLAY_SM}<span>${stoppedAt !== null ? 'Carry on watching' : 'Start'} · uses my ${views === 1 ? '1 view' : 'next view'}</span></button>`
      : locked === 'FEE_PENDING'
        ? '<button class="btn btn-primary btn-lg btn-block" data-screen="fees">Pay fees</button>'
        : video && videoNeedsView(video)
          ? `<button class="btn btn-primary btn-lg btn-block" data-action="extra-view" data-id="${escape(video.id)}">Ask for one more view</button>`
          : '';
    view(shell(video?.title || 'Video',
      `<button class="btn btn-outline btn-sm" data-screen="learn"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 12H5M11 6l-6 6 6 6"></path></svg><span>Back to videos</span></button>`,
      `<div class="w-split"><div class="w-wide">
        <div class="player">${video?.thumbnail_url ? `<img class="pv-poster" src="${escape(video.thumbnail_url)}" alt="" decoding="async" referrerpolicy="no-referrer">` : ''}<span class="play" style="position:relative;transform:none;width:64px;height:64px;border-radius:999px;background:var(--gradient-primary);color:var(--color-on-primary);display:flex;align-items:center;justify-content:center">${playable ? '<svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 4l13 8-13 8z"></path></svg>' : ICON_LOCK}</span>${p ? `<b class="vprog" style="width:${Math.round(p * 100)}%"></b>` : ''}</div>
        <p class="cap">${escape(caption || 'Course video')}</p>
        ${video?.description ? `<p class="p sm">${escape(video.description)}</p>` : ''}
        ${rules}
        <div id="vfb"></div>
        <h2 class="h3">Up next</h2>
        <div class="card tight">${next.map((v) => videoRow(v)).join('') || '<p class="p sm muted" style="padding:8px">No other videos.</p>'}</div>
      </div><aside class="w-panel">
        <h2 class="h3">${playable ? 'Ready to play' : 'Not playable now'}</h2>
        <p class="p sm">${playable ? 'Your view counts after the first 5% is watched. If the tab closes, carry on within 60 minutes without losing it.' : escape(videoLockLine(locked || 'NO_VIEWS_LEFT'))}</p>
        ${action}
        <button class="btn btn-outline btn-md btn-block" data-screen="learn">Back to videos</button>
      </aside></div>`));
    wire();
    on('video-start', () => openVideo(videoId, true, video?.title || ''));
    // My feedback and RVM's reply, readable before playing (shown only once I have opened the video).
    mountFeedback(videoId);
    return;
  }

  view(shell(knownTitle || 'Video',
    `<button class="btn btn-outline btn-sm" data-screen="learn"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 12H5M11 6l-6 6 6 6"></path></svg><span>Back to videos</span></button>`,
    '<div id="player"><div class="card"><p class="p sm muted">Opening…</p></div></div>'));
  wire();
  const host = document.getElementById('player');
  try {
    const [session, library] = await Promise.all([
      call('/v1/playback/sessions', { method: 'POST', body: { video_id: videoId } }),
      safeCall('/v1/me/videos'),
    ]);
    const list = library?.videos || [];
    const at = list.findIndex((v) => v.id === videoId);
    const next = at >= 0 ? list.slice(at + 1, at + 3) : [];
    const nextCard = `<h2 class="h3">Up next</h2><div class="card tight">${next.map((v) => videoRow(v)).join('') || '<p class="p sm muted" style="padding:8px">No other videos.</p>'}</div>`;
    playbackSession = session;
    playbackElapsed = Date.now();

    if (session.provider === 'vdocipher') {
      const query = new URLSearchParams({ otp: session.otp || '', playbackInfo: session.playback_info || '' });
      host.innerHTML = `<div class="w-split"><div class="w-wide"><div class="player"><iframe id="player-video" src="https://player.vdocipher.com/v2/?${query.toString()}" title="Video" allow="encrypted-media; fullscreen" allowfullscreen style="border:0;width:100%;height:100%;border-radius:inherit"></iframe></div><p class="cap" id="player-message"></p><div id="vfb"></div>${nextCard}</div><aside class="w-panel"><h2 class="h3">View in use</h2><p class="p sm">Opening this video in another tab or browser stops this one. Screen recording shows only the watermark.</p>${playerFacts(session, at >= 0 ? list[at] : null)}<button class="btn btn-outline btn-md btn-block" data-screen="learn">Back to videos</button></aside></div>`;
      wire();
      mountFeedback(videoId);
      const iframe = document.getElementById('player-video');
      try {
        await loadScript('https://player.vdocipher.com/v2/api.js');
        const player = window.VdoPlayer?.getInstance(iframe);
        const playerVideo = player?.video;
        if (playerVideo) {
          if (session.last_position_s) { try { playerVideo.currentTime = session.last_position_s; } catch { /* The player seeks when ready. */ } }
          playerVideo.addEventListener('ended', () => { endPlayback(session.session_id); showPlaybackEnded('This view has been used.'); });
          playerVideo.addEventListener('error', () => { stopPlayback(); showPlaybackEnded('This playback has ended. Open the video again.'); });
          startHeartbeat(session, () => Math.floor(playerVideo.currentTime || 0), () => { try { playerVideo.pause(); } catch { /* Already stopped. */ } });
          return;
        }
      } catch { /* The iframe still plays; heartbeats keep it open. */ }
      startHeartbeat(session);
      return;
    }

    if (session.provider !== 'self') {
      host.innerHTML = `<div class="card"><div class="stack"><h2 class="h3">Open this video in the app</h2><p class="p sm muted">This recording needs the Android app's protected player.</p><button class="btn btn-primary btn-md" data-screen="learn">Back to videos</button></div></div>`;
      wire();
      return;
    }
    mountSelfPlayer(host, session, videoId, nextCard, at >= 0 ? list[at] : null);
  } catch (e) {
    if (e.code === 'NO_VIEWS_LEFT') {
      showPlaybackEnded('View used');
      return;
    }
    host.innerHTML = `<div class="card"><div class="stack"><h2 class="h3">Could not open this video</h2><p class="p sm muted">${escape(e.message)}</p><button class="btn btn-primary btn-md" data-screen="learn">Back to videos</button></div></div>`;
    wire();
  }
}
// "Your feedback" under the video (contract 0.45.0, KP 4 Dec 2026): 1 to 5 stars and an optional comment of at most
// 500 characters, one per video and editable, and RVM's reply with its date. Private to RVM staff: no other student
// sees it. Mounted once the playback has started, so the server knows the video was opened. A server without
// feedback yet (503), or any failed read, shows nothing: the player never depends on it.
const FEEDBACK_MAX = 500;
const STAR = (on) => `<svg aria-hidden="true" width="28" height="28" viewBox="0 0 24 24" fill="${on ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><path d="M12 3.5l2.6 5.3 5.9.9-4.3 4.1 1 5.8L12 16.9l-5.2 2.7 1-5.8-4.3-4.1 5.9-.9z"></path></svg>`;
const feedbackDate = (iso) => { const d = new Date(iso); return Number.isNaN(d.getTime()) ? '' : d.toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' }); };

async function mountFeedback(videoId) {
  const host = document.getElementById('vfb');
  if (!host || !videoId) return;
  let mine;
  try { mine = await call(`/v1/videos/${encodeURIComponent(videoId)}/feedback`); } catch { return; }
  if (document.getElementById('vfb') !== host) return; // the student has moved on
  const saved = mine?.feedback || null;
  if (!mine?.can_give && !saved) return;
  drawFeedback(host, videoId, saved, !saved);
}

function drawFeedback(host, videoId, saved, editing) {
  let rating = saved?.rating || 0;
  const reply = saved?.reply && String(saved.reply).trim()
    ? `<div class="vfb-reply" id="vfb-reply"><p class="cap"><strong>Reply from RVM</strong>${saved.replied_at ? ` · ${escape(feedbackDate(saved.replied_at))}` : ''}</p><p class="p sm">${escape(saved.reply)}</p></div>`
    : '';
  const head = '<h2 class="h3" id="vfb-h">Your feedback</h2><p class="cap">Only RVM sees it. Other students do not.</p>';
  if (!editing && saved) {
    host.innerHTML = `<section class="card stack vfb" aria-labelledby="vfb-h">${head}
      <div class="vfb-stars" role="img" aria-label="${saved.rating} of 5 stars">${[1, 2, 3, 4, 5].map((n) => `<span class="vfb-star${n <= saved.rating ? ' on' : ''}">${STAR(n <= saved.rating)}</span>`).join('')}</div>
      ${saved.comment ? `<p class="p sm" id="vfb-said">${escape(saved.comment)}</p>` : ''}
      <div class="vfb-foot"><span class="cap">Saved${saved.updated_at ? ` · ${escape(feedbackDate(saved.updated_at))}` : ''}</span><button class="btn btn-outline btn-sm" type="button" id="vfb-edit">Edit</button></div>
      ${reply}</section>`;
    on('vfb-edit', () => drawFeedback(host, videoId, saved, true));
    return;
  }
  host.innerHTML = `<section class="card stack vfb" aria-labelledby="vfb-h">${head}
    <div class="vfb-stars" role="group" aria-label="Your rating">${[1, 2, 3, 4, 5].map((n) => `<button type="button" class="vfb-star" data-star="${n}" aria-label="${n === 1 ? '1 star' : `${n} stars`}" aria-pressed="false">${STAR(false)}</button>`).join('')}</div>
    <label class="field"><span>Comment (optional)</span><textarea id="vfb-comment" class="input area" rows="3" maxlength="${FEEDBACK_MAX}" placeholder="What helped, or what should change?"></textarea></label>
    <div class="vfb-foot"><span class="cap" id="vfb-count" aria-live="polite">0 / ${FEEDBACK_MAX}</span><span class="vfb-act">${saved ? '<button class="btn btn-outline btn-sm" type="button" id="vfb-cancel">Cancel</button>' : ''}<button class="btn btn-primary btn-sm" type="button" id="vfb-save" disabled>Save</button></span></div>
    <p class="cap" id="vfb-msg" role="status"></p>
    ${reply}</section>`;
  const box = document.getElementById('vfb-comment');
  const count = document.getElementById('vfb-count');
  const save = document.getElementById('vfb-save');
  const msg = document.getElementById('vfb-msg');
  const stars = [...host.querySelectorAll('[data-star]')];
  const paint = () => {
    stars.forEach((b) => { const n = Number(b.dataset.star); b.classList.toggle('on', n <= rating); b.setAttribute('aria-pressed', String(n <= rating)); b.innerHTML = STAR(n <= rating); });
    save.disabled = rating < 1;
  };
  box.value = saved?.comment || '';
  count.textContent = `${box.value.length} / ${FEEDBACK_MAX}`;
  box.oninput = () => { count.textContent = `${box.value.length} / ${FEEDBACK_MAX}`; };
  stars.forEach((b) => { b.onclick = () => { rating = Number(b.dataset.star); paint(); }; });
  paint();
  on('vfb-cancel', () => drawFeedback(host, videoId, saved, false));
  save.onclick = async () => {
    if (rating < 1) return;
    save.disabled = true;
    msg.textContent = 'Saving…';
    const comment = box.value.trim();
    try {
      const out = await call(`/v1/videos/${encodeURIComponent(videoId)}/feedback`, { method: 'PUT', body: { rating, comment: comment || null } });
      drawFeedback(host, videoId, out?.feedback || { rating, comment: comment || null }, false);
      const done = document.querySelector('#vfb .vfb-foot .cap');
      if (done) done.textContent = 'Thank you. Feedback saved.';
    } catch (e) {
      msg.textContent = e.code === 'NOT_WATCHED' ? 'Watch the video first, then give your feedback.' : (e.message || 'Could not save. Try again.');
      save.disabled = false;
    }
  };
}

// RVM's own stream (#85), and since 3 Dec 2026 Cloudflare R2 (KP): `stream_url` may be a time-limited storage link.
// A link that lapses (a long pause) or a dropped connection must not end the lesson. The player asks the server
// whether this playback is still open, opens it again (inside the resume window that spends no view) and carries on
// from the same second. A playback the server ended on purpose (opened somewhere else, stopped by the centre) is
// never opened again. At most RECOVER_MAX recoveries in RECOVER_WINDOW_MS, then the student is told.
const RECOVER_MAX = 4;
const RECOVER_WINDOW_MS = 10 * 60 * 1000;
// Buffering this long while meant to be playing is treated like a dropped link.
const STALL_MS = 25000;
const ICON_PLAY = '<svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 4l13 8-13 8z"></path></svg>';
const ICON_PAUSE = '<svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M8 5v14M16 5v14"></path></svg>';
const ICON_FULL = '<svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5"></path></svg>';
const ICON_SHRINK = '<svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 4v5H4M15 4v5h5M9 20v-5H4M15 20v-5h5"></path></svg>';

// Captions (contract 0.48.0, student_app #123): a playback of an own video may carry WebVTT captions, English and
// Hindi, English first. The page draws them over the picture, above the control strip, so they look the same in full
// screen and never sit under the controls. CC (or the C key) goes Off, then each language, then Off again; the choice
// is kept on this browser. Older servers send no captions, and then there is no CC button.
const CC_KEY = 'student.cc';
let captionUrls = [];

function releaseCaptions() {
  captionUrls.forEach((url) => URL.revokeObjectURL(url));
  captionUrls = [];
}

function playbackCaptions(session) {
  const list = Array.isArray(session?.captions) ? session.captions : [];
  return list.filter((c) => c && typeof c.lang === 'string' && typeof c.vtt === 'string' && c.vtt.startsWith('WEBVTT')).slice(0, 2);
}

function savedCaptions(list) {
  let saved = null;
  try { saved = localStorage.getItem(CC_KEY); } catch { /* Storage blocked: captions start off. */ }
  return list.some((c) => c.lang === saved) ? saved : 'off';
}

function mountCaptions(video, list) {
  const out = document.getElementById('pv-cc');
  const btn = document.getElementById('pv-cc-btn');
  if (!out || !btn || !list.length) return () => {};
  releaseCaptions();
  const tracks = list.map((c) => {
    const el = document.createElement('track');
    el.kind = 'captions';
    el.srclang = c.lang;
    el.label = c.label || c.lang;
    const url = URL.createObjectURL(new Blob([c.vtt], { type: 'text/vtt' }));
    captionUrls.push(url);
    el.src = url;
    video.appendChild(el);
    return el;
  });
  let choice = savedCaptions(list);
  const draw = () => {
    if (!document.getElementById('pv-cc')) return;
    const at = tracks.find((t) => t.srclang === choice);
    const cues = at?.track?.activeCues ? [...at.track.activeCues] : [];
    out.replaceChildren(...cues.map((cue) => {
      const line = document.createElement('span');
      // The browser's own reading of the cue: text with only <i>, <b>, <u>, never markup from the file as HTML.
      if (typeof cue.getCueAsHTML === 'function') line.append(cue.getCueAsHTML()); else line.textContent = cue.text || '';
      return line;
    }));
    out.hidden = !cues.length;
  };
  const apply = () => {
    // Hidden, not showing: the browser reads the cues and the page draws them.
    tracks.forEach((t) => { if (t.track) t.track.mode = t.srclang === choice ? 'hidden' : 'disabled'; });
    const on = choice !== 'off';
    const label = on ? (list.find((c) => c.lang === choice)?.label || choice) : '';
    btn.classList.toggle('is-on', on);
    btn.setAttribute('aria-pressed', String(on));
    btn.setAttribute('aria-label', on ? `Captions: ${label}. Press to change.` : 'Captions off. Press to show captions.');
    btn.title = on ? `Captions: ${label}` : 'Captions off';
    btn.innerHTML = `<span>CC</span>${on && list.length > 1 ? `<small>${escape(choice.toUpperCase())}</small>` : ''}`;
    draw();
  };
  tracks.forEach((t) => t.track?.addEventListener('cuechange', draw));
  // A re-opened playback keeps the tracks; the browser may reset a track's mode with the new file.
  video.addEventListener('loadedmetadata', apply);
  apply();
  return () => {
    const order = ['off', ...list.map((c) => c.lang)];
    choice = order[(order.indexOf(choice) + 1) % order.length];
    try { localStorage.setItem(CC_KEY, choice); } catch { /* Not kept on this browser; it still changes now. */ }
    apply();
  };
}

function clockText(s) {
  const n = Math.max(0, Math.floor(Number(s) || 0));
  const h = Math.floor(n / 3600);
  const m = Math.floor((n % 3600) / 60);
  const sec = String(n % 60).padStart(2, '0');
  return h ? `${h}:${String(m).padStart(2, '0')}:${sec}` : `${m}:${sec}`;
}

function mountSelfPlayer(host, session, videoId, nextCard, item) {
  const poster = session.thumbnail_url || item?.thumbnail_url || '';
  const about = item?.description ? `<p class="p sm">${escape(item.description)}</p>` : '';
  const captions = playbackCaptions(session);
  const ccButton = captions.length ? '<button id="pv-cc-btn" class="pv-icon pv-cc-btn" type="button" aria-pressed="false" aria-label="Captions">CC</button>' : '';
  host.innerHTML = `<div class="w-split"><div class="w-wide"><div class="player" id="pv-box" tabindex="0" aria-label="Video player. Space plays or pauses, the arrow keys move 10 seconds, F is full screen."><video id="player-video" playsinline preload="auto"${poster ? ` poster="${escape(poster)}"` : ''} controlslist="nodownload noremoteplayback noplaybackrate" disablepictureinpicture disableremoteplayback></video><span class="wm" data-wm></span><span class="wm" data-wm></span><span class="wm" data-wm></span><span class="pv-wait" id="pv-wait" role="status" hidden>Loading…</span><div class="pv-cc" id="pv-cc" hidden></div><button id="player-toggle" class="play pv-toggle" type="button" aria-label="Play">${ICON_PLAY}</button><div class="ctrl"><span id="pv-cur">0:00</span><div class="pv-track" id="pv-seek" role="slider" tabindex="0" aria-label="Where in the video" aria-valuemin="0" aria-valuemax="0" aria-valuenow="0" aria-valuetext="0:00"><div class="bar"><b id="pv-buf"></b><i id="pv-prog"></i></div></div><span id="pv-dur">0:00</span>${ccButton}<button id="pv-full" class="pv-icon" type="button" aria-label="Full screen">${ICON_FULL}</button></div></div><p class="cap" id="player-message" aria-live="polite"></p>${about}<div id="vfb"></div>${nextCard}</div><aside class="w-panel"><h2 class="h3">View in use</h2><p class="p sm">Opening this video in another tab or browser stops this one. Screen recording shows only the watermark.</p>${playerFacts(session, item)}<button class="btn btn-dark btn-md btn-block" id="player-pause">${ICON_PAUSE}<span>Pause</span></button><button class="btn btn-outline btn-md btn-block" data-screen="learn">Back to videos</button></aside></div>`;
  wire();
  mountFeedback(videoId);
  const box = document.getElementById('pv-box');
  const video = document.getElementById('player-video');
  const wait = document.getElementById('pv-wait');
  const track = document.getElementById('pv-seek');
  const message = document.getElementById('player-message');
  const marks = [...box.querySelectorAll('.wm')];
  const here = () => document.getElementById('player-video') === video && Boolean(playbackSession);

  let resumeAt = Number(session.last_position_s) || 0;
  let wantPlay = true;
  let everLoaded = false;
  let dragging = false;
  let dragAt = 0;
  let recovering = false;
  let recoveries = [];
  let stallTimer = null;
  let wakeLock = null;

  const duration = () => (Number.isFinite(video.duration) && video.duration > 0 ? video.duration : Number(item?.duration_s) || 0);
  const draw = () => {
    // Events still arrive for a moment after the player has gone (a pause on the way out).
    if (!document.getElementById('pv-cur')) return;
    const total = duration();
    const current = dragging ? dragAt : Number(video.currentTime || 0);
    const pct = total ? Math.min(100, (current / total) * 100) : 0;
    document.getElementById('pv-cur').textContent = clockText(current);
    document.getElementById('pv-dur').textContent = clockText(total);
    document.getElementById('pv-prog').style.width = `${pct}%`;
    track.setAttribute('aria-valuemax', String(Math.floor(total)));
    track.setAttribute('aria-valuenow', String(Math.floor(current)));
    track.setAttribute('aria-valuetext', `${clockText(current)} of ${clockText(total)}`);
  };
  const drawBuffered = () => {
    if (!document.getElementById('pv-buf')) return;
    const total = duration();
    let ahead = 0;
    for (let i = 0; i < video.buffered.length; i += 1) {
      if (video.buffered.start(i) <= video.currentTime + 0.5) ahead = Math.max(ahead, video.buffered.end(i));
    }
    document.getElementById('pv-buf').style.width = `${total ? Math.min(100, (ahead / total) * 100) : 0}%`;
  };
  const setWaiting = (on) => {
    wait.hidden = !on;
    box.classList.toggle('is-waiting', on);
    clearTimeout(stallTimer);
    stallTimer = null;
    if (on && wantPlay) stallTimer = setTimeout(() => { if (here() && wantPlay && !video.paused) recover('stall'); }, STALL_MS);
  };
  const keepAwake = async (on) => {
    try {
      if (on && !wakeLock && navigator.wakeLock && document.visibilityState === 'visible') {
        wakeLock = await navigator.wakeLock.request('screen');
        wakeLock.addEventListener('release', () => { wakeLock = null; });
      } else if (!on && wakeLock) { await wakeLock.release(); wakeLock = null; }
    } catch { /* No wake lock here: the screen may dim as usual. */ }
  };
  const sync = () => {
    const paused = video.paused;
    box.classList.toggle('is-playing', !paused);
    const btn = document.getElementById('player-toggle');
    if (btn) { btn.innerHTML = paused ? ICON_PLAY : ICON_PAUSE; btn.setAttribute('aria-label', paused ? 'Play' : 'Pause'); }
    const side = document.getElementById('player-pause');
    if (side) side.innerHTML = `${paused ? ICON_PLAY : ICON_PAUSE}<span>${paused ? 'Play' : 'Pause'}</span>`;
    void keepAwake(!paused);
  };
  const play = () => {
    wantPlay = true;
    video.play().catch((e) => {
      // Only the browser's autoplay rule waits for a press. A file that failed is the error handler's to recover,
      // and the video still means to play once it is back.
      if (!here() || e?.name !== 'NotAllowedError') return;
      wantPlay = false;
      sync();
      message.textContent = 'Press play to start.';
    });
  };
  const toggle = () => {
    // While the playback is being re-opened a press only changes what happens once it is back.
    if (recovering) { wantPlay = !wantPlay; return; }
    if (video.paused) { message.textContent = ''; play(); } else { wantPlay = false; video.pause(); }
  };
  const seekBy = (seconds) => {
    const total = duration();
    if (!total) return;
    video.currentTime = Math.min(Math.max(0, video.currentTime + seconds), Math.max(0, total - 0.5));
    draw();
  };

  // Full screen holds the whole frame, so the watermark stays on the picture. A browser without it (an iPhone)
  // gets the frame across the window instead.
  const fullElement = () => document.fullscreenElement || document.webkitFullscreenElement || null;
  const nativeFull = Boolean(box.requestFullscreen || box.webkitRequestFullscreen);
  const drawFull = () => {
    const on = fullElement() === box || box.classList.contains('is-max');
    const btn = document.getElementById('pv-full');
    if (btn) { btn.innerHTML = on ? ICON_SHRINK : ICON_FULL; btn.setAttribute('aria-label', on ? 'Leave full screen' : 'Full screen'); }
  };
  const toggleFull = async () => {
    try {
      if (!nativeFull) box.classList.toggle('is-max');
      else if (fullElement()) await (document.exitFullscreen || document.webkitExitFullscreen).call(document);
      else {
        await (box.requestFullscreen || box.webkitRequestFullscreen).call(box);
        // A phone turns the picture sideways where it may; elsewhere this is refused and nothing changes.
        await screen.orientation?.lock?.('landscape').catch(() => {});
      }
    } catch { box.classList.toggle('is-max'); }
    drawFull();
  };
  box.addEventListener('fullscreenchange', drawFull);
  box.addEventListener('webkitfullscreenchange', drawFull);

  // The seek bar: the picture follows the finger while dragging, and the video moves once, on release.
  const fraction = (clientX) => {
    const r = track.getBoundingClientRect();
    return r.width ? Math.min(1, Math.max(0, (clientX - r.left) / r.width)) : 0;
  };
  track.addEventListener('pointerdown', (e) => {
    if (!duration()) return;
    dragging = true;
    dragAt = fraction(e.clientX) * duration();
    try { track.setPointerCapture(e.pointerId); } catch { /* Older browsers: the drag still works inside the bar. */ }
    draw();
  });
  track.addEventListener('pointermove', (e) => { if (dragging) { dragAt = fraction(e.clientX) * duration(); draw(); } });
  const release = () => {
    if (!dragging) return;
    dragging = false;
    video.currentTime = Math.min(dragAt, Math.max(0, duration() - 0.5));
    draw();
  };
  track.addEventListener('pointerup', release);
  track.addEventListener('pointercancel', () => { dragging = false; draw(); });
  track.addEventListener('keydown', (e) => {
    const step = { ArrowLeft: -5, ArrowDown: -5, ArrowRight: 5, ArrowUp: 5, PageDown: -60, PageUp: 60 }[e.key];
    if (step) { e.preventDefault(); e.stopPropagation(); seekBy(step); return; }
    if (e.key === 'Home') { e.preventDefault(); e.stopPropagation(); video.currentTime = 0; draw(); }
    if (e.key === 'End') { e.preventDefault(); e.stopPropagation(); video.currentTime = Math.max(0, duration() - 1); draw(); }
  });
  box.addEventListener('keydown', (e) => {
    if (e.target.closest('button') && (e.key === ' ' || e.key === 'Enter')) return;
    if (e.key === ' ' || e.key === 'k' || e.key === 'K') { e.preventDefault(); toggle(); }
    else if (e.key === 'ArrowLeft') { e.preventDefault(); seekBy(-10); }
    else if (e.key === 'ArrowRight') { e.preventDefault(); seekBy(10); }
    else if (e.key === 'f' || e.key === 'F') { e.preventDefault(); void toggleFull(); }
    else if ((e.key === 'c' || e.key === 'C') && captions.length) { e.preventDefault(); nextCaptions(); }
    else if (e.key === 'Escape' && box.classList.contains('is-max')) { box.classList.remove('is-max'); drawFull(); }
  });

  video.addEventListener('contextmenu', (e) => e.preventDefault());
  video.addEventListener('click', toggle);
  video.addEventListener('dblclick', () => { void toggleFull(); });
  on('player-toggle', toggle);
  on('player-pause', toggle);
  on('pv-full', () => { void toggleFull(); });
  const nextCaptions = mountCaptions(video, captions);
  on('pv-cc-btn', nextCaptions);

  video.addEventListener('loadedmetadata', () => {
    // The same second after a re-open, or where the student stopped last time; never the very end.
    if (resumeAt > 0 && resumeAt < duration() - 2) video.currentTime = resumeAt;
    resumeAt = 0;
    draw();
  });
  video.addEventListener('loadeddata', () => { everLoaded = true; });
  video.addEventListener('timeupdate', () => { if (!dragging) draw(); });
  video.addEventListener('progress', drawBuffered);
  video.addEventListener('waiting', () => setWaiting(true));
  video.addEventListener('seeking', () => setWaiting(true));
  for (const ready of ['playing', 'canplay', 'seeked', 'pause']) video.addEventListener(ready, () => { setWaiting(false); drawBuffered(); });
  video.addEventListener('play', sync);
  video.addEventListener('pause', sync);
  video.addEventListener('ended', () => {
    void keepAwake(false);
    setWaiting(false);
    const sessionId = playbackSession?.session_id;
    stopPlayback(false);
    if (sessionId) endPlayback(sessionId);
    showPlaybackEnded('This view has been used.');
  });
  video.addEventListener('error', () => {
    if (!here()) return;
    // A file this browser cannot play fails before its first picture, every time: say so rather than retry.
    if (!everLoaded && recoveries.length >= 1) {
      void keepAwake(false);
      stopPlayback();
      showPlaybackEnded('This video could not play in this browser. Try Chrome, or the app.');
      return;
    }
    recover('error');
  });
  playerVisible = () => { if (here() && !video.paused) void keepAwake(true); };

  async function recover(why) {
    if (recovering || !here()) return;
    const old = playbackSession;
    const now = Date.now();
    recoveries = recoveries.filter((t) => now - t < RECOVER_WINDOW_MS);
    if (recoveries.length >= RECOVER_MAX) {
      void keepAwake(false);
      stopPlayback();
      showPlaybackEnded('The video keeps stopping. Check the connection, then open it again.');
      return;
    }
    recoveries.push(now);
    recovering = true;
    playbackBusy = true;
    clearInterval(heartbeatTimer);
    heartbeatTimer = null;
    const at = Math.floor(video.currentTime || resumeAt || 0);
    let again = false;
    setWaiting(true);
    clearTimeout(stallTimer);
    try {
      if (navigator.onLine === false) {
        message.textContent = 'Waiting for the connection…';
        await new Promise((done) => window.addEventListener('online', done, { once: true }));
        if (playbackSession !== old || !here()) return;
      }
      message.textContent = 'Reconnecting…';
      // Is this playback still ours? Opened elsewhere or stopped by the centre: never take it back.
      try {
        const beat = await call(`/v1/playback/sessions/${old.session_id}/heartbeat`, { method: 'POST', body: { position_s: at, elapsed_s: 0 } });
        if (playbackSession !== old || !here()) return;
        if (beat.stop && beat.reason !== 'closed') {
          stopPlayback(false);
          showPlaybackEnded(beat.reason === 'replaced' ? 'This video was opened somewhere else.' : 'This video was stopped by your centre.');
          return;
        }
      } catch { /* The beat did not arrive: the new playback below says whether the video may still play. */ }
      const next = await call('/v1/playback/sessions', { method: 'POST', body: { video_id: videoId } });
      if (playbackSession !== old || !here()) {
        // The student left while this was opening: close what was just opened.
        endPlayback(next.session_id);
        return;
      }
      if (next.provider !== 'self' || !next.stream_url) {
        stopPlayback();
        showPlaybackEnded('This playback has ended. Open the video again.');
        return;
      }
      playbackSession = next;
      playbackElapsed = Date.now();
      resumeAt = at;
      video.src = next.stream_url;
      if (wantPlay) play();
      startHeartbeat(next, undefined, undefined, () => recover('closed'));
      message.textContent = '';
    } catch (e) {
      if (!here() || playbackSession !== old) return;
      if (e.code === 'NO_VIEWS_LEFT' || e.code === 'ACCESS_ENDED' || e.code === 'FEE_PENDING') {
        stopPlayback(false);
        showPlaybackEnded(e.message);
        return;
      }
      if (e.code === 'SESSION_ALREADY_OPEN') {
        stopPlayback(false);
        showPlaybackEnded('This video is playing somewhere else.');
        return;
      }
      // Still no connection to the server: try again shortly (it counts towards the limit).
      message.textContent = 'Reconnecting…';
      again = true;
    } finally {
      recovering = false;
      playbackBusy = false;
      if (again) setTimeout(() => { void recover(`${why}-again`); }, 4000);
    }
  }

  if (session.watermark_text) {
    marks.forEach((m) => { m.textContent = session.watermark_text; });
    let corner = 0;
    const spots = [['10%', '8%'], ['10%', '58%'], ['58%', '6%'], ['58%', '58%']];
    const place = () => {
      marks.forEach((m, i) => { const [top, left] = spots[(i + corner) % spots.length]; m.style.top = top; m.style.left = left; });
      corner = (corner + 1) % spots.length;
    };
    place();
    playbackTimer = setInterval(place, 20000);
  }
  video.src = session.stream_url;
  draw();
  sync();
  setWaiting(true);
  play();
  box.focus({ preventScroll: true });
  startHeartbeat(session, undefined, undefined, () => recover('closed'));
}

function startHeartbeat(session, readPosition, pause, onClosed) {
  const seconds = Math.max(5, Number(session.heartbeat_seconds) || 15) * 1000;
  const position = readPosition || (() => {
    const video = document.getElementById('player-video');
    return video && typeof video.currentTime === 'number' ? Math.floor(video.currentTime || 0) : 0;
  });
  clearInterval(heartbeatTimer);
  heartbeatTimer = setInterval(async () => {
    const video = document.getElementById('player-video');
    if (!video || !playbackSession) return;
    const elapsed = Math.max(0, Math.round((Date.now() - playbackElapsed) / 1000));
    playbackElapsed = Date.now();
    try {
      const reply = await call(`/v1/playback/sessions/${session.session_id}/heartbeat`, {
        method: 'POST',
        body: { position_s: Math.max(0, Math.floor(position() || 0)), elapsed_s: elapsed },
      });
      // A re-open replaced this playback while the beat was on its way: the new one has its own beat.
      if (playbackBusy || playbackSession?.session_id !== session.session_id) return;
      if (reply.stop && reply.reason === 'closed' && onClosed) { onClosed(); return; }
      if (reply.stop) {
        if (pause) pause(); else if (typeof video.pause === 'function') video.pause();
        const text = reply.reason === 'replaced'
          ? 'This video was opened somewhere else.'
          : 'This playback has ended. Open the video again.';
        stopPlayback(false);
        showPlaybackEnded(text);
      }
    } catch { /* The next beat retries; the session stays. */ }
  }, seconds);
}

function stopPlayback(end = true) {
  stopUndertaking();
  releaseCaptions();
  const media = document.getElementById('player-video');
  if (media instanceof HTMLVideoElement) {
    try { media.pause(); media.removeAttribute('src'); media.load(); } catch { /* Already released. */ }
  }
  playerVisible = null;
  playbackBusy = false;
  if (heartbeatTimer) { clearInterval(heartbeatTimer); heartbeatTimer = null; }
  if (playbackTimer) { clearInterval(playbackTimer); playbackTimer = null; }
  const sessionId = playbackSession?.session_id;
  playbackSession = null;
  if (end && sessionId) endPlayback(sessionId);
}

function endPlayback(sessionId) {
  void call(`/v1/playback/sessions/${sessionId}/end`, { method: 'POST', body: {} }).catch(() => {});
}
window.addEventListener('beforeunload', () => stopPlayback());

// ── Jobs hand-off ─────────────────────────────────────────────────────────
async function renderJobs() {
  const access = await call('/v1/me/jobs-access');
  const back = '<button class="btn btn-outline btn-sm" data-screen="home"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 12H5M11 6l-6 6 6 6"></path></svg><span>Back to Home</span></button>';
  if (!access.allowed) {
    const reason = (access.reasons || [access.reason]).filter(Boolean).join(', ') || 'not open';
    view(shell('Bada Bhai se miliye', back, `<div class="w-split"><div class="w-wide"><div class="card"><div class="stack"><h2 class="h3">Jobs are closed</h2><p class="p sm muted">${escape(serverText(reason))}.</p><p class="p sm muted">Jobs open after the full fee is paid and the share-profile consent is given.</p><button class="btn btn-primary btn-md" data-screen="fees">See fees</button></div></div></div><aside class="w-panel"><h2 class="h3">Placement is free for life</h2><p class="p sm">Every RVM student can use BadaBhai Campus for jobs and drives at no cost.</p></aside></div>`));
    wire();
    return;
  }
  const handoff = await call('/v1/me/campus-handoff', { method: 'POST' });
  view(shell('Bada Bhai se miliye', back, '<div class="card"><p class="p sm muted">Taking you to RVM Campus with your login…</p></div>'));
  window.location.assign(handoff.url);
}
// ── Profile / settings ───────────────────────────────────────────────────
// The Sign-in card in Settings (0.46.0): username, password, and this browser's fingerprint or face sign-in.
async function signInSettings() {
  const si = account?.sign_in;
  if (!si) return '';
  const keys = passkeyOn() ? await safeCall('/v1/me/passkeys') : null;
  const ready = keys?.available ? await platformPasskeyReady() : false;
  const keyRows = (keys?.passkeys || []).map((k) => `<div class="kv"><span>Device</span><span class="grow sm strong">${escape(k.label || 'Fingerprint or face')}<br><span class="cap">Added ${escape(dayText(k.created_at))}${k.last_used_at ? `, last used ${escape(dayText(k.last_used_at))}` : ''}</span></span><button class="btn btn-text" data-passkey-off="${escape(k.id)}">Turn off</button></div>`).join('');
  return `<h2 class="h3">Sign-in</h2>
    <div class="card"><div class="stack">
      <div class="kv"><span>Username</span><span class="grow sm strong">${escape(si.username || 'None. Your number works.')}</span></div>
      <div class="fieldrow" id="un-row" hidden><input id="un-new" class="input" autocapitalize="none" spellcheck="false" maxlength="20" placeholder="4 to 20 letters or numbers" value="${escape(si.username || '')}" /><button class="btn btn-primary btn-sm" id="un-save">Save</button></div>
      <p class="cap" id="un-hint" hidden>Starts with a letter; letters, numbers, dots and underscores. Leave it empty to remove it.</p>
      <div class="kv"><span>Password</span><span class="grow sm strong">${si.password_set ? 'Set' : 'Not set yet'}</span></div>
      <div class="hstack wrap"><button class="btn btn-outline btn-sm" id="un-edit">${si.username ? 'Change username' : 'Choose a username'}</button><button class="btn btn-outline btn-sm" id="pw-change">${si.password_set ? 'Change password' : 'Create password'}</button></div>
      ${keys?.available ? `${keyRows}${ready ? `<button class="btn btn-outline btn-sm" id="pk-add">${FINGERPRINT}<span>Turn on fingerprint or face here</span></button>
      <div class="fieldrow" id="pk-pw-row" hidden><input id="pk-pw" class="input" type="password" autocomplete="current-password" placeholder="Your password" /><button class="btn btn-primary btn-sm" id="pk-pw-go">Continue</button></div>
      <p class="cap">Only on your own phone or computer, never on a shared one.</p>` : (keyRows ? '' : '<p class="cap">This browser cannot use fingerprint or face sign-in.</p>')}` : ''}
      <p id="si-msg" class="errline" aria-live="polite"></p>
    </div></div>`;
}

function wireSignInSettings() {
  const msg = document.getElementById('si-msg');
  if (!msg) return;
  on('pw-change', () => renderSetPassword('change', () => go('profile')));
  on('un-edit', () => { document.getElementById('un-row').hidden = false; document.getElementById('un-hint').hidden = false; document.getElementById('un-new').focus(); });
  on('un-save', async () => {
    try {
      await call('/v1/me/username', { method: 'PUT', body: { username: document.getElementById('un-new').value.trim() || null } });
      account = { ...(account || {}), ...(await call('/v1/me')) };
      renderProfile();
    } catch (e) { msg.textContent = e.message; }
  });
  const turnOn = async (password) => {
    msg.textContent = '';
    try {
      await addPasskey(password);
      account = { ...(account || {}), ...(await call('/v1/me')) };
      renderProfile();
    } catch (e) {
      if (e.code === 'CURRENT_PASSWORD_REQUIRED') {
        document.getElementById('pk-pw-row').hidden = false;
        document.getElementById('pk-pw').focus();
        msg.textContent = 'Enter your password to turn it on.';
        return;
      }
      msg.textContent = passkeyMessage(e, 'It could not be turned on. Try again.');
    }
  };
  on('pk-add', () => turnOn());
  on('pk-pw-go', () => turnOn(document.getElementById('pk-pw').value));
  document.querySelectorAll('[data-passkey-off]').forEach((b) => {
    b.onclick = async () => {
      if (!confirm('Turn off fingerprint or face sign-in on that device?')) return;
      try {
        await call(`/v1/me/passkeys/${encodeURIComponent(b.dataset.passkeyOff)}`, { method: 'DELETE' });
        account = { ...(account || {}), ...(await call('/v1/me')) };
        renderProfile();
      } catch (e) { msg.textContent = e.message; }
    };
  });
}

async function renderProfile() {
  const [profile, preferences] = await Promise.all([safeCall('/v1/me/profile'), safeCall('/v1/me/preferences')]);
  const signInCard = await signInSettings();
  const lang = account?.language || 'en';
  const theme = preferences?.theme || 'light';
  view(shell('Settings', '',
    `<div class="w-split">
      <div class="w-wide">
        <h2 class="h3">Profile</h2>
        <div class="card">
          <div class="kv"><span>Name</span><span class="grow sm strong">${escape(profile?.name || account?.name || '')}</span></div>
          <div class="kv"><span>Phone</span><span class="grow sm strong">${escape(account?.phone_masked || '')}</span></div>
          <div class="kv"><span>Stage</span><span class="grow sm strong">${escape(serverText(account?.stage || ''))}</span></div>
          <div class="kv"><span>Language</span><span class="grow sm strong">${lang === 'hi' ? 'हिन्दी' : 'English'}</span></div>
        </div>
        <h2 class="h3">Language</h2>
        <div class="card"><div class="hstack">
          <button class="btn ${lang === 'en' ? 'btn-primary' : 'btn-outline'} btn-md" data-lang="en">English</button>
          <button class="btn ${lang === 'hi' ? 'btn-primary' : 'btn-outline'} btn-md" data-lang="hi">हिन्दी</button>
        </div></div>
        ${signInCard}
        <button class="btn btn-outline btn-md" data-action="signout">Sign out</button>
      </div>
      <aside class="w-panel">
        <h2 class="h3">Appearance</h2>
        <div class="card">${preferences?.theme_open ? `<div class="hstack">${['light', 'dark', 'system'].map((t) => `<button class="btn ${theme === t ? 'btn-primary' : 'btn-outline'} btn-sm" data-theme="${t}">${serverText(t)}</button>`).join('')}</div>` : '<p class="p sm muted">Light is the only theme open to you.</p>'}</div>
        <div class="card note"><p class="p sm">Settings here apply to this browser. The phone app keeps its own choice.</p></div>
      </aside>
    </div>`));
  wire();
  wireSignInSettings();
  document.querySelectorAll('[data-lang]').forEach((b) => b.onclick = async () => { await call('/v1/me/language', { method: 'PUT', body: { language: b.dataset.lang } }); account = { ...(account || {}), language: b.dataset.lang }; renderProfile(); });
  document.querySelectorAll('[data-theme]').forEach((b) => b.onclick = async () => {
    const saved = await call('/v1/me/preferences', { method: 'PUT', body: { theme: b.dataset.theme } });
    document.documentElement.dataset.theme = saved.theme;
    renderProfile();
  });
}
// ── Router ───────────────────────────────────────────────────────────────
async function go(name) {
  if (!['home', 'timetable', 'learn', 'fees', 'community', 'rewards', 'complaints', 'profile', 'join', 'jobs'].includes(name)) name = 'home';
  if (needsPassword()) return renderSetPassword('required', () => go(name));
  if (needsFirstSteps() && name !== 'profile') return renderFirstSteps(() => go(name));
  stopPlayback();
  // Home and Join read where joining stands themselves; any other first screen reads it once for the menu.
  if (joinState === undefined && !['home', 'join'].includes(name)) await readJoinState({ fresh: false });
  current = name;
  location.hash = name === 'home' ? '' : name;
  const routes = {
    home: renderHome, timetable: renderTimetable, learn: renderLearn, fees: renderFees,
    community: renderCommunity, rewards: renderRewards, complaints: renderComplaints,
    profile: renderProfile, join: () => renderJoin(), jobs: renderJobs,
  };
  // The menu entry lights at once and the screen being left dims, so the press is seen before the data comes;
  // the very first screen gets a skeleton instead of the word "Loading".
  document.querySelectorAll('.w-nav a').forEach((a) => a.classList.toggle('is-on', a.dataset.screen === name));
  const main = document.querySelector('.w-main');
  if (main) main.classList.add('is-loading');
  else view(shell(serverText(name), '', SKELETON));
  shownScreen = null; // the screen this press asked for rises in when it comes
  progress.start();
  try { await routes[name](); } catch (e) {
    view(shell(serverText(name), '', `<div class="card bad"><div class="stack"><h2 class="h3">Could not open this screen</h2><p class="p sm">${escape(e.message)}</p><button class="btn btn-outline btn-md" data-screen="home">Back to Home</button></div></div>`));
    wire();
  } finally {
    progress.done();
    if (current === name) document.querySelector('.w-main.is-loading')?.classList.remove('is-loading');
  }
}
window.addEventListener('hashchange', () => { const name = location.hash.replace('#', '') || 'home'; if (name !== current) go(name); });

// While the student app is not open to the public, or under maintenance, show that instead of a
// sign-in form. Public means `sign_in_public` (Student API 0.37.0: the student_app switch is on); a
// pilot for test phones in the app keeps the web closed (Scheduler_Backend #686). An API before
// 0.37.0 has only `sign_in_open`. If /v1/config cannot be read the form shows as before; the API
// itself still refuses every sign-in while the app is closed.
function notOpen(title, message) {
  view(`<div class="w-app"><main class="w-main"><div class="card"><h1 class="h1">${escape(title)}</h1><p class="p sm muted">${escape(message)}</p></div></main></div>`);
}

async function start() {
  try {
    config = await call('/v1/config');
    if (config?.maintenance?.active) {
      notOpen('Back soon', config.maintenance.message || 'The app is being updated. Please try again in a few minutes.');
      return;
    }
    if ((config?.sign_in_public ?? config?.sign_in_open) === false) {
      notOpen('Not open yet', 'The RVM student app is not open yet. Please check again later.');
      return;
    }
  } catch { /* The form shows; sign-in answers for itself. */ }
  // A web session lives in the API's httpOnly cookies; restore it if it is there.
  try {
    account = await call('/v1/me');
  } catch {
    signIn();
    return;
  }
  // Already signed in: a website Join or Jobs link still goes where it asked (it went Home before).
  if (pendingIntent.go) return afterSignIn();
  status.textContent = account?.phone_masked || 'Signed in';
  await theme();
  return go(location.hash.replace('#', '') || 'home');
}

start();
