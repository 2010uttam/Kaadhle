# Kaadhale — restaurant website

Pure-vegetarian South Indian restaurant website for **Kaadhale**, Secunderabad.
**Slide-deck landing page (no long scrolling — nav moves between viewport-sized slides)** · **walkable 3D model of the dining room (Three.js)** · full menu (150 items) · reservations with ₹100 advance & OTP-verified accounts · cart + checkout (delivery / takeaway / dine-in) · reviews · legal pages · owner admin dashboard · hardened security.

```
kaadhale/
├─ server.js               Express 5 entry — helmet CSP, CORS allowlist, routes, static from ./public only
├─ src/
│  ├─ config.js            env loading + fail-fast production validation
│  ├─ db.js                SQLite schema + seed (menu, gallery, offers, real review excerpts)
│  ├─ security.js          bcrypt, session tokens, OTP hashing, validators
│  ├─ middleware.js        sessions, RBAC (requireAdmin → 404), CSRF, same-origin, error handler
│  ├─ time.js              IST date/slot logic (today + 5 days, 07:00–22:00)
│  ├─ data/menu.js         150 menu items + 13 categories (exact names/prices from the owner)
│  └─ routes/              auth · menu · offers · reserve · orders · payments · reviews · misc · admin
├─ public/
│  ├─ index.html           the whole single-page site
│  ├─ css/styles.css       warm palette, dark mode, print stylesheet, responsive
│  ├─ js/                  app, deck (slide controller), walk3d (Three.js 3D walk), tour (2D fallback), menu, cart, auth, reserve, reviews, account, admin, search, docs, ui, utm
│  ├─ vendor/three/        Three.js 0.187 (vendored locally — no CDN)
│  └─ assets/img/          5 real photographs (jpg + webp)
├─ data/                   SQLite DB (git-ignored, outside the web root)
├─ docs/                   SECURITY_AUDIT.md · COMPLIANCE.md · BUILD_PROMPT.md
└─ scripts/smoke-test.sh   77-assertion end-to-end security & flow test
```

## Run it

```bash
npm install                 # Node 20+
cp .env.example .env        # then fill in the values below (a working dev .env is already present)
npm start                   # → http://localhost:8080 (set EXTRA_PORT=20241 to also listen on a second port)
```

**Development defaults already in `.env`:** `NODE_ENV=development`, `PAYMENT_MODE=mock` (clearly-labelled simulated gateway), `OTP_DEV_MODE=true` (the 6-digit code is shown on screen — no SMS/email provider is configured yet), `ADMIN_EMAIL=owner@kaadhale.example`.

### Try the owner dashboard locally
1. Open the site → **Your Account → Sign up** with `owner@kaadhale.example` (any 8+ char password with a letter and a number) → enter the dev OTP shown on screen.
2. **Your Account → “Open the owner dashboard”**. Tabs: Overview · Orders · Reservations · Customers · Menu & Prices · Offers · Captions & Photos · Reviews · Inbox.

### Try the customer journey
Sign up with any email (e.g. `you@example.com`) → dev OTP → **Reserve a Table** (pick day → hour → table → ₹100 mock pay → reservation number) → add dishes → **Cart → Checkout** → mock pay → order number → post a **review**.

### Running in the hosted live preview
The server binds `0.0.0.0:8080`; if `EXTRA_PORT` is set in the environment it opens a second identical listener on that port (used when a preview proxy pins its own port). In development it automatically:
- allows being framed by the preview panel (`frame-ancestors 'self' https: http:`; production stays `'self'`),
- issues session cookies as `SameSite=None; Secure` when served from a non-localhost HTTPS host (so login works inside the preview iframe), while localhost keeps `SameSite=Lax`.

Override with `FRAME_ANCESTORS` / `COOKIE_SAMESITE` if your host needs something specific.

## Test

```bash
bash scripts/smoke-test.sh    # 77 assertions: headers, exposure, auth, CSRF, RBAC, pricing, bookings, rate limits…
```

## Deploying to Render.com

See **RENDER-DEPLOY.md** for the click-by-click guide. In short: push this folder to GitHub → Render → **New → Blueprint** → pick the repo (Render reads `render.yaml`, asks for `ADMIN_EMAIL`) → Apply. The blueprint runs a **public demo** (`DEMO_MODE=true`: OTP codes shown on screen, simulated payments) on Render's free plan. `GET /healthz` is the health-check endpoint (`{ ok, env, demo, payments, uptime_s }`).

| Env var | Local dev | Render demo (render.yaml) | Live |
|---|---|---|---|
| `NODE_ENV` | development | production | production |
| `DEMO_MODE` | (unset) | `true` | unset |
| `OTP_DEV_MODE` | `true` | `true` | unset — wire a provider in `issueOtp()` |
| `PAYMENT_MODE` | mock | mock | `razorpay` + keys |
| `DB_PATH` | `./data/kaadhale.db` | (ephemeral on free) | disk mount, e.g. `/var/data/kaadhale.db` |

`DEMO_MODE=true` is a deliberate, logged exception: production hardening stays on, but OTP codes are shown on screen and the mock gateway is allowed. Never leave it on for real customers.

## Going to production — checklist

| Setting | Value |
|---|---|
| `NODE_ENV` | `production` (enables Secure cookies, HSTS, stricter validation, forces OTP dev mode off) |
| `SESSION_SECRET` | 64+ random hex chars — `node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"` (32+ accepted in dev; 43+ in prod so a Render `generateValue` secret works) |
| `ADMIN_EMAIL` | **the owner's real Gmail** — set this *before* anyone signs up; signup with this email gets the admin role |
| `PAYMENT_MODE` | `razorpay` + `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET` |
| `APP_BASE_URL` | `https://your-domain` (used for CORS + same-origin checks) |
| `DB_PATH` | default `./data/kaadhale.db` — back it up; it is git-ignored on purpose |
| OTP delivery | wire an SMS (MSG91/Gupshup) or email (SES/SendGrid) provider in `issueOtp()` in `src/routes/auth.js` — a log line marks the spot |
| Razorpay webhook | point at `POST /api/payments/webhook` (signature-verified, raw body) |
| HTTPS | terminate TLS at nginx/your host; `trust proxy` is already on in production |

**Owner must also fill in (never invented by the site):** legal entity name, GSTIN, FSSAI licence number (footer + bills), grievance officer name/email (Privacy §10), photo licensing confirmation, founding year if you want the hero kicker to be literal. See `docs/COMPLIANCE.md` §5.

## What's where (quick map)

- **3D walkthrough** → `public/js/walk3d.js` — a real walkable Three.js interior modelled from the photos (drag to look, WASD/arrows or on-screen pad to walk, collision, 5 room viewpoints, floating hotspot labels, compass, adaptive quality, paused off-screen). `public/js/tour.js` is the photo-based fallback used only when WebGL is unavailable.
- **Reservations** → `src/routes/reserve.js` + `public/js/reserve.js`; availability grid = `GET /api/reservations/availability`.
- **Payments** → `src/routes/payments.js` (mock + Razorpay, HMAC verification, webhook) + `payNow()` in `public/js/auth.js`.
- **Admin** → `src/routes/admin.js` (all behind RBAC) + `public/js/admin.js`.
- **Legal docs** → `public/js/docs.js` (modal documents with “last updated” dates).
- **Security** → `docs/SECURITY_AUDIT.md` (24 findings, all fixed) + `scripts/smoke-test.sh` (77/77 pass).
- **Compliance** → `docs/COMPLIANCE.md` (DPDP Act checklist, cookie consent, honesty checks, accessibility).
- **Reusable build prompt** → `docs/BUILD_PROMPT.md`.
