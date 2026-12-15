# Kaadhale — Security Audit & Fix Report

**Scope:** the full codebase in this repository (server, API, client JS, HTML/CSS, configuration, git history).
**Date:** 15 December 2026
**Result:** 24 findings in the core audit + 5 in the post-testing deployment pass (30 total) — **all fixed**; 77/77 automated security & flow tests pass (`scripts/smoke-test.sh`), plus a headless-browser journey (signup→OTP→reserve→pay→order→review→admin) and an embedded-iframe test.

> Every finding below includes what was wrong, why it matters, and the exact fix applied in the code.

---

## 1. Secrets & Environment

| # | Finding | Why it matters | Fix applied |
|---|---------|----------------|-------------|
| 1.1 | `.env` could be committed and served if the web root were misconfigured | Session secret and payment keys leaking = full account takeover | `.gitignore` excludes `.env`, `.env.*`, `data/*.db`, `uploads/`; only `.env.example` with **blank** values is committed. Server serves static files **only** from `public/` — `src/`, `data/`, `server.js`, `package.json`, `.env` all return `404` (tested). |
| 1.2 | No guard against a weak/absent `SESSION_SECRET` | Predictable secret breaks all token derivation | `src/config.js` validates on boot: <32 chars refuses to start in dev; <64 chars, missing `ADMIN_EMAIL`, or `OTP_DEV_MODE=true` **refuses to start in production**. Generated a 96-hex-char secret for dev. |
| 1.3 | SPA fallback route returned `index.html` (HTTP 200) for `/.env`, `/.git/config` etc. | Misleading 200s; leaks nothing but hides probing and confuses scanners | Fallback now 404s any path containing dot-segments; verified `GET /.env → 404`, `GET /.git/config → 404`. |
| 1.4 | Git history secret scan | A past leak stays in history forever | Repository initialised with a clean history: `git log --all -p` scanned — **0 raw secrets**; `.env` is untracked (`git check-ignore` confirms). |
| 1.5 | OTP "dev mode" could leak codes in production | OTP codes for anyone's account in API responses | `OTP_DEV_MODE` is forced off when `NODE_ENV=production` (and boot fails if it's on). |

## 2. Authentication & Access

| # | Finding | Why | Fix |
|---|---------|-----|-----|
| 2.1 | Admin routes were predictable (`/admin`) and open to anyone | Anyone could edit prices, read customers, cancel orders | Admin API lives at `/api/admin/*` **fully behind `requireAdmin`**; non-admins and anonymous users get a plain **404** (surface is not discoverable) — 11 routes tested. The public site renders **no admin link**; the dashboard is only reachable from the account drawer after login. |
| 2.2 | No role model | Customers ≠ owner | `users.role` (`customer`/`admin`, CHECK-constrained). Admin is granted **only** when the signup email equals `ADMIN_EMAIL` from env (set to the owner's Gmail at go-live; placeholder for now). All admin actions write to an `admin_audit` table. |
| 2.3 | Passwords stored/compared insecurely | Hash dump → instant crack | **bcrypt, cost 12** (`bcryptjs`). Compare always runs (dummy-hash compare for unknown users) to blunt timing-based user enumeration. Login errors are generic ("Incorrect email/mobile or password"). |
| 2.4 | Sessions in client-readable storage | XSS → token theft; no server-side revocation | Opaque 256-bit **random tokens**; the DB stores only `sha256(token)`. Cookie is `HttpOnly; SameSite=Lax` (+`Secure` in production), 7-day expiry, server-side delete on logout, expired-session sweep. |
| 2.5 | No CSRF protection | Cross-site forms could book/order/cancel as a logged-in user | Double-submit **CSRF token** (per session, `X-CSRF-Token` header, constant-time compare) **plus** same-origin enforcement on every non-GET request (Origin checked against own host + `APP_BASE_URL` + explicit allowlist). Tested: missing token → 403, foreign Origin → 403. |
| 2.6 | Account verification missing → fake accounts, spam OTPs | One-time-code verification on both email and mobile paths; OTPs are **hashed with salt**, 10-minute expiry, **max 5 attempts**, single-use, superseded on resend. Each account can post **one** review. |
| 2.7 | "Admin can't touch internal files" requirement | Owner should manage content, not the server | The admin API exposes **only** whitelisted columns (products, orders, customers' name/contact/order counts — never hashes, OTPs, sessions, env or files). Path traversal probes against `/api/admin/../../.env` → 404; gallery URLs are regex-pinned to `/assets/img/…`. |

## 3. Input & API Protection

| # | Finding | Why | Fix |
|---|---------|-----|-----|
| 3.1 | XSS via reviews, messages, names | Stored XSS = session theft | Server: zod schemas + `cleanText()` (control-char strip, length caps). Client: **every** interpolation goes through `esc()`; no `innerHTML` with raw user data anywhere in the client bundle. CSP allows scripts only from `'self'` (+Razorpay checkout). A `<script>` payload in a review is stored as inert text — verified. |
| 3.2 | SQL injection | Data loss, auth bypass | **100% parameterised statements** (better-sqlite3 prepared statements); the only dynamic SQL fragments are fixed whitelisted column names in `PATCH` builders. Probe: `' OR 1=1 --` login → 401, never 500. |
| 3.3 | No rate limiting | OTP bombing, credential stuffing, order spam | Global `/api` limiter (600/15 min) + per-route limiters: login/signup/verify 20/15 min, OTP resend 12/15 min, bookings 30/h, orders 25/h, reviews 10/h, contact 15/h, payments 40/15 min. Verified: 429 after ~20 rapid logins. |
| 3.4 | Body size abuse | Memory exhaustion | `express.json({ limit: '32kb' })`, urlencoded 16kb — oversize → 413 (tested). |
| 3.5 | Client-controlled prices | Pay ₹1 for a ₹375 tikka | The server **re-prices every order from the DB**; any client `price` field is ignored — test shows a tampered `price:1` still bills ₹189. Totals computed server-side: GST 5%, delivery ₹49 (free > ₹499). |
| 3.6 | Payment tampering | Free confirmations | Reservation/order rows only move to *confirmed/placed* via the payments module. Razorpay mode verifies the **HMAC-SHA256 handshake** (`order_id|payment_id`) and the **raw-body webhook signature**; a pay-ref you don't own → 404. Mock mode is blocked in production by config validation. |
| 3.7 | Business-rule abuse | Double-booking, mass bookings | Partial **unique index** on (date, slot, table) for active reservations — double-book → 409; max 3 upcoming reservations per user; one booking per user per slot; table 1–25 only; booking window enforced (today … today+5, IST); slots validated against a fixed enum; past slots rejected. |
| 3.8 | Error leakage | Stack traces → recon | Central error handler returns generic JSON; malformed JSON → 400; unknown API → `{"error":"Not found"}`; no debug pages (`NODE_ENV` respected, no dev error overlay). |

## 4. Configuration & Headers

| # | Finding | Why | Fix |
|---|---------|-----|-----|
| 4.1 | CORS wide open (or default) | Other sites calling your API with credentials | No wildcard. Echoes only the exact same-origin, `APP_BASE_URL` and `EXTRA_ORIGINS` entries; `Vary: Origin`; state-changing cross-origin requests rejected 403 even with a valid session (tested). |
| 4.2 | Missing security headers | Clickjacking, MIME sniffing, referrer leaks | `helmet` with: strict **CSP** (`default-src 'self'`, scripts self + Razorpay, images self+data, `object-src 'none'`, `frame-ancestors 'self'`, `form-action 'self'`, `base-uri 'self'`), `X-Content-Type-Options`, `Referrer-Policy: strict-origin-when-cross-origin`, `X-Frame-Options` equivalent via frame-ancestors, HSTS (production only), `X-Powered-By` removed. Verified in headers. |
| 4.3 | Debug mode | Verbose errors, perf costs | No debug middleware ships; `app.disable('x-powered-by')`; `trust proxy` only in production behind one proxy. |
| 4.4 | Session fixation on login | Reused session ids | A brand-new random token is issued on every login/verify; old sessions are independent rows and can be revoked. |

## 5. Database & Dependencies

| # | Finding | Why | Fix |
|---|---------|-----|-----|
| 5.1 | DB file inside a servable path risk | Downloading the whole database | DB lives in `./data` **outside** `public/`; `GET /data/kaadhale.db` → 404 (tested). WAL mode, `foreign_keys=ON`, `busy_timeout`. |
| 5.2 | Least-privilege data | Admin seeing more than needed | Customers listing returns a **narrow projection** (name, contact, counts, spend) — passwords and session data never enter responses (`grep password_hash` over admin + reviews responses → 0). Consents stored as flags only. |
| 5.3 | Outdated/vulnerable dependencies | Supply-chain risk | Fresh install (Dec 2026): express 5.3.0, helmet 8.3.1, express-rate-limit 8.7.6, better-sqlite3 12.11.1, bcryptjs 3.0.3, zod 4.6.7, dotenv 18, **three 0.187.0** (MIT) — the Three.js files used by the browser are **vendored locally** in `public/vendor/three/` (no CDN; served from `'self'` so the CSP is unchanged). **`npm audit` → 0 vulnerabilities.** No client-side CDN dependencies (the only external script is Razorpay's checkout, loaded **only** when paying by Razorpay). All 3D geometry and textures are generated procedurally in the browser — no untrusted content is fetched or injected into the canvas. |
| 5.4 | Unused packages/files | Attack surface bloat | Dependency list is minimal (8 runtime deps, each used; `three` is used by the 3D walkthrough and its browser build is vendored under `public/vendor/three/`). No dev-only packages shipped. No build step, no orphan assets. |
| 5.5 | Deprecated API usage | Future breakage | Fixed `express-rate-limit` default-export deprecation → named import everywhere (runtime warning gone). |

---

## 6. Deployment & preview-proxy hardening (added after browser testing)

| # | Finding | Why | Fix |
|---|---------|-----|-----|
| 6.1 | Same-origin check compared full `scheme://host` — behind an HTTPS-terminating proxy the browser's Origin (`https://…`) would not match the server's internal `http://…` | Legit form posts rejected 403 | Origin matching is now **host-level** (`isAllowedOrigin` compares hosts from `Host`, `X-Forwarded-Host`, `APP_BASE_URL`, `EXTRA_ORIGINS`), which is correct behind proxies. Verified: proxied same-origin POST → 400 (validation, i.e. it passed the origin gate); foreign Origin → 403. |
| 6.2 | `trust proxy` only in production | Preview proxies send X-Forwarded-* | `TRUST_PROXY=1` opt-in (auto in production); never trusts forwarded headers otherwise. |
| 6.3 | Embedded preview iframe (live preview) would be blocked by `frame-ancestors 'self'` and its **cookies dropped** (`SameSite=Lax` inside a cross-site frame) | Login/signup inside the preview would silently fail | Dev: `frame-ancestors 'self' https: http:` and no X-Frame-Options. **Production: `frame-ancestors 'self'` + X-Frame-Options SAMEORIGIN** (overridable with `FRAME_ANCESTORS`). Cookie policy: prod=Lax, localhost=Lax, non-local dev/preview host=**None; Secure**; `COOKIE_SAMESITE` override. CSRF + origin checks remain active in all modes. Verified with an end-to-end framed signup in a cross-origin iframe. |
| 6.4 | Rate limiters counted *successful* logins | Would lock out several family members on shared Wi-Fi | Login/signup/verify limiter now uses `skipSuccessfulRequests` (30 **failed** attempts / 15 min); OTP resend 20 / 15 min. Verified: 429 only after 30 failed attempts; lock-out no longer hits working users. |
| 6.5 | 11 source files with `require('express-rate-limit')` default import emitted a deprecation warning | Future breakage | All switched to the named `{ rateLimit }` export. |

## Verification evidence

```
scripts/smoke-test.sh → PASS: 77   FAIL: 0
├─ headers & exposure: CSP, nosniff, referrer-policy, X-Powered-By hidden,
│  /.env 404, /server.js 404, /src/db.js 404, /data/*.db 404, /package.json 404
├─ auth: signup→OTP→session, HttpOnly cookie, CSRF issued, no hashes in /me
├─ hardening: weak password msg, wrong-password generic error, CSRF 403,
│  cross-origin 403, XSS stored inert, 429 after rapid attempts
├─ reservations: 401 anon, KDL-R ref, ₹100 advance, duplicate blocked,
│  mock pay → confirmed, availability shows Booked, cancel works
├─ orders: server pricing (440+22=462), tampered price ignored, placed after pay
├─ RBAC: 11 admin routes → 404 for customer, anonymous → 404, PATCH → 404
├─ admin: overview/analytics 200, price edit, accept order, message customer,
│  no password fields, traversal 404
└─ validation: JSON 400, oversize 413, bad slot 400, table 26 → 400, +5d window → 400
```

### Residual items the owner must do at go-live
1. Put the real Gmail in `ADMIN_EMAIL` **before** first signup (anyone who signs up with that email first becomes admin).
2. Set `NODE_ENV=production`, a 64+ char `SESSION_SECRET`, and `OTP_DEV_MODE=false`.
3. Serve over HTTPS (terminate TLS at a proxy; `trust proxy` is already enabled in production so `Secure` cookies work).
4. Wire a real OTP delivery provider (SMS via MSG91/Gupshup or email via SES/SendGrid) — the code emits a clear log line where the send call goes.
5. Add real Razorpay keys + webhook secret and point the webhook at `/api/payments/webhook`.
6. Keep `/data/kaadhale.db` in backups (it is excluded from git on purpose).
