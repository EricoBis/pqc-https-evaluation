#!/bin/bash
# Gera as CAs e certificados de servidor usados pelos três cenários:
#   Cenário A (Clássico) - CA e servidor ECDSA P-256
#   Cenário B (PQC Puro) - CA e servidor ML-DSA-65 (via oqs-provider)
#   Cenário C (Híbrido)  - reaproveita a CA do cenário A (mesma assinatura
#                          ECDSA); o híbrido está apenas no grupo de KEX
#                          (X25519MLKEM768) usado no nginx.conf, não no certificado.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "== Cenário A - CA e servidor ECDSA P-256 =="
sudo docker run --rm -v "$SCRIPT_DIR":/certs openquantumsafe/curl sh -c "
  cd /certs
  openssl ecparam -genkey -name prime256v1 -noout -out ca-a.key
  openssl req -new -x509 -key ca-a.key -out ca-a.crt -days 365 -subj '/CN=TCC-CA-Classic'

  openssl ecparam -genkey -name prime256v1 -noout -out server-a.key
  openssl req -new -key server-a.key -out server-a.csr -subj '/CN=localhost'
  openssl x509 -req -in server-a.csr -CA ca-a.crt -CAkey ca-a.key -CAcreateserial -out server-a.crt -days 365
"

echo "== Cenário B - CA e servidor ML-DSA-65 (PQC) =="
sudo docker run --rm -v "$SCRIPT_DIR":/certs openquantumsafe/curl sh -c "
  cd /certs
  openssl req -x509 -new -provider oqsprovider -provider default \
    -newkey mldsa65 -keyout ca-b.key -out ca-b.crt -nodes -days 365 -subj '/CN=TCC-CA-PQC'

  openssl genpkey -provider oqsprovider -provider default -algorithm mldsa65 -out server-b.key
  openssl req -new -provider oqsprovider -provider default -key server-b.key -out server-b.csr -subj '/CN=localhost'
  openssl x509 -req -provider oqsprovider -provider default \
    -in server-b.csr -CA ca-b.crt -CAkey ca-b.key -CAcreateserial -out server-b.crt -days 365
"

echo "== Cenário C - Híbrido: reaproveita a CA do cenário A =="
cp ca-a.crt ca-c.crt
sudo docker run --rm -v "$SCRIPT_DIR":/certs openquantumsafe/curl sh -c "
  cd /certs
  openssl ecparam -genkey -name prime256v1 -noout -out server-c.key
  openssl req -new -key server-c.key -out server-c.csr -subj '/CN=localhost'
  openssl x509 -req -in server-c.csr -CA ca-a.crt -CAkey ca-a.key -CAserial ca-a.srl -out server-c.crt -days 365
  rm -f server-c.csr
"

echo "Certificados gerados em $SCRIPT_DIR"
