#!/usr/bin/env bash
# Tear down Harbor. Does NOT remove Docker or delete data unless --purge.
#   sudo ./uninstall.sh           # stop + remove Harbor containers
#   sudo ./uninstall.sh --purge   # also delete data_volume and install dir
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/lib.sh"
load_config
require_root

HARBOR_HOME="${HARBOR_INSTALL_DIR}/harbor"

if [ -f "${HARBOR_HOME}/docker-compose.yml" ]; then
  log "Stopping Harbor stack"
  ( cd "$HARBOR_HOME" && docker compose down -v ) || warn "compose down failed"
else
  warn "no docker-compose.yml at ${HARBOR_HOME}; nothing to stop"
fi

if [ "${1:-}" = "--purge" ]; then
  warn "PURGE: removing ${HARBOR_DATA_VOLUME} and ${HARBOR_INSTALL_DIR}"
  rm -rf "${HARBOR_DATA_VOLUME}" "${HARBOR_INSTALL_DIR}"
  ok "purged Harbor data and install dir"
else
  ok "Harbor stopped. Data left at ${HARBOR_DATA_VOLUME}. Use --purge to delete."
fi
