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
  -keyout "$CERTS_DIR/ca.key" \
  -out "$CERTS_DIR/ca.crt" \
  -extensions v3_ca \
  -config <(printf "[req]\ndistinguished_name=req\n\n[v3_ca]\nbasicConstraints=critical,CA:true\nkeyUsage=critical,digitalSignature,keyCertSign,cRLSign\nsubjectKeyIdentifier=hash\nauthorityKeyIdentifier=keyid:always,issuer:always\n")

generate_cert() {
  local NAME=$1
  local CN=$2

  echo "Generating client cert for $NAME (CN=$CN)..."
  openssl genrsa -out "$CERTS_DIR/client-$NAME.key" 2048

  openssl req -new -key "$CERTS_DIR/client-$NAME.key" \
    -subj "/CN=$CN" \
    -out "$CERTS_DIR/client-$NAME.csr"

  openssl x509 -req -in "$CERTS_DIR/client-$NAME.csr" \
    -CA "$CERTS_DIR/ca.crt" -CAkey "$CERTS_DIR/ca.key" -CAcreateserial \
    -out "$CERTS_DIR/client-$NAME.crt" -days $DAYS_VALID -sha256 \
    -extensions v3_req \
    -extfile <(printf "[v3_req]\nkeyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=clientAuth\nsubjectAltName=DNS:%s\n" "$CN")
}

echo "Generating server cert (CN=$SERVER_CN)..."
openssl genrsa -out "$CERTS_DIR/server.key" 2048

openssl req -new -key "$CERTS_DIR/server.key" \
  -subj "/CN=$SERVER_CN" \
  -out "$CERTS_DIR/server.csr"

openssl x509 -req -in "$CERTS_DIR/server.csr" \
  -CA "$CERTS_DIR/ca.crt" -CAkey "$CERTS_DIR/ca.key" -CAcreateserial \
  -out "$CERTS_DIR/server.crt" -days $DAYS_VALID -sha256 \
  -extensions v3_req \
  -extfile <(printf "[v3_req]\nkeyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\nsubjectAltName=DNS:%s,DNS:*.%s,DNS:localhost\n" "$SERVER_CN" "$SERVER_CN")

generate_cert icc "$CLIENT_CN_ICC"
generate_cert egwd "$CLIENT_CN_EGWD"

cp "$CERTS_DIR/ca.crt" "$CERTS_DIR/ca-certificate-chain.crt"

echo "✅ All certs generated in $CERTS_DIR"