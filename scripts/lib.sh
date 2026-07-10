#!/usr/bin/env bash
# Shared helpers + paths. Sourced by every script. Not meant to run directly.

# --- Resolve repo root regardless of where we're invoked from ---
# shellcheck disable=SC2155
export REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export VENDOR_DIR="${REPO_ROOT}/vendor"
export CERTS_DIR="${REPO_ROOT}/certs"
export CONFIG_DIR="${REPO_ROOT}/config"
export MANIFEST="${VENDOR_DIR}/manifest.env"
export SHA256SUMS="${VENDOR_DIR}/SHA256SUMS"

# --- Pretty logging ---
if [ -t 1 ]; then
  C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YEL=$'\033[33m'; C_BLU=$'\033[34m'; C_RST=$'\033[0m'
else
  C_RED=""; C_GRN=""; C_YEL=""; C_BLU=""; C_RST=""
fi
log()   { printf '%s[*]%s %s\n' "$C_BLU" "$C_RST" "$*"; }
ok()    { printf '%s[+]%s %s\n' "$C_GRN" "$C_RST" "$*"; }
warn()  { printf '%s[!]%s %s\n' "$C_YEL" "$C_RST" "$*" >&2; }
die()   { printf '%s[x]%s %s\n' "$C_RED" "$C_RST" "$*" >&2; exit 1; }

need_cmd() { command -v "$1" >/dev/null 2>&1 || die "required command not found: $1"; }

# Load the pinned manifest into the environment.
load_manifest() {
  [ -f "$MANIFEST" ] || die "manifest not found: $MANIFEST"
  # shellcheck disable=SC1090
  . "$MANIFEST"
}

# Load user config (config.env). Falls back to example with a warning.
load_config() {
  local cfg="${REPO_ROOT}/config.env"
  if [ -f "$cfg" ]; then
    # shellcheck disable=SC1090
    . "$cfg"
  else
    die "config.env not found. Copy config.env.example to config.env and edit it."
  fi
  : "${HARBOR_HOSTNAME:?HARBOR_HOSTNAME must be set in config.env}"
  : "${HARBOR_ADMIN_PASSWORD:?HARBOR_ADMIN_PASSWORD must be set in config.env}"
  export HARBOR_INSTALL_DIR="${HARBOR_INSTALL_DIR:-/opt/harbor}"
  export HARBOR_DATA_VOLUME="${HARBOR_DATA_VOLUME:-/data}"
  export HARBOR_HTTP_PORT="${HARBOR_HTTP_PORT:-80}"
  export HARBOR_HTTPS_PORT="${HARBOR_HTTPS_PORT:-443}"
  export HARBOR_DB_PASSWORD="${HARBOR_DB_PASSWORD:-changeit_db_$RANDOM}"
  export WITH_TRIVY="${WITH_TRIVY:-true}"
  export CERT_FILE="${CERT_FILE:-${CERTS_DIR}/cert.pem}"
  export KEY_FILE="${KEY_FILE:-${CERTS_DIR}/key.pem}"
  # Resolve relative cert paths against the repo root so CWD doesn't matter.
  case "$CERT_FILE" in /*) ;; *) CERT_FILE="${REPO_ROOT}/${CERT_FILE#./}";; esac
  case "$KEY_FILE"  in /*) ;; *) KEY_FILE="${REPO_ROOT}/${KEY_FILE#./}";;  esac
  export CERT_FILE KEY_FILE
}

require_root() {
  [ "$(id -u)" -eq 0 ] || die "this step must run as root (use sudo)."
}

# Detect the host's Ubuntu codename (e.g. jammy, noble) from /etc/os-release.
detect_codename() {
  local cn=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    cn="$(. /etc/os-release; echo "${VERSION_CODENAME:-}")"
  fi
  echo "$cn"
}

# Echo the vendored Docker .deb list for a codename (from DOCKER_DEBS_<cn>).
# Requires load_manifest to have been called.
docker_debs_for() {
  local var="DOCKER_DEBS_${1}"
  printf '%s' "${!var:-}"
}

# True if $1 is in the manifest's SUPPORTED_CODENAMES list.
is_supported_codename() {
  case " ${SUPPORTED_CODENAMES:-} " in *" $1 "*) return 0;; *) return 1;; esac
}
