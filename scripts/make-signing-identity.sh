#!/usr/bin/env bash
# Creates a self-signed code-signing identity so Accessibility survives rebuilds.
# No Apple Developer ID is required. Safe to run again: it is a no-op when the identity exists.
set -euo pipefail

name="${ENTRELINHA_SIGN_IDENTITY:-Entrelinha Self-Signed}"
keychain="${ENTRELINHA_KEYCHAIN:-$HOME/Library/Keychains/login.keychain-db}"

if security find-certificate -c "$name" "$keychain" >/dev/null 2>&1; then
    echo "$name"
    exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/openssl.cnf" <<EOF
[req]
distinguished_name=dn
x509_extensions=ext
prompt=no
[dn]
CN=$name
[ext]
basicConstraints=critical,CA:false
keyUsage=critical,digitalSignature
extendedKeyUsage=critical,codeSigning
EOF

/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
    -keyout "$tmp/key.pem" -out "$tmp/cert.pem" -config "$tmp/openssl.cnf" >/dev/null 2>&1
/usr/bin/openssl pkcs12 -export -inkey "$tmp/key.pem" -in "$tmp/cert.pem" \
    -out "$tmp/identity.p12" -passout pass:entrelinha -name "$name" >/dev/null 2>&1

security import "$tmp/identity.p12" -k "$keychain" -P "entrelinha" \
    -T /usr/bin/codesign -T /usr/bin/security >/dev/null

echo "$name"
