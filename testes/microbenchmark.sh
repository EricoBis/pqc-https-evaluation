#!/bin/bash

REPS=30
SECONDS_PER_RUN=3
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTDIR="$SCRIPT_DIR/../resultados/microbench"
mkdir -p "$OUTDIR"

echo "Coletando microbenchmarks ($REPS repetições, ${SECONDS_PER_RUN}s cada)..."

sudo docker run --rm \
  -v "$OUTDIR":/resultados \
  openquantumsafe/curl \
  sh -c "
    # Cabeçalhos dos CSVs
    echo 'rep,keygen_s,sign_s,verify_s' > /resultados/micro_mldsa65.csv
    echo 'rep,sign_ops,verify_ops' > /resultados/micro_ecdsa.csv
    echo 'rep,keygen_s,encaps_s,decaps_s' > /resultados/micro_mlkem768.csv
    echo 'rep,keygen_ops' > /resultados/micro_x25519.csv

    for r in \$(seq 1 $REPS); do
      echo \"  Repetição \$r/$REPS...\"

      # ML-DSA-65 (keygen, sign, verify)
      OUT=\$(openssl speed -provider oqsprovider -provider default -seconds $SECONDS_PER_RUN mldsa65 2>/dev/null | grep 'mldsa65' | tail -1)
      KG=\$(echo \$OUT | awk '{print \$2}' | sed 's/s//')
      SG=\$(echo \$OUT | awk '{print \$3}' | sed 's/s//')
      VF=\$(echo \$OUT | awk '{print \$4}' | sed 's/s//')
      echo \"\$r,\$KG,\$SG,\$VF\" >> /resultados/micro_mldsa65.csv

      # ECDSA P-256 - captura sign/s e verify/s (últimos campos) da linha nistp256
      OUT=\$(openssl speed -provider default -seconds $SECONDS_PER_RUN ecdsap256 2>/dev/null | grep 'nistp256')
      SG=\$(echo \$OUT | awk '{print \$(NF-1)}')
      VF=\$(echo \$OUT | awk '{print \$NF}')
      echo \"\$r,\$SG,\$VF\" >> /resultados/micro_ecdsa.csv

      # ML-KEM-768 (keygen, encaps, decaps)
      OUT=\$(openssl speed -provider oqsprovider -provider default -seconds $SECONDS_PER_RUN mlkem768 2>/dev/null | grep 'mlkem768' | tail -1)
      KG=\$(echo \$OUT | awk '{print \$2}' | sed 's/s//')
      EN=\$(echo \$OUT | awk '{print \$3}' | sed 's/s//')
      DE=\$(echo \$OUT | awk '{print \$4}' | sed 's/s//')
      echo \"\$r,\$KG,\$EN,\$DE\" >> /resultados/micro_mlkem768.csv

      # X25519 - captura op/s (último campo) da linha X25519
      OUT=\$(openssl speed -provider default -seconds $SECONDS_PER_RUN ecdhx25519 2>/dev/null | grep 'X25519')
      KG=\$(echo \$OUT | awk '{print \$NF}')
      echo \"\$r,\$KG\" >> /resultados/micro_x25519.csv
    done

    echo 'Coleta concluída.'
  "

echo "Resultados salvos em $OUTDIR/micro_*.csv"
