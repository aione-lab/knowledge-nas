#!/usr/bin/env bash
# Smoke test a running stack. Usage: scripts/smoke-test.sh [base_url]
# Default base URL is APP_URL from deploy/.env. Uses -k because local TLS is self-signed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE="${1:-}"
if [[ -z "$BASE" && -f "$ROOT/deploy/.env" ]]; then
  BASE="$(grep -E '^APP_URL=' "$ROOT/deploy/.env" | cut -d= -f2-)"
fi
BASE="${BASE:-https://localhost:8443}"
BASE="${BASE%/}"

FAILED=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILED=1; }

code_of() { curl -k -s -o /dev/null -w '%{http_code}' --max-time 15 "$1"; }

# Wait up to ~3 minutes for BookStack to finish first-boot migrations.
for _ in $(seq 1 36); do
  [[ "$(code_of "$BASE/status")" == "200" ]] && break
  sleep 5
done

status_body="$(curl -k -s --max-time 15 "$BASE/status" || true)"
if [[ "$status_body" == *'"database":true'* && "$status_body" == *'"cache":true'* && "$status_body" == *'"session":true'* ]]; then
  pass "/status reports database, cache and session healthy"
else
  fail "/status unhealthy: ${status_body:-no response}"
fi

c="$(code_of "$BASE/login")"
if [[ "$c" == "200" ]]; then pass "/login returns 200 over HTTPS"; else fail "/login returned $c"; fi

# Anonymous users must not see content (public access disabled by default).
loc="$(curl -k -s -o /dev/null -w '%{http_code} %{redirect_url}' --max-time 15 "$BASE/")"
if [[ "$loc" == 302*"/login" ]]; then
  pass "anonymous / redirects to /login"
else
  fail "anonymous / did not redirect to login: $loc"
fi

hdrs="$(curl -k -s -D - -o /dev/null --max-time 15 "$BASE/login")"
if grep -qi '^strict-transport-security:' <<<"$hdrs"; then pass "HSTS header present"; else fail "HSTS header missing"; fi
if grep -qi '^x-content-type-options: nosniff' <<<"$hdrs"; then pass "nosniff header present"; else fail "nosniff header missing"; fi
if grep -qi '^set-cookie:.*secure' <<<"$hdrs"; then pass "session cookie is Secure"; else fail "session cookie not Secure"; fi

exit "$FAILED"
