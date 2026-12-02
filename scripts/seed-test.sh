#!/usr/bin/env bash
# Acceptance test for FEAT-002 (spec P1-02, P1-03, P1-05, P1-06, P1-07):
# scripts/seed-content.sh builds the 5 danh mục, the "Công ty" projects, the
# 4 "Mẫu:" templates and the homepage; a second run creates nothing; a project
# tagged git=<URL> is found by the search [git].
#
# Usage: scripts/seed-test.sh
#
# Runs against the running stack through the proxy (APP_URL) with the
# fresh-install admin (admin@admin.com / password, AUTH_METHOD=standard).
# Leaves the seed content in place (that is the point of seeding) and deletes
# only its own test project. Meant for CI and throwaway stacks.
set -euo pipefail
# shellcheck source=scripts/_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"
# shellcheck source=scripts/_admin_api.sh
source "$(dirname "${BASH_SOURCE[0]}")/_admin_api.sh"

BASE="$(env_get APP_URL https://localhost:8443)"
BASE="${BASE%/}"
ADMIN_EMAIL="${DRILL_ADMIN_EMAIL:-admin@admin.com}"
ADMIN_PASSWORD="${DRILL_ADMIN_PASSWORD:-password}"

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

# count_named KIND NAME — how many /api/KIND items are named exactly NAME
count_named() {
  api GET "$1?count=500" | python3 -c '
import json, sys
print(sum(1 for i in json.load(sys.stdin)["data"] if i["name"] == sys.argv[1]))' "$2"
}

wait_healthy
login || die "cannot log in as $ADMIN_EMAIL — test needs a fresh stack with AUTH_METHOD=standard"
create_api_token seed-test
export KH_API_TOKEN_ID="$TOKEN_ID" KH_API_TOKEN_SECRET="$TOKEN_SECRET" KH_BASE_URL="$BASE" KH_INSECURE=1

# --- First run builds the structure -------------------------------------------
"$ROOT/scripts/seed-content.sh" > "$TMP/run1.log" 2>&1 || { cat "$TMP/run1.log"; die "seed-content.sh failed"; }
cat "$TMP/run1.log"

for shelf in "Sản phẩm" "Hệ thống" "Triển khai" "Phòng ban" "Công ty"; do
  n="$(count_named shelves "$shelf")"
  if [[ "$n" == "1" ]]; then pass "danh mục '$shelf' exists once"; else fail "danh mục '$shelf' count=$n"; fi
done

python3 - "$ROOT/content/seed/manifest.json" > "$TMP/expected" <<'PY'
import json, sys
m = json.load(open(sys.argv[1], encoding="utf-8"))
for b in m["books"]:
    for p in b["pages"]:
        print("%s\t%s" % ("T" if p.get("template") else "-", p["name"]))
PY
while IFS=$'\t' read -r kind name; do
  info="$(api GET "pages?count=500" | python3 -c '
import json, sys
hits = [p for p in json.load(sys.stdin)["data"] if p["name"] == sys.argv[1]]
print(len(hits), int(bool(hits and hits[0]["template"])))' "$name")"
  read -r n is_tpl <<<"$info"
  if [[ "$n" != "1" ]]; then fail "tài liệu '$name' count=$n"; continue; fi
  if [[ "$kind" == "T" && "$is_tpl" != "1" ]]; then fail "'$name' is not marked as template"; continue; fi
  if [[ "$kind" == "-" && "$is_tpl" != "0" ]]; then fail "'$name' should not be a template"; continue; fi
  pass "tài liệu '$name'$([[ "$kind" == T ]] && echo ' (template)')"
done < "$TMP/expected"

# Homepage: the signed-in root shows the "Trang chủ" page body.
if curl -k -s -b "$TMP/jar" "$BASE/" | grep -q 'Tìm nhanh'; then
  pass "homepage shows the Trang chủ page"
else
  fail "homepage is not the Trang chủ page"
fi

# --- Second run is idempotent ---------------------------------------------------
"$ROOT/scripts/seed-content.sh" > "$TMP/run2.log" 2>&1 || { cat "$TMP/run2.log"; die "second seed run failed"; }
if grep -q 'done: 0 created, 0 updated' "$TMP/run2.log" && grep -q 'templates marked: 0' "$TMP/run2.log"; then
  pass "second run creates nothing"
else
  fail "second run changed something"; cat "$TMP/run2.log"
fi

# --- Git link convention: tag git=<URL> on a project, found by [git] -----------
MARKER="seed-$(openssl rand -hex 6)"
BOOK_ID="$(api POST books -H 'Content-Type: application/json' \
  -d "{\"name\":\"Dự án $MARKER\",\"tags\":[{\"name\":\"git\",\"value\":\"https://git.example.invalid/$MARKER.git\"}]}" \
  | json_field id)"
[[ -n "$BOOK_ID" ]] || die "creating the test project failed"
# Search index is updated on save; query the API search with the tag filter.
api GET "search?query=%5Bgit%5D&count=100" | python3 -c '
import json, sys
for i in json.load(sys.stdin)["data"]:
    print(i["name"])' > "$TMP/git-hits"
if grep -qF "$MARKER" "$TMP/git-hits"; then
  pass "search [git] lists the project with a git tag"
else
  fail "search [git] did not find the tagged project"
fi
if grep -qxF "Mẫu tài liệu" "$TMP/git-hits"; then
  fail "search [git] also returns projects without a git tag"
else
  pass "search [git] skips projects without a git tag ($(wc -l < "$TMP/git-hits") hit)"
fi

[[ "$FAILED" == "0" ]] || die "seed acceptance test failed"
log "Seed acceptance test passed"
