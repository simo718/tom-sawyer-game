"""Finit la texture de Huck (Hyper3D) : aplats sur les vêtements, tête et chapeau gardés tels que cuits
(les aplats effacent les yeux et le ruban), teintes rapprochées de la fiche references/concept/personnages/huck-face.png.
Usage : python game/outils/finir_texture_huck.py huck_couleur.png base_aplats.png zones.json sortie.png"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

cuite, aplats, zones, sortie = sys.argv[1:5]
orig = np.array(Image.open(cuite).convert("RGB")).astype(float)
base = np.array(Image.open(aplats).convert("RGB")).astype(float)
W = orig.shape[0]
z = json.load(open(zones))


def masque(tris):
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    for t in tris:
        d.polygon([(u * W, (1 - v) * W) for u, v in t], fill=255)
    return np.array(m.filter(ImageFilter.MaxFilter(5))) > 0


tete, chapeau = masque(z["tete"]), masque(z["chapeau"])
out = np.where((tete | chapeau)[..., None], orig, base)
r, g, b = out[..., 0], out[..., 1], out[..., 2]
v = out.max(2)
s = (v - out.min(2)) / np.maximum(v, 1)
rouge = ~tete & ~chapeau & (s > 0.55) & (g < b * 1.25) & (v > 60)
ocre = ~tete & ~chapeau & (s > 0.58) & (g > b * 1.6) & (v > 60)
# Feutre clair du dessus du chapeau : brun taupe de la fiche ; le dessous, déjà sombre, ne bouge presque pas.
k = np.clip((v - 105) / 60, 0, 1)[..., None] * chapeau[..., None]
out = out * (1 - k) + out * np.array([0.66, 0.64, 0.65]) * k
out[rouge] *= np.array([0.92, 0.80, 0.90])
out[ocre] *= np.array([0.95, 0.94, 0.84])
# Taches noires de cuisson (intérieur des manches, plis cachés) : chaque point presque noir des vêtements prend la couleur
# valable la plus proche. La tête et le chapeau gardent leurs vrais noirs.
noir = (out.max(2) < 70) & ~tete & ~chapeau
for _ in range(60):
    if not noir.any():
        break
    somme, poids = np.zeros_like(out), np.zeros((W, W))
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        ok = np.roll(~noir, (dy, dx), (0, 1))
        somme += np.roll(out, (dy, dx), (0, 1)) * ok[..., None]
        poids += ok
    plein = noir & (poids > 0)
    out[plein] = somme[plein] / poids[plein][:, None]
    noir &= ~plein

def dilater(m, n):
    return np.array(Image.fromarray(m.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(n))) > 0


# Entre le rouge et l'ocre, la mise en aplats laisse un filet couleur peau (couleur intermédiaire) :
# on en fait un trait d'encre brun, comme sur la fiche (bretelles, bavette).
r, g, b = out[..., 0], out[..., 1], out[..., 2]
v = out.max(2)
s = (v - out.min(2)) / np.maximum(v, 1)
rouge2 = (s > 0.55) & (g < b * 1.3) & (v > 90)
ocre2 = (s > 0.6) & (g > b * 1.6) & (v > 90)
filet = ~tete & ~chapeau & ~rouge2 & ~ocre2 & dilater(rouge2, 11) & dilater(ocre2, 11)
out[dilater(filet, 3) & ~tete & ~chapeau] = np.array([74, 34, 22])

# Bouche, nez, sourcils : traits fins renforcés (ce qui est plus sombre que son voisinage le devient davantage).
flou = np.array(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7))).astype(float)
creux = np.minimum(out - flou, 0) * (tete & (flou.max(2) > 190))[..., None]
fin = np.array(Image.fromarray(np.clip(-creux, 0, 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))).astype(float)
out = np.clip(out - fin * 1.3, 0, 255)

# Yeux agrandis (loupe douce autour de chaque oeil).
yy, xx = np.mgrid[0:W, 0:W]
for cx, cy, rayon in ((738, 542, 36), (1624, 1943, 34)):
    d = np.hypot(xx - cx, yy - cy) / rayon
    zoom = 1 + 0.30 * np.clip(1.6 * (1 - d), 0, 1)
    sx = np.clip(np.round(cx + (xx - cx) / zoom), 0, W - 1).astype(int)
    sy = np.clip(np.round(cy + (yy - cy) / zoom), 0, W - 1).astype(int)
    out = np.where((d < 1)[..., None], out[sy, sx], out)

# Pupilles redessinées plus grandes : à distance de jeu, le blanc de l'oeil mangeait tout et le regard paraissait bleu pâle.
# (centre x, y, demi-axes, angle en degrés, dans la texture 2048 de cette génération)
PUPILLES = [(745.5, 543.5, 12.0, 14.0, 0), (1619.0, 1943.5, 9.5, 14.5, -20)]
for cx, cy, rx, ry, angle in PUPILLES:
    c, n = np.cos(np.radians(angle)), np.sin(np.radians(angle))
    dx, dy = xx - cx, yy - cy
    d = np.hypot((dx * c + dy * n) / rx, (-dx * n + dy * c) / ry)
    k = np.clip((1.0 - d) * min(rx, ry) + 0.5, 0, 1)[..., None]
    out = out * (1 - k) + np.array([48, 31, 26]) * k
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(sortie)
print("OK", sortie, "tete", int(tete.sum()), "chapeau", int(chapeau.sum()))
