"""Nettoie le tablier du boulanger et de l'épicier : taches noires (endroits non cuits), trou et tache peints par l'IA, marbrures.
Le reste (tête, chemise, pantalon) garde ses aplats ; seuls les endroits non cuits y prennent la couleur voisine sur le corps.
Usage : python game/outils/finir_texture_tablier.py boulanger|epicier cuite.png aplats.png positions.npz sortie.png
(avant : reparer_uv.py puis uv_positions.py sur le .fbx)"""
import sys
import numpy as np
from PIL import Image, ImageFilter
from carte_positions import carte_positions

qui_, cuite, aplats, positions, sortie = sys.argv[1:6]
doux = np.array(Image.open(cuite).convert("RGB").filter(ImageFilter.MedianFilter(5)), float)
out = np.array(Image.open(aplats).convert("RGB"), float)
W = doux.shape[0]
z = np.load(positions)
P, N, dans, tri = carte_positions(z["uv"], z["pos"], z["nor"], W)
X, Y, H = P[..., 0], P[..., 1], P[..., 2]

# ---- endroits non cuits : couleur du triangle cuit voisin, orienté pareil
noir = np.full(len(z["uv"]), 255.0)
for poids in ((1, 1, 1), (4, 1, 1), (1, 4, 1), (1, 1, 4)):
    f = np.array(poids, float) / sum(poids)
    q = f @ z["uv"]
    noir = np.minimum(noir, doux[((1 - q[:, 1]) * W - 0.5).round().astype(int).clip(0, W - 1), (q[:, 0] * W - 0.5).round().astype(int).clip(0, W - 1)].max(1))
ct, cp, cn = z["uv"].mean(1), z["pos"].mean(1), z["nor"].mean(1)
iy, ix = ((1 - ct[:, 1]) * W - 0.5).round().astype(int).clip(0, W - 1), (ct[:, 0] * W - 0.5).round().astype(int).clip(0, W - 1)
bons = np.flatnonzero(noir >= 14)
rang = np.argsort(tri, axis=None)                      # points de texture rangés par triangle
debut = np.searchsorted(tri.ravel()[rang], np.arange(len(ct) + 1))
for i in np.flatnonzero(noir < 14):
    d = np.linalg.norm(cp[bons] - cp[i], axis=1)
    pres = np.argpartition(d, 14)[:14]
    j = bons[pres[(cn[bons[pres]] @ cn[i] - 8 * d[pres]).argmax()]]
    pts = rang[debut[i]:debut[i + 1]]
    doux.reshape(-1, 3)[pts] = doux[iy[j], ix[j]]
    out.reshape(-1, 3)[pts] = out[iy[j], ix[j]]
print("NON CUITS", int((noir < 14).sum()), "triangles")

r, g, b = doux[..., 0], doux[..., 1], doux[..., 2]
v = doux.max(2)
s = (v - doux.min(2)) / np.maximum(v, 1)


def flou(a, k):
    q = np.pad(a, k + 1, mode="edge").cumsum(0).cumsum(1)
    e = 2 * k + 1
    return (q[e:, e:] - q[:-e, e:] - q[e:, :-e] + q[:-e, :-e])[:W, :W] / e ** 2


if qui_ == "boulanger":
    CLAIR, OMBRE, seuil = (247, 243, 234), (214, 206, 194), 0.90
    tablier = (s < 0.155) & (v > 120) & (H < 0.86)
    force = (X > -0.170) & (X < -0.055) & (H > 0.26) & (H < 0.36) & (Y < -0.075 + 1.35 * np.maximum(-0.10 - X, 0))      # bord du trou recousu (boucher_trous.py) peint par l'IA
    force |= (abs(X) < 0.06) & (H > 0.42) & (H < 0.50) & (Y < -0.05)                 # trou recousu sous le noeud
    force |= (X > 0.02) & (X < 0.12) & (H > 0.58) & (H < 0.68) & (Y < -0.05) & (N[..., 1] < 0.1)         # farine grise sur le ventre
    force |= (abs(X) > 0.156) & (H > 0.245) & (H < 0.385)                                                # bords, sous les mains
    force |= (abs(X) > 0.12) & (H > 0.25) & (H < 0.57) & (s < 0.34) & (v > 55)                             # plaques grises sur les côtés
    TAILLE, BAS, LARGE = 0.565, 0.245, 0.150
else:
    CLAIR, OMBRE, seuil = (45, 84, 56), (30, 60, 42), 0.84
    tablier = (g > r * 1.18) & (g > b * 1.08) & (H < 0.90)
    force = (abs(X) > 0.112) & (H > 0.265) & (H < 0.375)
    force |= (abs(X) < 0.112) & (Y < 0.02) & (H > 0.55) & (H < 0.62)                                      # éclat clair à la taille
    TAILLE, BAS, LARGE = 0.585, 0.268, 0.115
force |= (out.max(2) < 30) & (abs(X) > LARGE - 0.03) & (H > BAS) & (H < 0.40)      # noirs restants sur les côtés
tablier = (tablier | force) & dans
tablier = (flou(tablier * 1.0, 3) / np.maximum(flou(dans * 1.0, 3), 1e-3) > 0.5) & dans
m = tablier * 1.0
creux = flou(v * m, 3) / np.maximum(flou(v * m, 16), 1) * flou(m, 16) / np.maximum(flou(m, 3), 1e-3)
out[tablier] = CLAIR
out[tablier & ~force & (creux < seuil)] = OMBRE
# Plis dessinés : pointes d'ombre qui descendent de la ceinture, et d'autres qui montent de l'ourlet.
devant = tablier & (N[..., 1] < 0.25) & (H < TAILLE)
for part, bout, larg in ((-0.78, 0.44, 0.007), (-0.42, 0.49, 0.005), (0.30, 0.48, 0.005), (0.66, 0.43, 0.007)):
    k = np.clip((H - bout) / (TAILLE - bout), 0, 1)
    d = X - part * LARGE * (1 + 0.10 * (1 - k))
    out[devant & (d > 0) & (d < larg * k)] = OMBRE
for part, bout, larg in ((-0.60, 0.40, 0.010), (0.12, 0.37, 0.008), (0.80, 0.41, 0.010)):
    k = np.clip((bout - H) / (bout - BAS), 0, 1)
    d = X - part * LARGE
    out[devant & (d > 0) & (d < larg * k ** 0.8)] = OMBRE
print("MASQUE", int(tablier.sum()), "points de tablier")

plein = dans.copy()
for _ in range(24):                                    # marges des morceaux
    n = np.zeros((W, W)); som = np.zeros_like(out)
    for dec in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        q = np.roll(plein, dec, (0, 1)); n += q; som += np.roll(out, dec, (0, 1)) * q[..., None]
    k = ~plein & (n > 0)
    out[k] = som[k] / n[k][:, None]
    plein |= k
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(sortie)
print("OK", sortie)
