#!/usr/bin/env bash
# Shared helpers for scripts/backup.sh, restore.sh and backup-restore-drill.sh.
# Sourced, not executed.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${KH_ENV_FILE:-$ROOT/deploy/.env}"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }
die() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*" >&2; exit "${2:-1}"; }

# env_get KEY [default] — value from the process environment first, then deploy/.env.
# deploy/.env is parsed, never sourced: values may contain shell metacharacters.
env_get() {
  local key="$1" default="${2:-}" val
  # Set in the environment (even to empty) wins over deploy/.env.
  if [[ -v $key ]]; then
    printf '%s' "${!key}"
    return
  fi
  if [[ -f "$ENV_FILE" ]]; then
    val="$(grep -E "^${key}=" "$ENV_FILE" | tail -n 1 | cut -d= -f2-)"
    val="${val%\"}"; val="${val#\"}"
    if [[ -n "$val" ]]; then
      printf '%s' "$val"
      return
    fi
  fi
  printf '%s' "$default"
}

# docker compose for this stack. KH_COMPOSE_OVERRIDE adds extra -f files,
# separated by ':' (e.g. the local subnet override kept outside the repo).
COMPOSE=(docker compose -f "$ROOT/deploy/docker-compose.yml")
if [[ -n "${KH_COMPOSE_OVERRIDE:-}" ]]; then
  IFS=: read -r -a _overrides <<<"$KH_COMPOSE_OVERRIDE"
  for _o in "${_overrides[@]}"; do COMPOSE+=(-f "$_o"); done
fi
COMPOSE+=(--env-file "$ENV_FILE")
