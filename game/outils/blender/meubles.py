# Meubles de l'intérieur de la maison de Tom (chez Tante Polly), d'après l'animé :
# ép. 4 03:33, 9 05:51 / 08:47, 11 19:30, 12 07:23, 15 20:27, 31 10:53, 32 22:58, 36 02:32, 39 02:49, 46 01:28, 49 07:45.
# Un .glb par meuble, un objet par matériau, nommé comme lui : Godot pose les couleurs d'après le nom (Village._poser_modele).
# Repère Godot (x droite, y haut, face vers +z), en mètres ; Tom mesure 1,77 m.
# Origine : au sol au centre ; objets accrochés au mur : au dos, au centre ; lampe suspendue : au point d'accroche du plafond.
#
#   blender -b --factory-startup -P game/outils/blender/meubles.py -- game/modeles/interieur [nom ...] [--apercu=dossier]
import bpy, sys, math, os, random
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
dossier = args[0]
apercu = next((a.split("=", 1)[1] for a in args if a.startswith("--apercu=")), None)
voulus = [a for a in args[1:] if not a.startswith("--")]

COULEURS = {"creux": (0.59, 0.33, 0.16), "pli": (0.47, 0.25, 0.13), "creux_v": (0.29, 0.42, 0.24), "pli_v": (0.23, 0.33, 0.19),
    "oreiller": (0.81, 0.84, 0.80), "linge": (0.59, 0.63, 0.73), "bande": (0.44, 0.20, 0.24), "cuvette": (0.75, 0.77, 0.84), "bandeau": (0.43, 0.53, 0.83),    # seulement pour les rendus de contrôle : le jeu a sa propre palette
    "bois": (0.50, 0.27, 0.14), "bois_fonce": (0.24, 0.11, 0.08), "bois_vert": (0.10, 0.22, 0.20), "couverture": (0.62, 0.27, 0.10),
    "couverture_verte": (0.18, 0.34, 0.16), "drap": (0.82, 0.84, 0.84), "fer": (0.06, 0.06, 0.08), "zinc": (0.36, 0.42, 0.50),
    "porcelaine": (0.86, 0.87, 0.85), "faience_bleue": (0.22, 0.34, 0.58), "nappe": (0.55, 0.42, 0.68), "tissu_vert": (0.20, 0.36, 0.22),
    "rideau": (0.60, 0.20, 0.16), "verre": (0.62, 0.74, 0.80), "laiton": (0.66, 0.50, 0.18), "fleur": (0.82, 0.30, 0.34),
    "feuille": (0.20, 0.45, 0.16), "habit_a": (0.10, 0.18, 0.38), "habit_b": (0.12, 0.30, 0.18), "paille": (0.82, 0.66, 0.30),
    "tableau_ciel": (0.14, 0.26, 0.60), "tableau_blanc": (0.90, 0.92, 0.95), "tableau_brun": (0.30, 0.16, 0.10),
    "tapis": (0.48, 0.14, 0.14), "tapis_bord": (0.72, 0.55, 0.36), "livre_a": (0.55, 0.16, 0.12), "livre_b": (0.16, 0.32, 0.26),
    "cire": (0.92, 0.88, 0.70), "eau": (0.20, 0.42, 0.62),
}
FACES = [(4, 5, 7, 6), (1, 0, 2, 3), (5, 1, 3, 7), (0, 4, 6, 2), (6, 7, 3, 2), (0, 1, 5, 4)]


def rotation(rot):
    rx, ry, rz = (math.radians(a) for a in rot)
    return Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(rz, 3, 'Z')


class Maillage:
    def __init__(self):
        self.mats = {}
        self.R = Matrix.Identity(3)
        self.t = Vector((0, 0, 0))

    def cadre(self, pos=(0, 0, 0), rot_y=0.0):
        self.R = Matrix.Rotation(math.radians(rot_y), 3, 'Y')
        self.t = Vector(pos)

    def ajouter(self, mat, pts, faces, convexe=True):
        assert mat in COULEURS, mat
        v, f = self.mats.setdefault(mat, ([], []))
        n = len(v)
        pw = [self.R @ Vector(p) + self.t for p in pts]
        v.extend(tuple(p) for p in pw)
        if convexe:   # faces retournées au besoin pour regarder vers l'extérieur
            c = sum(pw, Vector((0, 0, 0))) / len(pw)
            nouv = []
            for fa in faces:
                nrm = (pw[fa[1]] - pw[fa[0]]).cross(pw[fa[2]] - pw[fa[0]])
                ctr = sum((pw[i] for i in fa), Vector((0, 0, 0))) / len(fa)
                nouv.append(tuple(reversed(fa)) if nrm.dot(ctr - c) < 0 else tuple(fa))
            faces = nouv
        f.extend(tuple(n + i for i in fa) for fa in faces)

    def boite(self, mat, taille, pos, rot=(0, 0, 0)):
        Rb = rotation(rot)
        sx, sy, sz = taille[0] / 2, taille[1] / 2, taille[2] / 2
        pts = [Rb @ Vector((sx if i & 1 else -sx, sy if i & 2 else -sy, sz if i & 4 else -sz)) + Vector(pos) for i in range(8)]
        self.ajouter(mat, pts, FACES)

    def cylindre(self, mat, r_bas, r_haut, h, pos, n=10, rot=(0, 0, 0)):
        Rb = rotation(rot)
        pts = [Rb @ Vector((r * math.cos(math.tau * i / n), y, r * math.sin(math.tau * i / n))) + Vector(pos)
               for r, y in ((r_bas, -h / 2), (r_haut, h / 2)) for i in range(n)]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))]
        self.ajouter(mat, pts, faces)

    def tige(self, mat, a, b, r, n=6, r2=None):
        a, b = Vector(a), Vector(b)
        d = b - a
        Q = d.to_track_quat('Y', 'Z').to_matrix()
        pts = [Q @ Vector((rr * math.cos(math.tau * i / n), y, rr * math.sin(math.tau * i / n))) + a
               for rr, y in ((r, 0), (r if r2 is None else r2, d.length)) for i in range(n)]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))]
        self.ajouter(mat, pts, faces)

    def tour(self, mat, profil, pos, n=10, ex=1.0, ez=1.0):
        """Forme tournée : profil [(rayon, hauteur)...] de bas en haut par l'extérieur (puis redescend pour l'intérieur)."""
        x, y, z = pos
        pts = [(x + r * ex * math.cos(math.tau * i / n), y + h, z + r * ez * math.sin(math.tau * i / n))
               for r, h in profil for i in range(n)]
        faces = []
        for j in range(len(profil) - 1):
            for i in range(n):
                a, b = j * n + i, j * n + (i + 1) % n
                faces.append((a, a + n, b + n, b))
        self.ajouter(mat, pts, faces, convexe=False)

    def plaque(self, mat, poly, z0, z1):
        """Polygone CONVEXE (x, y) étiré de z0 à z1."""
        n = len(poly)
        pts = [(x, y, z0) for x, y in poly] + [(x, y, z1) for x, y in poly]
        self.ajouter(mat, pts, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])

    def nappe(self, mat, lignes):
        """Surface entre des lignes de points (même longueur), visible des deux côtés."""
        n = len(lignes[0])
        pts = [p for l in lignes for p in l]
        faces = []
        for j in range(len(lignes) - 1):
            for i in range(n - 1):
                a = j * n + i
                faces.append((a, a + 1, a + 1 + n, a + n))
        self.ajouter(mat, pts, faces, convexe=False)
        self.ajouter(mat, pts, [tuple(reversed(f)) for f in faces], convexe=False)

    def objets(self):
        sortie = []
        for mat, (v, f) in self.mats.items():
            me = bpy.data.meshes.new(mat)
            me.from_pydata([(x, -z, y) for x, y, z in v], [], f)
            me.update()
            o = bpy.data.objects.new(mat, me)
            bpy.context.scene.collection.objects.link(o)
            sortie.append(o)
        return sortie


def arche(cx, y0, w, y1, fleche, n=8):
    """Planche à dessus arrondi : bas y0, épaules y1, flèche au milieu."""
    pts = [(cx - w / 2, y0), (cx + w / 2, y0)]
    pts += [(cx + w / 2 * math.cos(math.pi * i / n), y1 + fleche * math.sin(math.pi * i / n)) for i in range(n + 1)]
    return pts


def pieds(m, mat, w, d, h, e=0.08, retrait=0.06, pos=(0, 0, 0)):
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite(mat, (e, h, e), (pos[0] + sx * (w / 2 - retrait - e / 2), pos[1] + h / 2, pos[2] + sz * (d / 2 - retrait - e / 2)))


# --------------------------------------------------------------------------
# Petits objets réutilisés
# --------------------------------------------------------------------------

def cruche(m, mat, pos, h=0.3, n=10):
    x, y, z = pos
    m.tour(mat, [(0.001, 0), (h * 0.22, 0), (h * 0.34, h * 0.28), (h * 0.30, h * 0.52), (h * 0.17, h * 0.76), (h * 0.26, h),
                 (h * 0.21, h * 0.98), (h * 0.12, h * 0.76), (0.001, h * 0.7)], pos, n)
    for a, b in (((h * 0.2, h * 0.88), (h * 0.46, h * 0.72)), ((h * 0.46, h * 0.72), (h * 0.44, h * 0.42)), ((h * 0.44, h * 0.42), (h * 0.3, h * 0.34))):
        m.tige(mat, (x + a[0], y + a[1], z), (x + b[0], y + b[1], z), h * 0.045, 5)


def bouquet(m, pos, h=0.3, graine=1, nb=7):
    rng = random.Random(graine)
    x, y, z = pos
    nb *= 3
    ray = h * 0.5
    for i in range(nb):   # une boule de fleurs : points répartis sur une sphère aplatie
        k = 1 - 1.6 * (i + 0.5) / nb
        a = i * 2.39996 + rng.random() * 0.4
        r = math.sqrt(max(0.0, 1 - k * k)) * ray * rng.uniform(0.75, 1.05)
        p = (x + math.cos(a) * r, y + h * 0.82 + k * ray * 0.8, z + math.sin(a) * r)
        m.tige("feuille", (x, y - h * 0.15, z), p, 0.004, 3)
        m.cylindre("fleur" if i % 4 else "porcelaine", 0.012, 0.033, 0.032, p, 7)
        if i % 3 == 0:
            m.boite("feuille", (0.075, 0.012, 0.038), (x + (p[0] - x) * 0.8, y + (p[1] - y) * 0.75, z + (p[2] - z) * 0.8), (0, -math.degrees(a), 30))


def assiette_debout(m, pos, r, mat="porcelaine"):
    m.cylindre(mat, r, r, 0.022, pos, 8, (80, 0, 0))
    m.cylindre("faience_bleue", r * 0.6, r * 0.6, 0.004, (pos[0], pos[1] + 0.002, pos[2] + 0.014), 8, (80, 0, 0))


def pile(m, pos, r, nb):
    x, y, z = pos
    for i in range(nb):
        m.cylindre("porcelaine", r * 0.72, r, 0.022, (x, y + 0.011 + i * 0.03, z), 8)


def tasse(m, pos, mat="porcelaine"):
    x, y, z = pos
    m.tour(mat, [(0.001, 0), (0.032, 0), (0.048, 0.085), (0.038, 0.085), (0.001, 0.02)], pos, 8)
    m.boite(mat, (0.025, 0.045, 0.012), (x + 0.055, y + 0.048, z))


# --------------------------------------------------------------------------
# Les meubles
# --------------------------------------------------------------------------

def couette(m, mat, w, z0, z1, haut, tombe, graine, nx=28, nz=30, force=1.0, traits=None):
    """Couverture souple : grands plis en biais, côtés qui retombent ; traits = (creux, pli) peints dans les plis."""
    rng = random.Random(graine)
    ph = [rng.uniform(0, 6.28) for _ in range(6)]

    def plis(x, z):
        return force * (0.035 * math.sin((z + 0.6 * x) * 13.0 + ph[0]) + 0.018 * math.sin((z - 0.45 * x) * 7.5 + ph[1]))

    def dessus(x, z):
        u = max(-1.0, min(1.0, x / (w / 2 - 0.02)))
        return haut + 0.015 + plis(x, z) + 0.02 * (1 - u * u)

    lignes = []
    for j in range(nz + 1):
        z = z0 + (z1 - z0) * j / nz
        ligne = []
        for i in range(nx + 1):
            u = -1 + 2 * i / nx
            a = abs(u)
            if a <= 0.74:
                x = u / 0.74 * (w / 2 - 0.02)
                y = dessus(x, z)
            else:
                k = (a - 0.74) / 0.26
                bord = math.copysign(w / 2 - 0.02, u)
                x = bord + math.copysign(0.095 * math.sin(min(k * 2.2, 1.0) * math.pi / 2), u)
                vague = 0.05 * math.sin(z * 13 + ph[3] + (2 if u > 0 else 0)) + 0.022 * math.sin(z * 29 + ph[4])
                y = dessus(bord, z) - (tombe + vague) * k ** 1.4
                x += math.copysign(0.022 * math.sin(z * 17 + ph[5]) * k, u)
            ligne.append((x, y, z + (0.012 * math.sin(u * 9 + ph[2]) if j in (0, nz) else 0)))
        lignes.append(ligne)
    m.nappe(mat, lignes)
    if not traits:
        return

    def ruban(nom, xa, za, xb, zb, large, courbe):
        d = math.hypot(xb - xa, zb - za)
        nxr, nzr = -(zb - za) / d, (xb - xa) / d
        bords = [[], []]
        for i in range(17):
            t = i / 16
            l = large * math.sin(math.pi * (0.04 + 0.92 * t))
            c = courbe * math.sin(math.pi * t)
            for k, s in enumerate((-1, 1)):
                x = xa + (xb - xa) * t + nxr * (c + s * l / 2)
                z = za + (zb - za) * t + nzr * (c + s * l / 2)
                x = max(-w / 2 + 0.03, min(w / 2 - 0.03, x))
                z = max(z0 + 0.02, min(z1 - 0.02, z))
                bords[k].append((x, dessus(x, z) + 0.006, z))
        m.nappe(nom, bords)

    demi = w / 2 - 0.08
    for k in range(-8, 9):   # les creux : au fond des grands plis
        c = (1.5 * math.pi + 2 * math.pi * k - ph[0]) / 13.0
        if not z0 + 0.1 < c < z1 - 0.1:
            continue
        xa = rng.uniform(-demi, -0.1)
        xb = min(demi, xa + rng.uniform(0.45, 0.75))
        ruban(traits[0], xa, c - 0.6 * xa, xb, c - 0.6 * xb, 0.05 * force, 0.0)
    for i in range(7):   # les traits de pli
        z = z0 + (z1 - z0) * (i + 0.6) / 7.4
        x = rng.uniform(-demi, demi * 0.3)
        lg = rng.uniform(0.3, 0.6)
        ruban(traits[1], x, z, x + lg * 0.86, z - lg * 0.5 * rng.uniform(0.6, 1.1), 0.014 * force, rng.uniform(-0.05, 0.05))


def oreiller(m, pos, w, d, h):
    """Oreiller carré et gonflé, aux coins pincés."""
    n = 18
    x0, y0, z0 = pos
    for signe, ep in ((1.0, h), (-1.0, h * 0.28)):
        lignes = []
        for j in range(n + 1):
            v = -math.cos(math.pi * j / n)
            ligne = []
            for i in range(n + 1):
                u = -math.cos(math.pi * i / n)
                gonfle = (max(0.0, 1 - u ** 4) * max(0.0, 1 - v ** 4)) ** 0.42
                x = u * w / 2 * (1 - 0.09 * (1 - v * v))
                z = v * d / 2 * (1 - 0.12 * (1 - u * u))
                ride = 0.008 * math.sin(u * 7 + v * 5) * gonfle
                ligne.append((x0 + x, y0 + signe * ep * gonfle + ride, z0 + z))
            lignes.append(ligne)
        m.nappe("oreiller", lignes)


def drap_jete(m):
    """Drap bleu-gris jeté au pied d'un lit (épisode 36) ; même repère que « lit »."""
    rng = random.Random(36)
    #         z      y     demi-largeur gauche / droite
    profil = [(0.62, 0.708, 0.20), (0.80, 0.715, 0.27), (0.95, 0.712, 0.30), (1.06, 0.74, 0.31), (1.11, 0.745, 0.31),
              (1.165, 0.69, 0.32), (1.18, 0.55, 0.30), (1.19, 0.40, 0.33), (1.20, 0.27, 0.27)]
    n = 20
    lignes = []
    for j, (z, y, l) in enumerate(profil):
        ligne = []
        for i in range(n + 1):
            u = -1 + 2 * i / n
            pli = 0.022 * math.sin(u * 8.5 + j * 0.55)
            bas = 0.06 * math.sin(u * 4 + 1.0) if j == len(profil) - 1 else 0.0
            devant = z + (pli * 0.6 if j > 5 else 0.0)
            ligne.append((-0.14 + u * l + 0.02 * rng.uniform(-1, 1), y + (pli if j < 4 else 0.004 * abs(math.sin(u * 8.5))) + bas, devant))
        lignes.append(ligne)
    m.nappe("linge", lignes)


def lit(m):
    w, l = 1.1, 2.3
    # Tête (vers -z) : dosseret cintré à moulure. Pied : panneau droit sous une traverse.
    for z, hp in ((-l / 2 + 0.05, 1.2), (l / 2 - 0.05, 0.72)):
        for s in (-1, 1):
            m.boite("bois_vert", (0.11, hp, 0.1), (s * (w / 2 - 0.055), hp / 2, z))
            m.boite("bois_vert", (0.13, 0.04, 0.12), (s * (w / 2 - 0.055), hp + 0.02, z))
    z = -l / 2 + 0.05
    m.plaque("bois_vert", arche(0, 0.24, w - 0.18, 0.98, 0.16), z - 0.028, z + 0.028)
    for f in (-1, 1):
        pts = arche(0, 0.34, w - 0.36, 0.9, 0.13)[1:] + [(-(w - 0.36) / 2, 0.34)]
        for a, b in zip(pts, pts[1:]):
            m.tige("bois_vert", (a[0], a[1], z + f * 0.034), (b[0], b[1], z + f * 0.034), 0.014, 4)
    z = l / 2 - 0.05
    m.boite("bois_vert", (w - 0.18, 0.38, 0.05), (0, 0.43, z))
    m.boite("bois_vert", (w - 0.18, 0.07, 0.08), (0, 0.645, z))
    for f in (-1, 1):
        for y in (0.33, 0.55):
            m.boite("bois_vert", (w - 0.36, 0.025, 0.014), (0, y, z + f * 0.03))
        for s in (-1, 1):
            m.boite("bois_vert", (0.025, 0.245, 0.014), (s * (w / 2 - 0.19), 0.44, z + f * 0.03))
    for s in (-1, 1):
        m.boite("bois_vert", (0.06, 0.2, l - 0.12), (s * (w / 2 - 0.04), 0.33, 0))
    m.boite("drap", (w - 0.12, 0.2, l - 0.14), (0, 0.45, 0))
    # Couverture qui retombe sur les côtés, revers près de l'oreiller.
    couette(m, "couverture", w, -0.62, l / 2 - 0.11, 0.6, 0.29, 3, 40, 56, 1.0, ("creux", "pli"))
    couette(m, "couverture", w + 0.02, -0.66, -0.44, 0.645, 0.2, 5, 28, 8, 0.45)
    oreiller(m, (0, 0.6, -0.86), 0.74, 0.44, 0.15)


def lit_polly(m):
    w, l = 1.6, 2.3
    for z, hp in ((-l / 2 + 0.06, 1.5), (l / 2 - 0.06, 1.05)):
        for s in (-1, 1):
            x = s * (w / 2 - 0.06)
            m.boite("bois_fonce", (0.11, 0.62, 0.11), (x, 0.31, z))
            m.tour("bois_fonce", [(0.055, 0.62), (0.035, 0.68), (0.05, (hp - 0.62) / 2 + 0.62), (0.038, hp - 0.12), (0.06, hp - 0.09),
                                  (0.025, hp - 0.05), (0.055, hp), (0.001, hp + 0.06)], (x, 0, z), 8)
        if hp > 1.2:   # tête : panneau et fronton chantourné
            m.plaque("bois", arche(0, 0.45, w - 0.22, 1.02, 0.12), z - 0.03, z + 0.03)
            m.plaque("bois_fonce", arche(0, 1.08, 0.7, 1.16, 0.17), z - 0.035, z + 0.035)
            for a, b in ((-w / 2 + 0.1, -0.33), (0.33, w / 2 - 0.1)):
                m.tige("bois_fonce", (a, 1.08, z), (b, 1.08, z), 0.035, 6)
        else:          # pied : panneau bas et barre tournée
            m.plaque("bois", arche(0, 0.3, w - 0.22, 0.6, 0.1), z - 0.03, z + 0.03)
            m.tige("bois_fonce", (-w / 2 + 0.1, 0.9, z), (w / 2 - 0.1, 0.9, z), 0.03, 8)
            for x in (-0.45, 0, 0.45):
                m.tige("bois_fonce", (x, 0.66, z), (x, 0.9, z), 0.022, 6)
    for s in (-1, 1):
        m.boite("bois_fonce", (0.07, 0.22, l - 0.14), (s * (w / 2 - 0.06), 0.34, 0))
    m.boite("drap", (w - 0.16, 0.22, l - 0.16), (0, 0.47, 0))
    couette(m, "couverture_verte", w, -0.62, l / 2 - 0.12, 0.63, 0.37, 8, 48, 56, 0.6, ("creux_v", "pli_v"))
    couette(m, "couverture_verte", w + 0.02, -0.68, -0.45, 0.672, 0.24, 9, 36, 8, 0.3)
    oreiller(m, (0, 0.63, -0.83), 1.12, 0.46, 0.17)


def table_cuisine(m):
    w, d = 1.6, 1.0
    m.boite("bois", (w, 0.06, d), (0, 0.77, 0))
    for s in (-1, 1):
        m.boite("bois_fonce", (w - 0.18, 0.1, 0.03), (0, 0.69, s * (d / 2 - 0.09)))
        m.boite("bois_fonce", (0.03, 0.1, d - 0.18), (s * (w / 2 - 0.09), 0.69, 0))
    pieds(m, "bois_fonce", w, d, 0.74, 0.09, 0.05)


def chaise(m, hat=False):
    w = 0.46
    m.boite("bois", (w, 0.055, w), (0, 0.475, 0))
    for s in (-1, 1):
        m.boite("bois", (0.05, 0.45, 0.05), (s * 0.19, 0.225, 0.19))
        m.boite("bois", (0.055, 1.02, 0.05), (s * 0.195, 0.51, -0.205))
        m.boite("bois", (0.03, 0.035, w - 0.1), (s * 0.19, 0.17, 0))
    m.boite("bois", (0.36, 0.035, 0.03), (0, 0.17, 0.19))
    m.boite("bois", (0.36, 0.11, 0.028), (0, 0.93, -0.205))
    m.boite("bois", (0.36, 0.07, 0.028), (0, 0.73, -0.205))


def chaise_chapeau(m):
    chaise(m)
    m.boite("habit_b", (0.2, 0.44, 0.02), (-0.09, 0.75, -0.168))
    m.boite("habit_b", (0.2, 0.05, 0.08), (-0.09, 0.985, -0.19))
    c = (0.17, 1.0, -0.16)
    Q = rotation((62, 0, -18))
    for r0, r1, h, y in ((0.2, 0.19, 0.014, 0.0), (0.105, 0.085, 0.09, 0.05)):
        d = Q @ Vector((0, y, 0))
        m.cylindre("paille", r0, r1, h, (c[0] + d.x, c[1] + d.y, c[2] + d.z), 12, (62, 0, -18))
    d = Q @ Vector((0, 0.022, 0))
    m.cylindre("habit_a", 0.108, 0.106, 0.03, (c[0] + d.x, c[1] + d.y, c[2] + d.z), 12, (62, 0, -18))


def poele(m):
    # Cuisinière en fonte sur pieds courbes, porte de four, plateau qui dépasse, bouilloire, tuyau.
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.tige("fer", (sx * 0.5, 0, sz * 0.3), (sx * 0.42, 0.22, sz * 0.24), 0.028, 6, 0.045)
    m.boite("fer", (1.0, 0.52, 0.58), (0, 0.46, 0))
    m.boite("fer", (1.06, 0.05, 0.64), (0, 0.205, 0))
    m.boite("fer", (1.16, 0.07, 0.72), (0, 0.755, 0))
    for x, lw in ((-0.24, 0.4), (0.25, 0.34)):
        m.boite("fer", (lw, 0.32, 0.03), (x, 0.45, 0.3))
        m.boite("zinc", (0.1, 0.03, 0.03), (x, 0.52, 0.325))
    for x, z in ((-0.3, 0.1), (0.06, 0.1)):
        m.cylindre("fer", 0.13, 0.13, 0.015, (x, 0.797, z), 10)
    m.boite("fer", (1.16, 0.2, 0.03), (0, 0.89, -0.345))
    m.tige("zinc", (-0.55, 0.62, 0.38), (0.55, 0.62, 0.38), 0.016)
    for s in (-1, 1):
        m.tige("zinc", (s * 0.55, 0.62, 0.38), (s * 0.55, 0.73, 0.34), 0.012)
    m.cylindre("fer", 0.1, 0.1, 0.07, (0.36, 0.825, -0.19), 16)
    k = (-0.3, 0.805, 0.1)
    m.tour("fer", [(0.001, 0), (0.12, 0), (0.15, 0.08), (0.12, 0.17), (0.05, 0.2), (0.001, 0.205)], k, 10)
    m.cylindre("fer", 0.025, 0.02, 0.035, (-0.3, 1.025, 0.1), 8)
    m.tige("fer", (-0.19, 0.89, 0.1), (-0.07, 1.0, 0.1), 0.028, 6, 0.016)
    pts = [(-0.4, 0.95), (-0.37, 1.09), (-0.3, 1.13), (-0.23, 1.09), (-0.2, 0.95)]
    for a, b in zip(pts, pts[1:]):
        m.tige("fer", (a[0], a[1], 0.1), (b[0], b[1], 0.1), 0.012, 5)


def evier(m):
    w, d = 1.15, 0.65
    m.boite("bois_fonce", (w - 0.06, 0.66, d - 0.06), (0, 0.33, -0.01))
    for x in (-0.27, 0.27):
        m.boite("bois", (0.46, 0.52, 0.02), (x, 0.34, d / 2 - 0.035))
        m.boite("laiton", (0.035, 0.035, 0.03), (x - 0.15 * (1 if x > 0 else -1), 0.45, d / 2 - 0.015))
    m.boite("bois", (w, 0.05, d), (0, 0.685, 0))
    for s in (-1, 1):
        m.boite("bois", (w, 0.16, 0.06), (0, 0.79, s * (d / 2 - 0.03)))
        m.boite("bois", (0.06, 0.16, d - 0.12), (s * (w / 2 - 0.03), 0.79, 0))
    for s in (-1, 1):
        m.boite("faience_bleue", (w - 0.12, 0.155, 0.035), (0, 0.795, s * (d / 2 - 0.078)))
        m.boite("faience_bleue", (0.035, 0.155, d - 0.19), (s * (w / 2 - 0.078), 0.795, 0))
    m.boite("eau", (w - 0.19, 0.02, d - 0.19), (0, 0.775, 0))


def etagere_vaisselle(m):
    w, h, d = 1.05, 1.15, 0.26
    y0 = -h / 2
    m.boite("bois_fonce", (w - 0.06, h - 0.06, 0.02), (0, 0, 0.01))
    for s in (-1, 1):
        m.boite("bois", (0.045, h, d), (s * (w / 2 - 0.022), 0, d / 2))
    for y in (y0 + 0.022, y0 + 0.24, y0 + 0.66, h / 2 - 0.022):
        m.boite("bois", (w, 0.045, d), (0, y, d / 2))
    m.boite("bois", (0.04, h - 0.26, d - 0.03), (0.08, 0.11, d / 2))
    # Trois petits tiroirs en bas à droite.
    for i in range(3):
        x = 0.17 + i * 0.13
        m.boite("bois", (0.115, 0.16, 0.02), (x, y0 + 0.13, d - 0.01))
        m.boite("laiton", (0.025, 0.025, 0.02), (x, y0 + 0.13, d + 0.01))
    for i in range(5):   # assiettes dans le râtelier
        m.cylindre("porcelaine", 0.15, 0.15, 0.018, (-0.39 + i * 0.085, y0 + 0.84, 0.11), 10, (80, 0, 62))
    m.tige("bois", (-w / 2, y0 + 0.77, d - 0.04), (0.08, y0 + 0.77, d - 0.04), 0.012, 4)
    for i in range(3):
        tasse(m, (0.17 + i * 0.12, y0 + 0.69, 0.14))
    cruche(m, "porcelaine", (-0.26, y0 + 0.265, 0.14), 0.3)
    for i, mat in enumerate(("laiton", "tableau_brun", "faience_bleue")):
        m.cylindre(mat, 0.05, 0.05, 0.13, (0.19 + i * 0.12, y0 + 0.75 - 0.42 + 0.02, 0.13), 8)
    for i in range(3):   # boîtes sur le dessus
        m.boite("habit_b" if i % 2 else "paille", (0.22, 0.14, 0.17), (-0.3 + i * 0.29, h / 2 + 0.07, 0.12))
        m.boite("bois_fonce", (0.23, 0.025, 0.18), (-0.3 + i * 0.29, h / 2 + 0.15, 0.12))


def barre_ustensiles(m):
    m.boite("bois_fonce", (0.78, 0.07, 0.04), (0, 0, 0.02))
    for x in (-0.25, 0.0, 0.25):
        m.boite("fer", (0.02, 0.02, 0.05), (x, 0.0, 0.06))
    # spatule de bois, pelle de fer, louche
    m.tige("bois", (-0.25, 0.0, 0.075), (-0.25, -0.3, 0.075), 0.014)
    m.plaque("bois", [(-0.295, -0.45), (-0.205, -0.45), (-0.23, -0.29), (-0.27, -0.29)], 0.065, 0.085)
    m.tige("fer", (0.0, 0.0, 0.075), (0.0, -0.32, 0.075), 0.01)
    m.boite("fer", (0.11, 0.13, 0.012), (0.0, -0.38, 0.075))
    m.tige("bois", (0.25, 0.0, 0.075), (0.25, -0.37, 0.075), 0.012)
    m.tour("bois", [(0.001, -0.045), (0.05, -0.03), (0.07, 0.015), (0.055, 0.015), (0.001, -0.02)], (0.25, -0.37, 0.085), 8)


def tonneau_eau(m):
    m.tour("bois_fonce", [(0.001, 0), (0.30, 0), (0.37, 0.25), (0.385, 0.45), (0.365, 0.68), (0.33, 0.85), (0.29, 0.85), (0.29, 0.74)], (0, 0, 0), 14)
    for y, r in ((0.08, 0.33), (0.3, 0.378), (0.64, 0.38), (0.8, 0.348)):
        m.tour("fer", [(r, y), (r + 0.006, y + 0.045)], (0, 0, 0), 14)
    m.cylindre("eau", 0.295, 0.295, 0.01, (0, 0.76, 0), 14)
    m.tige("bois", (-0.46, 0.875, 0.16), (0.12, 0.87, 0.06), 0.018)
    m.tour("bois", [(0.001, -0.05), (0.07, -0.035), (0.09, 0.02), (0.075, 0.02), (0.001, -0.02)], (0.19, 0.865, 0.048), 10)


def buffet(m):
    w, h, d = 1.3, 2.15, 0.5
    for s in (-1, 1):
        m.boite("bois_fonce", (0.05, h, d), (s * (w / 2 - 0.025), h / 2, 0))
    m.boite("bois_fonce", (w - 0.1, h - 0.06, 0.03), (0, h / 2, -d / 2 + 0.015))
    m.boite("bois", (w + 0.1, 0.08, d + 0.06), (0, h - 0.0, 0))
    m.boite("bois_fonce", (w, 0.08, d), (0, 0.04, 0))
    for y in (0.6, 1.12, 1.58):
        m.boite("bois", (w - 0.08, 0.04, d - 0.04), (0, y, 0))
    for s in (-1, 1):
        m.boite("bois", (w / 2 - 0.08, 0.46, 0.03), (s * (w / 4 - 0.01), 0.33, d / 2 - 0.02))
        m.boite("laiton", (0.035, 0.035, 0.03), (s * 0.08, 0.36, d / 2 + 0.01))
        # portes du haut grandes ouvertes (charnières au bord)
        a = math.radians(162)
        x0, z0, lp = s * (w / 2), d / 2, w / 2 - 0.06
        cx, cz = x0 - s * math.cos(a) * lp / 2, z0 + math.sin(a) * lp / 2
        m.boite("bois", (lp, h - 0.72, 0.035), (cx, 0.62 + (h - 0.72) / 2, cz), (0, s * 162, 0))
    for i in range(10):   # chandeliers
        x = -0.51 + i * 0.113
        m.tour("porcelaine", [(0.001, 0), (0.05, 0), (0.048, 0.025), (0.024, 0.05), (0.036, 0.09), (0.022, 0.13), (0.03, 0.19),
                              (0.02, 0.24), (0.038, 0.29), (0.001, 0.29)], (x, 1.6, 0.04 - 0.08 * (i % 2)), 12)
        m.cylindre("cire", 0.011, 0.011, 0.07, (x, 1.915, 0.04 - 0.08 * (i % 2)), 4)
    for x in (-0.44, 0.45):
        assiette_debout(m, (x, 1.33, -0.14), 0.18)
    assiette_debout(m, (0.0, 1.36, -0.17), 0.2, "faience_bleue")
    for x, y, z, r in ((-0.44, 1.33, -0.14, 0.18), (0.45, 1.33, -0.14, 0.18), (0.0, 1.36, -0.17, 0.2)):   # filet doré
        for k in range(24):
            a0, a1 = k * math.pi / 12, (k + 1) * math.pi / 12
            m.tige("laiton", (x + math.cos(a0) * r * 0.86, y + math.sin(a0) * r * 0.86, z + 0.03),
                   (x + math.cos(a1) * r * 0.86, y + math.sin(a1) * r * 0.86, z + 0.03), 0.006, 6)
    for k in range(4):
        m.cylindre("laiton", 0.153, 0.153, 0.005, (0.3, 0.636 + k * 0.022, 0.06), 20)
    m.tour("porcelaine", [(0.001, 0), (0.09, 0), (0.17, 0.08), (0.17, 0.14), (0.06, 0.19), (0.001, 0.2)], (0.2, 1.14, 0.06), 8, 1.0, 0.75)
    m.cylindre("laiton", 0.03, 0.022, 0.04, (0.2, 1.355, 0.06), 8)
    cruche(m, "porcelaine", (-0.3, 1.14, 0.06), 0.24, 6)
    for i in range(2):
        tasse(m, (0.18 + i * 0.18, 0.9, 0.12))
        m.tige("bois_fonce", (0.2 + i * 0.18, 1.1, 0.12), (0.2 + i * 0.18, 0.99, 0.12), 0.006, 3)
    pile(m, (0.3, 0.62, 0.06), 0.15, 4)
    cruche(m, "porcelaine", (-0.38, 0.62, 0.04), 0.3, 6)
    pile(m, (-0.08, 0.62, 0.07), 0.11, 2)


def table_salon(m):
    w, d, h = 1.55, 1.05, 0.8
    pieds(m, "bois_fonce", w, d, 0.5, 0.08, 0.1)
    m.boite("nappe", (w, 0.025, d), (0, h, 0))
    # Pan qui tombe, avec des plis aux coins et le long des côtés.
    haut, bas = [], []
    coins = [(-w / 2, d / 2), (w / 2, d / 2), (w / 2, -d / 2), (-w / 2, -d / 2)]
    for k in range(4):
        a, b = Vector((coins[k][0], coins[k][1])), Vector((coins[(k + 1) % 4][0], coins[(k + 1) % 4][1]))
        n = Vector((-(b - a).y, (b - a).x)).normalized()
        for i in range(8):
            p = a.lerp(b, i / 8)
            pli = 0.035 + 0.025 * (i % 2)
            dehors = n if i else (a.normalized())
            haut.append((p.x, h + 0.0125, p.y))
            bas.append((p.x + dehors.x * pli, 0.34 - 0.03 * (i % 2) - (0.05 if i == 0 else 0), p.y + dehors.y * pli))
    for i in range(1, len(haut), 2):   # raies claires du pan
        a, b = Vector(haut[i]), Vector(bas[i])
        dehors = Vector((b.x - a.x, 0, b.z - a.z)).normalized() * 0.004
        lat = Vector((-dehors.z, 0, dehors.x)).normalized() * 0.006
        m.nappe("drap", [[tuple(a + dehors - lat), tuple(a + dehors + lat)], [tuple(b + dehors - lat), tuple(b + dehors + lat)]])
    haut.append(haut[0]); bas.append(bas[0])
    m.nappe("nappe", [haut, bas])
    for y, k in ((0.68, 0.33), (0.5, 0.72)):   # raies en travers
        l1 = [tuple(Vector(a).lerp(Vector(b), k)) for a, b in zip(haut, bas)]
        cote = [Vector((p[0], 0, p[2])) for p in l1]
        l1 = [tuple(Vector(p) + c.normalized() * 0.006) for p, c in zip(l1, cote)]
        m.nappe("drap", [l1, [(p[0], p[1] - 0.008, p[2]) for p in l1]])
    for i in range(-3, 4):
        m.boite("drap", (0.008, 0.002, d), (i * w / 8, h + 0.014, 0))
    for i in range(-2, 3):
        m.boite("drap", (w, 0.002, 0.008), (0, h + 0.0145, i * d / 6))
    m.tour("faience_bleue", [(0.001, 0), (0.06, 0), (0.095, 0.08), (0.075, 0.15), (0.04, 0.2), (0.055, 0.24), (0.04, 0.23)], (0, h + 0.0125, 0), 10)
    bouquet(m, (0, h + 0.27, 0), 0.24, 4, 9)


def fauteuil(m):
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.tige("bois_fonce", (sx * 0.33, 0, sz * 0.31), (sx * 0.3, 0.3, sz * 0.28), 0.028, 6, 0.04)
    m.boite("bois_fonce", (0.74, 0.1, 0.7), (0, 0.33, 0))
    m.boite("tissu_vert", (0.62, 0.14, 0.62), (0, 0.45, 0.03))
    Q = rotation((-9, 0, 0))
    dos = Maillage()
    dos.plaque("bois_fonce", arche(0, 0.0, 0.68, 0.5, 0.2, 10), -0.05, 0.03)
    dos.plaque("tissu_vert", arche(0, 0.06, 0.56, 0.48, 0.16, 10), 0.02, 0.09)
    for mat, (v, f) in dos.mats.items():
        m.ajouter(mat, [Q @ Vector(p) + Vector((0, 0.38, -0.27)) for p in v], f, convexe=False)
    for s in (-1, 1):
        m.tige("bois_fonce", (s * 0.34, 0.36, 0.26), (s * 0.34, 0.66, 0.24), 0.03, 6)
        m.tige("bois_fonce", (s * 0.34, 0.68, 0.28), (s * 0.33, 0.7, -0.3), 0.04, 8)
        m.boite("tissu_vert", (0.09, 0.05, 0.4), (s * 0.34, 0.725, 0.0))


def commode(m):
    w, h, d = 1.3, 1.08, 0.55
    m.boite("bois", (w - 0.06, h - 0.13, d - 0.04), (0, 0.08 + (h - 0.13) / 2, -0.01))
    for s in (-1, 1):
        for sz in (-1, 1):
            m.boite("bois_fonce", (0.1, 0.09, 0.1), (s * (w / 2 - 0.09), 0.045, sz * (d / 2 - 0.08)))
    m.boite("bois_fonce", (w + 0.04, 0.05, d + 0.04), (0, h - 0.025, 0))
    m.boite("bois_fonce", (w - 0.02, 0.05, d), (0, 0.105, -0.01))
    tiroirs = [(-0.3, 0.9, 0.55, 0.17), (0.3, 0.9, 0.55, 0.17), (0, 0.69, 1.15, 0.2), (0, 0.46, 1.15, 0.2), (0, 0.23, 1.15, 0.2)]
    for x, y, tw, th in tiroirs:
        m.boite("bois_fonce", (tw + 0.03, th + 0.025, 0.012), (x, y, d / 2 - 0.032))
        m.boite("bois", (tw, th, 0.025), (x, y, d / 2 - 0.02))
        for px in ((x,) if tw < 0.8 else (x - 0.3, x + 0.3)):
            m.boite("laiton", (0.09, 0.022, 0.02), (px, y, d / 2 + 0.002))
    # Miroir penché dans son cadre.
    Q = rotation((-8, 0, 0))
    c = Vector((0.02, h + 0.3, -0.12))
    m.boite("verre", (0.32, 0.48, 0.015), c, (-8, 0, 0))
    for p, t in (((-0.185, 0, 0), (0.05, 0.57, 0.035)), ((0.185, 0, 0), (0.05, 0.57, 0.035)),
                 ((0, 0.265, 0), (0.33, 0.05, 0.035)), ((0, -0.265, 0), (0.33, 0.05, 0.035))):
        m.boite("bois", t, c + Q @ Vector(p), (-8, 0, 0))
    for x, g in ((-0.44, 2), (0.46, 5)):
        m.tour("porcelaine", [(0.001, 0), (0.07, 0), (0.05, 0.04), (0.085, 0.13), (0.035, 0.24), (0.06, 0.29), (0.04, 0.28)], (x, h, -0.06), 10)
        bouquet(m, (x, h + 0.32, -0.06), 0.2, g, 8)


def armoire(m):
    w, h, d = 1.2, 2.25, 0.6
    for s in (-1, 1):
        m.boite("bois_fonce", (0.05, h, d), (s * (w / 2 - 0.025), h / 2, 0))
    m.boite("bois_fonce", (w - 0.1, h - 0.06, 0.025), (0, h / 2, -d / 2 + 0.013))
    m.boite("bois", (w + 0.1, 0.09, d + 0.07), (0, h, 0))
    m.boite("bois", (w, 0.34, d), (0, 0.17, 0))
    m.boite("bois_fonce", (w - 0.18, 0.2, 0.02), (0, 0.19, d / 2 + 0.005))
    m.boite("laiton", (0.12, 0.025, 0.025), (0, 0.19, d / 2 + 0.025))
    m.boite("bois", (w - 0.08, 0.04, d - 0.04), (0, 1.84, 0))
    for x, mat in ((-0.33, "paille"), (0.0, "paille"), (0.34, "drap")):
        for i in range(3):
            m.boite(mat if i < 2 or mat == "drap" else "drap", (0.3, 0.055, 0.38), (x, 1.89 + i * 0.062, 0))
    m.tige("laiton", (-w / 2 + 0.05, 1.73, 0), (w / 2 - 0.05, 1.73, 0), 0.015)
    for i, (mat, lg) in enumerate((("habit_a", 1.05), ("habit_b", 0.9), ("habit_a", 0.78), ("habit_a", 1.1), ("habit_b", 0.95))):
        x = -0.4 + i * 0.2
        m.tige("fer", (x, 1.73, 0), (x, 1.65, 0), 0.007, 3)
        m.plaque(mat, [(x - 0.085, 1.65 - lg), (x + 0.085, 1.65 - lg), (x + 0.075, 1.56), (x + 0.02, 1.66), (x - 0.02, 1.66), (x - 0.075, 1.56)],
                 -0.19 + 0.02 * (i % 2), 0.19 - 0.02 * (i % 2))
    m.plaque("drap", [(0.16, 1.62), (0.2, 1.38), (0.24, 1.62)], 0.19, 0.195)   # plastron de chemise
    # Une porte grande ouverte.
    a, lp = math.radians(120), w / 2
    x0, z0 = w / 2, d / 2
    cx, cz = x0 - math.cos(a) * lp / 2, z0 + math.sin(a) * lp / 2
    m.boite("bois", (lp, h - 0.42, 0.04), (cx, 0.36 + (h - 0.42) / 2, cz), (0, 120, 0))
    m.boite("bois", (lp, h - 0.42, 0.04), (-w / 4, 0.36 + (h - 0.42) / 2, d / 2 - 0.02))
    m.boite("bois_fonce", (lp - 0.2, h - 0.75, 0.012), (-w / 4, 0.36 + (h - 0.42) / 2, d / 2 + 0.005))
    m.boite("laiton", (0.035, 0.07, 0.03), (-0.07, 1.2, d / 2 + 0.02))


def table_toilette(m):
    m.boite("bois", (0.72, 0.05, 0.5), (0, 0.735, 0))
    m.boite("bois_fonce", (0.62, 0.11, 0.42), (0, 0.66, 0))
    m.boite("laiton", (0.05, 0.025, 0.02), (0, 0.66, 0.22))
    pieds(m, "bois_fonce", 0.66, 0.46, 0.71, 0.055, 0.02)
    m.tour("cuvette", [(0.001, 0), (0.15, 0), (0.205, 0.03), (0.228, 0.08), (0.24, 0.12), (0.258, 0.132), (0.226, 0.13), (0.205, 0.07), (0.16, 0.035), (0.001, 0.028)], (0, 0.76, 0), 20)
    cruche(m, "cuvette", (0, 0.785, 0), 0.34, 16)


def lampe_suspendue(m):
    for i in range(5):
        m.boite("fer", (0.012 if i % 2 else 0.034, 0.085, 0.034 if i % 2 else 0.012), (0, -0.04 - i * 0.075, 0))
    m.cylindre("laiton", 0.045, 0.02, 0.05, (0, -0.4, 0), 8)
    m.tour("fer", [(0.23, -0.55), (0.18, -0.5), (0.07, -0.44), (0.02, -0.41), (0.06, -0.45), (0.17, -0.515), (0.23, -0.55)], (0, 0, 0), 12)
    m.tour("verre", [(0.04, -0.71), (0.075, -0.66), (0.05, -0.58), (0.03, -0.5)], (0, 0, 0), 10)
    m.tour("laiton", [(0.001, -0.82), (0.05, -0.81), (0.1, -0.76), (0.09, -0.72), (0.045, -0.71), (0.001, -0.71)], (0, 0, 0), 10)
    for s in (-1, 1):
        m.tige("fer", (s * 0.09, -0.74, 0), (s * 0.2, -0.54, 0), 0.008, 4)
    m.cylindre("cire", 0.016, 0.004, 0.06, (0, -0.665, 0), 6)


def bougeoir(m):
    m.tour("laiton", [(0.001, 0), (0.085, 0), (0.095, 0.022), (0.08, 0.018), (0.02, 0.022), (0.018, 0.06), (0.03, 0.075), (0.001, 0.07)], (0, 0, 0), 12)
    m.tige("laiton", (0.085, 0.015, 0), (0.135, 0.03, 0), 0.008, 5)
    m.tige("laiton", (0.135, 0.03, 0), (0.09, 0.05, 0), 0.008, 5)
    m.cylindre("cire", 0.019, 0.017, 0.17, (0, 0.155, 0), 8)
    m.tige("fer", (0, 0.24, 0), (0.004, 0.265, 0), 0.003, 3)


def cadre_bois(m, w, h, mat="bois", e=0.06):
    for s in (-1, 1):
        m.boite(mat, (e, h, 0.05), (s * (w / 2 - e / 2), 0, 0.025))
        m.boite(mat, (w - 2 * e, e, 0.05), (0, s * (h / 2 - e / 2), 0.025))


def tableau_vapeur(m):
    w, h = 1.0, 0.7
    cadre_bois(m, w, h, "bois_fonce", 0.075)
    cadre_bois(m, w - 0.13, h - 0.13, "laiton", 0.018)
    m.boite("tableau_ciel", (w - 0.15, h - 0.15, 0.012), (0, 0, 0.012))

    def p(mat, poly, z=0.02):
        m.plaque(mat, poly, z - 0.004, z + 0.004)

    p("faience_bleue", [(-0.425, -0.275), (0.425, -0.275), (0.425, -0.14), (-0.425, -0.14)])
    p("tableau_blanc", [(-0.28, -0.14), (0.26, -0.14), (0.31, -0.08), (-0.33, -0.08)], 0.024)
    p("tableau_brun", [(-0.29, -0.165), (0.25, -0.165), (0.26, -0.14), (-0.3, -0.14)], 0.024)
    p("tableau_blanc", [(-0.24, -0.07), (0.22, -0.07), (0.2, 0.01), (-0.22, 0.01)], 0.024)
    p("tableau_blanc", [(-0.15, 0.02), (0.12, 0.02), (0.11, 0.08), (-0.14, 0.08)], 0.024)
    p("tableau_blanc", [(-0.05, 0.09), (0.04, 0.09), (0.03, 0.14), (-0.04, 0.14)], 0.024)
    p("fleur", [(0.02 + 0.085 * math.cos(math.pi * i / 8), -0.14 + 0.095 * math.sin(math.pi * i / 8)) for i in range(9)], 0.034)
    p("tableau_blanc", [(0.02 + 0.045 * math.cos(math.pi * i / 6), -0.14 + 0.05 * math.sin(math.pi * i / 6)) for i in range(7)], 0.042)
    for x in (-0.19, 0.16):
        p("tableau_brun", [(x, 0.01), (x + 0.035, 0.01), (x + 0.035, 0.2), (x, 0.2)], 0.028)
    for k in range(6):
        p("tableau_brun", [(-0.2 + k * 0.07, -0.045), (-0.175 + k * 0.07, -0.045), (-0.175 + k * 0.07, -0.015), (-0.2 + k * 0.07, -0.015)], 0.03)
    for x, y, r in ((0.23, 0.2, 0.04), (0.29, 0.215, 0.028), (-0.12, 0.21, 0.035), (-0.3, -0.2, 0.02), (0.33, -0.19, 0.025)):
        p("tableau_blanc", [(x + r * 1.5 * math.cos(math.tau * i / 8), y + r * 0.6 * math.sin(math.tau * i / 8)) for i in range(8)], 0.022)


def cadre_portrait(m):
    w, h = 0.46, 0.56
    cadre_bois(m, w, h, "bois", 0.045)
    m.boite("paille", (w - 0.09, h - 0.09, 0.012), (0, 0, 0.012))

    def p(mat, poly, z=0.022):
        m.plaque(mat, poly, z - 0.004, z + 0.004)

    # Profil tourné vers la gauche, coiffe de plumes blanches qui tombe, ornement rouge.
    p("tableau_blanc", [(-0.045, 0.165), (0.04, 0.19), (0.11, 0.14), (0.14, 0.03), (0.135, -0.13), (0.085, -0.17), (0.02, -0.06), (-0.06, 0.12)], 0.02)
    p("tableau_brun", [(-0.075, 0.09), (-0.05, 0.125), (-0.005, 0.135), (0.035, 0.11), (0.05, 0.05), (0.03, -0.035), (-0.055, -0.06), (-0.082, 0.02)], 0.026)
    p("tableau_brun", [(-0.078, 0.055), (-0.122, 0.005), (-0.08, -0.005)], 0.026)   # nez
    p("tableau_brun", [(-0.08, -0.02), (-0.092, -0.048), (-0.05, -0.078), (-0.02, -0.05)], 0.026)   # menton
    p("tableau_brun", [(-0.045, -0.05), (0.02, -0.035), (0.035, -0.14), (-0.015, -0.14)], 0.024)   # cou
    p("tableau_brun", [(-0.1, -0.23), (0.11, -0.23), (0.06, -0.15), (-0.02, -0.125), (-0.07, -0.16)], 0.03)   # épaules
    p("fleur", [(0.015, 0.055), (0.048, 0.035), (0.075, 0.065), (0.055, 0.1), (0.022, 0.092)], 0.034)
    p("fer", [(-0.062, 0.052), (-0.038, 0.058), (-0.042, 0.04)], 0.034)   # oeil


def etagere_livres(m):
    w, h, d = 0.95, 0.8, 0.26
    y0 = -h / 2
    for s in (-1, 1):   # joues découpées en triangle vers le bas
        m.cadre((s * (w / 2 - 0.025), 0, 0), -90)
        m.plaque("bois_vert", [(0, y0), (0.06, y0), (d, y0 + 0.28), (d, h / 2 - 0.1), (0, h / 2)], -0.022, 0.022)
        m.cadre()
    m.boite("bois_vert", (w - 0.05, 0.56, 0.015), (0, 0.11, 0.008))
    for y in (y0 + 0.26, y0 + 0.58):
        m.boite("bois_vert", (w, 0.04, d), (0, y, d / 2))
    rng = random.Random(11)
    mats = ("livre_a", "livre_b", "tableau_brun", "habit_a", "paille")
    for y, x1 in ((y0 + 0.28, 0.4), (y0 + 0.6, 0.12)):
        x = -0.4
        while x < x1:
            e, hl = rng.uniform(0.035, 0.065), rng.uniform(0.17, 0.25)
            penche = 14 if x + e >= x1 else 0
            m.boite(rng.choice(mats), (e, hl, rng.uniform(0.15, 0.19)), (x + e / 2 + penche * 0.0015, y + hl / 2, 0.11), (0, 0, penche))
            x += e + 0.004
    m.cylindre("fer", 0.045, 0.035, 0.06, (0.29, y0 + 0.63, 0.13), 8)
    m.tige("fer", (0.29, y0 + 0.64, 0.13), (0.34, y0 + 0.8, 0.12), 0.004, 3)
    m.plaque("drap", [(0.3, y0 + 0.7), (0.335, y0 + 0.74), (0.39, y0 + 0.9), (0.33, y0 + 0.86)], 0.116, 0.124)


def escabeau(m):
    h = 0.62
    for s in (-1, 1):
        m.tige("bois", (s * 0.22, 0, 0.27), (s * 0.16, h, 0.05), 0.026, 6)
        m.tige("bois", (s * 0.22, 0, -0.24), (s * 0.16, h, -0.09), 0.026, 6)
        m.tige("bois", (s * 0.195, 0.27, -0.18), (s * 0.195, 0.27, 0.17), 0.016, 4)
    m.boite("bois", (0.4, 0.045, 0.24), (0, h + 0.015, -0.02))
    m.boite("bois", (0.4, 0.035, 0.14), (0, 0.22, 0.2))
    m.boite("bois", (0.36, 0.035, 0.12), (0, 0.43, 0.13))


def rideaux_tom(m):
    """Rideaux ocre de la chambre de Tom : bandes lie-de-vin verticales et horizontales qui suivent le tissu."""
    htop, hbot, ht = 0.9, -0.9, -0.25
    m.tige("bois_fonce", (-0.72, htop + 0.03, 0.09), (0.72, htop + 0.03, 0.09), 0.022, 8)
    for s in (-1, 1):
        m.cylindre("bois_fonce", 0.035, 0.035, 0.05, (s * 0.74, htop + 0.03, 0.09), 8, (0, 0, 90))

    def pan(rangs, col_bandes, rang_bandes):
        nc, nr = len(rangs[0]) - 1, len(rangs) - 1
        for i in range(nc):
            j = 0
            while j < nr:
                k = j
                while k < nr and (k in rang_bandes) == (j in rang_bandes):
                    k += 1
                mat = "bande" if i in col_bandes or j in rang_bandes else "rideau"
                m.nappe(mat, [rangs[r][i:i + 2] for r in range(j, k + 1)])
                j = k

    n = 40
    colonnes = {i for i in range(n) if i % 7 in (2, 3)}
    for s in (-1, 1):
        ext = 0.66
        cles = [(htop, 0.62, 0.03), (0.45, 0.5, 0.035), (ht + 0.06, 0.24, 0.025), (ht, 0.2, 0.012), (ht - 0.07, 0.23, 0.025),
                (hbot, 0.34, 0.04)]
        rangs = []
        for (ya, la, pa), (yb, lb, pb) in zip(cles, cles[1:]):
            k = max(1, round((ya - yb) / 0.06))
            for t in range(k):
                q = t / k
                rangs.append((ya + (yb - ya) * q, la + (lb - la) * q, pa + (pb - pa) * q))
        rangs.append(cles[-1])
        lignes = [[(s * (ext - large * i / n), y, 0.075 + pli * (0.4 + 0.75 * math.sin(i * math.pi / 4.0))) for i in range(n + 1)]
                  for y, large, pli in rangs]
        hz = {j for j in range(len(rangs) - 1) if any(abs((rangs[j][0] + rangs[j + 1][0]) / 2 - c) < 0.032 for c in (0.56, -0.56, -0.72))}
        pan(lignes, colonnes, hz)
        m.boite("bande", (0.24, 0.045, 0.085), (s * (ext - 0.1), ht, 0.075))
    lignes = [[(-0.7 + 1.4 * i / 56, htop + 0.01 - (0.2 * t / 3) - (0.02 * (t / 3) * abs(math.sin(i * math.pi / 4))),
                0.135 + (0.008 + 0.022 * t / 3) * math.sin(i * math.pi / 4.0)) for i in range(57)] for t in range(4)]
    pan(lignes, {i for i in range(56) if i % 7 in (2, 3)}, {1})


def voilages(m):
    """Voilages clairs à festons (salon, chambre de Polly) : bandeau froncé en haut, bords festonnés."""
    htop, hbot, ht = 0.9, -0.9, -0.25
    m.tige("bois_fonce", (-0.72, htop + 0.03, 0.09), (0.72, htop + 0.03, 0.09), 0.022, 8)
    for s in (-1, 1):
        m.cylindre("bois_fonce", 0.035, 0.035, 0.05, (s * 0.74, htop + 0.03, 0.09), 8, (0, 0, 90))
    n = 32
    for s in (-1, 1):
        ext = 0.66
        lignes = []
        for y, large, pli in ((htop, 0.64, 0.025), (0.45, 0.52, 0.03), (ht + 0.06, 0.24, 0.02), (ht, 0.2, 0.012),
                              (ht - 0.07, 0.24, 0.02), (hbot, 0.38, 0.035)):
            lignes.append([(s * (ext - large * i / n), y - (0.05 * abs(math.sin(i * math.pi / 4)) if y == hbot else 0),
                            0.075 + pli * (0.4 + 0.75 * math.sin(i * math.pi / 3.0))) for i in range(n + 1)])
        m.nappe("rideau", lignes)
        m.boite("laiton", (0.22, 0.035, 0.085), (s * (ext - 0.1), ht, 0.075))
        feston = [(s * (ext - large), y) for y, large in ((htop, 0.64), (0.45, 0.52), (ht + 0.06, 0.24))]
        for (x0, y0), (x1, y1) in zip(feston, feston[1:]):   # festons ronds le long du bord intérieur
            nb = max(2, int(math.hypot(x1 - x0, y1 - y0) / 0.042))
            for i in range(nb):
                k = (i + 0.5) / nb
                m.cylindre("rideau", 0.024, 0.024, 0.008, (x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, 0.1), 14, (90, 0, 0))
    n = 48
    lignes = [[(-0.72 + 1.44 * i / n, htop + 0.02, 0.135 + 0.018 * math.sin(i * math.pi / 3)) for i in range(n + 1)],
              [(-0.72 + 1.44 * i / n, htop - 0.2 - 0.06 * abs(math.sin(i * math.pi / 6)), 0.15 + 0.028 * math.sin(i * math.pi / 3))
               for i in range(n + 1)]]
    m.nappe("bandeau", lignes)
    for x, y, z in lignes[1][1::2]:   # festons ronds sous le bandeau
        m.cylindre("bandeau", 0.024, 0.024, 0.008, (x, y, z), 14, (90, 0, 0))


def armoire_remedes(m):
    """L'armoire à remèdes de Polly (épisode 9) : étagères ouvertes, flacons, boîtes et trousse verte."""
    w, h, d = 0.86, 2.02, 0.4
    for s in (-1, 1):
        m.boite("bois_fonce", (0.05, h, d), (s * (w / 2 - 0.025), h / 2, 0))
    m.boite("bois_fonce", (w - 0.08, h - 0.06, 0.025), (0, h / 2, -d / 2 + 0.012))
    m.boite("bois", (w + 0.1, 0.08, d + 0.06), (0, h, 0))
    m.boite("bois_fonce", (w, 0.09, d), (0, 0.045, 0))
    for y in (0.72, 1.06, 1.38, 1.69):
        m.boite("bois", (w - 0.07, 0.035, d - 0.03), (0, y, 0))
    for s in (-1, 1):   # portes du bas
        m.boite("bois", (w / 2 - 0.06, 0.58, 0.03), (s * (w / 4 - 0.012), 0.4, d / 2 - 0.015))
        m.boite("laiton", (0.03, 0.05, 0.03), (s * 0.06, 0.42, d / 2 + 0.01))
        a = math.radians(165)   # portes du haut ouvertes
        x0, lp = s * (w / 2), w / 2 - 0.05
        m.boite("bois", (lp, 1.24, 0.03), (x0 - s * math.cos(a) * lp / 2, 1.36, d / 2 + math.sin(a) * lp / 2), (0, s * 165, 0))
    rng = random.Random(9)
    for j, y in enumerate((0.74, 1.08)):   # flacons
        x = -0.32
        while x < (0.3 if j == 0 else 0.02):
            r, hb = rng.uniform(0.028, 0.046), rng.uniform(0.1, 0.19)
            mat = ["verre", "faience_bleue", "porcelaine", "habit_b", "tableau_brun"][rng.randrange(5)]
            m.tour(mat, [(0.001, 0), (r, 0), (r, hb), (r * 0.42, hb + 0.035), (r * 0.42, hb + 0.065), (0.001, hb + 0.07)],
                   (x + r, y, rng.uniform(-0.03, 0.08)), 14)
            m.cylindre("paille", r * 0.5, r * 0.5, 0.022, (x + r, y + hb + 0.075, 0.02), 10)
            x += 2 * r + 0.022
    # La trousse verte et sa croix.
    m.boite("habit_b", (0.26, 0.17, 0.2), (0.2, 1.163, 0.03))
    m.boite("habit_b", (0.27, 0.04, 0.21), (0.2, 1.262, 0.03))
    m.boite("porcelaine", (0.09, 0.028, 0.006), (0.2, 1.165, 0.134))
    m.boite("porcelaine", (0.028, 0.09, 0.006), (0.2, 1.165, 0.134))
    for x, y, lx, ly, mat in ((-0.2, 1.4, 0.24, 0.13, "paille"), (0.1, 1.4, 0.2, 0.19, "livre_a"), (0.28, 1.4, 0.1, 0.1, "drap"),
                              (-0.18, 1.71, 0.3, 0.16, "livre_b"), (0.18, 1.71, 0.22, 0.12, "paille")):
        m.boite(mat, (lx, ly, 0.22), (x, y + ly / 2 + 0.017, 0.02))
        m.boite("laiton", (lx * 0.3, 0.035, 0.006), (x, y + ly / 2 + 0.017, 0.133))


def rideaux(m):
    # Fenêtre du jeu : 0,95 de large, 1,65 de haut ; origine au dos, à mi-hauteur.
    htop, hbot, ht = 0.9, -0.9, -0.25
    m.tige("bois_fonce", (-0.72, htop + 0.03, 0.09), (0.72, htop + 0.03, 0.09), 0.022, 8)
    for s in (-1, 1):
        m.cylindre("bois_fonce", 0.035, 0.035, 0.05, (s * 0.74, htop + 0.03, 0.09), 8, (0, 0, 90))
    n = 24
    for s in (-1, 1):
        ext = 0.66
        lignes = []
        for y, large, pli in ((htop, 0.62, 0.03), (0.45, 0.5, 0.035), (ht + 0.06, 0.24, 0.025), (ht, 0.2, 0.012),
                              (ht - 0.07, 0.23, 0.025), (hbot, 0.34, 0.04)):
            lignes.append([(s * (ext - large * i / n), y + (0.018 * math.sin(i * 1.6) if y == hbot else 0),
                            0.075 + pli * (0.4 + 0.75 * math.sin(i * math.pi / 3.0))) for i in range(n + 1)])
        m.nappe("rideau", lignes)
        m.boite("laiton", (0.24, 0.045, 0.085), (s * (ext - 0.1), ht, 0.075))
    lignes = [[(-0.7 + 1.4 * i / 20, htop + 0.01, 0.13 + (0.025 if i % 2 else 0)) for i in range(21)],
              [(-0.7 + 1.4 * i / 20, htop - 0.19 - (0.045 if i % 2 else 0), 0.13 + (0.035 if i % 2 else 0)) for i in range(21)]]
    m.nappe("rideau", lignes)


def tapis(m):
    w, d = 2.4, 1.6
    m.boite("tapis_bord", (w, 0.012, d), (0, 0.006, 0))
    m.boite("tapis", (w - 0.2, 0.004, d - 0.2), (0, 0.013, 0))
    m.boite("tapis_bord", (w - 0.46, 0.003, d - 0.46), (0, 0.0155, 0))
    m.boite("tapis", (w - 0.54, 0.003, d - 0.54), (0, 0.017, 0))


MEUBLES = [lit, lit_polly, table_cuisine, chaise, chaise_chapeau, poele, evier, etagere_vaisselle, barre_ustensiles, tonneau_eau,
           buffet, table_salon, fauteuil, commode, armoire, table_toilette, lampe_suspendue, bougeoir, tableau_vapeur, cadre_portrait,
           etagere_livres, escabeau, rideaux, voilages, armoire_remedes, rideaux_tom, drap_jete, tapis]

os.makedirs(dossier, exist_ok=True)
total = 0
for f in MEUBLES:
    nom = f.__name__
    if voulus and nom not in voulus:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = Maillage()
    f(m)
    objs = m.objets()
    for o in objs:
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
        o.data.set_sharp_from_angle(angle=math.radians(44))
        if o.name not in ("nappe", "rideau", "bandeau", "bande", "linge", "oreiller", "creux", "pli", "creux_v", "pli_v"):
            b = o.modifiers.new("arrondi", 'BEVEL')
            b.width = 0.009
            b.segments = 3
            b.limit_method = 'ANGLE'
            b.angle_limit = math.radians(50)
            b.use_clamp_overlap = True
            b.harden_normals = True
    tri = sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons)
    total += tri
    pts = [v.co for o in objs for v in o.data.vertices]
    mini = [min(p[i] for p in pts) for i in range(3)]
    maxi = [max(p[i] for p in pts) for i in range(3)]
    print("MEUBLE %s l=%.2f h=%.2f p=%.2f tri=%d mats=%s" % (nom, maxi[0] - mini[0], maxi[2] - mini[2], maxi[1] - mini[1], tri, ",".join(m.mats)))
    bpy.ops.export_scene.gltf(filepath=os.path.join(dossier, nom + ".glb"), export_format='GLB', export_materials='NONE', export_extras=False, export_apply=True)
    if apercu:
        sc = bpy.context.scene
        for o in objs:
            mat = bpy.data.materials.new(o.name)
            mat.diffuse_color = (*[c ** 2.2 for c in COULEURS[o.name]], 1)   # linéaire : la couleur voulue à l'écran
            o.data.materials.append(mat)
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        sc.collection.objects.link(cam)
        cam.data.type = 'ORTHO'
        centre = Vector([(a + b) / 2 for a, b in zip(mini, maxi)])
        direction = Vector((0.45, -1.0, 0.42 if nom not in ("lampe_suspendue",) else 0.1)).normalized()
        if nom in ("tableau_vapeur", "cadre_portrait", "rideaux", "rideaux_tom", "voilages", "barre_ustensiles"):
            direction = Vector((0.2, -1.0, 0.1)).normalized()
        if nom == "tapis":
            direction = Vector((0.1, -0.5, 1.0)).normalized()
        cam.location = centre + direction * 10
        cam.rotation_euler = direction.to_track_quat('Z', 'Y').to_euler()
        cam.data.ortho_scale = max((Vector(maxi) - Vector(mini)).length * 1.02, 0.2)
        sc.camera = cam
        sc.render.engine = 'BLENDER_WORKBENCH'
        sc.display.shading.light = 'STUDIO'
        sc.display.shading.color_type = 'MATERIAL'
        sc.display.shading.show_object_outline = True
        sc.display.shading.show_cavity = True
        sc.display.render_aa = '8'
        sc.view_settings.view_transform = 'Standard'
        sc.render.film_transparent = True
        sc.render.resolution_x, sc.render.resolution_y = 480, 480
        sc.render.filepath = os.path.join(os.path.abspath(apercu), nom + ".png")
        bpy.ops.render.render(write_still=True)
print("TOTAL triangles", total)
