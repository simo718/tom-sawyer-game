"""Remet une texture de personnage IA dans la DA du jeu : des aplats de couleur, comme Tom et Huck.

    python game/outils/aplats_texture.py entree.png sortie.png [nb_couleurs] [detail]

Pourquoi (18/12/2026) : Hyper3D peint des volumes réalistes (dégradés, ombres cuites dans la texture).
Le shader « anime » du jeu ajoute déjà ombre en deux tons et trait d'encre ; avec une texture ombrée,
le personnage gardait un air de figurine 3D à côté de Tom.

Méthode (numpy + Pillow seulement) :
  1. léger lissage qui garde les bords (médiane) ;
  2. les noirs francs (pupilles, moustache, traits, fond) restent à part ;
  3. le reste est regroupé en `nb_couleurs` familles (k-moyennes) où la clarté compte peu :
     le blanc à l'ombre et le blanc au soleil d'un tablier tombent dans la même famille ;
  4. chaque pixel prend la couleur de sa famille, plus un peu (`detail`, 0-1) de sa clarté d'origine
     pour garder plis et visage lisibles.
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

entree, sortie = sys.argv[1], sys.argv[2]
K = int(sys.argv[3]) if len(sys.argv) > 3 else 14
DETAIL = float(sys.argv[4]) if len(sys.argv) > 4 else 0.1
POIDS_CLARTE = 0.12      # la clarté pèse peu dans le regroupement (l'ombre cuite s'efface)
SEUIL_NOIR = 0.16        # en dessous : noir franc, gardé tel quel

img = Image.open(entree).convert("RGB")
lisse = img.filter(ImageFilter.MedianFilter(5))
x = np.asarray(lisse, dtype=np.float32) / 255.0
h, w, _ = x.shape
px = x.reshape(-1, 3)


def vers_lab(c):
    """RVB (sRGB 0-1) vers un espace « clarté + deux axes de couleur » simple (YCbCr)."""
    y = 0.299 * c[:, 0] + 0.587 * c[:, 1] + 0.114 * c[:, 2]
    cb = c[:, 2] - y
    cr = c[:, 0] - y
    return np.stack([y, cb, cr], axis=1)


lab = vers_lab(px)
clarte = lab[:, 0]
noir = clarte < SEUIL_NOIR
couleur = ~noir
espace = lab * np.array([POIDS_CLARTE, 1.6, 1.6], dtype=np.float32)

# k-moyennes sur un échantillon, puis attribution de tous les pixels
rng = np.random.default_rng(1)
idx = np.flatnonzero(couleur)
ech = espace[rng.choice(idx, size=min(60000, idx.size), replace=False)]
centres = ech[rng.choice(len(ech), size=K, replace=False)]
for _ in range(25):
    d = ((ech[:, None, :] - centres[None, :, :]) ** 2).sum(axis=2)
    lab_ech = d.argmin(axis=1)
    for k in range(K):
        sel = ech[lab_ech == k]
        if len(sel):
            centres[k] = sel.mean(axis=0)

famille = np.zeros(len(px), dtype=np.int32)
for debut in range(0, len(px), 200000):
    bloc = espace[debut:debut + 200000]
    famille[debut:debut + 200000] = ((bloc[:, None, :] - centres[None, :, :]) ** 2).sum(axis=2).argmin(axis=1)

# Couleur de chaque famille : la moyenne de ses pixels les plus clairs (la teinte « au soleil »,
# le shader du jeu se charge de l'ombre).
teinte = np.zeros((K, 3), dtype=np.float32)
clarte_famille = np.zeros(K, dtype=np.float32)
for k in range(K):
    sel = couleur & (famille == k)
    if sel.any():
        c = clarte[sel]
        haut = sel.copy()
        haut[sel] = c >= np.percentile(c, 60)
        teinte[k] = px[haut].mean(axis=0)
        clarte_famille[k] = clarte[haut].mean()

resultat = px.copy()
f = famille[couleur]
# un peu de la clarté d'origine, autour de celle de la famille (plis, traits du visage)
ecart = (clarte[couleur] - clarte_famille[f])[:, None]
resultat[couleur] = np.clip(teinte[f] + DETAIL * ecart, 0.0, 1.0)
# noirs francs : encore un peu assombris, comme un trait d'encre
resultat[noir] = px[noir] * 0.8

Image.fromarray((resultat.reshape(h, w, 3) * 255).astype(np.uint8)).save(sortie)
print("aplats :", K, "familles ;", int(noir.sum()), "pixels noirs gardés ;", sortie)
