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
    if lieu["id"] == "banque":
        return banque(lieu["L"], lieu["P"])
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


def ouverture_arc(m, cx, y0, w, h, porte=False, cols=2, rangs=4, pointe=False):
    """Fenêtre (ou porte vitrée) à linteau cintré, posée à y0. Rend l'ouverture pour clins()."""
    e, r, n = 0.12, w * (0.62 if pointe else 0.32), 8
    ys = y0 + h - r
    haut = y0 + h + e
    for s in (-1, 1):
        m.boite("cadre", (e, haut - y0, 0.16), (cx + s * (w / 2 + e / 2), (haut + y0) / 2, 0.0))
    arc = [(cx - w / 2 + w * i / n, ys + r * ((1 - abs(2 * i / n - 1) ** 1.4) if pointe else math.sin(math.pi * i / n) ** 0.8)) for i in range(n + 1)]
    for a, b in zip(arc, arc[1:]):
        extrusion(m, "cadre", [a, b, (b[0], haut), (a[0], haut)], -0.09, 0.08)
    m.boite("cadre", (w + 0.5, 0.09, 0.24), (cx, haut + 0.04, 0.02))
    m.boite("vitre", (w, h, 0.02), (cx, y0 + h / 2, -EP + 0.02))
    for i in range(1, cols):
        m.boite("fin", (0.06 if cols == 2 else 0.035, h, 0.04), (cx - w / 2 + i * w / cols, y0 + h / 2, -EP + 0.055))
    for j in range(1, rangs):
        m.boite("fin", (w, 0.035, 0.035), (cx, y0 + j * h / rangs, -EP + 0.055))
    if porte:
        m.boite("porte", (w, 0.62, 0.05), (cx, y0 + 0.31, -0.045))
        for s in (-1, 1):
            m.boite("porte", (w * 0.34, 0.4, 0.03), (cx + s * w / 4, y0 + 0.32, -0.01))
    else:
        m.boite("cadre", (w + 0.44, 0.09, 0.24), (cx, y0 - 0.045, 0.03))
        haut_o = haut - y0 + 0.06
        return (cx, y0 - 0.06 + haut_o / 2, w + 2 * e - 0.04, haut_o)
    return (cx, (y0 + haut) / 2, w + 2 * e - 0.04, haut - y0)


def planches_vert(m, y0, bornes_haut, x0, x1, ouvertures, pas=0.24):
    """Planches verticales à couvre-joints, coupées en haut par bornes_haut(x)."""
    n = int(round((x1 - x0) / pas))
    p = (x1 - x0) / n
    for i in range(n):
        a, b = x0 + i * p, x0 + (i + 1) * p
        morceaux = [(y0, None)]
        for ox, oy, ow, oh in sorted(ouvertures, key=lambda o: o[1]):
            if ox - ow / 2 < b - 0.01 and ox + ow / 2 > a + 0.01:
                morceaux[-1:] = [(morceaux[-1][0], oy - oh / 2), (oy + oh / 2, None)]
        for bas, ht in morceaux:
            ha, hb = (bornes_haut(a), bornes_haut(b)) if ht is None else (ht, ht)
            if min(ha, hb) - bas > 0.02:
                extrusion(m, "mur_vertical", [(a + 0.008, bas), (b - 0.008, bas), (b - 0.008, hb), (a + 0.008, ha)], -EP, 0.0)
                extrusion(m, "mur_vertical", [(a - 0.022, bas), (a + 0.022, bas), (a + 0.022, ha), (a - 0.022, ha)], -0.01, 0.025)
                extrusion(m, "joint", [(a + 0.022, bas), (a + 0.040, bas), (a + 0.040, ha), (a + 0.022, ha)], -0.01, 0.006)


def maison_thatcher():
    """La maison de Becky (references/lieux/maison-thatcher) : long toit pentu, pignon à baies cintrées sur le chemin (+z),
    porte sous un avant-corps à pignon et lucarne côté jardin (-x), tour carrée derrière, haute cheminée."""
    m = Maillage()
    rng = random.Random(1880)
    W, D, B, H = 7.5, 12.5, 0.5, 3.5
    F = 8.2                                    # faîte
    xs = W / 2
    k = EP
    m.boite("socle", (W + 0.12, B, D + 0.12), (0, B / 2, 0))
    extrusion(m, "mur", [(-xs + k, B), (xs - k, B), (xs - k, H), (0, F - 0.1), (-xs + k, H)], -D / 2 + k, D / 2 - k)
    demi = lambda y: xs if y <= H else xs * (F - y) / (F - H)

    # Pignon du chemin (+z) : deux portes-fenêtres cintrées, une baie cintrée à l'étage, un oeil sous le faîte.
    m.cadre((0, 0, D / 2))
    o = [ouverture_arc(m, -1.05, B + 0.02, 1.15, 2.35, porte=True), ouverture_arc(m, 1.05, B + 0.02, 1.15, 2.35, porte=True),
         ouverture_arc(m, 0, 4.0, 1.1, 1.75, rangs=5)]
    clins(m, B, F - 0.15, lambda y: (-demi(y), demi(y)), o, rng)
    m.boite("cadre", (W + 0.1, 0.16, 0.12), (0, H - 0.08, 0.03))
    m.boite("plancher", (4.2, 0.16, 1.0), (0, 0.33, 0.5))
    m.boite("plancher", (3.8, 0.17, 0.5), (0, 0.09, 1.1))
    # Pignon du fond.
    m.cadre((0, 0, -D / 2), 180)
    o = [ouverture_arc(m, 1.6, 1.15, 0.9, 1.5)]
    clins(m, B, F - 0.15, lambda y: (-demi(y), demi(y)), o, rng)
    # Arrière.
    m.cadre((xs, 0, 0), 90)
    o = [ouverture_arc(m, x, 1.15, 0.85, 1.5) for x in (-4.2, -1.4, 1.2)]
    clins(m, B, H, lambda y: (-D / 2, D / 2), o, rng)
    # Façade du jardin (-x). Ici x local va vers le chemin.
    m.cadre((-xs, 0, 0), -90)
    xa, la, av, fa = -1.7, 3.7, 1.0, 6.4        # avant-corps : centre, largeur, saillie, faîte
    ha = 3.7
    o = [ouverture_arc(m, x, 1.15, 0.95, 1.6) for x in (-4.9, 2.0, 4.4)]
    o.append((xa, 2.0, la - 0.2, 3.4))
    clins(m, B, H, lambda y: (-D / 2, D / 2), o, rng)
    # Avant-corps à pignon : planches verticales, porte vitrée, petite baie au-dessus.
    m.boite("socle", (la + 0.1, B, av + 0.1), (xa, B / 2, av / 2))
    extrusion(m, "mur", [(xa - la / 2 + k, B), (xa + la / 2 - k, B), (xa + la / 2 - k, ha), (xa, fa - 0.08), (xa - la / 2 + k, ha)], -2.6, av - k)
    base = m.R.copy(), m.t.copy()
    m.cadre((-xs - av, 0, 0), -90)
    o = [ouverture_arc(m, xa, B + 0.02, 1.25, 2.35, porte=True, rangs=5), ouverture_arc(m, xa, 3.75, 0.7, 1.0, rangs=3)]
    planches_vert(m, B, lambda x: ha + (la / 2 - abs(x - xa)) * (fa - ha) / (la / 2) - 0.03, xa - la / 2, xa + la / 2, o)
    for s in (-1, 1):
        m.boite("cadre", (0.16, ha - B, 0.16), (xa + s * (la / 2 - 0.03), (ha + B) / 2, -0.02))
    # Auvent de la porte sur deux consoles, marches de brique.
    m.boite("toit", (2.1, 0.09, 0.95), (xa, B + 2.85, 0.42), (14, 0, 0))
    m.boite("cadre", (2.0, 0.1, 0.08), (xa, B + 2.72, 0.84))
    for s in (-1, 1):
        m.boite("cadre", (0.09, 0.75, 0.09), (xa + s * 0.9, B + 2.45, 0.34), (45, 0, 0))
    for i in range(3):
        m.boite("brique", (2.2, 0.17, 0.36), (xa, 0.085 + 0.165 * (2 - i), 0.2 + 0.34 * i))
        if i < 2:
            m.boite("brique", (2.2, 0.165 * (2 - i), 0.34), (xa, 0.0825 * (2 - i), 0.2 + 0.34 * i))
    m.R, m.t = base
    # Côtés de l'avant-corps.
    for s in (-1, 1):
        m.boite("mur_vertical", (0.1, ha - B, av), (xa + s * (la / 2 - 0.05), (ha + B) / 2, av / 2))
    zt = (-3.4, av + 0.38)
    for s in (-1, 1):
        pente = (fa - ha) / (la / 2)
        pan(m, (xa, fa + 0.07), (xa + s * (la / 2 + 0.35), ha + 0.07 - 0.35 * pente), zt[0], zt[1], rng, rang=0.32)
    # Lucarne à pignon au-dessus de la fenêtre du milieu.
    xl, ll, hl, fl = 2.6, 1.7, 5.15, 6.35
    extrusion(m, "mur", [(xl - ll / 2 + 0.05, H - 0.1), (xl + ll / 2 - 0.05, H - 0.1), (xl + ll / 2 - 0.05, hl), (xl, fl - 0.06), (xl - ll / 2 + 0.05, hl)], -2.9, -0.16)
    m.t = m.t + m.R @ Vector((0, 0, 0.40))
    for s in (-1, 1):
        m.boite("mur", (0.1, 2.0, 0.5), (xl + s * (ll / 2 - 0.05), 4.2, -0.3))
    m.boite("cadre", (ll + 0.1, 0.14, 0.14), (xl, 3.2, 0.02))
    o = [ouverture_arc(m, xl, 3.75, 0.85, 1.35, rangs=4)]
    demil = lambda y: ll / 2 if y <= hl else ll / 2 * (fl - y) / (fl - hl)
    clins(m, 3.25, fl - 0.08, lambda y: (xl - demil(y), xl + demil(y)), o, rng)
    for s in (-1, 1):
        pente = (fl - hl) / (ll / 2)
        pan(m, (xl, fl + 0.06), (xl + s * (ll / 2 + 0.28), hl + 0.06 - 0.28 * pente), -3.4, 0.32, rng, rang=0.3)
    m.cadre((0, 0, 0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("cadre", (0.22, H - B, 0.22), (sx * (xs - 0.05), (H + B) / 2, sz * (D / 2 - 0.05)))
    # Grand toit.
    pente = (F - H) / xs
    for s in (-1, 1):
        pan(m, (0, F + 0.07), (s * (xs + 0.45), H + 0.07 - 0.45 * pente), -D / 2 - 0.45, D / 2 + 0.45, rng)
        m.boite("toit", (0.26, 0.07, D + 0.9), (s * 0.08, F + 0.22, 0), (0, 0, -s * 44))
    # Tour carrée à l'arrière.
    tx, tz, tl, th, tf = 2.0, -3.9, 3.5, 9.9, 12.0
    m.boite("mur", (tl - 2 * k, th - 2.0, tl - 2 * k), (tx, th / 2 + 1.0, tz))
    extrusion(m, "mur", [(tx - tl / 2 + k, th), (tx + tl / 2 - k, th), (tx, tf - 0.1)], tz - tl / 2 + k, tz + tl / 2 - k)
    demit = lambda y: tl / 2 if y <= th else tl / 2 * (tf - y) / (tf - th)
    for rot, pos, pignon in ((0, (tx, 0, tz + tl / 2), True), (180, (tx, 0, tz - tl / 2), True), (90, (tx + tl / 2, 0, tz), False), (-90, (tx - tl / 2, 0, tz), False)):
        m.cadre(pos, rot)
        o = [] if rot == -90 else [ouverture_arc(m, 0, 7.85, 0.8, 1.5)]
        bas = B if rot in (90, 180) else 4.0
        clins(m, bas, tf - 0.12 if pignon else th, (lambda y: (-demit(y), demit(y))) if pignon else (lambda y: (-tl / 2, tl / 2)), o, rng)
        for s in (-1, 1):
            m.boite("cadre", (0.2, th - bas, 0.2), (s * (tl / 2 - 0.05), (th + bas) / 2, -0.05))
        m.boite("cadre", (tl + 0.1, 0.16, 0.12), (0, th - 0.08, 0.03))
    m.cadre((0, 0, 0))
    pt = (tf - th) / (tl / 2)
    for s in (-1, 1):
        pan(m, (tx, tf + 0.07), (tx + s * (tl / 2 + 0.4), th + 0.07 - 0.4 * pt), tz - tl / 2 - 0.4, tz + tl / 2 + 0.4, rng)
    # Haute cheminée de brique.
    cx, cz = 0.35, 3.9
    m.boite("brique", (0.85, 4.0, 0.85), (cx, F + 0.4, cz))
    for y, l in ((F + 1.75, 1.0), (F + 2.4, 1.0), (F + 2.55, 1.12)):
        m.boite("brique", (l, 0.15, l), (cx, y, cz))
    for s in (-1, 1):
        m.cylindre("brique", 0.16, 0.14, 0.4, (cx + s * 0.2, F + 2.8, cz), n=10)
    return m


def portail_thatcher():
    """Portail du jardin (capture « portail-tom ») : deux poteaux blancs à tête taillée, vantaux de planches ouverts,
    pilier de brique à pots de fleurs. Le passage est le long de x, la rue vers +z."""
    m = Maillage()
    for s in (-1, 1):
        x = s * 1.55
        m.boite("boiserie", (0.26, 1.5, 0.26), (x, 0.75, 0))
        m.boite("boiserie", (0.42, 0.09, 0.42), (x, 1.54, 0))
        m.boite("boiserie", (0.30, 0.10, 0.30), (x, 1.63, 0))
        m.cylindre("boiserie", 0.11, 0.21, 0.17, (x, 1.76, 0), n=8)
        m.cylindre("boiserie", 0.21, 0.05, 0.2, (x, 1.945, 0), n=8)
        # Vantail ouvert vers le jardin, dessus en pente.
        for i in range(8):
            z = -0.22 - i * 0.165
            h = 1.35 - i * 0.045
            m.boite("boiserie", (0.05, h, 0.15), (x + s * 0.12, 0.08 + h / 2, z))
        for y in (0.35, 1.0):
            m.boite("boiserie", (0.05, 0.1, 1.3), (x + s * 0.17, y, -0.8))
        # Pilier de brique.
        m.boite("brique", (0.62, 0.95, 0.62), (x + s * 0.62, 0.475, 0))
        m.boite("fondation", (0.72, 0.09, 0.72), (x + s * 0.62, 0.99, 0))
        for dz in (-0.17, 0.17):
            m.cylindre("pot", 0.10, 0.14, 0.24, (x + s * 0.62, 1.155, dz), n=10)
    return m


# --------------------------------------------------------------------------
# Refonte du monde, étape 2 (docs/09-plan-monde.md) : école, église, banque, maisons du village, cabane, entrepôt, manoir
# --------------------------------------------------------------------------

def sous(m, base, pos=(0, 0, 0), rot=0.0):
    """Repère posé dans le repère `base` (R, t)."""
    R0, t0 = base
    m.R = R0 @ Matrix.Rotation(math.radians(rot), 3, 'Y')
    m.t = t0 + R0 @ Vector(pos)
    return m.R.copy(), m.t.copy()


ORIGINE = (Matrix.Identity(3), Vector((0, 0, 0)))


def ouvrir(m, o):
    """("f"|"a"|"o"|"p", x, y0, l, h[, cols, rangs]) = fenêtre droite, cintrée, en ogive, porte ; ("v", ...) = vide."""
    g, x, y0, l, h = o[:5]
    cols, rangs = o[5:7] if len(o) > 5 else ((2, 4) if l < 0.9 else (3, 4))
    if g == "f":
        return fenetre_polly(m, x, y0 + h / 2, l, h, False, (cols, rangs))
    if g in "ao":
        return ouverture_arc(m, x, y0, l, h, cols=cols, rangs=rangs, pointe=g == "o")
    if g == "p":
        e = 0.13
        for s in (-1, 1):
            m.boite("cadre", (e, h + e, 0.16), (x + s * (l + e) / 2, y0 + (h + e) / 2, 0.0))
        m.boite("cadre", (l + 0.6, 0.16, 0.24), (x, y0 + h + 0.08, 0.03))
        nb = 2 if l > 1.2 else 1
        for k in range(nb):
            cx = x + (k - (nb - 1) / 2) * l / nb
            m.boite("porte", (l / nb - 0.02, h, 0.05), (cx, y0 + h / 2, -0.05))
            for yy, hh in ((h * 0.24, h * 0.32), (h * 0.70, h * 0.42)):
                m.boite("porte", (l / nb - 0.24, hh, 0.03), (cx, y0 + yy, -0.015))
        m.boite("ferrure", (0.06, 0.06, 0.08), (x + (0.08 if nb == 2 else l * 0.36), y0 + h * 0.46, 0.0))
        return (x, y0 + (h + e) / 2, l + 2 * e - 0.04, h + e)
    return (x, y0 + h / 2, l, h)


def corps(m, rng, base, W, D, B, H, F, av=(), ar=(), dr=(), ga=(), deb=0.45, zt=None, bande=True):
    """Corps de maison à deux pans, faîte le long de z : bardage, ouvertures, planches d'angle, toit. av = pignon +z."""
    xs, k = W / 2, EP
    sous(m, base)
    m.boite("socle", (W + 0.12, B, D + 0.12), (0, B / 2, 0))
    extrusion(m, "mur", [(-xs + k, B), (xs - k, B), (xs - k, H), (0, F - 0.1), (-xs + k, H)], -D / 2 + k, D / 2 - k)
    demi = lambda y: xs if y <= H else xs * (F - y) / (F - H)
    for pos, rot, ouv, pignon in (((0, 0, D / 2), 0, av, 1), ((0, 0, -D / 2), 180, ar, 1), ((xs, 0, 0), 90, dr, 0), ((-xs, 0, 0), -90, ga, 0)):
        sous(m, base, pos, rot)
        trous = [ouvrir(m, o) for o in ouv]
        clins(m, B, F - 0.15 if pignon else H, (lambda y: (-demi(y), demi(y))) if pignon else (lambda y: (-D / 2, D / 2)), trous, rng)
        if pignon and bande:
            m.boite("cadre", (W + 0.08, 0.14, 0.10), (0, H - 0.07, 0.03))
    sous(m, base)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("cadre", (0.2, H - B, 0.2), (sx * (xs - 0.05), (H + B) / 2, sz * (D / 2 - 0.05)))
    p = (F - H) / xs
    z0, z1 = zt or (-D / 2 - deb, D / 2 + deb)
    for s in (-1, 1):
        pan(m, (0, F + 0.07), (s * (xs + deb), H + 0.07 - deb * p), z0, z1, rng)
        m.boite("toit", (0.26, 0.07, z1 - z0), (s * 0.08, F + 0.20, (z0 + z1) / 2), (0, 0, -s * math.degrees(math.atan(p))))


def cheminee(m, x, z, y0, y1, l=0.75):
    m.boite("brique", (l, y1 - y0, l), (x, (y0 + y1) / 2, z))
    for y, e in ((y1 - 0.45, 0.14), (y1 - 0.05, 0.14), (y1 + 0.08, 0.24)):
        m.boite("brique", (l + e, 0.13, l + e), (x, y, z))
    m.cylindre("brique", 0.15, 0.13, 0.35, (x, y1 + 0.3, z), n=8)


def marches(m, x, z, l, h, n, mat="plancher"):
    """n marches qui descendent vers +z depuis la hauteur h."""
    for i in range(n):
        m.boite(mat, (l, h * (n - i) / n, 0.3), (x, h * (n - i) / n / 2, z + 0.15 + i * 0.3))


def veranda(m, base, L, prof, sol, haut, poteaux, passage):
    """Véranda le long de x, contre le mur z = 0 : plancher, poteaux à contrefiches, garde-corps, toit en appentis, marches."""
    rng = random.Random(int(L * 100))
    sous(m, base)
    m.boite("socle", (L, sol - 0.1, prof - 0.1), (0, (sol - 0.1) / 2, prof / 2))
    n = int(L / 0.24)
    for i in range(n):
        m.boite("plancher", (L / n - 0.012, 0.09, prof + 0.05), (-L / 2 + (i + 0.5) * L / n, sol - 0.05, prof / 2))
    for x in poteaux:
        m.boite("cadre", (0.17, haut - sol, 0.17), (x, (haut + sol) / 2, prof - 0.12))
        m.boite("cadre", (0.26, 0.14, 0.26), (x, sol + 0.07, prof - 0.12))
        for s in (-1, 1):
            if abs(x + s * 0.35) < L / 2:
                m.boite("cadre", (0.07, 0.5, 0.07), (x + s * 0.2, haut - 0.25, prof - 0.12), (0, 0, -s * 45))
    m.boite("cadre", (L + 0.05, 0.2, 0.18), (0, haut + 0.05, prof - 0.12))
    for a, b in zip(poteaux, poteaux[1:]):
        if a < passage < b:
            marches(m, (a + b) / 2, prof, b - a - 0.3, sol, 3)
            continue
        m.boite("cadre", (b - a, 0.07, 0.09), ((a + b) / 2, sol + 0.88, prof - 0.12))
        m.boite("cadre", (b - a, 0.05, 0.06), ((a + b) / 2, sol + 0.14, prof - 0.12))
        nb = max(2, int((b - a) / 0.2))
        for i in range(1, nb):
            m.boite("barreau", (0.045, 0.72, 0.045), (a + (b - a) * i / nb, sol + 0.51, prof - 0.12))
    # Toit : un seul pan, bardeaux posés le long de la façade.
    R, t = m.R.copy(), m.t.copy()
    m.R = R @ Matrix.Rotation(math.radians(-90), 3, 'Y')
    pan(m, (-0.05, haut + 0.95), (prof + 0.35, haut + 0.18), -L / 2 - 0.25, L / 2 + 0.25, rng, rang=0.32)
    m.R, m.t = R, t


def ecole():
    """L'école (references/lieux/ecole) : façade vers -z, pignon central à porte, clocheton à girouette, aile en retour."""
    m = Maillage()
    rng = random.Random(5)
    H, B = 6.25, 0.5
    bas = lambda x: ("f", x, 1.3, 0.95, 1.4, 2, 4)
    ht = lambda x: ("f", x, 4.2, 0.95, 1.4, 2, 4)
    gr = sous(m, ORIGINE, (0, 0, 0), 90)
    rangee = [f(x) for f in (bas, ht) for x in (-5.0, -3.45, 3.45, 5.0)]
    corps(m, rng, gr, 7.0, 12.0, B, H, 9.0, av=[f(x) for f in (bas, ht) for x in (-1.7, 1.7)], ar=[f(x) for f in (bas, ht) for x in (-1.7, 1.7)],
          dr=rangee + [("v", 0, B, 5.0, H - B)], ga=[f(x) for f in (bas, ht) for x in (-4.6, -2.4, -0.2, 0.0) if x < -0.1][0:6])
    aile = sous(m, ORIGINE, (4.5, 0, 6.5))
    corps(m, rng, aile, 6.0, 8.0, B, H, 8.6, av=[f(x) for f in (bas, ht) for x in (-1.5, 1.5)] + [("a", 0, 6.75, 0.6, 0.9, 2, 3)],
          dr=[f(x) for f in (bas, ht) for x in (-2.6, 0, 2.4)], ga=[f(x) for f in (bas, ht) for x in (-0.2, 2.4)], zt=(-7.0, 4.45))
    pig = sous(m, ORIGINE, (0, 0, -4.5), 180)
    corps(m, rng, pig, 5.0, 2.0, B, H, 9.35, av=[("p", 0, B + 0.02, 1.6, 2.45), bas(-1.75), bas(1.75), ht(-1.05), ht(1.05), ("a", 0, 7.0, 0.75, 1.1, 2, 3)],
          deb=0.4, zt=(-4.6, 1.4))
    sous(m, pig, (0, 0, 1.0))
    marches(m, 0, 0, 2.6, 0.5, 3, "fondation")
    m.boite("cadre", (1.3, 0.22, 0.05), (0, 3.35, 0.06))
    sous(m, ORIGINE)
    for x in (-4.6, 3.4):
        cheminee(m, x, 0.9, 7.6, 10.4, 0.8)
    # Clocheton : socle bardé, étage ouvert sur la cloche, toit en pavillon, girouette.
    y = 9.5
    m.boite("mur", (1.7, 2.2, 1.7), (0, y - 0.45, 0))
    m.boite("mur", (1.7, 1.3, 1.7), (0, y + 0.65, 0))
    m.boite("cadre", (1.95, 0.12, 1.95), (0, y + 1.33, 0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("cadre", (0.18, 1.1, 0.18), (sx * 0.72, y + 1.9, sz * 0.72))
    m.boite("vitre", (1.1, 1.0, 1.1), (0, y + 1.9, 0))
    m.cylindre("ferrure", 0.3, 0.16, 0.4, (0, y + 1.95, -0.62), n=10)
    m.boite("cadre", (2.0, 0.14, 2.0), (0, y + 2.5, 0))
    m.cylindre("toit", 1.55, 0.05, 1.5, (0, y + 3.3, 0), n=4, rot=(0, 45, 0))
    m.boite("ferrure", (0.06, 1.3, 0.06), (0, y + 4.6, 0))
    m.boite("ferrure", (0.9, 0.05, 0.05), (0, y + 4.75, 0))
    extrusion(m, "ferrure", [(0.25, y + 4.95), (0.6, y + 5.0), (0.45, y + 5.3), (0.1, y + 5.15)], -0.02, 0.02)
    extrusion(m, "ferrure", [(-0.4, y + 4.95), (0.25, y + 4.95), (0.1, y + 5.15), (-0.5, y + 5.25)], -0.02, 0.02)
    return m


def eglise():
    """L'église (references/lieux/eglise) : planches blanches, fenêtres en ogive, auvent, perron, clocheton ouvert à croix. Façade +z."""
    m = Maillage()
    rng = random.Random(16)
    W, D, B, H, F = 7.0, 10.0, 0.75, 4.5, 9.0
    corps(m, rng, ORIGINE, W, D, B, H, F, av=[("p", 0, B + 0.02, 1.5, 2.4), ("o", -2.3, 1.7, 0.85, 2.3), ("o", 2.3, 1.7, 0.85, 2.3), ("o", 0, 5.3, 1.0, 1.8)],
          ar=[("o", 0, 2.2, 1.2, 2.6)], dr=[("o", x, 1.7, 0.85, 2.3) for x in (-3.2, 0, 3.2)], ga=[("o", x, 1.7, 0.85, 2.3) for x in (-3.2, 0, 3.2)])
    # Auvent à pignon sur la porte, perron à rampes.
    sous(m, ORIGINE, (0, 0, D / 2))
    for s in (-1, 1):
        pan(m, (0, 4.35), (s * 1.35, 3.5), 0.0, 1.1, rng, rang=0.3)
        m.boite("cadre", (0.09, 0.9, 0.09), (s * 1.05, 3.2, 0.36), (42, 0, 0))
    m.boite("plancher", (2.6, 0.12, 1.3), (0, B - 0.06, 0.65))
    m.boite("socle", (2.4, B - 0.12, 1.2), (0, (B - 0.12) / 2, 0.6))
    marches(m, 0, 1.3, 2.4, B, 4)
    for s in (-1, 1):
        x = s * 1.25
        for z, y in ((1.2, B), (2.45, 0.05)):
            m.boite("cadre", (0.13, 1.05, 0.13), (x, y + 0.5, z))
        m.boite("cadre", (0.09, 0.08, 1.45), (x, 1.35, 1.83), (30.5, 0, 0))
        m.boite("cadre", (0.09, 0.08, 1.2), (x, B + 0.95, 0.6))
        for z in (0.2, 0.5, 0.8):
            m.boite("barreau", (0.05, 0.9, 0.05), (x, B + 0.45, z))
    # Clocheton : étage bardé, étage ouvert à arcades, petit toit très pentu, croix.
    zc, y = 3.3, 7.4
    for rot, dx, dz in ((0, 0, 1.05), (180, 0, -1.05), (90, 1.05, 0), (-90, -1.05, 0)):
        sous(m, ORIGINE, (dx, 0, zc + dz), rot)
        clins(m, y - 0.4, y + 2.35, lambda yy: (-1.05, 1.05), [], rng)
        m.boite("cadre", (2.2, 0.16, 0.14), (0, y + 2.35, 0.03))
        ouverture_arc(m, 0, y + 2.45, 1.15, 1.75, cols=1, rangs=1, pointe=True)
        m.boite("mur", (0.3, 1.9, 0.1), (-0.9, y + 3.35, -0.05))
        m.boite("mur", (0.3, 1.9, 0.1), (0.9, y + 3.35, -0.05))
    sous(m, ORIGINE, (0, 0, zc))
    m.boite("mur", (1.95, 2.9, 1.95), (0, y + 0.95, 0))
    m.boite("vitre", (1.5, 1.9, 1.5), (0, y + 3.35, 0))
    ye, yf = y + 4.35, y + 6.4
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("cadre", (0.2, 4.6, 0.2), (sx * 1.0, y + 2.05, sz * 1.0))
    extrusion(m, "mur", [(-1.0, ye - 0.1), (1.0, ye - 0.1), (0, yf - 0.05)], -1.05, 1.05)
    for s in (-1, 1):
        pan(m, (0, yf + 0.05), (s * 1.35, ye - 0.35), -1.35, 1.35, rng, rang=0.3)
        m.boite("cadre", (0.1, 0.8, 0.06), (0, yf - 0.75, s * 1.08))
    m.boite("croix", (0.13, 1.9, 0.13), (0, yf + 1.0, 0))
    m.boite("croix", (0.13, 0.13, 0.9), (0, yf + 1.35, 0))
    m.boite("croix", (0.9, 0.13, 0.13), (0, yf + 1.35, 0))
    cheminee(m, 1.6, -3.4, 6.6, 9.4, 0.7)
    return m


def banque(L, P):
    """La banque (references/lieux/rue-principale/photo-tv-banque) : cube à toit plat, frise, grandes fenêtres à fronton pointu. Façade +z."""
    m = Maillage()
    rng = random.Random(77)
    B, H = 0.5, 7.0
    m.boite("fondation", (L + 0.2, B, P + 0.2), (0, B / 2, -P / 2))
    m.boite("mur", (L - 2 * EP, H + 0.9 - B, P - 2 * EP), (0, (H + 0.9 + B) / 2, -P / 2))
    for pos, rot, l, face in (((0, 0, 0), 0, L, 1), ((0, 0, -P), 180, L, 0), ((L / 2, 0, -P / 2), 90, P, 2), ((-L / 2, 0, -P / 2), -90, P, 2)):
        sous(m, ORIGINE, pos, rot)
        trous = []
        n = 3
        for i in range(n):
            x = (i - 1) * l / 3.05
            for e, y0 in enumerate((1.25, 4.35)):
                if face == 1 and e == 0 and i == 1:
                    trous.append(ouvrir(m, ("p", 0, B + 0.02, 1.6, 2.5)))
                    continue
                w, h = 1.05, 1.8
                fenetre_polly(m, x, y0 + h / 2, w, h, False, (4, 5))
                extrusion(m, "cadre", [(x - w / 2 - 0.24, y0 + h + 0.1), (x + w / 2 + 0.24, y0 + h + 0.1), (x, y0 + h + 0.55)], -0.06, 0.12)
                extrusion(m, "fin", [(x - w / 2 + 0.05, y0 + h + 0.16), (x + w / 2 - 0.05, y0 + h + 0.16), (x, y0 + h + 0.42)], 0.0, 0.14)
                trous.append((x, y0 + h / 2 - 0.0, w + 0.16, h + 0.16))
        clins(m, B, H - 0.05, lambda y: (-l / 2, l / 2), trous, rng)
        m.boite("cadre", (l + 0.1, 0.18, 0.12), (0, 3.95, 0.03))
        m.boite("panneau", (l, 0.95, 0.14), (0, H + 0.42, 0.0))
        m.boite("cadre", (l + 0.35, 0.18, 0.34), (0, H - 0.08, 0.08))
        m.boite("cadre", (l + 0.5, 0.2, 0.46), (0, H + 0.98, 0.10))
        for i in range(int(l / 0.5)):
            m.boite("cadre", (0.13, 0.2, 0.2), (-l / 2 + (i + 0.5) * l / int(l / 0.5), H - 0.26, 0.08))
        for s in (-1, 1):
            m.boite("cadre", (0.24, H - B, 0.2), (s * (l / 2 - 0.1), (H + B) / 2, 0.0))
    sous(m, ORIGINE)
    m.boite("toit", (L - 0.3, 0.1, P - 0.3), (0, H + 0.93, -P / 2))
    cheminee(m, L * 0.28, -P * 0.7, H + 0.8, H + 2.6, 0.8)
    trottoir(m, L, 2.2, rng)
    marches(m, 0, 0.1, 2.0, 0.5, 2, "fondation")
    return m


def maison_village():
    """Petite maison du village, pignon sur la rue (+z), porche devant, appentis derrière."""
    m = Maillage()
    rng = random.Random(21)
    corps(m, rng, ORIGINE, 6.0, 7.5, 0.5, 3.25, 6.6, av=[("p", 0.9, 0.52, 0.95, 2.1), ("f", -1.3, 1.25, 1.1, 1.4, 3, 4), ("f", 0, 4.1, 0.9, 1.25, 2, 4)],
          ar=[("f", 0, 4.1, 0.9, 1.25, 2, 4), ("f", 1.4, 1.25, 1.0, 1.3)], dr=[("f", x, 1.25, 1.0, 1.4) for x in (-2.0, 1.4)], ga=[("f", x, 1.25, 1.0, 1.4) for x in (-1.4, 2.0)])
    veranda(m, sous(m, ORIGINE, (0, 0, 3.75)), 6.0, 1.9, 0.5, 2.75, [-2.85, -0.4, 1.9, 2.85], 0.9)
    sous(m, ORIGINE)
    cheminee(m, 0.5, -1.6, 5.6, 7.7, 0.7)
    return m


def maison_etage():
    """Maison à étage, faîte parallèle à la rue, véranda sur toute la façade (+z), deux lucarnes."""
    m = Maillage()
    rng = random.Random(22)
    base = sous(m, ORIGINE, (0, 0, 0), 90)
    # Repère tourné : le côté « ga » (-x local) regarde +z.
    v = True
    corps(m, rng, base, 6.0, 9.0, 0.5, 5.75, 8.2, av=[("f", x, y, 0.95, 1.4) for x in (-1.4, 1.4) for y in (1.3, 3.95)], ar=[("f", x, y, 0.95, 1.4) for x in (-1.4, 1.4) for y in (1.3, 3.95)],
          ga=[("p", 0, 0.52, 1.05, 2.15)] + [("f", x, 1.2, 1.0, 1.5, 3, 4) for x in (-3.0, 3.0)] + [("f", x, 4.05, 0.95, 1.35) for x in (-3.0, 0, 3.0)],
          dr=[("f", x, y, 0.95, 1.4) for x in (-2.8, 0.4, 2.8) for y in (1.3, 3.95)])
    veranda(m, sous(m, ORIGINE, (0, 0, 3.0)), 9.0, 2.0, 0.5, 2.75, [-4.35, -1.5, 1.5, 4.35], 0.0)
    sous(m, ORIGINE)
    cheminee(m, -3.3, -0.5, 7.0, 9.4, 0.75)
    cheminee(m, 3.3, -0.5, 7.0, 9.4, 0.75)
    return m


def cabane():
    """La cabane de Huck (references/lieux/cabane-de-huck) : plate-forme de rondins et de planches dans l'arbre, murs de planches grises,
    fenêtre à carreaux, porte entrouverte, toit de planches écaillé. Origine : pied du tronc ; le fleuve est vers -z, l'accès vers -x."""
    m = Maillage()
    rng = random.Random(6)
    h = 4.6
    # Rondins croisés qui dépassent, jambes de force depuis le tronc.
    for x in (-1.9, -0.75, 0.85, 2.0):
        m.cylindre("rondin", 0.11, 0.10, 5.1 + rng.uniform(-0.3, 0.3), (x, h - 0.28, -1.5 + rng.uniform(-0.1, 0.1)), n=8, rot=(90, 0, 0))
    for z in (-3.5, 0.5):
        m.cylindre("rondin", 0.13, 0.12, 5.4, (0, h - 0.48, z), n=8, rot=(0, 0, 90))
    for x, z in ((-1.7, -3.2), (1.7, -3.2), (-1.8, 0.4), (1.8, 0.4)):
        a, b = Vector((x * 0.2, h - 2.6, z * 0.12)), Vector((x, h - 0.5, z))
        d = b - a
        q = Vector((0, 1, 0)).rotation_difference(d.normalized()).to_matrix()
        R, t = m.R.copy(), m.t.copy()
        m.R, m.t = q, (a + b) / 2
        m.cylindre("rondin", 0.10, 0.09, d.length, (0, 0, 0), n=8)
        m.R, m.t = R, t
    n = 19
    for i in range(n):
        z = -3.75 + i * 0.245
        l = 4.7 + rng.uniform(-0.25, 0.25)
        m.boite("planche_a" if rng.random() < 0.6 else "planche_b", (l, 0.07, 0.232), (rng.uniform(-0.08, 0.08), h - 0.13 + rng.uniform(-0.008, 0.008), z), (0, rng.uniform(-0.8, 0.8), 0))
    # Murs de planches verticales : la cabane occupe x -1,2..2,1 et z -3,3..-0,9 ; faîte le long de x.
    x0, x1, z0, z1, hm, hf = -1.2, 2.1, -3.3, -0.9, h + 2.1, h + 3.15
    def mur(pos, rot, larg, haut_fn, trous):
        sous(m, ORIGINE, pos, rot)
        nb = int(round(larg / 0.27))
        for i in range(nb):
            a = -larg / 2 + i * larg / nb
            c = a + larg / nb / 2
            morceaux = [(h - 0.08, None)]
            for ox, y0, y1, ol in trous:
                if abs(c - ox) < ol / 2:
                    morceaux = [(h - 0.08, y0), (y1, None)]
            for ya, yb in morceaux:
                yb = haut_fn(c) if yb is None else yb
                if yb - ya > 0.03:
                    m.boite("planche_a" if rng.random() < 0.55 else "planche_b", (larg / nb - 0.012, yb - ya, 0.06), (c, (ya + yb) / 2, rng.uniform(-0.008, 0.008)))
    prof, larg = z1 - z0, x1 - x0
    xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
    pign = lambda u: hm + (1 - abs(u) / (prof / 2)) * (hf - hm)
    mur((x0, 0, zm), -90, prof, pign, [(0.25, h - 0.08, h + 1.85, 0.85)])
    mur((x1, 0, zm), 90, prof, pign, [(0, h + 0.75, h + 1.75, 1.0)])
    mur((xm, 0, z1), 0, larg, lambda u: hm, [(0.1, h + 0.6, h + 1.8, 1.35)])
    mur((xm, 0, z0), 180, larg, lambda u: hm, [(0.1, h + 0.6, h + 1.8, 1.35)])
    for pos, rot, ox, y0, y1, ol in (((xm, 0, z1), 0, 0.1, h + 0.6, h + 1.8, 1.35), ((xm, 0, z0), 180, 0.1, h + 0.6, h + 1.8, 1.35), ((x1, 0, zm), 90, 0, h + 0.75, h + 1.75, 1.0)):
        sous(m, ORIGINE, pos, rot)
        fenetre_polly(m, ox, (y0 + y1) / 2, ol - 0.12, y1 - y0 - 0.12, False, (4, 4))
    # Intérieur sombre et porte entrouverte.
    sous(m, ORIGINE)
    m.boite("ombre", (0.04, 1.95, 0.9), (x0 + 0.12, h + 0.9, zm + 0.25))
    a = Matrix.Rotation(math.radians(-62), 3, 'Y')
    for i in range(3):
        c = a @ Vector((0, 0, -0.14 - i * 0.27))
        m.boite("planche_b", (0.05, 1.85, 0.26), (x0 - 0.04 - abs(c.x), h + 0.86, zm + 0.66 + c.z), (0, 62, 0))
    # Toit : planches à recouvrement, bouts inégaux, plaques de peinture jaune restante.
    for s in (-1, 1):
        lon = math.hypot(prof / 2 + 0.35, (hf - hm) * (prof / 2 + 0.35) / (prof / 2))
        pente = math.degrees(math.atan2(hf - hm, prof / 2))
        for i in range(6):
            d = (i + 0.5) * lon / 6
            y, z = hf + 0.09 - d * math.sin(math.radians(pente)), zm + s * d * math.cos(math.radians(pente))
            l = larg + 0.7 + rng.uniform(-0.18, 0.18)
            m.boite("planche_b", (l, 0.045, lon / 6 * 1.16), (xm + rng.uniform(-0.06, 0.06), y, z), (s * (pente - 4), 0, 0))
            for k in range(2):
                if rng.random() < 0.6:
                    m.boite("ecaille", (rng.uniform(0.3, 0.8), 0.012, lon / 6 * rng.uniform(0.5, 0.95)), (xm + rng.uniform(-1.4, 1.4), y + 0.028, z), (s * (pente - 4), rng.uniform(-6, 6), 0))
    # Garde-corps de rondins ligaturés, côté chemin et côté fleuve.
    for x, z in ((-2.15, -3.6), (-2.15, -1.6), (-2.15, 0.55), (2.15, 0.55), (0.3, 0.55)):
        m.cylindre("rondin", 0.07, 0.06, 1.25, (x, h + 0.45, z), n=7, rot=(rng.uniform(-3, 3), 0, rng.uniform(-3, 3)))
        m.cylindre("corde", 0.095, 0.095, 0.1, (x, h + 0.88, z), n=8)
    m.cylindre("rondin", 0.055, 0.05, 4.5, (-2.15, h + 0.88, -1.5), n=7, rot=(90, 0, 0))
    m.cylindre("rondin", 0.055, 0.05, 2.8, (1.0, h + 0.88, 0.55), n=7, rot=(0, 0, 90))
    # Marches clouées sur le tronc, et échelle de rondins jusqu'à la trappe.
    for i in range(10):
        m.boite("planche_b", (0.75 + rng.uniform(-0.08, 0.08), 0.09, 0.09), (-1.35, 0.4 + i * 0.45, 1.2 - i * 0.055), (0, 0, rng.uniform(-3, 3)))
    for s in (-1, 1):
        m.cylindre("rondin", 0.06, 0.05, h + 0.9, (-1.35 + s * 0.33, (h + 0.8) / 2, 0.95), n=7, rot=(-7, 0, 0))
    return m


def entrepot():
    """Entrepôt du débarcadère : planches brunes, grande porte à deux battants vers le fleuve (+x), poulie de chargement."""
    m = Maillage()
    rng = random.Random(9)
    corps(m, rng, ORIGINE, 7.0, 11.0, 0.5, 4.25, 6.9, av=[("f", x, 1.5, 0.9, 1.1, 2, 3) for x in (-1.8, 1.8)] + [("f", 0, 4.7, 0.8, 1.0, 2, 3)], ar=[("f", x, 1.5, 0.9, 1.1, 2, 3) for x in (-1.8, 1.8)] + [("f", 0, 4.7, 0.8, 1.0, 2, 3)],
          dr=[("v", 0, 0.5, 3.5, 3.0), ("f", -3.8, 1.5, 0.9, 1.1, 2, 3), ("f", 3.8, 1.5, 0.9, 1.1, 2, 3)], ga=[("f", x, 1.5, 0.9, 1.1, 2, 3) for x in (-3.4, 0, 3.4)])
    sous(m, ORIGINE, (3.5, 0, 0), 90)
    for s in (-1, 1):
        for i in range(6):
            m.boite("porte", (0.27, 2.9, 0.06), (s * (0.16 + i * 0.285), 1.95, -0.03))
        for y in (0.9, 3.0):
            m.boite("cadre", (1.68, 0.18, 0.05), (s * 0.87, y, 0.03))
        m.boite("cadre", (0.16, 2.55, 0.045), (s * 0.87, 1.95, 0.03), (0, 0, s * 33))
        m.boite("cadre", (0.16, 3.1, 0.18), (s * 1.82, 2.0, 0.02))
    m.boite("cadre", (4.0, 0.2, 0.22), (0, 3.6, 0.03))
    m.boite("ferrure", (4.2, 0.07, 0.1), (0, 3.45, 0.12))
    marches(m, 0, 0.05, 3.2, 0.5, 3)
    return m


def manoir():
    """Le manoir de la veuve Douglas (references/lieux/maison-veuve-douglas) : brique rouge, corniche blanche à denticules, toit vert à la
    Mansart avec lucarnes et balustrade, avant-corps central, portique à colonnes. Façade +z."""
    m = Maillage()
    L, P, B, H = 16.0, 10.0, 1.2, 7.6

    def bloc(cx, cz, l, p):
        m.boite("socle", (l + 0.2, B, p + 0.2), (cx, B / 2, cz))
        m.boite("cadre", (l + 0.3, 0.12, p + 0.3), (cx, B, cz))
        m.boite("mur", (l, H - B, p), (cx, (H + B) / 2, cz))
        m.boite("cadre", (l + 0.12, 0.2, p + 0.12), (cx, 4.35, cz))
        m.boite("cadre", (l + 0.3, 0.35, p + 0.3), (cx, H - 0.1, cz))
        m.boite("cadre", (l + 1.0, 0.2, p + 1.0), (cx, H + 0.32, cz))
        # Denticules sous la corniche.
        for lg, rot, dx, dz in ((l, 0, 0, p / 2), (l, 180, 0, -p / 2), (p, 90, l / 2, 0), (p, -90, -l / 2, 0)):
            sous(m, ORIGINE, (cx + dx, 0, cz + dz), rot)
            n = int(lg / 0.45)
            for i in range(n):
                m.boite("cadre", (0.17, 0.24, 0.34), (-lg / 2 + (i + 0.5) * lg / n, H + 0.12, 0.26))
        sous(m, ORIGINE)
        # Toit : grand pan raide, puis terrasse.
        y0, y1, e = H + 0.42, H + 3.3, 1.25
        pts = [(cx + sx * (l / 2 + 0.35 - k * e), y, cz + sz * (p / 2 + 0.35 - k * e)) for y, k in ((y0, 0), (y1, 1)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        m._ajouter("toit", pts, [(0, 1, 2, 3), (4, 5, 6, 7)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)])
        for i in range(4):
            a, b = Vector(pts[i]), Vector(pts[4 + i])
            d = b - a
            R, t = m.R.copy(), m.t.copy()
            m.R, m.t = Vector((0, 1, 0)).rotation_difference(d.normalized()).to_matrix(), (a + b) / 2
            m.boite("cadre", (0.16, d.length, 0.16), (0, 0, 0))
            m.R, m.t = R, t
        # Balustrade du toit : lisses, poteaux à pointe, treillis.
        lx, lz = l + 0.7 - 2 * e, p + 0.7 - 2 * e
        m.boite("cadre", (lx + 0.3, 0.16, lz + 0.3), (cx, y1 + 0.05, cz))
        for lg, rot, dx, dz in ((lx, 0, 0, lz / 2), (lx, 180, 0, -lz / 2), (lz, 90, lx / 2, 0), (lz, -90, -lx / 2, 0)):
            sous(m, ORIGINE, (cx + dx, y1 + 0.1, cz + dz), rot)
            for y in (0.12, 0.72):
                m.boite("cadre", (lg, 0.07, 0.07), (0, y, 0))
            n = max(2, int(round(lg / 1.3)))
            for i in range(n + 1):
                x = -lg / 2 + i * lg / n
                m.boite("cadre", (0.1, 0.85, 0.1), (x, 0.42, 0))
                if i < n:
                    for s in (-1, 1):
                        m.boite("barreau", (math.hypot(lg / n, 0.55), 0.035, 0.03), (x + lg / n / 2, 0.42, 0), (0, 0, s * math.degrees(math.atan2(0.55, lg / n))))
        sous(m, ORIGINE)
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.cylindre("cadre", 0.09, 0.0, 0.55, (cx + sx * lx / 2, y1 + 1.2, cz + sz * lz / 2), n=6)

    def baie(x, y0, w, h, z=0.0):
        """Fenêtre sur la brique : posée en saillie."""
        for s in (-1, 1):
            m.boite("cadre", (0.12, h + 0.2, 0.14), (x + s * (w / 2 + 0.05), y0 + h / 2, z + 0.04))
        m.boite("cadre", (w + 0.44, 0.2, 0.2), (x, y0 + h + 0.14, z + 0.06))
        m.boite("cadre", (w + 0.44, 0.12, 0.24), (x, y0 - 0.06, z + 0.07))
        m.boite("vitre", (w, h, 0.03), (x, y0 + h / 2, z + 0.012))
        for i in range(1, 3):
            m.boite("fin", (0.035, h, 0.03), (x - w / 2 + i * w / 3, y0 + h / 2, z + 0.035))
        for j in range(1, 5):
            m.boite("fin", (w, 0.035, 0.03), (x, y0 + j * h / 5, z + 0.035))

    def lucarne(x, z):
        y = H + 0.75
        m.boite("cadre", (1.15, 1.75, 1.6), (x, y + 0.87, z - 0.8))
        extrusion(m, "cadre", [(x - 0.75, y + 1.7), (x + 0.75, y + 1.7), (x, y + 2.65)], z - 1.5, z + 0.12)
        baie(x, y + 0.3, 0.62, 1.2, z - 0.0)

    bloc(0, 0, L, P)
    bloc(0, P / 2 + 0.6, 5.4, 2.6)
    zf = P / 2 + 1.9
    for x in (-6.4, -4.3, 4.3, 6.4):
        for y, h in ((1.75, 2.1), (4.95, 1.9)):
            baie(x, y, 1.05, h, P / 2)
    for x in (-5.4, 5.4):
        lucarne(x, P / 2 + 0.05)
    lucarne(0, zf + 0.05)
    for x in (-1.75, 0, 1.75):
        baie(x, 4.95, 1.05, 1.9, zf)
    for x in (-1.9, 1.9):
        baie(x, 1.75, 0.75, 2.1, zf)
    for rot, dx in ((90, L / 2), (-90, -L / 2)):
        sous(m, ORIGINE, (dx, 0, 0), rot)
        for x in (-3.2, 0, 3.2):
            for y, h in ((1.75, 2.1), (4.95, 1.9)):
                baie(x, y, 1.05, h)
    sous(m, ORIGINE, (0, 0, -P / 2), 180)
    for x in (-6, -3, 0, 3, 6):
        for y, h in ((1.75, 2.1), (4.95, 1.9)):
            baie(x, y, 1.05, h)
    # Porte vitrée cintrée, portique à colonnes, balcon, grand perron.
    sous(m, ORIGINE, (0, 0, zf + 0.09))
    ouverture_arc(m, 0, B, 1.5, 2.7, porte=True, cols=3, rangs=5)
    sous(m, ORIGINE, (0, 0, zf))
    m.boite("socle", (4.6, B - 0.08, 2.0), (0, (B - 0.08) / 2, 1.0))
    m.boite("fondation", (4.8, 0.1, 2.15), (0, B - 0.04, 1.05))
    for x in (-1.95, -1.25, 1.25, 1.95):
        m.cylindre("cadre", 0.16, 0.13, 2.75, (x, B + 1.45, 1.75), n=12)
        m.boite("cadre", (0.42, 0.14, 0.42), (x, B + 0.07, 1.75))
        m.boite("cadre", (0.4, 0.14, 0.4), (x, B + 2.85, 1.75))
    m.boite("cadre", (4.9, 0.32, 2.3), (0, B + 3.06, 1.1))
    m.boite("cadre", (5.1, 0.1, 2.5), (0, B + 3.25, 1.15))
    for x in [-2.35 + i * 0.235 for i in range(21)]:
        m.boite("barreau", (0.06, 0.7, 0.06), (x, B + 3.65, 2.2))
    m.boite("cadre", (4.9, 0.09, 0.12), (0, B + 4.02, 2.2))
    for s in (-1, 1):
        m.boite("cadre", (0.12, 0.09, 2.1), (s * 2.4, B + 4.02, 1.15))
        for i in range(8):
            m.boite("barreau", (0.06, 0.7, 0.06), (s * 2.4, B + 3.65, 0.25 + i * 0.25))
    marches(m, 0, 2.0, 3.4, B, 6, "fondation")
    for s in (-1, 1):
        m.boite("socle", (0.6, 0.95, 0.6), (s * 2.25, 0.47, 3.9))
        m.boite("fondation", (0.72, 0.1, 0.72), (s * 2.25, 1.0, 3.9))
        m.cylindre("pot", 0.17, 0.34, 0.5, (s * 2.25, 1.3, 3.9), n=12)
    sous(m, ORIGINE)
    for x in (-6.2, 6.2):
        for z in (-2.0,):
            cheminee(m, x, z, H + 2.0, H + 5.4, 0.95)
    return m


def anneau(m, mat, cx, cy, r, ep=0.05, n=10, a0=0.0, a1=360.0):
    pts = [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        m.boite(mat, (math.hypot(xb - xa, yb - ya) + ep * 0.5, ep, ep), ((xa + xb) / 2, (ya + yb) / 2, 0), (0, 0, math.degrees(math.atan2(yb - ya, xb - xa))))


def grille_douglas():
    """Un pan (3 m) de la grille de fer forgé du manoir, avec son pilier de brique à gauche."""
    m = Maillage()
    m.boite("socle", (3.0, 0.35, 0.3), (0, 0.17, 0))
    m.boite("brique", (0.55, 2.1, 0.55), (-1.5, 1.05, 0))
    m.boite("fondation", (0.7, 0.14, 0.7), (-1.5, 2.15, 0))
    m.cylindre("fondation", 0.24, 0.05, 0.35, (-1.5, 2.4, 0), n=8)
    for y in (0.45, 1.75):
        m.boite("fer", (2.5, 0.06, 0.05), (0, y, 0))
    for i in range(6):
        x = -1.1 + i * 0.44
        m.boite("fer", (0.055, 1.75, 0.055), (x, 1.2, 0))
        m.cylindre("fer", 0.06, 0.0, 0.2, (x, 2.17, 0), n=4)
        if i < 5:
            anneau(m, "fer", x + 0.22, 1.42, 0.15)
            anneau(m, "fer", x + 0.22, 0.75, 0.15)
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
travaux.append(("maison_thatcher", 12.5, maison_thatcher))
travaux.append(("portail_thatcher", 4.0, portail_thatcher))
travaux += [("ecole", 14.0, ecole), ("eglise", 10.0, eglise), ("maison_village", 7.0, maison_village), ("maison_etage", 9.0, maison_etage),
            ("cabane_huck", 6.0, cabane), ("entrepot", 11.0, entrepot), ("manoir_douglas", 16.0, manoir), ("grille_douglas", 3.0, grille_douglas)]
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
                "socle": (0.4, 0.3, 0.25), "volet_fin": (0.3, 0.3, 0.2), "ferrure": (0.2, 0.2, 0.2), "mur_vertical": (0.7, 0.55, 0.36), "pot": (0.7, 0.35, 0.2)}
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
