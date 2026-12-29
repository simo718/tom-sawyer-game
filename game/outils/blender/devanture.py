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
    m.boite("planches", (w + 0.5, 0.1, 0.3), (cx, 0.12, 0.1))  # seuil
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


def balustre(m, x, y, z, h):
    """Balustre tourné : pied fin, ventre rond, col fin."""
    for y0, y1, r0, r1 in ((0.0, 0.12, 0.045, 0.03), (0.12, 0.36, 0.03, 0.062), (0.36, 0.62, 0.062, 0.028), (0.62, 1.0, 0.028, 0.04)):
        m.cylindre("corniche", r0, r1, (y1 - y0) * h, (x, y + (y0 + y1) / 2 * h, z), n=6)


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


def etalage(m, genre, cx, cy, w, h, rng):
    """Marchandises derrière la vitre (posées juste devant le plan de verre, en faible relief) : étagères et objets en rangs."""
    z = -EP + 0.028
    bas = cy - h / 2
    for k, y in enumerate((bas + 0.02, bas + h * 0.36, bas + h * 0.69)):
        m.boite("bois", (w - 0.04, 0.035, 0.025), (cx, y, z))
        x = cx - w / 2 + 0.12
        while x < cx + w / 2 - 0.1:
            u = rng.random()
            y0 = y + 0.018
            if genre == "pain":
                l = rng.uniform(0.17, 0.26)
                m.cylindre("pain", 0.075, 0.05, 0.12, (x, y0 + 0.055, z), n=8) if u < 0.5 else m.cylindre("pain", 0.05, 0.05, l, (x, y0 + 0.05, z), n=7, rot=(0, 0, 90))
                x += l + 0.03
            elif genre == "viande":
                m.boite("viande", (0.13, 0.26, 0.03), (x, y + h * 0.2, z), (0, 0, rng.uniform(-6, 6)))
                x += 0.24
            elif u < 0.4:   # bocal
                m.cylindre(("tomate", "courge", "chou", "toile")[rng.randrange(4)], 0.055, 0.055, 0.14, (x, y0 + 0.07, z), n=8)
                m.cylindre("bois", 0.05, 0.05, 0.03, (x, y0 + 0.155, z), n=8)
                x += 0.14
            elif u < 0.7:   # boîte ou livre de compte
                l, hh = rng.uniform(0.12, 0.2), rng.uniform(0.1, 0.22)
                m.boite(("toile", "bois", "tomate")[rng.randrange(3)], (l, hh, 0.03), (x + l / 2 - 0.05, y0 + hh / 2, z))
                x += l + 0.03
            elif u < 0.88:  # petit sac
                m.cylindre("toile", 0.085, 0.045, 0.2, (x, y0 + 0.1, z), n=8)
                x += 0.2
            else:
                x += 0.15


ETALAGES = {"boulangerie": "pain", "boucherie": "viande", "epicerie": "divers", "rogers": "divers", "docteur": "divers"}


def battants(m, cx, w):
    """Portes battantes du saloon, à lames, devant une salle sombre."""
    m.boite("salle", (w, 2.4, 0.05), (cx, 1.3, -0.07))
    for s in (-1, 1):
        x = cx + s * w / 4
        l = w / 2 - 0.05
        for k in (-1, 1):
            m.boite("bois", (0.07, 1.15, 0.045), (x + k * (l / 2 - 0.035), 1.18, 0.02))
        for y in (0.64, 1.16, 1.70):
            m.boite("bois", (l, 0.08, 0.045), (x, y, 0.02))
        for i in range(9):
            y = 0.72 + i * 0.105 + (0.05 if i > 3 else 0)
            m.boite("bois", (l - 0.13, 0.085, 0.02), (x, y, 0.02), (35, 0, 0))
        m.boite("bois", (l * 0.6, 0.09, 0.04), (x + s * l * 0.15, 1.78, 0.02), (0, 0, s * 12))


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
        if lieu["id"] in ETALAGES:
            etalage(m, ETALAGES[lieu["id"]], vx, 1.95, vw, vh, rng)
    if saloon:
        m.mats.pop("porte", None)
        battants(m, porte_x, pw)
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
    if True:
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
        if saloon:  # le panneau jaune en arc, debout au bord de l'auvent (ép. 10 21:28)
            arc = lambda rx, ry: [(-rx, 3.42)] + [(-rx * math.cos(math.pi * i / 16), 3.62 + ry * math.sin(math.pi * i / 16)) for i in range(17)] + [(rx, 3.42)]
            extrusion(m, "corniche", arc(2.35, 1.15), zs - 0.02, zs + 0.04)
            extrusion(m, "panneau", arc(2.2, 1.0), zs + 0.03, zs + 0.08)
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


def ferme():
    """La ferme du grand pré (ep. 10, 18:24) : grange basse rouge-brun à toit presque noir, une petite lucarne carrée
    au pignon, une crête de bois en dents, et un appentis bas à côté. Repère : pignon sur +z."""
    rng = random.Random(1018)
    m = Maillage()
    W, D, H = 9.0, 10.0, 2.7
    pente = math.tan(math.radians(40))
    for (cx, cz, w, d, h) in ((0.0, 0.0, W, D, H), (8.4, -6.5, 3.6, 4.2, 1.5)):
        montee = w / 2 * pente
        m.cadre((cx, 0, cz))
        m.boite("fondation", (w + 0.15, 0.3, d + 0.15), (0, 0.15, 0))
        m.boite("mur", (w - 0.2, h - 0.3, d - 0.2), (0, 0.3 + (h - 0.3) / 2, 0))
        m.prisme("mur", w - 0.2, montee, d - 0.2, (0, h, 0))
        pignon = lambda x, w=w, h=h, montee=montee: h + montee * (1 - 2 * abs(x) / w) - 0.12
        for pos, rot, lng, haut in (((cx, 0, cz + d / 2), 0, w, pignon), ((cx, 0, cz - d / 2), 180, w, pignon),
                                    ((cx - w / 2, 0, cz), -90, d, lambda x, h=h: h - 0.08), ((cx + w / 2, 0, cz), 90, d, lambda x, h=h: h - 0.08)):
            m.cadre(pos, rot)
            planches_verticales(m, lng, 0.3, haut, pas=0.32)
        m.cadre((cx, 0, cz))
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.boite("poteau", (0.18, h - 0.3, 0.18), (sx * w / 2, 0.3 + (h - 0.3) / 2, sz * d / 2))
        versant_z = [(-d / 2 - 0.4, d / 2 + 0.4, 0.5)]
        for s in (-1, 1):
            versant(m, s, 0.0, h + montee, w / 2, pente, versant_z, rng, rang=0.45)
        rives(m, 0.0, h + montee, w / 2, pente, d / 2 + 0.42, 0.5)
        if w > 5:
            z = -d / 2
            while z < d / 2:
                m.boite("poteau", (0.1, 0.42, 0.12), (0, h + montee + 0.25, z), (rng.uniform(-8, 8), 0, 0))
                z += 0.6
            m.boite("poteau", (0.12, 0.1, d + 0.4), (0, h + montee + 0.14, 0))
    m.cadre((0, 0, D / 2 + 0.03))
    y = H + 1.5
    m.boite("cadre", (0.78, 0.78, 0.08), (0, y, 0))
    m.boite("salle", (0.56, 0.56, 0.1), (0, y, 0.01))
    m.boite("cadre", (0.05, 0.56, 0.12), (0, y, 0.02))
    # La porte basse sur le long côté.
    m.cadre((-W / 2 - 0.04, 0, 1.5), -90)
    m.boite("porte", (1.5, 2.0, 0.08), (0, 1.3, 0))
    m.boite("poteau", (1.7, 0.14, 0.12), (0, 2.36, 0.02))
    m.cadre((0, 0, 0))
    return m


# --------------------------------------------------------------------------
# Puits de la place (ep01-1881-puits-place-du-village.png) : margelle de briques sous une pergola de bois à
# contrefiches en Y et lattes, treuil à manivelle, pavage de galets. Repère : centre du puits.
# --------------------------------------------------------------------------

def puits():
    """Le puits de la place (ép. 5 01:39, 33 09:31, 40 02:21) : margelle de briques et treuil sous une longue treille couverte de vigne,
    dalles grises irrégulières, chemin de planches, seaux. Le grand arbre est planté par village.gd."""
    m = Maillage()
    rng = random.Random(1881)
    m.cadre((0, 0, 0))
    for x0, z0, x1, z1 in ((-4.3, -2.9, 4.3, 2.9),):
        m.boite("joint", (x1 - x0 - 0.3, 0.03, z1 - z0 - 0.3), ((x0 + x1) / 2, 0.012, (z0 + z1) / 2))
    placed = []
    for _ in range(9000):
        if len(placed) >= 190:
            break
        r = rng.uniform(0.22, 0.46)
        x, z = rng.uniform(-4.4, 4.4), rng.uniform(-3.0, 3.0)
        if math.hypot(x, z) < 1.1 + r * 0.6 or any(math.hypot(x - px, z - pz) < (r + pr) * 0.92 for px, pz, pr in placed):
            continue
        placed.append((x, z, r))
        m.cylindre("pave", r, r * 0.94, 0.05 + rng.uniform(0, 0.03), (x, 0.03, z), n=rng.choice((5, 6, 7)), rot=(0, rng.uniform(0, 360), 0))
    for i in range(12):   # le chemin de planches qui longe la treille
        m.boite("planches", (0.3, 0.05, 1.1), (-2.0 + i * 0.36, 0.085, 2.45), (0, rng.uniform(-1.5, 1.5), 0))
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
    # La treille : deux rangs de trois poteaux fins à contrefiches, deux longues poutres, des chevrons serrés qui débordent.
    hp = 2.85
    for sz in (-1, 1):
        for px in (-2.9, 0.0, 2.9):
            pz = sz * 1.9
            m.boite("poteau", (0.13, hp, 0.13), (px, hp / 2, pz))
            for s2 in (-1, 1):
                m.boite("poteau", (0.08, 0.95, 0.08), (px + s2 * 0.34, hp - 0.34, pz), (0, 0, 45 * -s2))
            m.boite("poteau", (0.08, 0.95, 0.08), (px, hp - 0.34, pz - sz * 0.34), (45 * -sz, 0, 0))
        m.boite("poteau", (6.8, 0.15, 0.11), (0, hp + 0.07, sz * 1.9))
    for px in (-2.9, 0.0, 2.9):
        m.boite("poteau", (0.11, 0.13, 4.0), (px, hp + 0.16, 0))
    for i in range(17):
        m.boite("planches", (0.07, 0.07, 4.7), (-3.4 + i * 6.8 / 16, hp + 0.26, 0), (0, rng.uniform(-0.8, 0.8), 0))
    for z in (-1.3, -0.45, 0.45, 1.3):
        m.boite("planches", (7.0, 0.05, 0.06), (0, hp + 0.32, z))
    # Vigne : feuilles en paquets sur les chevrons (on voit le ciel entre eux) et en retombées au bord.
    paquets = [(rng.uniform(-3.4, 3.4), rng.uniform(-2.2, 2.2)) for _ in range(30)]
    for i in range(1100):
        if i % 4:
            cx, cz = paquets[rng.randrange(len(paquets))]
            x, z = cx + rng.gauss(0, 0.28), cz + rng.gauss(0, 0.28)
            y = hp + 0.34 + rng.uniform(0, 0.2)
        else:
            cote = rng.randrange(4)
            x, z = ((rng.uniform(-3.4, 3.4), 2.3), (rng.uniform(-3.4, 3.4), -2.3), (3.45, rng.uniform(-2.3, 2.3)), (-3.45, rng.uniform(-2.3, 2.3)))[cote]
            y = hp + 0.34 - rng.random() ** 2 * 0.6
        t = rng.uniform(0.13, 0.25)
        m.boite("feuille", (t, 0.012, t * 0.8), (x, y, z), (rng.uniform(-50, 50), rng.uniform(0, 360), rng.uniform(-50, 50)))
    for x, z, h in ((1.55, 0.9, 0.34), (1.95, 0.45, 0.3), (-1.7, -0.8, 0.34)):   # les seaux
        m.cylindre("bois", 0.17, 0.21, h, (x, 0.08 + h / 2, z), n=10)
        m.cylindre("joint", 0.18, 0.18, 0.02, (x, 0.08 + h + 0.005, z), n=10)
        for y in (0.14, 0.08 + h - 0.05):
            m.cylindre("boiserie", 0.215, 0.215, 0.025, (x, y, z), n=10)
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
# Maison de Tante Polly, d'après l'animé (ép. 47 03:17, 32 22:53, 25 11:26, 26 02:11, 09 05:29) : bloc avant et aile
# en T, toits croisés, fronton sur la façade, porche en croupe, porche de cuisine, annexe à terrasse, escalier, remise.
# Repère : façade sur z = 0 vers +z, corps en z < 0, x vers la droite vu de face.
# Cotes en dur : mêmes cotes dans cour_polly.gd (collisions). Changer les deux ensemble.
# --------------------------------------------------------------------------

def extrusion(m, mat, poly, z0, z1):
    """Volume CONVEXE : polygone (x, y) étiré de z0 à z1."""
    n = len(poly)
    pts = [(x, y, z0) for x, y in poly] + [(x, y, z1) for x, y in poly]
    m._ajouter(mat, pts, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])


JOINTS = True  # faux : planches d'un seul tenant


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
            if JOINTS and d[0] - g[0] > 3.2:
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


RIDEAUX = False  # mis à vrai par les maisons habitées


def rideaux(m, cx, y0, w, h, z):
    """Deux rideaux clairs noués aux deux tiers, juste devant la vitre."""
    if not RIDEAUX:
        return
    for s in (-1, 1):
        prof = [(1.0, 0.5), (0.93, 0.5), (0.93, 0.25), (0.4, 0.17), (0.0, 0.16)]
        for (ya, la), (yb, lb) in zip(prof, prof[1:]):
            m._ajouter("rideau", [(cx + s * w / 2, y0 + ya * h, z), (cx + s * w / 2, y0 + yb * h, z), (cx + s * (w / 2 - lb * w), y0 + yb * h, z), (cx + s * (w / 2 - la * w), y0 + ya * h, z)],
                       [(0, 1, 2, 3) if s < 0 else (3, 2, 1, 0)], convexe=False)


def jardiniere(m, cx, y0, w):
    """Bac à fleurs sous une fenêtre dont l'appui est à y0 (les fleurs sont posées par Godot : Abords.grimpant)."""
    m.boite("porte", (w + 0.3, 0.2, 0.24), (cx, y0 - 0.2, 0.16))
    m.boite("porte", (w + 0.36, 0.05, 0.28), (cx, y0 - 0.1, 0.17))
    for s in (-1, 1):
        m.boite("cadre", (0.06, 0.2, 0.16), (cx + s * w * 0.35, y0 - 0.38, 0.08))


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
    rideaux(m, cx, cy - h / 2, w, h, -EP + 0.036)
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


def entre(m, mat, a, b, l, h):
    """Pièce de bois droite de a à b : largeur l (à plat), hauteur h."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = d.cross(Vector((0, 1, 0)))
    u = (u.normalized() if u.length > 0.01 else Vector((1, 0, 0))) * l / 2
    v = u.cross(d).normalized() * h / 2
    m._ajouter(mat, [p + s * u + t * v for p in (a, b) for t in (-1, 1) for s in (-1, 1)], FACES)


def extrusion_x(m, mat, poly, x0, x1):
    """Volume convexe : polygone (z, y) étiré de x0 à x1."""
    n = len(poly)
    m._ajouter(mat, [(x, y, z) for x in (x0, x1) for z, y in poly],
               [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])


def fenetre_brune(m, cx, y0, w, h, volets=False):
    """Fenêtre de l'animé : encadrement brun, 2 x 4 carreaux à petits bois ocre, volets persiennés si demandé."""
    e, cy = 0.10, y0 + h / 2
    for s in (-1, 1):
        m.boite("encadrement", (e, h + 2 * e, 0.15), (cx + s * (w + e) / 2, cy, 0.0))
        m.boite("encadrement", (w, e, 0.15), (cx, cy + s * (h + e) / 2, 0.0))
    m.boite("encadrement", (w + 2 * e + 0.12, 0.08, 0.22), (cx, y0 + h + e + 0.03, 0.02))
    m.boite("encadrement", (w + 2 * e + 0.12, 0.07, 0.24), (cx, y0 - e - 0.02, 0.03))
    m.plan("vitre", w, h, (cx, cy, -EP + 0.03))
    m.boite("fin", (0.05, h, 0.03), (cx, cy, -EP + 0.055))
    for j in (1, 2, 3):
        m.boite("fin" if j != 2 else "encadrement", (w, 0.08 if j == 2 else 0.05, 0.04), (cx, y0 + j * h / 4, -EP + 0.055))
    if volets:
        lv, hv = w * 0.47, h + 0.16
        for s in (-1, 1):
            x = cx + s * (w / 2 + e + lv / 2)
            m.boite("volet", (lv, hv, 0.05), (x, cy, 0.06))
            for k in (-1, 1):
                m.boite("volet", (0.07, hv, 0.035), (x + k * (lv / 2 - 0.035), cy, 0.095))
            for yy in (-hv / 2 + 0.05, 0.0, hv / 2 - 0.05):
                m.boite("volet", (lv - 0.14, 0.10, 0.035), (x, cy + yy, 0.095))
            for bloc in (-1, 1):
                for k in range(5):
                    m.boite("volet_fin", (lv - 0.14, 0.035, 0.02), (x, cy + bloc * hv / 4 + (k - 2) * (hv / 2 - 0.16) / 5, 0.09))
    return (cx, cy, w + 2 * e - 0.04, h + 2 * e - 0.04)


def persienne(m, cx, cy, w, h, n):
    """Aération ou volet fermé : panneau brun à lames dans son encadrement, posé sur les planches."""
    m.boite("encadrement", (w + 0.12, h + 0.12, 0.09), (cx, cy, 0.03))
    m.boite("encadrement", (w + 0.24, 0.06, 0.15), (cx, cy + h / 2 + 0.07, 0.04))
    m.boite("volet", (w, h, 0.03), (cx, cy, 0.075))
    for k in range(n):
        m.boite("volet_fin", (w - 0.04, 0.03, 0.02), (cx, cy + (k - (n - 1) / 2) * (h - 0.04) / n, 0.085))


def porte_brune(m, cx, y0, w, h, mat="porte"):
    """Porte à deux panneaux moulurés, encadrement brun."""
    e = 0.11
    for s in (-1, 1):
        m.boite("encadrement", (e, h + e, 0.16), (cx + s * (w + e) / 2, y0 + (h + e) / 2, 0.0))
    m.boite("encadrement", (w + 2 * e + 0.12, e, 0.2), (cx, y0 + h + e / 2, 0.02))
    m.boite(mat, (w, h, 0.05), (cx, y0 + h / 2, -0.05))
    for yy, hh in ((h * 0.23, h * 0.30), (h * 0.68, h * 0.46)):
        lp = w - 0.3
        m.boite(mat, (lp - 0.1, hh - 0.1, 0.03), (cx, y0 + yy, -0.015))
        for s in (-1, 1):
            m.boite("moulure", (0.025, hh, 0.012), (cx + s * lp / 2, y0 + yy, -0.02))
            m.boite("moulure", (lp, 0.025, 0.012), (cx, y0 + yy + s * hh / 2, -0.02))
    m.boite("ferrure", (0.06, 0.06, 0.08), (cx + w * 0.38, y0 + h * 0.44, 0.0))
    return (cx, y0 + (h + e) / 2, w + 2 * e - 0.04, h + e)


def versant(m, s, xf, yf, demi, pente, segments, rng, rang=0.34):
    """Un pan de toit, faîte en (xf, yf) le long de z, qui descend vers s. segments = (z0, z1, débord) qui se suivent :
    les rangs de bardeaux partent tous du faîte, donc ils restent alignés d'un segment à l'autre."""
    a = math.atan(pente)
    d, nrm, rz = Vector((s * math.cos(a), -math.sin(a), 0)), Vector((s * math.sin(a), math.cos(a), 0)), -s * math.degrees(a)
    h = Vector((xf, yf + 0.07, 0))
    lons = [(demi + deb) / math.cos(a) for _, _, deb in segments]
    for (z0, z1, deb), lon in zip(segments, lons):
        c = h + d * lon / 2 + nrm * 0.05
        m.boite("toit", (lon, 0.10, z1 - z0), (c.x, c.y, (z0 + z1) / 2), (0, 0, rz))
        if deb > 0:   # planche d'égout blanche
            c = h + d * lon - nrm * 0.03
            m.boite("cadre", (0.06, 0.18, z1 - z0), (c.x, c.y, (z0 + z1) / 2))
    for i in range(int(math.ceil(max(lons) / rang))):
        t0 = i * rang
        plages = []   # segments voisins encore couverts à ce rang
        for (z0, z1, _), lon in zip(segments, lons):
            if lon - t0 < 0.08:
                continue
            t1 = min(t0 + rang * 1.12, lon + 0.03)
            if plages and abs(plages[-1][1] - z0) < 0.001 and abs(plages[-1][2] - t1) < 0.001:
                plages[-1][1] = z1
            else:
                plages.append([z0, z1, t1])
        for z0, z1, t1 in plages:
            z = z0
            while z < z1 - 0.01:
                lz = min(rng.uniform(0.9, 2.4), z1 - z)
                if z1 - z - lz < 0.4:
                    lz = z1 - z
                p = h + d * ((t0 + t1) / 2 + rng.uniform(-0.01, 0.01)) + nrm * (0.125 + rng.uniform(-0.006, 0.006))
                m.boite("toit_clair" if rng.random() < 0.18 else "toit", (t1 - t0, 0.045, lz - 0.012), (p.x, p.y, z + lz / 2), (0, 0, rz - s * 4.5))
                z += lz


def rives(m, xf, yf, demi, pente, z, deb=0.0):
    """Les deux planches de rive blanches d'un pignon, jointes au faîte."""
    for s in (-1, 1):
        x = xf + s * (demi + deb)
        yb = yf - (demi + deb) * pente
        extrusion(m, "cadre", [(xf, yf + 0.13), (x, yb + 0.13), (x, yb - 0.15), (xf, yf - 0.19)], z - 0.05, z + 0.05)


def garde_corps(m, a, b, y, mat, barreau, h=0.9, pas=0.2, ep=0.055):
    """Main courante, lisse et barreaux entre a et b (x, z)."""
    for yy, l, hh in ((h, 0.11, 0.08), (0.13, 0.08, 0.07)):
        entre(m, mat, (a[0], y + yy, a[1]), (b[0], y + yy, b[1]), l, hh)
    nb = max(2, int(round(math.hypot(b[0] - a[0], b[1] - a[1]) / pas)))
    for i in range(1, nb):
        t = i / nb
        m.boite(barreau, (ep, h - 0.2, ep), (a[0] + (b[0] - a[0]) * t, y + (h + 0.13) / 2, a[1] + (b[1] - a[1]) * t))


def maison_polly():
    global JOINTS
    JOINTS = False                             # longues planches d'un seul tenant, comme dans l'animé
    m = Maillage()
    rng = random.Random(1980)
    k, B, H = EP, 0.0, 5.9                     # B : les planches descendent jusqu'au sol ; H : égout
    X, P, F = 3.8, 5.4, 8.2                    # bloc avant : demi-largeur, profondeur ; faîte (bloc et aile)
    ag, ad, Z = -1.4, 3.65, 11.9               # aile : gauche, droite, fond
    ac, ah = (ag + ad) / 2, (ad - ag) / 2
    p1, p2 = (F - H) / (P / 2), (F - H) / ah
    HC = 5.75                                  # les planches changent de forme ici (multiple de 0,25)
    # Volumes pleins derrière les planches.
    BLOC = sous(m, ORIGINE, (0, 0, -P / 2), 90)     # x local = -(z + P/2), z local = x
    q = P / 2 - k
    extrusion(m, "mur", [(-q, B), (q, B), (q, H), (0, F - 0.1), (-q, H)], -X + k, X - k)
    sous(m, ORIGINE)
    q = ah - k
    extrusion(m, "mur", [(ac - q, B), (ac + q, B), (ac + q, H), (ac, F - 0.1), (ac - q, H)], -Z + k, -k)
    pignon = lambda c, demi: (lambda y: (c - demi * min(1, (F - y) / (F - H)), c + demi * min(1, (F - y) / (F - H))))
    droit = lambda a, b: (lambda y: (a, b))
    bas, haut, hb, hh, lf = 1.0, 4.05, 1.65, 1.55, 0.95

    # Façade : trois fenêtres à volets à l'étage, une de chaque côté de la porte, fronton.
    o = [fenetre_brune(m, x, haut, lf, hh, True) for x in (-2.2, 0.27, 2.6)]
    o += [fenetre_brune(m, x, bas, lf, hb, True) for x in (-2.2, 2.5)] + [porte_brune(m, 0.25, 0.5, 1.0, 2.35)]
    clins(m, B, HC, droit(-X, X), o, rng)
    clins(m, HC, F - 0.15, pignon(ac, ah), [], rng)
    persienne(m, ac, 7.0, 0.36, 0.62, 7)
    # Flancs du bloc avant : aveugles, une aération sous le faîte.
    for x, r in ((X, 90), (-X, -90)):
        sous(m, ORIGINE, (x, 0, -P / 2), r)
        clins(m, B, HC, droit(-P / 2, P / 2), [], rng)
        clins(m, HC, F - 0.15, pignon(0, P / 2), [], rng)
        persienne(m, 0, 7.0, 0.36, 0.62, 7)
    # Dos du bloc avant, dans le renfoncement (x local = -x).
    sous(m, ORIGINE, (0, 0, -P), 180)
    clins(m, B, H, droit(-ag, X), [], rng)
    # Flanc droit de l'aile (x local = -z) : quatre fenêtres à volets sur la ruelle.
    sous(m, ORIGINE, (ad, 0, 0), 90)
    clins(m, B, H, droit(P, Z), [fenetre_brune(m, z, y, lf, h, True) for z in (7.3, 10.2) for y, h in ((bas, hb), (haut, hh))], rng)
    # Côté cuisine (x local = z) : deux fenêtres en haut, une sous le porche, sans volets.
    sous(m, ORIGINE, (ag, 0, 0), -90)
    clins(m, B, H, droit(-Z, -P), [fenetre_brune(m, z, haut, lf, hh) for z in (-7.6, -10.2)] + [fenetre_brune(m, -10.2, bas, lf, hb)], rng)
    # Pignon arrière (x local = -x) : porte d'étage sur la terrasse, fenêtres du côté de l'escalier.
    sous(m, ORIGINE, (0, 0, -Z), 180)
    clins(m, B, HC, droit(-ad, -ag), [porte_brune(m, -2.95, 2.97, 0.95, 2.2), fenetre_brune(m, 0.55, haut, lf, hh), fenetre_brune(m, 0.55, bas, lf, hb)], rng)
    clins(m, HC, F - 0.15, pignon(-ac, ah), [], rng)
    persienne(m, -ac + 0.35, 6.85, 0.36, 0.62, 7)
    sous(m, ORIGINE)
    # Planches d'angle blanches.
    for x, z in ((-X, 0), (X, 0), (-X, -P), (X, -P), (ag, -Z), (ad, -Z)):
        m.boite("cadre", (0.2, H - B, 0.2), (x - 0.05 * (1 if x > 0 else -1), (H + B) / 2, z - 0.05 * (1 if z == 0 else -1)))
    m.boite("cadre", (0.12, H - B, 0.12), (ag - 0.04, (H + B) / 2, -P - 0.04))    # creux du renfoncement

    # Toits croisés. Là où un toit entre dans l'autre, pas de débord : sinon il dépasserait des pignons.
    D = 0.3
    sous(m, BLOC)
    for s in (-1, 1):
        versant(m, s, 0, F, P / 2, p1, [(-X - D, ag, D), (ag, ad, -0.06), (ad, X + D, D)], rng)
    for z in (-X - D + 0.03, X + D - 0.03):
        rives(m, 0, F, P / 2, p1, z, D)
    sous(m, ORIGINE)
    for s in (-1, 1):
        versant(m, s, ac, F, ah, p2, [(-Z - D, -P, D), (-P, D, 0.0)], rng)
    rives(m, ac, F, ah, p2, D - 0.02, 0.04)
    rives(m, ac, F, ah, p2, -Z - D + 0.03, D)
    for base, x, z0, z1, p in ((BLOC, 0, -X - D, X + D, p1), (ORIGINE, ac, -Z - D, D, p2)):
        sous(m, base)
        for s in (-1, 1):
            m.boite("toit", (0.26, 0.07, z1 - z0), (x + s * 0.09, F + 0.19, (z0 + z1) / 2), (0, 0, -s * math.degrees(math.atan(p))))
    sous(m, ORIGINE)
    # Souches de brique toutes simples (ép. 32 22:53, ép. 47 03:17) : un fût droit, un rang de briques qui dépasse.
    for x, z, y1, l in ((2.5, -P / 2, 9.7, 0.72), (ac, -9.2, 9.45, 0.68)):
        m.boite("brique", (l, y1 - 7.5, l), (x, (y1 + 7.5) / 2, z))
        m.boite("brique", (l + 0.09, 0.2, l + 0.09), (x, y1 - 0.02, z))
        m.boite("ferrure", (l - 0.22, 0.02, l - 0.22), (x, y1 + 0.085, z))

    # Porche avant : plancher, jupe de lattes blanches, poteaux, potelets, garde-corps, toit en croupe.
    x0, x1, zp, S, T = -1.2, 3.7, 1.8, 0.5, 3.05
    for i in range(20):
        m.boite("plancher", ((x1 - x0) / 20 - 0.012, 0.08, zp + 0.05), (x0 + (i + 0.5) * (x1 - x0) / 20, S - 0.04, zp / 2))
    m.boite("socle", (x1 - x0 - 0.2, S - 0.1, zp - 0.12), ((x0 + x1) / 2, (S - 0.1) / 2, zp / 2 - 0.02))
    m.boite("cadre", (x1 - x0 + 0.02, 0.10, 0.05), ((x0 + x1) / 2, S - 0.13, zp))
    for i in range(25):
        x = x0 + 0.09 + i * (x1 - x0 - 0.18) / 24
        if not -0.4 < x < 0.9:
            m.boite("cadre", (0.15, S - 0.16, 0.04), (x, (S - 0.16) / 2, zp - 0.02))
    for x in (x0 + 0.02, x1 - 0.02):
        m.boite("cadre", (0.05, 0.10, zp), (x, S - 0.13, zp / 2))
        for i in range(9):
            m.boite("cadre", (0.04, S - 0.16, 0.15), (x, (S - 0.16) / 2, 0.1 + i * (zp - 0.2) / 8))
    pg, pd, zz = x0 + 0.1, x1 - 0.1, zp - 0.1
    for x in (pg, pd):
        m.boite("cadre", (0.17, T - S, 0.17), (x, (T + S) / 2, zz))
        m.boite("cadre", (0.24, 0.10, 0.24), (x, S + 0.05, zz))
        m.boite("cadre", (0.26, 0.10, 0.26), (x, T - 0.24, zz))
    for x in (-0.55, 1.05):
        m.boite("cadre", (0.17, 1.08, 0.17), (x, S + 0.54, zz))
        m.boite("cadre", (0.23, 0.06, 0.23), (x, S + 1.1, zz))
        m.cylindre("cadre", 0.10, 0.03, 0.12, (x, S + 1.18, zz), n=6)
    for a, b in (((pg, zz), (-0.55, zz)), ((1.05, zz), (pd, zz)), ((pg, 0), (pg, zz)), ((pd, 0), (pd, zz))):
        garde_corps(m, a, b, S, "cadre", "barreau", h=0.95, pas=0.21, ep=0.075)
    m.boite("cadre", (pd - pg + 0.2, 0.18, 0.16), ((pg + pd) / 2, T - 0.09, zz))
    for x in (pg, pd):
        m.boite("cadre", (0.16, 0.18, zz), (x, T - 0.09, zz / 2))
    e0, e1, ez = x0 - 0.28, x1 + 0.22, zp + 0.28
    m.boite("cadre", (e1 - e0, 0.10, ez), ((e0 + e1) / 2, T + 0.05, ez / 2))
    t0, t1, yt, yb = e0 + 0.75, e1 - 0.75, 3.75, T + 0.10
    m._ajouter("toit", [(e0 - 0.05, yb, 0), (e1 + 0.05, yb, 0), (e1 + 0.05, yb, ez + 0.05), (e0 - 0.05, yb, ez + 0.05), (t0, yt, 0), (t1, yt, 0)],
               [(0, 1, 2, 3), (0, 1, 5, 4), (3, 2, 5, 4), (0, 3, 4), (1, 2, 5)])

    def lame(mat, pts, dx=0.0):
        """Lame de 4 cm d'épaisseur dont le dessus passe par quatre points."""
        m._ajouter(mat, list(pts) + [(x + dx, y - 0.04, z) for x, y, z in pts],
                   [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])

    for i in range(6):                         # rangs de bardeaux de la croupe : devant, puis les deux côtés
        bord = []
        for t, e in ((i / 6, 0.012), (min((i + 1.1) / 6, 1.02), 0.05)):
            y, z = yt + (yb - yt) * t + e, ez * t + e * 0.5
            bord.append(((t0 + (e0 - t0) * t - e * 0.6, y, z), (t1 + (e1 - t1) * t + e * 0.6, y, z)))
        (g0, d0), (g1, d1) = bord
        lame("toit_clair" if i == 3 else "toit", (g0, d0, d1, g1))
        for a, b, s in ((g0, g1, 1), (d0, d1, -1)):
            lame("toit", (a, b, (b[0], b[1], 0.0), (a[0], a[1], 0.0)), s * 0.03)
    marches(m, 0.25, zp, 1.4, S, 3)
    for x in (-0.5, 1.0):                      # limons blancs des marches
        extrusion_x(m, "cadre", [(zp, 0), (zp + 0.98, 0), (zp + 0.98, 0.1), (zp, S - 0.02)], x - 0.03, x + 0.03)

    # Porche de cuisine : pièce fermée contre le bloc, partie ouverte au fond, toit commun presque plat.
    c0, zo, zc, Sc, Tm, Td = -3.5, -Z, -8.0, 0.3, 3.55, 3.15
    pc = (Tm - Td) / (ag - c0)
    extrusion(m, "mur", [(c0 + k, 0.05), (ag, 0.05), (ag, Tm - 0.02), (c0 + k, Td)], zc + k, -P)
    sous(m, ORIGINE, (c0, 0, 0), -90)
    clins(m, 0.0, Td, droit(zc, -P), [], rng)
    sous(m, ORIGINE, (0, 0, zc), 180)
    clins(m, 0.0, Tm - 0.05, lambda y: (-ag, -c0 if y <= Td else -ag + (Tm - y) / pc), [porte_brune(m, 2.5, Sc, 1.0, 2.35, "porte_jaune")], rng)
    sous(m, ORIGINE)
    m.boite("cadre", (0.16, Td, 0.16), (c0 + 0.02, Td / 2, zc + 0.02))
    for i in range(9):
        m.boite("plancher", ((ag - c0) / 9 - 0.012, 0.08, zc - zo), (c0 + (i + 0.5) * (ag - c0) / 9, Sc - 0.04, (zc + zo) / 2))
    m.boite("socle", (ag - c0 - 0.08, Sc - 0.08, zc - zo - 0.06), ((c0 + ag) / 2, (Sc - 0.08) / 2, (zc + zo) / 2))
    m.boite("cadre", (0.17, Td - Sc, 0.17), (c0 + 0.1, (Td + Sc) / 2, zo + 0.1))
    m.boite("cadre", (0.14, 0.2, zc - zo), (c0 + 0.1, Td - 0.1, (zc + zo) / 2))
    m.boite("cadre", (ag - c0, 0.16, 0.12), ((c0 + ag) / 2, Td - 0.08, zo + 0.1))
    extrusion(m, "mur", [(ag, Td), (c0 + 0.1, Td), (ag, Tm)], zo + 0.06, zo + 0.14)
    for i in range(8):                         # dessous du toit : lambris blanc
        x = ag - (i + 0.5) * 0.26
        y = Tm - (ag - x) * pc
        entre(m, "cadre", (x, y, zo + 0.02), (x, y, zc), 0.25, 0.03)
    versant(m, -1, ag, Tm - 0.02, ag - c0, pc, [(zo - 0.2, -P - 0.02, 0.28)], rng, rang=0.36)
    entre(m, "cadre", (ag, Tm + 0.04, zo - 0.18), (c0 - 0.28, Td - 0.28 * pc + 0.04, zo - 0.18), 0.08, 0.17)
    for i in range(7):                         # rampe de planches
        x = c0 + 0.12 + (i + 0.5) * 1.8 / 7
        entre(m, "bois", (x, Sc - 0.03, zo + 0.02), (x, 0.0, zo - 0.92), 1.8 / 7 - 0.015, 0.06)

    # Annexe basse à toit-terrasse, contre le pignon arrière.
    a0, a1, za, ha = 0.2, ad, -14.3, 2.95
    m.boite("mur", (a1 - a0 - 2 * k, ha - 0.1, -Z - za - k), ((a0 + a1) / 2, (ha - 0.1) / 2, (za - Z + k) / 2))
    m.boite("cadre", (a1 - a0 + 0.2, 0.13, -Z - za + 0.1), ((a0 + a1) / 2, ha - 0.065, (za - Z) / 2 - 0.05))
    sous(m, ORIGINE, (0, 0, za), 180)
    clins(m, 0.0, ha - 0.12, droit(-a1, -a0), [], rng)
    persienne(m, -2.9, 1.8, 0.6, 1.0, 11)
    sous(m, ORIGINE, (a0, 0, 0), -90)
    clins(m, 0.0, ha - 0.12, droit(za, -Z), [], rng)
    sous(m, ORIGINE, (a1, 0, 0), 90)
    clins(m, 0.0, ha - 0.12, droit(Z, -za), [], rng)
    sous(m, ORIGINE)
    for x in (a0 + 0.05, a1 - 0.05):
        m.boite("cadre", (0.2, ha - 0.12, 0.2), (x, (ha - 0.12) / 2, za + 0.05))
    # Balustrade brune de la terrasse, ouverte sur l'escalier.
    r0, r1, rz, zi = a0 + 0.06, a1 - 0.06, za + 0.06, -13.2      # zi : bord intérieur de l'escalier
    for x, z in ((r0, rz), (r1, rz), (r1, -Z - 0.08), (r0, zi), (r0, -Z - 0.08)):
        m.boite("bois", (0.11, 1.0, 0.11), (x, ha + 0.5, z))
    for a, b in (((r0, rz), (r1, rz)), ((r1, rz), (r1, -Z - 0.08)), ((r0, zi), (r0, -Z - 0.08))):
        garde_corps(m, a, b, ha, "bois", "bois", h=0.95, pas=0.36, ep=0.075)
    # Escalier : deux limons, treize marches, rampes et poteaux.
    e_h, e_b, zg, zd = a0, -3.1, -14.25, -13.25
    for i in range(13):
        m.boite("bois", (0.30, 0.055, zd - zg - 0.1), (e_h - (i + 0.5) * (e_h - e_b) / 13, ha * (1 - (i + 1) / 14), (zg + zd) / 2))
    for z in (zg + 0.04, zd - 0.04):
        entre(m, "bois", (e_h, ha - 0.14, z), (e_b, 0.10, z), 0.07, 0.30)
        entre(m, "bois", (e_h, ha + 0.95, z), (e_b, 0.98, z), 0.10, 0.10)
        m.boite("bois", (0.12, 1.06, 0.12), (e_b + 0.05, 0.53, z))
        for t, sol in ((0.25, False), (0.6, True), (0.82, False)):   # celui du milieu descend jusqu'au sol
            x, y = e_b + (e_h - e_b) * t, ha * t
            y0 = 0.0 if sol else y + 0.05
            m.boite("bois", (0.12 if sol else 0.07, y + 0.95 - y0, 0.12 if sol else 0.07), (x, (y + 0.95 + y0) / 2, z))

    # Remise à un pan : bas côté maison, haut côté dehors, porte de planches vers l'arrière.
    s0, s1, z0, z1, yh, yl = -6.0, -4.3, -6.6, -4.9, 2.4, 1.9
    pr = (yh - yl) / (s1 - s0)
    extrusion(m, "mur", [(s0 + k, 0), (s1 - k, 0), (s1 - k, yl), (s0 + k, yh - 0.03)], z0 + k, z1 - k)
    bout = lambda y: s1 if y <= yl else max(s1 - (y - yl) / pr, s0 + 0.02)
    sous(m, ORIGINE, (0, 0, z1))
    clins(m, 0.0, yh - 0.02, lambda y: (s0, bout(y)), [], rng)
    sous(m, ORIGINE, (0, 0, z0), 180)
    clins(m, 0.0, yh - 0.02, lambda y: (-bout(y), -s0), [], rng)
    cx = -(s0 + s1) / 2
    m.boite("moulure", (0.92, 1.72, 0.02), (cx, 0.9, 0.045))
    for i in range(5):
        m.boite("cadre", (0.172, 1.7, 0.05), (cx - 0.36 + i * 0.18, 0.9, 0.07))
    for s in (-1, 1):
        m.boite("cadre", (0.09, 1.82, 0.12), (cx + s * 0.50, 0.91, 0.05))
    m.boite("cadre", (1.09, 0.09, 0.12), (cx, 1.83, 0.05))
    m.boite("ferrure", (0.16, 0.05, 0.05), (cx - 0.3, 0.95, 0.11))
    sous(m, ORIGINE, (s1, 0, 0), 90)
    clins(m, 0.0, yl, droit(-z1, -z0), [], rng)
    sous(m, ORIGINE, (s0, 0, 0), -90)
    clins(m, 0.0, yh, droit(z0, z1), [], rng)
    sous(m, ORIGINE)
    for x, y in ((s0 + 0.03, yh), (s1 - 0.03, yl)):
        for z in (z0 + 0.03, z1 - 0.03):
            m.boite("cadre", (0.15, y - 0.02, 0.15), (x, y / 2, z))
    versant(m, 1, s0 - 0.18, yh + 0.18 * pr - 0.04, s1 - s0 + 0.18, pr, [(z0 - 0.15, z1 + 0.15, 0.18)], rng, rang=0.36)
    for z in (z0 - 0.13, z1 + 0.13):
        entre(m, "cadre", (s0 - 0.18, yh + 0.18 * pr + 0.02, z), (s1 + 0.18, yl - 0.18 * pr + 0.02, z), 0.06, 0.14)
    m.boite("cadre", (0.06, 0.16, z1 - z0 + 0.3), (s0 - 0.19, yh + 0.18 * pr, (z0 + z1) / 2))
    return m


def ouverture_arc(m, cx, y0, w, h, porte=False, cols=2, rangs=4, pointe=False):
    """Fenêtre (ou porte vitrée) à linteau cintré, posée à y0. Rend l'ouverture pour clins()."""
    e, r, n = 0.12, w * (0.62 if pointe else 0.32), 8
    ys = y0 + h - r
    haut = y0 + h + e
    for s in (-1, 1):
        yc = ys + 0.1 if pointe else haut
        m.boite("cadre", (e, yc - y0, 0.16), (cx + s * (w / 2 + e / 2), (yc + y0) / 2, 0.0))
        if pointe:
            m.boite("mur", (e, haut - yc, 0.1), (cx + s * (w / 2 + e / 2), (haut + yc) / 2, -0.02))
    arc = [(cx - w / 2 + w * i / n, ys + r * ((1 - abs(2 * i / n - 1) ** 1.4) if pointe else math.sin(math.pi * i / n) ** 0.8)) for i in range(n + 1)]
    for a, b in zip(arc, arc[1:]):
        extrusion(m, "mur" if pointe else "cadre", [a, b, (b[0], haut), (a[0], haut)], -0.09, 0.03 if pointe else 0.08)
        if pointe:  # le cadre suit l'ogive
            extrusion(m, "cadre", [a, b, (b[0], min(b[1] + 0.13, haut)), (a[0], min(a[1] + 0.13, haut))], -0.05, 0.09)
    if not pointe:
        m.boite("cadre", (w + 0.5, 0.09, 0.24), (cx, haut + 0.04, 0.02))
    m.boite("vitre", (w, h, 0.02), (cx, y0 + h / 2, -EP + 0.02))
    if not porte:
        rideaux(m, cx, y0, w, h, -EP + 0.035)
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
    """Maison ocre de la capture « vue-du-chemin », longtemps prise pour celle de Becky : c'est sans doute une voisine
    (audit du 28/12/2026). Modèle gardé, plus posé dans le jeu. Long toit pentu, pignon à baies cintrées sur le chemin (+z),
    porte sous un avant-corps à pignon et lucarne côté jardin (-x), tour carrée derrière, haute cheminée."""
    global RIDEAUX
    RIDEAUX = True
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
    for x in (2.0, 4.4):
        jardiniere(m, x, 1.15, 0.95)
    o.append((xa, 2.0, la - 0.2, 3.4))
    clins(m, B, H, lambda y: (-D / 2, D / 2), o, rng)
    # Avant-corps à pignon : planches verticales, porte vitrée, petite baie au-dessus.
    m.boite("socle", (la + 0.1, B, av + 0.1), (xa, B / 2, av / 2))
    extrusion(m, "mur", [(xa - la / 2 + k, B), (xa + la / 2 - k, B), (xa + la / 2 - k, ha), (xa, fa - 0.08), (xa - la / 2 + k, ha)], -2.6, av - k)
    base = m.R.copy(), m.t.copy()
    m.cadre((-xs - av, 0, 0), -90)
    # Vraie porte d'entrée à panneaux et lanterne (la porte vitrée faisait « fenêtre »).
    m.boite("ferrure", (0.05, 0.05, 0.22), (xa - 0.98, B + 2.05, 0.1))
    m.boite("ferrure", (0.17, 0.05, 0.17), (xa - 0.98, B + 1.98, 0.2))
    m.boite("lueur", (0.12, 0.24, 0.12), (xa - 0.98, B + 1.83, 0.2))
    m.boite("ferrure", (0.17, 0.04, 0.17), (xa - 0.98, B + 1.7, 0.2))
    o = [ouvrir(m, ("p", xa, B + 0.02, 1.1, 2.3)), ouverture_arc(m, xa, 3.75, 0.7, 1.0, rangs=3)]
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
    jardiniere(m, xl, 3.75, 0.8)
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


def arche(m, x0, x1, sol, haut, balustres=False):
    """Une travée de galerie : arc de bois clair sous une poutre droite, coins en bardage (épisodes 3 et 5)."""
    e = 0.17
    a0, a1 = x0 + e / 2, x1 - e / 2
    r = min(0.95, (a1 - a0) * 0.46)
    n = 12
    arc = [(a0 + (a1 - a0) * (1 - math.cos(math.pi * i / n)) / 2, haut - 0.14 - r + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for a, b in zip(arc, arc[1:]):
        extrusion(m, "mur", [a, b, (b[0], haut), (a[0], haut)], -0.05, 0.03)
        extrusion(m, "cadre", [a, b, (b[0], min(b[1] + 0.13, haut)), (a[0], min(a[1] + 0.13, haut))], -0.08, 0.08)
    for x in (x0, x1):
        m.boite("cadre", (e, haut - sol, e), (x, (haut + sol) / 2, 0))
        m.boite("cadre", (e + 0.08, 0.12, e + 0.08), (x, sol + 0.06, 0))
    m.boite("cadre", (x1 - x0 + e, 0.18, 0.2), ((x0 + x1) / 2, haut + 0.07, 0))
    if balustres:
        m.boite("cadre", (a1 - a0, 0.08, 0.1), ((a0 + a1) / 2, sol + 0.86, 0))
        m.boite("cadre", (a1 - a0, 0.05, 0.07), ((a0 + a1) / 2, sol + 0.12, 0))
        nb = int((a1 - a0) / 0.19)
        for i in range(1, nb):
            m.boite("barreau", (0.055, 0.7, 0.055), (a0 + (a1 - a0) * i / nb, sol + 0.48, 0))


def maison_becky():
    """La maison de Becky telle que l'animé la montre (épisode 3 à 11:24, épisode 5 à 7:35, capture « jardin-caesar ») :
    bardage bleu-vert, étage en débord au-dessus d'une grande baie à petits carreaux, long pan de toit qui descend sur
    le porche, galerie à arches de bois clair à droite. Façade vers +z. Mesures : docs/10-audit-anime.md."""
    global RIDEAUX, JOINTS
    RIDEAUX, JOINTS = True, False            # longues planches d'un seul tenant
    m = Maillage()
    rng = random.Random(1980)
    k, S = EP, 0.3                             # S : hauteur du plancher du porche
    zf, zd, zr = 3.75, 4.25, -3.75             # mur de façade, étage en débord, arrière
    xg, xd, xp, xq = -7.4, -3.6, -1.9, 0.6     # gauche, fin du débord, porche
    xc, F, p, E = -5.1, 8.0, 0.85, 2.9         # faîte de l'aile, pente, plafond du rez-de-chaussée
    gx = lambda y: max(xg, xc - (F - y) / p)
    dx = lambda y: xc + (F - y) / p
    # Corps de droite, faîte le long de la façade ; son mur est le fond du porche et de la galerie.
    x0, x1, zm, zb = xp, 8.2, -0.2, -4.6      # mur du fond du porche et de la galerie, arrière du corps
    xb = xg + 0.5                              # le rez-de-chaussée est en retrait de 50 cm sous l'étage
    cx = (x0 + x1) / 2
    corps(m, rng, sous(m, ORIGINE, (cx, 0, (zm + zb) / 2), 90), zm - zb, x1 - x0, S, 5.45, 7.6,
          ga=[("q", 4.38 - cx, S + 0.02, 1.1, 2.1), ("f", 6.95 - cx, 1.05, 1.25, 1.45, 4, 4),
              ("v", 3.0 - cx, 4.0, 0.95, 1.2, 3, 4), ("v", 6.3 - cx, 4.0, 0.95, 1.2, 3, 4)],
          av=[("v", 0, 1.2, 1.0, 1.45, 3, 4), ("v", 0, 4.0, 0.95, 1.2, 3, 4)],
          dr=[("v", x, y, 0.95, 1.3, 3, 4) for x in (-3.4, -0.4) for y in (1.2, 3.95)])
    sous(m, ORIGINE)
    # Le socle descend plus bas que le sol : la colline baisse un peu derrière la maison.
    m.boite("socle", (x1 - x0 + 0.1, 0.8, zm - zb), (cx, -0.12, (zm + zb) / 2))
    m.boite("socle", (xp - xb + 0.1, 0.8, zf - zr + 0.1), ((xb + xp) / 2 - 0.05, -0.1, 0))
    # Aile de gauche.
    m.boite("mur", (xp - xb - 2 * k, E - S, zf - zr - 2 * k), ((xb + xp) / 2, (E + S) / 2, 0))
    extrusion(m, "mur", [(xg + k, E), (xq, E), (xq, F - (xq - xc) * p - 0.1), (xc, F - 0.1), (xg + k, F - (xc - xg) * p - 0.02)], zr + k, zf - k)
    extrusion(m, "mur", [(xg + k, E), (xd - k, E), (xd - k, F - (xd - xc) * p - 0.1), (xc, F - 0.1), (xg + k, F - (xc - xg) * p - 0.02)], zf - k, zd - k)
    m.boite("mur", (0.1, F - (xd - xc) * p - E, zd - zf), (xd - 0.05, (E + F - (xd - xc) * p) / 2, (zf + zd) / 2))
    # Rez-de-chaussée : la grande baie, puis le mur où monte la plante.
    bx, bl, by, bh = -5.45, 2.15, 1.25, 1.55
    sous(m, ORIGINE, (0, 0, zf))
    clins(m, S, E, lambda y: (xb, xp), [(bx, by + bh / 2, bl, bh)], rng)
    m.boite("cadre", (0.24, E - S, 0.24), (xb + 0.07, (E + S) / 2, -0.05))
    m.boite("cadre", (bl + 0.34, 0.12, 0.56), (bx, by - 0.02, 0.18))
    m.boite("cadre", (bl + 0.30, 0.13, 0.5), (bx, by + bh + 0.02, 0.16))
    m.boite("cadre", (bl + 0.12, 0.09, 0.42), (bx, by + bh + 0.12, 0.14))
    m.boite("vitre", (bl - 0.06, bh, 0.26), (bx, by + bh / 2, 0.13))
    for i in range(5):
        m.boite("cadre", (0.11, bh, 0.11), (bx - bl / 2 + 0.05 + i * (bl - 0.1) / 4, by + bh / 2, 0.29))
    for s in (-1, 1):
        m.boite("cadre", (0.1, bh, 0.1), (bx + s * (bl / 2 - 0.03), by + bh / 2, 0.05))
        m.boite("cadre", (0.13, by - S, 0.08), (bx + s * bl / 2, (by + S) / 2, 0.04))
    lp = (bl - 0.1) / 4
    for i in range(4):
        m.boite("fin", (0.03, bh, 0.03), (bx - bl / 2 + 0.05 + (i + 0.5) * lp, by + bh / 2, 0.275))
    for j in range(1, 4):
        m.boite("fin", (bl - 0.1, 0.03, 0.03), (bx, by + j * bh / 4, 0.275))
        for s in (-1, 1):
            m.boite("fin", (0.03, 0.03, 0.2), (bx + s * (bl / 2 - 0.02), by + j * bh / 4, 0.16))
    # Mur au-dessus du porche, sous le long pan de toit.
    clins(m, E, 6.55, lambda y: (xd, min(dx(y), xq + 0.05)), [], rng)
    # Étage en débord : fenêtre à volets et rebord aux pots de fleurs jaunes.
    sous(m, ORIGINE, (0, 0, zd))
    fx, fy = -5.5, 3.95
    clins(m, E, F - 0.15, lambda y: (gx(y), min(xd, dx(y))), [ouvrir(m, ("v", fx, fy, 1.1, 1.4, 4, 4))], rng)
    m.boite("cadre", (1.7, 0.07, 0.36), (fx, fy - 0.14, 0.16))
    for s in (-1, 1):
        m.boite("cadre", (0.07, 0.2, 0.26), (fx + s * 0.6, fy - 0.27, 0.12))
    for x in (-0.42, 0.0, 0.42):
        m.cylindre("pot", 0.09, 0.125, 0.2, (fx + x, fy, 0.21), n=10)
        m.cylindre("pot", 0.14, 0.14, 0.05, (fx + x, fy + 0.09, 0.21), n=10)
    m.boite("cadre", (xd - xg + 0.06, 0.16, 0.12), ((xg + xd) / 2, E + 0.05, 0.0))
    for x, y1 in ((xg + 0.05, F - (xc - xg) * p), (xd - 0.05, F - (xd - xc) * p - 0.1)):
        m.boite("cadre", (0.2, y1 - E + 0.22, 0.2), (x, (y1 + E - 0.22) / 2, -0.05))
        m.cylindre("cadre", 0.02, 0.135, 0.24, (x, E - 0.34, -0.05), n=4, rot=(0, 45, 0))  # bout taillé en pointe
    # Côté gauche (x local = z) et arrière (x local = -x).
    sous(m, ORIGINE, (xb, 0, 0), -90)
    clins(m, S, E, lambda y: (zr, zf), [ouvrir(m, ("v", -0.6, 1.15, 1.0, 1.4, 3, 4))], rng)
    sous(m, ORIGINE, (xg, 0, 0), -90)
    clins(m, E, F - (xc - xg) * p, lambda y: (zr, zd), [ouvrir(m, ("v", -0.6, 3.95, 0.95, 1.3, 3, 4))], rng)
    sous(m, ORIGINE, (0, 0, zr), 180)
    clins(m, S, F - 0.15, lambda y: (-min(xp, dx(y)), -(gx(y) if y >= E - 0.05 else xb)), [ouvrir(m, ("f", 4.8, 3.95, 0.95, 1.3))], rng)
    # Joue gauche du porche.
    sous(m, ORIGINE, (xp, 0, 0), 90)
    clins(m, S, E, lambda y: (-zf, -zm), [ouvrir(m, ("p", -2.35, S + 0.02, 1.1, 2.1))], rng)
    # Toit de l'aile : le grand pan descend jusqu'au-dessus du porche.
    sous(m, ORIGINE)
    for bas in ((xg - 0.4, F + 0.07 - (xc - xg + 0.4) * p), (xq + 0.35, F + 0.07 - (xq + 0.35 - xc) * p)):
        pan(m, (xc, F + 0.07), bas, zr - 0.4, zd + 0.38, rng)
    for s in (-1, 1):
        m.boite("toit", (0.26, 0.07, zd - zr + 0.78), (xc + s * 0.08, F + 0.2, (zd + zr) / 2), (0, 0, -s * 40))
    # Plancher du porche et de la galerie, une marche devant.
    zg = 2.15                                  # la galerie est en retrait de 1,5 m derrière l'arche d'entrée
    for xa, xb, z in ((xp, xq, zf + 0.06), (xq, x1, zg + 0.12)):
        n = int((xb - xa) / 0.24)
        m.boite("socle", (xb - xa, S - 0.02, z - zm - 0.08), ((xa + xb) / 2, (S - 0.1) / 2, (z + zm) / 2 - 0.04))
        for i in range(n):
            m.boite("plancher", ((xb - xa) / n - 0.012, 0.09, z - zm), (xa + (i + 0.5) * (xb - xa) / n, S - 0.045, (z + zm) / 2))
    m.boite("plancher", (2.1, 0.15, 0.36), ((xp + xq) / 2, 0.075, zf + 0.22))
    m.boite("plancher", (2.2, 0.15, 0.36), (4.38, 0.075, zg + 0.28))
    m.boite("plancher", (0.36, 0.15, 1.2), (xq + 0.24, 0.075, 2.98))
    # L'arche d'entrée, celle qui mène à la galerie, puis trois arches et une au bout.
    sous(m, ORIGINE, (0, 0, zf - 0.1))
    arche(m, xp + 0.09, xq, S, E - 0.12)
    sous(m, ORIGINE, (xq, 0, 0), 90)
    arche(m, -zf + 0.1, -zg, S, E - 0.12)
    sous(m, ORIGINE, (0, 0, zg))
    xs = [xq, 3.13, 5.67, x1 - 0.1]
    for i, (a, b) in enumerate(zip(xs, xs[1:])):
        arche(m, a, b, S, 2.72, balustres=i != 1)
    sous(m, ORIGINE, (x1 - 0.1, 0, 0), 90)
    arche(m, -zg, -zm - 0.05, S, 2.72, balustres=True)
    # Toit bas et sombre de la galerie.
    sous(m, ORIGINE, (0, 0, zm), -90)
    pan(m, (-0.05, 3.72), (zg - zm + 0.45, 2.82), -x1 - 0.3, -xq - 0.02, rng, rang=0.3)
    sous(m, ORIGINE)
    cheminee(m, 5.4, (zm + zb) / 2 - 0.4, 6.7, 8.9, 0.8)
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
    if g in "fv" and (g == "f" or len(o) > 5):  # ("v", ..., cols, rangs) = fenêtre à volets
        return fenetre_polly(m, x, y0 + h / 2, l, h, g == "v", (cols, rangs))
    if g in "ao":
        return ouverture_arc(m, x, y0, l, h, cols=cols, rangs=rangs, pointe=g == "o")
    if g in "pq":  # "q" = porte d'une autre couleur (maison de Becky)
        mat = "porte" if g == "p" else "porte_jaune"
        e = 0.13
        for s in (-1, 1):
            m.boite("cadre", (e, h + e, 0.16), (x + s * (l + e) / 2, y0 + (h + e) / 2, 0.0))
        m.boite("cadre", (l + 0.6, 0.16, 0.24), (x, y0 + h + 0.08, 0.03))
        nb = 2 if l > 1.2 else 1
        for k in range(nb):
            cx = x + (k - (nb - 1) / 2) * l / nb
            m.boite(mat, (l / nb - 0.02, h, 0.05), (cx, y0 + h / 2, -0.05))
            for yy, hh in ((h * 0.24, h * 0.32), (h * 0.70, h * 0.42)):
                m.boite(mat, (l / nb - 0.24, hh, 0.03), (cx, y0 + yy, -0.015))
                lp = l / nb - 0.24  # moulure sombre autour du panneau : de loin, la porte était une plaque vide
                for s in (-1, 1):
                    m.boite("moulure", (0.025, hh + 0.03, 0.012), (cx + s * lp / 2, y0 + yy, -0.004))
                    m.boite("moulure", (lp + 0.03, 0.025, 0.012), (cx, y0 + yy + s * hh / 2, -0.004))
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
        m.boite("moulure", (l * 0.99, 0.035, 0.012), (x, h * (n - i) / n - 0.055, z + 0.303 + i * 0.3))  # ombre sous le nez de marche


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
    rangee = [f(x) for f in (bas, ht) for x in (0.2, 2.3, 4.5)]
    corps(m, rng, gr, 7.0, 12.0, B, H, 9.0, av=[f(x) for f in (bas, ht) for x in (-1.7, 1.7)], ar=[f(x) for f in (bas, ht) for x in (-1.7, 1.7)],
          dr=rangee + [("v", -3.5, B, 5.0, H - B)], ga=[f(x) for f in (bas, ht) for x in (-4.6, -2.4, -0.2, 0.0) if x < -0.1][0:6])
    aile = sous(m, ORIGINE, (4.5, 0, 6.5))
    corps(m, rng, aile, 6.0, 8.0, B, H, 8.6, av=[f(x) for f in (bas, ht) for x in (-1.5, 1.5)] + [("a", 0, 6.75, 0.6, 0.9, 2, 3)],
          dr=[f(x) for f in (bas, ht) for x in (-2.6, 0, 2.4)], ga=[f(x) for f in (bas, ht) for x in (-0.2, 2.4)], zt=(-7.0, 4.45))
    pig = sous(m, ORIGINE, (3.5, 0, -4.5), 180)
    corps(m, rng, pig, 5.0, 2.0, B, H, 9.35, av=[("p", 1.1, B + 0.02, 1.6, 2.45), bas(-1.1), ht(-1.1), ht(1.1), ("a", 0, 7.0, 0.75, 1.1, 2, 3)],
          deb=0.4, zt=(-4.6, 1.4))
    sous(m, pig, (0, 0, 1.0))
    marches(m, 1.1, 0, 2.4, 0.5, 3, "fondation")
    m.boite("cadre", (1.3, 0.22, 0.05), (1.1, 3.35, 0.06))
    # La petite ouverture blanche arrondie du pignon (ép. 1, plan 1895).
    arc = lambda r, y0: [(-r, y0)] + [(-r * math.cos(math.pi * i / 10), 7.55 + r * math.sin(math.pi * i / 10)) for i in range(11)] + [(r, y0)]
    extrusion(m, "cadre", arc(0.46, 7.0), 0.03, 0.10)
    extrusion(m, "ombre", arc(0.30, 7.12), 0.08, 0.115)
    # Deux fenêtres du bas ouvertes : le noir de la classe (c'est par là que Tom s'échappe, plan 1901).
    m.boite("ombre", (0.84, 0.66, 0.03), (-1.1, 1.66, 0.085))
    for k in range(3):  # les lamelles blanches de la lucarne
        m.boite("cadre", (0.6, 0.06, 0.02), (0, 7.3 + k * 0.2, 0.125))
    sous(m, ORIGINE)
    for x in (-4.6, 3.4):
        cheminee(m, x, 0.9, 7.6, 10.4, 0.8)
    # Clocheton : socle bardé, étage ouvert sur la cloche, toit en pavillon, girouette.
    y = 10.4
    m.boite("mur", (1.7, 3.1, 1.7), (0, y - 0.9, 0))
    m.boite("mur", (1.7, 1.3, 1.7), (0, y + 0.65, 0))
    m.boite("cadre", (1.95, 0.12, 1.95), (0, y + 1.33, 0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("cadre", (0.18, 1.1, 0.18), (sx * 0.72, y + 1.9, sz * 0.72))
    m.cylindre("cloche", 0.36, 0.18, 0.55, (0, y + 1.95, 0), n=12)  # la cloche, sous son petit toit
    m.cylindre("cloche", 0.43, 0.37, 0.1, (0, y + 1.65, 0), n=12)
    m.boite("cadre", (1.5, 0.09, 0.12), (0, y + 2.32, 0))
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
        # Étage ouvert sur la cloche : arcade à écoinçons, petit garde-corps.
        for s in (-1, 1):
            hors = [(0.92, y + 3.5), (0.92, y + 4.4), (0.0, y + 4.4), (0.0, y + 4.22), (0.38, y + 4.08), (0.68, y + 3.86)]
            for k in range(2, 5):
                tri = [(hors[1][0] * s, hors[1][1]), (hors[k][0] * s, hors[k][1]), (hors[k + 1][0] * s, hors[k + 1][1])]
                extrusion(m, "cadre", tri, -0.1, 0.0)
            extrusion(m, "cadre", [(0.92 * s, y + 4.4), (0.68 * s, y + 3.86), (0.92 * s, y + 3.5)], -0.1, 0.0)
        m.boite("cadre", (1.9, 0.07, 0.09), (0, y + 3.0, -0.05))
        for k in range(-3, 4):
            m.boite("barreau", (0.05, 0.5, 0.05), (k * 0.24, y + 2.72, -0.05))
    sous(m, ORIGINE, (0, 0, zc))
    m.boite("mur", (1.95, 2.9, 1.95), (0, y + 0.95, 0))
    m.boite("plancher", (1.95, 0.1, 1.95), (0, y + 2.42, 0))
    m.boite("ombre", (1.9, 0.05, 1.9), (0, y + 4.3, 0))
    m.boite("ferrure", (1.9, 0.09, 0.09), (0, y + 4.05, 0))
    m.cylindre("cloche", 0.44, 0.24, 0.62, (0, y + 3.52, 0), n=14)
    m.cylindre("cloche", 0.52, 0.45, 0.12, (0, y + 3.2, 0), n=14)
    m.cylindre("cloche", 0.24, 0.08, 0.13, (0, y + 3.89, 0), n=12)
    m.cylindre("ferrure", 0.07, 0.07, 0.16, (0, y + 3.12, 0), n=8)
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
    global RIDEAUX
    RIDEAUX = True
    m = Maillage()
    rng = random.Random(21)
    corps(m, rng, ORIGINE, 6.0, 7.5, 0.5, 3.25, 6.6, av=[("p", 0.9, 0.52, 0.95, 2.1), ("v", -1.45, 1.25, 1.0, 1.4, 3, 4), ("v", 0, 4.0, 0.8, 1.2, 2, 4)],
          ar=[("f", 0, 4.1, 0.9, 1.25, 2, 4), ("f", 1.4, 1.25, 1.0, 1.3)], dr=[("v", x, 1.25, 1.0, 1.4, 3, 4) for x in (-2.0, 1.4)], ga=[("v", x, 1.25, 1.0, 1.4, 3, 4) for x in (-1.4, 2.0)])
    veranda(m, sous(m, ORIGINE, (0, 0, 3.75)), 6.0, 1.9, 0.5, 2.75, [-2.85, -0.4, 1.9, 2.85], 0.9)
    sous(m, ORIGINE)
    cheminee(m, 0.5, -1.6, 5.6, 7.7, 0.7)
    return m


def maison_l():
    """La maison haute de l'animé (ép. 1, plans 1877 et 1879) : grand pignon pointu à un étage, aile plus basse sur le côté,
    grosse cheminée de brique sur toute la hauteur du pignon. Même emprise et même porche que maison_village."""
    global RIDEAUX
    RIDEAUX = True
    m = Maillage()
    rng = random.Random(23)
    corps(m, rng, sous(m, ORIGINE, (-1.2, 0, 0)), 3.6, 7.5, 0.5, 4.5, 7.7,
          av=[("v", 0, 1.2, 1.0, 1.5, 3, 4), ("v", 0, 3.2, 0.9, 1.2, 2, 4), ("f", 0, 5.4, 0.7, 0.9, 2, 2)],
          ar=[("f", 0, 1.25, 1.0, 1.3), ("f", 0, 3.3, 0.9, 1.2, 2, 4)], ga=[("v", x, 1.2, 1.0, 1.4, 3, 4) for x in (-2.0, 2.0)], deb=0.3)
    corps(m, rng, sous(m, ORIGINE, (1.8, 0, 0), 90), 7.5, 2.4, 0.5, 3.3, 5.5,
          ga=[("p", -1.05, 0.52, 0.95, 2.1), ("v", 0.45, 1.25, 0.8, 1.4, 2, 4)], dr=[("f", 0, 1.25, 0.9, 1.3)], av=[("v", x, 1.25, 1.0, 1.4, 3, 4) for x in (-1.6, 1.6)], deb=0.3)
    veranda(m, sous(m, ORIGINE, (0, 0, 3.75)), 6.0, 1.9, 0.5, 2.75, [-2.85, -0.4, 1.9, 2.85], 0.9)
    sous(m, ORIGINE)
    cheminee(m, -3.2, -0.4, 0.0, 8.6, 0.8)
    return m


def maison_etage():
    """Maison à étage, faîte parallèle à la rue, véranda sur toute la façade (+z), deux lucarnes."""
    global RIDEAUX
    RIDEAUX = True
    m = Maillage()
    rng = random.Random(22)
    base = sous(m, ORIGINE, (0, 0, 0), 90)
    # Repère tourné : le côté « ga » (-x local) regarde +z.
    v = True
    corps(m, rng, base, 6.0, 9.0, 0.5, 5.75, 8.2, av=[("f", x, y, 0.95, 1.4) for x in (-1.4, 1.4) for y in (1.3, 3.95)], ar=[("f", x, y, 0.95, 1.4) for x in (-1.4, 1.4) for y in (1.3, 3.95)],
          ga=[("p", 0, 0.52, 1.05, 2.15)] + [("v", x, 1.2, 1.0, 1.5, 3, 4) for x in (-3.0, 3.0)] + [("v", x, 4.05, 0.95, 1.35, 3, 4) for x in (-3.0, 0, 3.0)],
          dr=[("f", x, y, 0.95, 1.4) for x in (-2.8, 0.4, 2.8) for y in (1.3, 3.95)])
    veranda(m, sous(m, ORIGINE, (0, 0, 3.0)), 9.0, 2.0, 0.5, 2.75, [-4.35, -1.5, 1.5, 4.35], 0.0)
    sous(m, ORIGINE)
    cheminee(m, -3.3, -0.5, 7.0, 9.4, 0.75)
    cheminee(m, 3.3, -0.5, 7.0, 9.4, 0.75)
    return m


def lire_cabane():
    """Mesures de la cabane de Huck : constantes de game/scripts/quartier_bois.gd (les mêmes que les collisions)."""
    import json
    src = open(os.path.join(RACINE, "game", "scripts", "quartier_bois.gd"), encoding="utf-8").read()
    n = lambda motif: [float(x) for x in re.search(motif, src).group(1).split(",")]
    return (n(r"const CABANE_H := ([\d.]+)")[0], n(r"const PLATE_FORME := Rect2\(([^)]*)\)"), n(r"const PIECE := Rect2\(([^)]*)\)"), n(r"const OUVERTURE := Vector2\(([^)]*)\)"),
            n(r"const HAUT_MUR := ([\d.]+)")[0], json.loads(re.search(r"const BRANCHES_CABANE := (\[.*?\n\])", src, re.S).group(1)))


def barre(m, mat, a, b, r, n=8, bout=None):
    """Rondin de a à b (repère courant)."""
    a, b = Vector(a), Vector(b)
    R, t = m.R.copy(), m.t.copy()
    m.t = R @ ((a + b) / 2) + t
    m.R = R @ Vector((0, 1, 0)).rotation_difference((b - a).normalized()).to_matrix()
    m.cylindre(mat, r, r * 0.92 if bout is None else bout, (b - a).length, (0, 0, 0), n=n)
    m.R, m.t = R, t


def cabane(partie):
    """La cabane de Huck (références : planches des épisodes 6, 13 et 29, references/lieux/cabane-de-huck) : plancher de planches sur des
    rondins dans la fourche, sans garde-corps ; murs de planches verticales ; grande porte à deux traverses ; hautes fenêtres à petits carreaux ;
    toit raide à quatre pans, en planches horizontales. Un fichier par mur : le jeu efface celui qui cache la pièce.
    Repère : pied de l'arbre, entrée vers -x, fleuve vers -z."""
    m = Maillage()
    rng = random.Random({"base": 6, "o": 11, "n": 12, "e": 13, "s": 14, "toit": 15}[partie])
    h, (px, pz, pl, pp), (x0, z0, L, P), (oz0, oz1), hm, branches = lire_cabane()
    x1, z1 = x0 + L, z0 + P
    xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
    bois = lambda: "planche_a" if rng.random() < 0.58 else "planche_b"

    def mur(pos, rot, larg, trous):
        """Planches debout, dessus inégal ; montants et traverse à l'intérieur (z < 0)."""
        sous(m, ORIGINE, pos, rot)
        u = -larg / 2
        while u < larg / 2 - 0.01:
            l = min(rng.uniform(0.21, 0.32), larg / 2 - u)
            if larg / 2 - u - l < 0.12:
                l = larg / 2 - u
            c = u + l / 2
            morceaux = [(h - 0.02, h + hm + rng.uniform(0.0, 0.08))]
            for ox, y0, y1, ol in trous:
                if abs(c - ox) < ol / 2:
                    morceaux = [(h - 0.02, y0), (y1, h + hm + 0.05)] if y0 > h + 0.1 else [(y1, h + hm + 0.05)]
            for ya, yb in morceaux:
                m.boite(bois(), (l - 0.014, yb - ya, 0.05), (c, (ya + yb) / 2, rng.uniform(-0.010, 0.010)), (0, 0, rng.uniform(-0.35, 0.35)))
            u += l
        for s in (-1, 1):
            m.cylindre("rondin", 0.075, 0.065, hm + 0.05, (s * (larg / 2 - 0.07), h + hm / 2, -0.10), n=8)
        barre(m, "rondin", (-larg / 2, h + hm - 0.07, -0.10), (larg / 2, h + hm - 0.07, -0.10), 0.07)
        if not trous or trous[0][1] > h + 0.1:
            m.boite("planche_b", (larg - 0.15, 0.10, 0.05), (0, h + 0.78, -0.055), (0, 0, rng.uniform(-0.5, 0.5)))

    def fenetre_carreaux(ox, y0, y1, ol, cols=3, rangs=5):
        """Cadre de planches et petits bois, sans vitre peinte : on voit le fleuve au travers."""
        c, hh = (y0 + y1) / 2, y1 - y0
        for s in (-1, 1):
            m.boite("planche_a", (0.19, hh + 0.20, 0.11), (ox + s * (ol / 2 + 0.05), c, 0.01))
        m.boite("planche_a", (ol + 0.30, 0.09, 0.12), (ox, y1 - 0.01, 0.01))
        m.boite("planche_a", (ol + 0.26, 0.07, 0.17), (ox, y0 + 0.0, 0.03))
        for i in range(1, cols):
            m.boite("fin", (0.034, hh, 0.04), (ox - ol / 2 + i * ol / cols, c, 0))
        for i in range(1, rangs):
            m.boite("fin", (ol, 0.034, 0.036), (ox, y0 + i * hh / rangs, 0))

    if partie == "o":                                   # l'entrée
        # Repère du mur : +z dehors (-x du monde), x du mur = z du monde.
        co = (oz0 + oz1) / 2 - zm
        mur((x0, 0, zm), -90, P, [(co, h - 0.02, h + 2.22, oz1 - oz0)])
        for s in (oz0, oz1):
            m.boite("planche_a", (0.10, 2.25, 0.12), (s - zm, h + 1.12, 0.0))
        m.boite("planche_a", (oz1 - oz0 + 0.35, 0.13, 0.13), (co, h + 2.27, 0.02), (0, 0, 0.8))
        # La porte, rabattue dehors : cinq planches et deux traverses (épisode 29).
        sous(m, sous(m, ORIGINE, (x0, 0, zm), -90), (oz1 - zm + 0.04, 0, 0.10), -20)
        for i in range(5):
            m.boite(bois(), (0.225, 2.12 + rng.uniform(-0.05, 0.05), 0.045), (0.12 + i * 0.235, h + 1.10, 0))
        for y in (0.45, 1.75):
            m.boite("planche_b", (1.16, 0.14, 0.05), (0.59, h + y, 0.045))
            m.boite("fer", (0.34, 0.05, 0.02), (0.14, h + y, 0.08))
    elif partie == "e":
        mur((x1, 0, zm), 90, P, [])
    elif partie in "ns":
        nord = partie == "n"
        ox = (0.35 if nord else -0.35)
        trou = (-ox, h + 0.72, h + 2.20, 1.10)
        mur((xm, 0, z0 if nord else z1), 180 if nord else 0, L, [trou])
        fenetre_carreaux(*trou)
    elif partie == "toit":
        sous(m, ORIGINE)
        d, pente_h = 0.42, 2.45
        ax0, ax1, az0, az1 = x0 - d, x1 + d, z0 - d, z1 + d
        yb, yt = h + hm - 0.12, h + hm + pente_h
        f0, f1 = zm - 0.62, zm + 0.62                   # la faîtière, le long de z
        A, Bc, C, D = Vector((ax0, yb, az0)), Vector((ax0, yb, az1)), Vector((ax1, yb, az1)), Vector((ax1, yb, az0))
        R0, R1 = Vector((xm, yt, f0)), Vector((xm, yt, f1))
        for bas0, bas1, haut0, haut1 in ((A, Bc, R0, R1), (Bc, C, R1, R1), (C, D, R1, R0), (D, A, R0, R0)):
            nor = (bas1 - bas0).cross(((haut0 + haut1) / 2 - bas0)).normalized()
            if nor.y < 0:
                nor = -nor
            n = 13
            for i in range(n):
                t0, t1 = i / n, min(1.0, (i + 1.35) / n)
                g0, d0, g1, d1 = bas0.lerp(haut0, t0), bas1.lerp(haut1, t0), bas0.lerp(haut0, t1), bas1.lerp(haut1, t1)
                coupes = [0.0, 1.0] if (d0 - g0).length < 1.7 else [0.0, rng.uniform(0.3, 0.7), 1.0]
                for u, v in zip(coupes, coupes[1:]):
                    ju = 0.004 / max(0.2, (d0 - g0).length)
                    u, v = u + (ju if u > 0 else rng.uniform(-0.008, 0.004)), v - (ju if v < 1 else rng.uniform(-0.008, 0.004))
                    bosse, leve = rng.uniform(0.0, 0.012), 0.030
                    q = [g0.lerp(d0, u) + nor * (leve + bosse), g0.lerp(d0, v) + nor * (leve + bosse), g1.lerp(d1, v) + nor * bosse, g1.lerp(d1, u) + nor * bosse]
                    if (q[2] - q[3]).length < 0.03:
                        q[2] = q[3] + (q[1] - q[0]).normalized() * 0.03
                    m._ajouter("toit_a" if rng.random() < 0.55 else "toit_b", [x + nor * 0.034 for x in q] + q, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
            barre(m, "rondin", ((bas0 + bas1) / 2) - nor * 0.06, ((haut0 + haut1) / 2) - nor * 0.07, 0.05)   # chevron
        for a, b in ((A, R0), (Bc, R1), (C, R1), (D, R0), (R0, R1)):
            haut = Vector((0, 0.085, 0))
            barre(m, "planche_a", a + haut, b + haut, 0.055, 6)
            barre(m, "rondin", a - haut, b - haut, 0.06)
    else:
        sous(m, ORIGINE)
        # Rondins sous le plancher : deux traverses posées dans les branches, sept solives qui dépassent.
        for z in (-1.75, 1.7):
            barre(m, "rondin", (px - 0.45, h - 0.44, z), (px + pl + 0.4, h - 0.40, z + 0.1), 0.115)
        for i in range(7):
            x = px + 0.25 + i * (pl - 0.5) / 6
            barre(m, "rondin", (x, h - 0.23, pz - rng.uniform(0.15, 0.5)), (x + rng.uniform(-0.08, 0.08), h - 0.23, pz + pp + (rng.uniform(0.15, 0.5) if i else 0.02)), 0.085)
        # Planches du plancher, une par une, bouts inégaux.
        n = int(pp / 0.24)
        for i in range(n):
            z = pz + (i + 0.5) * pp / n
            joint = rng.choice((-0.9, 0.2, 1.1)) + rng.uniform(-0.1, 0.1)
            for a, b in ((px - rng.uniform(-0.03, 0.16), joint), (joint + 0.012, px + pl + rng.uniform(-0.05, 0.16))):
                m.boite(bois(), (b - a, 0.055, pp / n - 0.012), ((a + b) / 2, h - 0.0275 - 0.004 - rng.uniform(0, 0.006), z))
        # Les marches clouées sur le tronc jumeau, face au sud.
        J = branches[6]
        def tronc(y):
            for a, b in zip(J, J[1:]):
                if y <= b[1]:
                    k = (y - a[1]) / (b[1] - a[1])
                    return [a[j] + (b[j] - a[j]) * k for j in range(4)]
        for i in range(10):
            y = 0.36 + i * 0.42
            x, _, z, r = tronc(y)
            m.boite(bois(), (0.66 + rng.uniform(-0.07, 0.07), 0.105, 0.055), (x + rng.uniform(-0.03, 0.03), y, z + r * 0.93), (0, 0, rng.uniform(-4, 4)))
            for s in (-0.09, 0.09):
                m.cylindre("fer", 0.014, 0.014, 0.02, (x + s, y, z + r * 0.93 + 0.034), n=6, rot=(90, 0, 0))
        # Dedans : paille contre le mur du fond et sous la fenêtre sud, couverture grise (épisodes 13 et 29), canne à pêche dans le coin.
        for cx, cz, rx, rz, nb in ((x1 - 0.50, zm + 0.1, 0.52, 1.62, 330), (x1 - 1.35, z1 - 0.42, 1.0, 0.34, 170)):
            tour = [(max(x0 + 0.1, min(x1 - 0.06, cx + rx * math.cos(math.tau * k / 22) * rng.uniform(0.8, 1.12))), h, max(z0 + 0.06, min(z1 - 0.06, cz + rz * math.sin(math.tau * k / 22) * rng.uniform(0.85, 1.05)))) for k in range(22)]
            mil = [(cx + (p[0] - cx) * 0.6, h + rng.uniform(0.045, 0.08), cz + (p[2] - cz) * 0.6) for p in tour]
            m._ajouter("paille", tour + mil + [(cx, h + 0.08, cz)], [(k, k + 22, (k + 1) % 22 + 22, (k + 1) % 22) for k in range(22)] + [(k + 22, 44, (k + 1) % 22 + 22) for k in range(22)], convexe=False)
            for k in range(nb):
                a, q = rng.uniform(0, math.tau), math.sqrt(rng.random())
                x, z = min(x1 - 0.2, cx + rx * 1.1 * q * math.cos(a)), max(z0 + 0.2, min(z1 - 0.2, cz + rz * 1.05 * q * math.sin(a)))
                m.boite("paille" if k % 3 else "paille_b", (rng.uniform(0.18, 0.40), 0.009, 0.013), (x, h + 0.02 + 0.075 * (1 - q * q), z), (rng.uniform(-6, 6), rng.uniform(0, 360), rng.uniform(-6, 6)))
        # La couverture : un rectangle gris clair sur le plancher nu, frangé sur un bord (épisode 13).
        nx, nz = 12, 8
        bx, bz = x0 + 1.0, z1 - 0.62
        pts = [(bx + (i / nx - 0.5) * 1.2, h + 0.014 + (0.012 * math.sin(i * 0.9 + j * 0.5) + 0.05 * math.exp(-((i - 4 - j * 0.4) / 0.7) ** 2) + 0.035 * math.exp(-((i - 9 + j * 0.3) / 0.7) ** 2)) * (0 < i < nx) * (0 < j < nz) + 0.006 * (0 < i < nx) * (0 < j < nz), bz + (j / nz - 0.5) * 0.78 + 0.03 * i / nx) for j in range(nz + 1) for i in range(nx + 1)]
        m._ajouter("couverture", pts, [(j * (nx + 1) + i, (j + 1) * (nx + 1) + i, (j + 1) * (nx + 1) + i + 1, j * (nx + 1) + i + 1) for j in range(nz) for i in range(nx)], convexe=False)
        for k in range(20):
            m.boite("couverture", (rng.uniform(0.07, 0.11), 0.007, 0.018), (bx - 0.64, h + 0.010, bz - 0.38 + k * 0.04), (0, rng.uniform(-14, 14), 0))
        # Une bouteille brune couchée (épisode 29).
        barre(m, "verre", (x1 - 1.62, h + 0.06, z0 + 0.62), (x1 - 1.42, h + 0.06, z0 + 0.52), 0.06, 10, 0.055)
        barre(m, "verre", (x1 - 1.42, h + 0.06, z0 + 0.52), (x1 - 1.27, h + 0.06, z0 + 0.445), 0.034, 8, 0.02)
        barre(m, "rondin", (x1 - 0.30, h, z0 + 0.35), (x1 - 0.09, h + 2.3, z0 + 0.10), 0.018, 6, 0.007)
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
    global RIDEAUX
    RIDEAUX = True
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

    def baie(x, y0, w, h, z=0.0, volet=0.0):
        """Fenêtre sur la brique : posée en saillie ; volet = largeur de chaque volet à lames."""
        rideaux(m, x, y0, w, h, z + 0.031)
        for s in (-1, 1) if volet else ():
            xv = x + s * (w / 2 + 0.12 + volet / 2)
            m.boite("volet", (volet, h + 0.06, 0.05), (xv, y0 + h / 2, z + 0.04))
            for k in (-1, 1):
                m.boite("volet", (0.06, h + 0.06, 0.04), (xv + k * (volet / 2 - 0.03), y0 + h / 2, z + 0.075))
            for yy in (0.0, 0.5, 1.0):
                m.boite("volet", (volet, 0.08, 0.04), (xv, y0 + yy * h, z + 0.075))
            for k in range(14):
                if k != 7:
                    m.boite("volet_fin", (volet - 0.12, 0.03, 0.02), (xv, y0 + (k + 0.5) * h / 14, z + 0.07))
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
            baie(x, y, 0.95, h, P / 2, 0.36)
    for x in (-5.4, 5.4):
        lucarne(x, P / 2 + 0.05)
    lucarne(0, zf + 0.05)
    for x in (-1.75, 0, 1.75):
        baie(x, 4.95, 0.95, 1.9, zf, 0.27)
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
    ouverture_arc(m, 0, B, 1.5, 2.9, porte=True, cols=5, rangs=2)
    # Porte pleine à deux battants sous une imposte vitrée en éventail.
    m.boite("cadre", (1.5, 0.12, 0.1), (0, B + 2.2, 0.0))
    for s in (-1, 1):
        m.boite("porte", (0.74, 2.14, 0.06), (s * 0.375, B + 1.07, -0.01))
        for yy, hh in ((0.42, 0.5), (1.38, 1.15)):
            m.boite("porte", (0.5, hh, 0.03), (s * 0.375, B + yy, 0.03))
            for k in (-1, 1):
                m.boite("moulure", (0.025, hh, 0.012), (s * 0.375 + k * 0.25, B + yy, 0.04))
                m.boite("moulure", (0.5, 0.025, 0.012), (s * 0.375, B + yy + k * hh / 2, 0.04))
        m.boite("ferrure", (0.05, 0.05, 0.08), (s * 0.07, B + 1.0, 0.05))
    m.boite("moulure", (0.02, 2.14, 0.012), (0, B + 1.07, 0.022))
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
        for r0, r1, h, y in ((0.24, 0.20, 0.08, 1.09), (0.09, 0.09, 0.16, 1.2), (0.12, 0.36, 0.34, 1.44), (0.36, 0.30, 0.06, 1.64), (0.42, 0.42, 0.06, 1.7)):
            m.cylindre("pot", r0, r1, h, (s * 2.25, y, 3.9), n=14)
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


def portail_douglas():
    """Un battant ouvragé du portail de fer (1,7 m), gond en x = 0, à poser de chaque côté de l'entrée."""
    m = Maillage()
    L = 1.7
    m.boite("fer", (0.08, 2.35, 0.08), (0, 1.25, 0))
    m.boite("fer", (0.07, 2.1, 0.07), (L, 1.12, 0))
    for y in (0.14, 0.98, 1.75):
        m.boite("fer", (L, 0.06, 0.05), (L / 2, y, 0))
    for i in range(1, 8):
        x = i * L / 8
        h = 2.0 + 0.32 * (1 - i / 8) ** 0.7
        m.boite("fer", (0.035, h, 0.035), (x, 0.14 + h / 2, 0))
        m.cylindre("fer", 0.05, 0.0, 0.17, (x, 0.2 + h, 0), n=4)
    # Volutes : en bas deux grands S, en haut une frise d'anneaux.
    for x, s in ((L * 0.27, 1), (L * 0.73, -1)):
        for y, r, a in ((0.38, 0.19, 0), (0.74, 0.19, 180)):
            anneau(m, "fer", x, y, r, 0.032, 12)
            anneau(m, "fer", x + s * 0.05, y, r * 0.5, 0.028, 9, a, a + 290)
    for i in range(4):
        anneau(m, "fer", (i + 0.5) * L / 4, 1.55, 0.17, 0.03, 10)
        anneau(m, "fer", (i + 0.5) * L / 4, 1.18, 0.15, 0.03, 10)
    pts = [(L * k / 8, 2.42 - 0.34 * math.sin(math.pi / 2 * k / 8)) for k in range(9)]
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        m.boite("fer", (math.hypot(xb - xa, yb - ya) + 0.03, 0.05, 0.05), ((xa + xb) / 2, (ya + yb) / 2, 0), (0, 0, math.degrees(math.atan2(yb - ya, xb - xa))))
    return m


# --------------------------------------------------------------------------
# Le port d'après l'animé (ép. 3 04:49, 7 20:48, 24 01:49, 26 15:10, 30 20:08, 42 09:57) : entrepôts rouges, estacade, vapeur.
# --------------------------------------------------------------------------

def entrepot_rouge(ouvert, vertical=False):
    """Entrepôt rouge à pignon pointu (façade +z) : toit vert sombre, boiseries brunes, grande porte, lucarne minuscule sous le faîte."""
    m = Maillage()
    rng = random.Random(26 + ouvert + 2 * vertical)
    W, D, H, F = 7.4, 9.5, 3.7, 7.1
    corps(m, rng, ORIGINE, W, D, 0.2, H, F, av=[("v", 0, 0.2, 3.3, 3.0), ("f", 0, 4.9, 0.5, 0.75, 2, 2)], ar=[("f", 0, 4.9, 0.5, 0.75, 2, 2)],
          dr=[("f", 0, 1.9, 0.6, 0.6, 2, 2)], ga=[("f", 0, 1.9, 0.6, 0.6, 2, 2)], deb=0.35)
    sous(m, ORIGINE, (0, 0, D / 2), 0)
    m.boite("salle", (3.3, 3.0, 0.03), (0, 1.7, -0.07))
    for s in (-1, 1):
        m.boite("cadre", (0.17, 3.15, 0.14), (s * 1.72, 1.75, 0.03))
    m.boite("cadre", (3.62, 0.19, 0.16), (0, 3.27, 0.03))
    for s in (-1, 1):   # battants : ouverts, ils sont rabattus contre la façade
        cx, z = (s * 2.62, 0.11) if ouvert else (s * 0.81, 0.0)
        for i in range(6):
            m.boite("battant", (0.25, 2.9, 0.05), (cx + (i - 2.5) * 0.265, 1.68, z))
        for y in (0.55, 2.8):
            m.boite("cadre", (1.56, 0.15, 0.05), (cx, y, z + 0.045))
        m.boite("cadre", (0.13, 2.65, 0.045), (cx, 1.68, z + 0.045), (0, 0, s * 33))
    m.boite("cadre", (0.16, 0.16, 1.1), (0, F - 0.75, 0.5))   # la poutre du palan
    m.cylindre("ferrure", 0.09, 0.09, 0.08, (0, F - 0.95, 0.95), n=10, rot=(0, 0, 90))
    m.boite("plancher", (3.5, 0.12, 1.2), (0, 0.1, 0.55), (7, 0, 0))
    return m


def estacade():
    """Plate-forme sur pilotis croisés, abri à pignon au bout (ép. 7 20:48). Tablier à y = 0, du quai (z = 0) vers le fleuve (+z)."""
    m = Maillage()
    rng = random.Random(720)
    W, L, bas = 8.0, 14.0, -3.0
    n = int(L / 0.3)
    for i in range(n):
        m.boite(("lame", "lame2", "lame")[rng.randrange(3)], (W + rng.uniform(0.0, 0.25), 0.09, L / n - 0.015), (rng.uniform(-0.05, 0.05), -0.045, (i + 0.5) * L / n))
    for s in (-1, 0, 1):
        m.boite("pieu", (0.24, 0.3, L), (s * (W / 2 - 0.25), -0.25, L / 2))
    rangs = [0.9 + k * 2.55 for k in range(6)]
    for z in rangs:
        m.boite("pieu", (W, 0.26, 0.24), (0, -0.52, z))
        for x in (-W / 2 + 0.25, -W / 6, W / 6, W / 2 - 0.25):
            m.cylindre("pieu", 0.19, 0.16, -bas, (x, bas / 2 - 0.1, z), n=9)
        for s in (-1, 1):
            barre(m, "pieu", (-s * W / 6, bas + 0.4, z + 0.16), (s * W / 6, -0.6, z + 0.16), 0.08)
    for s in (-1, 1):   # croix de Saint-André sur les deux flancs
        x = s * (W / 2 - 0.02)
        for a, b in zip(rangs, rangs[1:]):
            barre(m, "pieu", (x, bas + 0.4, a), (x, -0.5, b), 0.085)
            barre(m, "pieu", (x + s * 0.12, -0.5, a), (x + s * 0.12, bas + 0.4, b), 0.085)
    for a, b in ((-W / 2 + 0.25, -W / 6), (-W / 6, W / 6), (W / 6, W / 2 - 0.25)):
        barre(m, "pieu", (a, bas + 0.4, L - 0.1), (b, -0.5, L - 0.1), 0.085)
        barre(m, "pieu", (a, -0.5, L), (b, bas + 0.4, L), 0.085)
    # L'abri : six poteaux à contrefiches, toit à pignon, planches verticales dans les pignons.
    za, zb, hp, xp = L - 7.6, L - 0.6, 3.0, W / 2 - 0.7
    for x in (-xp, xp):
        for z in (za, (za + zb) / 2, zb):
            m.boite("pieu", (0.22, hp, 0.22), (x, hp / 2, z))
            for s in (-1, 1):
                if za <= z + s * 0.8 <= zb:
                    barre(m, "pieu", (x, hp - 0.85, z), (x, hp - 0.05, z + s * 0.8), 0.06)
            barre(m, "pieu", (x, hp - 0.85, z), (x - math.copysign(0.8, x), hp - 0.05, z), 0.06)
        m.boite("pieu", (0.2, 0.24, zb - za + 0.4), (x, hp + 0.1, (za + zb) / 2))
    f = hp + 2.1
    for z in (za, (za + zb) / 2, zb):
        m.boite("pieu", (2 * xp + 0.3, 0.22, 0.2), (0, hp + 0.1, z))
    k = 26
    for z in (za, zb):
        for i in range(k):
            x = -xp + (i + 0.5) * 2 * xp / k
            h = (f - hp - 0.1) * (1 - abs(x) / xp)
            m.boite("lame2", (2 * xp / k - 0.02, h, 0.06), (x, hp + 0.15 + h / 2, z))
    sous(m, ORIGINE)
    for s in (-1, 1):
        pan(m, (0, f + 0.18), (s * (xp + 0.7), hp + 0.05), za - 0.6, zb + 0.6, rng)
    for x, z in ((-W / 2 + 0.2, L - 0.25), (W / 2 - 0.2, L - 0.25), (W / 2 - 0.2, 5.0), (W / 2 - 0.2, 1.2), (-W / 2 + 0.2, 3.0)):
        m.cylindre("pieu", 0.17, 0.15, 1.1, (x, 0.45, z), n=9)   # bittes d'amarrage
    return m


def _tranches(m, mat, prof, y0, y1, retrait=0.0):
    """Volume dont le plan est donné par prof = [(x, demi-largeur)] ; retrait : le bas est plus étroit."""
    for (xa, a), (xb, b) in zip(prof, prof[1:]):
        r = lambda d: max(d - retrait, 0.03)
        m._ajouter(mat, [(xa, y0, -r(a)), (xb, y0, -r(b)), (xb, y0, r(b)), (xa, y0, r(a)), (xa, y1, -a), (xb, y1, -b), (xb, y1, b), (xa, y1, a)],
                   [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])


def _tour(prof, pas):
    """Points tous les `pas` mètres le long du bord (les deux flancs et l'avant) : (x, z, angle du bord)."""
    haut = [Vector((x, 0, d)) for x, d in prof]
    ligne = haut + [Vector((p.x, 0, -p.z)) for p in reversed(haut)]
    out, reste = [], 0.0
    for a, b in zip(ligne, ligne[1:]):
        l = (b - a).length
        while reste < l:
            p = a + (b - a) * (reste / l) if l else a
            out.append((p.x, p.z, math.degrees(math.atan2(-(b - a).z, (b - a).x))))
            reste += pas
        reste -= l
    return out, ligne


def _galerie(m, prof, sol, haut, pas=1.45):
    """Une galerie du vapeur : plancher, bandeau blanc à rainures, main courante, poteaux et arcades découpées."""
    _tranches(m, "blanc", prof, sol - 0.16, sol)
    pts, ligne = _tour(prof, pas)
    for (a, b) in zip(ligne, ligne[1:]):
        l = (b - a).length
        if l < 0.05:
            continue
        c, ang = (a + b) / 2, math.degrees(math.atan2(-(b - a).z, (b - a).x))
        m.boite("blanc", (l + 0.02, 0.62, 0.05), (c.x, sol + 0.34, c.z), (0, ang, 0))
        m.boite("moulure", (l + 0.02, 0.05, 0.07), (c.x, sol + 0.05, c.z), (0, ang, 0))
        m.boite("blanc", (l + 0.04, 0.07, 0.12), (c.x, sol + 0.95, c.z), (0, ang, 0))
        m.boite("blanc", (l + 0.04, 0.24, 0.12), (c.x, haut - 0.12, c.z), (0, ang, 0))
        nb = max(1, int(l / 0.42))
        for i in range(nb):
            p = a + (b - a) * ((i + 0.5) / nb)
            m.boite("trait", (0.025, 0.56, 0.065), (p.x, sol + 0.34, p.z), (0, ang, 0))
            m.boite("blanc", (0.04, 0.32, 0.04), (p.x, sol + 0.80, p.z), (0, ang, 0))
    for i, (x, z, ang) in enumerate(pts):
        m.boite("blanc", (0.12, haut - sol, 0.12), (x, (haut + sol) / 2, z), (0, ang, 0))
        for s in (-1, 1):   # deux goussets courbes : l'arcade
            sous(m, ORIGINE, (x, 0, z), ang)
            m.boite("blanc", (0.46, 0.13, 0.06), (s * 0.25, haut - 0.36, 0), (0, 0, s * 38))
            m.boite("blanc", (0.30, 0.22, 0.06), (s * 0.19, haut - 0.28, 0))
        sous(m, ORIGINE)


def vapeur():
    """Le grand vapeur blanc à quai (ép. 3 04:57, 5 11:37, 12 19:01, 25 03:22) : coque blanche, trois ponts à arcades, deux hautes cheminées
    noires, tambour en éventail sur chaque flanc, timonerie. Proue vers +x, eau à y = 0, 28 m de long."""
    m = Maillage()
    coque = [(-13.0, 2.2), (-12.4, 3.2), (-10, 3.9), (4, 3.9), (8, 3.3), (11, 2.1), (13.4, 0.8), (14.6, 0.05)]
    _tranches(m, "coque", coque, -0.8, 1.25, 0.5)
    _tranches(m, "bois", [(x, d + 0.10) for x, d in coque], 1.25, 1.45)
    # Pont principal : cabines, soutes ouvertes, balles de coton empilées à l'avant.
    m.boite("blanc", (15.0, 2.5, 5.0), (-3.6, 2.7, 0))
    p2 = [(-12.2, 2.4), (-11.6, 3.5), (-10.6, 4.0), (5.0, 4.0), (6.8, 3.5), (8.0, 2.4), (8.5, 1.0), (8.55, 0.05)]
    for s in (-1, 1):
        for i in range(9):
            x = -10.2 + i * 1.62
            if abs(x + 3.2) > 2.9:
                m.boite("cadre", (0.86, 1.36, 0.06), (x, 2.85, s * 2.52))
                m.boite("fenetre", (0.68, 1.18, 0.08), (x, 2.85, s * 2.53))
        for k in range(11):
            x = -11.4 + k * 1.75
            m.boite("blanc", (0.14, 2.6, 0.14), (x, 2.7, s * (3.72 if -10.6 < x < 5 else 3.2)))
        for e in range(3):
            for i in range(3 - (e == 2)):
                m.boite("coton", (0.95, 0.62, 0.72), (5.0 + i * 1.02 + 0.2 * (e % 2), 1.78 + e * 0.64, s * 1.9), (0, 3 * (i - 1), 0))
    m.boite("salle", (0.1, 2.1, 3.6), (3.95, 2.5, 0))
    _galerie(m, p2, 4.05, 6.35)
    m.boite("blanc", (15.6, 2.3, 4.6), (-3.2, 5.2, 0))
    for s in (-1, 1):
        for i in range(10):
            x = -10.2 + i * 1.55
            m.boite("cadre", (0.80, 1.5, 0.05), (x, 5.2, s * 2.32))
            m.boite("porte" if i % 3 == 1 else "fenetre", (0.62, 1.34, 0.07), (x, 5.2, s * 2.33))
    # Pont supérieur, plus court ; toit rouge-brun ; timonerie vitrée.
    _tranches(m, "pont", p2, 6.35, 6.55)
    p3 = [(-9.5, 2.0), (-9.0, 2.7), (3.6, 2.7), (4.9, 2.1), (5.6, 1.0), (5.7, 0.05)]
    _galerie(m, p3, 6.62, 8.35, 1.3)
    m.boite("blanc", (11.6, 1.7, 3.4), (-2.9, 7.5, 0))
    for s in (-1, 1):
        for i in range(9):
            m.boite("fenetre", (0.6, 0.75, 0.05), (-8.0 + i * 1.25, 7.65, s * 1.71))
    _tranches(m, "pont", [(x, d + 0.12) for x, d in p3], 8.35, 8.55)
    m.boite("blanc", (2.6, 0.8, 2.6), (1.4, 8.95, 0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("blanc", (0.14, 1.2, 0.14), (1.4 + sx * 1.2, 9.9, sz * 1.2))
    m.boite("fenetre", (2.3, 1.1, 2.3), (1.4, 9.9, 0))
    for k in (-0.4, 0.4):
        m.boite("blanc", (0.06, 1.1, 2.36), (1.4 + k, 9.9, 0))
        m.boite("blanc", (2.36, 1.1, 0.06), (1.4, 9.9, k))
    m.boite("blanc", (3.1, 0.14, 3.1), (1.4, 10.55, 0))
    m._ajouter("pont", [(-0.1, 10.62, -1.5), (2.9, 10.62, -1.5), (2.9, 10.62, 1.5), (-0.1, 10.62, 1.5), (1.4, 11.3, 0)], [(0, 1, 2, 3), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)])
    m.cylindre("dore", 0.12, 0.02, 0.6, (1.4, 11.5, 0), n=8)
    # Les tambours en éventail, la roue rouge qui dépasse dessous.
    cx, cy, r = -3.2, 2.9, 3.1
    for s in (-1, 1):
        z0, z1 = sorted((s * 3.9, s * 4.95))
        arc = [(cx + r * math.cos(math.pi * i / 20), cy + r * math.sin(math.pi * i / 20)) for i in range(21)]
        extrusion(m, "blanc", arc, z0, z1)
        m.boite("blanc", (2 * r + 0.9, cy - 0.75, 1.05), (cx, (cy + 0.75) / 2, s * 4.425))
        sous(m, ORIGINE, (0, 0, s * 4.97), 0)
        anneau(m, "trait", cx, cy, r - 0.06, 0.09, 26, 0, 180)
        anneau(m, "trait", cx, cy, 0.62, 0.05, 12, 0, 180)
        for i in range(1, 10):
            a = math.radians(18 * i)
            m.boite("trait", (r - 0.75, 0.045, 0.04), (cx + math.cos(a) * (r + 0.6) / 2, cy + math.sin(a) * (r + 0.6) / 2, 0), (0, 0, 18 * i))
        m.boite("trait", (2 * r + 0.9, 0.06, 0.05), (cx, cy, 0))
        for y in (1.05, 1.35, 2.75):
            m.boite("trait", (2 * r + 0.86, 0.03, 0.04), (cx, y, 0))
        sous(m, ORIGINE)
        for i in range(12):   # les pales
            a = math.tau * i / 12
            m.boite("roue", (0.10, 0.75, 0.8), (cx + 2.35 * math.cos(a), 1.75 + 2.35 * math.sin(a), s * 4.4), (0, 0, math.degrees(a) - 90))
    # Deux hautes cheminées à couronne, reliées par une poutre en treillis ; haubans.
    for s in (-1, 1):
        x, z = 5.0, s * 1.75
        m.cylindre("noir", 0.44, 0.42, 9.4, (x, 6.55 + 4.7, z), n=16)
        for y in (7.0, 9.6, 12.2, 14.4):
            m.cylindre("noir", 0.50, 0.50, 0.14, (x, y, z), n=16)
        m.cylindre("noir", 0.46, 0.74, 0.55, (x, 16.2, z), n=16)
        for xx, yy, zz in ((-7.5, 8.6, s * 2.4), (0.5, 8.6, s * 2.5), (9.6, 9.0, s * 2.3)):
            barre(m, "cable", (x, 14.4, z), (xx, yy, zz), 0.03, 5)
    for y in (13.2, 13.9):
        m.boite("noir", (0.09, 0.09, 3.0), (5.0, y, 0))
    for i in range(4):
        s = 1 if i % 2 else -1
        barre(m, "noir", (5.0, 13.55 - s * 0.35, -1.3 + i * 0.68), (5.0, 13.55 + s * 0.35, -1.3 + (i + 1) * 0.68), 0.035, 5)
    # Mâts de charge à la proue, hampes et pavillons.
    for s in (-1, 1):
        m.cylindre("blanc", 0.13, 0.09, 8.0, (9.6, 5.3, s * 2.3), n=10)
        barre(m, "blanc", (9.6, 2.6, s * 2.3), (13.2, 6.6, s * 1.4), 0.08)
        barre(m, "cable", (9.6, 9.2, s * 2.3), (13.2, 6.6, s * 1.4), 0.025, 5)
    m.cylindre("blanc", 0.05, 0.04, 4.6, (14.0, 3.7, 0), n=8)
    m.cylindre("blanc", 0.05, 0.04, 3.4, (-9.4, 10.1, 0), n=8)
    for mat, x, y, h in (("drapeau_bleu", 14.0, 5.6, 0.7), ("drapeau_rouge", -9.4, 11.4, 0.75)):
        for i in range(5):
            m.boite(mat, (0.27, h * (1 - 0.12 * i), 0.03), (x - 0.15 - i * 0.25, y, 0.08 * math.sin(i * 1.6)), (0, 14 * math.cos(i * 1.6), 0))
    return m


def passerelle():
    """La passerelle blanche du vapeur : de z = 0 (bateau) à z = 8,6 (quai), tablier à y = 0, limons percés."""
    m = Maillage()
    for i in range(30):
        m.boite("lame", (1.7, 0.05, 0.25), (0, 0, 0.15 + i * 0.286))
        m.boite("blanc", (1.7, 0.045, 0.05), (0, 0.045, 0.15 + i * 0.286))
    for s in (-1, 1):
        m.boite("blanc", (0.10, 0.34, 8.6), (s * 0.9, 0.06, 4.3))
        for i in range(14):
            m.cylindre("trait", 0.05, 0.05, 0.02, (s * 0.955, 0.1, 0.35 + i * 0.61), n=8, rot=(0, 0, 90))
    return m


def pont_couvert():
    """Le pont couvert rouge sous l'école (ép. 2 04:13, 11 05:50, 20 19:02) : parois de planches évasées vers le haut, petites
    fenêtres carrées, pignons de planches, toit sombre. Repère : le chemin suit z, plancher à y = 0."""
    m = Maillage()
    rng = random.Random(202)
    L, b, h, haut = 8.0, 1.8, 2.7, 0.55   # longueur, demi-largeur en bas, hauteur des parois, évasement
    n = 28
    fenetres = (5, 6, 13, 14, 21, 22)
    pente = math.degrees(math.atan2(haut, h))
    for s in (-1, 1):
        def x_a(y):
            return s * (b + haut * y / h)
        for i in range(n):
            z = -L / 2 + (i + 0.5) * L / n
            morceaux = ((0.0, 1.25), (2.0, h)) if i in fenetres else ((0.0, h),)
            for y0, y1 in morceaux:
                m.boite("mur" if (i + (s > 0)) % 3 else "mur2", (0.07 + rng.uniform(0, 0.02), (y1 - y0) / math.cos(math.radians(pente)), L / n - 0.012),
                        (x_a((y0 + y1) / 2), (y0 + y1) / 2, z), (0, 0, -s * pente))
        for y in (0.05, 1.25, 2.0, h):
            if y in (1.25, 2.0):
                for k in (5.5, 13.5, 21.5):
                    m.boite("cadre", (0.12, 0.09, 2 * L / n + 0.14), (x_a(y), y, -L / 2 + (k + 0.5) * L / n), (0, 0, -s * pente))
            else:
                m.boite("cadre", (0.14, 0.16, L), (x_a(y), y, 0))
        for k in range(5):   # poteaux et jambes de force, visibles de l'intérieur
            z = -L / 2 + 0.15 + k * (L - 0.3) / 4
            barre(m, "cadre", (s * (b - 0.08), 0, z), (s * (b + haut - 0.08), h, z), 0.075)
    for k in range(5):
        z = -L / 2 + 0.15 + k * (L - 0.3) / 4
        m.boite("cadre", (2 * (b + haut), 0.14, 0.14), (0, h, z))
    f, xt = h + 1.35, b + haut
    for z in (-L / 2 + 0.03, L / 2 - 0.03):   # les pignons
        k = 18
        for i in range(k):
            x = -xt + (i + 0.5) * 2 * xt / k
            hh = (f - h) * (1 - abs(x) / xt)
            m.boite("mur" if i % 2 else "mur2", (2 * xt / k - 0.012, hh + 0.12, 0.07), (x, h + hh / 2, z))
    sous(m, ORIGINE)
    for s in (-1, 1):
        pan(m, (0, f + 0.16), (s * (xt + 0.45), h - 0.05), -L / 2 - 0.45, L / 2 + 0.45, rng)
    for i in range(int(L / 0.3)):
        m.boite("plancher", (2 * b, 0.05, 0.285), (0, 0.03, -L / 2 + 0.15 + i * 0.3))
    for s in (-1, 1):   # les culées de pierre
        for z in (-2.3, 2.3):
            for k in range(7):
                m.boite("fondation", (rng.uniform(0.35, 0.6), rng.uniform(0.2, 0.3), rng.uniform(0.35, 0.6)),
                        (s * (b + 0.15 + rng.uniform(0, 0.25)), 0.12 + 0.05 * (k % 2), z + rng.uniform(-0.6, 0.6)), (0, rng.uniform(-20, 20), 0))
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
travaux.append(("maison_becky", 16.0, maison_becky))
travaux.append(("portail_thatcher", 4.0, portail_thatcher))
travaux += [("ecole", 14.0, ecole), ("eglise", 10.0, eglise), ("maison_village", 7.0, maison_village), ("maison_l", 8.0, maison_l), ("maison_etage", 9.0, maison_etage),
            ("entrepot", 11.0, entrepot), ("manoir_douglas", 16.0, manoir), ("grille_douglas", 3.0, grille_douglas), ("portail_douglas", 2.0, portail_douglas)]
travaux += [("cabane_huck_" + p, 6.0, lambda p=p: cabane(p)) for p in ("base", "o", "n", "e", "s", "toit")]  # un fichier par mur
travaux += [("entrepot_rouge_a", 8.0, lambda: entrepot_rouge(True)), ("entrepot_rouge_b", 8.0, lambda: entrepot_rouge(False)),
            ("estacade", 9.0, estacade), ("vapeur", 16.0, vapeur), ("passerelle", 5.0, passerelle), ("pont_couvert", 8.0, pont_couvert)]
travaux += [("ferme", 9.0, ferme)]
travaux = [t for t in travaux if not ids_voulus or t[0] in ids_voulus]
for id_, _, fabrique in travaux:
    RIDEAUX, JOINTS = False, True
    bpy.ops.wm.read_factory_settings(use_empty=True)  # (le Maillage crée ses objets au moment de l'export)
    exporter(id_, fabrique())

if apercu:
    # Planche de contrôle : chaque bâtiment vu de la rue, en couleurs par matériau (Workbench).
    couleurs = {"mur": (0.78, 0.66, 0.45), "corniche": (0.92, 0.88, 0.76), "volet": (0.35, 0.55, 0.35), "poteau": (0.85, 0.78, 0.6),
                "toit": (0.45, 0.43, 0.5), "store": (0.55, 0.6, 0.74), "panneau": (0.95, 0.9, 0.78), "vitre": (0.2, 0.25, 0.32),
                "boiserie": (0.3, 0.22, 0.16), "porte": (0.45, 0.28, 0.18), "brique": (0.6, 0.25, 0.2), "fondation": (0.55, 0.52, 0.48),
                "plancher": (0.55, 0.42, 0.28), "planches": (0.5, 0.38, 0.25), "pave": (0.5, 0.5, 0.52), "bois": (0.5, 0.36, 0.22),
                "embleme": (0.2, 0.3, 0.55), "cadre": (0.8, 0.8, 0.76), "encadrement": (0.45, 0.24, 0.17), "porte_jaune": (0.6, 0.25, 0.14), "fin": (0.8, 0.8, 0.78), "barreau": (0.85, 0.85, 0.8), "toit_clair": (0.62, 0.5, 0.4),
                "blanc": (0.95, 0.94, 0.9), "noir": (0.12, 0.12, 0.13), "pieu": (0.4, 0.28, 0.2), "roue": (0.5, 0.13, 0.12), "coque": (0.95, 0.94, 0.9), "salle": (0.1, 0.07, 0.06), "trait": (0.5, 0.5, 0.55), "pont": (0.45, 0.2, 0.15),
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
