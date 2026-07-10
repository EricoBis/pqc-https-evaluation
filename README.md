# Avaliação de Criptografia Pós-Quântica em HTTPS

Trabalho de Conclusão de Curso que avalia o impacto de algoritmos de criptografia
pós-quântica (PQC) no handshake TLS 1.3 em HTTPS, comparando três cenários:
criptografia clássica, PQC puro e um esquema híbrido. O objetivo é medir o
overhead de tempo de handshake e o crescimento no tamanho de certificados e
chaves ao migrar para algoritmos resistentes a computadores quânticos.

## Ambiente de testes

- **Hardware:** AMD Ryzen 5 5500U, 8 GB RAM
- **Sistema operacional:** Ubuntu 24.04.1
- **Virtualização:** Docker, usando as imagens:
  - [`openquantumsafe/nginx`](https://hub.docker.com/r/openquantumsafe/nginx) — servidores HTTPS de teste
  - [`openquantumsafe/curl`](https://hub.docker.com/r/openquantumsafe/curl) — cliente para medição de handshake e microbenchmarks
- **Criptografia:** OpenSSL 3.4.0 + [oqs-provider](https://github.com/open-quantum-safe/oqs-provider)

## Cenários avaliados

Cada cenário roda em um container Nginx isolado, todos com TLS 1.3, variando
apenas o grupo de troca de chaves (KEX) e o algoritmo de assinatura do certificado:

| Cenário | Nome | Porta | Assinatura do certificado | Grupo de KEX |
|---|---|---|---|---|
| A | Clássico | 4431 | ECDSA P-256 | X25519 |
| B | PQC Puro | 4432 | ML-DSA-65 | ML-KEM-768 |
| C | Híbrido | 4433 | ECDSA P-256 | X25519MLKEM768 |

O cenário híbrido reaproveita a mesma CA e o mesmo algoritmo de assinatura do
cenário clássico — a diferença está exclusivamente no grupo de KEX, que combina
X25519 (clássico) com ML-KEM-768 (pós-quântico).

## Como reproduzir

### Pré-requisitos

- Docker instalado e o usuário com permissão para rodá-lo (os scripts usam `sudo docker run`)
- Python 3 com `numpy`, `scipy` e `matplotlib` instalados

### 1. Gerar os certificados

```bash
cd certs
./gerar-certificados.sh
```

Isso cria as CAs e os certificados de servidor para os três cenários (nenhum
desses arquivos é versionado no git — veja o `.gitignore`).

### 2. Subir os servidores Nginx

Para cada cenário, suba um container Nginx com o `nginx.conf` correspondente e
o volume de certificados montado em `/certs`, por exemplo:

```bash
sudo docker run --rm -d --name cenario-a \
  -v "$(pwd)/certs":/certs \
  -v "$(pwd)/cenarios/cenario-a/nginx.conf":/etc/nginx/nginx.conf \
  -p 4431:4431 \
  openquantumsafe/nginx

sudo docker run --rm -d --name cenario-b \
  -v "$(pwd)/certs":/certs \
  -v "$(pwd)/cenarios/cenario-b/nginx.conf":/etc/nginx/nginx.conf \
  -p 4432:4432 \
  openquantumsafe/nginx

sudo docker run --rm -d --name cenario-c \
  -v "$(pwd)/certs":/certs \
  -v "$(pwd)/cenarios/cenario-c/nginx.conf":/etc/nginx/nginx.conf \
  -p 4433:4433 \
  openquantumsafe/nginx
```

### 3. Medir o tempo de handshake

```bash
./testes/medir-handshake.sh
```

Executa 1000 handshakes TLS por cenário e salva os tempos em
`resultados/handshake/{classico,pqc-puro,hibrido}.csv`.

### 4. Rodar os microbenchmarks

```bash
./testes/microbenchmark.sh
```

Mede keygen/sign/verify (ECDSA e ML-DSA-65) e keygen/encaps/decaps (X25519 e
ML-KEM-768), salvando em `resultados/microbench/micro_*.csv`.

### 5. Gerar estatísticas e gráficos

```bash
python3 testes/testes_estatisticos.py
python3 testes/gerar-graficos.py
```

O primeiro imprime estatísticas descritivas e os testes de Kruskal-Wallis e
Mann-Whitney U (com correção de Bonferroni); o segundo gera os gráficos em
`resultados/graficos/`.

## Resultados principais

| Métrica | Clássico | PQC Puro | Híbrido |
|---|---|---|---|
| Overhead de handshake (vs. clássico) | — | **+9,8%** | **+9,0%** |
| Tamanho do certificado de servidor | 562 B | 7497 B (**13,3x**) | 562 B |
| Tamanho da chave privada | 241 B | 8196 B (**34x**) | 241 B |

Os testes estatísticos (Kruskal-Wallis seguido de Mann-Whitney U com correção
de Bonferroni, n=1000 por cenário) confirmam diferença significativa
(α=0,05) entre os três cenários no tempo de handshake TLS. Detalhes completos
da análise estão em `testes/testes_estatisticos.py` e nos gráficos em
`resultados/graficos/`.

## Licença

Este projeto está licenciado sob a licença MIT — veja o arquivo [LICENSE](LICENSE).
