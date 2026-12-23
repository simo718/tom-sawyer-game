"""Finit la texture de Ben (Hyper3D) : la tête garde sa cuisson, le reste devient des aplats.
Chaque point est rangé dans une matière d'après sa teinte (peau, chemise, pantalon, bretelles, pinces), puis prend la couleur
franche de cette matière avec un peu de sa clarté d'origine (plis). Les noirs de cuisson prennent la couleur voisine.
Usage : python game/outils/finir_texture_ben.py ben_couleur.png zones.json sortie.png"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

cuite, zones, sortie = sys.argv[1:4]
img = Image.open(cuite).convert("RGB")
orig = np.asarray(img, float)
doux = np.asarray(img.filter(ImageFilter.MedianFilter(5)), float)
W = orig.shape[0]
z = json.load(open(zones))


def zone(tris):
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    for t in tris:
        d.polygon([(u * W, (1 - v) * W) for u, v in t], fill=255)
    return np.asarray(m.filter(ImageFilter.MaxFilter(5))) > 0



r, g, b = doux[..., 0], doux[..., 1], doux[..., 2]
v = doux.max(2)
s = (v - doux.min(2)) / np.maximum(v, 1)
vert = (g > r * 1.06) & (v > 45)
chaud = ~vert & (s > 0.24)
tete = zone(z["tete"]) & ~vert
bretelle = chaud & (v <= 125) & zone(z["torse"])   # ailleurs, un brun sombre est de la peau à l'ombre (cuisson)
pantalon = zone(z["pantalon"]) & ~zone(z["torse"]) & (v < 200)   # tout, même les reflets de peau entre les cuisses
vert &= ~pantalon
chaud &= ~pantalon
bretelle &= ~pantalon
MATIERES = [  # masque, couleur, clarté normale, part de clarté gardée
    (vert, (188, 222, 200), 225, 0.75),
    (chaud & ~bretelle & (v > 60), (246, 186, 150), 245, 0.14),
    (bretelle & (v > 45), (92, 60, 48), 88, 0.25),
    (~vert & ~chaud & ~pantalon & (v > 125), (222, 222, 218), 215, 0.5),
    (~vert & ~chaud & (pantalon | (v <= 125)) & (v > 34), (72, 73, 78), 74, 0.35),
]
out, plein = orig.copy(), tete.copy()
for masque, couleur, normale, part in MATIERES:
    masque = masque & ~tete
    k = np.clip(v / normale, 0.45, 1.08) ** part
    out[masque] = (np.array(couleur) * k[..., None])[masque]
    plein |= masque
    print("MASQUE", couleur, int(masque.sum()))
for _ in range(48):   # noirs de cuisson et marges des îlots : couleur voisine
    if plein.all():
        break
    somme, poids = np.zeros_like(out), np.zeros((W, W))
    for dec in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        ok = np.roll(plein, dec, (0, 1))
        somme += np.roll(out, dec, (0, 1)) * ok[..., None]
        poids += ok
    n = ~plein & (poids > 0)
    out[n] = somme[n] / poids[n][:, None]
    plein |= n
# Cheveux : creux sombres de la cuisson effacés (petites marques au-dessus des oreilles), mèches gardées en plus doux.
ch = tete & (out[..., 0] > out[..., 1] * 1.5) & (s > 0.5) & (v < 178)
k = np.clip(v / 178, 0.3, 1)[..., None]
out = np.where(ch[..., None], np.array([178, 88, 50]) * k ** 0.4, out)
# Peau du visage lissée (fines bandes de cuisson sur le front), sans toucher aux yeux, à la bouche ni aux mèches.
large = np.asarray(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(21)), float)
plat = tete & (out[..., 1] > 135) & (np.abs(out - large).max(2) < 22)
out[plat] = large[plat]
# Joues : rose moins vif (la fiche a un rose discret).
rose = tete & (orig[..., 0] > 215) & (orig[..., 2] > orig[..., 1] * 0.93) & (orig[..., 1] < 190)
flou = np.asarray(Image.fromarray(rose.astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(9)), float)[..., None] / 255
out = out * (1 - 0.45 * flou) + np.array([250, 190, 158]) * 0.45 * flou
# Plis de la chemise : les creux deviennent des traits doux.
lisse = np.asarray(Image.fromarray(np.clip(orig, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(12)), float)
pli = np.clip(lisse.max(2) - v - 7, 0, 30)[..., None] * (vert & ~tete)[..., None]
out -= pli * np.array([2.2, 1.9, 1.9])
# Traits du visage (bouche, nez, sourcils) renforcés, comme pour Huck.
lisse = np.asarray(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7)), float)
creux = np.minimum(out - lisse, 0) * (tete & (lisse.max(2) > 190) & (lisse[..., 1] > 150) & (out[..., 1] > 60) & ~ch)[..., None]
fin = np.asarray(Image.fromarray(np.clip(-creux, 0, 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)), float)
out = np.clip(out - fin * 1.4, 0, 255)
Image.fromarray(out.astype(np.uint8)).save(sortie)
print("OK", sortie)
