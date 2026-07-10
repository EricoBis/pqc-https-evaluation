import csv
import os
from scipy import stats
import numpy as np

def carregar_dados(caminho):
    tempos = []
    with open(caminho) as f:
        reader = csv.DictReader(f)
        for row in reader:
            v = float(row["tempo_ms"])
            if v > 0:
                tempos.append(v)
    return np.array(tempos)

base = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resultados", "handshake") + os.sep
classico = carregar_dados(base + "classico.csv")
pqc_puro = carregar_dados(base + "pqc-puro.csv")
hibrido  = carregar_dados(base + "hibrido.csv")

print("=" * 60)
print("ESTATÍSTICAS DESCRITIVAS")
print("=" * 60)
for nome, dados in [("Clássico", classico), ("PQC Puro", pqc_puro), ("Híbrido", hibrido)]:
    print(f"{nome}: média={np.mean(dados):.3f}ms  dp={np.std(dados):.3f}ms  n={len(dados)}")

print()
print("=" * 60)
print("KRUSKAL-WALLIS (três cenários)")
print("=" * 60)
stat_kw, p_kw = stats.kruskal(classico, pqc_puro, hibrido)
print(f"H = {stat_kw:.4f}")
print(f"p = {p_kw:.2e}")
print(f"Significativo (α=0.05): {'Sim' if p_kw < 0.05 else 'Não'}")

print()
print("=" * 60)
print("MANN-WHITNEY U (comparações par a par)")
print("=" * 60)
pares = [
    ("Clássico × PQC Puro", classico, pqc_puro),
    ("Clássico × Híbrido",  classico, hibrido),
    ("PQC Puro × Híbrido",  pqc_puro, hibrido),
]

alpha_bonferroni = 0.05 / 3

for nome, a, b in pares:
    stat_mw, p_mw = stats.mannwhitneyu(a, b, alternative="two-sided")
    diff_abs = np.mean(b) - np.mean(a)
    diff_pct = (diff_abs / np.mean(a)) * 100
    sig = "Sim" if p_mw < alpha_bonferroni else "Não"
    print(f"\n{nome}")
    print(f"  U = {stat_mw:.1f}")
    print(f"  p = {p_mw:.2e}")
    print(f"  Significativo (α={alpha_bonferroni:.4f} com Bonferroni): {sig}")
    print(f"  Diferença absoluta: {diff_abs:+.3f}ms")
    print(f"  Diferença relativa: {diff_pct:+.2f}%")
