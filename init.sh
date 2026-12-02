#!/usr/bin/env bash
# init.sh — Project gate check.
# Usage: bash init.sh           (full mode — sync + install + verify)
#        bash init.sh --verify  (verify-only — skips sync, runs checks)
#        bash init.sh --install (install-only — runs dependency install, no sync/verify)
#
# Add your project-specific checks below in the check_project() function.

set -euo pipefail

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
ok()   { echo -e "${GREEN}✓ $1${NC}"; }
fail() { echo -e "${RED}✗ $1${NC}"; FAILED=1; }
info() { echo -e "${CYAN}→ $1${NC}"; }
warn() { echo -e "${YELLOW}⚠ $1${NC}"; }

VERIFY_ONLY=0
INSTALL_ONLY=0
FAILED=0

[[ "${1:-}" == "--verify"  ]] && VERIFY_ONLY=1
[[ "${1:-}" == "--install" ]] && INSTALL_ONLY=1

# ---------------------------------------------------------------------------
# Sync (skipped in --verify and --install modes)
# ---------------------------------------------------------------------------
do_sync() {
  info "Syncing git..."
  git fetch origin --quiet
  git rebase --autostash origin/main --quiet && ok "Rebased on main" || fail "Rebase failed"

  # Fast-forward the main worktree when running inside a git worktree
  _MAIN_WT=$(git worktree list --porcelain 2>/dev/null \
    | awk '/^worktree / { wt=substr($0,10) } /^branch refs\/heads\/main$/ { print wt; exit }')
  _CUR_WT=$(git rev-parse --show-toplevel 2>/dev/null)
  if [[ -n "$_MAIN_WT" ]] && [[ "$_MAIN_WT" != "$_CUR_WT" ]]; then
    git -C "$_MAIN_WT" pull --ff-only --quiet 2>/dev/null \
      && ok "Main worktree fast-forwarded" \
      || info "Main worktree fast-forward skipped (diverged or not needed)"
  fi
}

# Check whether the main worktree is behind origin/main (advisory — never fails the gate)
check_parent_sync() {
  _MAIN_WT=$(git worktree list --porcelain 2>/dev/null \
    | awk '/^worktree / { wt=substr($0,10) } /^branch refs\/heads\/main$/ { print wt; exit }')
  [[ -z "$_MAIN_WT" ]] && return
  _BEHIND=$(git -C "$_MAIN_WT" rev-list --count HEAD..origin/main 2>/dev/null || echo 0)
  if [[ "${_BEHIND:-0}" -gt 0 ]]; then
    warn "Main worktree is ${_BEHIND} commit(s) behind origin/main."
    echo    "  Fix: git -C \"$_MAIN_WT\" pull --ff-only"
  fi
}

# ---------------------------------------------------------------------------
# Dependency install — put your install commands here
# Called by both --install mode and full check_project
# ---------------------------------------------------------------------------
install_deps() {
  # Phase 1 has no app code to build — the "dependencies" are the container tools.
  if command -v docker >/dev/null && docker compose version >/dev/null 2>&1; then
    ok "docker + compose available ($(docker compose version --short))"
  else
    fail "docker and the compose plugin are required"
  fi
  if command -v curl >/dev/null; then ok "curl available"; else fail "curl is required (smoke test)"; fi
  if command -v openssl >/dev/null; then ok "openssl available"; else fail "openssl is required (scripts/init-env.sh)"; fi
  if command -v gpg >/dev/null; then ok "gpg available"; else fail "gpg is required (scripts/backup.sh, restore.sh)"; fi
}

# ---------------------------------------------------------------------------
# Project-specific checks — add your build/test commands here
# ---------------------------------------------------------------------------
check_project() {
  install_deps

  # ── Node / npm ────────────────────────────────────────────────────────────
  # info "Building..."
  # if (cd <your-package-dir> && npm run build --silent); then ok "Build passed"
  # else fail "Build failed"; fi
  #
  # info "Running tests..."
  # if (cd <your-package-dir> && npm test); then ok "Tests passed"
  # else fail "Tests failed"; fi

  # ── Python / pytest ───────────────────────────────────────────────────────
  # info "Running tests..."
  # if pytest; then ok "Tests passed"
  # else fail "Tests failed"; fi

  # ── Go ────────────────────────────────────────────────────────────────────
  # info "Building..."
  # if go build ./...; then ok "Build passed"
  # else fail "go build failed"; fi
  #
  # info "Running tests..."
  # if go test ./...; then ok "Tests passed"
  # else fail "go test failed"; fi

  # ── Arabica Knowledge Hub — Phase 1 (BookStack + Docker Compose) ─────────
  if git ls-files --error-unmatch .env >/dev/null 2>&1 || git ls-files | grep -qE '(^|/)\.env$'; then
    fail ".env is tracked by git — remove it, only .env.example is allowed"
  else
    ok "No real .env tracked"
  fi

  if [[ -f deploy/docker-compose.yml ]]; then
    info "Validating docker compose file..."
    if docker compose -f deploy/docker-compose.yml --env-file deploy/.env.example config -q; then
      ok "docker compose config valid"
    else
      fail "docker compose config invalid"
    fi
    if [[ -f deploy/compose.behind-proxy.yml ]]; then
      if docker compose -f deploy/docker-compose.yml -f deploy/compose.behind-proxy.yml --env-file deploy/.env.example config -q; then
        ok "behind-proxy overlay config valid"
      else
        fail "behind-proxy overlay config invalid"
      fi
    fi
    if grep -nE '^\s*image:' deploy/docker-compose.yml | grep -vE ':[0-9A-Za-z._-]+@sha256:[0-9a-f]{64}' | grep -E '.'; then
      fail "Every image must be pinned to a version and digest (no :latest)"
    else
      ok "Images pinned"
    fi
  else
    warn "deploy/docker-compose.yml not created yet"
  fi

  if compgen -G "scripts/*.sh" >/dev/null; then
    if command -v shellcheck >/dev/null; then
      if shellcheck scripts/*.sh; then ok "shellcheck passed"; else fail "shellcheck failed"; fi
    elif command -v docker >/dev/null; then
      # Fallback: run shellcheck from its container when not installed on the host.
      if docker run --rm -v "$PWD:/mnt:ro" -w /mnt koalaman/shellcheck:v0.10.0@sha256:2097951f02e735b613f4a34de20c40f937a6c8f18ecb170612c88c34517221fb scripts/*.sh; then
        ok "shellcheck passed (container)"
      else
        fail "shellcheck failed"
      fi
    else
      warn "shellcheck not available — skipped"
    fi
  fi

  # Smoke test needs a running stack: RUN_SMOKE=1 bash init.sh --verify
  if [[ -x scripts/smoke-test.sh ]] && [[ "${RUN_SMOKE:-0}" == "1" ]]; then
    info "Running smoke test against running stack..."
    if scripts/smoke-test.sh; then ok "Smoke test passed"; else fail "Smoke test failed"; fi
  fi
}

# ---------------------------------------------------------------------------
# Run
# ---------------------------------------------------------------------------
echo "============================================"
echo "  Gate Check — $(date '+%Y-%m-%d %H:%M:%S')"
echo "============================================"

if [[ "$INSTALL_ONLY" -eq 1 ]]; then
  install_deps
elif [[ "$VERIFY_ONLY" -eq 1 ]]; then
  check_parent_sync
  check_project
else
  do_sync
  check_parent_sync
  check_project
fi

echo ""
if [[ "$FAILED" -eq 0 ]]; then
  echo -e "${GREEN}ALL CHECKS PASSED${NC}"
  exit 0
else
  echo -e "${RED}CHECKS FAILED — see errors above${NC}"
  exit 1
fi
