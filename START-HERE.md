# Kaadhale — website package

## Run it on your computer (Node 20+)

```bash
npm install
cp .env.example .env   # then edit: SESSION_SECRET, ADMIN_EMAIL, etc.
npm start              # http://localhost:8080
```

## Put it online on Render.com (free)

1. Upload this folder to a GitHub repository (drag-and-drop works: GitHub → New
   repository → "uploading an existing file" → drop everything inside this folder).
2. Render → **New + → Blueprint** → pick the repository → enter the owner's email
   when asked (`ADMIN_EMAIL`) → **Apply**.
3. Render reads `render.yaml` (Node 22, `/healthz` check, demo mode) and gives you
   `https://kaadhale-xxxx.onrender.com`. Sign up there with that same email → the
   account becomes the admin.

Full steps, the free-plan limits (sleeps when idle, database resets on restart) and
the checklist for going live with real payments: **RENDER-DEPLOY.md**.

## What is inside

- `server.js` + `src/` — Express 5 API, SQLite (better-sqlite3), auth, reservations, orders, payments (mock/Razorpay), admin
- `public/` — the entire front end: slide-deck landing page, hand-drawn logo (inline SVG), walkable Three.js 3D dining room (vendored, no CDN), menu, cart, reviews, legal pages, admin calls, 5 real photographs
- `render.yaml`, `.node-version`, `RENDER-DEPLOY.md` — Render.com deployment (Blueprint + guide)
- `docs/` — SECURITY_AUDIT.md (30 findings), COMPLIANCE.md (DPDP/legal), BUILD_PROMPT.md (master spec)
- `scripts/smoke-test.sh` — 77-assertion security & flow test (`bash scripts/smoke-test.sh`)
- `.env.example` — every setting explained

Not included (by design): `.env` with secrets, the SQLite database (auto-created + seeded on first run), `node_modules` (run `npm install`), git history.

Demo owner login for a fresh database: sign up with the email you set in ADMIN_EMAIL
(default in .env.example: owner@kaadhale.example) — that account becomes the admin.
In development OTP codes are shown on screen. In the Render demo, DEMO_MODE=true shows
them on screen too. Production checklist: see README.md → "Going to production".
