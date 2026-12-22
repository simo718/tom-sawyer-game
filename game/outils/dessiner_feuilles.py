"""Dessine les paquets de feuilles du jeu (arbres, buissons, plantes) dans deux images, lues par feuillage.gdshader.

Avant, la carte graphique redessinait chaque feuille à chaque image (+8 ms sur la HD P530) : ici on le fait une fois.
Planche de 4 dessins (colonnes) x 3 tailles de feuilles (lignes : 9, 7 et 5 feuilles d'un bord à l'autre).

  feuilles_forme.png : R, V = centre de la feuille dans le paquet (0-1) ; B = hasard de la feuille ; A = présence.
  feuilles_encre.png : R = trait du contour ; V = bord et nervure des feuilles ; B = creux sombre entre les feuilles.

Usage : python game/outils/dessiner_feuilles.py      (demande numpy et Pillow), puis godot --headless --path game --import
"""
import os
import numpy as np
from PIL import Image

TAILLE, SUR = 512, 2          # pixels par dessin, suréchantillonnage (bords lisses)
LIGNES, COLONNES = [9.0, 7.0, 5.0], 4
SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")


def pas_doux(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def paquet(nb, graine):
    rng = np.random.default_rng(graine)
    n = TAILLE * SUR
    demi = nb * 0.5
    axe = ((np.arange(n) + 0.5) / n * 2.0 - 1.0) * demi
    gx, gy = np.meshgrid(axe, -axe)               # y vers le haut
    px = 2.0 * demi / TAILLE                      # un pixel final, en unités de feuille
    s = rng.random() * 40.0
    # Feuilles sur une grille bousculée, gardées dans un contour irrégulier.
    feuilles = []
    m = int(np.ceil(demi)) + 1
    for i in range(-m, m):
        for j in range(-m, m):
            h1, h2 = rng.random(2)
            cx, cy = i + 0.5 + (h1 - 0.5) * 0.7, j + 0.5 + (h2 - 0.5) * 0.7
            a = np.arctan2(cy, cx)
            bord = demi * (0.68 + 0.10 * np.sin(a * 3 + s) + 0.08 * np.sin(a * 5 + s * 1.7) + 0.10 * (rng.random() - 0.5))
            if np.hypot(cx, cy) < bord:
                feuilles.append((cy - rng.random() * 1.2, cx, cy, rng.random(2), rng.random()))
    feuilles.sort(key=lambda f: -f[0])            # les plus hautes d'abord : celles du bas les recouvrent
    ccx, ccy, hasard = gx / demi, gy / demi, np.full((n, n), 0.5)
    dedans, d_f, v_f = np.full((n, n), -1.0), np.zeros((n, n)), np.zeros((n, n))
    u_f = np.zeros((n, n))
    for _, cx, cy, h, hz in feuilles:
        dx, dy = cx + (h[0] - 0.5) * demi * 0.9, cy + (h[1] - 0.5) * demi * 0.9 - 0.25 * demi
        l = np.hypot(dx, dy) + 1e-6
        dx, dy = dx / l, dy / l
        long_, large = 0.95 * rng.uniform(0.85, 1.12), 0.44 * rng.uniform(0.85, 1.15)
        qx, qy = gx - cx, gy - cy
        u, v = (qx * dx + qy * dy) / long_, -qx * dy + qy * dx
        v = v + 0.10 * u * u * (1 if h[0] > 0.5 else -1)          # feuille un peu courbée
        # Plus large vers la base, pointue au bout.
        d = large * (1.0 - u * u) * (1.0 - 0.28 * u) - np.abs(v)
        d[np.abs(u) > 1.0] = -1.0
        dedans = np.maximum(dedans, d)
        k = d > 0
        ccx[k], ccy[k], hasard[k], d_f[k], v_f[k], u_f[k] = cx / demi, cy / demi, hz, d[k], v[k], u[k]
    r = np.hypot(gx, gy) / demi
    vide = dedans < 0
    present = ~vide | (r < 0.42)
    fond = (vide & present).astype(float)
    encre = (1 - pas_doux(px * 1.2, px * 3.0, dedans)) * pas_doux(0.35, 0.55, r) * (1 - fond) * present
    bord_f = (1 - pas_doux(px * 0.8, px * 2.2, d_f)) * (1 - fond)
    nerf = (1 - pas_doux(px * 0.5, px * 1.5, np.abs(v_f))) * (np.abs(u_f) < 0.6) * 0.55 * (1 - fond)
    forme = np.stack([ccx * 0.5 + 0.5, ccy * 0.5 + 0.5, hasard, present.astype(float)], -1)
    traits = np.stack([encre, np.maximum(bord_f, nerf) * present, fond], -1)
    reduire = lambda t: t.reshape(TAILLE, SUR, TAILLE, SUR, -1).mean((1, 3))
    return reduire(forme), reduire(traits)


def main():
    formes, encres = [], []
    for li, nb in enumerate(LIGNES):
        paires = [paquet(nb, 100 * li + c + 5) for c in range(COLONNES)]
        formes.append(np.concatenate([p[0] for p in paires], 1))
        encres.append(np.concatenate([p[1] for p in paires], 1))
    for nom, img in [("feuilles_forme", formes), ("feuilles_encre", encres)]:
        t = (np.clip(np.concatenate(img, 0), 0, 1) * 255 + 0.5).astype(np.uint8)
        Image.fromarray(t).save(os.path.join(SORTIE, nom + ".png"), optimize=True)
        print(nom, t.shape)


if __name__ == "__main__":
    main()
