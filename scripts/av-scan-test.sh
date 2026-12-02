#!/usr/bin/env bash
# Acceptance test for scripts/av-scan.sh (TASK-004): an EICAR file uploaded as a
# BookStack attachment is detected and alerted (webhook) in one scan cycle.
#
# Usage: scripts/av-scan-test.sh
#
# Runs against the running stack. Creates a book/page/attachment via the API
# and deletes the attachment again. Needs the fresh-install admin account
# (admin@admin.com / password), AUTH_METHOD=standard and python3 (webhook catcher).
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
SCAN="$ROOT/scripts/av-scan.sh"
# Signature age is not under test here (CI cannot control freshclam).
export AV_MAX_DB_AGE_DAYS=3650

TMP="$(mktemp -d)"
HOOK_PID=""
# shellcheck disable=SC2317  # invoked by trap
cleanup() {
  if [[ -n "$HOOK_PID" ]]; then kill "$HOOK_PID" 2>/dev/null || true; fi
  rm -rf "$TMP"
}
trap cleanup EXIT

FAILED=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILED=1; }

# Webhook catcher: appends every POST body (one per line) to $TMP/hook.log.
python3 -I - "$TMP" <<'PY' &
import http.server, os, sys
tmp = sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        with open(os.path.join(tmp, "hook.log"), "ab") as f:
            f.write(body + b"\n")
        self.send_response(200); self.end_headers()
    def log_message(self, *a): pass
s = http.server.HTTPServer(("127.0.0.1", 0), H)
with open(os.path.join(tmp, "port.tmp"), "w") as f: f.write(str(s.server_port))
os.rename(os.path.join(tmp, "port.tmp"), os.path.join(tmp, "port"))
s.serve_forever()
PY
HOOK_PID=$!
for _ in $(seq 1 50); do [[ -s "$TMP/port" ]] && break; sleep 0.1; done
[[ -s "$TMP/port" ]] || die "webhook catcher did not start"
HOOK="http://127.0.0.1:$(cat "$TMP/port")/hook"
: > "$TMP/hook.log"

# scan NAME [args] — runs av-scan.sh with the catcher; sets RC, output in $TMP/NAME.out
scan() {
  local name="$1"; shift
  RC=0
  AV_ALERT_WEBHOOK="${WEBHOOK_OVERRIDE:-$HOOK}" "$SCAN" "$@" > "$TMP/$name.out" 2>&1 || RC=$?
}
hook_count() { grep -c . "$TMP/hook.log" || true; }

# ---------------------------------------------------------------------------
if "$SCAN" --bogus >/dev/null 2>&1; then fail "unknown argument accepted"; else pass "unknown argument rejected"; fi

scan clean
if [[ "$RC" -eq 0 && "$(hook_count)" -eq 0 ]]; then
  pass "clean uploads: exit 0, no alert"
else
  fail "clean scan exited $RC with $(hook_count) alert(s)"; cat "$TMP/clean.out"
fi

scan selftest --self-test
if [[ "$RC" -eq 0 ]] && grep -q 'SELF-TEST' "$TMP/hook.log" && grep -q 'Eicar' "$TMP/hook.log"; then
  pass "self-test: EICAR detected and alert delivered"
else
  fail "self-test exited $RC"; cat "$TMP/selftest.out"
fi
if "${COMPOSE[@]}" exec -T bookstack sh -c 'ls -A /config/www/files' | grep -q '^\.av-selftest-'; then
  fail "self-test file left behind"
else
  pass "self-test file removed"
fi

WEBHOOK_OVERRIDE="http://127.0.0.1:9/unreachable" scan nohook --self-test
if [[ "$RC" -eq 1 ]] && grep -q 'did not accept the alert' "$TMP/nohook.out"; then
  pass "undeliverable alert: exit 1"
else
  fail "undeliverable alert exited $RC"; cat "$TMP/nohook.out"
fi

# Scanner container cannot start (upload directory mount missing): must alert, not stay silent.
cat > "$TMP/broken.yml" <<'YML'
services:
  clamav-scan:
    volumes:
      - type: volume
        source: bookstack_config
        target: /scan/uploads
        read_only: true
        volume: {subpath: www/does-not-exist}
YML
before="$(hook_count)"
RC=0
KH_COMPOSE_OVERRIDE="${KH_COMPOSE_OVERRIDE:+$KH_COMPOSE_OVERRIDE:}$TMP/broken.yml" AV_ALERT_WEBHOOK="$HOOK" \
  "$SCAN" > "$TMP/broken.out" 2>&1 || RC=$?
if [[ "$RC" -eq 1 && "$(hook_count)" -gt "$before" ]] && tail -n 1 "$TMP/hook.log" | grep -q 'Quét lỗi'; then
  pass "scanner failure: exit 1 and alert sent"
else
  fail "scanner failure exited $RC without the expected alert"; cat "$TMP/broken.out"
fi

# Real attachment with the EICAR string, uploaded the way a user would.
wait_healthy
login || die "cannot log in as $ADMIN_EMAIL — test needs a fresh stack with AUTH_METHOD=standard"
create_api_token av-scan-test
MARKER="av-$(openssl rand -hex 6)"
book_id="$(api POST books -H 'Content-Type: application/json' -d "{\"name\":\"AV test $MARKER\"}" | json_field id)"
page_id="$(api POST pages -H 'Content-Type: application/json' \
  -d "{\"book_id\":$book_id,\"name\":\"Page $MARKER\",\"markdown\":\"AV test\"}" | json_field id)"
# shellcheck disable=SC2016  # literal $, not an expansion
printf '%s%s' 'X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR' '-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*' > "$TMP/eicar.txt"
att_id="$(api POST attachments -F "name=eicar-$MARKER" -F "uploaded_to=$page_id" -F "file=@$TMP/eicar.txt" | json_field id)"
[[ -n "$book_id" && -n "$page_id" && -n "$att_id" ]] || die "creating the test attachment failed"

before="$(hook_count)"
scan infected
if [[ "$RC" -eq 2 ]]; then pass "infected attachment: exit 2"; else fail "infected scan exited $RC"; cat "$TMP/infected.out"; fi
if [[ "$(hook_count)" -gt "$before" ]] && tail -n 1 "$TMP/hook.log" | grep -q 'Eicar'; then
  pass "alert delivered to webhook"
else
  fail "no webhook alert for the infected attachment"
fi
if grep -q "attachment #$att_id \"eicar-$MARKER\" trên page .*/link/$page_id" "$TMP/infected.out"; then
  pass "alert names the attachment and page"
else
  fail "alert does not identify attachment $att_id / page $page_id"; cat "$TMP/infected.out"
fi
if command -v logger >/dev/null && [[ -r /var/log/syslog ]]; then
  if grep -q "knowledge-hub-av.*eicar-$MARKER" /var/log/syslog; then pass "alert written to syslog"; else fail "alert not in syslog"; fi
fi

if python3 -I -c 'import json, sys; [json.loads(l) for l in open(sys.argv[1], encoding="utf-8") if l.strip()]' "$TMP/hook.log"; then
  pass "webhook payloads are valid JSON"
else
  fail "webhook payload is not valid JSON"
fi

api DELETE "attachments/$att_id" >/dev/null || fail "could not delete test attachment"
scan after
if [[ "$RC" -eq 0 ]]; then pass "after removing the attachment: exit 0"; else fail "scan after removal exited $RC"; cat "$TMP/after.out"; fi
api DELETE "books/$book_id" >/dev/null || true

exit "$FAILED"
