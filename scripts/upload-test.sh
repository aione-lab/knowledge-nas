#!/usr/bin/env bash
# Acceptance test for FEAT-003 (spec P1-04): attachments and images upload and
# download when signed in, oversized uploads are refused, and direct file/image
# URLs give nothing to anonymous users.
#
# Usage: scripts/upload-test.sh
#
# Runs against the running stack through the proxy (APP_URL). Creates a book,
# page, attachment and gallery image via the API, then deletes the book.
# Sends ~110 MB of test uploads. Needs the fresh-install admin account
# (admin@admin.com / password) and AUTH_METHOD=standard.
# Meant for CI and throwaway stacks, not production.
set -euo pipefail
# shellcheck source=scripts/_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"
# shellcheck source=scripts/_admin_api.sh
source "$(dirname "${BASH_SOURCE[0]}")/_admin_api.sh"

BASE="$(env_get APP_URL https://localhost:8443)"
BASE="${BASE%/}"
ADMIN_EMAIL="${DRILL_ADMIN_EMAIL:-admin@admin.com}"
ADMIN_PASSWORD="${DRILL_ADMIN_PASSWORD:-password}"
LIMIT_MB="$(env_get FILE_UPLOAD_SIZE_LIMIT 50)"
PROXY_MAX="$(env_get PROXY_MAX_BODY 55MB)"
[[ "$LIMIT_MB" =~ ^[0-9]+$ ]] || die "FILE_UPLOAD_SIZE_LIMIT must be a whole number of MB"
[[ "$PROXY_MAX" =~ ^([0-9]+)MB$ ]] || die "this test expects PROXY_MAX_BODY in the form <n>MB"
PROXY_BYTES=$(( BASH_REMATCH[1] * 1000000 ))
# BookStack validates max:<LIMIT*1000> KiB.
APP_BYTES=$(( LIMIT_MB * 1000 * 1024 ))
(( PROXY_BYTES > APP_BYTES + 1000000 )) \
  || die "PROXY_MAX_BODY ($PROXY_MAX) must be at least 1 MB above FILE_UPLOAD_SIZE_LIMIT ($APP_BYTES bytes)"

TMP="$(mktemp -d)"
BOOK_ID=""
# shellcheck disable=SC2317  # invoked by trap
cleanup() {
  if [[ -n "$BOOK_ID" ]]; then api DELETE "books/$BOOK_ID" >/dev/null 2>&1 || true; fi
  rm -rf "$TMP"
}
trap cleanup EXIT

FAILED=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILED=1; }

# upload_code FILE — HTTP status of an attachment upload; body in $TMP/upload.out
upload_code() {
  # A server that refuses mid-upload can make curl exit non-zero; keep the status.
  curl -k -s -o "$TMP/upload.out" -w '%{http_code}' --max-time 300 -X POST \
    -H "Authorization: Token $TOKEN_ID:$TOKEN_SECRET" -H 'Accept: application/json' \
    -F "name=$(basename "$1")" -F "uploaded_to=$PAGE_ID" -F "file=@$1" "$BASE/api/attachments" || true
}

# anon URL — status and redirect target without any cookie; body in $TMP/anon.out
anon() { curl -k -s -o "$TMP/anon.out" -w '%{http_code} %{redirect_url}' --max-time 15 "$1"; }

wait_healthy
login || die "cannot log in as $ADMIN_EMAIL — test needs a fresh stack with AUTH_METHOD=standard"
create_api_token upload-test
MARKER="up-$(openssl rand -hex 6)"
BOOK_ID="$(api POST books -H 'Content-Type: application/json' -d "{\"name\":\"Upload test $MARKER\"}" | json_field id)"
PAGE_ID="$(api POST pages -H 'Content-Type: application/json' \
  -d "{\"book_id\":$BOOK_ID,\"name\":\"Page $MARKER\",\"markdown\":\"upload test\"}" | json_field id)"
[[ -n "$BOOK_ID" && -n "$PAGE_ID" ]] || die "creating the test book/page failed"

# --- Attachment: upload and download while signed in -----------------------
# Odd, per-run size so the stored copy can be found on disk later.
SMALL_SIZE=$(( 200000 + RANDOM ))
head -c "$SMALL_SIZE" /dev/urandom > "$TMP/small-$MARKER.bin"
code="$(upload_code "$TMP/small-$MARKER.bin")"
ATT_ID="$(json_field id < "$TMP/upload.out" || true)"
if [[ "$code" == "200" && -n "$ATT_ID" ]]; then pass "attachment upload accepted"; else fail "attachment upload returned $code"; cat "$TMP/upload.out"; fi

curl -k -s -b "$TMP/jar" -o "$TMP/download.bin" --max-time 30 "$BASE/attachments/$ATT_ID"
if cmp -s "$TMP/small-$MARKER.bin" "$TMP/download.bin"; then
  pass "signed-in user downloads the same bytes from /attachments/$ATT_ID"
else
  fail "downloaded attachment differs from the upload"
fi

# --- Size limits --------------------------------------------------------------
# Just under the BookStack limit: proves proxy and PHP let a full-size file through.
head -c $(( APP_BYTES - 100000 )) /dev/zero > "$TMP/at-limit.bin"
code="$(upload_code "$TMP/at-limit.bin")"
if [[ "$code" == "200" ]]; then
  pass "file just under ${LIMIT_MB} MB limit accepted"
  big_id="$(json_field id < "$TMP/upload.out")"
  [[ -n "$big_id" ]] && api DELETE "attachments/$big_id" >/dev/null
else
  fail "file just under the limit returned $code"; head -c 500 "$TMP/upload.out"; echo
fi
rm -f "$TMP/at-limit.bin"

# Over the BookStack limit but under the proxy cap: BookStack's validation error.
head -c $(( APP_BYTES + 500000 )) /dev/zero > "$TMP/over-app.bin"
code="$(upload_code "$TMP/over-app.bin")"
if [[ "$code" == "422" ]] && grep -q '"file"' "$TMP/upload.out"; then
  pass "file over ${LIMIT_MB} MB rejected by BookStack (422)"
else
  fail "file over the limit returned $code"; head -c 500 "$TMP/upload.out"; echo
fi
rm -f "$TMP/over-app.bin"

# Over the proxy cap: Caddy refuses it before PHP sees it.
head -c $(( PROXY_BYTES + 1000000 )) /dev/zero > "$TMP/over-proxy.bin"
code="$(upload_code "$TMP/over-proxy.bin")"
if [[ "$code" == "413" ]]; then
  pass "body over PROXY_MAX_BODY ($PROXY_MAX) rejected by proxy (413)"
else
  fail "body over the proxy cap returned $code"; head -c 500 "$TMP/upload.out"; echo
fi
rm -f "$TMP/over-proxy.bin"

# --- Image: gallery upload, view while signed in ------------------------------
# 1x1 transparent PNG.
base64 -d > "$TMP/pixel.png" <<<'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='
img_json="$(api POST image-gallery -H 'Accept: application/json' -F type=gallery -F "uploaded_to=$PAGE_ID" \
  -F "name=pixel-$MARKER.png" -F "image=@$TMP/pixel.png" || true)"
IMG_URL="$( (grep -oE '"url":"[^"]+"' <<<"$img_json" || true) | head -n 1 | cut -d'"' -f4 | sed 's#\\/#/#g')"
IMG_PATH="/${IMG_URL#*://*/}"
if [[ "$IMG_PATH" == /uploads/images/* ]]; then pass "image upload accepted"; else fail "image upload failed: ${img_json:0:300}"; fi
c="$(curl -k -s -b "$TMP/jar" -o "$TMP/img.out" -w '%{http_code}' --max-time 15 "$BASE$IMG_PATH")"
if [[ "$c" == "200" ]] && cmp -s "$TMP/pixel.png" "$TMP/img.out"; then
  pass "signed-in user views the image"
else
  fail "signed-in image fetch returned $c"
fi

# --- Anonymous access -----------------------------------------------------------
r="$(anon "$BASE/attachments/$ATT_ID")"
if [[ "$r" == 302*"/login" ]] && ! cmp -s "$TMP/small-$MARKER.bin" "$TMP/anon.out"; then
  pass "anonymous /attachments/$ATT_ID redirects to login"
else
  fail "anonymous attachment request returned: $r"
fi
r="$(anon "$BASE$IMG_PATH")"
if [[ "$r" == 302*"/login" ]] && ! cmp -s "$TMP/pixel.png" "$TMP/anon.out"; then
  pass "anonymous direct image URL refused ($r)"
else
  fail "anonymous image request returned: $r"
fi
r="$(anon "$BASE/api/attachments/$ATT_ID")"
if [[ "$r" == 401* ]] && ! grep -q '"content"' "$TMP/anon.out"; then
  pass "anonymous API attachment read refused (${r%% *})"
else
  fail "anonymous API attachment read returned: $r"
fi
# The stored file must not be reachable by guessing its on-disk path.
# BookStack renames it (random name); find it by its per-run size and content.
stored=""
candidates="$("${COMPOSE[@]}" exec -T bookstack sh -c "find /config/www/files -type f -size ${SMALL_SIZE}c" | tr -d '\r' || true)"
while IFS= read -r f; do
  [[ -n "$f" ]] || continue
  "${COMPOSE[@]}" exec -T bookstack cat "$f" > "$TMP/stored.bin" 2>/dev/null || continue
  if cmp -s "$TMP/small-$MARKER.bin" "$TMP/stored.bin"; then stored="$f"; break; fi
done <<<"$candidates"
if [[ -n "$stored" ]]; then
  leaked=""
  for p in "/${stored#/config/www/}" "/uploads/${stored#/config/www/}" "/storage/uploads/${stored#/config/www/}"; do
    r="$(anon "$BASE$p")"
    if [[ "$r" == 200* ]] || cmp -s "$TMP/small-$MARKER.bin" "$TMP/anon.out"; then leaked="$p ($r)"; fi
  done
  if [[ -z "$leaked" ]]; then pass "stored attachment not served by its disk path"; else fail "attachment served directly at $leaked"; fi
else
  fail "could not locate the stored attachment file"
fi
# nginx serves public/uploads (-> /config/www/uploads) statically, without login.
# With local_secure_restricted BookStack stores everything in the private
# files/ and images/ dirs, so this one must stay empty. Anything here (e.g. left
# from running with another STORAGE_TYPE) is public.
public_files="$("${COMPOSE[@]}" exec -T bookstack sh -c 'find /config/www/uploads -mindepth 1 | head -n 5' || true)"
if [[ -z "$public_files" ]]; then
  pass "public uploads directory holds no files"
else
  fail "files in the public uploads directory (served without login): $public_files"
fi

exit "$FAILED"
