#!/usr/bin/env bash
# Load the images of a release package built by scripts/package-release.sh.
# Run from the unpacked package directory (it is copied there as ./load-images.sh).
#
#   1. verifies every file against SHA256SUMS,
#   2. docker load images/images.tar.gz,
#   3. checks every tag in images/images.lock is now present.
#
# No registry or internet access is needed.
set -euo pipefail

PKG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }
die() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*" >&2; exit 1; }

[[ -f "$PKG/SHA256SUMS" && -f "$PKG/images/images.tar.gz" && -f "$PKG/images/images.lock" ]] \
  || die "run this from an unpacked knowledge-hub-<version> package"
command -v docker >/dev/null || die "docker not found"

log "verifying checksums"
( cd "$PKG" && sha256sum --quiet -c SHA256SUMS ) || die "checksum mismatch — package is damaged or modified, do not install"

log "loading images (1–3 minutes)"
docker load -i "$PKG/images/images.tar.gz" >/dev/null || die "docker load failed"

missing=0
while read -r ref tag; do
  [[ -z "$ref" || "$ref" == \#* ]] && continue
  if docker image inspect "$tag" >/dev/null 2>&1; then
    log "ok  $tag"
  else
    echo "MISSING  $tag  ($ref)" >&2; missing=1
  fi
done < "$PKG/images/images.lock"
(( missing == 0 )) || die "some images are missing after docker load"

log "all images loaded. Next: BAN-GIAO.md step 3."
