#!/usr/bin/env bash
# Seed the initial Knowledge Hub structure (FEAT-002): 5 danh mục, the
# "Công ty" projects (user guide, document templates, telecom primer),
# mark the "Mẫu:" pages as templates and make "Trang chủ" the homepage.
#
# Content lives in content/seed/ (manifest.json + Markdown). Creation goes
# through the REST API (scripts/seed_content.py); the two things the API
# cannot do — the template flag and the homepage setting — go through
# BookStack's own PageRepo / settings service via artisan tinker (no SQL).
# Idempotent: existing items (matched by name) are left alone.
#
# Usage: scripts/seed-content.sh [--update]
#   --update   overwrite existing seed pages with content/seed (new revision)
# Env:
#   KH_API_TOKEN_ID / KH_API_TOKEN_SECRET  API token of an admin (required)
#   KH_BASE_URL     default: APP_URL from deploy/.env
#   KH_INSECURE=1   skip TLS verification (local self-signed Caddy)
#   KH_ENV_FILE / KH_COMPOSE_OVERRIDE select the stack, as for backup.sh.
set -euo pipefail
# shellcheck source=scripts/_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

[[ -n "${KH_API_TOKEN_ID:-}" && -n "${KH_API_TOKEN_SECRET:-}" ]] \
  || die "set KH_API_TOKEN_ID and KH_API_TOKEN_SECRET (API token of an admin)"

base="${KH_BASE_URL:-$(env_get APP_URL)}"
[[ -n "$base" ]] || die "KH_BASE_URL / APP_URL not set"

py_args=(--base "$base")
[[ "${1:-}" == "--update" ]] && py_args+=(--update)
[[ "${KH_INSECURE:-0}" == "1" ]] && py_args+=(--insecure)

out="$(python3 "$ROOT/scripts/seed_content.py" "${py_args[@]}")" || die "seeding via API failed"
printf '%s\n' "$out" | sed '$d'
summary="$(printf '%s\n' "$out" | tail -n 1)"

template_ids="$(printf '%s' "$summary" | python3 -c 'import json,sys; print(",".join(str(i) for i in json.load(sys.stdin)["template_page_ids"]))')"
homepage="$(printf '%s' "$summary" | python3 -c 'import json,sys; h=json.load(sys.stdin)["homepage"]; print("%s:%s" % (h["id"], h["slug"]) if h else "")')"
[[ "$template_ids" =~ ^[0-9,]*$ ]] || die "unexpected template ids: $template_ids"
[[ -z "$homepage" || "$homepage" =~ ^[0-9]+:[a-z0-9-]+$ ]] || die "unexpected homepage: $homepage"

php_code="
\$admin = \BookStack\Users\Models\Role::getSystemRole('admin')->users()->orderBy('id')->first();
auth()->login(\$admin);
\$repo = app(\BookStack\Entities\Repos\PageRepo::class);
\$n = 0;
foreach (array_filter(explode(',', '${template_ids}')) as \$id) {
  \$page = \BookStack\Entities\Models\Page::find((int) \$id);
  if (\$page && !\$page->template) { \$repo->update(\$page, ['template' => 'true']); \$n++; }
}
echo 'templates marked: ' . \$n . PHP_EOL;
if ('${homepage}' !== '') {
  setting()->put('app-homepage-type', 'page');
  setting()->put('app-homepage', '${homepage}');
  echo 'homepage: ${homepage}' . PHP_EOL;
}
"

"${COMPOSE[@]}" exec -T -u abc -e HOME=/tmp -e XDG_CONFIG_HOME=/tmp bookstack \
  php /app/www/artisan tinker --execute="$php_code" 2>&1 | grep -v -i 'history' || die "tinker failed"
log "Seed content applied to $base"
