#!/usr/bin/env bash
# Daily backup of the Knowledge Hub stack (spec docs/specs/PHASE1.md §4).
#
# Usage: scripts/backup.sh [--local-only]
#
# Produces one encrypted file  $BACKUP_DIR/knowledge-hub-<timestamp>.tar.gpg  containing:
#   db.sql.gz      mariadb-dump of the BookStack database
#   config.tar.gz  BookStack /config volume (uploads, files, images, themes, keys), logs excluded
#   app.env        copy of deploy/.env (APP_KEY is required to read encrypted DB fields)
#   MANIFEST       timestamp, image versions, sha256 of the parts
# then verifies it decrypts, copies it to $BACKUP_OFFHOST and keeps the newest $BACKUP_KEEP.
#
# Settings (environment or deploy/.env, see deploy/.env.example):
#   BACKUP_DIR, BACKUP_PASSPHRASE_FILE, BACKUP_OFFHOST, BACKUP_KEEP
#
# Exit codes: 0 ok, 1 failure, 3 local backup written but no off-host copy (BACKUP_OFFHOST unset).
set -euo pipefail
# shellcheck source=scripts/_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

LOCAL_ONLY=0
case "${1:-}" in
  --local-only) LOCAL_ONLY=1 ;;
  "") ;;
  *) die "unknown argument: $1 (usage: backup.sh [--local-only])" ;;
esac

BACKUP_DIR="$(env_get BACKUP_DIR /var/backups/knowledge-hub)"
PASS_FILE="$(env_get BACKUP_PASSPHRASE_FILE /etc/knowledge-hub/backup-passphrase)"
OFFHOST="$(env_get BACKUP_OFFHOST)"
KEEP="$(env_get BACKUP_KEEP 30)"

[[ "$KEEP" =~ ^[1-9][0-9]*$ ]] || die "BACKUP_KEEP must be a positive integer, got '$KEEP'"
[[ -f "$ENV_FILE" ]] || die "$ENV_FILE not found"
[[ -r "$PASS_FILE" ]] || die "passphrase file $PASS_FILE not readable (see docs/guides/backup-restore.md)"
[[ -s "$PASS_FILE" ]] || die "passphrase file $PASS_FILE is empty"
command -v gpg >/dev/null || die "gpg is required"

umask 077
mkdir -p "$BACKUP_DIR"

# One backup at a time (cron + manual run).
exec 9>"$BACKUP_DIR/.backup.lock"
flock -n 9 || die "another backup is running"

for svc in mariadb bookstack; do
  [[ -n "$("${COMPOSE[@]}" ps -q --status running "$svc")" ]] || die "service $svc is not running"
done

STAMP="$(date '+%Y%m%dT%H%M%S')"
NAME="knowledge-hub-$STAMP"
WORK="$(mktemp -d "$BACKUP_DIR/.work-XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
START=$SECONDS

log "dumping database"
# Credentials come from the container's own environment, never from argv.
# shellcheck disable=SC2016  # expanded by the container shell
"${COMPOSE[@]}" exec -T mariadb sh -c \
  'MYSQL_PWD="$MARIADB_PASSWORD" exec mariadb-dump -u"$MARIADB_USER" --single-transaction --quick --routines --triggers --no-tablespaces --default-character-set=utf8mb4 "$MARIADB_DATABASE"' \
  | gzip -c > "$WORK/db.sql.gz"
# A dump that ends without the completion marker is truncated.
gzip -dc "$WORK/db.sql.gz" | tail -n 1 | grep -q '^-- Dump completed' || die "database dump incomplete"

log "archiving BookStack /config volume"
"${COMPOSE[@]}" exec -T bookstack tar -C /config --numeric-owner --exclude=./log -czf - . > "$WORK/config.tar.gz"
gzip -t "$WORK/config.tar.gz" || die "config archive corrupt"

cp "$ENV_FILE" "$WORK/app.env"

{
  echo "created=$STAMP"
  echo "host=$(hostname)"
  "${COMPOSE[@]}" config --images | sed 's/^/image=/'
  (cd "$WORK" && sha256sum db.sql.gz config.tar.gz app.env)
} > "$WORK/MANIFEST"

log "encrypting"
OUT="$BACKUP_DIR/$NAME.tar.gpg"
tar -C "$WORK" -cf - MANIFEST db.sql.gz config.tar.gz app.env \
  | gpg --batch --yes --quiet --pinentry-mode loopback --passphrase-file "$PASS_FILE" \
        --symmetric --cipher-algo AES256 --compress-algo none -o "$OUT.partial"

# Prove the file can be decrypted before it replaces anything.
gpg --batch --quiet --pinentry-mode loopback --passphrase-file "$PASS_FILE" -d "$OUT.partial" \
  | tar -tf - | grep -x 'MANIFEST' >/dev/null || die "verification of $OUT.partial failed"
mv "$OUT.partial" "$OUT"
log "written $OUT ($(du -h "$OUT" | cut -f1))"

# prune DIR — keep the newest $KEEP backups (names sort by timestamp).
prune() {
  local dir="$1" old
  old="$(find "$dir" -maxdepth 1 -type f -name 'knowledge-hub-*.tar.gpg' | sort -r | tail -n +"$((KEEP + 1))")"
  if [[ -n "$old" ]]; then
    while IFS= read -r f; do rm -f -- "$f"; log "pruned $f"; done <<<"$old"
  fi
}
prune "$BACKUP_DIR"

if [[ "$LOCAL_ONLY" -eq 1 ]]; then
  log "done in $((SECONDS - START))s (local only)"
  exit 0
fi
if [[ -z "$OFFHOST" ]]; then
  echo "WARNING: BACKUP_OFFHOST is not set — backup exists only on this host." >&2
  exit 3
fi

if [[ "$OFFHOST" == *:* ]]; then
  # rsync over SSH (user@host:/path/). Retention on the remote side is managed there.
  log "copying to $OFFHOST"
  rsync -a --partial-dir=.rsync-partial "$OUT" "${OFFHOST%/}/"
else
  # Mounted directory (NAS share). Same retention as local.
  [[ -d "$OFFHOST" ]] || die "off-host directory $OFFHOST does not exist (not mounted?)"
  log "copying to $OFFHOST"
  cp "$OUT" "$OFFHOST/$NAME.tar.gpg.partial"
  mv "$OFFHOST/$NAME.tar.gpg.partial" "$OFFHOST/$NAME.tar.gpg"
  prune "$OFFHOST"
fi

log "done in $((SECONDS - START))s"
