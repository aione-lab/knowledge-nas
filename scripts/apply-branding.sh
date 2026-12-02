#!/usr/bin/env bash
# Apply Arabica branding settings that BookStack keeps in its database:
# app name, logo (served from the theme's public folder), colours and the
# small CSS that puts the logo on a white chip in the coloured header.
# Idempotent — safe to re-run after a restore or on a new install.
# Uses BookStack's own settings service via artisan tinker (no raw SQL).
#
# Usage: scripts/apply-branding.sh
#   KH_ENV_FILE / KH_COMPOSE_OVERRIDE select the stack, as for backup.sh.
set -euo pipefail
# shellcheck source=scripts/_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

theme="$(env_get APP_THEME arabica)"
[[ "$theme" =~ ^[a-z0-9_-]+$ ]] || die "invalid APP_THEME: $theme"

php_code="
\$s = [
  'app-name' => 'Arabica Knowledge Hub',
  'app-name-header' => 'false',
  'app-logo' => '/theme/${theme}/logo.jpg',
  'app-color' => '#2d425d',
  'app-color-light' => 'rgba(45,66,93,0.15)',
  'app-color-dark' => '#f37751',
  'app-color-light-dark' => 'rgba(243,119,81,0.15)',
  'book-color' => '#f37751',
  'book-color-dark' => '#f37751',
  'app-custom-head' => '<style>header .logo-image{background:#fff;border-radius:6px;padding:4px 10px;height:44px}</style>',
];
foreach (\$s as \$k => \$v) { setting()->put(\$k, \$v); }
echo 'applied ' . count(\$s) . ' settings' . PHP_EOL;
"

"${COMPOSE[@]}" exec -T -u abc -e HOME=/tmp -e XDG_CONFIG_HOME=/tmp bookstack \
  php /app/www/artisan tinker --execute="$php_code" 2>&1 | grep -v -i 'history' || die "tinker failed"
log "Branding applied (theme: $theme)"
