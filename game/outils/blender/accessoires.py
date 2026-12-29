# Fabrique les petits objets qui font vivre la rue, à recaler sur l'animé (docs/10-audit-anime.md) :
# tonneau bombé cerclé, caisse à traverses, sac de grain, cageots de légumes, lanterne, banc, abreuvoir, charrette.
# Un objet par matériau, nommé comme lui (voir Village.MATS_ACCESSOIRES) ; mêmes conventions que devanture.py, dont on
# réutilise le « Maillage ». Origine au sol, au centre.
#   blender -b --factory-startup -P game/outils/blender/accessoires.py -- game/modeles/accessoires
import bpy, sys, math, os, random
from mathutils import Vector, Matrix

dossier = sys.argv[sys.argv.index("--") + 1]
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "devanture.py"), encoding="utf-8").read()
debut, fin = src.index("FACES = ["), src.index("# Pièces d'architecture")
exec(src[debut:fin])


def tour(m, mat, profil, n, pos=(0, 0, 0), ecrase=(1, 1), bruit=None, bouche=True):
    """Solide de révolution (rayon, hauteur) d'axe y ; `bruit(angle, k)` déforme le rayon."""
    pts, faces = [], []
    for k, (r, y) in enumerate(profil):
        for i in range(n):
            a = math.tau * i / n
            rr = r * (bruit(a, k) if bruit else 1.0)
            pts.append((pos[0] + rr * math.cos(a) * ecrase[0], pos[1] + y, pos[2] + rr * math.sin(a) * ecrase[1]))
    for k in range(len(profil) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((k * n + i, (k + 1) * n + i, (k + 1) * n + j, k * n + j))
    if bouche:
        faces.append(tuple(range(n)))
        faces.append(tuple(reversed([(len(profil) - 1) * n + i for i in range(n)])))
    m._ajouter(mat, pts, faces, convexe=False)


def tonneau(m, x=0.0, z=0.0, h=0.92, r=0.30, ouvert=False):
    ventre = lambda t: r * (1.0 + 0.2 * math.sin(math.pi * t))
    # Douves : quatorze pans à arêtes marquées, avec un bourrelet en haut (le jable).
    tour(m, "douve", [(ventre(t), h * t) for t in (0, 0.12, 0.3, 0.5, 0.7, 0.88, 1.0)] + [(r * 0.86, h), (r * 0.86, h - 0.05)], 14, (x, 0, z))
    m.cylindre("fond", r * 0.87, r * 0.87, 0.02, (x, h - 0.05, z), n=14)
    for t in (0.07, 0.25, 0.75, 0.93):
        e = 0.022
        tour(m, "cercle", [(ventre(t - e) + 0.004, h * (t - e)), (ventre(t - e) + 0.016, h * (t - e)), (ventre(t + e) + 0.016, h * (t + e)), (ventre(t + e) + 0.004, h * (t + e))],
             14, (x, 0, z), bouche=False)


def caisse(m, x=0.0, z=0.0, y=0.0, l=0.62, h=0.5, p=0.5, rot=0.0, ouverte=False):
    m.cadre((x, y, z), rot)
    n = 4
    for i in range(n):
        yy = h * (i + 0.5) / n
        for s in (-1, 1):
            m.boite("planche", (l - 0.02, h / n - 0.012, 0.025), (0, yy, s * (p / 2 - 0.02)))
            m.boite("planche", (0.025, h / n - 0.012, p - 0.04), (s * (l / 2 - 0.02), yy, 0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("traverse", (0.07, h + 0.01, 0.05), (sx * (l / 2 - 0.035), h / 2, sz * (p / 2)))
            m.boite("traverse", (0.05, h + 0.01, 0.07), (sx * (l / 2), h / 2, sz * (p / 2 - 0.035)))
    if not ouverte:
        for s in (-1, 1):   # écharpe en biais, comme sur l'image
            ang = math.degrees(math.atan2(h - 0.1, l - 0.14))
            m.boite("traverse", (math.hypot(h - 0.1, l - 0.14), 0.06, 0.03), (0, h / 2, s * (p / 2 + 0.005)), (0, 0, ang))
            m.boite("traverse", (l, 0.06, 0.035), (0, h - 0.03, s * (p / 2 + 0.006)))
            m.boite("traverse", (l, 0.06, 0.035), (0, 0.03, s * (p / 2 + 0.006)))
        for i in range(4):
            m.boite("planche", (l + 0.02, 0.03, p / 4 - 0.01), (0, h + 0.015, -p / 2 + p * (i + 0.5) / 4))
    m.cadre((0, 0, 0))


def sac(m, x, z, h=0.62, r=0.25, graine=1):
    rng = random.Random(graine)
    ph = rng.random() * 6
    plis = lambda a, k: 1.0 + 0.035 * math.sin(a * 5 + ph + k * 0.6) + 0.02 * math.sin(a * 9 - ph)
    tour(m, "toile", [(r * 0.82, 0.0), (r * 1.06, h * 0.12), (r * 1.1, h * 0.34), (r * 0.98, h * 0.58), (r * 0.66, h * 0.76), (r * 0.30, h * 0.84)],
         14, (x, 0, z), (1.0, 0.86), plis)
    tour(m, "ficelle", [(r * 0.29, h * 0.82), (r * 0.36, h * 0.84), (r * 0.29, h * 0.87)], 10, (x, 0, z), (1, 0.86), bouche=False)
    gerbe = lambda a, k: 1.0 + (0.22 * math.sin(a * 4 + ph) if k else 0.0)
    tour(m, "toile", [(r * 0.28, h * 0.86), (r * 0.52, h * 1.0), (r * 0.40, h * 0.99)], 14, (x, 0, z), (1.0, 0.8), gerbe)


def boule(m, mat, p, r, n=8):
    tour(m, mat, [(r * math.sin(math.pi * k / 5), r * (1 - math.cos(math.pi * k / 5))) for k in (0.35, 1, 2, 3, 4, 4.65)], n, p)


def cageot(m, x, z, legume, graine, y=0.0, rot=0.0, incline=0.0):
    """Cageot ouvert rempli de légumes, légèrement penché vers le client."""
    rng = random.Random(graine)
    l, p, h = 0.72, 0.5, 0.26
    m.cadre((x, y, z), rot)
    for i in range(2):
        for s in (-1, 1):
            m.boite("planche", (l, h / 2 - 0.02, 0.02), (0, h * (i + 0.5) / 2, s * p / 2))
            m.boite("planche", (0.02, h / 2 - 0.02, p), (s * l / 2, h * (i + 0.5) / 2, 0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite("traverse", (0.05, h + 0.03, 0.05), (sx * (l / 2 - 0.02), h / 2, sz * (p / 2 - 0.02)))
    m.boite("fond", (l - 0.03, 0.02, p - 0.03), (0, h * 0.55, 0))
    r = {"tomate": 0.058, "chou": 0.105, "courge": 0.09, "pomme": 0.055}[legume]
    nx, nz = int((l - 0.06) / (2 * r)), int((p - 0.06) / (2 * r))
    for i in range(nx):
        for k in range(nz):
            bosse = 0.05 * (1 - ((i - (nx - 1) / 2) / nx * 2) ** 2)
            c = ((i - (nx - 1) / 2) * 2 * r + rng.uniform(-0.01, 0.01), h * 0.62 + bosse + rng.uniform(0, 0.03), (k - (nz - 1) / 2) * 2 * r + rng.uniform(-0.01, 0.01))
            mat = legume if legume != "tomate" or rng.random() < 0.8 else "courge"
            boule(m, mat, c, r * rng.uniform(0.88, 1.08))
    m.cadre((0, 0, 0))


def lanterne_poteau():
    """Lanterne à huile sur un poteau à potence."""
    m = Maillage()
    m.boite("poteau", (0.13, 3.1, 0.13), (0, 1.55, 0))
    m.boite("poteau", (0.19, 0.25, 0.19), (0, 0.12, 0))
    m.boite("poteau", (0.09, 0.09, 0.85), (0, 2.9, 0.28))
    m.boite("poteau", (0.06, 0.6, 0.06), (0, 2.66, 0.24), (45, 0, 0))
    lampe(m, (0, 2.36, 0.58))
    return m


def cloture_fendue():
    """Travée de 3 m de clôture en bois fendu : pieux de travers, trois lisses inégales."""
    m = Maillage()
    rng = random.Random(44)
    for x in (-1.5, 0.0):
        m.boite("poteau", (0.13, 1.25, 0.12), (x + rng.uniform(-0.03, 0.03), 0.55, 0), (rng.uniform(-4, 4), rng.uniform(-20, 20), rng.uniform(-3, 3)))
    for y in (0.32, 0.66, 1.0):
        for k in (-1, 1):
            m.cylindre("traverse", 0.055, 0.042, 1.72, (k * 0.75, y + rng.uniform(-0.03, 0.03), 0.08 + rng.uniform(-0.02, 0.02)), n=6, rot=(0, 0, 90 + rng.uniform(-2.5, 2.5)))
    return m


def buches():
    """Tas de bûches entre deux piquets, bouts clairs."""
    m = Maillage()
    rng = random.Random(9)
    for rang in range(5):
        x = -0.95 + 0.1 * (rang % 2)
        while x < 0.95:
            r = rng.uniform(0.075, 0.115)
            z = rng.uniform(-0.04, 0.04)
            m.cylindre("poteau", r, r, 0.62, (x + r, 0.1 + rang * 0.17, z), n=7, rot=(90, 0, 0))
            m.cylindre("planche", r * 0.86, r * 0.86, 0.635, (x + r, 0.1 + rang * 0.17, z), n=7, rot=(90, 0, 0))
            x += 2 * r + 0.004
    for s in (-1, 1):
        m.boite("poteau", (0.07, 1.15, 0.07), (s * 1.1, 0.55, 0), (0, 0, -s * 4))
    return m


def balancoire():
    """Planche au bout de deux cordes, accrochées 3,9 m plus haut."""
    m = Maillage()
    m.boite("planche", (0.78, 0.07, 0.3), (0, 0.5, 0))
    for s in (-1, 1):
        m.cylindre("ficelle", 0.026, 0.026, 3.45, (s * 0.24, 2.2, 0), n=5)
        m.cylindre("ficelle", 0.035, 0.035, 0.06, (s * 0.24, 0.45, 0), n=6)
        m.cylindre("ficelle", 0.13, 0.13, 0.09, (s * 0.24, 3.95, 0), n=8, rot=(0, 0, 90))
    return m


def _stele(profil, ep, graine, mousse=True):
    """Pierre tombale : silhouette (x, y), chanfrein, socle, lignes gravées, coussins de mousse."""
    m = Maillage()
    rng = random.Random(graine)
    n = len(profil)
    pts = [(x * 0.93, y - 0.012 if y > 0.1 else y, s * ep / 2) for s in (-1, 1) for x, y in profil] + [(x, y, s * (ep / 2 - 0.022)) for s in (-1, 1) for x, y in profil]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    for a, b in ((0, 2 * n), (2 * n, 3 * n), (3 * n, n)):
        faces += [(a + i, a + (i + 1) % n, b + (i + 1) % n, b + i) for i in range(n)]
    m._ajouter("stele", pts, faces)
    l = max(x for x, y in profil)
    h = max(y for x, y in profil)
    m.boite("stele", (l * 2 + 0.16, 0.11, ep + 0.16), (0, 0.05, 0))
    for k, r in enumerate((0.62, 0.42, 0.55)):
        m.boite("grave", (l * 2 * r * 0.8, 0.014, 0.006), (0, h * 0.66 - k * 0.075, ep / 2 + 0.002))
    if mousse:
        for k in range(7):
            x = rng.uniform(-l, l)
            tour(m, "mousse", [(0.09, 0), (0.075, 0.03), (0.02, 0.05)], 7, (x, 0.09, rng.choice((-1, 1)) * ep * 0.55), (1.5, 0.7))
        for k in range(3):
            x, y = rng.choice(profil[1:-1])
            m.boite("mousse", (0.13, 0.05, ep + 0.02), (x * 0.92, y - 0.02, 0), (0, 0, rng.uniform(-25, 25)))
    return m


def _arc(l, h, r, n=8):
    return [(l, 0.02), (l, h)] + [(l * math.cos(math.pi * i / n), h + r * math.sin(math.pi * i / n)) for i in range(1, n)] + [(-l, h), (-l, 0.02)]


def stele_ronde():
    return _stele(_arc(0.25, 0.62, 0.25), 0.13, 1)


def stele_epaules():
    a = [(0.29, 0.02), (0.29, 0.56), (0.21, 0.58)] + [(0.19 * math.cos(math.pi * i / 8), 0.60 + 0.19 * math.sin(math.pi * i / 8)) for i in range(9)]
    return _stele(a + [(-0.21, 0.58), (-0.29, 0.56), (-0.29, 0.02)], 0.12, 2)


def stele_basse():
    return _stele(_arc(0.27, 0.40, 0.10), 0.15, 3)


def stele_pointe():
    return _stele([(0.23, 0.02), (0.23, 0.66), (0.13, 0.80), (0, 0.93), (-0.13, 0.80), (-0.23, 0.66), (-0.23, 0.02)], 0.12, 4, False)


def croix_tombe():
    m = Maillage()
    m.boite("stele", (0.56, 0.16, 0.4), (0, 0.08, 0))
    m.boite("stele", (0.42, 0.14, 0.29), (0, 0.22, 0))
    m.boite("stele", (0.15, 1.05, 0.13), (0, 0.78, 0))
    m.boite("stele", (0.60, 0.15, 0.13), (0, 0.98, 0))
    m.boite("mousse", (0.3, 0.05, 0.14), (-0.1, 0.29, 0.06))
    return m


def barque():
    """Barque de bois à clins, proue vers +z, posée sur l'eau (y = 0) : bordés, plat-bord, bancs, rames."""
    m = Maillage()
    n = 10
    def section(t):
        w = 0.66 * (1 - max(t, 0) ** 2.3) + 0.03 if t > 0 else 0.66 - 0.2 * t * t
        haut, bas = 0.40 + 0.20 * max(t, 0) ** 2 + 0.05 * t * t, -0.12 + 0.24 * max(t, 0) ** 3
        return [(w * k, bas + (haut - bas) * v) for k, v in ((0.50, 0.0), (0.80, 0.30), (0.95, 0.66), (1.0, 1.0))]
    cube = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    for i in range(n):
        t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
        a, b = section(t0), section(t1)
        for s in (-1, 1):
            for k in range(3):
                pts = []
                for e in (0.0, 0.035):
                    for sec, t in ((a, t0), (b, t1)):
                        for (w, y), sup in ((sec[k], 0.015), (sec[k + 1], 0.0)):
                            pts.append((s * max(w + sup - e, 0.0), y, t * 1.7))
                m._ajouter("planche" if k != 1 else "traverse", pts, cube)
            (w0, y0), (w1, y1) = a[3], b[3]
            pts = [(s * (w + dx), y + dy, z) for w, y, z in ((w0, y0, t0 * 1.7), (w1, y1, t1 * 1.7)) for dx in (-0.05, 0.03) for dy in (-0.01, 0.05)]
            m._ajouter("poteau", pts, cube)
        # Fond, juste au-dessus de l'eau.
        pts = [(s * w * 0.86, 0.10 + dy, z) for w, z in ((a[1][0], t0 * 1.7), (b[1][0], t1 * 1.7)) for s in (-1, 1) for dy in (-0.03, 0.0)]
        m._ajouter("fond", pts, cube)
    m.boite("traverse", (0.92, 0.52, 0.05), (0, 0.18, -1.69))
    m.boite("poteau", (0.07, 0.62, 0.09), (0, 0.38, 1.70), (14, 0, 0))
    for z, l in ((-1.15, 1.05), (-0.2, 1.22), (0.75, 1.02)):
        m.boite("planche", (l, 0.045, 0.24), (0, 0.30, z))
    for s in (-1, 1):
        m.cylindre("traverse", 0.026, 0.022, 2.1, (s * 0.24, 0.38, -0.1), n=6, rot=(90, s * 5, 0))
        m.boite("traverse", (0.15, 0.025, 0.5), (s * 0.33, 0.39, 1.0), (0, s * 5, 0))
    return m


# ---- Jardins, manoir et île ----

def double(m, mat, pts, faces):
    """Tissu, pétale : visible des deux côtés. Le verso a ses propres sommets, sinon l'export le jette."""
    vues, recto, verso = set(), [], []
    for fa in faces:
        cle = frozenset(fa)
        (verso if cle in vues else recto).append(fa)
        vues.add(cle)
    m._ajouter(mat, pts, recto, convexe=False)
    m._ajouter(mat, pts, [tuple(reversed(fa)) for fa in recto], convexe=False)


def seau(m, x, y, z, h=0.3, r=0.17):
    tour(m, "douve", [(r * 0.78, y), (r, y + h), (r * 0.86, y + h), (r * 0.7, y + 0.06)], 12, (x, 0, z))
    for k in (0.2, 0.75):
        rr = r * (0.78 + 0.22 * k) + 0.008
        tour(m, "cercle", [(rr, y + h * k - 0.018), (rr + 0.005, y + h * k + 0.018)], 12, (x, 0, z), bouche=False)
    m.cylindre("eau", r * 0.8, r * 0.8, 0.02, (x, y + h * 0.72, z), n=12)


def pompe():
    """Pompe à bras en fonte sur sa dalle, seau sous le bec."""
    m = Maillage()
    m.cylindre("pierre", 0.72, 0.66, 0.1, (0, 0.05, 0.12), n=9)
    m.boite("fonte", (0.34, 0.06, 0.34), (0, 0.13, 0))
    tour(m, "fonte", [(0.13, 0.12), (0.10, 0.2), (0.085, 0.3), (0.085, 0.72), (0.115, 0.76), (0.115, 1.08), (0.135, 1.1), (0.135, 1.15), (0.06, 1.22), (0.03, 1.36)], 12)
    m.cylindre("fonte", 0.045, 0.045, 0.32, (0, 0.92, 0.2), n=8, rot=(90, 0, 0))
    m.cylindre("fonte", 0.045, 0.05, 0.16, (0, 0.85, 0.35), n=8)
    m.boite("fonte", (0.05, 0.05, 0.3), (0, 1.33, -0.12), (12, 0, 0))
    pts = [(-0.22, 1.34), (-0.36, 1.22), (-0.42, 1.0), (-0.42, 0.72), (-0.47, 0.62)]
    for (za, ya), (zb, yb) in zip(pts, pts[1:]):
        m.boite("fonte", (0.04, 0.05, math.hypot(zb - za, yb - ya) + 0.03), (0, (ya + yb) / 2, (za + zb) / 2), (math.degrees(math.atan2(yb - ya, za - zb)), 0, 0))
    seau(m, 0.02, 0.1, 0.4)
    m.boite("fer", (0.012, 0.012, 0.34), (0.02, 0.44, 0.4), (0, 90, 0))
    return m


def _drap(m, mat, x, l, h, y, sinus, col=None):
    """Tissu pendu à la corde, bas ondulé."""
    n = 6
    pts, faces = [], []
    for i in range(n + 1):
        for k, yy in enumerate((0.0, -h * 0.5, -h)):
            pts.append((x - l / 2 + l * i / n, y + yy - (0.03 * (i % 2) if k == 2 else 0), 0.05 * k * math.sin(i * 1.5 + sinus)))
    for i in range(n):
        for k in range(2):
            a = i * 3 + k
            faces += [(a, a + 1, a + 4, a + 3), (a + 3, a + 4, a + 1, a)]
    double(m, mat, pts, faces)


def linge():
    """Corde à linge entre deux poteaux (5,2 m) : draps, chemise, pantalon."""
    m = Maillage()
    for s in (-1, 1):
        m.cylindre("poteau", 0.05, 0.045, 2.1, (s * 2.6, 1.05, 0), n=7)
        m.boite("poteau", (0.06, 0.06, 0.6), (s * 2.6, 1.95, 0))
    pts = [(-2.6 + 5.2 * i / 8, 1.95 - 0.16 * (1 - ((i - 4) / 4) ** 2)) for i in range(9)]
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        m.boite("ficelle", (math.hypot(xb - xa, yb - ya), 0.028, 0.028), ((xa + xb) / 2, (ya + yb) / 2, 0), (0, 0, math.degrees(math.atan2(yb - ya, xb - xa))))
    _drap(m, "linge_a", -1.75, 0.95, 1.05, 1.88, 0.3)
    # Chemise : corps et manches.
    _drap(m, "linge_b", -0.6, 0.5, 0.72, 1.81, 1.2)
    for s in (-1, 1):
        m.boite("linge_b", (0.15, 0.46, 0.03), (-0.6 + s * 0.33, 1.6, 0.02), (0, 0, s * 20))
    # Pantalon.
    m.boite("linge_c", (0.42, 0.24, 0.05), (0.32, 1.68, 0.0))
    for s in (-1, 1):
        m.boite("linge_c", (0.185, 0.72, 0.045), (0.32 + s * 0.115, 1.22, 0.01), (2, 0, s * 2))
    _drap(m, "linge_a", 1.05, 0.5, 0.62, 1.82, 2.0)
    _drap(m, "linge_d", 1.85, 0.75, 0.9, 1.87, 0.9)
    return m


def billot():
    """Billot à fendre et sa hache."""
    m = Maillage()
    tour(m, "traverse", [(0.3, 0.0), (0.26, 0.12), (0.25, 0.44)], 11, bruit=lambda a, k: 1 + 0.06 * math.sin(3 * a))
    m.cylindre("planche", 0.245, 0.245, 0.03, (0, 0.45, 0), n=11)
    m.cylindre("poteau", 0.02, 0.024, 0.78, (0.22, 0.72, 0.02), n=6, rot=(0, 0, -52))
    m.boite("fer", (0.07, 0.2, 0.035), (-0.05, 0.53, 0.02), (0, 0, 32))
    for x, z, r in ((0.55, 0.25, 20), (0.42, -0.42, 75), (-0.5, 0.35, 120)):
        m.prisme("planche", 0.17, 0.13, 0.42, (x, 0.0, z), (0, r, 0))
    return m


def bascule():
    """Fauteuil à bascule."""
    m = Maillage()
    for s in (-1, 1):
        pts = [(-0.46, 0.13), (-0.24, 0.045), (0.0, 0.02), (0.24, 0.045), (0.46, 0.12)]
        for (za, ya), (zb, yb) in zip(pts, pts[1:]):
            m.boite("traverse", (0.045, 0.045, math.hypot(zb - za, yb - ya) + 0.02), (s * 0.24, (ya + yb) / 2, (za + zb) / 2), (-math.degrees(math.atan2(yb - ya, zb - za)), 0, 0))
        m.cylindre("traverse", 0.022, 0.022, 0.62, (s * 0.24, 0.35, 0.2), n=6)
        m.cylindre("traverse", 0.024, 0.02, 1.08, (s * 0.24, 0.57, -0.26), n=6, rot=(-9, 0, 0))
        m.boite("planche", (0.075, 0.03, 0.5), (s * 0.25, 0.67, -0.03))
    m.boite("planche", (0.5, 0.04, 0.46), (0, 0.42, -0.02), (-4, 0, 0))
    for y, z in ((1.08, -0.345), (0.92, -0.32)):
        m.boite("traverse", (0.5, 0.1, 0.03), (0, y, z), (-9, 0, 0))
    for k in range(5):
        m.cylindre("planche", 0.013, 0.013, 0.5, (-0.16 + k * 0.08, 0.67, -0.275), n=5, rot=(-9, 0, 0))
    return m


def pot_fleurs():
    m = Maillage()
    tour(m, "terre_cuite", [(0.10, 0.0), (0.145, 0.2), (0.165, 0.2), (0.165, 0.25), (0.14, 0.25), (0.13, 0.2)], 12)
    m.cylindre("bois_roue", 0.13, 0.13, 0.02, (0, 0.2, 0), n=12)
    return m


def poulailler():
    """Petit poulailler sur pieds, toit en pente, rampe à tasseaux vers +z."""
    m = Maillage()
    for x in (-0.72, 0.72):
        for z in (-0.45, 0.45):
            m.boite("poteau", (0.09, 0.6, 0.09), (x, 0.3, z))
    m.boite("planche", (1.64, 0.06, 1.1), (0, 0.62, 0))
    m.boite("salle", (1.4, 0.86, 0.86), (0, 1.06, -0.02))
    for k in range(6):
        y = 0.72 + k * 0.16
        for s in (-1, 1):
            m.boite("planche", (0.04, 0.15, 1.0), (s * 0.76, y, 0), (0, 0, s * 1.5))
        m.boite("planche", (1.54, 0.15, 0.04), (0, y, -0.5))
        for a, b in ((-0.76, -0.62), (-0.18, 0.76)) if k < 4 else ((-0.76, 0.76),):
            m.boite("planche", (b - a, 0.15, 0.04), ((a + b) / 2, y, 0.5), (0, 0, 0.6 * (-1) ** k))
    # Grillage de lattes et cadre.
    m.boite("salle", (0.56, 0.4, 0.012), (0.34, 1.12, 0.525))
    for k in range(6):
        m.boite("traverse", (0.028, 0.44, 0.02), (0.07 + k * 0.108, 1.12, 0.54))
    for y in (0.9, 1.34):
        m.boite("traverse", (0.66, 0.05, 0.03), (0.34, y, 0.545))
    for x in (-0.64, -0.16):
        m.boite("traverse", (0.06, 0.66, 0.05), (x, 0.98, 0.52))
    for k in range(5):
        m.boite("bois_roue", (1.95, 0.04, 0.3), (0, 1.83 - 0.075 * k, -0.56 + k * 0.28), (12, 0, 0))
    m.boite("planche", (0.34, 0.035, 1.05), (-0.4, 0.33, 0.95), (36, 0, 0))
    for k in range(5):
        m.boite("traverse", (0.34, 0.03, 0.03), (-0.4, 0.56 - k * 0.115, 0.65 + k * 0.16), (36, 0, 0))
    return m


def _poule(plume, sombre):
    m = Maillage()
    tour(m, plume, [(0.02, 0.09), (0.09, 0.12), (0.125, 0.19), (0.115, 0.26), (0.07, 0.31), (0.02, 0.33)], 9, ecrase=(0.85, 1.25))
    tour(m, plume, [(0.07, 0.24), (0.052, 0.34), (0.045, 0.40), (0.035, 0.44), (0.005, 0.46)], 8, pos=(0, 0, 0.12))
    for k in range(3):
        m.boite(sombre, (0.03, 0.17 - 0.02 * k, 0.05), (0, 0.33 - 0.02 * k, -0.15 - 0.035 * k), (-30 - 14 * k, 0, 0))
    for s in (-1, 1):
        m.boite(sombre, (0.02, 0.09, 0.17), (s * 0.108, 0.22, -0.02), (12, 0, s * 8))
        m.cylindre("bec", 0.009, 0.009, 0.12, (s * 0.045, 0.06, 0.0), n=5)
        m.boite("bec", (0.05, 0.012, 0.075), (s * 0.045, 0.006, 0.02))
        m.boite("oeil", (0.008, 0.014, 0.014), (s * 0.04, 0.405, 0.145))
    m.cylindre("bec", 0.018, 0.0, 0.06, (0, 0.395, 0.18), n=5, rot=(90, 0, 0))
    for k in range(3):
        m.boite("crete", (0.014, 0.05, 0.03), (0, 0.475 - 0.008 * k, 0.14 - k * 0.025))
    m.boite("crete", (0.014, 0.045, 0.025), (0, 0.355, 0.168))
    return m


def kiosque():
    """Kiosque de jardin blanc à huit pans (rayon 1,5 m), ouvert vers +z."""
    m = Maillage()
    n, r = 8, 1.5
    dec = math.pi / n
    P = [(r * math.sin(math.tau * i / n + dec), r * math.cos(math.tau * i / n + dec)) for i in range(n)]
    m.cylindre("boiserie", r + 0.2, r + 0.2, 0.18, (0, 0.09, 0), n=16)
    m.cylindre("planche", r + 0.14, r + 0.14, 0.03, (0, 0.19, 0), n=16)
    for i, (x, z) in enumerate(P):
        a = math.degrees(math.tau * i / n + dec)
        m.boite("boiserie", (0.12, 2.2, 0.12), (x, 1.28, z), (0, a, 0))
        x2, z2 = P[(i + 1) % n]
        mx, mz, l = (x + x2) / 2, (z + z2) / 2, math.hypot(x2 - x, z2 - z)
        ang = a + 180 / n
        m.boite("boiserie", (l, 0.16, 0.1), (mx, 2.32, mz), (0, ang, 0))
        for s in (-1, 1):   # consoles découpées
            m.boite("boiserie", (0.36, 0.05, 0.04), (mx + s * (x2 - x) * 0.33, 2.14, mz + s * (z2 - z) * 0.33), (0, ang, s * 40))
        if i == n - 1:
            continue
        m.boite("boiserie", (l, 0.07, 0.09), (mx, 0.95, mz), (0, ang, 0))
        m.boite("boiserie", (l, 0.05, 0.06), (mx, 0.33, mz), (0, ang, 0))
        for k in range(1, 7):
            m.boite("boiserie", (0.045, 0.58, 0.03), (x + (x2 - x) * k / 7, 0.64, z + (z2 - z) * k / 7), (0, ang, 0))
        if 1 < i < 5:
            m.boite("planche", (l * 0.8, 0.05, 0.34), (mx * 0.86, 0.6, mz * 0.86), (0, ang, 0))
    # Toit en bardeaux : cinq rangs qui se recouvrent, lanternon, épi.
    for k in range(5):
        r0, r1 = 1.85 - k * 0.31, 1.85 - (k + 1) * 0.31 - 0.03
        tour(m, "bardeau" if k % 2 else "bardeau2", [(r0, 2.36 + k * 0.2), (r0, 2.41 + k * 0.2), (max(r1, 0.2), 2.62 + k * 0.2)], 8, bouche=k == 0)
    m.cylindre("boiserie", 0.22, 0.22, 0.24, (0, 3.45, 0), n=8)
    m.cylindre("bardeau", 0.34, 0.02, 0.32, (0, 3.72, 0), n=8)
    m.cylindre("boiserie", 0.05, 0.0, 0.3, (0, 3.98, 0), n=6)
    return m


def arrosoir():
    m = Maillage()
    tour(m, "zinc", [(0.13, 0.0), (0.12, 0.02), (0.115, 0.24), (0.06, 0.29)], 12)
    m.cylindre("zinc", 0.022, 0.018, 0.34, (0.2, 0.19, 0), n=7, rot=(0, 0, -52))
    m.cylindre("zinc", 0.03, 0.055, 0.06, (0.35, 0.31, 0), n=8, rot=(0, 0, -52))
    pts = [(-0.10, 0.08), (-0.2, 0.14), (-0.2, 0.28), (-0.09, 0.38), (0.05, 0.33)]
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        m.boite("zinc", (math.hypot(xb - xa, yb - ya) + 0.015, 0.025, 0.03), ((xa + xb) / 2, (ya + yb) / 2, 0), (0, 0, math.degrees(math.atan2(yb - ya, xb - xa))))
    return m


def fontaine():
    """Fontaine de pierre à deux vasques, filets d'eau."""
    m = Maillage()
    tour(m, "pierre", [(1.3, 0.0), (1.3, 0.1), (1.2, 0.14), (1.2, 0.42), (1.32, 0.46), (1.32, 0.54), (1.12, 0.54), (1.08, 0.3)], 18)
    m.cylindre("eau", 1.1, 1.1, 0.03, (0, 0.44, 0), n=18)
    tour(m, "pierre", [(0.34, 0.3), (0.3, 0.5), (0.15, 0.62), (0.13, 0.95), (0.2, 1.05), (0.62, 1.2), (0.68, 1.27), (0.58, 1.27), (0.2, 1.18)], 14)
    m.cylindre("eau", 0.57, 0.57, 0.02, (0, 1.245, 0), n=14)
    tour(m, "pierre", [(0.1, 1.15), (0.07, 1.5), (0.16, 1.56), (0.3, 1.66), (0.32, 1.7), (0.1, 1.7), (0.05, 1.8), (0.0, 1.9)], 12)
    for k in range(7):
        a = math.tau * k / 7
        # Filets qui s'arrondissent en tombant d'une vasque dans l'autre.
        arc = [(0.31, 1.68), (0.38, 1.66), (0.43, 1.52), (0.45, 1.25)] if k % 2 else [(0.66, 1.25), (0.78, 1.2), (0.86, 0.95), (0.89, 0.45)]
        for (ra, ya), (rb, yb) in zip(arc, arc[1:]):
            l = math.hypot(rb - ra, yb - ya)
            m.boite("filet", (l + 0.01, 0.014, 0.03), ((ra + rb) / 2 * math.cos(a), (ya + yb) / 2, -(ra + rb) / 2 * math.sin(a)), (0, math.degrees(a), math.degrees(math.atan2(yb - ya, rb - ra))))
    return m


def lampe_pilier():
    """Lanterne de fer posée sur un pilier."""
    m = Maillage()
    m.cylindre("fer", 0.11, 0.05, 0.12, (0, 0.06, 0), n=8)
    m.cylindre("fer", 0.03, 0.03, 0.16, (0, 0.18, 0), n=6)
    m.cylindre("verre", 0.10, 0.17, 0.36, (0, 0.44, 0), n=6)
    for i in range(6):
        a = math.tau * i / 6
        m.boite("fer", (0.022, 0.38, 0.022), (0.14 * math.cos(a), 0.44, 0.14 * math.sin(a)), (0, 0, 0))
    m.cylindre("fer", 0.12, 0.12, 0.03, (0, 0.25, 0), n=6)
    m.cylindre("fer", 0.21, 0.05, 0.16, (0, 0.7, 0), n=6)
    m.cylindre("fer", 0.03, 0.0, 0.16, (0, 0.85, 0), n=5)
    m.cylindre("flamme", 0.03, 0.0, 0.13, (0, 0.38, 0), n=6)
    return m


def tournesol():
    """Tournesol de 1,7 m, tourné vers +z."""
    m = Maillage()
    m.cylindre("feuille", 0.024, 0.018, 1.56, (0, 0.78, 0), n=6)
    for k in range(5):
        a = k * 137.5
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        y = 0.35 + k * 0.23
        double(m, "feuille", [(0, y, 0), (0.16 * ca - 0.09 * sa, y + 0.08, 0.16 * sa + 0.09 * ca), (0.34 * ca, y - 0.04, 0.34 * sa), (0.16 * ca + 0.09 * sa, y + 0.08, 0.16 * sa - 0.09 * ca)],
                   [(0, 1, 2), (0, 2, 3), (2, 1, 0), (3, 2, 0)])
    c = Vector((0, 1.62, 0.07))
    m.cylindre("bois_roue", 0.10, 0.09, 0.05, tuple(c), n=12, rot=(80, 0, 0))
    for k in range(14):
        a = math.tau * k / 14
        d = Vector((math.cos(a), math.sin(a), 0))
        t = Vector((-math.sin(a), math.cos(a), 0))
        p = [c + d * 0.085, c + d * 0.15 + t * 0.035 + Vector((0, 0, 0.02)), c + d * 0.235 - Vector((0, 0, 0.01)), c + d * 0.15 - t * 0.035 + Vector((0, 0, 0.02))]
        double(m, "petale", [tuple(q) for q in p], [(0, 1, 2, 3), (3, 2, 1, 0)])
    return m


def tente():
    """Abri des pirates : charpente de branches liées et vieille voile rapiécée, ouvert vers +z."""
    m = Maillage()
    for s in (-1, 1):
        for q in (-1, 1):
            m.cylindre("poteau", 0.055, 0.04, 2.35, (s * 1.45, 1.05, q * 0.42), n=6, rot=(-q * 23, 0, 0))
        m.cylindre("ficelle", 0.09, 0.09, 0.14, (s * 1.45, 2.0, 0), n=8, rot=(0, 0, 90))
    m.cylindre("poteau", 0.05, 0.045, 3.5, (0, 2.02, 0), n=6, rot=(0, 0, 90))
    n = 8
    for (za, ya, zb, yb) in ((0.0, 2.07, -1.35, 0.12),):
        pts, faces = [], []
        for i in range(n + 1):
            for k in range(4):
                t = k / 3
                creux = 0.12 * math.sin(math.pi * i / n) * math.sin(math.pi * t)
                pts.append((-1.55 + 3.1 * i / n, ya + (yb - ya) * t - creux, za + (zb - za) * t + 0.04 * math.sin(i * 2.1) * t))
        for i in range(n):
            for k in range(3):
                a = i * 4 + k
                faces += [(a, a + 1, a + 5, a + 4), (a + 4, a + 5, a + 1, a)]
        double(m, "voile", pts, faces)
    pts = [(-1.55 + 3.1 * i / n, y - (0.10 * (i % 2) if k else 0), 0.05 + 0.18 * k) for i in range(n + 1) for k, y in enumerate((2.07, 1.62))]
    double(m, "voile", pts, [f for i in range(n) for f in ((i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2), (i * 2 + 2, i * 2 + 3, i * 2 + 1, i * 2))])
    for x, y, z, r in ((-0.7, 1.32, -0.44, 8), (0.62, 0.95, -0.72, -12)):
        m.boite("linge_d", (0.42, 0.36, 0.03), (x, y, z), (55.0, 0, r))
    # Pignon fermé d'un côté par un pan de voile.
    for s in (1,):
        double(m, "voile", [(s * 1.5, 2.0, 0), (s * 1.5, 0.12, -1.35), (s * 1.5, 0.12, -0.1)], [(0, 1, 2), (2, 1, 0)])
    m.boite("linge_d", (1.3, 0.09, 0.75), (-0.3, 0.06, -0.45), (0, 6, 0))
    m.boite("voile", (0.4, 0.13, 0.3), (-0.95, 0.12, -0.5), (0, 12, 0))
    return m


def drapeau():
    """Pavillon pirate des garçons : mât de branche, toile claire en lambeaux, crâne et os peints."""
    m = Maillage()
    m.cylindre("poteau", 0.055, 0.035, 3.7, (0, 1.85, 0), n=7)
    n = 8
    f = lambda x: 0.07 * math.sin(x * 5.2)
    haut, bas = lambda x: 3.6 - 0.1 * x, lambda x: 2.78 - 0.04 * x + (0.07 if int(x * 9) % 2 else 0)
    pts = [p for i in range(n + 1) for x in (0.04 + 1.15 * i / n,) for p in ((x, haut(x), f(x)), (x, bas(x), f(x)))]
    double(m, "linge_a", pts, [q for i in range(n) for q in ((i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2), (i * 2 + 2, i * 2 + 3, i * 2 + 1, i * 2))])
    for s in (-1, 1):
        z = f(0.6) + s * 0.03
        disque = lambda x, y, r, ry, mat, k=1.0: m._ajouter(mat, [(x + r * math.cos(math.tau * i / 14), y + ry * math.sin(math.tau * i / 14), z + s * 0.012 * k) for i in range(14)],
                                                            [tuple(range(14)) if s > 0 else tuple(reversed(range(14)))], convexe=False)
        disque(0.6, 3.27, 0.17, 0.155, "fer")
        m.boite("fer", (0.17, 0.13, 0.01), (0.6, 3.12, z + s * 0.012))
        for q in (-1, 1):
            disque(0.6 + q * 0.065, 3.26, 0.04, 0.045, "linge_a", 2)
            m.boite("fer", (0.56, 0.045, 0.01), (0.6, 2.97, z + s * 0.012), (0, 0, q * 22))
        for k in (-1, 0, 1):
            m.boite("linge_a", (0.012, 0.07, 0.008), (0.6 + k * 0.045, 3.1, z + s * 0.02))
    return m


def bois_flotte():
    """Tronc blanchi échoué, avec ses moignons de branches."""
    m = Maillage()
    pts = [(-1.3, 0.14, 0.0, 0.16), (-0.6, 0.2, 0.08, 0.17), (0.2, 0.17, -0.02, 0.15), (0.9, 0.2, -0.12, 0.12), (1.45, 0.34, -0.1, 0.06)]
    def branche(a, b, ra, rb):
        d = Vector(b) - Vector(a)
        R, t = m.R.copy(), m.t.copy()
        m.R, m.t = Vector((0, 1, 0)).rotation_difference(d.normalized()).to_matrix(), (Vector(a) + Vector(b)) / 2
        m.cylindre("bois_gris", ra, rb, d.length + 0.05, (0, 0, 0), n=7)
        m.R, m.t = R, t
    for a, b in zip(pts, pts[1:]):
        branche(a[:3], b[:3], a[3], b[3])
    branche((-0.5, 0.2, 0.05), (-0.95, 0.62, 0.35), 0.08, 0.03)
    branche((0.3, 0.2, 0.0), (0.75, 0.6, 0.3), 0.07, 0.025)
    branche((0.75, 0.6, 0.3), (1.0, 0.85, 0.25), 0.03, 0.012)
    branche((0.8, 0.2, -0.1), (1.2, 0.1, -0.6), 0.06, 0.02)
    branche((-1.2, 0.14, 0.0), (-1.55, 0.35, -0.25), 0.09, 0.03)
    return m


def radeau():
    """Le radeau des garçons, sans voile, tiré sur le sable."""
    m = Maillage()
    rng = random.Random(9)
    for k in range(8):
        l = 3.0 + rng.uniform(-0.2, 0.2)
        x = -1.05 + k * 0.3
        m.cylindre("traverse", 0.15, 0.14, l, (x, 0.16, rng.uniform(-0.1, 0.1)), n=9, rot=(90, 0, 0))
        for z in (-0.95, 0.95):
            m.cylindre("ficelle", 0.165, 0.165, 0.09, (x, 0.16, z), n=9, rot=(90, 0, 0))
    for z in (-1.1, 1.1):
        m.cylindre("poteau", 0.06, 0.05, 2.5, (0, 0.35, z), n=7, rot=(0, 0, 90))
    return m


def enseigne():
    """Panneau suspendu, dans le plan x = 0, sur deux montants."""
    m = Maillage()
    m.boite("planche", (0.07, 0.72, 1.6), (0, 0.6, 0))
    for s in (-1, 1):
        m.boite("traverse", (0.1, 0.84, 0.08), (0, 0.6, s * 0.8))
        m.boite("traverse", (0.1, 0.08, 1.6), (0, 0.6 + s * 0.38, 0))
        m.boite("traverse", (0.07, 0.3, 0.07), (0, 0.12, s * 0.6))
    return m


def lampe(m, p):
    x, y, z = p
    m.boite("fer", (0.012, 0.16, 0.012), (x, y + 0.42, z))
    m.cylindre("fer", 0.12, 0.035, 0.1, (x, y + 0.31, z), n=8)
    m.cylindre("fer", 0.035, 0.05, 0.05, (x, y + 0.37, z), n=8)
    m.cylindre("verre", 0.075, 0.085, 0.24, (x, y + 0.14, z), n=8)
    m.cylindre("flamme", 0.022, 0.006, 0.11, (x, y + 0.1, z), n=6)
    m.cylindre("fer", 0.10, 0.09, 0.05, (x, y, z), n=8)
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        m.boite("fer", (0.012, 0.28, 0.012), (x + 0.092 * math.cos(a), y + 0.14, z + 0.092 * math.sin(a)))


def suspendue():
    m = Maillage()
    lampe(m, (0, -0.55, 0))
    return m


def etal():
    """Devant l'épicerie : cageots inclinés sur un tréteau, sacs, tonneau, balai."""
    m = Maillage()
    for i, leg in enumerate(["tomate", "chou", "courge"]):
        x = -1.0 + i * 0.8
        caisse(m, x, -0.06, 0, 0.66, 0.34, 0.42)
        cageot(m, x, 0.02, leg, 10 + i, y=0.38)
    sac(m, 1.35, 0.02, 0.62, 0.24, 3)
    sac(m, 1.78, 0.1, 0.55, 0.22, 4)
    return m


def tas():
    """Tonneau et caisses contre un mur."""
    m = Maillage()
    tonneau(m, -0.55, 0.02)
    caisse(m, 0.12, 0.0, 0, 0.66, 0.52, 0.5)
    caisse(m, 0.82, 0.04, 0, 0.58, 0.44, 0.46, 8)
    return m


def seul_tonneau():
    m = Maillage()
    tonneau(m)
    return m


def seule_caisse():
    m = Maillage()
    caisse(m)
    return m


def sacs():
    m = Maillage()
    sac(m, -0.26, 0, 0.64, 0.25, 7)
    sac(m, 0.24, 0.06, 0.56, 0.23, 8)
    return m


def banc():
    m = Maillage()
    for k in range(3):
        m.boite("planche", (1.6, 0.045, 0.125), (0, 0.45, -0.14 + k * 0.14))
    for k in range(2):
        m.boite("planche", (1.6, 0.13, 0.03), (0, 0.66 + k * 0.17, -0.25), (-10, 0, 0))
    for s in (-1, 1):
        m.boite("traverse", (0.06, 0.43, 0.36), (s * 0.66, 0.215, 0))
        m.boite("traverse", (0.055, 0.55, 0.05), (s * 0.66, 0.66, -0.27), (-10, 0, 0))
    return m


def attache():
    """Barre d'attache : deux pieux et un rondin."""
    m = Maillage()
    for s in (-1, 1):
        m.cylindre("poteau", 0.085, 0.075, 1.12, (s * 1.2, 0.56, 0), n=9)
        m.cylindre("poteau", 0.075, 0.03, 0.05, (s * 1.2, 1.14, 0), n=9)
    m.cylindre("poteau", 0.062, 0.055, 2.75, (0, 0.98, 0), n=9, rot=(0, 0, 90))
    for x in (-0.4, 0.5):
        tour(m, "ficelle", [(0.07, -0.03), (0.085, 0.0), (0.07, 0.03)], 8, (x, 0.98, 0))
    return m


def abreuvoir():
    m = Maillage()
    for s in (-1, 1):
        for k in range(3):
            m.boite("planche", (1.7, 0.145, 0.05), (0, 0.13 + k * 0.15, s * 0.27))
        m.boite("planche", (0.05, 0.45, 0.5), (s * 0.8, 0.28, 0))
        for x in (-0.6, 0.6):
            m.boite("traverse", (0.07, 0.52, 0.05), (x, 0.27, s * 0.31))
    m.boite("eau", (1.6, 0.02, 0.5), (0, 0.42, 0))
    return m


def roue(m, x, z, r):
    n = 20
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        am = (a0 + a1) / 2
        m.boite("bois_roue", (0.06, 0.07, r * math.tau / n * 1.02), (x, r + (r - 0.035) * math.sin(am), z + (r - 0.035) * math.cos(am)), (90 - math.degrees(am), 0, 0))
    for i in range(10):
        a = math.tau * i / 10
        m.boite("bois_roue", (0.035, 0.035, r - 0.08), (x, r + r / 2 * math.sin(a), z + r / 2 * math.cos(a)), (-math.degrees(a), 0, 0))
    m.cylindre("fer", 0.075, 0.075, 0.2, (x, r, z), n=10, rot=(0, 0, 90))


def charrette():
    """Charrette de ferme à quatre roues, timon posé au sol (vers +z), chargée de sacs, d'un tonneau et de caisses."""
    m = Maillage()
    for x in (-0.78, 0.78):
        roue(m, x, -0.95, 0.56)
        roue(m, x, 0.95, 0.46)
    m.boite("traverse", (1.5, 0.09, 0.09), (0, 0.56, -0.95))
    m.boite("traverse", (1.5, 0.09, 0.09), (0, 0.46, 0.95))
    for x in (-0.35, 0.35):
        m.boite("traverse", (0.09, 0.11, 2.7), (x, 0.72, 0))
    for k in range(7):
        m.boite("planche", (0.165, 0.035, 2.8), (-0.54 + k * 0.18, 0.79, 0))
    for s in (-1, 1):
        for k in range(2):
            m.boite("planche", (0.03, 0.17, 2.8), (s * 0.64, 0.91 + k * 0.19, 0))
        for z in (-1.3, -0.45, 0.45, 1.3):
            m.boite("traverse", (0.045, 0.5, 0.06), (s * 0.675, 0.96, z))
    for k in range(2):
        m.boite("planche", (1.28, 0.17, 0.03), (0, 0.91 + k * 0.19, 1.39))
    m.boite("planche", (1.25, 0.04, 0.32), (0, 1.32, 1.05))
    m.boite("traverse", (0.07, 0.07, 2.3), (0, 0.27, 2.35), (9, 0, 0))
    # Le chargement.
    m2 = Maillage()
    tonneau(m2, -0.28, -0.95, 0.8, 0.26)
    tonneau(m2, 0.3, -0.9, 0.8, 0.26)
    sac(m2, -0.3, -0.25, 0.6, 0.25, 21)
    sac(m2, 0.26, -0.2, 0.55, 0.24, 22)
    caisse(m2, 0.0, 0.45, 0, 0.9, 0.42, 0.55, 5)
    for mat, (v, f) in m2.mats.items():
        V, F = m.mats.setdefault(mat, ([], []))
        n = len(V)
        V += [(x, y + 0.81, z) for x, y, z in v]
        F += [tuple(n + i for i in fa) for fa in f]
    return m


travaux = {"tonneau": seul_tonneau, "caisse": seule_caisse, "sacs": sacs, "etal": etal, "tas": tas, "lanterne": lanterne_poteau,
           "lampe": suspendue, "enseigne": enseigne, "barque": barque, "pompe": pompe, "linge": linge, "billot": billot, "bascule": bascule, "pot_fleurs": pot_fleurs, "poulailler": poulailler, "poule_rousse": lambda: _poule("plume_rousse", "plume_brune"),
           "poule_blanche": lambda: _poule("plume_blanche", "plume_grise"), "kiosque": kiosque, "arrosoir": arrosoir, "fontaine": fontaine, "lampe_pilier": lampe_pilier, "tournesol": tournesol, "tente": tente, "drapeau": drapeau, "bois_flotte": bois_flotte, "radeau": radeau, "stele_a": stele_ronde, "stele_b": stele_epaules, "stele_c": stele_basse, "stele_d": stele_pointe, "croix": croix_tombe, "cloture": cloture_fendue, "buches": buches, "balancoire": balancoire, "banc": banc, "attache": attache, "abreuvoir": abreuvoir, "charrette": charrette}
os.makedirs(dossier, exist_ok=True)
for nom, f in travaux.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = f().objets()
    print("ACCESSOIRE", nom, sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons), "triangles")
    bpy.ops.export_scene.gltf(filepath=os.path.join(dossier, nom + ".glb"), export_format='GLB', export_materials='NONE')
