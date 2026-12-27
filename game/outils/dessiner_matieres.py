"""Dessine les matières lues par decor.gdshader (motifs 3 et 5) et le ciel qui boucle (ciel.gdshader).

  pierres.png : R = pierre (1) ou joint (0), V = hasard de la pierre, B = modelé (clair en haut, sombre en bas). Se répète.
  ecorce.png  : R = trait d'encre des crevasses, V = plaques claires ou sombres, B = filet clair au bord des crevasses. Se répète.
  feuillage.png : R = nuance de la feuille, V = trait. Coeur des arbres et des buissons (motif 6). Se répète.
  ciel_boucle.jpg : le panorama de ciel_gemini.jpg, raccordé à lui-même en suivant un bord de nuage.

Usage : python game/outils/dessiner_matieres.py [pierres] [ecorce] [feuillage] [ciel]   (numpy et Pillow), puis godot --headless --path game --import
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")


def doux(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def bruit(n, cases, rng):
    """Bruit lisse qui se répète (n x n, `cases` = (lignes, colonnes))."""
    g = rng.random(cases)
    y, x = np.meshgrid(np.arange(n) / n * cases[0], np.arange(n) / n * cases[1], indexing="ij")
    i, j = y.astype(int), x.astype(int)
    u, v = doux(0, 1, y - i), doux(0, 1, x - j)
    a, b = i % cases[0], j % cases[1]
    a1, b1 = (i + 1) % cases[0], (j + 1) % cases[1]
    return (g[a, b] * (1 - v) + g[a, b1] * v) * (1 - u) + (g[a1, b] * (1 - v) + g[a1, b1] * v) * u


def pierres():
    """Appareil de pierres irrégulières (references/lieux/debarcadere) : cellules inégales, coins arrondis, joints sombres."""
    n, nb = 1024, 62
    rng = np.random.default_rng(1917)
    pts = rng.random((nb, 2))
    gy, gx = np.meshgrid((np.arange(256) + .5) / 256, (np.arange(256) + .5) / 256, indexing="ij")
    for _ in range(5):  # on écarte un peu les pierres les unes des autres
        dy = gy[..., None] - pts[:, 0]; dx = gx[..., None] - pts[:, 1]
        dy -= np.round(dy); dx -= np.round(dx)
        q = np.argmin(dy ** 2 + dx ** 2, axis=2)
        for k in range(nb):
            s = q == k
            pts[k] = (pts[k] + 0.7 * np.array([dy[..., k][s].mean(), dx[..., k][s].mean()])) % 1.0
    poids = rng.uniform(-0.0035, 0.0035, nb)     # grosses et petites pierres
    gy, gx = np.meshgrid((np.arange(n) + .5) / n, (np.arange(n) + .5) / n, indexing="ij")
    gy = gy + (bruit(n, (14, 14), rng) - .5) * 0.022
    gx = gx + (bruit(n, (14, 14), rng) - .5) * 0.022
    d1 = np.full((n, n), 9.0); d2 = d1.copy(); qui = np.zeros((n, n), int); haut = np.zeros((n, n))
    for k in range(nb):
        dy = gy - pts[k, 0]; dx = gx - pts[k, 1]
        dy -= np.round(dy); dx -= np.round(dx)
        d = np.sqrt(np.maximum((dy * 1.18) ** 2 + dx ** 2 - poids[k], 1e-6))
        m = d < d1
        d2 = np.where(m, d1, np.minimum(d2, d)); haut = np.where(m, dy, haut)
        qui = np.where(m, k, qui); d1 = np.where(m, d, d1)
    ecart = d2 - d1
    ecart -= 0.10 * np.maximum(d1 - 0.075, 0.0)  # coins arrondis
    large = 0.011 + 0.010 * bruit(n, (9, 9), rng)
    pierre = doux(large - 0.004, large + 0.004, ecart)
    hasard = rng.random(nb)[qui]
    # Modelé peint : dessus clair, dessous sombre, bord net comme une touche de gouache.
    cote = -haut / 0.07 + (bruit(n, (22, 22), rng) - .5) * 1.3
    modele = 0.5 + 0.28 * doux(0.35, 0.50, cote) - 0.34 * doux(0.45, 0.60, -cote)
    modele += (doux(0.62, 0.66, bruit(n, (40, 60), rng)) - .2) * 0.10
    return Image.fromarray((np.dstack([pierre, hasard, np.clip(modele, 0, 1)]) * 255).astype(np.uint8))


def ecorce():
    """Écorce à la plume (image de gameplay) : longues crevasses qui ondulent, s'effilent, se rejoignent ; courtes hachures."""
    n, s = 1024, 2
    rng = np.random.default_rng(1876)
    encre = Image.new("L", (n * s, n * s)); clair = Image.new("L", (n * s, n * s))
    de, dc = ImageDraw.Draw(encre), ImageDraw.Draw(clair)
    def trait(x, y, long, ep, onde):
        phase, f = rng.random() * 6.28, rng.uniform(1.2, 2.4)
        pente = rng.uniform(-0.10, 0.10)
        t = np.linspace(0, 1, max(int(long / 3), 6))
        xs = x + onde * np.sin(phase + t * f * 3.0) + pente * long * t; ys = y + long * t
        r = ep * np.sin(np.pi * t) ** 0.6 * (0.75 + 0.25 * np.sin(phase + t * 17))
        for a, b, c in zip(xs, ys, r):
            for ox in (-n, 0, n):
                for oy in (-n, 0):
                    X, Y = (a + ox) * s, (b + oy) * s
                    dc.ellipse([X + c * s * .4, Y - 4 * s, X + c * s * .4 + (c + 3.5) * s, Y + 4 * s], fill=255)
                    de.ellipse([X - c * s, Y - 4 * s, X + c * s, Y + 4 * s], fill=255)
    for i in range(15):   # grandes crevasses
        trait((i + rng.uniform(-.3, .3)) / 15 * n, rng.random() * n, rng.uniform(300, 680), rng.uniform(5, 9) if i % 3 else rng.uniform(11, 17), rng.uniform(8, 24))
    for i in range(26):   # petites
        trait(rng.random() * n, rng.random() * n, rng.uniform(50, 170), rng.uniform(2.2, 4.5), rng.uniform(2, 9))
    p = bruit(n, (5, 11), rng) * .6 + bruit(n, (11, 26), rng) * .4
    plaque = 0.5 * doux(0.44, 0.48, p) + 0.5 * doux(0.56, 0.60, p)
    f = lambda i: np.asarray(i.resize((n, n), Image.LANCZOS)) / 255.0
    e = f(encre)
    return Image.fromarray((np.dstack([e, plaque, f(clair) * (1 - e)]) * 255).astype(np.uint8))


def ciel():
    """Ciel qui boucle : le dégradé du panorama, plus des nuages peints ENTIERS (ceux que le bord coupait sont retirés)."""
    im = Image.open(os.path.join(SORTIE, "ciel_gemini.jpg")).convert("RGB")
    im = im.resize((2408, round(2408 * im.height / im.width)), Image.LANCZOS)
    a = np.asarray(im).astype(float)
    h, e = a.shape[0], 2408 / 1600.0              # e : positions relevées sur l'image réduite à 1600 de large
    fond = np.zeros((h, 3))                       # le ciel nu, pris dans des colonnes sans nuage (elles changent avec la hauteur)
    for y0, y1, x0, x1 in ((0, 320, 730, 780), (320, 480, 905, 935), (480, 590, 700, 762), (590, 700, 300, 480)):
        fond[int(y0 * e):int(y1 * e)] = np.median(a[int(y0 * e):int(y1 * e), int(x0 * e):int(x1 * e)], axis=1)
    k = np.ones(61) / 61
    fond = np.stack([np.convolve(np.pad(fond[:, c], 30, mode="edge"), k, "valid") for c in range(3)], 1)
    rng = np.random.default_rng(4)
    grain = np.asarray(Image.fromarray((rng.random((h, 2048)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))) / 255.0 - 0.5
    res = fond[:, None, :] + grain[..., None] * 9
    ecart = np.abs(a - fond[:, None, :]).max(2)

    def nuage(poly, seuil=(30, 46), interieur=34):
        """Découpe un nuage entier : polygone large autour, puis ce qui diffère du ciel, trous bouchés."""
        m = Image.new("L", im.size); ImageDraw.Draw(m).polygon([(x * e, y * e) for x, y in poly], fill=255)
        dans = np.asarray(m) / 255.0
        c = Image.fromarray(((doux(seuil[0], seuil[1], ecart) * dans) * 255).astype(np.uint8))
        c = c.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
        x0, y0, x1, y1 = [int(v) for v in (min(p[0] for p in poly) * e, min(p[1] for p in poly) * e, max(p[0] for p in poly) * e, max(p[1] for p in poly) * e)]
        # Les gris-bleu du nuage ressemblent parfois au ciel : on bouche ce que le contour enferme.
        plein = Image.fromarray((((ecart > interieur) & (dans > 0.5)) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(13)); dehors = Image.new("L", (im.width + 2, im.height + 2)); dehors.paste(plein, (1, 1))
        ImageDraw.floodfill(dehors, (0, 0), 128)
        trous = np.asarray(dehors)[1:-1, 1:-1] != 128
        al = np.maximum(np.asarray(c) / 255.0, trous)
        return a[y0:y1, x0:x1], al[y0:y1, x0:x1], x0, y0

    def poser(n, x=None, y=None, taille=1.0, miroir=False):
        px, al, x0, y0 = n
        if taille != 1.0:
            t = (round(px.shape[1] * taille), round(px.shape[0] * taille))
            px = np.asarray(Image.fromarray(px.astype(np.uint8)).resize(t, Image.LANCZOS)).astype(float)
            al = np.asarray(Image.fromarray((al * 255).astype(np.uint8)).resize(t, Image.LANCZOS)) / 255.0
        if miroir:
            px, al = px[:, ::-1], al[:, ::-1]
        x0 = x0 if x is None else int(x * e); y0 = y0 if y is None else int(y * e)
        cols = np.arange(x0, x0 + px.shape[1]) % 2048
        zone = res[y0:y0 + px.shape[0]]
        zone[:, cols] = zone[:, cols] * (1 - al[..., None]) + px * al[..., None]

    grand = nuage([(58, 449), (100, 434), (140, 420), (160, 402), (190, 374), (232, 372), (205, 310), (255, 240), (255, 160), (290, 85), (420, 50), (500, 90), (590, 170), (585, 255), (690, 262), (715, 350), (775, 368), (800, 405), (905, 438), (900, 452), (640, 475), (420, 490), (300, 472), (222, 471), (150, 460), (100, 456)])
    petits = [nuage(p, interieur=24 if len(p) > 4 else 34) for p in (
        [(130, 155), (212, 155), (212, 192), (130, 192)], [(905, 185), (1057, 185), (1062, 250), (905, 250)], [(785, 340), (855, 340), (855, 372), (785, 372)],
        [(298, 540), (370, 505), (400, 486), (490, 486), (535, 515), (592, 540), (592, 556), (440, 562), (298, 556)], [(586, 552), (682, 552), (682, 582), (586, 582)], [(764, 492), (830, 492), (830, 516), (764, 516)])]
    poser(grand, x=870, y=205, taille=0.70, miroir=True)   # derrière, à l'envers et plus petit : la boucle passe sur lui
    poser(grand)
    for n in petits:
        poser(n)
    poser(petits[3], x=1010, y=535, taille=0.7, miroir=True)
    return Image.fromarray(np.clip(res, 0, 255).astype(np.uint8))


def feuillage():
    """Feuilles pointues qui se recouvrent, sans bord : habille le coeur des arbres (lisse, il faisait de grosses boules)."""
    n, s, e = 512, 2, 34
    rng = np.random.default_rng(38)
    im = Image.new("RGB", (n * s, n * s), (60, 0, 0)); d = ImageDraw.Draw(im)
    for _ in range(620):
        x, y, a, t = rng.random() * n, rng.random() * n, rng.normal(1.57, 0.8), e * rng.uniform(.8, 1.25)
        ton = int(rng.uniform(70, 235))
        u = np.linspace(0, 1, 12); w = np.sin(np.pi * u ** 0.8) * 0.30
        bord = [(p, q) for p, q in zip(u - .4, w)] + [(p, -q) for p, q in zip(u[::-1] - .4, w[::-1])]
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                if -60 < x + ox < n + 60 and -60 < y + oy < n + 60:
                    pts = [((x + ox + (p * np.cos(a) - q * np.sin(a)) * t) * s, (y + oy + (p * np.sin(a) + q * np.cos(a)) * t) * s) for p, q in bord]
                    d.polygon(pts, fill=(ton, 0, 0))
                    d.line(pts + pts[:1], fill=(ton, 255, 0), width=3)
    return im.resize((n, n), Image.LANCZOS)


for nom, ext in (("pierres", "png"), ("ecorce", "png"), ("feuillage", "png"), ("ciel", "jpg")):
    if len(sys.argv) < 2 or nom in sys.argv[1:]:
        f = {"pierres": pierres, "ecorce": ecorce, "feuillage": feuillage, "ciel": ciel}[nom]()
        f.save(os.path.join(SORTIE, ("ciel_boucle" if nom == "ciel" else nom) + "." + ext), quality=95)
        print("OK", nom, f.size)
