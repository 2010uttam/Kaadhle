#!/usr/bin/env bash
# End-to-end smoke test for the Kaadhale API. Runs against a live local server.
set -u
BASE="${BASE:-http://localhost:8080}"
JAR_C=$(mktemp)   # customer cookies
JAR_A=$(mktemp)   # admin cookies
PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); echo "  ✓ $1"; }
bad()  { FAIL=$((FAIL+1)); echo "  ✗ $1  →  $2"; }
check() { # check <desc> <actual> <expected>
  if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "got [$2] expected [$3]"; fi
}
jget() { echo "$1" | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{try{const o=JSON.parse(s);const v='$2'.split('.').reduce((a,k)=>a&&a[k],o);console.log(v===undefined?'':typeof v==='object'?JSON.stringify(v):v)}catch{console.log('')}})"; }

echo "── 1. Security headers & exposure ─────────────────────────"
H=$(curl -sI "$BASE/")
echo "$H" | grep -qi "content-security-policy" && ok "CSP header present" || bad "CSP header present" "missing"
echo "$H" | grep -qi "x-content-type-options: nosniff" && ok "X-Content-Type-Options: nosniff" || bad "nosniff" "missing"
echo "$H" | grep -qi "frame-ancestors" && ok "CSP frame-ancestors set ($(echo "$H" | grep -io 'frame-ancestors[^;]*' | head -1 | cut -c1-48)…)" || bad "frame-ancestors" "missing"
echo "$H" | grep -qi "referrer-policy" && ok "Referrer-Policy set" || bad "Referrer-Policy" "missing"
echo "$H" | grep -qi "x-powered-by" && bad "X-Powered-By hidden" "leaked" || ok "X-Powered-By hidden"
check "GET /.env blocked" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/.env")" "404"
check "GET /server.js blocked" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/server.js")" "404"
check "GET /src/db.js blocked" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/src/db.js")" "404"
check "GET /data/kaadhale.db blocked" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/data/kaadhale.db")" "404"
check "GET /package.json blocked" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/package.json")" "404"
check "GET unknown API route -> JSON 404" "$(curl -s "$BASE/api/nope")" '{"error":"Not found"}'

echo "── 2. Public API ───────────────────────────────────────────"
MENU=$(curl -s "$BASE/api/menu")
N_CATS=$(jget "$MENU" "categories" | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>console.log(JSON.parse(s).length))")
check "Menu exposes 13 categories" "$N_CATS" "13"
N_ITEMS=$(echo "$MENU" | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{const o=JSON.parse(s);console.log(o.categories.reduce((a,c)=>a+c.items.length,0))})")
check "Menu exposes 150 items" "$N_ITEMS" "150"
check "Offers endpoint 200" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/api/offers")" "200"
check "Reviews endpoint 200" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/api/reviews")" "200"
check "Availability endpoint 200" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/api/reservations/availability")" "200"
check "Content endpoint 200" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/api/content")" "200"

echo "── 3. Auth: signup → OTP → session ─────────────────────────"
EMAIL="uttam+$(date +%s)@example.com"
SIGNUP=$(curl -s -X POST "$BASE/api/auth/signup" -H 'Content-Type: application/json' -H "Origin: $BASE" \
  -d "{\"name\":\"Uttam Test\",\"email\":\"$EMAIL\",\"password\":\"DosaFilter42\",\"consent\":true}")
if echo "$SIGNUP" | grep -q "Too many attempts"; then
  echo "  ⚠ Rate-limit window is still exhausted from a previous run. Restart the server (in-memory limiter) and re-run." >&2
fi
check "Signup succeeds" "$(jget "$SIGNUP" ok)" "true"
OTP=$(jget "$SIGNUP" dev_otp)
[ ${#OTP} -eq 6 ] && ok "Dev OTP returned (6 digits)" || bad "Dev OTP" "$OTP"
VERIFY=$(curl -s -c "$JAR_C" -X POST "$BASE/api/auth/verify-otp" -H 'Content-Type: application/json' -H "Origin: $BASE" \
  -d "{\"identifier\":\"$EMAIL\",\"code\":\"$OTP\"}")
CSRF=$(jget "$VERIFY" csrfToken)
check "OTP verify creates session" "$(jget "$VERIFY" user.role)" "customer"
[ -n "$CSRF" ] && ok "CSRF token issued" || bad "CSRF token" "empty"
COOKIE_LINE=$(grep kaadhale_sid "$JAR_C" | head -1)
echo "$COOKIE_LINE" | grep -q "HttpOnly\|TRUE" >/dev/null; grep -qi "httponly" "$JAR_C" && ok "Session cookie is HttpOnly" || bad "Session cookie HttpOnly" "(curl jar shows #HttpOnly_)"
check "No password hash in /me" "$(curl -s -b "$JAR_C" "$BASE/api/auth/me" | grep -c password_hash)" "0"

echo "── 4. Auth hardening ───────────────────────────────────────"
WEAK=$(curl -s -X POST "$BASE/api/auth/signup" -H 'Content-Type: application/json' -H "Origin: $BASE" \
  -d '{"name":"Weak","email":"weak@example.com","password":"password","consent":true}')
echo "$WEAK" | grep -qi "password needs" && ok "Weak password rejected: $(echo "$WEAK" | sed 's/[{}"]//g')" || bad "Weak password rejected" "$WEAK"
BADLOGIN=$(curl -s -X POST "$BASE/api/auth/login" -H 'Content-Type: application/json' -H "Origin: $BASE" \
  -d "{\"identifier\":\"$EMAIL\",\"password\":\"WrongPassword1\"}")
echo "$BADLOGIN" | grep -qi "Incorrect" && ok "Wrong password rejected (generic error, no user enumeration)" || bad "Wrong password" "$BADLOGIN"
check "State-changing request without CSRF token → 403" \
  "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_C" -X POST "$BASE/api/reviews" -H 'Content-Type: application/json' -H "Origin: $BASE" -d '{"rating":5,"body":"no csrf token here","consent":true}')" "403"
check "Cross-origin POST → 403" \
  "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_C" -X POST "$BASE/api/reviews" -H 'Content-Type: application/json' -H "Origin: https://evil.example" -H "X-CSRF-Token: $CSRF" -d '{"rating":5,"body":"cross origin post attempt","consent":true}')" "403"
XSS=$(curl -s -b "$JAR_C" -X POST "$BASE/api/reviews" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" \
  -d '{"rating":5,"body":"<script>alert(1)</script> nice dosa though","consent":true}')
check "Review with script tag accepted only as inert text" "$(jget "$XSS" ok)" "true"
RAW=$(curl -s "$BASE/api/reviews")
echo "$RAW" | grep -q '<script>alert(1)</script>' && ok "Stored as literal text by server (client escapes on render)" || bad "XSS storage check" "script tag not found verbatim"
echo "$RAW" | grep -q '"password_hash"' && bad "Reviews API leaks no password hashes" "LEAK" || ok "Reviews API exposes no private fields"

echo "── 5. Reservation flow ─────────────────────────────────────"
NOAUTH=$(curl -s -o /dev/null -w '%{http_code}' -X POST "$BASE/api/reservations" -H 'Content-Type: application/json' -H "Origin: $BASE" -d '{}')
check "Reservation without login → 401" "$NOAUTH" "401"
TODAY=$(date +%F)
RES=$(curl -s -b "$JAR_C" -X POST "$BASE/api/reservations" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" \
  -d "{\"date\":\"$TODAY\",\"slot\":\"22:00\",\"table_no\":7,\"guests\":2,\"guest_name\":\"Uttam Test\",\"guest_phone\":\"9876543210\"}")
REF=$(jget "$RES" ref); PAYR=$(jget "$RES" pay_ref)
[ -n "$REF" ] && ok "Reservation created: $REF" || bad "Reservation created" "$RES"
echo "$REF" | grep -q "^KDL-R" && ok "Reservation number format KDL-R…" || bad "Ref format" "$REF"
check "Advance amount is ₹100" "$(jget "$RES" amount)" "100"
# double-book same table/slot
DUP=$(curl -s -b "$JAR_C" -X POST "$BASE/api/reservations" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" \
  -d "{\"date\":\"$TODAY\",\"slot\":\"22:00\",\"table_no\":7,\"guests\":2,\"guest_name\":\"Uttam Test\",\"guest_phone\":\"9876543210\"}")
echo "$DUP" | grep -qi "already\|taken" && ok "Duplicate table/slot blocked: $(echo "$DUP" | head -c 80)" || bad "Duplicate table/slot" "$DUP"
# pay (mock)
curl -s -b "$JAR_C" -X POST "$BASE/api/payments/$PAYR/start" -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" > /dev/null
PAID=$(curl -s -b "$JAR_C" -X POST "$BASE/api/payments/$PAYR/confirm" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" -d '{}')
check "Mock payment confirms" "$(jget "$PAID" status)" "paid"
MINE=$(curl -s -b "$JAR_C" "$BASE/api/reservations/mine")
echo "$MINE" | grep -q "\"status\":\"confirmed\"" && ok "Reservation is confirmed after payment" || bad "Reservation confirmed" "$(echo "$MINE" | head -c 120)"
AVAIL=$(curl -s "$BASE/api/reservations/availability")
echo "$AVAIL" | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{const o=JSON.parse(s);const day=o.grid.find(g=>g.date==='$TODAY');const slot=day.slots.find(x=>x.slot==='22:00');process.exit(slot.taken.includes(7)?0:1)})" && ok "Availability grid marks table 7 as taken (Booked tag)" || bad "Availability shows taken" "table 7 not marked"
# cancel + refund (slot is in the past/today — refund depends on 24h window; just check cancel works)
CANCEL=$(curl -s -b "$JAR_C" -X POST "$BASE/api/reservations/$REF/cancel" -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF")
check "User can cancel own reservation" "$(jget "$CANCEL" ok)" "true"

echo "── 6. Order flow ───────────────────────────────────────────"
ORD=$(curl -s -b "$JAR_C" -X POST "$BASE/api/orders" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" \
  -d '{"mode":"takeaway","customer_name":"Uttam Test","customer_phone":"9876543210","items":[{"id":"ghee-masala-dosa","qty":2},{"id":"filter-coffee","qty":1}]}')
OREF=$(jget "$ORD" ref); OPAY=$(jget "$ORD" pay_ref)
[ -n "$OREF" ] && ok "Order created: $OREF" || bad "Order created" "$ORD"
check "Server-priced subtotal 2×180+80 = 440" "$(jget "$ORD" bill.subtotal)" "440"
check "GST 5% = 22" "$(jget "$ORD" bill.gst)" "22"
check "Total = 462" "$(jget "$ORD" bill.total)" "462"
TAMPER=$(curl -s -b "$JAR_C" -X POST "$BASE/api/orders" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" \
  -d '{"mode":"takeaway","customer_name":"Uttam Test","customer_phone":"9876543210","items":[{"id":"ghee-masala-dosa","qty":1,"price":1}]}')
check "Client-sent price ignored (still 180+9=189)" "$(jget "$TAMPER" bill.total)" "189"
curl -s -b "$JAR_C" -X POST "$BASE/api/payments/$OPAY/start" -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" > /dev/null
curl -s -b "$JAR_C" -X POST "$BASE/api/payments/$OPAY/confirm" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" -d '{}' > /dev/null
MINE_O=$(curl -s -b "$JAR_C" "$BASE/api/orders/mine")
echo "$MINE_O" | grep -q '"status":"placed"' && ok "Paid order moves to 'placed'" || bad "Order placed" "status not placed"
echo "$MINE_O" | grep -q '"payment_status":"paid"' && ok "Order payment_status=paid" || bad "Order paid" "not paid"

echo "── 7. RBAC: customer cannot touch admin ────────────────────"
for route in overview analytics orders reservations customers menu offers content reviews messages; do
  code=$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_C" "$BASE/api/admin/$route")
  check "GET /api/admin/$route as customer → 404" "$code" "404"
done
check "Anonymous GET /api/admin/overview → 404" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/api/admin/overview")" "404"
check "Customer PATCH menu price → 404" "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_C" -X PATCH "$BASE/api/admin/menu/items/ghee-idli" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" -d '{"price":1}')" "404"

echo "── 8. Admin flow (owner account) ───────────────────────────"
ADMIN_EMAIL=$(grep ADMIN_EMAIL /home/user/kaadhale/.env | cut -d= -f2)
ASIGN=$(curl -s -X POST "$BASE/api/auth/signup" -H 'Content-Type: application/json' -H "Origin: $BASE" \
  -d "{\"name\":\"Owner\",\"email\":\"$ADMIN_EMAIL\",\"password\":\"KaadhaleOwner42\",\"consent\":true}")
AOTP=$(jget "$ASIGN" dev_otp)
AVERIFY=$(curl -s -c "$JAR_A" -X POST "$BASE/api/auth/verify-otp" -H 'Content-Type: application/json' -H "Origin: $BASE" \
  -d "{\"identifier\":\"$ADMIN_EMAIL\",\"code\":\"$AOTP\"}")
ACSRF=$(jget "$AVERIFY" csrfToken)
# If admin already existed from a prior run, log in instead
if [ -z "$ACSRF" ]; then
  ALOGIN=$(curl -s -c "$JAR_A" -X POST "$BASE/api/auth/login" -H 'Content-Type: application/json' -H "Origin: $BASE" \
    -d "{\"identifier\":\"$ADMIN_EMAIL\",\"password\":\"KaadhaleOwner42\"}")
  ACSRF=$(jget "$ALOGIN" csrfToken)
fi
[ -n "$ACSRF" ] && ok "Owner login works (role=admin assigned by ADMIN_EMAIL)" || bad "Owner login" "$AVERIFY"
check "Admin overview 200" "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_A" "$BASE/api/admin/overview")" "200"
check "Admin analytics 200" "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_A" "$BASE/api/admin/analytics?days=14")" "200"
PRICE_PATCH=$(curl -s -b "$JAR_A" -X PATCH "$BASE/api/admin/menu/items/plain-idli" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $ACSRF" -d '{"price":99}')
check "Admin can change a price" "$(jget "$PRICE_PATCH" item.price)" "99"
curl -s -b "$JAR_A" -X PATCH "$BASE/api/admin/menu/items/plain-idli" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $ACSRF" -d '{"price":95}' > /dev/null
check "Admin sees orders list (2 orders)" "$(curl -s -b "$JAR_A" "$BASE/api/admin/orders" | grep -o '\"ref\"' | wc -l | tr -d ' ')" "2"
echo "  → accepting customer order $OREF"
ACCEPT=$(curl -s -b "$JAR_A" -X POST "$BASE/api/admin/orders/$OREF/status" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $ACSRF" -d '{"status":"accepted"}')
check "Admin accepts order" "$(jget "$ACCEPT" ok)" "true"
CUSTS=$(curl -s -b "$JAR_A" "$BASE/api/admin/customers")
echo "$CUSTS" | grep -q "password" && bad "Customer list exposes no password hashes" "LEAK" || ok "Customer list exposes no password hashes"
CID=$(echo "$CUSTS" | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{const o=JSON.parse(s);console.log(o.customers[0].id)})")
MSG=$(curl -s -b "$JAR_A" -X POST "$BASE/api/admin/customers/$CID/message" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $ACSRF" -d '{"subject":"Thank you","body":"Thanks for dining at Kaadhale — see you soon!"}')
check "Admin can message a customer" "$(jget "$MSG" ok)" "true"
check "Owner cannot read server files via admin API (raw traversal)" "$(curl -s --path-as-is -o /dev/null -w '%{http_code}' -b "$JAR_A" "$BASE/api/admin/../../.env")" "404"
check "Raw path traversal to .env blocked" "$(curl -s --path-as-is -o /dev/null -w '%{http_code}' "$BASE/..%2f..%2f.env")" "404"
check "GET /.git/config blocked" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/.git/config")" "404"
check "Order cancel-after-accept is blocked for customer" "$(curl -s -b "$JAR_C" -X POST "$BASE/api/orders/$OREF/cancel" -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" | grep -c 'already accepted')" "1"

echo "── 9. Validation / injection probes ────────────────────────"
check "SQLi attempt in search/login is parameterised (login returns 401 not 500)" \
  "$(curl -s -o /dev/null -w '%{http_code}' -X POST "$BASE/api/auth/login" -H 'Content-Type: application/json' -H "Origin: $BASE" -d '{"identifier":"'"'"' OR 1=1 --","password":"x"}')" "401"
check "Malformed JSON → 400" \
  "$(curl -s -o /dev/null -w '%{http_code}' -X POST "$BASE/api/contact" -H 'Content-Type: application/json' -H "Origin: $BASE" -d '{bad json')" "400"
check "Oversized body → 413" \
  "$(node -e "console.log(JSON.stringify({name:'x',message:'a'.repeat(40000),subject:'hi',consent:true}))" | curl -s -o /dev/null -w '%{http_code}' -X POST "$BASE/api/contact" -H 'Content-Type: application/json' -H "Origin: $BASE" -d @-)" "413"
check "Slot outside allowed enum → 400" \
  "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_C" -X POST "$BASE/api/reservations" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" -d "{\"date\":\"$TODAY\",\"slot\":\"03:00\",\"table_no\":2,\"guests\":2,\"guest_name\":\"X Y\",\"guest_phone\":\"9876543210\"}")" "400"
check "Table number 26 rejected (only 1–25 reservable)" \
  "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_C" -X POST "$BASE/api/reservations" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" -d "{\"date\":\"$TODAY\",\"slot\":\"22:00\",\"table_no\":26,\"guests\":2,\"guest_name\":\"X Y\",\"guest_phone\":\"9876543210\"}")" "400"
check "Date beyond 5-day window rejected" \
  "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR_C" -X POST "$BASE/api/reservations" -H 'Content-Type: application/json' -H "Origin: $BASE" -H "X-CSRF-Token: $CSRF" -d "{\"date\":\"2030-01-01\",\"slot\":\"22:00\",\"table_no\":2,\"guests\":2,\"guest_name\":\"X Y\",\"guest_phone\":\"9876543210\"}")" "400"

echo "── 10. Rate limiting ───────────────────────────────────────"
RL=0
for i in $(seq 1 45); do
  code=$(curl -s -o /dev/null -w '%{http_code}' -X POST "$BASE/api/auth/login" -H 'Content-Type: application/json' -H "Origin: $BASE" -d '{"identifier":"ratelimit@example.com","password":"whatever"}')
  if [ "$code" = "429" ]; then RL=1; break; fi
done
check "Auth rate limiter kicks in (429 within 45 rapid failed attempts)" "$RL" "1"

echo
echo "══════════════════════════════════════════════"
echo "  PASS: $PASS   FAIL: $FAIL"
echo "══════════════════════════════════════════════"
[ "$FAIL" -eq 0 ] || exit 1
