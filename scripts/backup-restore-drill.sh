#!/usr/bin/env bash
# Backup/restore drill (TASK-003 acceptance): seed content, back up, wipe the
# stack to a clean state, restore, and check that content, attachment, image and
# login all came back. Prints the restore time.
#
# Usage: scripts/backup-restore-drill.sh --destroy-stack-data
#
# DESTROYS the stack's volumes (docker compose down -v). Only for CI or a
# throwaway local stack. Needs the fresh-install admin account
# (admin@admin.com / password) and AUTH_METHOD=standard.
set -euo pipefail
# shellcheck source=scripts/_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

[[ "${1:-}" == "--destroy-stack-data" ]] || die "usage: backup-restore-drill.sh --destroy-stack-data (wipes all stack data)"
[[ -f "$ENV_FILE" ]] || die "$ENV_FILE not found"

BASE="$(env_get APP_URL https://localhost:8443)"
BASE="${BASE%/}"
ADMIN_EMAIL="${DRILL_ADMIN_EMAIL:-admin@admin.com}"
ADMIN_PASSWORD="${DRILL_ADMIN_PASSWORD:-password}"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export BACKUP_DIR="$TMP/backups"
export BACKUP_PASSPHRASE_FILE="$TMP/passphrase"
( umask 077; openssl rand -base64 32 > "$BACKUP_PASSPHRASE_FILE" )

FAILED=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILED=1; }

wait_healthy() {
  for _ in $(seq 1 60); do
    curl -k -s --max-time 10 "$BASE/status" | grep -q '"database":true' && return 0
    sleep 5
  done
  die "BookStack not healthy at $BASE/status"
}

# form_token URL — CSRF token from a page, using the session cookie jar.
form_token() {
  curl -k -s -b "$TMP/jar" -c "$TMP/jar" "$1" \
    | grep -oE 'name="_token" value="[^"]+"' | head -n 1 | sed -E 's/.*value="([^"]+)"/\1/'
}

# login — returns 0 when the admin login lands anywhere but /login.
login() {
  rm -f "$TMP/jar"
  local t loc
  t="$(form_token "$BASE/login")"
  [[ -n "$t" ]] || return 1
  loc="$(curl -k -s -b "$TMP/jar" -c "$TMP/jar" -o /dev/null -w '%{redirect_url}' \
    --data-urlencode "_token=$t" --data-urlencode "email=$ADMIN_EMAIL" --data-urlencode "password=$ADMIN_PASSWORD" \
    "$BASE/login")"
  [[ -n "$loc" && "$loc" != */login ]]
}

api() {  # api METHOD PATH [curl args...]
  local method="$1" path="$2"; shift 2
  curl -k -s --fail-with-body -X "$method" -H "Authorization: Token $TOKEN_ID:$TOKEN_SECRET" "$@" "$BASE/api/$path"
}

json_field() {  # json_field FIELD — first top-level-ish "FIELD": value from stdin
  grep -oE "\"$1\":(\"[^\"]*\"|[0-9]+)" | head -n 1 | cut -d: -f2- | tr -d '"'
}

# ---------------------------------------------------------------------------
wait_healthy
login || die "cannot log in as $ADMIN_EMAIL — drill needs a fresh stack with AUTH_METHOD=standard"

# API token for the admin user (id 1 on a fresh install).
t="$(form_token "$BASE/api-tokens/1/create")"
loc="$(curl -k -s -b "$TMP/jar" -c "$TMP/jar" -o /dev/null -w '%{redirect_url}' \
  --data-urlencode "_token=$t" --data-urlencode "name=restore-drill" --data-urlencode "expires_at=" \
  "$BASE/api-tokens/1/create")"
token_page="$(curl -k -s -b "$TMP/jar" -c "$TMP/jar" "$loc")"
# input_value NAME — value of <input name="NAME"> (tags span several lines).
input_value() {
  tr '\n' ' ' <<<"$token_page" | grep -oE "<input[^>]*name=\"$1\"[^>]*>" | head -n 1 \
    | grep -oE 'value="[^"]+"' | cut -d'"' -f2
}
TOKEN_ID="$(input_value token_id)"
# The one-time secret is shown in a read-only input without a name attribute.
TOKEN_SECRET="$(tr '\n' ' ' <<<"$token_page" | grep -oE '<input[^>]*readonly[^>]*>' | grep -v 'name=' | head -n 1 \
  | grep -oE 'value="[^"]+"' | cut -d'"' -f2)"
[[ -n "$TOKEN_ID" && -n "$TOKEN_SECRET" ]] || die "could not create an API token"

MARKER="drill-$(openssl rand -hex 8)"
book_id="$(api POST books -H 'Content-Type: application/json' -d "{\"name\":\"Restore drill $MARKER\"}" | json_field id)"
page_id="$(api POST pages -H 'Content-Type: application/json' \
  -d "{\"book_id\":$book_id,\"name\":\"Page $MARKER\",\"markdown\":\"Nội dung kiểm tra $MARKER\"}" | json_field id)"
printf 'attachment %s\n' "$MARKER" > "$TMP/attach.txt"
att_id="$(api POST attachments -F "name=file-$MARKER" -F "uploaded_to=$page_id" -F "file=@$TMP/attach.txt" | json_field id)"
# 1x1 PNG
base64 -d > "$TMP/img.png" <<<'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='
img_json="$(api POST image-gallery -F "type=gallery" -F "uploaded_to=$page_id" -F "name=img-$MARKER" -F "image=@$TMP/img.png")"
img_url="$(json_field url <<<"$img_json" | sed 's#\\/#/#g')"
[[ -n "$book_id" && -n "$page_id" && -n "$att_id" && -n "$img_url" ]] || die "seeding content failed"
echo "seeded book=$book_id page=$page_id attachment=$att_id image=$img_url"

# ---------------------------------------------------------------------------
# Leftovers of a killed earlier run must be cleaned up by the next backup.
mkdir -p "$BACKUP_DIR/.work-stale" && touch -d '2 hours ago' "$BACKUP_DIR/.work-stale"
"$ROOT/scripts/backup.sh" --local-only
if [[ -e "$BACKUP_DIR/.work-stale" ]]; then fail "stale work dir not removed"; else pass "stale work dir removed"; fi
if find "$BACKUP_DIR" -maxdepth 1 -name '*.partial' | grep -q .; then fail "partial file left behind"; else pass "no partial file left"; fi
backup_file="$(find "$BACKUP_DIR" -maxdepth 1 -name 'knowledge-hub-*.tar.gpg' | sort | tail -n 1)"
[[ -n "$backup_file" ]] || die "backup.sh produced no file"
original_key="$(grep -E '^APP_KEY=' "$ENV_FILE" | tail -n 1 | cut -d= -f2-)"

# Negative cases — each must fail before touching the stack.
rc=0; BACKUP_OFFHOST="" "$ROOT/scripts/backup.sh" >/dev/null 2>&1 || rc=$?
if [[ "$rc" -eq 3 ]]; then pass "backup without off-host target exits 3"; else fail "backup without off-host target exited $rc"; fi
if BACKUP_PASSPHRASE_FILE="$TMP/missing" "$ROOT/scripts/backup.sh" --local-only >/dev/null 2>&1; then
  fail "backup ran without a passphrase file"; else pass "backup refuses missing passphrase file"; fi
if "$ROOT/scripts/restore.sh" "$backup_file" >/dev/null 2>&1; then fail "restore ran without --yes"; else pass "restore requires --yes"; fi
( umask 077; echo wrong > "$TMP/wrong-pass" )
if BACKUP_PASSPHRASE_FILE="$TMP/wrong-pass" "$ROOT/scripts/restore.sh" "$backup_file" --yes >/dev/null 2>&1; then
  fail "restore accepted a wrong passphrase"; else pass "restore rejects a wrong passphrase"; fi
head -c 20000 "$backup_file" > "$TMP/truncated.tar.gpg"
if "$ROOT/scripts/restore.sh" "$TMP/truncated.tar.gpg" --yes >/dev/null 2>&1; then
  fail "restore accepted a truncated backup"; else pass "restore rejects a truncated backup"; fi
if api GET "pages/$page_id" | grep -q "$MARKER"; then pass "stack untouched by failed restores"; else fail "failed restore changed the stack"; fi

echo "wiping stack (down -v) and starting clean with a new APP_KEY"
"${COMPOSE[@]}" down -v
new_key="base64:$(openssl rand -base64 32)"
awk -v k="$new_key" '/^APP_KEY=/{print "APP_KEY=" k; next} {print}' "$ENV_FILE" > "$ENV_FILE.tmp"
chmod 600 "$ENV_FILE.tmp"; mv "$ENV_FILE.tmp" "$ENV_FILE"
"${COMPOSE[@]}" up -d
wait_healthy
if api GET "pages/$page_id" >/dev/null 2>&1; then fail "stack was not clean before restore"; else pass "stack is clean before restore"; fi

restore_start=$SECONDS
"$ROOT/scripts/restore.sh" "$backup_file" --yes
restore_secs=$((SECONDS - restore_start))
rm -f "$ENV_FILE".pre-restore-*

# ---------------------------------------------------------------------------
if [[ "$(grep -E '^APP_KEY=' "$ENV_FILE" | tail -n 1 | cut -d= -f2-)" == "$original_key" ]]; then
  pass "APP_KEY restored from backup"
else
  fail "APP_KEY not restored"
fi

if api GET "pages/$page_id" | grep -q "$MARKER"; then pass "page content restored"; else fail "page content missing"; fi

if api GET "attachments/$att_id" | json_field content | base64 -d 2>/dev/null | grep -qx "attachment $MARKER"; then
  pass "attachment file restored"
else
  fail "attachment file missing"
fi

if login; then pass "admin login works after restore"; else fail "admin login failed after restore"; fi

if curl -k -s -b "$TMP/jar" "$img_url" | cmp -s - "$TMP/img.png"; then pass "image restored"; else fail "image missing"; fi
anon="$(curl -k -s -o /dev/null -w '%{http_code}' "$img_url")"
if [[ "$anon" != "200" ]]; then pass "image not served anonymously ($anon)"; else fail "image served to anonymous user"; fi

echo "RESTORE_SECONDS=$restore_secs"
exit "$FAILED"
