#!/usr/bin/env bash
# Render harbor.yml from the template, install the BYO certs, then run Harbor's
# official offline installer (which docker-loads images and brings the stack up).
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
load_manifest
load_config
require_root

HARBOR_HOME="${HARBOR_INSTALL_DIR}/harbor"
[ -f "${HARBOR_HOME}/install.sh" ] || die "Harbor not staged; run 20-load-harbor.sh first"

# --- Install BYO certificates into a stable path under the install dir ---
CERT_DIR="${HARBOR_HOME}/certs"
mkdir -p "$CERT_DIR"
CERT_DST="${CERT_DIR}/cert.pem"
KEY_DST="${CERT_DIR}/key.pem"
install -m 0644 "$CERT_FILE" "$CERT_DST"
install -m 0600 "$KEY_FILE"  "$KEY_DST"
ok "Installed certificates into ${CERT_DIR}"

# --- Render harbor.yml from template ---
log "Rendering harbor.yml"
tmpl="${CONFIG_DIR}/harbor.yml.tmpl"
out="${HARBOR_HOME}/harbor.yml"
sed \
  -e "s|__HARBOR_HOSTNAME__|${HARBOR_HOSTNAME}|g" \
  -e "s|__HARBOR_HTTP_PORT__|${HARBOR_HTTP_PORT}|g" \
  -e "s|__HARBOR_HTTPS_PORT__|${HARBOR_HTTPS_PORT}|g" \
  -e "s|__CERT_DST__|${CERT_DST}|g" \
  -e "s|__KEY_DST__|${KEY_DST}|g" \
  -e "s|__HARBOR_ADMIN_PASSWORD__|${HARBOR_ADMIN_PASSWORD}|g" \
  -e "s|__HARBOR_DB_PASSWORD__|${HARBOR_DB_PASSWORD}|g" \
  -e "s|__HARBOR_DATA_VOLUME__|${HARBOR_DATA_VOLUME}|g" \
  "$tmpl" > "$out"
chmod 0640 "$out"
ok "Wrote ${out}"

# --- Run Harbor's official installer ---
# It validates harbor.yml, runs 'prepare', docker-loads the bundled images,
# and 'docker compose up -d'. --with-trivy adds the vulnerability scanner.
INSTALL_FLAGS=""
if [ "${WITH_TRIVY}" = "true" ]; then
  INSTALL_FLAGS="--with-trivy"
fi

log "Running Harbor installer (${HARBOR_VERSION}) ${INSTALL_FLAGS}"
( cd "$HARBOR_HOME" && ./install.sh ${INSTALL_FLAGS} )

ok "Harbor install complete."
echo
echo "  URL:      https://${HARBOR_HOSTNAME}:${HARBOR_HTTPS_PORT}"
echo "  User:     admin"
echo "  Password: (the HARBOR_ADMIN_PASSWORD from config.env — change it after login)"
echo
echo "  Manage:   cd ${HARBOR_HOME} && docker compose ps|down|up -d"
