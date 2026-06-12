#!/usr/bin/env bash
# Extract the Harbor offline installer into the install dir.
# The offline tarball contains harbor.<ver>.tar.gz (all images) + installer.
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
load_manifest
load_config
require_root

SRC="${VENDOR_DIR}/harbor/${HARBOR_INSTALLER}"
[ -s "$SRC" ] || die "Harbor installer not found: $SRC"

mkdir -p "$HARBOR_INSTALL_DIR"

# The tarball extracts to a top-level 'harbor/' directory.
HARBOR_HOME="${HARBOR_INSTALL_DIR}/harbor"
if [ -f "${HARBOR_HOME}/install.sh" ]; then
  ok "Harbor already extracted at ${HARBOR_HOME}"
else
  log "Extracting $(basename "$SRC") -> ${HARBOR_INSTALL_DIR}"
  tar -xzf "$SRC" -C "$HARBOR_INSTALL_DIR"
  [ -f "${HARBOR_HOME}/install.sh" ] || die "unexpected installer layout; install.sh not found"
  ok "Extracted to ${HARBOR_HOME}"
fi

# Note: the image tarball is loaded by Harbor's own install.sh in step 30.
# We extract here so step 30 only handles config + the official installer.
echo "$HARBOR_HOME" > "${HARBOR_INSTALL_DIR}/.harbor_home"
ok "Harbor staged. Images will be loaded during install (step 30)."
