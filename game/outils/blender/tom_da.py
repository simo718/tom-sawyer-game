# Tom « hybride » (bible DA, P2, 18/12/2026) : corps de base fabriqué par script, SANS IA 3D.
#  - pièces lissées (tubes lofts et ellipsoïdes), chaque pièce porte une ZONE de couleur (indice dans la palette)
#    et une PARTIE (os autorisés pour les poids, voir rig_auto.py --poids=parties) ;
#  - la couleur n'est PAS dans une texture : le shader du jeu lit la zone (UV « Zone ») et la palette ;
#  - le visage est un patch collé sur la tête, avec sa texture dessinée (UV « UVMap », planche d'expressions).
# Commande : blender -b --factory-startup -P game/outils/blender/tom_da.py -- sortie.blend [apercu_prefixe] [--tetes=5]
import bpy, bmesh, sys, math, json
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
sortie = args[0]
apercu = next((a for a in args[1:] if not a.startswith("--")), None)
TETES = float(next((a.split("=")[1] for a in args if a.startswith("--tetes=")), 5.8))

H = 1.40                       # hauteur totale (sommet des cheveux)
T = H / TETES                  # hauteur de la tête
ZONES = ["peau", "cheveux Tom (roux)", "chemise Tom", "pantalon Tom", "chapeau de paille",
         "ruban du chapeau", "ongles et dents", "joues"]
Z = {n: i for i, n in enumerate(ZONES)}

bpy.ops.wm.read_factory_settings(use_empty=True)
pieces = []        # (objet, zone, partie)


def _commit(bm, nom, zone, partie, lisse=True):
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = lisse
    pieces.append((ob, zone, partie))
    return ob


def tube(nom, zone, partie, pts, rayons, n=20, bout_debut="rond", bout_fin="rond", lisse=True, rot_section=0.0):
    """Tube lofté : pts = centres, rayons = (rx, ry) par centre. Les bouts sont arrondis ou plats."""
    bm = bmesh.new()
    P = [Vector(p) for p in pts]
    anneaux = []
    extra = 4
    def liste_anneaux():
        out = []
        # bout début arrondi
        if bout_debut == "rond":
            d = (P[0] - P[1]).normalized(); rx, ry = rayons[0]
            for k in range(extra, 0, -1):
                a = (k / extra) * math.pi / 2
                out.append((P[0] + d * (math.sin(a) * min(rx, ry) * 0.9), (rx * math.cos(a), ry * math.cos(a)), P[0] - P[1]))
        for i in range(len(P)):
            out.append((P[i], rayons[i], (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)])))
        if bout_fin == "rond":
            d = (P[-1] - P[-2]).normalized(); rx, ry = rayons[-1]
            for k in range(1, extra + 1):
                a = (k / extra) * math.pi / 2
                out.append((P[-1] + d * (math.sin(a) * min(rx, ry) * 0.9), (rx * math.cos(a), ry * math.cos(a)), P[-1] - P[-2]))
        return out
    A = liste_anneaux()
    for c, (rx, ry), t in A:
        t = t.normalized()
        ref = Vector((1, 0, 0)) if abs(t.x) < 0.9 else Vector((0, 1, 0))
        ax = (ref - t * ref.dot(t)).normalized(); ay = t.cross(ax).normalized()
        ring = []
        for j in range(n):
            th = 2 * math.pi * j / n + rot_section
            ring.append(bm.verts.new(c + ax * (rx * math.cos(th)) + ay * (ry * math.sin(th))))
        anneaux.append(ring)
    for i in range(len(anneaux) - 1):
        for j in range(n):
            bm.faces.new((anneaux[i][j], anneaux[i][(j + 1) % n], anneaux[i + 1][(j + 1) % n], anneaux[i + 1][j]))
    for ring, plat in ((anneaux[0], bout_debut == "plat"), (anneaux[-1], bout_fin == "plat")):
        if plat:
            bm.faces.new(ring if ring is anneaux[-1] else list(reversed(ring)))
        elif True:
            pass
    # fermer les pôles arrondis (dernier anneau très petit) par un éventail
    for ring, ouvert in ((anneaux[0], bout_debut == "rond"), (anneaux[-1], bout_fin == "rond")):
        if ouvert:
            c = sum((v.co for v in ring), Vector()) / n
            vc = bm.verts.new(c)
            for j in range(n):
                bm.faces.new((ring[j], ring[(j + 1) % n], vc))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _commit(bm, nom, zone, partie, lisse)


def ellipsoide(nom, zone, partie, c, r, rot=(0, 0, 0), seg=18):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(8, seg // 2), radius=1.0)
    M = Matrix.Translation(Vector(c)) @ Matrix.Rotation(rot[2], 4, 'Z') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X') \
        @ Matrix.Diagonal((r[0], r[1], r[2], 1.0))
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return _commit(bm, nom, zone, partie)


def anneau_plat(nom, zone, partie, c, r_int, r_ext, ep, n=40, penche=(0, 0), relev=0.0):
    """Disque percé (bord de chapeau, revers) ; relev = relèvement du bord extérieur."""
    bm = bmesh.new()
    cx, cy, cz = c
    def v(r, z, th): return bm.verts.new((cx + r * math.cos(th), cy + r * math.sin(th), cz + z))
    haut_i = [v(r_int, ep / 2, 2 * math.pi * j / n) for j in range(n)]
    haut_e = [v(r_ext, ep / 2 + relev, 2 * math.pi * j / n) for j in range(n)]
    bas_i = [v(r_int, -ep / 2, 2 * math.pi * j / n) for j in range(n)]
    bas_e = [v(r_ext, -ep / 2 + relev, 2 * math.pi * j / n) for j in range(n)]
    for j in range(n):
        k = (j + 1) % n
        bm.faces.new((haut_i[j], haut_e[j], haut_e[k], haut_i[k]))
        bm.faces.new((bas_i[j], bas_i[k], bas_e[k], bas_e[j]))
        bm.faces.new((haut_e[j], bas_e[j], bas_e[k], haut_e[k]))
        bm.faces.new((haut_i[j], haut_i[k], bas_i[k], bas_i[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _commit(bm, nom, zone, partie, lisse=True)
    return ob


# ===================== proportions (m) =====================
z_men = H - T                       # menton
z_epaule = z_men - 0.085
z_taille = H * 0.50
z_entre = H * 0.465
z_genou = H * 0.255
z_cheville = H * 0.05
largeur_t = T * 0.55               # demi-largeur de poitrine
cx_epaule = 0.150 * (H / 1.4)

# ---- tête : tube lofté (menton -> sommet), visage tourné vers -Y
yc = -0.004
sec = [  # (z, rx, ry, décalage y)
    (z_men + 0.000, 0.040, 0.040, -0.018),
    (z_men + 0.012, 0.075, 0.070, -0.012),
    (z_men + 0.050, 0.120, 0.106, -0.004),
    (z_men + 0.105, 0.140, 0.124, 0.000),
    (z_men + 0.165, 0.144, 0.130, 0.002),
    (z_men + 0.215, 0.134, 0.124, 0.004),
    (z_men + 0.250, 0.104, 0.100, 0.006),
]
sec = [(z_men + (z - z_men) * (T / 0.28), rx * (T / 0.28), ry * (T / 0.28), dy * (T / 0.28)) for z, rx, ry, dy in sec]
tete = tube("tete", Z["peau"], "tete", [(0, yc + dy, z) for z, rx, ry, dy in sec], [(rx, ry) for z, rx, ry, dy in sec],
            n=28, bout_debut="rond", bout_fin="rond")
# oreilles, nez (relief de profil), cou
for s in (-1, 1):
    ellipsoide("oreille", Z["peau"], "tete", (s * 0.128 * T / 0.28, 0.006, z_men + 0.115 * T / 0.28), (0.012, 0.022, 0.034), rot=(0, 0, 0))
ellipsoide("nez", Z["peau"], "tete", (0, -0.127 * T / 0.28, z_men + 0.108 * T / 0.28), (0.012, 0.014, 0.015))
tube("cou", Z["peau"], "cou", [(0, 0.0, z_men + 0.015), (0, 0.0, z_men - 0.055)], [(0.052, 0.050), (0.056, 0.054)], n=16, bout_debut="plat", bout_fin="plat")

# ---- chemise : torse, col, manches retroussées
tor = [(z_entre - 0.02, 0.118, 0.086, 0.0), (z_taille, 0.108, 0.080, 0.0), (z_taille + 0.12, 0.114, 0.084, -0.004),
       (z_epaule - 0.06, 0.128, 0.088, -0.006), (z_epaule, 0.122, 0.082, -0.004), (z_men - 0.050, 0.082, 0.066, 0.0)]
tube("chemise", Z["chemise Tom"], "torse", [(0, y, z) for z, rx, ry, y in tor], [(rx, ry) for z, rx, ry, y in tor], n=24,
     bout_debut="plat", bout_fin="plat")
# col ouvert en V : triangle de peau + deux revers
tube("v_peau", Z["peau"], "torse", [(0, -0.074, z_men - 0.020), (0, -0.0775, z_men - 0.110)],
     [(0.042, 0.005), (0.004, 0.004)], n=10, bout_debut="plat", bout_fin="plat")
for s_ in (-1, 1):
    tube("col", Z["chemise Tom"], "torse", [(s_ * 0.050, -0.070, z_men - 0.030), (s_ * 0.026, -0.082, z_men - 0.100)],
         [(0.034, 0.010), (0.020, 0.010)], n=10, bout_debut="rond", bout_fin="rond")

# ---- pantalon taille haute, large, évasé jusqu'au mollet, sans revers ; bretelles fines par-dessus la chemise
bassin = [(z_entre - 0.095, 0.134, 0.098, 0.0), (z_entre - 0.01, 0.136, 0.098, 0.0), (z_taille + 0.02, 0.113, 0.085, 0.0),
          (z_taille + 0.07, 0.112, 0.084, 0.0)]
tube("bassin", Z["pantalon Tom"], "bassin", [(0, y, z) for z, rx, ry, y in bassin], [(rx, ry) for z, rx, ry, y in bassin], n=24,
     bout_debut="rond", bout_fin="plat")
z_ourlet = H * 0.150
for s in (-1, 1):
    hanche = (s * 0.064, 0.0, z_entre - 0.07)
    genou = (s * 0.062, 0.004, z_genou)
    ourlet = (s * 0.060, 0.004, z_ourlet)
    tube("jambe_pantalon", Z["pantalon Tom"], "jambe_hg" if s > 0 else "jambe_hd",
         [hanche, (s * 0.064, 0.002, (z_entre + z_genou) / 2 - 0.03), genou],
         [(0.086, 0.090), (0.080, 0.084), (0.076, 0.080)], n=20, bout_debut="rond", bout_fin="plat")
    tube("bas_pantalon", Z["pantalon Tom"], "jambe_bg" if s > 0 else "jambe_bd", [genou, (s * 0.060, 0.004, (z_genou + z_ourlet) / 2), ourlet],
         [(0.076, 0.080), (0.078, 0.082), (0.084, 0.088)], n=20, bout_debut="plat", bout_fin="plat")
    tube("mollet", Z["peau"], "jambe_bg" if s > 0 else "jambe_bd",
         [(s * 0.056, 0.004, z_ourlet + 0.01), (s * 0.054, 0.004, H * 0.09), (s * 0.050, 0.004, z_cheville)],
         [(0.046, 0.048), (0.041, 0.043), (0.036, 0.038)], n=18, bout_debut="plat", bout_fin="rond")
    # pied plus grand, orteils en éventail
    tube("pied", Z["peau"], "pied_g" if s > 0 else "pied_d",
         [(s * 0.050, 0.034, z_cheville - 0.004), (s * 0.050, -0.045, 0.034), (s * 0.052, -0.108, 0.022)],
         [(0.040, 0.040), (0.048, 0.034), (0.049, 0.022)], n=16, bout_debut="rond", bout_fin="rond")
    for k, (dx, r) in enumerate(((-0.026, 0.0115), (-0.012, 0.0125), (0.004, 0.0125), (0.019, 0.0115), (0.032, 0.0100))):
        ellipsoide("orteil", Z["peau"], "pied_g" if s > 0 else "pied_d", (s * (0.052 + dx * (-1)), -0.126 + 0.004 * k, 0.016),
                   (r, r * 1.15, r * 0.85))
# bretelles fines (rubans plats) de la poitrine à la ceinture, devant ; elles croisent dans le dos
for s in (-1, 1):
    tube("bretelle", Z["pantalon Tom"], "torse",
         [(s * 0.060, -0.096, z_taille + 0.095), (s * 0.066, -0.093, z_epaule - 0.040), (s * 0.075, -0.060, z_epaule + 0.006),
          (s * 0.078, 0.040, z_epaule + 0.004), (s * 0.040, 0.088, z_epaule - 0.10), (s * 0.0, 0.092, z_taille + 0.06)],
         [(0.019, 0.005)] * 6, n=8, bout_debut="rond", bout_fin="rond")

# ---- bras : manche retroussée (chemise), avant-bras nu, main
for s in (-1, 1):
    ep = (s * cx_epaule, 0.0, z_epaule - 0.03)
    coude = (s * (cx_epaule + 0.022), 0.006, z_epaule - 0.19 * (H / 1.4))
    poignet = (s * (cx_epaule + 0.040), 0.010, z_epaule - 0.39 * (H / 1.4))
    p = "bras_g" if s > 0 else "bras_d"
    tube("manche", Z["chemise Tom"], p, [ep, (s * (cx_epaule + 0.010), 0.003, z_epaule - 0.10 * (H / 1.4)), coude],
         [(0.047, 0.046), (0.047, 0.046), (0.046, 0.045)], n=18, bout_debut="rond", bout_fin="plat")
    tube("revers_manche", Z["chemise Tom"], p, [coude, (coude[0] + s * 0.004, coude[1], coude[2] - 0.035)],
         [(0.056, 0.055), (0.056, 0.055)], n=18, bout_debut="plat", bout_fin="plat")
    tube("avant_bras", Z["peau"], "avantbras_g" if s > 0 else "avantbras_d",
         [(coude[0], coude[1], coude[2] - 0.02), (s * (cx_epaule + 0.032), 0.009, (coude[2] + poignet[2]) / 2), poignet],
         [(0.041, 0.041), (0.035, 0.037), (0.030, 0.032)], n=16, bout_debut="plat", bout_fin="plat")
    main = (poignet[0] + s * 0.006, poignet[1] + 0.003, poignet[2] - 0.055)
    mp = "main_g" if s > 0 else "main_d"
    ellipsoide("paume", Z["peau"], mp, main, (0.034, 0.024, 0.056), rot=(0, 0.06 * s, 0))
    ellipsoide("pouce", Z["peau"], mp, (main[0] - s * 0.030, main[1] - 0.016, main[2] + 0.010), (0.013, 0.014, 0.030), rot=(0, -0.3 * s, 0))
    for k in range(3):
        ellipsoide("doigt", Z["peau"], mp, (main[0] + s * (0.012 - 0.012 * k), main[1] - 0.004, main[2] - 0.050 - (0.002 if k == 1 else 0)),
                   (0.0105, 0.012, 0.026))

# ---- cheveux : calotte + mèches pointues désordonnées, pattes devant les oreilles (oreilles dégagées)
zt = z_men
k = T / 0.28
ellipsoide("cheveux_calotte", Z["cheveux Tom (roux)"], "cheveux", (0, 0.012 * k, zt + 0.200 * k), (0.141 * k, 0.131 * k, 0.082 * k))
ellipsoide("cheveux_nuque", Z["cheveux Tom (roux)"], "cheveux", (0, 0.050 * k, zt + 0.150 * k), (0.130 * k, 0.102 * k, 0.092 * k))
def meche(x, y, z, dx, dy, dz, r, long):
    """Mèche : tube qui s'effile en pointe, partant de (x,y,z) vers (dx,dy,dz)."""
    P0 = Vector((x * k, y * k, zt + z * k)); D = Vector((dx, dy, dz)).normalized() * long * k
    mid = P0 + D * 0.5 + Vector((0, 0, 0.004))
    tube("meche", Z["cheveux Tom (roux)"], "cheveux", [P0, mid, P0 + D], [(r * k, r * 0.9 * k), (r * 0.7 * k, r * 0.65 * k), (r * 0.12 * k, r * 0.12 * k)],
         n=10, bout_debut="rond", bout_fin="rond")
# frange (retombe sur le front, pointes vers le bas et sur le côté)
for (x, dx) in ((-0.095, -0.35), (-0.055, -0.15), (-0.015, 0.05), (0.030, 0.2), (0.070, 0.35), (0.105, 0.5)):
    meche(x, -0.092 + abs(x) * 0.25, 0.232, dx, -0.25, -1.0, 0.026, 0.060)
# touffes du dessus (pointes vers le haut / en arrière)
for (x, y, dx, dy) in ((-0.07, -0.03, -0.5, -0.1), (0.0, -0.045, 0.1, -0.3), (0.07, -0.03, 0.5, -0.1), (-0.04, 0.03, -0.3, 0.3), (0.05, 0.035, 0.4, 0.3), (0.0, 0.08, 0.0, 0.7)):
    meche(x, y, 0.262, dx, dy, 0.9, 0.034, 0.068)
# pattes : devant les oreilles, pointes vers le bas
for s_ in (-1, 1):
    meche(s_ * 0.128, -0.050, 0.200, s_ * 0.25, -0.10, -1.0, 0.024, 0.075)
    meche(s_ * 0.134, 0.040, 0.205, s_ * 0.20, 0.30, -1.0, 0.026, 0.085)

# ---- chapeau de paille : couronne arrondie, bord large (~1,8 x la tête) qui tombe un peu ; pas de ruban (absent du design)
zc = zt + 0.268 * k
hr = 0.140 * k
tube("chapeau_calotte", Z["chapeau de paille"], "chapeau",
     [(0, 0.004, zc - 0.014), (0, 0.004, zc + 0.020), (0, 0.004, zc + 0.050), (0, 0.004, zc + 0.072), (0, 0.004, zc + 0.086), (0, 0.004, zc + 0.092)],
     [(hr * 0.99, hr * 0.93), (hr * 1.00, hr * 0.94), (hr * 0.98, hr * 0.92), (hr * 0.88, hr * 0.82), (hr * 0.64, hr * 0.60), (hr * 0.28, hr * 0.26)],
     n=32, bout_debut="plat", bout_fin="rond")
anneau_plat("chapeau_bord", Z["chapeau de paille"], "chapeau", (0, 0.004, zc), hr * 0.95, hr * 1.78, 0.020, n=48, relev=-0.038)

# ---- visage : patch collé à la surface avant de la tête (UV planches d'expressions)
def surf_y(x, z):
    """Y de la surface avant de la tête en (x, z), par interpolation des sections."""
    zs = [s[0] for s in sec]
    if z <= zs[0] or z >= zs[-1]:
        return None
    for i in range(len(zs) - 1):
        if zs[i] <= z <= zs[i + 1]:
            f = (z - zs[i]) / (zs[i + 1] - zs[i])
            rx = sec[i][1] * (1 - f) + sec[i + 1][1] * f
            ry = sec[i][2] * (1 - f) + sec[i + 1][2] * f
            dy = sec[i][3] * (1 - f) + sec[i + 1][3] * f
            if abs(x) >= rx * 0.98:
                return None
            return yc + dy - ry * math.sqrt(1 - (x / rx) ** 2)
FX = 0.115 * k                   # demi-largeur du patch
FZ0, FZ1 = z_men + 0.015 * k, z_men + 0.215 * k
NU, NV = 28, 24
bm = bmesh.new()
uvl = bm.loops.layers.uv.new("UVMap")
uvz = bm.loops.layers.uv.new("Zone")
grille = {}
for i in range(NU + 1):
    for j in range(NV + 1):
        x = -FX + 2 * FX * i / NU
        z = FZ0 + (FZ1 - FZ0) * j / NV
        y = surf_y(x, z)
        if y is None:
            continue
        # bombé de 2,5 mm vers l'extérieur
        grille[(i, j)] = (bm.verts.new((x, y - 0.0025, z)), (i / NU, j / NV))
for i in range(NU):
    for j in range(NV):
        q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        if all(c in grille for c in q):
            f = bm.faces.new([grille[c][0] for c in q][::-1])
            for l, c in zip(f.loops, q[::-1]):
                l[uvl].uv = grille[c][1]
                l[uvz].uv = (Z["joues"] + 0.5, 0.5)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
for f in bm.faces:
    if f.normal.y > 0:
        f.normal_flip()
visage = _commit(bm, "visage", Z["joues"], "tete")
FACE_DIM = dict(fx=FX, z0=FZ0, z1=FZ1)

# ===================== assemblage en un seul maillage =====================
# Un attribut par sommet : zone (UV « Zone ») et partie (groupe, pour les poids).
parties = sorted({p for _, _, p in pieces})
for ob, zone, partie in pieces:
    me = ob.data
    for nom in ("UVMap", "Zone"):
        if nom not in me.uv_layers:
            me.uv_layers.new(name=nom)
    if ob is not visage:
        for l in me.uv_layers["Zone"].data:
            l.uv = (zone + 0.5, 0.5)
    g = ob.vertex_groups.new(name="P_" + partie)
    g.add(list(range(len(me.vertices))), 1.0, 'REPLACE')
    ob.data.materials.append(None)

bpy.ops.object.select_all(action='DESELECT')
for ob, _, _ in pieces:
    ob.select_set(True)
bpy.context.view_layer.objects.active = pieces[0][0]
bpy.ops.object.join()
tom = bpy.context.view_layer.objects.active
tom.name = "Tom"
tom.data.name = "Tom"

# deux matériaux : corps (zones) et visage (texture) ; les faces du patch prennent le second
mc = bpy.data.materials.new("corps"); mc.use_nodes = True
mv = bpy.data.materials.new("visage"); mv.use_nodes = True
tom.data.materials.clear()
tom.data.materials.append(mc); tom.data.materials.append(mv)
zone_visage = Z["joues"] + 0.5
zl = tom.data.uv_layers["Zone"].data
for p in tom.data.polygons:
    zz = zl[p.loop_start].uv.x
    p.material_index = 1 if abs(zz - zone_visage) < 0.01 else 0
tom.data.uv_layers.active = tom.data.uv_layers["UVMap"]
bpy.ops.object.select_all(action='DESELECT')
tom.select_set(True)
bpy.context.view_layer.objects.active = tom
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
tom["zones"] = json.dumps(ZONES)
tom["face"] = json.dumps(FACE_DIM)
print("TOM : sommets", len(tom.data.vertices), "triangles", sum(len(p.vertices) - 2 for p in tom.data.polygons),
      "groupes", len(tom.vertex_groups))

if apercu:
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'SINGLE'
    sc.display.shading.single_color = (0.85, 0.7, 0.55)
    sc.render.resolution_x = 520; sc.render.resolution_y = 640
    sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.55, 0.6, 0.7)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = H * 1.32
    c = Vector((0, 0, H * 0.5))
    for nom, ang in (("face", 0), ("trois_quarts", 40), ("profil", 90), ("dos", 180)):
        d = Vector((math.sin(math.radians(ang)), -math.cos(math.radians(ang)), 0.05)).normalized()
        cam.location = c + d * 10
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = f"{apercu}_{nom}.png"
        bpy.ops.render.render(write_still=True)

bpy.ops.wm.save_as_mainfile(filepath=sortie)
print("SAUVE", sortie)
