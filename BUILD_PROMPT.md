# Kaadhale — Master Build Prompt

> Paste this whole document into any capable AI builder (v0 / Cursor / Lovable / ChatGPT / Claude / Arena) to regenerate or extend this website. It is the complete, self-contained specification. The reference implementation in this repository was built from exactly this spec.

---

## ROLE

You are a senior full-stack engineer and product designer. Build a production-grade marketing + ordering website for **Kaadhale**, a pure-vegetarian, premium South Indian restaurant in Secunderabad, India. Ship real, working features — no placeholders, no "lorem ipsum", no mocked buttons. When you finish, run a security audit against the checklist in §9 and fix every finding.

## BUSINESS FACTS (use exactly — do not invent)

- **Name:** Kaadhale · తెలుగు: కాధాలే · "Pure Vegetarian Restaurant"
- **Address:** 1-1, 8, Sarojini Devi Rd, opp. Clock Tower, Kummari Guda, Shivaji Nagar, Secunderabad, Telangana 500003
- **Phone:** +91 88857 01851 · **Hours:** every day 7:00 AM – 11:00 PM · **Plus code:** CFRW+7X Secunderabad
- **Google rating:** 4.6 (6,895 reviews) — always attributed as "as shown on Google"
- **Price band:** ₹200–400 per person (attributed: reported by 1,512 diners)
- **Services:** dine-in, takeaway, no-contact delivery; wheelchair-accessible seating; kids' high chairs & kids' menu; free Wi-Fi; free parking; family & LGBTQ+ friendly
- **Menu:** 150 items in 13 categories, pure veg, prices ₹30–₹380 — **use the owner's exact item names, descriptions and prices** (the seed data in `src/data/menu.js` is authoritative)
- **Photos:** five real photographs of the interiors (exterior/entrance, semi-open patio, main hall, arch wall with brass niches + green marble counter, dining room toward the open kitchen). Use only these for the 3D walkthrough, gallery, and About section; write descriptive alt text for each.
- **Contact email:** `hello@kaadhale.example` (placeholder — owner replaces before launch)
- **Legal name, GSTIN, FSSAI licence:** do NOT invent them. State that they are shown on the bill and at the restaurant; leave clearly-marked hooks for the owner to fill in.
- **Reviews:** do NOT write fake reviews or invent star ratings. Seed only the two real excerpts supplied from Google ("M · Local Guide", "Vihari · Local Guide") marked `source: "Google review (excerpt)"` with rating NULL. Aggregate 4.6/6,895 shown as attributed context.

## DESIGN DIRECTION

Warm, premium, cosy, authentic — not flashy. Palette drawn from the restaurant itself:
terracotta `#B1442C` · deep terracotta `#8C3520` · cream `#FAF3E7` · sand `#F4E9D6` · brass gold `#E8A33D` · green-marble `#2F5D50` · ink `#2B2118`. Rounded cards (18px), soft shadows, generous whitespace. Display serif (Fraunces) + humanist sans (DM Sans) with system fallbacks. Full **dark mode** (CSS variables + `data-theme`), remembered in localStorage. Respect `prefers-reduced-motion`. Everything responsive from 360px up.

## SITE STRUCTURE (single page, anchored sections)

1. **Header (sticky, translucent blur)**
   - Left: brand mark = circular seal (rust ring + gold steam over a tumbler, inline SVG), wordmark "Kaadhale" + small "కాధాలే · PURE VEG".
   - Top-right: search button (⌘K), dark-mode toggle, **Pure Veg badge** (green dot-in-square), **current-offer pill** (first active offer, hidden if none), hamburger on mobile.
   - **Navigation (10 items, in this order):** Menu · Reserve a Table · Special Offers · Cart (with count badge) · Your Account · Reviews · Terms & Conditions · Privacy Policy · About Us · Contact Us. Collapses into a slide-down menu ≤760px. Active-section highlighting.
2. **Hero** — full-viewport **brand seal in pure SVG** (no AI images): a double ring (brand rust outer, gold inner) draws in, a ring of 24 kolam-style gold dots pops in clockwise around it, then a **filter-coffee tumbler resting in a davara** rises into place — steel-gradient cup with a gold band, dark coffee surface, and three gold steam wisps that draw upward and drift. The motif comes from the name (*kaadha* = filter-coffee decoction). No arch, no sun. Telugu subtitle, one-paragraph intro, two CTAs ("Walk through the restaurant", "Explore the menu"), bouncing scroll cue. Respect `prefers-reduced-motion`.
3. **3D Walkthrough** — see §"3D WALKTHROUGH".
4. **Menu** — see §"MENU".
5. **Bestsellers** — horizontal rail of featured items (`.featured` flag, ~12 shown, big ordinal numbers, add-to-cart).
6. **Reserve a Table** — see §"RESERVATION".
7. **Special Offers** — active offers from DB; each card has badge + title + description + optional valid-until.
8. **Reviews** — Google aggregate chip (attributed), website summary chip, review cards, and a sign-in-gated review form (5-star radiogroup with arrow keys, 800-char textarea with counter, consent checkbox, one review per account).
9. **About** — two-paragraph story, 3-photo gallery, three fact cards (Find us + Open in Google Maps link + Call button; Hours + Good for + Amenities; At a glance stats), every fact traceable to the business facts above.
10. **Contact** — phone/email/visit/hours cards + contact form (name, email-or-phone, phone, subject, message, consent) with error/success states.
11. **FAQ** — 7 expandable `<details>` items (reservations, accounts, veg-only, pre-order, refunds, hours, payments).
12. **Thank-you band** — "Thank you for visiting. See you at the table."
13. **Footer** — brand, contact block, Explore links, Policies (Terms, Privacy, Cookie, Refund, Accessibility as modal docs with "Last updated" dates), copyright, cookie-settings link.

**Must-have UI utilities (all of them):** cookie consent banner (necessary vs accept-all, logged server-side) · site search overlay (⌘K / `/`) indexing dishes + sections + policies · back-to-top FAB · floating call FAB · mobile menu · loading skeletons + button spinners · hover states everywhere · scroll-progress bar · copy buttons (reservation no., order no.) · print stylesheet · sticky header · skip-to-content · password visibility toggle · UTM capture (first-touch → orders) · form success + error states · confirmation modals for destructive actions · "last updated" dates · expandable FAQ · dark-mode toggle.

## SLIDE DECK (not a long scroll)

The landing page is a **deck of full-viewport slides laid side by side**, one per area: Home (logo seal), 3D Walkthrough, The Menu (with Bestsellers inside its own scroll region), Reserve a Table, Special Offers, Reviews, About Us, Contact Us, FAQ, Footer & legal. `html.deck` makes `main` a horizontal scroll-snap container (`overflow-x: auto; scroll-snap-type: x mandatory`), each `[data-slide]` is `flex: 0 0 100%`, and only the active slide is visible/clickable (`is-active`, `inert` on the rest). Tall slides scroll internally inside `.slide-scroll`.

Navigation: every nav link / in-page `#id` link calls the deck controller (`window.kdGo(id)`), which switches slide, updates the hash with `replaceState`, and dispatches `kd:slide`. Also: ← → PgUp PgDn Home End, on-screen arrows, a dot strip with a counter (doubles as the scroll-progress bar), wheel over slide gutters, horizontal touch swipe. Nav highlight follows `kd:slide`. Deep links like `/#menu` open that slide. The owner dashboard removes `.deck` and is a plain scrolling page.

## 3D WALKTHROUGH (the centrepiece)

Build a **real, walkable 3D model** of the restaurant with **Three.js** (vendor `three.module.js` + `three.core.js` locally — no CDN — and add `/vendor/` to the CSP `script-src 'self'`, which is already the case). No photogrammetry is possible from five phone photos, so model the space procedurally from what the photos show:

- **Architecture (metres):** 14 m × 22 m, ceiling 3.15 m. South end (z = +12): **entrance** — plaster wall with a 5.1 m glass double door, daylight plane outside, waiting bench, menu stand. z 4…12: **terracotta patio** — brick-red ceiling, brown beams, a fat horizontal tan **duct** (cylinder r 0.3 with torus straps), **red fire pipes**, half-height east wall with glass balustrade (semi-open), pendants.
- z −10…4: **main hall** — cream ceiling with dark beams, **west wall with 4 arched niches** (extruded arch silhouette + softly emissive inner panel + marble shelf + **brass figurines** built from spheres/cylinders), green-marble wainscot, green **banquette** with cushions along the east wall, marble-top counter near the kitchen. z −14.6…−10: **kitchen block** — tiled walls, brick **arch** doorway with a green-marble **pass counter**, brass pots on a steel pass shelf, range + hood, jar shelves, pendants, warm point light. Paint a **"KAADHALE" sign** (canvas texture) on the wall above the arch.
- **Furniture:** 14 two- and four-seat tables (box marble top + black pedestal; alternate green-marble and cream-tile canvases) each with **4 cane-back chairs** (wood frame boxes + alpha-less cane-weave canvas panel, two-sided), a round table, brass tumbler + napkin on every top. **Plants**: cylinder pot + stem + 14 leaf planes with a canvas-drawn alpha leaf texture. Pendants = cone shade + emissive bulb sphere + cord. Track spots on the wall.
- **Textures:** all procedural canvas textures (`CanvasTexture`): diagonal mosaic + terrazzo floor, patio terrazzo, green marble with veins, cream speckled top, cane weave, brick, subway tile, leaf with alpha; `SRGBColorSpace`, anisotropy 8, RepeatWrapping for floors/walls.
- **Lighting:** hemisphere (warm sky / brown ground) + warm directional sun through the entrance **with a 1024 shadow map** + warm fill + low ambient; three warm PointLights in the hall, one in the kitchen. ACESFilmic tone mapping, exposure 1.12, `SRGBColorSpace` output. Keep real lights to ≤6 — the rest are emissive materials.
- **First-person controls:** eye height 1.62 m; **drag to look** (pointer events, sensitivity ~0.0034 rad/px, pitch clamp ±0.85 rad); **W A S D / arrow keys walk** at 2.3 m/s with subtle head-bob; **on-screen D-pad** on touch devices; **collision** = walkable bounds rectangle + AABB list of every table/chair cluster, banquette, pass counter, counter, plants (slide along walls by testing X and Z separately); **room buttons + numbered minimap dots** tween the camera to 5 curated viewpoints (Entrance, Open Patio, Main Hall, Arch Wall, Kitchen Pass) with eased 0.85 s interpolation and angle-wrapping; zoom buttons change FOV 40–84; fullscreen; **`[` / `]`** cycle rooms. Floating **3D hotspot labels** (project world anchor → NDC → CSS transform, show only the 2 nearest that are on-screen, fade with distance) opening an info card.
- **HUD:** place chip "03 / 05 · Main Hall", compass disc that rotates with yaw, "Drag to look around · W A S D to walk" hint pill that fades after 5 s, loading overlay with progress, room list beside the stage, **"Explore the Menu"** button.
- **Performance & resilience:** don't render when the canvas is off-screen (`IntersectionObserver`) or the tab is hidden; auto-degrade once (shadows off, pixelRatio 1) if sustained fps < 22 in the first seconds; cap pixelRatio at 2; `ResizeObserver` resize. **If WebGL is unavailable, fall back to the photo-based 2D/WebGL cylinder tour** (keep `tour.js` for this). No console errors in either path.

## MENU

- Full menu from the DB, grouped by 13 categories with taglines; category chips (All + each category), live **in-menu search**, skeleton cards while loading, empty state.
- Card: veg mark, name, price (₹, en-IN), 3-line clamped description, Favourite tag if featured, Add button that becomes a − qty + stepper. All shared steppers (menu + bestsellers + cart) stay in sync via a tiny store (localStorage, pub/sub).
- Note under grid: prices in ₹, taxes at checkout, allergy line.

## RESERVATION

- Rules: **bookable window = today + 5 days (IST)**, **one-hour slots 07:00–22:00**, **25 of 40 tables reservable**, **₹100 advance**, **OTP-verified account required**, 3 upcoming bookings max per user, one booking per user per slot.
- UI steps: 1 Pick a day (Today/Tomorrow/weekday chips) → 2 Pick an hour (chip grid; past slots disabled & marked "passed", **fully booked shows a "Booked" tag**, partially booked shows "n booked", other slots show free count) → 3 Pick a table (5×5 map of tables 1–25; booked tables hatched + "Booked", chosen = brand colour) → 4 Details (guests, occasion, name, phone; summary line updates live; submit disabled until ready).
- Submit → creates a `pending_payment` reservation with ref `KDL-R…` + payment → mock (explicitly labelled dev gateway) or **Razorpay** (Orders API + HMAC handshake verify + webhook). On success: confirmation modal with the **reservation number** in a big copyable block + summary; availability grid refreshes so the table shows Booked; "Your upcoming bookings" strip lists the booking with Copy + Cancel (confirm modal; refund note per policy: full refund ≥24 h before, non-refundable inside 24 h).

## ORDERS / CART

- Cart drawer: line items with steppers, mode segmented control (**Delivery / Takeaway / Dine-in pre-order**), live bill (subtotal, GST 5%, delivery ₹49 free over ₹499, total), checkout button.
- Checkout modal (login required): name, phone (prefilled), address only for delivery, kitchen notes → `POST /api/orders` **server-side re-pricing** → payment → success modal with order number (copyable) + paid bill.
- Account drawer: profile card, reservations list (copy/cancel), orders list (status badges, cancel while `placed`, "complete payment" for unpaid), logout (confirm modal). Admin sees an "Open the owner dashboard" button.
- Order lifecycle: `pending_payment → placed → accepted → preparing → ready → completed` (+ `rejected`, `cancelled` — paid cancels flag a refund).

## AUTH

- Signup (name, email **or** phone, password ≥8 with letter+number, consent checkbox) → **6-digit OTP** (hashed, 10-min expiry, 5 attempts, resend) → verified → session. Login supports email or phone; unverified accounts get an OTP prompt. Password show/hide toggle.
- Sessions: opaque 256-bit token, sha256 stored, `HttpOnly; SameSite=Lax` (+Secure prod) cookie, CSRF token per session returned by `/api/auth/me` and required as `X-CSRF-Token` on every non-GET.
- **RBAC:** signup email == `ADMIN_EMAIL` env → role `admin`. Everyone else `customer`.

## ADMIN DASHBOARD (owner)

Full-screen view (`#admin`) reachable only from the account drawer when `role === admin`. Tabs: **Overview** (stat cards: orders today, paid revenue, upcoming reservations, customers, reviews; 14-day orders bar chart; latest orders/reservations; top items; busiest slots) · **Orders** (filter by status; Accept / Reject / Prepare / Ready / Complete / Cancel with confirm on destructive; refund flagged on paid cancels) · **Reservations** (Seated & done / No-show / Cancel) · **Customers** (name, contact, joined, orders count, spend, reservations count + **Message** button → writes to the customer's inbox) · **Menu & Prices** (inline price/description edits, Featured + Available toggles, Save per row) · **Offers** (CRUD; active flag; valid-until; badge) · **Captions & Photos** (all `site_content` captions editable; gallery slot picker + required alt text + caption) · **Reviews** (Hide/Publish) · **Inbox** (contact messages).
**Hard rule:** the admin can manage content and see customers, but can never read server files, env vars, or DB internals — the API returns only whitelisted columns and no filesystem routes exist.

## LEGAL / POLICY PAGES (modals with "Last updated")

Terms & Conditions · Privacy Policy (written with reference to India's **DPDP Act 2023**: purpose, minimisation, retention, rights incl. nomination, grievance contact) · Cookie Policy · Refund & Cancellation Policy · Accessibility Statement (WCAG 2.2 AA). Footer shows the last-updated date. No fake claims, no fake reviews, consent on every form, no third-party trackers/embeds (link out to Google Maps instead of embedding; Razorpay JS only on payment).

## TECH STACK (reference implementation)

Node 20 + Express 5 · better-sqlite3 (WAL) · helmet · express-rate-limit · bcryptjs (cost 12) · zod · dotenv · **Three.js 0.187 vendored locally** for the 3D walkthrough · vanilla ES-module frontend (no framework, no build step) · Razorpay Checkout (lazy) + clearly-labelled mock gateway for dev. DB in `./data` **outside** `public/`. Seed script inserts menu (150 items), gallery (5 photos w/ alt), offers (factual only), 2 real review excerpts.

## SECURITY REQUIREMENTS — audit and fix ALL of these before you call it done

1. **Secrets:** `.env` git-ignored; `.env.example` blank; boot fails if `SESSION_SECRET` < 64 chars in prod, `ADMIN_EMAIL` unset, or `OTP_DEV_MODE=true`; static server serves only `public/` (verify `/.env`, `/src/db.js`, `/data/*.db`, `/package.json` → 404); SPA fallback must 404 dot-segments; scan `git log -p` for secrets.
2. **Auth & access:** admin API behind `requireAdmin`, non-admins get **404** (not 403 — don't confirm the surface exists); no admin link on the public site; bcrypt cost 12; dummy-compare on unknown users; generic login errors; opaque hashed session tokens; HttpOnly SameSite=Lax Secure cookies; new token on every login; server-side logout; audit log for admin actions.
3. **Input & API:** zod on every payload + `cleanText()` baseline; escape every interpolation client-side (`esc()`), never `innerHTML` raw user data; CSP `script-src 'self'` (+Razorpay only); 100% parameterised SQL; rate limits (global + login 20/15m, OTP 12/15m, bookings 30/h, orders 25/h, reviews 10/h, contact 15/h); JSON body limit 32kb; **server re-prices orders**; HMAC verify Razorpay handshake + raw-body webhook; partial unique index to prevent double-booking; booking window/enum/length validation; generic JSON errors, no stack traces, no debug mode.
4. **Config & headers:** helmet CSP (`default-src 'self'`, `object-src 'none'`, `frame-ancestors 'self'`, `base-uri 'self'`, `form-action 'self'`), nosniff, referrer-policy, HSTS in prod, no `X-Powered-By`; CORS = same-origin + explicit allowlist only (no wildcard); same-origin enforcement on all state-changing requests.
5. **DB & deps:** DB outside web root; least-privilege projections (never return password hashes, OTPs, sessions); fresh dependency install; `npm audit` clean; remove unused packages; no deprecated imports.
6. **Deliver** `docs/SECURITY_AUDIT.md` listing every finding (what, why, fix) and a runnable `scripts/smoke-test.sh` proving it (target 70+ assertions: headers, exposure, auth, CSRF, RBAC, pricing tamper, double-booking, rate limits, injection probes).

## ACCEPTANCE CRITERIA

- Every section renders with real data; no console errors; works at 360px, 768px, 1366px.
- Homepage's own assets stay lean (the 2 MB Three.js vendor bundle is the only heavy file; the photos are WebP/JPG) and first paint has no JS errors. The 3D walk renders, walks (collision works), jumps between rooms, and falls back to the photo tour when WebGL is off.
- Full journey passes in a headless browser: signup→OTP→reserve→pay→confirmed (ref visible, table shows Booked) → order→pay→placed → review→published → logout → admin login → accept order → edit price → all 9 tabs render.
- `scripts/smoke-test.sh` → 0 failures.
- Wording is honest: no fake reviews, no invented discounts, no "best/#1" claims, GSTIN/FSSAI never fabricated.
- Accessibility: keyboard-only walkthrough works (nav, modal focus-trap, star rating, tour arrows); every image has alt text; contrast ≥ 4.5:1 body text in both themes.
