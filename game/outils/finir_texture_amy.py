"""Finit la texture d'Amy (Hyper3D), comme celle de Becky : visage dessiné de face puis projeté, tout le reste en aplats de dessin animé.
Le dessin du visage est dans dessiner_visage() : 1000 pixels = 22 cm, centre à 93 cm du sol (même cadre que vue_tete.py).
Usage : python game/outils/finir_texture_amy.py amy_couleur.png zones.json sortie.png"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

cuite, zones, sortie = sys.argv[1:4]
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


Z = {n: zone(n) for n in zj if n not in ("visage", "jupe", "meches")}
r, g, b = doux[..., 0], doux[..., 1], doux[..., 2]
v = doux.max(2)
c = v - doux.min(2)
s = c / np.maximum(v, 1)
h = np.where(v == r, ((g - b) / np.maximum(c, 1)) % 6, np.where(v == g, (b - r) / np.maximum(c, 1) + 2, (r - g) / np.maximum(c, 1) + 4)) * 60
vif = v > 26
T = Z["tete"]
bleu = vif & (h > 150) & (h < 230) & (s > 0.22) & Z["haut"] & (v > 45)
noir = vif & Z["haut"] & ~bleu & (((s < 0.30) & (v < 215) & (v < 150)) | (T & (v < 105)) | (T & (s > 0.62) & (v < 170)))
noir |= T & ~bleu & (s < 0.22) & (v < 235)                      # reflets gris des cheveux
jaune = vif & Z["haut"] & ~noir & (h > 38) & (h < 62) & (s > 0.35)
bleu |= Z["ruban"]
bas_ruban = bleu & Z["nuque"]             # bout du bandeau sous l'oreille : caché dans les cheveux
bleu &= ~bas_ruban
noir = (noir | Z["queue"] | bas_ruban | Z["derriere"]) & ~bleu & ~Z["oreille"]
jaune &= ~noir
peau = vif & ~bleu & ~noir & ~jaune & ((T & (s <= 0.62)) | (T & Z["oreille"]) | (Z["bras"] & (s < 0.58) & (h < 45)) | (Z["cou"] & (s < 0.5)))
jaune |= Z["col"] & ~bleu & ~noir & ~peau
noir |= T & ~(bleu | peau | jaune)
pied = Z["pieds"] & (s > 0.30) & (v < 175)
bas = Z["jambes"] & ~pied & ~((s > 0.70) & (v > 120))            # même les bruns de cuisson, sous la jupe
robe = vif & ~(bleu | noir | jaune | peau | pied | bas) & ~T
# Tête : chaque point suit l'avis de ses voisins, les bords deviennent nets et les petits éclats disparaissent.
tete_ = T & (bleu | noir | jaune | peau)
avis = np.stack([np.asarray(Image.fromarray(((m & tete_) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3.2)), float) for m in (bleu, noir, jaune, peau)]).argmax(0)
bleu, noir, jaune, peau = [np.where(tete_, avis == i, m) for i, m in enumerate((bleu, noir, jaune, peau))]
MATIERES = [  # masque, couleur, clarté normale, part de clarté gardée
    (robe, (176, 92, 46), 165, 0.42),
    (jaune, (246, 214, 112), 246, 0.45),
    (peau, (254, 214, 193), 244, 0.05),
    (bas, (250, 247, 241), 240, 0.0),
    (pied, (112, 74, 52), 118, 0.6),
    (bleu, (72, 126, 140), 140, 0.55),
    (noir, (42, 41, 45), 40, 0.10),
]
out = np.zeros_like(orig)
plein = np.zeros((W, W), bool)
for m, coul, ref, part in MATIERES:
    k = np.clip(1 + part * (v / ref - 1), 0.70, 1.10)
    out[m] = (np.array(coul) * k[..., None])[m]
    plein |= m
    print("MASQUE", coul, int(m.sum()))
# trait plus sombre au bord des mèches : les creux des cheveux d'origine
creux = noir & (v < 30)
out[creux] = (24, 23, 30)

PEAU = (254, 214, 193)


def dessiner_visage(k=3):
    im = Image.new("RGB", (1000 * k, 1000 * k), PEAU)
    joues = Image.new("L", im.size, 0)
    dj = ImageDraw.Draw(joues)
    for x in (252, 748):
        dj.ellipse([(x - 62) * k, 690 * k, (x + 62) * k, 782 * k], fill=95)
    im.paste((248, 152, 140), (0, 0), joues.filter(ImageFilter.GaussianBlur(20 * k)))
    d = ImageDraw.Draw(im)
    cils = (40, 26, 26)

    def trait(pts, larg, coul=cils):
        p = np.array(pts, float)
        t0 = np.linspace(0, 1, len(p))
        co = [np.polyfit(t0, p[:, i], min(3, len(p) - 1)) for i in (0, 1)]
        for t_ in np.linspace(0, 1, 260):
            x, y = np.polyval(co[0], t_) * k, np.polyval(co[1], t_) * k
            e = larg * (0.45 + 0.55 * np.sin(np.pi * t_)) * k / 2
            d.ellipse([x - e, y - e, x + e, y + e], fill=coul)

    for sg in (-1, 1):
        X = lambda dx: 498 + sg * dx
        bo = lambda cx, cy, rx, ry: [min(X(cx - rx), X(cx + rx)) * k, (cy - ry) * k, max(X(cx - rx), X(cx + rx)) * k, (cy + ry) * k]
        d.ellipse(bo(203, 588, 80, 74), fill=(255, 253, 250))
        d.ellipse(bo(198, 590, 47, 66), fill=(44, 24, 20))
        d.ellipse(bo(198, 590, 40, 59), fill=(104, 58, 36))
        d.chord(bo(198, 590, 40, 59), 25, 155, fill=(158, 98, 60))
        d.ellipse(bo(198, 586, 25, 38), fill=(26, 16, 18))
        d.ellipse([(X(198) - 30) * k, 548 * k, (X(198) - 4) * k, 582 * k], fill=(255, 255, 255))
        trait([(X(118), 566), (X(150), 526), (X(202), 508), (X(254), 526), (X(290), 584)], 24)
        trait([(X(268), 540), (X(286), 540), (X(303), 528)], 11)
        trait([(X(168), 660), (X(200), 666), (X(236), 658)], 6, (150, 92, 74))
        trait([(X(112), 452), (X(160), 424), (X(225), 422), (X(300), 462)], 17, (46, 34, 38))      # sourcils hauts et fins
        for dx, y in ((160, 712), (191, 698), (206, 724), (236, 706), (222, 742), (172, 738)):
            d.ellipse(bo(dx, y, 5.5, 5.5), fill=(196, 112, 84))
        trait([(X(10), 746), (X(23), 732), (X(38), 742)], 13, (150, 78, 58))
        trait([(X(418), 640), (X(462), 668), (X(456), 730), (X(424), 762)], 9, (206, 142, 118))
    trait([(405, 818), (450, 843), (500, 852), (550, 843), (598, 818)], 11, (110, 46, 38))
    trait([(474, 884), (500, 889), (526, 884)], 9, (228, 154, 134))
    return np.asarray(im.resize((1000, 1000), Image.LANCZOS), float)


face = dessiner_visage()
Image.fromarray(face.astype(np.uint8)).save(sortie.replace(".png", "_visage.png"))
yy, xx = np.mgrid[0:1000, 0:1000]
traits = np.zeros((1000, 1000), bool)       # yeux, sourcils, bouche : peints même si la cuisson y est sombre
for x in (295, 701):
    traits |= ((xx - x) / 112.0) ** 2 + ((yy - 590) / 104.0) ** 2 < 1
    traits |= ((xx - x) / 112.0) ** 2 + ((yy - 440) / 34.0) ** 2 < 1
traits |= (abs(xx - 500) < 130) & (yy > 690)
traits &= yy > 395
pose = 0


def points(liste, deborde):
    """Donne, pour chaque triangle, la fenêtre de texture, les points à peindre et leur position dans l'espace."""
    for t, pos in liste:
        a, b_, c_ = [np.array((u * W - 0.5, (1 - w) * W - 0.5)) for u, w in t]
        x0, y0 = np.floor(np.min([a, b_, c_], 0) - 3).astype(int).clip(0, W - 1)
        x1, y1 = np.ceil(np.max([a, b_, c_], 0) + 4).astype(int).clip(0, W)
        det = (b_[0] - a[0]) * (c_[1] - a[1]) - (c_[0] - a[0]) * (b_[1] - a[1])
        if abs(det) < 1e-6:
            continue
        gy, gx = np.mgrid[y0:y1, x0:x1]
        l1 = ((gx - a[0]) * (c_[1] - a[1]) - (c_[0] - a[0]) * (gy - a[1])) / det
        l2 = ((b_[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b_[1] - a[1])) / det
        l0 = 1 - l1 - l2
        m = deborde * max(np.linalg.norm(b_ - a), np.linalg.norm(c_ - b_), np.linalg.norm(a - c_)) / abs(det)
        yield np.s_[y0:y1, x0:x1], np.minimum(np.minimum(l0, l1), l2) > -m, [sum(l * p[i] for l, p in zip((l0, l1, l2), pos)) for i in range(3)]


# Plis de la jupe : ombres en pointe qui montent de l'ourlet, fronces courtes sous la ceinture, bordées d'un trait d'encre.
PLIS = [(-150, 0.44, 17), (-92, 0.40, 12), (-58, 0.47, 17), (-14, 0.38, 10), (30, 0.48, 19), (84, 0.41, 12), (128, 0.46, 17), (178, 0.40, 12)]
FRONCES = [(-160, 0.50), (-122, 0.53), (-80, 0.50), (-40, 0.52), (-12, 0.49), (16, 0.53), (48, 0.50), (95, 0.53), (140, 0.50)]
OMBRE, ENCRE = np.array((134, 66, 34.0)), np.array((92, 42, 24.0))
for S, dans, (X_, Y_, H_) in points(zj["jupe"], 2.0):
    ang = np.degrees(np.arctan2(X_, -Y_))
    ombre = np.zeros(ang.shape, bool); encre = ombre.copy()
    for centre, haut, larg in PLIS:
        d = (ang - centre + 180) % 360 - 180
        k = np.clip((haut - H_) / (haut - 0.225), 0, 1)
        ombre |= (d > 0) & (d < larg * k ** 0.8)
        encre |= (abs(d) < 0.25 + 0.75 * k) & (H_ < haut + 0.012)
    for centre, bas_ in FRONCES:
        d = (ang - centre + 180) % 360 - 180
        k = np.clip((H_ - bas_) / (0.587 - bas_), 0, 1) * (H_ < 0.59)
        ombre |= abs(d - 1) < 4.0 * k
        encre |= abs(d) < 1.1 * k
    ok = dans & robe[S]
    out[S][ok & ombre] = OMBRE
    out[S][ok & encre] = ENCRE
# Reflets des cheveux : arc de mèches claires derrière la tête, longues mèches sur la queue.
for S, dans, (X_, Y_, H_) in points(zj["meches"], 1.5):
    q = (H_ < 0.86) & (abs(X_) < 0.075)
    f = np.zeros(X_.shape, bool)
    for cx, haut, bas_, l in ((-0.020, 0.845, 0.70, 0.0035), (0.004, 0.83, 0.66, 0.0028), (0.024, 0.80, 0.68, 0.003)):
        k = np.clip((haut - H_) / (haut - bas_), 0, 1)
        f |= abs(X_ - cx * (0.75 + 0.7 * k)) < l * np.sin(np.pi * k)
    dents = (0.004 + 0.009 * (1 - abs(np.sin(X_ * 230)) ** 0.8)) * np.clip(1 - (X_ / 0.07) ** 2, 0, 1)
    f = np.where(q, f, (abs(H_ - (1.005 - 5.5 * X_ ** 2)) < dents) & (abs(X_) < 0.07))
    out[S][dans & f & noir[S]] = (76, 78, 84)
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
    marge = 1.5 * max(np.linalg.norm(b_ - a), np.linalg.norm(c_ - b_), np.linalg.norm(a - c_)) / abs(det)
    dans = np.minimum(np.minimum(l0, l1), l2) > -marge
    px_ = sum(l * p[0] for l, p in zip((l0, l1, l2), pos)) / 0.22 * 1000 + 500
    py_ = 500 - (sum(l * p[1] for l, p in zip((l0, l1, l2), pos)) - 0.93) / 0.22 * 1000
    X_, Y_ = np.clip(px_, 0, 998.9), np.clip(py_, 0, 998.9)
    ix, iy = X_.astype(int), Y_.astype(int)
    fx, fy = (X_ - ix)[..., None], (Y_ - iy)[..., None]
    coul = (face[iy, ix] * (1 - fx) + face[iy, ix + 1] * fx) * (1 - fy) + (face[iy + 1, ix] * (1 - fx) + face[iy + 1, ix + 1] * fx) * fy
    S = np.s_[y0:y1, x0:x1]
    ok = dans & ~bleu[S] & ~jaune[S] & (traits[iy, ix] | (peau[S] & (py_ > 300)))
    out[S][ok] = coul[ok]
    # reflets de la frange : une bande de mèches qui suit la rondeur de la tête
    u = (px_ - 500) / 420
    milieu = 95 + 95 * u ** 2
    lame = abs(np.sin(px_ * 0.047)) ** 0.8
    f = dans & noir[S] & (py_ > milieu - 14 * np.sqrt(np.clip(1 - (u / 0.8) ** 2, 0, 1))) & (py_ < milieu + (6 + (20 + 12 * np.sin(px_ * 0.0173 + 1)) * (1 - lame)) * np.clip(1 - (u / 0.8) ** 2, 0, 1)) & (abs(u) < 0.80)
    out[S][f] = (76, 78, 84)
    plein[S] |= ok
    pose += int(ok.sum())
print("VISAGE", pose, "points peints")
# Tout ce qui reste (noir de cuisson, vide autour des îlots) prend la couleur voisine.
for _ in range(64):
    if plein.all():
        break
    n = np.zeros((W, W)); som = np.zeros_like(out)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        q = np.roll(plein, (dy, dx), (0, 1)); n += q; som += np.roll(out, (dy, dx), (0, 1)) * q[..., None]
    k = ~plein & (n > 0)
    out[k] = som[k] / n[k][:, None]
    plein |= k
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(sortie)
print("OK", sortie)
