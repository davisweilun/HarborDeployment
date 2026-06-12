#!/usr/bin/env bash
# =============================================================================
# install.sh — top-level orchestrator. Run on the Ubuntu 24.04 TARGET server.
#
#   sudo ./install.sh
#
# Prereqs:
#   1. Vendored assets present in ./vendor   (run ./fetch-assets.sh beforehand)
#   2. ./config.env created from config.env.example and edited
#   3. TLS cert + key placed in ./certs      (see certs/README.md)
#
# Idempotent: each step skips work that is already done.
# =============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "${SCRIPT_DIR}/scripts/lib.sh"

require_root

steps=(
  "scripts/00-preflight.sh"
  "scripts/10-install-docker.sh"
  "scripts/20-load-harbor.sh"
  "scripts/30-configure-harbor.sh"
)

log "Harbor offline installer — Ubuntu 24.04"
for s in "${steps[@]}"; do
  echo
  log "==== ${s} ===="
  bash "${SCRIPT_DIR}/${s}"
done

echo
ok "All steps finished. Harbor should be reachable shortly."
