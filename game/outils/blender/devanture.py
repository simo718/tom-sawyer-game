# Fabrique les bâtiments de la rue principale « en vrai » (au lieu de boîtes empilées dans Godot) :
# bardage à clins (une planche = un volume, avec des ouvertures creusées), fenêtres à carreaux encadrées
# avec appui et linteau, volets à lames, porte à panneaux, poteaux avec socle / chapiteau / contrefiches,
# auvent à chevrons, balcon à balustres du saloon, corbeaux sous la corniche, cheminée de brique à
# corbeaux, enseigne encadrée, trottoir de planches une par une.
#
# D'après references/lieux/ (rue-principale-perspective, saloon/ep10-saloon-hotel-facade, boulangerie-facade...).
# Les dimensions (id, L, P, étages) sont LUES dans game/scripts/village.gd (table LIEUX) : une seule source,
# les collisions du jeu restent donc exactement à la même place.
#
# Chaque .glb contient un objet par matériau du jeu, nommé comme lui : mur, corniche, volet, poteau, toit,
# store, panneau (palette du bâtiment, dans village.gd) et vitre, boiserie, porte, brique, fondation,
# plancher, planches (matériaux communs, cour_polly.gd). Godot pose ces matériaux (`_devanture_modele`).
# Les coordonnées sont celles de Godot (x droite, y haut, +z vers la rue, corps du bâtiment en z < 0).
#
# Commande (depuis le dossier du projet) :
#   blender -b --factory-startup -P game/outils/blender/devanture.py -- game/modeles/rue [id ...] [--apercu=dossier]
import bpy, sys, math, os, re, random, zlib
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
dossier = args[0]
apercu = next((a.split("=", 1)[1] for a in args if a.startswith("--apercu=")), None)
ids_voulus = [a for a in args[1:] if not a.startswith("--")]

RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
Z_FACADE_N, Z_FACADE_S = 7.6, 18.4  # (information : le jeu place le bâtiment, ici l'origine est la façade)


def lire_lieux():
    src = open(os.path.join(RACINE, "game", "scripts", "village.gd"), encoding="utf-8").read()
    lieux = []
    for lig in src.splitlines():
        if "cote = \"N\"" in lig or "cote = \"S\"" in lig:
            d = dict(re.findall(r'(\w+) = ("[^"]*"|[-\d.]+)', lig))
            lieux.append({"id": d["id"].strip('"'), "nom": d["nom"].strip('"'), "L": float(d["L"]), "P": float(d["P"]),
                          "etages": int(d["etages"])})
    return lieux


# --------------------------------------------------------------------------
# Un petit « collecteur » de volumes : tout est ajouté en repère Godot, puis converti à la fin.
# --------------------------------------------------------------------------

FACES = [(4, 5, 7, 6), (1, 0, 2, 3), (5, 1, 3, 7), (0, 4, 6, 2), (6, 7, 3, 2), (0, 1, 5, 4)]  # +z -z +x -x +y -y


class Maillage:
    def __init__(self):
        self.mats = {}
        self.R = Matrix.Identity(3)
        self.t = Vector((0, 0, 0))

    def cadre(self, pos, rot_y=0.0):
        """Change le repère de travail (un mur latéral par exemple)."""
        self.R = Matrix.Rotation(math.radians(rot_y), 3, 'Y')
        self.t = Vector(pos)

    def _ajouter(self, mat, pts, faces, convexe=True):
        v, f = self.mats.setdefault(mat, ([], []))
        n = len(v)
        pw = [self.R @ Vector(p) + self.t for p in pts]
        for p in pw:
            v.append(tuple(p))
        if convexe:
            # Solide convexe : chaque face est retournée au besoin pour regarder vers l'extérieur.
            c = sum(pw, Vector((0, 0, 0))) / len(pw)
            nouv = []
            for fa in faces:
                nrm = (pw[fa[1]] - pw[fa[0]]).cross(pw[fa[2]] - pw[fa[0]])
                ctr = sum((pw[i] for i in fa), Vector((0, 0, 0))) / len(fa)
                nouv.append(tuple(reversed(fa)) if nrm.dot(ctr - c) < 0 else tuple(fa))
            faces = nouv
        for fa in faces:
            f.append(tuple(n + i for i in fa))

    def boite(self, mat, taille, pos, rot=(0, 0, 0)):
        """Boîte de dimensions `taille` centrée en `pos` ; rot = degrés autour de x, y, z (comme Godot : y, x, z)."""
        rx, ry, rz = (math.radians(a) for a in rot)
        Rb = Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(rz, 3, 'Z')
        sx, sy, sz = taille[0] / 2, taille[1] / 2, taille[2] / 2
        pts = []
        for i in range(8):
            c = Vector((sx if i & 1 else -sx, sy if i & 2 else -sy, sz if i & 4 else -sz))
            pts.append(Rb @ c + Vector(pos))
        self._ajouter(mat, pts, FACES)

    def plan(self, mat, l, h, pos):
        """Rectangle l x h tourné vers +z (vitres)."""
        x, y, z = pos
        self._ajouter(mat, [(x - l / 2, y - h / 2, z), (x + l / 2, y - h / 2, z), (x + l / 2, y + h / 2, z),
                            (x - l / 2, y + h / 2, z)], [(0, 1, 2, 3)], convexe=False)

    def prisme(self, mat, w, h, d, pos, rot=(0, 0, 0)):
        """Prisme à base triangulaire (pignon) : base w, hauteur h, longueur d (le long de z) ; pos = milieu de la base."""
        rx, ry, rz = (math.radians(a) for a in rot)
        Rb = Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(rz, 3, 'Z')
        base = [(-w / 2, 0, d / 2), (w / 2, 0, d / 2), (0, h, d / 2), (-w / 2, 0, -d / 2), (w / 2, 0, -d / 2), (0, h, -d / 2)]
        self._ajouter(mat, [Rb @ Vector(p) + Vector(pos) for p in base],
                      [(0, 1, 2), (3, 4, 5), (0, 3, 4, 1), (0, 2, 5, 3), (1, 4, 5, 2)])

    def cylindre(self, mat, r_bas, r_haut, h, pos, n=12, rot=(0, 0, 0)):
        """Cylindre (ou tronc de cône) d'axe y, de n côtés, centré en pos."""
        rx, ry, rz = (math.radians(a) for a in rot)
        Rb = Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(rz, 3, 'Z')
        pts = []
        for i in range(n):
            a = math.tau * i / n
            pts.append(Rb @ Vector((r_bas * math.cos(a), -h / 2, r_bas * math.sin(a))) + Vector(pos))
        for i in range(n):
            a = math.tau * i / n
            pts.append(Rb @ Vector((r_haut * math.cos(a), h / 2, r_haut * math.sin(a))) + Vector(pos))
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        faces += [tuple(range(n)), tuple(range(n, 2 * n))]
        self._ajouter(mat, pts, faces)

    def objets(self):
        sortie = []
        for mat, (v, f) in self.mats.items():
            me = bpy.data.meshes.new(mat)
            # Godot (x, y, z) -> Blender (x, -z, y) ; l'export glTF refait l'inverse.
            me.from_pydata([(x, -z, y) for x, y, z in v], [], f)
            me.update()
            o = bpy.data.objects.new(mat, me)
            bpy.context.scene.collection.objects.link(o)
            sortie.append(o)
        return sortie


# --------------------------------------------------------------------------
# Pièces d'architecture (repère : mur sur le plan z = 0, +z vers l'extérieur, x le long du mur)
# --------------------------------------------------------------------------

EP = 0.10  # épaisseur du bardage (le corps du mur est en retrait de EP)


def parement(m, largeur, y0, y1, ouvertures, pas=0.22, rang=None):
    """Planches à clins : une rangée par planche, coupée là où il y a une ouverture (x, y, l, h)."""
    n = int(round((y1 - y0) / pas))
    pas = (y1 - y0) / n
    for i in range(n):
        ya, yb = y0 + i * pas, y0 + (i + 1) * pas
        lw = rang(yb) if rang else largeur
        segs = [(-lw / 2, lw / 2)]
        for ox, oy, ow, oh in ouvertures:
            if oy - oh / 2 < yb and oy + oh / 2 > ya:
                lo, hi = ox - ow / 2, ox + ow / 2
                nouv = []
                for a, b in segs:
                    if hi <= a or lo >= b:
                        nouv.append((a, b))
                        continue
                    if lo > a:
                        nouv.append((a, lo))
                    if hi < b:
                        nouv.append((hi, b))
                segs = nouv
        for a, b in segs:
            if b - a > 0.03:
                m.boite("mur", (b - a, pas + 0.03, EP), ((a + b) / 2, (ya + yb) / 2, -EP / 2 + 0.008), (-5, 0, 0))


def fenetre(m, cx, cy, w, h, volets=False, grille=None, orne=False):
    """Fenêtre à guillotine : cadre, linteau à corniche, appui, carreaux, volets à lames."""
    # Jambages, traverse haute, linteau, appui.
    for s in (-1, 1):
        m.boite("boiserie", (0.10, h + 0.2, 0.16), (cx + s * (w / 2 + 0.05), cy, -0.04))
    m.boite("boiserie", (w + 0.2, 0.11, 0.16), (cx, cy + h / 2 + 0.055, -0.04))
    m.boite("boiserie", (w + 0.46, 0.07, 0.22), (cx, cy + h / 2 + 0.145, 0.0))
    m.boite("boiserie", (w + 0.3, 0.07, 0.24), (cx, cy - h / 2 - 0.04, 0.04))
    m.boite("boiserie", (w + 0.2, 0.06, 0.12), (cx, cy - h / 2 - 0.09, 0.0))
    # Vitre au fond de l'ouverture et petits bois.
    m.plan("vitre", w, h, (cx, cy, -EP + 0.012))
    cols, rows = grille if grille else (max(2, round(w / 0.42)), max(3, round(h / 0.4)))
    if orne:
        # Fronton de bois jaune à consoles et appui large (épicerie, magasin Rogers).
        m.boite("corniche", (w + 0.62, 0.1, 0.26), (cx, cy + h / 2 + 0.3, 0.02))
        m.boite("corniche", (w + 0.36, 0.07, 0.2), (cx, cy + h / 2 + 0.38, 0.0))
        for s in (-1, 1):
            m.boite("corniche", (0.1, 0.26, 0.2), (cx + s * (w / 2 + 0.2), cy + h / 2 + 0.17, 0.0))
        m.boite("corniche", (w + 0.7, 0.08, 0.3), (cx, cy - h / 2 - 0.16, 0.06))
    for i in range(1, cols):
        m.boite("boiserie", (0.035, h, 0.05), (cx - w / 2 + i * w / cols, cy, -EP + 0.04))
    for j in range(1, rows):
        e = 0.07 if j == rows // 2 else 0.035  # barre d'appui au milieu (guillotine)
        m.boite("boiserie", (w, e, 0.05), (cx, cy - h / 2 + j * h / rows, -EP + 0.04))
    if volets:
        lv = w * 0.44
        for s in (-1, 1):
            x = cx + s * (w / 2 + 0.12 + lv / 2)
            hv = h + 0.16
            for k in (-1, 1):
                m.boite("volet", (0.07, hv, 0.06), (x + k * (lv / 2 - 0.035), cy, 0.0))
            for yy in (-hv / 2 + 0.035, hv / 2 - 0.035, 0.0):
                m.boite("volet", (lv, 0.07, 0.06), (x, cy + yy, 0.0))
            nb = int((hv - 0.2) / 0.1)
            for k in range(nb):
                yy = cy - hv / 2 + 0.12 + k * (hv - 0.24) / max(nb - 1, 1)
                m.boite("volet", (lv - 0.12, 0.09, 0.022), (x, yy, 0.02), (38, 0, 0))


def porte(m, cx, double=False):
    """Porte à panneaux dans son cadre, avec linteau, poignée et seuil."""
    w, h = (1.9 if double else 1.1), 2.4
    cy = 0.1 + h / 2
    for s in (-1, 1):
        m.boite("boiserie", (0.14, h + 0.1, 0.18), (cx + s * (w / 2 + 0.07), cy + 0.05, -0.03))
    m.boite("boiserie", (w + 0.42, 0.16, 0.18), (cx, 0.1 + h + 0.08, -0.03))
    m.boite("boiserie", (w + 0.6, 0.08, 0.24), (cx, 0.1 + h + 0.2, 0.0))
    m.boite("boiserie", (w + 0.5, 0.1, 0.3), (cx, 0.12, 0.1))  # seuil
    nb = 2 if double else 1
    lv = w / nb
    for k in range(nb):
        x = cx - w / 2 + (k + 0.5) * lv
        m.boite("porte", (lv - 0.02, h, 0.06), (x, cy, -0.05))
        # Deux grands panneaux en haut, un en bas.
        pw = (lv - 0.34) / 2
        for sx in (-1, 1):
            m.boite("porte", (pw, 1.1, 0.03), (x + sx * (pw / 2 + 0.04), cy + 0.5, -0.015))
        m.boite("porte", (lv - 0.3, 0.7, 0.03), (x, cy - 0.78, -0.015))
        m.boite("boiserie", (0.07, 0.07, 0.07), (x + (lv * 0.38 if k == 0 else -lv * 0.38) * (1 if nb == 1 else 1), cy, 0.0))
    return w


def poteau(m, x, z, haut, y0=0.0):
    m.boite("poteau", (0.2, haut, 0.2), (x, y0 + haut / 2, z))
    m.boite("poteau", (0.32, 0.22, 0.32), (x, y0 + 0.11, z))          # socle
    m.boite("poteau", (0.27, 0.07, 0.27), (x, y0 + 0.25, z))
    m.boite("poteau", (0.32, 0.16, 0.32), (x, y0 + haut - 0.08, z))    # chapiteau
    m.boite("poteau", (0.27, 0.07, 0.27), (x, y0 + haut - 0.2, z))


# --------------------------------------------------------------------------
# Un bâtiment
# --------------------------------------------------------------------------

VARIANTES = {
    # id : porte (x ou None = au bout), double porte, vitrines (x, largeur)
    "saloon": {"porte_x": 0.0, "double": True, "vitrines": [(-3.7, 2.7), (3.7, 2.7)]},
    # Boucherie (boucherie-harper-facade-joe.png) : porte au milieu, deux très grandes vitrines à 9 carreaux entre
    # pilastres blancs ; des jambons pendent de la poutre de l'auvent.
    "boucherie": {"porte_x": 0.0, "vitrines": [(-2.05, 1.9), (2.05, 1.9)], "vh": 1.9, "grille": (3, 3),
                  "pilastres": [-0.84, 0.84], "jambons": [-2.2, -1.3, 1.3, 2.2]},
    # Magasin Rogers et épicerie (photo-tv-epicerie-exterieur-pompe-a-eau.jpg) : vitrines à 9 carreaux, fenêtres
    # à frontons jaunes ; grands panneaux peints sur les flancs (Rogers).
    "rogers": {"vitrines": [(-0.5, 1.8), (-2.6, 1.8)], "grille": (3, 3), "orne": True, "panneau_flanc": True},
    "epicerie": {"grille": (3, 3), "orne": True},
}


def batiment(lieu):
    if lieu["id"] == "maison_jaune":
        return maison_pignon(lieu)
    m = Maillage()
    rng = random.Random(zlib.crc32(lieu["id"].encode()))
    L, P, etages = lieu["L"], lieu["P"], lieu["etages"]
    H = 3.5 + (etages - 1) * 2.9
    prof = 2.2
    saloon = lieu["id"] == "saloon"
    var = VARIANTES.get(lieu["id"], {})
    porte_x = var.get("porte_x", L / 2 - 1.6)
    vitrines = var.get("vitrines", [(porte_x - 2.9, 1.9)] + ([(-L / 2 + 1.8, 1.9)] if L > 7.5 else []))
    m.cadre((0, 0, 0))

    # Fondation de pierre et corps du mur (en retrait du bardage).
    m.boite("fondation", (L + 0.2, 0.5, P + 0.2), (0, 0.25, -P / 2))
    m.boite("fondation", (L + 0.3, 0.07, P + 0.3), (0, 0.5, -P / 2))
    m.boite("mur", (L - 0.2, H - 0.5, P - EP), (0, 0.5 + (H - 0.5) / 2, -EP - (P - EP) / 2))

    # ------- Façade
    ouv = []
    haut_etage = 5.0  # centre des fenêtres d'étage (au-dessus de l'auvent)
    pw = porte(m, porte_x, var.get("double", False))
    ouv.append((porte_x, 1.35, pw + 0.28, 2.5))
    for vx, vw in vitrines:
        vh = var.get("vh", 1.6)
        fenetre(m, vx, 1.95, vw, vh, volets=False, grille=var.get("grille"), orne=var.get("orne", False))
        ouv.append((vx, 1.95, vw + 0.2, vh + 0.1))
    for e in range(1, etages):
        n = int(L / 2.8)
        for i in range(n):
            fx = -L / 2 + (i + 0.5) * L / n
            fenetre(m, fx, haut_etage + (e - 1) * 3.0, 0.9, 1.4, volets=True, orne=var.get("orne", False))
            ouv.append((fx, haut_etage + (e - 1) * 3.0, 0.9 + 0.2, 1.5))
    parement(m, L, 0.5, H, ouv)
    for px_ in var.get("pilastres", []):
        m.boite("corniche", (0.22, H - 0.5, 0.14), (px_, 0.5 + (H - 0.5) / 2, 0.0))
    # Planches d'angle, plinthe, bandeau sous l'auvent.
    for sx in (-1, 1):
        m.boite("corniche", (0.2, H - 0.5, 0.2), (sx * L / 2, 0.5 + (H - 0.5) / 2, -0.04))
        m.boite("corniche", (0.2, H - 0.5, 0.2), (sx * L / 2, 0.5 + (H - 0.5) / 2, -P + 0.06))
    m.boite("corniche", (L, 0.14, 0.14), (0, 0.58, 0.0))
    m.boite("corniche", (L, 0.2, 0.15), (0, 4.0, 0.02))
    # ------- Faux-front : panneau à cadre, corniche à corbeaux, couronnement.
    m.boite("mur", (L + 0.1, 1.1, 0.3), (0, H + 0.55, -0.1))
    m.boite("corniche", (L + 0.5, 0.22, 0.62), (0, H + 0.02, 0.12))
    nbcorb = int(L / 1.1)
    for i in range(nbcorb + 1):
        x = -L / 2 - 0.1 + i * (L + 0.2) / nbcorb
        m.boite("corniche", (0.16, 0.3, 0.3), (x, H - 0.2, 0.06))
        m.boite("corniche", (0.1, 0.16, 0.18), (x, H - 0.38, 0.03))
    m.boite("corniche", (L + 0.4, 0.2, 0.5), (0, H + 1.18, -0.05))
    m.boite("corniche", (L + 0.46, 0.07, 0.58), (0, H + 1.3, -0.04))
    # Enseigne : panneau (le texte est ajouté par Godot, au-dessus), cadre et petites consoles.
    sw = L * 0.86
    m.boite("panneau", (sw, 0.8, 0.08), (0, H + 0.6, 0.2))
    for dy in (-0.43, 0.43):
        m.boite("corniche", (sw + 0.14, 0.07, 0.12), (0, H + 0.6 + dy, 0.2))
    for sx in (-1, 1):
        m.boite("corniche", (0.07, 0.93, 0.12), (sx * (sw / 2 + 0.035), H + 0.6, 0.2))
    # Toit presque plat caché derrière, et cheminée de brique à corbeaux.
    m.boite("toit", (L + 0.3, 0.2, P + 0.3), (0, H + 0.1, -P / 2), (-4, 0, 0))
    cx, cz = L * 0.28, -P * 0.65
    m.boite("brique", (1.1, 0.5, 1.1), (cx, H + 0.4, cz))
    m.boite("brique", (0.9, 1.7, 0.9), (cx, H + 1.4, cz))
    m.boite("brique", (1.0, 0.12, 1.0), (cx, H + 2.0, cz))
    m.boite("brique", (1.1, 0.12, 1.1), (cx, H + 2.12, cz))
    m.boite("fondation", (1.2, 0.18, 1.2), (cx, H + 2.3, cz))
    # ------- Flancs : bardage et fenêtres (vues depuis les ruelles).
    for sx in (-1, 1):
        m.cadre((sx * L / 2, 0, -P / 2), 90 * sx)
        o = []
        for e in range(etages):
            yc = 1.9 if e == 0 else haut_etage + (e - 1) * 3.0
            for fx in (-0.2 * P, 0.2 * P):
                fenetre(m, fx, yc, 0.9, 1.4, volets=(e > 0))
                o.append((fx, yc, 1.1, 1.5))
        parement(m, P, 0.5, H, o)
        if var.get("panneau_flanc"):
            # Grand panneau peint entre les deux rangées de fenêtres, avec des traits figurant le texte.
            m.boite("panneau", (3.3, 1.1, 0.06), (0, 3.55, 0.03))
            for dx_, dy_, lg in ((0, 0.3, 2.4), (0, 0.0, 1.8), (0, -0.3, 2.1)):
                m.boite("volet", (lg, 0.1, 0.02), (dx_, 3.55 + dy_, 0.07))
            for dy_ in (-0.58, 0.58):
                m.boite("corniche", (3.46, 0.07, 0.1), (0, 3.55 + dy_, 0.04))
            for sx_ in (-1, 1):
                m.boite("corniche", (0.07, 1.23, 0.1), (sx_ * 1.69, 3.55, 0.04))
    m.cadre((0, 0, 0))
    # ------- Trottoir : planches une par une, légèrement inégales, et bordure.
    x = -L / 2 - 0.3
    while x < L / 2 + 0.3 - 0.1:
        dh = rng.uniform(-0.008, 0.008)
        m.boite("plancher", (0.2, 0.14 + dh, prof), (x + 0.1, 0.07 + dh / 2, prof / 2), (0, rng.uniform(-0.6, 0.6), 0))
        x += 0.22
    m.boite("planches", (L + 0.6, 0.2, 0.14), (0, 0.09, prof + 0.05))
    m.boite("planches", (L + 0.6, 0.1, 0.12), (0, 0.06, 0.0))
    # ------- Poteaux, poutre et auvent (ou balcon du saloon).
    nb = int(L / 3.2) + 1
    haut_p = 3.2
    xs = [-L / 2 + 0.15 + i * (L - 0.3) / max(nb - 1, 1) for i in range(nb)]
    zp = prof - 0.1
    for px in xs:
        poteau(m, px, zp, haut_p)
        m.boite("poteau", (0.12, 0.75, 0.12), (px, haut_p - 0.42, zp - 0.3), (-45, 0, 0))  # contrefiche vers la façade
        for sx in (-1, 1):
            m.boite("poteau", (0.12, 0.75, 0.12), (px + sx * 0.3, haut_p - 0.42, zp), (0, 0, -45 * sx))
    m.boite("poteau", (L + 0.5, 0.22, 0.24), (0, haut_p + 0.1, zp))
    if saloon:
        # Plancher du balcon, balustres tournés, poteaux d'étage, toit incliné.
        y_pl = haut_p + 0.3
        m.boite("plancher", (L + 0.5, 0.16, prof + 0.2), (0, y_pl, prof / 2))
        m.boite("corniche", (L + 0.6, 0.18, 0.14), (0, y_pl - 0.12, prof + 0.12))
        hb = 0.8
        for sx in (-1, 1):
            m.boite("corniche", (0.1, 0.1, prof), (sx * (L / 2 + 0.2), y_pl + hb + 0.05, prof / 2))
        pas = 0.24
        n = int((L + 0.4) / pas)
        for i in range(n + 1):
            bx = -L / 2 - 0.2 + i * (L + 0.4) / n
            m.boite("corniche", (0.07, hb - 0.2, 0.07), (bx, y_pl + 0.08 + (hb - 0.2) / 2 + 0.05, prof + 0.12))
            m.boite("corniche", (0.12, 0.22, 0.12), (bx, y_pl + 0.45, prof + 0.12), (0, 45, 0))
        m.boite("corniche", (L + 0.5, 0.1, 0.14), (0, y_pl + hb + 0.05, prof + 0.12))
        m.boite("corniche", (L + 0.5, 0.07, 0.1), (0, y_pl + 0.12, prof + 0.12))
        h2 = 2.7
        for px in xs:
            poteau(m, px, zp + 0.2, h2, y0=y_pl + 0.08)
        y_top = y_pl + 0.08 + h2
        m.boite("poteau", (L + 0.5, 0.22, 0.24), (0, y_top + 0.1, zp + 0.2))
        y_w, y_s = y_top + 0.5, y_top + 0.1
        a = math.atan2(y_w - y_s, prof + 0.1)
        ln = math.hypot(prof + 0.1, y_w - y_s)
        m.boite("toit", (L + 0.7, 0.1, ln + 0.3), (0, (y_w + y_s) / 2 + 0.05, (prof + 0.1) / 2), (math.degrees(a), 0, 0))
        m.boite("corniche", (L + 0.7, 0.16, 0.1), (0, y_s - 0.02, prof + 0.15))
    else:
        # Auvent incliné vers la rue, sur chevrons.
        y_w, y_s = 4.0, 3.3
        zs = prof + 0.15
        a = math.atan2(y_w - y_s, zs)
        ln = math.hypot(zs, y_w - y_s)
        ym, zm = (y_w + y_s) / 2, zs / 2
        m.boite("store", (L + 0.5, 0.1, ln + 0.1), (0, ym + 0.05, zm), (math.degrees(a), 0, 0))
        nbr = int(L / 1.2) + 1
        for i in range(nbr):
            rx = -L / 2 + 0.1 + i * (L - 0.2) / max(nbr - 1, 1)
            m.boite("poteau", (0.1, 0.14, ln), (rx, ym - 0.06, zm), (math.degrees(a), 0, 0))
        m.boite("corniche", (L + 0.5, 0.16, 0.08), (0, y_s - 0.02, zs + 0.02))
        for hx in var.get("jambons", []):
            m.boite("boiserie", (0.02, 0.32, 0.02), (hx, 3.04, zp))
            m.boite("brique", (0.2, 0.5, 0.2), (hx, 2.65, zp), (0, rng.uniform(0, 90), 0))
            m.boite("brique", (0.13, 0.2, 0.13), (hx, 2.3, zp), (0, rng.uniform(0, 90), 0))
    return m


# --------------------------------------------------------------------------
# Pièces communes : trottoir, toit à deux pans, flancs
# --------------------------------------------------------------------------

def trottoir(m, L, prof, rng):
    x = -L / 2 - 0.3
    while x < L / 2 + 0.3 - 0.1:
        dh = rng.uniform(-0.008, 0.008)
        m.boite("plancher", (0.2, 0.14 + dh, prof), (x + 0.1, 0.07 + dh / 2, prof / 2), (0, rng.uniform(-0.6, 0.6), 0))
        x += 0.22
    m.boite("planches", (L + 0.6, 0.2, 0.14), (0, 0.09, prof + 0.05))
    m.boite("planches", (L + 0.6, 0.1, 0.12), (0, 0.06, 0.0))


def toit2(m, L, P, H, pente, zc, deb=0.5, ep=0.14, mat_toit="toit", mat_bord="corniche"):
    """Toit à deux pans (faîte le long de z) sur un corps de largeur L, profondeur P centré en z = zc, murs de hauteur H."""
    montee = L / 2 * math.tan(pente)
    Lr = (L / 2 + deb) / math.cos(pente)
    faite = Vector((0, H + montee + ep * 0.5 / math.cos(pente), 0))
    for s in (-1, 1):
        d = Vector((s * math.cos(pente), -math.sin(pente), 0))
        c = faite + d * Lr * 0.5
        rz = math.degrees(-s * pente)
        m.boite(mat_toit, (Lr, ep, P + 0.7), (c.x, c.y, zc), (0, 0, rz))
        for sz in (1, -1):  # rives
            m.boite(mat_bord, (Lr, 0.2, 0.07), (c.x, c.y - 0.1, zc + sz * (P / 2 + 0.36)), (0, 0, rz))
    m.boite(mat_bord, (0.18, 0.12, P + 0.7), (0, H + montee + ep + 0.02, zc))
    return montee


def flancs(m, L, P, H, etages, haut_etage):
    """Flancs d'une maison dont la façade est en z = 0 : bardage et fenêtres à volets."""
    for sx in (-1, 1):
        m.cadre((sx * L / 2, 0, -P / 2), 90 * sx)
        o = []
        for e in range(etages):
            yc = 1.9 if e == 0 else haut_etage + (e - 1) * 3.0
            for fx in (-0.2 * P, 0.2 * P):
                fenetre(m, fx, yc, 0.9, 1.4, volets=True)
                o.append((fx, yc, 1.1, 1.5))
        parement(m, P, 0.5, H, o)
    m.cadre((0, 0, 0))


# --------------------------------------------------------------------------
# Maison jaune : pignon sur la rue (ep01-1883-maison-jaune-volets-rouges-eglise.png)
# --------------------------------------------------------------------------

def maison_pignon(lieu):
    m = Maillage()
    rng = random.Random(zlib.crc32(lieu["id"].encode()))
    L, P, etages = lieu["L"], lieu["P"], lieu["etages"]
    H = 3.5 + (etages - 1) * 2.9
    pente = math.radians(40)
    montee = L / 2 * math.tan(pente)
    prof, haut_etage = 2.2, 5.0
    m.cadre((0, 0, 0))
    m.boite("fondation", (L + 0.2, 0.5, P + 0.2), (0, 0.25, -P / 2))
    m.boite("fondation", (L + 0.3, 0.07, P + 0.3), (0, 0.5, -P / 2))
    m.boite("mur", (L - 0.2, H - 0.5, P - EP), (0, 0.5 + (H - 0.5) / 2, -EP - (P - EP) / 2))
    m.prisme("mur", L - 0.2, montee, P - EP, (0, H, -EP - (P - EP) / 2))
    # Façade : porte sous le porche (à gauche), fenêtre à volets, deux fenêtres à l'étage, lucarne dans le pignon.
    ouv = []
    pw = porte(m, -1.3)
    ouv.append((-1.3, 1.35, pw + 0.28, 2.5))
    fenetre(m, 1.75, 1.9, 1.0, 1.6, volets=True, grille=(2, 4))
    ouv.append((1.75, 1.9, 1.2, 1.7))
    for fx in (-1.75, 1.75):
        fenetre(m, fx, haut_etage, 1.0, 1.5, volets=True, grille=(2, 4))
        ouv.append((fx, haut_etage, 1.2, 1.6))
    parement(m, L, 0.5, H, ouv)
    fenetre(m, 0, H + 1.05, 0.6, 0.75, volets=True, grille=(2, 3))
    parement(m, L, H, H + montee - 0.05, [(0, H + 1.05, 0.8, 0.85)], rang=lambda y: L * (1 - (y - H) / montee) + 0.05)
    # Planches d'angle, ceinture à l'étage, corniches le long des flancs.
    for sx in (-1, 1):
        m.boite("corniche", (0.2, H - 0.5, 0.2), (sx * L / 2, 0.5 + (H - 0.5) / 2, -0.04))
        m.boite("corniche", (0.2, H - 0.5, 0.2), (sx * L / 2, 0.5 + (H - 0.5) / 2, -P + 0.06))
        m.boite("corniche", (0.24, 0.22, P + 0.5), (sx * (L / 2 + 0.08), H - 0.08, -P / 2))
    m.boite("corniche", (L, 0.14, 0.14), (0, 0.58, 0.0))
    m.boite("corniche", (L + 0.2, 0.16, 0.16), (0, H, 0.0))
    toit2(m, L, P, H, pente, -P / 2)
    # Cheminée de brique sur le faîte, côté jardin.
    cz = -P * 0.72
    m.boite("brique", (0.9, 2.3, 0.9), (0, H + montee + 0.6, cz))
    m.boite("brique", (1.0, 0.12, 1.0), (0, H + montee + 1.62, cz))
    m.boite("fondation", (1.1, 0.16, 1.1), (0, H + montee + 1.78, cz))
    flancs(m, L, P, H, etages, haut_etage)
    trottoir(m, L, prof, rng)
    # Petit porche à toit en appentis, poteaux blancs, rambarde à balustres (les poteaux sont dans POTEAUX_PORCHE).
    zp = 1.8
    for px in (-3.2, 0.3):
        poteau(m, px, zp, 3.0)
    y_w, y_s, zs = 3.75, 3.1, zp + 0.35
    a = math.atan2(y_w - y_s, zs)
    ln = math.hypot(zs, y_w - y_s)
    cxp, wp = -1.45, 4.1
    m.boite("toit", (wp, 0.1, ln + 0.1), (cxp, (y_w + y_s) / 2 + 0.05, zs / 2), (math.degrees(a), 0, 0))
    m.boite("corniche", (wp, 0.16, 0.1), (cxp, y_s - 0.02, zs + 0.02))
    m.boite("poteau", (wp - 0.2, 0.2, 0.2), (cxp, 3.08, zp))
    m.boite("corniche", (wp, 0.16, 0.16), (cxp, y_w - 0.1, 0.0))
    for x0, x1 in ((-3.2, -1.95), (-0.65, 0.3)):
        xm = (x0 + x1) / 2
        m.boite("poteau", (x1 - x0, 0.09, 0.09), (xm, 1.05, zp))
        m.boite("poteau", (x1 - x0, 0.07, 0.07), (xm, 0.35, zp))
        nb = int((x1 - x0) / 0.16)
        for i in range(nb + 1):
            m.boite("poteau", (0.05, 0.62, 0.05), (x0 + i * (x1 - x0) / nb, 0.7, zp))
    return m


# --------------------------------------------------------------------------
# Grange rouge (ep01-1877-grange-rouge-boeufs.png) : planches verticales, fronton central, large porte coulissante,
# annexe à toit en appentis. Repère : centre de l'emprise, façade côté +z (le jeu tourne le groupe de 180°).
# --------------------------------------------------------------------------

def planches_verticales(m, largeur, y0, haut_fn, ouvertures=(), pas=0.28, ep=0.07):
    """Bardage vertical (planches + couvre-joints) sur le plan z = 0, +z vers l'extérieur."""
    n = int(round(largeur / pas))
    pas = largeur / n
    for i in range(n):
        xa = -largeur / 2 + i * pas
        xb = xa + pas
        xc = (xa + xb) / 2
        segs = [(y0, haut_fn(xc))]
        for ox, oy, ow, oh in ouvertures:
            if xb > ox - ow / 2 and xa < ox + ow / 2:
                lo, hi = oy - oh / 2, oy + oh / 2
                nouv = []
                for a, b in segs:
                    if hi <= a or lo >= b:
                        nouv.append((a, b))
                        continue
                    if lo > a:
                        nouv.append((a, lo))
                    if hi < b:
                        nouv.append((hi, b))
                segs = nouv
        for a, b in segs:
            if b - a > 0.05:
                m.boite("mur", (pas - 0.02, b - a, ep), (xc, (a + b) / 2, -ep / 2 + 0.01))
                m.boite("mur", (0.06, b - a, ep + 0.03), (xb, (a + b) / 2, -ep / 2 + 0.025))


def grange(W, D, H):
    m = Maillage()
    pente = math.radians(38)
    montee = W / 2 * math.tan(pente)
    m.cadre((0, 0, 0))
    m.boite("fondation", (W + 0.2, 0.4, D + 0.2), (0, 0.2, 0))
    m.boite("mur", (W - 0.2, H - 0.4, D - 0.2), (0, 0.4 + (H - 0.4) / 2, 0))
    m.prisme("mur", W - 0.2, montee, D - 0.2, (0, H, 0))
    pignon = lambda x: H + montee * (1 - 2 * abs(x) / W) - 0.12
    mur_plat = lambda x: H - 0.1
    # Façade : porte coulissante à deux vantaux sous un rail, cadre blanc.
    m.cadre((0, 0, D / 2))
    ph = 3.3
    planches_verticales(m, W, 0.4, pignon, [(0, 0.4 + ph / 2 + 0.1, 3.5, ph + 0.1)])
    for s in (-1, 1):
        m.boite("corniche", (0.22, ph + 0.2, 0.16), (s * 1.81, 0.4 + ph / 2 + 0.1, 0.0))
        cx = s * 0.85
        m.boite("mur", (1.66, ph, 0.06), (cx, 0.4 + ph / 2, -0.05))
        for yy in (0.55, 1.85, 3.15):
            m.boite("corniche", (1.66, 0.12, 0.05), (cx, yy, -0.0))
        for xx in (-0.78, 0.78):
            m.boite("corniche", (0.12, ph, 0.05), (cx + xx, 0.4 + ph / 2, -0.0))
        for yy in (1.2, 2.5):
            m.boite("corniche", (0.1, math.hypot(1.54, 1.3), 0.05), (cx, yy, -0.0), (0, 0, -51 * s))
    m.boite("corniche", (4.2, 0.3, 0.2), (0, 3.9, 0.03))
    m.boite("corniche", (4.6, 0.1, 0.3), (0, 4.09, 0.05))
    # Fronton central : fenêtre de grenier et fer à cheval.
    tw = 4.0
    yt = H + montee + 1.6
    m.boite("corniche", (tw + 0.3, 0.18, 0.5), (0, H - 0.09, 0.0))
    m.cadre((0, 0, D / 2 + 0.35))
    m.boite("mur", (tw, yt - H, 0.4), (0, (H + yt) / 2, -0.3))
    planches_verticales(m, tw, H, lambda x: yt, [(0, H + 1.6, 1.1, 1.3)])
    fenetre(m, 0, H + 1.6, 0.9, 1.2, volets=True, grille=(2, 3))
    m.boite("corniche", (tw + 0.3, 0.22, 0.6), (0, yt + 0.11, -0.1))
    m.prisme("toit", tw + 0.3, 0.9, 0.7, (0, yt + 0.22, -0.1))
    yc, r = H + 3.2, 0.8
    n = 9
    for i in range(n):
        th = -60 + 300 * i / (n - 1)
        a = math.radians(th)
        m.boite("embleme", (0.16, 0.46, 0.05), (r * math.cos(a), yc + r * math.sin(a), 0.03), (0, 0, th))
    # Flanc gauche (fenêtres de grenier), arrière, flanc droit (caché par l'annexe).
    m.cadre((-W / 2, 0, 0), -90)
    o = [(fx, 2.7, 1.0, 1.1) for fx in (-2.5, 2.5)]
    for fx in (-2.5, 2.5):
        fenetre(m, fx, 2.7, 0.8, 0.9, volets=True, grille=(2, 2))
    planches_verticales(m, D, 0.4, mur_plat, o)
    m.cadre((W / 2, 0, 0), 90)
    planches_verticales(m, D, 0.4, mur_plat)
    m.cadre((0, 0, -D / 2), 180)
    planches_verticales(m, W, 0.4, pignon)
    m.cadre((0, 0, 0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("corniche", (0.2, H - 0.4, 0.2), (sx * W / 2, 0.4 + (H - 0.4) / 2, sz * D / 2))
    toit2(m, W, D, H, pente, 0.0, deb=0.45)
    # Annexe à toit en appentis, côté +x, en retrait de la façade.
    wx0, wl = W / 2, 3.4
    wzf, wzb = D / 2 - 0.8, D / 2 - 6.8
    wd, wzc = wzf - wzb, (wzf + wzb) / 2
    h0, h1 = 3.3, 2.6
    m.boite("mur", (wl - 0.1, h1 - 0.1, wd - 0.2), (wx0 + wl / 2, (h1 - 0.1) / 2, wzc))
    m.cadre((wx0 + wl / 2, 0, wzf), 0)
    ouv_a = [(0.5, 1.35, 1.38, 2.5)]
    pw = porte(m, 0.5)
    planches_verticales(m, wl, 0.0, lambda x: h0 + (h1 - h0) * (x + wl / 2) / wl - 0.08, ouv_a)
    m.cadre((wx0 + wl / 2, 0, wzb), 180)
    planches_verticales(m, wl, 0.0, lambda x: h0 + (h1 - h0) * (wl / 2 - x) / wl - 0.08)
    m.cadre((wx0 + wl, 0, wzc), 90)
    planches_verticales(m, wd, 0.0, lambda x: h1 - 0.08)
    m.cadre((0, 0, 0))
    a = math.atan2(h0 - h1, wl + 0.3)
    ln = math.hypot(wl + 0.3, h0 - h1)
    m.boite("toit", (ln, 0.1, wd + 0.5), (wx0 + (wl + 0.3) / 2, (h0 + h1) / 2 + 0.05, wzc), (0, 0, -math.degrees(a)))
    m.boite("corniche", (0.12, 0.2, wd + 0.5), (wx0 + wl + 0.3, h1 - 0.02, wzc))
    # Barre d'attache devant la porte.
    for sx in (-1, 1):
        m.boite("poteau", (0.16, 1.0, 0.16), (sx * 1.6, 0.5, D / 2 + 2.8))
    m.boite("poteau", (3.5, 0.14, 0.14), (0, 0.95, D / 2 + 2.8))
    return m


# --------------------------------------------------------------------------
# Puits de la place (ep01-1881-puits-place-du-village.png) : margelle de briques sous une pergola de bois à
# contrefiches en Y et lattes, treuil à manivelle, pavage de galets. Repère : centre du puits.
# --------------------------------------------------------------------------

def puits():
    m = Maillage()
    rng = random.Random(1881)
    m.cadre((0, 0, 0))
    m.cylindre("joint", 3.6, 3.6, 0.03, (0, 0.015, 0), n=28)  # fond sombre : les joints entre les galets
    placed = []
    for _ in range(6000):
        if len(placed) >= 150:
            break
        r = rng.uniform(0.26, 0.46)
        a = rng.uniform(0, math.tau)
        d = math.sqrt(rng.uniform(0, 1)) * 3.4
        x, z = d * math.cos(a), d * math.sin(a)
        if math.hypot(x, z) < 1.1 + r * 0.6 or any(math.hypot(x - px, z - pz) < r + pr + 0.02 for px, pz, pr in placed):
            continue
        placed.append((x, z, r))
        m.cylindre("pave", r, r * 0.94, 0.07 + rng.uniform(0, 0.04), (x, 0.04, z), n=7, rot=(0, rng.uniform(0, 360), 0))
    # Margelle : 6 rangs de briques en appareil, chapeau de pierre, eau sombre au fond.
    n = 14
    for row in range(6):
        for i in range(n):
            th = 360 * (i + 0.5 * (row % 2)) / n
            a = math.radians(th)
            m.boite("brique", (2 * math.pi * 0.83 / n * 1.08, 0.145, 0.28), (0.83 * math.cos(a), 0.075 + row * 0.15, 0.83 * math.sin(a)),
                    (0, -(th + 90), 0))
    for i in range(n):  # doublure intérieure : pas de jour entre les briques
        th = 360 * i / n
        a = math.radians(th)
        m.boite("brique", (2 * math.pi * 0.76 / n * 1.12, 0.9, 0.2), (0.76 * math.cos(a), 0.45, 0.76 * math.sin(a)), (0, -(th + 90), 0))
    for i in range(n):
        th = 360 * i / n
        a = math.radians(th)
        m.boite("fondation", (2 * math.pi * 0.86 / n * 0.99, 0.1, 0.4), (0.86 * math.cos(a), 0.95, 0.86 * math.sin(a)), (0, -(th + 90), 0))
    m.cylindre("vitre", 0.7, 0.7, 0.02, (0, 0.55, 0), n=14)
    # Pergola : 4 poteaux, deux poutres, lattes, contrefiches en Y dans les deux sens.
    hp = 2.9
    for sx in (-1, 1):
        for sz in (-1, 1):
            px, pz = sx * 1.6, sz * 1.6
            m.boite("poteau", (0.14, hp, 0.14), (px, hp / 2, pz))
            for s2 in (-1, 1):
                m.boite("poteau", (0.1, 0.95, 0.1), (px + s2 * 0.42, hp - 0.42, pz), (0, 0, -45 * s2))
                m.boite("poteau", (0.1, 0.95, 0.1), (px, hp - 0.42, pz + s2 * 0.42), (45 * s2, 0, 0))
        m.boite("poteau", (3.8, 0.18, 0.14), (0, hp + 0.09, sx * 1.6))
    nl = 11
    for i in range(nl):
        m.boite("planches", (0.1, 0.07, 3.8), (-1.75 + i * 3.5 / (nl - 1), hp + 0.215, 0), (0, rng.uniform(-1.0, 1.0), 0))
    # Treuil : deux montants, axe, tambour, manivelle, corde et seau.
    for sx in (-1, 1):
        m.boite("poteau", (0.12, 2.2, 0.12), (sx * 1.25, 1.1, 0))
    m.cylindre("bois", 0.07, 0.07, 2.8, (0, 2.0, 0), n=8, rot=(0, 0, 90))
    m.cylindre("bois", 0.15, 0.15, 0.8, (0, 2.0, 0), n=10, rot=(0, 0, 90))
    m.boite("poteau", (0.06, 0.5, 0.06), (1.5, 1.78, 0))
    m.boite("poteau", (0.32, 0.06, 0.06), (1.62, 1.55, 0))
    m.boite("boiserie", (0.02, 0.85, 0.02), (0, 1.5, 0))
    m.cylindre("bois", 0.17, 0.14, 0.3, (0, 1.02, 0), n=10)
    return m


# --------------------------------------------------------------------------
# Maison de Tante Polly (references/concept/gameplay-imagine.jpg) : pignon asymétrique (faîte décalé vers le chemin,
# toit « cassé » côté jardin), véranda sur toute la façade dont le toit prolonge celui de la maison, volets à panneaux.
# Repère : centre de la maison, façade (véranda) vers +x, pignon visible vers +z. Dimensions LUES dans cour_polly.gd.
# Matériaux : palette « maison » de cour_polly.gd (_palette_polly) ; « fin » = petits bois, sans trait d'encre.
# --------------------------------------------------------------------------

def lire_polly():
    src = open(os.path.join(RACINE, "game", "scripts", "cour_polly.gd"), encoding="utf-8").read()
    return [float(re.search(r"const %s := ([-\d.]+)" % n, src).group(1))
            for n in ("MAISON_LARGEUR", "MAISON_LONGUEUR", "Z_PERRON", "VERANDA_PROFONDEUR")] \
        + [[float(v) for v in re.search(r"const VERANDA_POTEAUX := \[([^\]]*)\]", src).group(1).split(",")]]


def extrusion(m, mat, poly, z0, z1):
    """Volume CONVEXE : polygone (x, y) étiré de z0 à z1."""
    n = len(poly)
    pts = [(x, y, z0) for x, y in poly] + [(x, y, z1) for x, y in poly]
    m._ajouter(mat, pts, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])


def clins(m, y0, y1, bornes, ouvertures, rng, pas=0.25):
    """Planches à clins sur le plan z = 0. bornes(y) -> (gauche, droite) : les bouts suivent la pente du toit."""
    # Pas fixe : le trait dessiné par le shader (pas_motif = 0,25) tombe juste au bas de chaque planche.
    for i in range(int(math.ceil((y1 - y0) / pas - 0.05))):
        ya, yb = y0 + i * pas, min(y0 + (i + 1) * pas, y1)
        ga, da = bornes(ya)
        gb, db = bornes(yb)
        segs = [((ga, gb), (da, db))]
        for ox, oy, ow, oh in ouvertures:
            if oy - oh / 2 < yb - 0.02 and oy + oh / 2 > ya + 0.02:
                lo, hi = ox - ow / 2, ox + ow / 2
                # Le reste de la planche au-dessus ou au-dessous du cadre (sinon un trou).
                for y0r, y1r in ((ya, oy - oh / 2), (oy + oh / 2, yb)):
                    if y1r - y0r > 0.01:
                        m.boite("mur", (ow, y1r - y0r + 0.04, EP), (ox, (y0r + y1r) / 2, -EP / 2 + 0.012))
                nouv = []
                for g, d in segs:
                    if hi <= min(g) or lo >= max(d):
                        nouv.append((g, d))
                        continue
                    if lo > max(g):
                        nouv.append((g, (lo, lo)))
                    if hi < min(d):
                        nouv.append(((hi, hi), d))
                segs = nouv
        # Une longue planche est faite de deux bouts : le joint se voit un peu, jamais aligné avec celui du dessus.
        morceaux = []
        for g, d in segs:
            if d[0] - g[0] > 3.2:
                j = g[0] + (d[0] - g[0]) * rng.uniform(0.3, 0.7)
                morceaux += [(g, (j - 0.006, j - 0.006)), ((j + 0.006, j + 0.006), d)]
            else:
                morceaux.append((g, d))
        for g, d in morceaux:
            if d[0] - g[0] < 0.03:
                continue
            # Le bas de la planche avance de 3,5 cm sur celle du dessous.
            av = 0.035 + rng.uniform(-0.006, 0.006)
            m._ajouter("mur", [(g[0], ya - 0.02, av), (d[0], ya - 0.02, av), (d[1], yb, 0.0), (g[1], yb, 0.0),
                               (g[0], ya - 0.02, -EP), (d[0], ya - 0.02, -EP), (d[1], yb, -EP), (g[1], yb, -EP)],
                       [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (3, 2, 6, 7), (0, 3, 7, 4), (1, 2, 6, 5)])


def pan(m, haut, bas, z0, z1, rng, rang=0.34, rive=True):
    """Pan de toit de haut (x, y) à bas (x, y) : support + rangs de bardeaux de longueurs inégales + planches de rive."""
    h, b = Vector((haut[0], haut[1], 0)), Vector((bas[0], bas[1], 0))
    s = 1 if b.x > h.x else -1
    lon = (b - h).length
    d = (b - h) / lon
    nrm = Vector((-d.y, d.x, 0)) * s
    rz = math.degrees(math.atan2(d.y * s, d.x * s))
    c = (h + b) / 2 + nrm * 0.05
    m.boite("toit", (lon, 0.10, z1 - z0), (c.x, c.y, (z0 + z1) / 2), (0, 0, rz))
    n = max(2, int(round(lon / rang)))
    r = lon / n
    for i in range(n):
        z = z0
        while z < z1 - 0.01:
            lz = min(rng.uniform(0.9, 2.6), z1 - z)
            if z1 - z - lz < 0.4:
                lz = z1 - z
            p = h + d * ((i + 0.5) * r + 0.02 + rng.uniform(-0.012, 0.012)) + nrm * (0.125 + rng.uniform(-0.006, 0.006))
            m.boite("toit_clair" if rng.random() < 0.22 else "toit", (r * 1.12, 0.045, lz - 0.012), (p.x, p.y, z + lz / 2),
                    (0, 0, rz + s * 4.5))
            z += lz
    if rive:
        for zz in (z0 + 0.03, z1 - 0.03):
            c = (h + b) / 2 - nrm * 0.06
            m.boite("cadre", (lon + 0.02, 0.22, 0.09), (c.x, c.y, zz), (0, 0, rz))
    # Planche d'égout au bas du pan.
    c = b - nrm * 0.03
    m.boite("cadre", (0.06, 0.17, z1 - z0), (c.x, c.y, (z0 + z1) / 2))


def fenetre_polly(m, cx, cy, w, h, volets=True, grille=(3, 4), seul=0):
    """Cadre plat, corniche, appui, petits bois fins, volets pleins à deux panneaux. seul = -1 / 1 : un seul volet."""
    e = 0.10
    for s in (-1, 1):
        m.boite("cadre", (e, h + 2 * e, 0.15), (cx + s * (w / 2 + e / 2), cy, 0.0))
        m.boite("cadre", (w, e, 0.15), (cx, cy + s * (h / 2 + e / 2), 0.0))
    if volets:
        m.boite("cadre", (w + 0.42, 0.09, 0.2), (cx, cy + h / 2 + e + 0.045, 0.01))
    m.boite("cadre", (w + 0.34, 0.07, 0.2), (cx, cy - h / 2 - e - 0.03, 0.02))
    m.plan("vitre", w, h, (cx, cy, -EP + 0.03))
    cols, rows = grille
    for i in range(1, cols):
        m.boite("fin", (0.028, h, 0.03), (cx - w / 2 + i * w / cols, cy, -EP + 0.055))
    for j in range(1, rows):
        m.boite("fin", (w, 0.06 if j == rows // 2 else 0.028, 0.035), (cx, cy - h / 2 + j * h / rows, -EP + 0.055))
    if volets:
        lv, hv = w * 0.60, h + 0.2
        for s in ((-1, 1) if seul == 0 else (seul,)):
            x = cx + s * (w / 2 + e + lv / 2 - 0.01)
            m.boite("volet", (lv, hv, 0.05), (x, cy, 0.055))
            for k in (-1, 1):
                m.boite("volet", (0.075, hv, 0.035), (x + k * (lv / 2 - 0.0375), cy, 0.09))
            for yy in (-hv / 2 + 0.05, 0.0, hv / 2 - 0.05):
                m.boite("volet", (lv - 0.15, 0.10, 0.035), (x, cy + yy, 0.09))
            for bloc in (-1, 1):
                for k in range(5):
                    yy = cy + bloc * hv / 4 + (k - 2) * (hv / 2 - 0.16) / 5
                    m.boite("volet_fin", (lv - 0.16, 0.035, 0.02), (x, yy, 0.086))
    return (cx, cy, w + 2 * e - 0.04, h + 2 * e - 0.04)


def maison_polly():
    W, D, zp, prof, poteaux = lire_polly()
    m = Maillage()
    rng = random.Random(1876)
    B = 0.5                                   # dessus du socle
    xg, xd = -W / 2, W / 2
    # Profil du pignon, mesuré sur l'image : égout du jardin, cassure, faîte, égout de la façade.
    eg, cas, fa, ed = (xg, 3.05), (-1.6, 3.76), (0.42, 5.82), (xd, 3.5)

    def gauche(y):
        if y <= eg[1]:
            return xg
        if y <= cas[1]:
            return eg[0] + (y - eg[1]) * (cas[0] - eg[0]) / (cas[1] - eg[1])
        return cas[0] + (y - cas[1]) * (fa[0] - cas[0]) / (fa[1] - cas[1])

    def droite(y):
        return xd if y <= ed[1] else ed[0] + (y - ed[1]) * (fa[0] - ed[0]) / (fa[1] - ed[1])

    m.boite("socle", (W + 0.1, B, D + 0.1), (0, B / 2, 0))
    k = EP
    extrusion(m, "mur", [(xg + k, B), (cas[0], B), (cas[0], cas[1] - 0.03), (xg + k, eg[1] - 0.0)], -D / 2 + k, D / 2 - k)
    extrusion(m, "mur", [(cas[0], B), (xd - k, B), (xd - k, ed[1]), (fa[0], fa[1] - 0.05), (cas[0], cas[1] - 0.03)], -D / 2 + k, D / 2 - k)

    # Pignon côté rue (+z) : petite fenêtre près de l'angle, grande à volets, lucarne sous le faîte.
    m.cadre((0, 0, D / 2))
    o = [fenetre_polly(m, -1.72, 1.92, 0.42, 0.84, volets=False, grille=(3, 4)),
         fenetre_polly(m, 0.68, 2.0, 0.64, 1.08),
         fenetre_polly(m, fa[0] + 0.14, 4.52, 0.40, 0.66, volets=False, grille=(3, 4))]
    clins(m, B, fa[1] - 0.12, lambda y: (gauche(y), droite(y)), o, rng)
    # Pignon côté fleuve (repère retourné : la gauche devient la droite).
    m.cadre((0, 0, -D / 2), 180)
    o = [fenetre_polly(m, 0.6, 2.0, 0.64, 1.08), fenetre_polly(m, -fa[0], 4.52, 0.40, 0.66, volets=False)]
    clins(m, B, fa[1] - 0.12, lambda y: (-droite(y), -gauche(y)), o, rng)
    # Arrière (jardin).
    m.cadre((xg, 0, 0), -90)
    o = [fenetre_polly(m, x, 1.8, 0.64, 1.0) for x in (-2.6, 2.4)]
    clins(m, B, eg[1], lambda y: (-D / 2, D / 2), o, rng)
    # Façade sous la véranda. Dans ce repère, x local = -z : fenêtre, porte, fenêtre en s'éloignant de la rue.
    m.cadre((xd, 0, 0), 90)
    o = [fenetre_polly(m, -3.15, 1.78, 0.68, 1.16), fenetre_polly(m, 1.55, 1.78, 0.68, 1.16), fenetre_polly(m, 3.75, 1.78, 0.68, 1.16, seul=1)]
    xp, lp, hp = -0.75, 0.95, 1.95
    for s in (-1, 1):
        m.boite("cadre", (0.13, hp + 0.13, 0.16), (xp + s * (lp / 2 + 0.065), B + (hp + 0.13) / 2, 0.0))
    m.boite("cadre", (lp, 0.13, 0.16), (xp, B + hp + 0.065, 0.0))
    m.boite("cadre", (lp + 0.44, 0.08, 0.22), (xp, B + hp + 0.17, 0.02))
    m.boite("volet", (lp, hp, 0.05), (xp, B + hp / 2, -0.05))
    for s in (-1, 1):
        m.boite("volet", (0.30, 1.0, 0.035), (xp + s * 0.2, B + 1.28, -0.015))
        m.boite("volet", (0.30, 0.5, 0.035), (xp + s * 0.2, B + 0.42, -0.015))
    m.boite("ferrure", (0.06, 0.06, 0.07), (xp + 0.39, B + 0.92, 0.0))
    o.append((xp, B + (hp + 0.13) / 2, lp + 0.22, hp + 0.13))
    clins(m, B, ed[1], lambda y: (-D / 2, D / 2), o, rng)
    m.cadre((0, 0, 0))

    # Planches d'angle.
    for sz in (-1, 1):
        for x, y in ((xg, eg[1]), (xd, ed[1])):
            m.boite("cadre", (0.24, y - B, 0.24), (x + (0.06 if x < 0 else -0.06), (y + B) / 2, sz * (D / 2 - 0.05)))

    # Toits. Débord de 35 cm sur les pignons ; le pan de la façade s'arrête juste au-dessus du toit de la véranda.
    zd = D / 2 + 0.35
    pente_v = math.tan(math.radians(17))
    xf = xd + prof
    ht = 0.07  # les pans reposent un peu au-dessus des murs
    pan(m, (fa[0], fa[1] + ht), (xd + 0.16, ed[1] + ht - 0.16 * (fa[1] - ed[1]) / (ed[0] - fa[0]) + 0.04), -zd, zd, rng)
    pan(m, (fa[0], fa[1] + ht), (cas[0] - 0.05, cas[1] + ht - 0.02), -zd, zd, rng)
    pan(m, (cas[0], cas[1] + ht), (xg - 0.35, eg[1] + ht - 0.35 * (cas[1] - eg[1]) / (cas[0] - eg[0])), -zd, zd, rng)
    m.boite("toit", (0.24, 0.07, 2 * zd), (fa[0] + 0.07, fa[1] + ht + 0.17, 0), (0, 0, -42))
    m.boite("toit", (0.24, 0.07, 2 * zd), (fa[0] - 0.07, fa[1] + ht + 0.17, 0), (0, 0, 45))
    yv = ed[1] - 0.10
    yb = yv - (prof + 0.32) * pente_v
    pan(m, (xd - 0.02, yv), (xf + 0.30, yb), -D / 2 - 0.12, D / 2 + 0.12, rng, rang=0.30)

    # Véranda : plancher sur jupe de planches, poteaux carrés, poutre, triangles de planches aux deux bouts.
    m.boite("plancher", (prof + 0.06, 0.09, D), (xd + prof / 2, B - 0.045, 0))
    m.boite("socle", (prof - 0.12, B - 0.09, D - 0.12), (xd + prof / 2, (B - 0.09) / 2, 0))
    m.boite("plancher", (0.05, 0.20, D), (xf - 0.0, B - 0.19, 0))
    for sz in (-1, 1):
        m.boite("plancher", (prof, 0.20, 0.05), (xd + prof / 2, B - 0.19, sz * D / 2))
    xpo = xf - 0.12
    y_pout = yv - (xpo - xd) * pente_v - 0.10     # dessus de la poutre
    for z in poteaux:
        m.boite("cadre", (0.21, y_pout - B - 0.1, 0.21), (xpo, (y_pout + B - 0.1) / 2, z))
        m.boite("cadre", (0.27, 0.10, 0.27), (xpo, B + 0.05, z))
    m.boite("cadre", (0.16, 0.24, D), (xpo, y_pout - 0.12, 0))
    for sz in (-1, 1):
        z = sz * (D / 2 - 0.12)
        m.boite("cadre", (prof - 0.1, 0.16, 0.14), (xd + prof / 2, y_pout - 0.16, z))
        extrusion(m, "mur", [(xd, y_pout - 0.1), (xpo, y_pout - 0.1), (xpo, y_pout), (xd, yv - 0.04)], z - 0.04, z + 0.04)
    # Rambardes à barreaux, sauf devant les marches.
    def rambarde(a, b):
        ax, az = a
        bx, bz = b
        lon = math.hypot(bx - ax, bz - az)
        ry = 0 if abs(bx - ax) > abs(bz - az) else 90
        c = ((ax + bx) / 2, (az + bz) / 2)
        m.boite("cadre", (lon, 0.08, 0.12), (c[0], B + 0.82, c[1]), (0, ry, 0))
        m.boite("cadre", (lon, 0.07, 0.09), (c[0], B + 0.14, c[1]), (0, ry, 0))
        nb = max(2, int(round(lon / 0.2)))
        for i in range(1, nb):
            t = i / nb
            m.boite("barreau", (0.055, 0.64, 0.055), (ax + (bx - ax) * t, B + 0.48, az + (bz - az) * t))
    for a, b in zip(poteaux, poteaux[1:]):
        if not (min(a, b) < zp < max(a, b)):
            rambarde((xpo, a), (xpo, b))
    for z in (poteaux[0], poteaux[-1]):
        rambarde((xd, z), (xpo, z))
    # Marches (la rampe invisible est dans cour_polly.gd).
    m.boite("plancher", (0.3, 0.33, 1.4), (xf + 0.15, 0.165, zp))
    m.boite("plancher", (0.3, 0.16, 1.4), (xf + 0.45, 0.08, zp))

    # Cheminée de brique à cheval sur le faîte, côté fleuve, et sa couronne.
    cz = -D / 2 + 1.3
    m.boite("brique", (0.78, 2.2, 0.78), (fa[0] + 0.1, fa[1] + 0.0, cz))
    m.boite("brique", (0.90, 0.10, 0.90), (fa[0] + 0.1, fa[1] + 0.98, cz))
    m.boite("brique", (1.0, 0.18, 1.0), (fa[0] + 0.1, fa[1] + 1.12, cz))
    m.boite("ferrure", (0.5, 0.05, 0.5), (fa[0] + 0.1, fa[1] + 1.22, cz))
    # Tonneau d'eau de pluie à l'angle de la véranda.
    tx, tz = xd + 0.42, D / 2 + 0.42
    for y0, r0, r1 in ((0.0, 0.27, 0.33), (0.21, 0.33, 0.35), (0.42, 0.35, 0.33), (0.63, 0.33, 0.27)):
        m.cylindre("plancher", r0, r1, 0.21, (tx, y0 + 0.105, tz), n=12)
    for y in (0.14, 0.70):
        m.cylindre("ferrure", 0.335, 0.335, 0.05, (tx, y, tz), n=12)
    return m


def lire_grange():
    """Dimensions de la grange : la constante GRANGE de village.gd."""
    src = open(os.path.join(RACINE, "game", "scripts", "village.gd"), encoding="utf-8").read()
    d = dict(re.findall(r"(\w) = ([-\d.]+)", re.search(r"const GRANGE := \{([^}]*)\}", src).group(1)))
    return float(d["W"]), float(d["D"]), float(d["H"])


def exporter(id_, m):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = m.objets()
    tri = sum(len(o.data.polygons) * 2 for o in objs)
    print("DEVANTURE", id_, "objets", len(objs), "~triangles", tri)
    os.makedirs(dossier, exist_ok=True)
    chemin = os.path.join(dossier, id_ + ".glb")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format='GLB', export_materials='NONE', export_extras=False)
    return chemin


# Liste des travaux : (id, largeur pour l'aperçu, fonction qui fabrique le Maillage).
travaux = [(l["id"], l["L"], (lambda l=l: batiment(l))) for l in lire_lieux()]
gw, gd, gh = lire_grange()
travaux.append(("grange", gw, lambda: grange(gw, gd, gh)))
travaux.append(("puits", 4.0, puits))
travaux.append(("maison_polly", 10.0, maison_polly))
travaux = [t for t in travaux if not ids_voulus or t[0] in ids_voulus]
for id_, _, fabrique in travaux:
    bpy.ops.wm.read_factory_settings(use_empty=True)  # (le Maillage crée ses objets au moment de l'export)
    exporter(id_, fabrique())

if apercu:
    # Planche de contrôle : chaque bâtiment vu de la rue, en couleurs par matériau (Workbench).
    couleurs = {"mur": (0.78, 0.66, 0.45), "corniche": (0.92, 0.88, 0.76), "volet": (0.35, 0.55, 0.35), "poteau": (0.85, 0.78, 0.6),
                "toit": (0.45, 0.43, 0.5), "store": (0.55, 0.6, 0.74), "panneau": (0.95, 0.9, 0.78), "vitre": (0.2, 0.25, 0.32),
                "boiserie": (0.3, 0.22, 0.16), "porte": (0.45, 0.28, 0.18), "brique": (0.6, 0.25, 0.2), "fondation": (0.55, 0.52, 0.48),
                "plancher": (0.55, 0.42, 0.28), "planches": (0.5, 0.38, 0.25), "pave": (0.5, 0.5, 0.52), "bois": (0.5, 0.36, 0.22),
                "embleme": (0.2, 0.3, 0.55), "cadre": (0.8, 0.8, 0.76), "fin": (0.8, 0.8, 0.78), "barreau": (0.85, 0.85, 0.8), "toit_clair": (0.62, 0.5, 0.4),
                "socle": (0.4, 0.3, 0.25), "volet_fin": (0.3, 0.3, 0.2), "ferrure": (0.2, 0.2, 0.2)}
    os.makedirs(apercu, exist_ok=True)
    for id_, largeur, _ in travaux:
        lieu = {"id": id_, "L": largeur}
        bpy.ops.wm.read_factory_settings(use_empty=True)
        sc = bpy.context.scene
        bpy.ops.import_scene.gltf(filepath=os.path.join(dossier, lieu["id"] + ".glb"))
        for o in sc.objects:
            if o.type == 'MESH':
                mat = bpy.data.materials.new(o.name)
                mat.diffuse_color = (*couleurs.get(o.name.split(".")[0], (0.5, 0.5, 0.5)), 1)
                o.data.materials.append(mat)
        sol = bpy.data.objects.new("sol", bpy.data.meshes.new("sol"))
        sol.data.from_pydata([(-60, -60, -0.01), (60, -60, -0.01), (60, 60, -0.01), (-60, 60, -0.01)], [], [(0, 1, 2, 3)])
        sc.collection.objects.link(sol)
        d = max(lieu["L"] * 2.0, 20)
        for nom, pos, rot in (("rue", (lieu["L"] * 0.1, -d, 3.2), (86, 0, 0)), ("ang", (d * 0.7, -d * 0.8, 6.5), (74, 0, 40))):
            cam = bpy.data.objects.new(nom, bpy.data.cameras.new(nom))
            sc.collection.objects.link(cam)
            cam.location = pos
            cam.rotation_euler = tuple(math.radians(r) for r in rot)
            cam.data.lens = 30
            sc.camera = cam
            sc.render.engine = 'BLENDER_WORKBENCH'
            sc.display.shading.light = 'STUDIO'
            sc.display.shading.color_type = 'MATERIAL'
            sc.display.render_aa = '8'
            sc.render.resolution_x, sc.render.resolution_y = 1200, 700
            sc.render.filepath = os.path.join(apercu, "%s_%s.png" % (lieu["id"], nom))
            bpy.ops.render.render(write_still=True)
