#!/bin/bash

CENARIOS=("a" "b" "c")
PORTAS=("4431" "4432" "4433")
NOMES=("classico" "pqc-puro" "hibrido")
CURVES=("X25519" "mlkem768" "X25519MLKEM768")
RUNS=1000
IP="172.17.0.1"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"
CERTS_DIR="$REPO_ROOT/certs"
OUTDIR="$REPO_ROOT/resultados/handshake"

mkdir -p "$OUTDIR"

for i in 0 1 2; do
  CENARIO=${CENARIOS[$i]}
  PORTA=${PORTAS[$i]}
  NOME=${NOMES[$i]}
  CURVE=${CURVES[$i]}
  OUTPUT=/resultados/${NOME}.csv

  echo "Medindo cenário ${NOME} (${RUNS} runs)..."

  sudo docker run --rm \
    -v "$CERTS_DIR":/certs \
    -v "$OUTDIR":/resultados \
    openquantumsafe/curl \
    sh -c "
      echo 'run,tempo_ms' > ${OUTPUT}
      for j in \$(seq 1 ${RUNS}); do
        TEMPO=\$(curl -sk --insecure \
          --curves ${CURVE} \
          -w '%{time_appconnect}' -o /dev/null \
          https://${IP}:${PORTA})
        TEMPO_MS=\$(awk \"BEGIN {printf \\\"%.3f\\\", \$TEMPO * 1000}\")
        echo \"\$j,\$TEMPO_MS\" >> ${OUTPUT}
        if [ \$((j % 100)) -eq 0 ]; then
          echo \"  \$j/${RUNS} concluídos...\"
        fi
      done
    "

  echo "  Salvo em $OUTDIR/${NOME}.csv"
done

echo "Todos os testes concluídos!"
