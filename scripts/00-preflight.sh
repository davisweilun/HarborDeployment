#!/usr/bin/env bash
# Preflight: validate host, vendored assets, certs, and config before any change.
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
load_manifest
load_config
require_root

log "Preflight checks"

# --- OS / arch ---
if [ -r /etc/os-release ]; then
  . /etc/os-release
  [ "${ID:-}" = "ubuntu" ] || warn "OS is '${ID:-unknown}', expected ubuntu"
else
  warn "/etc/os-release missing; cannot verify OS"
fi
arch="$(dpkg --print-architecture 2>/dev/null || uname -m)"
[ "$arch" = "amd64" ] || warn "arch is '$arch'; vendored .debs are amd64"

# --- Detect codename and select the matching Docker package set ---
CODENAME="$(detect_codename)"
[ -n "$CODENAME" ] || die "cannot determine Ubuntu codename (VERSION_CODENAME) from /etc/os-release"
is_supported_codename "$CODENAME" \
  || die "Ubuntu '${CODENAME}' not supported by this bundle (supported: ${SUPPORTED_CODENAMES}). Add it to manifest.env and re-run fetch-assets.sh."
DEB_DIR="${VENDOR_DIR}/docker/${CODENAME}"
ok "Host codename: ${CODENAME} (using ${DEB_DIR})"

# --- Vendored assets present ---
[ -d "$DEB_DIR" ] || die "vendor/docker/${CODENAME} missing — run fetch-assets.sh first"
[ -f "${VENDOR_DIR}/harbor/${HARBOR_INSTALLER}" ] \
  || die "Harbor installer missing — run fetch-assets.sh first"
deb_count=$(find "$DEB_DIR" -name '*.deb' | wc -l | tr -d ' ')
[ "$deb_count" -ge 5 ] || die "expected >=5 Docker .debs in ${DEB_DIR}, found $deb_count"

# --- Checksum verification ---
if [ -f "$SHA256SUMS" ]; then
  log "Verifying SHA256 checksums"
  ( cd "$VENDOR_DIR" && sha256sum -c SHA256SUMS ) >/dev/null \
    || die "checksum verification FAILED — vendored assets are corrupt/altered"
  ok "checksums verified"
else
  warn "vendor/SHA256SUMS not found — skipping integrity check"
fi

# --- TLS certs (bring-your-own) ---
[ -s "$CERT_FILE" ] || die "TLS cert not found: $CERT_FILE  (drop yours into certs/, see certs/README.md)"
[ -s "$KEY_FILE" ]  || die "TLS key not found:  $KEY_FILE   (drop yours into certs/, see certs/README.md)"
if command -v openssl >/dev/null 2>&1; then
  openssl x509 -in "$CERT_FILE" -noout >/dev/null 2>&1 || die "cert is not a valid PEM x509: $CERT_FILE"
  ok "cert looks valid: $(openssl x509 -in "$CERT_FILE" -noout -subject 2>/dev/null)"
fi

# --- Ports free (best-effort) ---
for port in "$HARBOR_HTTP_PORT" "$HARBOR_HTTPS_PORT"; do
  if command -v ss >/dev/null 2>&1 && ss -ltn "( sport = :$port )" 2>/dev/null | grep -q ":$port"; then
    warn "port $port already in use — Harbor may fail to bind"
  fi
done

ok "Preflight passed (hostname=${HARBOR_HOSTNAME}, install_dir=${HARBOR_INSTALL_DIR})"
