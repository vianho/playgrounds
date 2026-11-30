#!/bin/sh
# Helper for the S3 Control TLS proxy (s3control-proxy.service).
#
# AWS SDK sends S3 Control requests to <account-id>.<endpoint host>.
# With AWS_ENDPOINT_URL_S3_CONTROL=https://localhost:9298, that is 000000000000.localhost:9298,
# which the emulator's certificate doesn't cover (https://github.com/aws/aws-emulator/issues/56).
# Temp Fix: socat answers it with the certificate made here and forwards to the emulator on :9297.
#
#   setup   (u:root, before the proxy starts) create the CA + certificate on first
#           boot, and make 000000000000.localhost resolve on every boot
#   bundle  (u:laborant, after the emulator starts) combine the emulator's
#           per-run CA and the proxy CA into the file AWS_CA_BUNDLE points at
set -eu

P=/etc/s3control-proxy
NAME=000000000000.localhost
E=/home/laborant/.aws/emulator

setup() {
  # Create the ca + cert at boot instead of baked into the image, so every VM gets its own key.
  if [ ! -s "$P/ca.pem" ] || [ ! -s "$P/cert.pem" ] || [ ! -s "$P/key.pem" ]; then
    T="$(mktemp -d)"
    trap 'rm -rf "$T"' EXIT

    # Self-signed CA that may only sign certificates
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -noenc -days 365 \
      -subj "/CN=AWS Emulator playground S3 Control proxy CA" \
      -addext "basicConstraints=critical,CA:TRUE" \
      -addext "keyUsage=critical,keyCertSign,cRLSign" \
      -keyout "$T/ca-key.pem" -out "$T/ca.pem"
    # Server key + signing request for the proxy
    openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -noenc \
      -subj "/CN=$NAME" -keyout "$T/key.pem" -out "$T/leaf.csr"
    # Leaf extensions: the hostnames it is valid for, for TLS server use only
    printf 'subjectAltName=DNS:%s,DNS:localhost\nextendedKeyUsage=serverAuth\nbasicConstraints=CA:FALSE\n' \
      "$NAME" > "$T/ext.cnf"
    # CA signs the request -> proxy certificate
    openssl x509 -req -in "$T/leaf.csr" -CA "$T/ca.pem" -CAkey "$T/ca-key.pem" \
      -CAcreateserial -days 365 -extfile "$T/ext.cnf" -out "$T/cert.pem"
    mkdir -p "$P"
    install -m 0600 "$T/key.pem" "$P/key.pem"
    install -m 0644 "$T/cert.pem" "$P/cert.pem"
    install -m 0644 "$T/ca.pem" "$P/ca.pem"
    rm -rf "$T"   # the CA key is only needed to sign once, this will delete ca-key.pem
  fi

  grep -q "[[:space:]]$NAME\$" /etc/hosts || echo "127.0.0.1 $NAME" >> /etc/hosts
}

bundle() {
  for _ in $(seq 60); do
    curl -sf --cacert "$E/9297/ca.pem" https://127.0.0.1:9297/__admin/health >/dev/null && break
    sleep 1
  done
  cat "$E/9297/ca.pem" "$P/ca.pem" > "$E/ca-bundle.pem.tmp"
  mv "$E/ca-bundle.pem.tmp" "$E/ca-bundle.pem"
}

case "${1:-}" in
  setup)  setup ;;
  bundle) bundle ;;
  *) echo "usage: $0 setup|bundle" >&2; exit 2 ;;
esac
