#!/usr/bin/env bash
# BookStack admin session + API token helpers for test scripts
# (backup-restore-drill.sh, av-scan-test.sh). Sourced, not executed.
# Caller sets: BASE (APP_URL without trailing /), TMP (private temp dir),
#              ADMIN_EMAIL, ADMIN_PASSWORD. Needs die() from _common.sh.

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

# create_api_token NAME — API token for the logged-in admin (user id 1 on a
# fresh install); sets TOKEN_ID and TOKEN_SECRET.
create_api_token() {
  local t loc token_page
  t="$(form_token "$BASE/api-tokens/1/create")"
  loc="$(curl -k -s -b "$TMP/jar" -c "$TMP/jar" -o /dev/null -w '%{redirect_url}' \
    --data-urlencode "_token=$t" --data-urlencode "name=$1" --data-urlencode "expires_at=" \
    "$BASE/api-tokens/1/create")"
  # Input tags span several lines, hence the tr.
  token_page="$(curl -k -s -b "$TMP/jar" -c "$TMP/jar" "$loc" | tr '\n' ' ')"
  TOKEN_ID="$(grep -oE '<input[^>]*name="token_id"[^>]*>' <<<"$token_page" | head -n 1 \
    | grep -oE 'value="[^"]+"' | cut -d'"' -f2)"
  # The one-time secret is shown in a read-only input without a name attribute.
  TOKEN_SECRET="$(grep -oE '<input[^>]*readonly[^>]*>' <<<"$token_page" | grep -v 'name=' | head -n 1 \
    | grep -oE 'value="[^"]+"' | cut -d'"' -f2)"
  [[ -n "$TOKEN_ID" && -n "$TOKEN_SECRET" ]] || die "could not create an API token"
}

api() {  # api METHOD PATH [curl args...]
  local method="$1" path="$2"; shift 2
  curl -k -s --fail-with-body -X "$method" -H "Authorization: Token $TOKEN_ID:$TOKEN_SECRET" "$@" "$BASE/api/$path"
}

json_field() {  # json_field FIELD — first top-level-ish "FIELD": value from stdin
  grep -oE "\"$1\":(\"[^\"]*\"|[0-9]+)" | head -n 1 | cut -d: -f2- | tr -d '"'
}
