"""Finit la texture de Becky (Hyper3D) : visage redessiné de face et projeté, tout le reste en aplats de dessin animé.
Chaque point est rangé dans une matière d'après sa teinte et sa place, puis prend la couleur franche de cette matière avec un
peu de sa clarté d'origine (plis, tresses). Les noirs de cuisson prennent la couleur voisine.
Le visage de la fiche (yeux, cils, joues, bouche) est dessiné dans dessiner_visage() : 1000 pixels = 22 cm, centre à 93 cm du sol.
Usage : python game/outils/finir_texture_becky.py becky_couleur.png zones.json visage-reference.png sortie.png"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

cuite, zones, reference, sortie = sys.argv[1:5]
img = Image.open(cuite).convert("RGB")
orig = np.asarray(img, float)
doux = np.asarray(img.filter(ImageFilter.MedianFilter(5)), float)
W = orig.shape[0]
zj = json.load(open(zones))


def zone(nom):
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    for t in zj[nom]:
        d.polygon([(u * W, (1 - v) * W) for u, v in t], fill=255)
    return np.asarray(m.filter(ImageFilter.MaxFilter(3))) > 0


def flou(a, r):
    return np.asarray(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), float)


Z = {n: zone(n) for n in zj if n not in ("visage", "pan")}
r, g, b = doux[..., 0], doux[..., 1], doux[..., 2]
v = doux.max(2)
c = v - doux.min(2)
s = c / np.maximum(v, 1)
h = np.where(v == r, ((g - b) / np.maximum(c, 1)) % 6, np.where(v == g, (b - r) / np.maximum(c, 1) + 2, (r - g) / np.maximum(c, 1) + 4)) * 60
vif = v > 38
bleu = vif & (h > 190) & (h < 250) & (s > 0.25)
roux = vif & (h < 30) & (s > 0.62) & ~Z["bras"]
rose = vif & ((h > 335) | (h < 6)) & (s > 0.28) & (s <= 0.62) & ~Z["bras"]
peau = vif & ~bleu & Z["bras"] & (h < 30) & (s > 0.13)
cou = vif & ~bleu & ~roux & ~rose & Z["cou"] & (s < 0.45)
chaussure = Z["pieds"] & ~bleu & (v < 95) & (s < 0.2)
bas = Z["jambes"] & ~bleu & ~chaussure   # même les noirs de cuisson, entre les jambes
paille = vif & Z["tete"] & ~(roux | bleu | rose | cou)
tablier = vif & ~Z["tete"] & ~(bleu | roux | rose | peau | bas | chaussure)
pan = np.zeros((W, W), bool)       # découpé point par point : bords nets
for t, pos in zj["pan"]:
    a, b_, c_ = [np.array((u * W - 0.5, (1 - w) * W - 0.5)) for u, w in t]
    x0, y0 = np.floor(np.min([a, b_, c_], 0) - 4).astype(int).clip(0, W - 1)
    x1, y1 = np.ceil(np.max([a, b_, c_], 0) + 5).astype(int).clip(0, W)
    det = (b_[0] - a[0]) * (c_[1] - a[1]) - (c_[0] - a[0]) * (b_[1] - a[1])
    if abs(det) < 1e-6:
        continue
    gy, gx = np.mgrid[y0:y1, x0:x1]
    l1 = ((gx - a[0]) * (c_[1] - a[1]) - (c_[0] - a[0]) * (gy - a[1])) / det
    l2 = ((b_[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b_[1] - a[1])) / det
    l0 = 1 - l1 - l2
    X_, Z_ = [sum(l * p[i] for l, p in zip((l0, l1, l2), pos)) for i in (0, 1)]
    m = 3.0 * max(np.linalg.norm(b_ - a), np.linalg.norm(c_ - b_), np.linalg.norm(a - c_)) / abs(det)   # déborde de 3 points : pas de couture bleue
    pan[y0:y1, x0:x1] |= (np.minimum(np.minimum(l0, l1), l2) > -m) & (Z_ > 0.307) & (Z_ < 0.612) & (X_ > 0.045 + (0.59 - Z_) * 0.125) & (X_ < 0.2)
pan &= ~tablier & ~peau & (bleu | ~Z["bras"])
noeud = bleu & Z["noeuds"] & (v < 165) & (s > 0.62)

MATIERES = [  # masque, couleur, clarté normale, part de clarté gardée
    (tablier, (252, 245, 226), 236, 0.80),
    (bas, (250, 247, 241), 225, 0.22),
    (paille, (252, 230, 178), 246, 0.34),
    (rose, (226, 112, 134), 205, 0.40),
    (peau, (254, 212, 190), 244, 0.22),
    (cou, (254, 212, 190), 225, 0.30),
    (bleu, (102, 162, 222), 205, 0.42),
    (pan, (252, 245, 226), 196, 0.6),
    (noeud, (40, 82, 168), 150, 0.35),
    (roux, (238, 112, 44), 222, 0.55),
    (chaussure, (58, 55, 60), 60, 0.4),
]
out, plein = orig.copy(), np.zeros((W, W), bool)
for masque, couleur, normale, part in MATIERES:
    k = np.clip(v / normale, 0.42, 1.06) ** part
    out[masque] = (np.array(couleur) * k[..., None])[masque]
    plein |= masque
    print("MASQUE", couleur, int(masque.sum()))


PEAU = (254, 214, 193)


def dessiner_visage(k=3):
    """Le visage de la fiche, vu de face (dessiné trois fois trop grand puis réduit : traits lisses)."""
    im = Image.new("RGB", (1000 * k, 1000 * k), PEAU)
    joues = Image.new("L", im.size, 0)
    dj = ImageDraw.Draw(joues)
    for x in (268, 732):
        dj.ellipse([(x - 62) * k, 572 * k, (x + 62) * k, 668 * k], fill=200)
    im.paste((248, 152, 146), (0, 0), joues.filter(ImageFilter.GaussianBlur(20 * k)))
    d = ImageDraw.Draw(im)
    encre, roux_ = (92, 44, 30), (196, 92, 44)

    def trait(pts, larg, coul=encre):
        """Courbe douce passant par les points, épaisse au milieu, fine aux bouts."""
        p = np.array(pts, float)
        t0 = np.linspace(0, 1, len(p))
        co = [np.polyfit(t0, p[:, i], min(3, len(p) - 1)) for i in (0, 1)]
        for t_ in np.linspace(0, 1, 260):
            x, y = np.polyval(co[0], t_) * k, np.polyval(co[1], t_) * k
            e = larg * (0.45 + 0.55 * np.sin(np.pi * t_)) * k / 2
            d.ellipse([x - e, y - e, x + e, y + e], fill=coul)

    for sg in (-1, 1):
        X = lambda dx: 500 + sg * dx                       # dx : distance au milieu du visage
        boite = lambda cx, cy, rx, ry: [(min(X(cx - rx), X(cx + rx))) * k, (cy - ry) * k, (max(X(cx - rx), X(cx + rx))) * k, (cy + ry) * k]
        d.ellipse(boite(176, 473, 72, 66), fill=(255, 253, 250))
        d.ellipse(boite(178, 474, 47, 62), fill=(24, 38, 70))
        d.ellipse(boite(178, 474, 39, 54), fill=(52, 98, 160))
        d.chord(boite(178, 474, 39, 54), 30, 150, fill=(92, 146, 200))
        d.ellipse(boite(178, 472, 22, 31), fill=(20, 26, 46))
        d.ellipse([(X(178) - 28) * k, 440 * k, (X(178) - 4) * k, 470 * k], fill=(255, 255, 255))
        # paupière : peau au-dessus, cils épais, petite pointe vers l'extérieur, pli fin
        trait([(X(98), 456), (X(130), 412), (X(180), 396), (X(232), 416), (X(268), 478)], 27, (56, 26, 20))
        trait([(X(244), 432), (X(262), 432), (X(282), 416)], 13, (70, 34, 26))
        trait([(X(140), 380), (X(182), 368), (X(226), 382)], 6, (190, 120, 96))
        trait([(X(150), 543), (X(180), 548), (X(212), 541)], 6, (150, 92, 74))
        trait([(X(112), 338), (X(160), 322), (X(215), 328), (X(276), 364)], 17, (170, 74, 34))
        for dx, y in ((62, 560), (92, 548), (108, 590), (136, 566)):
            d.ellipse(boite(dx, y, 5, 5), fill=(222, 140, 112))
        trait([(X(14), 636), (X(24), 626), (X(34), 632)], 9, (150, 78, 58))
    trait([(392, 700), (440, 727), (500, 738), (560, 727), (608, 700)], 11)
    trait([(474, 774), (500, 779), (526, 774)], 9, (226, 150, 130))
    return np.asarray(im.resize((1000, 1000), Image.LANCZOS), float)


face = dessiner_visage()
Image.fromarray(face.astype(np.uint8)).save(sortie.replace(".png", "_visage.png"))
ref = np.asarray(Image.open(reference).convert("RGB").filter(ImageFilter.MedianFilter(5)), float)
ref_cheveux = (ref[..., 0] > ref[..., 1] * 1.75) & (ref[..., 0] > 90) & (ref[..., 2] < ref[..., 0] * 0.42)
yy, xx = np.mgrid[0:1000, 0:1000]
oeil = np.zeros((1000, 1000), bool)
for x in (322, 678):
    oeil |= ((xx - x) / 108.0) ** 2 + ((yy - 470) / 104.0) ** 2 < 1
sombre = v < 105
pose = 0
for t, pos in zj["visage"]:
    a, b_, c_ = [np.array((u * W - 0.5, (1 - w) * W - 0.5)) for u, w in t]
    x0, y0 = np.floor(np.min([a, b_, c_], 0) - 2).astype(int).clip(0, W - 1)
    x1, y1 = np.ceil(np.max([a, b_, c_], 0) + 3).astype(int).clip(0, W)
    det = (b_[0] - a[0]) * (c_[1] - a[1]) - (c_[0] - a[0]) * (b_[1] - a[1])
    if abs(det) < 1e-6:
        continue
    gy, gx = np.mgrid[y0:y1, x0:x1]
    l1 = ((gx - a[0]) * (c_[1] - a[1]) - (c_[0] - a[0]) * (gy - a[1])) / det
    l2 = ((b_[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b_[1] - a[1])) / det
    l0 = 1 - l1 - l2
    marge = 1.5 * max(np.linalg.norm(b_ - a), np.linalg.norm(c_ - b_), np.linalg.norm(a - c_)) / abs(det)   # 1,5 point de marge
    dans = (l0 > -marge) & (l1 > -marge) & (l2 > -marge)
    px_ = sum(l * p[0] for l, p in zip((l0, l1, l2), pos)) / 0.22 * 1000 + 500
    py_ = 500 - (sum(l * p[1] for l, p in zip((l0, l1, l2), pos)) - 0.93) / 0.22 * 1000
    X_, Y_ = np.clip(px_, 0, 998.9), np.clip(py_, 0, 998.9)
    ix, iy = X_.astype(int), Y_.astype(int)
    fx, fy = (X_ - ix)[..., None], (Y_ - iy)[..., None]
    coul = (face[iy, ix] * (1 - fx) + face[iy, ix + 1] * fx) * (1 - fy) + (face[iy + 1, ix] * (1 - fx) + face[iy + 1, ix + 1] * fx) * fy
    S = np.s_[y0:y1, x0:x1]
    chev = roux[S] | ((h[S] < 26) & (s[S] > np.where(v[S] < 140, 0.5, 0.56))) | (sombre[S] & ref_cheveux[iy, ix])
    chapeau = py_ < 48 + 125 * ((px_ - 500) / 400) ** 2        # bord du chapeau, vu de face
    ok = dans & ~chapeau & ~rose[S] & (oeil[iy, ix] | ~(chev | bleu[S] | (paille[S] & (h[S] > 34) & (s[S] > 0.24))))
    out[S][ok] = coul[ok]
    plein[S] |= ok
    n_ = dans & ~ok & ~chapeau & ~rose[S] & chev & ~roux[S]
    out[S][n_] = (226, 104, 42)
    plein[S] |= n_
    pose += int(ok.sum())
print("VISAGE", pose, "points peints")
for _ in range(64):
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
out = np.clip(out, 0, 255)
Image.fromarray(out.astype(np.uint8)).save(sortie)
print("OK", sortie)
