#!/usr/bin/env bash
# Create deploy/.env from deploy/.env.example with freshly generated secrets.
# Refuses to overwrite an existing deploy/.env.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXAMPLE="$ROOT/deploy/.env.example"
TARGET="$ROOT/deploy/.env"

if [[ -e "$TARGET" ]]; then
  echo "deploy/.env already exists — not overwriting." >&2
  exit 1
fi

rand() { openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c "$1"; }

app_key="base64:$(openssl rand -base64 32)"
db_pass="$(rand 32)"
root_pass="$(rand 32)"

umask 077
sed -e "s|^APP_KEY=.*|APP_KEY=${app_key}|" \
    -e "s|^DB_PASSWORD=.*|DB_PASSWORD=${db_pass}|" \
    -e "s|^DB_ROOT_PASSWORD=.*|DB_ROOT_PASSWORD=${root_pass}|" \
    "$EXAMPLE" > "$TARGET"
chmod 600 "$TARGET"
echo "Created deploy/.env (mode 600). Review SITE_ADDRESS/APP_URL/ports before starting."
