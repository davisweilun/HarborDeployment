#!/usr/bin/env bash
# Install Docker Engine + Compose plugin from the vendored .deb files (offline).
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
load_manifest
require_root

CODENAME="$(detect_codename)"
[ -n "$CODENAME" ] || die "cannot determine Ubuntu codename from /etc/os-release"
is_supported_codename "$CODENAME" \
  || die "Ubuntu '${CODENAME}' not supported (have: ${SUPPORTED_CODENAMES})"
DEB_DIR="${VENDOR_DIR}/docker/${CODENAME}"
[ -d "$DEB_DIR" ] || die "vendored Docker packages for ${CODENAME} not found: ${DEB_DIR}"

if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  ok "Docker + compose plugin already installed: $(docker --version)"
else
  log "Installing Docker from vendored packages in ${DEB_DIR}"
  # dpkg -i on the whole set lets it satisfy mutual deps in one transaction.
  if ! dpkg -i "${DEB_DIR}"/*.deb; then
    warn "dpkg reported unmet dependencies."
    if apt-get --version >/dev/null 2>&1; then
      warn "attempting 'apt-get -f install' (needs a package source / local mirror)"
      apt-get -f install -y || die "could not resolve dependencies offline. See README 'Troubleshooting'."
    else
      die "missing dependencies and apt-get unavailable."
    fi
  fi
  ok "Docker packages installed: $(docker --version)"
fi

log "Enabling and starting docker service"
systemctl enable --now docker >/dev/null 2>&1 || warn "could not enable docker via systemctl"
systemctl is-active --quiet docker || die "docker service is not active"

ok "Docker is running. compose: $(docker compose version --short 2>/dev/null || echo '?')"
