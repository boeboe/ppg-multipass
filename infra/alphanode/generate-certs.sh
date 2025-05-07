#!/bin/bash
set -e

CERTS_DIR="./certs"
SERVER_CN="${SERVER_CN:-egw-proxy}"
CLIENT_CN_ICC="${CLIENT_CN_ICC:-icc}"
CLIENT_CN_EGWD="${CLIENT_CN_EGWD:-egwd}"
DAYS_VALID=365

mkdir -p "$CERTS_DIR"

echo "Generating CA..."
openssl req -x509 -new -nodes -days $DAYS_VALID -newkey rsa:2048 \
  -subj "/CN=PratexoCA" \
  -keyout "$CERTS_DIR/ca.key" -out "$CERTS_DIR/ca.crt"

generate_cert () {
  local NAME=$1
  local CN=$2

  echo "Generating cert for $NAME (CN=$CN)..."
  openssl genrsa -out "$CERTS_DIR/client-$NAME.key" 2048

  openssl req -new -key "$CERTS_DIR/client-$NAME.key" \
    -subj "/CN=$CN" \
    -out "$CERTS_DIR/client-$NAME.csr"

  openssl x509 -req -in "$CERTS_DIR/client-$NAME.csr" -CA "$CERTS_DIR/ca.crt" -CAkey "$CERTS_DIR/ca.key" \
    -CAcreateserial -out "$CERTS_DIR/client-$NAME.crt" -days $DAYS_VALID -sha256
}

echo "Generating server cert (CN=$SERVER_CN)..."
openssl genrsa -out "$CERTS_DIR/server.key" 2048

openssl req -new -key "$CERTS_DIR/server.key" \
  -subj "/CN=$SERVER_CN" \
  -out "$CERTS_DIR/server.csr"

# ⬇️ Inline SAN extension with multiple DNS entries
openssl x509 -req -in "$CERTS_DIR/server.csr" -CA "$CERTS_DIR/ca.crt" -CAkey "$CERTS_DIR/ca.key" \
  -CAcreateserial -out "$CERTS_DIR/server.crt" -days $DAYS_VALID -sha256 \
  -extfile <(printf "subjectAltName=DNS:%s,DNS:*.%s,DNS:localhost\n" "$SERVER_CN" "$SERVER_CN")

generate_cert icc "$CLIENT_CN_ICC"
generate_cert egwd "$CLIENT_CN_EGWD"

# Create full chain bundle (identical to ca.crt now)
cp "$CERTS_DIR/ca.crt" "$CERTS_DIR/ca-certificate-chain.crt"

echo "✅ All certs generated in $CERTS_DIR"