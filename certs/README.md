# TLS certificates (bring-your-own)

Harbor is configured for **HTTPS with your own certificate**. Place two PEM
files here before running `install.sh`:

```
certs/
├── cert.pem   # server certificate (full chain: leaf + any intermediates)
└── key.pem    # matching private key (unencrypted)
```

Requirements:

- The certificate's **CN or a SAN** must match `HARBOR_HOSTNAME` in `config.env`.
- `cert.pem` should include the **full chain** (leaf first, then intermediates)
  so Docker/clients can verify it.
- `key.pem` must be the **unencrypted** private key (no passphrase prompt).

The install copies these into `<HARBOR_INSTALL_DIR>/harbor/certs/` and references
them from the generated `harbor.yml`. These files are **gitignored**.

## Need a cert for testing?

Use a real CA (Let's Encrypt, internal PKI) for anything reachable. For an
isolated lab only, you can self-sign — note clients must then trust this CA or
use `--insecure`/`insecure-registries`:

```bash
# Replace harbor.example.com with your HARBOR_HOSTNAME.
openssl req -x509 -newkey rsa:4096 -nodes -days 825 \
  -keyout certs/key.pem -out certs/cert.pem \
  -subj "/CN=harbor.example.com" \
  -addext "subjectAltName=DNS:harbor.example.com"
```
