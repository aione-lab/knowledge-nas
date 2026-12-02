#!/usr/bin/env bash
# Restore a backup made by scripts/backup.sh onto this host's stack.
#
# Usage: scripts/restore.sh <knowledge-hub-*.tar.gpg> --yes
#
# DESTRUCTIVE: replaces the BookStack database and the /config volume.
# Works on a clean host: run scripts/init-env.sh, start the stack once, then restore.
# If the backup's APP_KEY differs from deploy/.env, deploy/.env is updated
# (old file kept as deploy/.env.pre-restore-<timestamp>) — without the original
# APP_KEY, encrypted fields in the database cannot be read.
#
# Settings: BACKUP_PASSPHRASE_FILE (environment or deploy/.env).
set -euo pipefail
# shellcheck source=scripts/_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

FILE="${1:-}"
CONFIRM="${2:-}"
[[ -n "$FILE" ]] || die "usage: restore.sh <backup.tar.gpg> --yes"
[[ -f "$FILE" ]] || die "backup file $FILE not found"
if [[ "$CONFIRM" != "--yes" ]]; then
  echo "This replaces the BookStack database and /config volume of the stack defined by:"
  echo "  $ROOT/deploy/docker-compose.yml + $ENV_FILE"
  echo "with the content of $FILE."
  echo "Re-run with --yes to proceed."
  exit 1
fi

PASS_FILE="$(env_get BACKUP_PASSPHRASE_FILE /etc/knowledge-hub/backup-passphrase)"
[[ -r "$PASS_FILE" ]] || die "passphrase file $PASS_FILE not readable"
[[ -f "$ENV_FILE" ]] || die "$ENV_FILE not found — run scripts/init-env.sh first"
command -v gpg >/dev/null || die "gpg is required"

umask 077
# Same lock as backup.sh: a nightly backup must not run in the middle of a restore.
BACKUP_DIR="$(env_get BACKUP_DIR /var/backups/knowledge-hub)"
mkdir -p "$BACKUP_DIR"
exec 9>"$BACKUP_DIR/.backup.lock"
flock -n 9 || die "a backup is running — retry when it finishes"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
START=$SECONDS

log "decrypting $FILE"
gpg --batch --quiet --pinentry-mode loopback --passphrase-file "$PASS_FILE" -d "$FILE" | tar -C "$WORK" -xf -
for part in MANIFEST db.sql.gz config.tar.gz app.env; do
  [[ -f "$WORK/$part" ]] || die "backup is missing $part"
done
(cd "$WORK" && grep -E '^[0-9a-f]{64}  ' MANIFEST | sha256sum -c --quiet -) || die "checksum mismatch — backup corrupt"
log "backup $(grep '^created=' "$WORK/MANIFEST" | cut -d= -f2) from host $(grep '^host=' "$WORK/MANIFEST" | cut -d= -f2) verified"

# Keep the original APP_KEY.
old_key="$(grep -E '^APP_KEY=' "$WORK/app.env" | tail -n 1 | cut -d= -f2-)"
cur_key="$(grep -E '^APP_KEY=' "$ENV_FILE" | tail -n 1 | cut -d= -f2-)"
[[ -n "$old_key" ]] || die "backup app.env has no APP_KEY"
if [[ "$old_key" != "$cur_key" ]]; then
  saved="$ENV_FILE.pre-restore-$(date '+%Y%m%dT%H%M%S')"
  cp -p "$ENV_FILE" "$saved"
  awk -v k="$old_key" 'BEGIN{done=0} /^APP_KEY=/{print "APP_KEY=" k; done=1; next} {print} END{if(!done) print "APP_KEY=" k}' \
    "$saved" > "$ENV_FILE.tmp"
  chmod 600 "$ENV_FILE.tmp"
  mv "$ENV_FILE.tmp" "$ENV_FILE"
  log "APP_KEY in $ENV_FILE replaced with the backup's key (previous file: $saved)"
fi

# From here on a failure leaves the stack partly restored.
half_done() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: restore failed part-way — database and/or /config are incomplete and BookStack may be stopped." >&2
  echo "  Fix the cause and re-run: $0 $FILE --yes" >&2
  if [[ -n "${saved:-}" ]]; then echo "  deploy/.env before restore: $saved" >&2; fi
}
trap half_done ERR

log "starting mariadb, stopping bookstack"
"${COMPOSE[@]}" up -d --wait mariadb
"${COMPOSE[@]}" stop bookstack

log "restoring database"
# shellcheck disable=SC2016  # expanded by the container shell
"${COMPOSE[@]}" exec -T mariadb sh -c \
  'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" exec mariadb -uroot -e "DROP DATABASE IF EXISTS \`$MARIADB_DATABASE\`; CREATE DATABASE \`$MARIADB_DATABASE\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; GRANT ALL PRIVILEGES ON \`$MARIADB_DATABASE\`.* TO \`$MARIADB_USER\`@\`%\`;"'
# shellcheck disable=SC2016  # expanded by the container shell
gzip -dc "$WORK/db.sql.gz" | "${COMPOSE[@]}" exec -T mariadb sh -c \
  'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" exec mariadb -uroot --default-character-set=utf8mb4 "$MARIADB_DATABASE"'

log "restoring /config volume"
# www/themes holds the read-only theme bind mount from the repo (deploy/theme):
# never wiped, and skipped when extracting (older backups may contain it).
"${COMPOSE[@]}" run --rm --no-deps -T --entrypoint sh bookstack -c \
  'find /config -mindepth 1 -maxdepth 1 ! -name log ! -name www -exec rm -rf {} + \
   && { [ ! -d /config/www ] || find /config/www -mindepth 1 -maxdepth 1 ! -name themes -exec rm -rf {} +; } \
   && tar -C /config --exclude=./www/themes --exclude="./www/themes/*" -xzf -' \
  < "$WORK/config.tar.gz"

log "starting bookstack"
"${COMPOSE[@]}" up -d --force-recreate bookstack
"${COMPOSE[@]}" up -d proxy

base="$(env_get APP_URL https://localhost:8443)"
base="${base%/}"
ok=0
for _ in $(seq 1 60); do
  if curl -k -s --max-time 10 "$base/status" | grep -q '"database":true'; then ok=1; break; fi
  sleep 5
done
[[ "$ok" -eq 1 ]] || die "BookStack did not report healthy at $base/status after restore"

log "restore finished in $((SECONDS - START))s"
