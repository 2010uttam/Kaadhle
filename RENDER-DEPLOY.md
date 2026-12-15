# Deploying Kaadhale on Render.com

Render deploys **from a Git repository** (it cannot upload a zip directly). So the
flow is: put this folder on GitHub → connect it in Render → Render reads
`render.yaml` and configures everything.

The included `render.yaml` is set up for a **public demo** on Render's **free** plan:

| Setting | Value | Why |
|---|---|---|
| `NODE_ENV` | `production` | Secure cookies, HSTS, full hardening |
| `SESSION_SECRET` | Render auto-generates | 44-char base64 — accepted by the app's production check |
| `ADMIN_EMAIL` | you enter it in Render | That account becomes the owner/admin |
| `DEMO_MODE` | `true` | keeps production hardening but lets OTP codes appear on screen |
| `OTP_DEV_MODE` | `true` | 6-digit codes shown on screen (no SMS/email provider yet) |
| `PAYMENT_MODE` | `mock` | the clearly-labelled simulated checkout |
| `healthCheckPath` | `/healthz` | Render only routes traffic once the app + DB answer |
| Node version | `22.24.0` via `.node-version` | known-good; `better-sqlite3` ships prebuilt binaries for it |

---

## Step 1 — Put the code on GitHub (2 minutes, no command line needed)

1. Create a free GitHub account if you don't have one, then **New repository** →
   name it e.g. `kaadhale` → Private or Public → **Create**.
2. On the empty repo page click **uploading an existing file**.
3. Unzip `kaadhale-website.zip`, open the `kaadhale-website` folder, and drag
   **everything inside it** into the GitHub upload area (not the zip itself).
4. Write a message like "Kaadhale website" → **Commit changes**.

> `.env` is not in the zip (secrets never go in Git) and `node_modules` is not
> needed — Render runs `npm ci` itself.

## Step 2 — Create the Render Blueprint

1. Sign up at <https://dashboard.render.com> (GitHub login works).
2. **New +** → **Blueprint** → connect GitHub → pick the `kaadhale` repository → **Connect**.
3. Render reads `render.yaml`. It shows one service, `kaadhale`, and asks for
   **`ADMIN_EMAIL`** (because it is marked `sync: false`). Type the owner's Gmail —
   this email becomes the admin when it signs up. → **Apply**.
4. Wait for the build (~2–4 minutes: installs packages, starts `node server.js`,
   waits for `/healthz` to answer).
5. Your site is live at `https://kaadhale-xxxx.onrender.com`. Open it.

## Step 3 — First login (owner)

1. **Your Account → Sign up** with the same `ADMIN_EMAIL` you entered → any password
   with 8+ chars, a letter and a number.
2. The 6-digit code is shown on screen (demo mode) → enter it.
3. **Your Account → Open the owner dashboard** — you're in.

## What to expect on the free plan

- **Sleeps after 15 min idle**; the next visit takes ~1 minute to wake. (Render's
  free plan — normal.)
- **No persistent disk on free**: the SQLite database (`data/kaadhale.db`) is
  recreated and re-seeded on every restart/deploy — sign-ups, orders and
  reservations placed before that are lost. Fine for showing the site; not for
  keeping real bookings.
- 512 MB RAM / 0.1 CPU, 750 instance-hours a month — plenty for a demo.

---

## Taking it live (real customers)

Do these when the restaurant is ready to take real bookings:

1. **Persistence** — Render → the `kaadhale` service → *Disks* → add a disk,
   mount path `/var/data`, 1 GB (paid plans only, $0.25/GB/month). Then add env var
   `DB_PATH=/var/data/kaadhale.db` and redeploy. (A disk disables zero-downtime
   deploys — a few seconds of downtime per deploy; that's expected.)
2. **Turn demo off** — set `DEMO_MODE=false` and remove `OTP_DEV_MODE`.
3. **OTP delivery** — wire an SMS/email provider at the marked spot in
   `issueOtp()` (`src/routes/auth.js`) so codes actually reach customers.
4. **Payments** — set `PAYMENT_MODE=razorpay` + `RAZORPAY_KEY_ID`,
   `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`, and point the Razorpay
   webhook at `https://<your-url>/api/payments/webhook`.
5. **Custom domain** — Render → *Settings* → *Custom Domains* → add
   `kaadhale.in` (or similar), follow the DNS steps. HTTPS is automatic.
6. **Bump the plan** — a paid instance (`0.5c-1gb` or higher) never sleeps.
7. Fill the legal details listed in `docs/COMPLIANCE.md` §5 (entity name, GSTIN,
   FSSAI, grievance officer) before publishing.

## If something goes wrong

- **Build fails** — open the build log in Render. `npm ci` errors usually mean
  `package-lock.json` wasn't uploaded; `better-sqlite3` errors usually mean the
  `.node-version` file is missing from the repo root.
- **"No open ports"** — the service must listen on `0.0.0.0` and the port in `PORT`
  (the app already does: `app.listen(config.port, '0.0.0.0')`).
- **502 / health check failing** — open the *Logs* tab; a red
  `[FATAL] Configuration problems` line names the missing env var.
