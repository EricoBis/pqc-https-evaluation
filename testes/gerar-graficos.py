import csv
import statistics
import os
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
import numpy as np

# ── Carregar dados ──────────────────────────────────────────────────────────
REPO_ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
base = os.path.join(REPO_ROOT, "resultados", "handshake") + os.sep
graficos_dir = os.path.join(REPO_ROOT, "resultados", "graficos") + os.sep
cenarios = ["classico", "pqc-puro", "hibrido"]
labels   = ["Clássico\n(ECDSA+X25519)", "PQC Puro\n(ML-DSA+ML-KEM)", "Híbrido\n(ECDSA+X25519MLKEM768)"]
cores    = ["#2196F3", "#F44336", "#4CAF50"]

dados = {}
for nome in cenarios:
    with open(base + nome + ".csv") as f:
        reader = csv.DictReader(f)
        dados[nome] = [float(r["tempo_ms"]) for r in reader if float(r["tempo_ms"]) > 0]

medias  = [statistics.mean(dados[c])   for c in cenarios]
desvios = [statistics.stdev(dados[c])  for c in cenarios]
medianas= [statistics.median(dados[c]) for c in cenarios]
p95     = [sorted(dados[c])[int(len(dados[c])*0.95)] for c in cenarios]

# ── Gráfico 1: Barras comparativas ─────────────────────────────────────────
fig, ax = plt.subplots(figsize=(9, 5))
x = np.arange(len(cenarios))
bars = ax.bar(x, medias, yerr=desvios, capsize=6,
              color=cores, edgecolor="white", linewidth=1.2, width=0.5)

for bar, media in zip(bars, medias):
    ax.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.3,
            f"{media:.2f} ms", ha="center", va="bottom", fontsize=10, fontweight="bold")

ax.set_xticks(x)
ax.set_xticklabels(labels, fontsize=10)
ax.set_ylabel("Tempo de Handshake TLS (ms)", fontsize=11)
ax.set_title("Comparação do Tempo de Handshake TLS\nClássico vs PQC Puro vs Híbrido (n=1000)", fontsize=12)
ax.set_ylim(0, max(medias) * 1.25)
ax.yaxis.grid(True, linestyle="--", alpha=0.6)
ax.set_axisbelow(True)
plt.tight_layout()
plt.savefig(graficos_dir + "grafico_barras.png", dpi=150)
plt.close()
print("Gráfico 1 salvo: grafico_barras.png")

# ── Gráfico 2: Boxplot distribuição ────────────────────────────────────────
fig, ax = plt.subplots(figsize=(9, 5))
bp = ax.boxplot([dados[c] for c in cenarios], labels=labels,
                patch_artist=True, notch=False,
                medianprops=dict(color="black", linewidth=2))

for patch, cor in zip(bp["boxes"], cores):
    patch.set_facecolor(cor)
    patch.set_alpha(0.7)

ax.set_ylabel("Tempo de Handshake TLS (ms)", fontsize=11)
ax.set_title("Distribuição do Tempo de Handshake TLS\nClássico vs PQC Puro vs Híbrido (n=1000)", fontsize=12)
ax.yaxis.grid(True, linestyle="--", alpha=0.6)
ax.set_axisbelow(True)
plt.tight_layout()
plt.savefig(graficos_dir + "grafico_boxplot.png", dpi=150)
plt.close()
print("Gráfico 2 salvo: grafico_boxplot.png")

# ── Gráfico 3: Tamanho de certificados ─────────────────────────────────────
fig, ax = plt.subplots(figsize=(9, 5))
artefatos  = ["CA Cert", "Server Cert", "Chave Privada"]
tam_classico = [591,  562,  241]
tam_pqc      = [7521, 7497, 8196]

x = np.arange(len(artefatos))
w = 0.35
b1 = ax.bar(x - w/2, tam_classico, w, label="Clássico (ECDSA)", color="#2196F3", edgecolor="white")
b2 = ax.bar(x + w/2, tam_pqc,      w, label="PQC (ML-DSA)",     color="#F44336", edgecolor="white")

for bar in b1:
    ax.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 50,
            f"{int(bar.get_height())}B", ha="center", va="bottom", fontsize=9)
for bar in b2:
    ax.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 50,
            f"{int(bar.get_height())}B", ha="center", va="bottom", fontsize=9)

ax.set_xticks(x)
ax.set_xticklabels(artefatos, fontsize=11)
ax.set_ylabel("Tamanho (bytes)", fontsize=11)
ax.set_title("Tamanho de Certificados e Chaves\nClássico (ECDSA) vs PQC (ML-DSA)", fontsize=12)
ax.legend(fontsize=10)
ax.yaxis.grid(True, linestyle="--", alpha=0.6)
ax.set_axisbelow(True)
plt.tight_layout()
plt.savefig(graficos_dir + "grafico_certificados.png", dpi=150)
plt.close()
print("Gráfico 3 salvo: grafico_certificados.png")

print(f"\nTodos os gráficos gerados em {graficos_dir}")
