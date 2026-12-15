# Kaadhale — Legal & Compliance Checklist (India)

**Prepared:** 15 December 2026 · This is an engineering compliance checklist, **not legal advice** — have a lawyer review before launch.

## 1. Documents on the site (all reachable from the footer)

| Document | Where | What it covers |
|---|---|---|
| Terms & Conditions | Footer → modal | accounts, reservations (₹100 advance, 5-day window, 24h cancel), orders & payments, reviews policy, acceptable use, liability, Secunderabad jurisdiction |
| Privacy Policy | Footer → modal | data collected, purposes, **what we don't do** (no selling, no ad trackers), sharing, retention, DPDP rights (access, correction, erasure, withdrawal, nomination), grievance contact |
| Cookie Policy | Footer + cookie banner | exactly two categories: strictly-necessary (session, preferences) and optional analytics (currently not loaded); how to change choice |
| Refund & Cancellation Policy | Footer → modal | reservation advance rules, order cancellation window, rejection refunds, 5–7 day refund timelines |
| Accessibility Statement | Footer → modal | WCAG 2.2 AA target, what's done, feedback channel |
| FAQ | Section on page | expandable answers for reservations, accounts, veg-only, pre-order, refunds, hours, payments |

Every document shows **“Last updated: 15 December 2026”** (and the footer shows the date).

## 2. Cookie consent — do we need it?
**Yes.** The site sets a login-session cookie (`kaadhale_sid` — strictly necessary, no consent needed) and writes theme/cart to localStorage (functional). Optional analytics are **off until consent**. The banner offers “Only what's needed” vs “Accept all”, stores the choice, and logs a consent record (`/api/consent` → `consents` table with timestamp + policy version). A “Cookie settings” link in the footer re-opens the choice. **No third-party trackers, pixels, embeds or maps are loaded** — the only third-party scripts are Google Fonts (stylesheets, no cookies) and Razorpay Checkout (only when the user pays with Razorpay).

## 3. Form consent
Every personal-data form carries an explicit, un-prechecked consent statement: signup (Terms + Privacy + OTP notice), review form (publication consent), contact form (reply consent), cookie banner (per-category). Consent timestamps are stored (`users.consent_at`, `reviews.consent_at`, `consents`).

## 4. Data minimisation
- Browsing needs no data at all.
- Signup: name + one of email/phone + password (hashed). No address book, no DOB, no gender.
- Orders: only what's needed to deliver/prepare (address only for delivery orders).
- Reviews: first name + text (one per verified account).
- Admin sees a narrow customer projection (contact, counts, spend) — no passwords, no security data.
- OTPs are hashed, expire in 10 min, and are purged.

## 5. India's DPDP Act, 2023 — practical checklist
- [x] Notice of purpose for each collection point (forms + Privacy Policy).
- [x] Consent free, specific, informed, and withdrawable (cookie settings, contact email).
- [x] No “take-it-or-leave-it” bundling beyond what the law accepts — the site works without optional analytics.
- [x] Data principal rights described + a named contact (`hello@kaadhale.example`) with 30-day response commitment.
- [x] Retention schedule stated per data type; security safeguards described (bcrypt, hashed sessions, RBAC).
- [ ] **Owner to do:** confirm the legal entity name, registered address, GSTIN and FSSAI licence number and display them in the footer + invoices (the site currently says they're shown “on your bill and at the restaurant” rather than inventing numbers).
- [ ] **Owner to do:** appoint the grievance officer and put their name/email in the Privacy Policy §10.
- [ ] **Owner to do:** if personal data of children is ever collected (it shouldn't be — 18+ in Terms), prohibit it explicitly in the onboarding copy.
- [ ] **Owner to do:** breach-notification procedure to the Data Protection Board + affected users (required “as soon as practicable”).
- [ ] **Owner to do:** sign DPAs with the payment gateway and the OTP delivery vendor (SMS/email provider).

## 6. Honesty checks (reviews, claims, prices)
- **No fake reviews.** The only non-website reviews are the **two real excerpts** from the owner's own Google listing, attributed to “Google review (excerpt)” with no star rating invented (the listing didn't include per-review stars). Website reviews require a verified account and are one-per-account. The 4.6 / 6,895 aggregate is labelled “as shown on Google” and is an attributed aggregate, not editorial.
- **No unsupported claims.** “Pure vegetarian” is the owner's stated positioning. “100%” is used only for that. No “best in Hyderabad”, no “#1”, no invented awards. The stat “₹200–400 per person” is attributed (“reported by 1,512 diners” as on Google).
- **Prices** come verbatim from the owner's menu; the site labels photos as indicative and states GST is added at checkout.
- **Copy honesty:** “Since the first filter coffee” is a poetic line — replace with a founding year if you have one and want it factual.

## 7. Image copyright
The five photographs were supplied by the owner (“here i will give you photos…”) and are used with permission for the 3D tour, hero, about-gallery and menu. **Owner to confirm** they own or have licensed these photos (e.g., taken by staff, or licensed from the photographer) and, if a photographer's credit is required, add it to the About section. No stock or scraped imagery is used anywhere on the site.

## 8. Third-party embeds
- Google Fonts stylesheet (no cookies; can be self-hosted before launch if you want zero external calls — one line change in `index.html`).
- Razorpay Checkout JS — loaded on demand for payments only; governed by Razorpay's own privacy policy (disclosed in Cookie Policy).
- The map is **not** embedded (to avoid Google's cookie-bearing embed); the About section links out to Google Maps instead — no third-party cookies.

## 9. Accessibility (WCAG 2.2 AA target)
- Skip-to-content link; full keyboard support (tour arrow keys, star rating radiogroup arrow keys, focus-trapped modal with focus restore, Esc closes layers).
- Alt text on **every** image (stored per photo in the DB and editable by the admin); decorative SVGs `aria-hidden`.
- Contrast: palette checked — body text ≥ 4.5:1 in both themes; the faint ink was darkened from `#8A7A6B` (3.77:1 on cream) to `#7A6A5B` (~4.7:1).
- Forms: visible labels, `aria-invalid`, error regions `role="alert"`, success `role="status"`, password show/hide button with `aria-pressed`.
- Reduced-motion honoured (`prefers-reduced-motion`).
- 3D tour has a text alternative: room descriptions beside it + all photos captioned.

## 10. Other risks flagged
| Risk | Status |
|---|---|
| Children's data | Terms require 18+; Privacy §8 states the site is not directed at under-18s. |
| Cross-border processing | All data lives in your own database; if hosting outside India, update Privacy §4 (DPDP allows it subject to conditions). |
| Unclaimed/unlicensed menu items | Prices are the owner's; the site adds no new items. Seasonal items labelled “(Seasonal)”. |
| Food allergies | Checkout notes field + Terms §4 says kitchen handles nuts/dairy; consider a mandatory allergen note on checkout before launch. |
| “Halal food” listed on the Google listing | We did **not** repeat this claim on the site (it conflicts with a pure-veg positioning from the owner's brief); owner should decide and, if correct, state it factually. |
| GST / invoice requirement | The order confirmation shows subtotal/GST/total; owner must add GSTIN + legal name on receipts per CGST rules. |
| Consumer Protection (E-Commerce) Rules, 2020 | Seller identity, contact, grievance officer and refund policy are all required and present — add the GSTIN/legal name to close the gap. |
| Trademark | “Kaadhale” — owner should confirm the mark is theirs or file one; the site uses it as supplied. |
