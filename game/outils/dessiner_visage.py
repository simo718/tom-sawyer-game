# Planche d'expressions de Tom (bible DA, P2) : dessinée par le code, aplats + trait brun, fond transparent.
# 6 cases (3 colonnes x 2 lignes) de 640 x 557 px : neutre, sourire, rire, surpris, boudeur, rusé.
# Le patch de visage de tom_da.py fait 0,23 m x 0,20 m ; u = 0,5 + x * 4,35 ; v (depuis le haut) = (0,215 - z_au_dessus_du_menton) / 0,20.
# Commande : python game/outils/dessiner_visage.py sortie.png [apercu.png]
import sys, math
from PIL import Image, ImageDraw
W, H = 640, 557
S = 4
FOND = (249, 207, 174, 0)   # transparent, mais de la couleur de la peau : pas de halo noir ou blanc au bord
ENC = (42, 26, 24, 255)
ENC2 = (74, 48, 42, 255)
BLANC = (251, 243, 230, 255)
IRIS = (28, 18, 16, 255)
JOUE = (238, 125, 114, 150)
ROUGE = (176, 64, 64, 255)
LANGUE = (226, 112, 112, 255)
TACHE = (200, 120, 90, 150)

def px(x, z):
    """mètres (x latéral, z au-dessus du menton) -> pixels de la case (échelle S incluse)."""
    u = 0.5 + x * 4.35
    v = (0.215 - z) / 0.200
    return u * W * S, v * H * S

def ell(d, cx, cz, rx, rz, fill=None, outline=None, w=0):
    x, y = px(cx, cz); a = rx * 4.35 * W * S * 2 / 2; b = rz / 0.200 * H * S
    d.ellipse((x - a, y - b, x + a, y + b), fill=fill, outline=outline, width=int(w * S))

def ligne(d, pts, w, col=ENC):
    P = [px(x, z) for x, z in pts]
    d.line(P, fill=col, width=int(w * S), joint="curve")
    r = w * S / 2
    for x, y in (P[0], P[-1]):
        d.ellipse((x - r, y - r, x + r, y + r), fill=col)

def arc(pts_fn, n=24):
    return [pts_fn(i / n) for i in range(n + 1)]

def oeil(d, cote, etat):
    ex = 0.048 * cote; ez = 0.142
    if etat == "ferme_arc":      # œil riant : arc vers le haut
        ligne(d, arc(lambda t: (ex + cote * (t - 0.5) * 0.052, ez - 0.004 + 0.016 * math.sin(math.pi * t))), 2.6)
        return
    if etat == "plisse":         # rusé / boudeur : demi-œil
        ell(d, ex, ez - 0.004, 0.027, 0.026, BLANC, ENC, 1.6)
        ell(d, ex + 0.003 * cote, ez - 0.006, 0.013, 0.0145, IRIS)
        ell(d, ex + 0.008 * cote, ez + 0.0, 0.0055, 0.0065, BLANC)
        return
    ry = 0.034 if etat == "ouvert" else 0.040
    rx = 0.026 if etat == "ouvert" else 0.030
    ell(d, ex, ez, rx, ry, BLANC, ENC, 1.6)
    ell(d, ex + 0.002 * cote, ez - 0.002, rx * 0.52, ry * 0.60, IRIS)
    ell(d, ex + 0.006 * cote, ez + 0.008, 0.0055, 0.0068, BLANC)
    ell(d, ex - 0.005 * cote, ez - 0.010, 0.0035, 0.0045, BLANC)
    ligne(d, arc(lambda t: (ex + cote * rx * math.cos(math.pi * t), ez + ry * math.sin(math.pi * t))), 3.4)

def sourcil(d, cote, haut, pente, courbe=0.006):
    ex = 0.048 * cote; ez = 0.142 + 0.048 + haut
    ligne(d, arc(lambda t: (ex + cote * (t - 0.5) * 0.062, ez + pente * cote * -(t - 0.5) * 2 * 0.012 * -1 + courbe * math.sin(math.pi * t))), 4.6, ENC)

def nez(d):
    ligne(d, [(0.004, 0.112), (0.010, 0.099), (0.001, 0.094)], 2.0, ENC2)

def case(expr):
    im = Image.new("RGBA", (W * S, H * S), FOND)
    d = ImageDraw.Draw(im, "RGBA")
    # joues et taches de rousseur
    for c in (-1, 1):
        ell(d, 0.074 * c, 0.100, 0.020, 0.012, JOUE)
        for dx, dz in ((0.060, 0.116), (0.075, 0.118), (0.067, 0.108)):
            ell(d, dx * c, dz, 0.0030, 0.0035, TACHE)
    cfg = {
        "neutre":  dict(oeil=("ouvert", "ouvert"), haut=0.004, pente=0.0, bouche="leger"),
        "sourire": dict(oeil=("ouvert", "ouvert"), haut=0.008, pente=0.2, bouche="ouvert"),
        "rire":    dict(oeil=("ferme_arc", "ferme_arc"), haut=0.012, pente=0.3, bouche="rire"),
        "surpris": dict(oeil=("rond", "rond"), haut=0.026, pente=0.0, bouche="o"),
        "boudeur": dict(oeil=("plisse", "plisse"), haut=-0.004, pente=-0.9, bouche="moue"),
        "ruse":    dict(oeil=("plisse", "ouvert"), haut=0.0, pente=0.5, bouche="travers"),
    }[expr]
    for cote, etat in zip((-1, 1), cfg["oeil"]):
        oeil(d, cote, etat)
    for cote in (-1, 1):
        sourcil(d, cote, cfg["haut"] + (0.006 if (expr == "ruse" and cote == 1) else 0), cfg["pente"])
    nez(d)
    b = cfg["bouche"]
    zb = 0.082
    if b == "leger":
        ligne(d, arc(lambda t: (-0.026 + 0.052 * t, zb + 0.006 * math.sin(math.pi * t) - 0.0)), 2.4)
    elif b == "ouvert":      # grand sourire ouvert, dents + langue
        pts = arc(lambda t: (-0.036 + 0.072 * t, zb + 0.010 - 0.030 * math.sin(math.pi * t) * 0.0 + 0.012 * (1 - (2 * t - 1) ** 2) * -1))
        haut = arc(lambda t: (-0.038 + 0.076 * t, zb + 0.012 - 0.008 * (1 - (2 * t - 1) ** 2) * -1 * 0 + 0.004 * (1 - (2 * t - 1) ** 2)))
        bas = arc(lambda t: (0.038 - 0.076 * t, zb + 0.012 - 0.038 * (1 - (2 * t - 1) ** 2)))
        poly = [px(x, z) for x, z in haut + bas]
        d.polygon(poly, fill=ROUGE)
        # dents
        dent = arc(lambda t: (-0.034 + 0.068 * t, zb + 0.012 + 0.004 * (1 - (2 * t - 1) ** 2) - 0.010))
        d.polygon([px(x, z) for x, z in haut] + [px(x, z) for x, z in reversed(dent)], fill=BLANC)
        ell(d, 0.0, zb - 0.016, 0.017, 0.007, LANGUE)
        ligne(d, haut + bas[1:] + [haut[0]], 2.4)
    elif b == "rire":
        haut = arc(lambda t: (-0.042 + 0.084 * t, zb + 0.016 + 0.004 * (1 - (2 * t - 1) ** 2)))
        bas = arc(lambda t: (0.042 - 0.084 * t, zb + 0.016 - 0.050 * (1 - (2 * t - 1) ** 2)))
        d.polygon([px(x, z) for x, z in haut + bas], fill=ROUGE)
        dent = arc(lambda t: (-0.040 + 0.080 * t, zb + 0.016 - 0.011 + 0.003 * (1 - (2 * t - 1) ** 2)))
        d.polygon([px(x, z) for x, z in haut] + [px(x, z) for x, z in reversed(dent)], fill=BLANC)
        ell(d, 0.0, zb - 0.020, 0.020, 0.010, LANGUE)
        ligne(d, haut + bas[1:] + [haut[0]], 2.6)
    elif b == "o":
        ell(d, 0.0, zb - 0.004, 0.011, 0.016, ROUGE, ENC, 2.4)
    elif b == "moue":
        ligne(d, arc(lambda t: (-0.024 + 0.048 * t, zb - 0.002 - 0.009 * math.sin(math.pi * t))), 2.6)
    elif b == "travers":
        ligne(d, arc(lambda t: (-0.026 + 0.058 * t, zb + 0.004 + 0.012 * t - 0.007 * math.sin(math.pi * t))), 2.6)
        ligne(d, [(0.030, zb + 0.016), (0.034, zb + 0.020)], 2.0)
    return im.resize((W, H), Image.LANCZOS)

NOMS = ["neutre", "sourire", "rire", "surpris", "boudeur", "ruse"]
if __name__ == "__main__":
    atlas = Image.new("RGBA", (W * 3, H * 2), FOND)
    for i, n in enumerate(NOMS):
        atlas.paste(case(n), ((i % 3) * W, (i // 3) * H))
    atlas.save(sys.argv[1])
    if len(sys.argv) > 2:      # aperçu sur un fond peau
        fond = Image.new("RGBA", atlas.size, (249, 207, 174, 255))
        fond.alpha_composite(atlas)
        fond.convert("RGB").save(sys.argv[2])
    print("planche", atlas.size)
