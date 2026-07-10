#!/usr/bin/env bash
# =============================================================================
# fetch-assets.sh
# Downloads the pinned Docker .deb packages (for every SUPPORTED_CODENAMES) and
# the OS-agnostic Harbor offline installer into ./vendor, then writes
# vendor/SHA256SUMS.
#
# Run this ONCE on any machine with internet access. The resulting repo is then
# a fully self-contained, air-gap-ready bundle that installs on any supported
# Ubuntu release. This script DOES NOT install anything — it only downloads.
# =============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
. "${SCRIPT_DIR}/scripts/lib.sh"
load_manifest

need_cmd curl
need_cmd sha256sum

HARBOR_DIR="${VENDOR_DIR}/harbor"
mkdir -p "$HARBOR_DIR"

# download <url> <dest> — resumable, skips if already complete.
download() {
  local url="$1" dest="$2"
  if [ -s "$dest" ]; then
    ok "already present: $(basename "$dest")"
    return 0
  fi
  log "downloading $(basename "$dest")"
  curl -fSL --retry 3 --retry-delay 2 -C - -o "$dest" "$url" \
    || die "download failed: $url"
}

# --- Docker packages, one subdir per codename ---
for cn in $SUPPORTED_CODENAMES; do
  debs="$(docker_debs_for "$cn")"
  [ -n "$debs" ] || die "no DOCKER_DEBS_${cn} defined in manifest for '$cn'"
  dest_dir="${VENDOR_DIR}/docker/${cn}"
  mkdir -p "$dest_dir"
  log "Fetching Docker packages for ${cn}"
  for rel in $debs; do
    download "${DOCKER_BASE_URL}/${rel}" "${dest_dir}/$(basename "$rel")"
  done
done

# --- Harbor offline installer (shared) ---
log "Fetching Harbor offline installer (${HARBOR_VERSION})"
download "$HARBOR_URL" "${HARBOR_DIR}/${HARBOR_INSTALLER}"

log "Generating ${SHA256SUMS}"
( cd "$VENDOR_DIR" && find docker harbor -type f \( -name '*.deb' -o -name '*.tgz' \) \
    | sort | xargs sha256sum > SHA256SUMS )

ok "Done. Vendored assets:"
du -h "${VENDOR_DIR}"/docker/*/*.deb "${HARBOR_DIR}/${HARBOR_INSTALLER}" 2>/dev/null || true
echo
ok "SHA256SUMS written to ${SHA256SUMS}"
echo "Supported targets: ${SUPPORTED_CODENAMES}"
echo "Commit ./vendor to ship a complete offline bundle, or keep it gitignored"
echo "and re-run this script on the target side of an air gap."
