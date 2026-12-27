"""Finit la texture de Joe Harper (Hyper3D) : visage dessiné de face puis projeté, tout le reste en aplats de dessin animé.
Chaque point de la texture connaît sa place sur le corps (uv_positions.py) : les taches noires de cuisson se corrigent par l'endroit.
Dessin du visage : 1000 pixels = 22 cm, centre à 93 cm du sol (même cadre que vue_tete.py).
Usage : python game/outils/finir_texture_joe.py joe_couleur.png positions.npz sortie.png"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from carte_positions import carte_positions

cuite, positions, sortie = sys.argv[1:4]
img = Image.open(cuite).convert("RGB")
doux = np.array(img.filter(ImageFilter.MedianFilter(5)), float)
W = doux.shape[0]


z = np.load(positions)
P, N, dans, qui = carte_positions(z["uv"], z["pos"], z["nor"], W)
# Points sans cuisson (triangles déplacés par reparer_uv.py) : couleur du triangle cuit le plus proche sur le corps.
ct, cp = z["uv"].mean(1), z["pos"].mean(1).astype(np.float32)
cc = doux[((1 - ct[:, 1]) * W - 0.5).round().astype(int).clip(0, W - 1), (ct[:, 0] * W - 0.5).round().astype(int).clip(0, W - 1)]
cuits = cc.max(1) > 9
for i in np.flatnonzero(~cuits):
    doux[qui == i] = cc[cuits][((cp[cuits] - cp[i]) ** 2).sum(1).argmin()]
print("SANS CUISSON", int((~cuits).sum()), "triangles")
X, Y, H = P[..., 0], P[..., 1], P[..., 2]
aX = abs(X)
u, w = X / 0.22 * 1000 + 500, 500 - (H - 0.93) / 0.22 * 1000          # cadre du visage
r, g, b = doux[..., 0], doux[..., 1], doux[..., 2]
v = doux.max(2)
c = v - doux.min(2)
s = c / np.maximum(v, 1)


def flou(a, k):
    """Moyenne des voisins, sans mélanger avec le vide autour des morceaux."""
    def f(m):
        q = np.pad(m, k + 1, mode="edge").cumsum(0).cumsum(1)
        e = 2 * k + 1
        return (q[e:, e:] - q[:-e, e:] - q[e:, :-e] + q[:-e, :-e])[:W, :W] / e ** 2
    return f(a * dans) / np.maximum(f(dans * 1.0), 1e-3)


def vote(masques, k=3):
    a = np.stack([flou(m * 1.0, k) for m in masques]).argmax(0)
    return [a == i for i in range(len(masques))]


# ---- la tête : casquette, visière, cheveux, peau
tete = dans & (H > 0.838) & (aX < 0.15)
bleu = (b > r * 1.25) & (s > 0.28) & (H > 0.955)
visiere = ~bleu & (H > 0.962) & (s < 0.32)
peau_t = ~bleu & ~visiere & (v > 112)
face_ = ((((u - 505) / 268) ** 2 + ((w - 560) / 285) ** 2 < 1) | ((abs(u - 505) < 272) & (w > 342) & (w < 480))) & (w > 330) & (Y < 0) & (N[..., 1] < 0.2)
oreille = ((((u - np.where(X < 0, 150, 872)) / 64) ** 2 + ((w - 582) / 112) ** 2) < 1) & (Y < 0.004)
peau_t |= face_ | oreille
bleu &= ~peau_t; visiere &= ~peau_t
bleu, visiere, peau_t, cheveux = [m & tete for m in vote([bleu, visiere, peau_t, ~(bleu | visiere | peau_t)])]
menton = tete & (N[..., 2] < 0.1) & (H < 0.872) & (Y < 0.025) & (aX < 0.085)
force = tete & (face_ | oreille | menton)
col = tete & ~face_ & ~oreille & (H < 0.870) & (((s < 0.26) & (v > 105)) | ((v < 112) & (H < 0.856) & (Y < 0.03) & (aX > 0.031) & (N[..., 2] > -0.2)))      # haut du col
force &= ~col
peau_t = (peau_t | force) & ~col
bleu &= ~force; visiere &= ~force; cheveux &= ~(force | col)

# ---- le corps
EPAULE, COUDE, MAIN = np.array((0.105, 0.745)), np.array((0.170, 0.618)), np.array((0.215, 0.475))
corps = dans & ~tete
axe = MAIN - COUDE
t_ = ((aX - COUDE[0]) * axe[0] + (H - COUDE[1]) * axe[1]) / (axe @ axe)
loin = np.hypot(aX - COUDE[0] - axe[0] * t_, H - COUDE[1] - axe[1] * t_)
bras = corps & (H < 0.80) & (aX > 0.128) & (H > 0.36)
chair = (s > 0.30) & (r > g * 1.15) & (v > 95)
avant_bras = bras & (t_ > 0.12) & (chair | (t_ > 0.36))
jambe = corps & (H < 0.142)
jambe |= corps & (H < 0.156) & chair & (g > r * 0.55)
rouge = (r > g * 1.9) & (s > 0.5)
pantalon = corps & ~bras & ~jambe & ((H < 0.545) | ((H < 0.60) & rouge))
torse = corps & ~bras & ~jambe & ~pantalon
cou = torse & chair & (H > 0.745) & (aX < 0.06) & (Y < 0.03)
gilet = torse & ~cou & (v < 105) & ~((H > np.where(Y < 0, 0.785, 0.820)) & (aX < 0.062))
BORD_H, BORD_X = (0.56, 0.582, 0.706, 0.76), (0.051, 0.050, 0.031, 0.056)      # bord du gilet, abîmé par la cuisson à sa gauche
pres = torse & (X > 0) & (Y < 0) & (N[..., 1] < 0.3) & (H > 0.56) & (H < 0.76) & (abs(X - np.interp(H, BORD_H, BORD_X)) < 0.013)
gilet = np.where(pres, X > np.interp(H, BORD_H, BORD_X), gilet)
chemise = torse & ~cou & ~gilet
gilet, chemise, cou = [m & torse for m in vote([gilet, chemise, cou], 4)]
bas_gilet = pantalon & (H > 0.532) & (v < 80) & (s < 0.35)
gilet |= bas_gilet; pantalon &= ~bas_gilet
manche = bras & ~avant_bras
manche, avant_bras = [m & bras for m in vote([manche, avant_bras], 3)]
chemise |= manche | col
peau = peau_t | cou | avant_bras | jambe

# ---- aplats : une couleur, une couleur d'ombre là où la cuisson dessinait un pli
creux = np.ones((W, W))
for m in (peau, bleu, visiere, cheveux, chemise, gilet, pantalon):      # chaque matière comparée à elle-même
    creux[m] = (flou(v * m, 2) / np.maximum(flou(v * m, 14), 1) * flou(m * 1.0, 14) / np.maximum(flou(m * 1.0, 2), 1e-3))[m]
PEAU, PEAU_OMBRE = (250, 198, 164), (222, 156, 124)
out = np.zeros_like(doux)


def aplat(m, coul, ombre=None, seuil=0.0, encre=None, fond=0.0):
    out[m] = coul
    if ombre is not None:
        out[m & (creux < seuil)] = ombre
    if encre is not None:
        out[m & (creux < fond)] = encre
    print("MASQUE", coul, int(m.sum()))


aplat(peau, PEAU)
mains = (avant_bras & (H < 0.45)) | (jambe & (H < 0.05))
out[mains & (creux < 0.86) & (v > 60)] = PEAU_OMBRE
aplat(bleu, (27, 35, 84), (18, 23, 58), 0.88)
aplat(visiere, (32, 32, 37))
bord = visiere & (Y < -0.05) & (N[..., 2] > 0.05)
out[bord & (abs(w - (176 + 0.00026 * (u - 505) ** 2)) < 6 * np.clip(1 - ((u - 400) / 210) ** 2, 0, 1))] = (104, 108, 118)
aplat(cheveux, (76, 47, 38), (50, 30, 28), 0.88)
# Boucles rondes : un croissant clair en haut de chacune, un creux sombre dessous.
ang, base = np.degrees(np.arctan2(X, -(Y - 0.02))), np.zeros((W, W), bool)
clair, sombre = base.copy(), base.copy()
hasard = np.random.default_rng(7)
for rang, h0 in enumerate((0.862, 0.888, 0.915, 0.942, 0.966)):
    for a0 in np.arange(-180, 180, 24.0) + 12 * (rang % 2):
        da = ((ang - a0 - hasard.uniform(-3, 3) + 180) % 360 - 180) * 0.0017 * hasard.uniform(0.9, 1.1)
        dh = H - h0 - hasard.uniform(-0.003, 0.003)
        d1, d2 = np.hypot(da, dh), np.hypot(da, dh + 0.0045)
        clair |= (d1 < 0.0128) & (d2 > 0.0135) & (dh > 0.002)
        sombre |= (d1 < 0.0165) & (np.hypot(da, dh - 0.0035) > 0.0165) & (dh < -0.002)
out[cheveux & sombre] = (50, 30, 28)
out[cheveux & clair] = (118, 76, 56)
aplat(chemise, (246, 240, 226), (208, 198, 184), 0.935)
out[chemise & bras & (v < 90)] = (246, 240, 226)
aplat(gilet, (48, 48, 53), (30, 30, 35), 0.80)
aplat(pantalon, (146, 42, 47))
plein = peau | bleu | visiere | cheveux | chemise | gilet | pantalon


# ---- plis du pantalon, dessinés comme sur la fiche : entrejambe et genoux
def pli(x0, h0, x1, h1, larg, devant):
    """Ombre en pointe : large au départ, fine à l'arrivée."""
    d = np.array((x1 - x0, h1 - h0)); n2 = d @ d
    k = ((X - x0) * d[0] + (H - h0) * d[1]) / n2
    e = ((X - x0) * -d[1] + (H - h0) * d[0]) / n2 ** 0.5
    return pantalon & (k > 0) & (k < 1) & (e > -0.0008) & (e < larg * np.clip(1 - k, 0, 1) ** 0.8 * np.clip(k / 0.15, 0, 1) + 0.0006) & ((N[..., 1] < 0.15) if devant else (N[..., 1] > -0.15))


ombre = np.zeros((W, W), bool)
for sg in (-1, 1):
    for x0, h0, x1, h1, l in ((0.006, 0.452, 0.046, 0.472, 0.007), (0.010, 0.438, 0.040, 0.420, 0.007), (0.018, 0.405, 0.027, 0.23, 0.010),
                              (0.030, 0.262, 0.066, 0.274, 0.007), (0.100, 0.300, 0.066, 0.262, 0.008), (0.040, 0.238, 0.072, 0.228, 0.006),
                              (0.104, 0.250, 0.092, 0.160, 0.010)):
        ombre |= pli(sg * x0, h0, sg * x1, h1, l, True)
    for x0, h0, x1, h1, l in ((0.004, 0.455, 0.055, 0.474, 0.008), (0.012, 0.430, 0.048, 0.405, 0.008), (0.026, 0.288, 0.078, 0.276, 0.008),
                              (0.100, 0.300, 0.055, 0.262, 0.007), (0.034, 0.250, 0.076, 0.238, 0.006)):
        ombre |= pli(sg * x0, h0, sg * x1, h1, l, False)
out[ombre] = (104, 27, 36)
out[pantalon & (N[..., 1] < -0.3) & (aX < 0.0012) & (H > 0.47)] = (92, 24, 32)          # couture de la braguette


# ---- le visage : la moue de Joe
def dessiner_visage(k=3):
    im = Image.new("RGB", (1000 * k, 1000 * k), PEAU)
    joues = Image.new("L", im.size, 0)
    dj = ImageDraw.Draw(joues)
    for x in (300, 712):
        dj.ellipse([(x - 60) * k, 560 * k, (x + 60) * k, 636 * k], fill=34)
    im.paste((242, 146, 124), (0, 0), joues.filter(ImageFilter.GaussianBlur(20 * k)))
    d = ImageDraw.Draw(im)
    cils = (40, 26, 26)

    def trait(pts, larg, coul=cils):
        p = np.array(pts, float)
        t0 = np.linspace(0, 1, len(p))
        co = [np.polyfit(t0, p[:, i], min(3, len(p) - 1)) for i in (0, 1)]
        for q in np.linspace(0, 1, 260):
            x, y = np.polyval(co[0], q) * k, np.polyval(co[1], q) * k
            e = larg * (0.45 + 0.55 * np.sin(np.pi * q)) * k / 2
            d.ellipse([x - e, y - e, x + e, y + e], fill=coul)

    for sg in (-1, 1):
        A = lambda dx: 506 + sg * dx
        bo = lambda cx, cy, rx, ry: [min(A(cx - rx), A(cx + rx)) * k, (cy - ry) * k, max(A(cx - rx), A(cx + rx)) * k, (cy + ry) * k]
        d.chord(bo(168, 474, 72, 62), *((-32, 212)), fill=(255, 253, 249))
        d.ellipse(bo(162, 474, 40, 52), fill=(38, 22, 20))
        d.ellipse(bo(162, 474, 33, 45), fill=(82, 46, 32))
        d.chord(bo(162, 474, 33, 45), 25, 155, fill=(128, 78, 50))
        d.ellipse(bo(162, 472, 20, 29), fill=(22, 14, 16))
        d.rectangle([min(A(92), A(245)) * k, 405 * k, max(A(92), A(245)) * k, 438 * k], fill=PEAU)      # paupière basse : il boude
        d.ellipse([(A(162) - 26) * k, 446 * k, (A(162) - 4) * k, 472 * k], fill=(255, 255, 255))
        trait([(A(94), 452), (A(130), 436), (A(175), 430), (A(218), 440), (A(246), 474)], 21)
        trait([(A(136), 536), (A(166), 541), (A(198), 535)], 6, (170, 104, 80))
        trait([(A(82), 384), (A(130), 374), (A(200), 368), (A(276), 386)], 22, (44, 28, 28))            # sourcils froncés
        for dx, y in (((132, 588), (166, 574), (203, 592), (182, 616)) if sg < 0 else ((141, 578), (176, 596), (214, 577), (158, 613), (206, 611))):
            d.ellipse(bo(dx, y, 4.4, 4.4), fill=(196, 116, 86))
        trait([(A(18), 616), (A(32), 602), (A(44), 612)], 12, (156, 84, 62))
        trait([(A(356), 524), (A(388), 544), (A(386), 600), (A(356), 638)], 9, (204, 138, 108))         # creux de l'oreille
    trait([(496, 540), (490, 572), (486, 592)], 6, (206, 140, 110))
    trait([(424, 728), (460, 716), (507, 712), (556, 716), (590, 728)], 13, (108, 48, 40))              # bouche vers le bas
    trait([(474, 762), (507, 768), (540, 762)], 8, (220, 150, 122))
    return np.asarray(im.resize((1000, 1000), Image.LANCZOS), float)


face = dessiner_visage()
Image.fromarray(face.astype(np.uint8)).save(sortie.replace(".png", "_visage.png"))
U, V_ = np.clip(u, 0, 998.9), np.clip(w, 0, 998.9)
ix, iy = U.astype(int), V_.astype(int)
fx, fy = (U - ix)[..., None], (V_ - iy)[..., None]
coul = (face[iy, ix] * (1 - fx) + face[iy, ix + 1] * fx) * (1 - fy) + (face[iy + 1, ix] * (1 - fx) + face[iy + 1, ix + 1] * fx) * fy
ok = peau_t & (N[..., 1] < 0.25) & (Y < 0.004) & (w > 300) & (w < 860) & (u > 0) & (u < 999)
out[ok] = coul[ok]
sous = (peau_t | cou) & (H > 0.795 + 0.35 * aX) & (N[..., 2] < 0.45) & (((aX < 0.037) & ((Y > -0.022) | (N[..., 2] < -0.35)) & (Y > -0.05) & (H < 0.862)) | ((Y > -0.013) & (H < 0.848 + 0.4 * (Y + 0.013))))     # ombre du menton sur le cou
out[sous] = PEAU_OMBRE

# Le vide autour des morceaux prend la couleur voisine.
for _ in range(48):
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
