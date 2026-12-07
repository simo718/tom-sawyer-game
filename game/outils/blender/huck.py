# Huckleberry Finn, sculpté par Blender.
#
#   /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup \
#       -P game/outils/blender/huck.py -- game/modeles/huck.glb
#
# Modèle : references/concept/charadesign-imagine.jpg
#   - cheveux châtain foncé, mi-longs, en mèches désordonnées jusqu'aux épaules ;
#   - vieux chapeau brun-gris, calotte creusée, bord mou un peu tombant ;
#   - chemise rouge, manches retroussées aux coudes ;
#   - salopette brun olive à bavette, deux boutons, jambes larges roulées sous le genou ;
#   - taches de rousseur, sourire tranquille, pieds nus.

import math
import os
import random
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from commun import *  # noqa: E402,F403

random.seed(1876)

PEAU = (0.97, 0.80, 0.66)
CHEVEUX = (0.30, 0.18, 0.11)
CHEMISE = (0.74, 0.20, 0.18)
SALOPETTE = (0.56, 0.43, 0.20)
REVERS = (0.50, 0.38, 0.17)
CHAPEAU = (0.56, 0.44, 0.38)
RUBAN = (0.36, 0.26, 0.21)
JOUES = (0.94, 0.56, 0.50)
IRIS = (0.33, 0.20, 0.12)
BOUTON = (0.82, 0.66, 0.30)
ROUSSEUR = (0.80, 0.52, 0.38)
SOURCIL = (0.25, 0.15, 0.09)
BOUCHE = (0.55, 0.22, 0.18)

PIVOTS = {
    "corps": (0, 0, 0),
    "jambe_g": (-0.092, 0.70, 0), "jambe_d": (0.092, 0.70, 0),
    "bras_g": (-0.188, 1.09, 0), "bras_d": (0.188, 1.09, 0),
    "tete": (0, 1.23, 0),
    "avant_bras_g": (-0.206, 0.865, -0.006), "avant_bras_d": (0.206, 0.865, -0.006),
    "mollet_g": (-0.092, 0.40, -0.005), "mollet_d": (0.092, 0.40, -0.005),
}
VISAGE = (0, 1.31, 0)

commencer(PIVOTS)


# --- Corps : salopette à bavette par-dessus la chemise rouge ---
def salopette(bm):
    ellipsoide(bm, (0, 0.78, 0.0), (0.148, 0.12, 0.105))
    ellipsoide(bm, (0, 0.71, 0.0), (0.152, 0.075, 0.1))
    for s in (-1, 1):
        boudin(bm, (s * 0.09, 0.72, 0), (s * 0.092, 0.66, 0), 0.076, 0.072)
    # Bavette devant (jusqu'à la poitrine) et un peu dans le dos.
    ellipsoide(bm, (0, 0.95, -0.07), (0.11, 0.1, 0.05))
    ellipsoide(bm, (0, 0.88, 0.06), (0.11, 0.06, 0.045))
    # Bretelles : droites par-dessus les épaules.
    for s in (-1, 1):
        chaine(bm, [(s * 0.08, 1.03, -0.095), (s * 0.092, 1.11, -0.06), (s * 0.098, 1.145, 0.0),
                    (s * 0.092, 1.11, 0.062), (s * 0.08, 0.92, 0.1)], [0.02] * 5)


def chemise(bm):
    ellipsoide(bm, (0, 1.0, 0.005), (0.15, 0.13, 0.1))
    ellipsoide(bm, (0, 0.9, 0.0), (0.138, 0.085, 0.096))
    boudin(bm, (-0.158, 1.085, 0.0), (0.158, 1.085, 0.0), 0.066, 0.066)
    for s in (-1, 1):  # col ouvert
        ellipsoide(bm, (s * 0.04, 1.105, -0.065), (0.045, 0.03, 0.02), rot_z(-s * 30) @ rot_x(-25))


def peau_cou(bm):
    boudin(bm, (0, 1.11, 0.005), (0, 1.21, 0.01), 0.037, 0.035)
    boudin(bm, (0, 1.11, -0.04), (0, 1.06, -0.07), 0.028, 0.012)


zone("salopette", "corps", SALOPETTE, salopette, faces=1500)
zone("chemise", "corps", CHEMISE, chemise, faces=1200, voxel=0.005)
zone("cou", "corps", PEAU, peau_cou, faces=400, voxel=0.004)

# --- Jambes : salopette large roulée sous le genou ---
for cote, s in (("g", -1), ("d", 1)):
    x = s * 0.092

    def jambe(bm, x=x):  # cuisse
        boudin(bm, (x, 0.70, 0), (x, 0.40, -0.005), 0.074, 0.068)

    def jambe_bas(bm, x=x):  # du genou au revers
        boudin(bm, (x, 0.40, -0.005), (x, 0.26, 0.0), 0.068, 0.072)

    def revers(bm, x=x):
        cylindre(bm, (x, 0.24, 0.0), 0.08, 0.058, r_haut=0.077)

    def jambe_nue(bm, x=x, s=s):
        boudin(bm, (x, 0.27, 0.0), (x, 0.16, 0.005), 0.041, 0.037)
        boudin(bm, (x, 0.16, 0.005), (x, 0.055, 0.01), 0.034, 0.027)
        ellipsoide(bm, (x + s * 0.004, 0.03, -0.035), (0.039, 0.028, 0.085))
        ellipsoide(bm, (x + s * 0.002, 0.024, -0.1), (0.035, 0.02, 0.03))

    zone("salopette_" + cote, "jambe_" + cote, SALOPETTE, jambe, faces=450)
    zone("salopette_bas_" + cote, "mollet_" + cote, SALOPETTE, jambe_bas, faces=300)
    zone("revers_" + cote, "mollet_" + cote, REVERS, revers, faces=300, voxel=0.004)
    zone("jambe_" + cote, "mollet_" + cote, PEAU, jambe_nue, faces=500, voxel=0.004)

# --- Bras ---
for cote, s in (("g", -1), ("d", 1)):
    x = s * 0.188

    def manche(bm, x=x, s=s):
        boudin(bm, (x, 1.09, 0), (x + s * 0.015, 0.875, -0.005), 0.069, 0.063)
        cylindre(bm, (x + s * 0.016, 0.86, -0.006), 0.071, 0.055, segments=24)

    def avant_bras(bm, x=x, s=s):
        boudin(bm, (x + s * 0.016, 0.87, -0.006), (x + s * 0.02, 0.64, -0.012), 0.04, 0.031)
        ellipsoide(bm, (x + s * 0.021, 0.582, -0.016), (0.034, 0.05, 0.041))
        ellipsoide(bm, (x + s * 0.021, 0.542, -0.022), (0.029, 0.025, 0.035))
        boudin(bm, (x + s * 0.01, 0.615, -0.04), (x + s * 0.006, 0.578, -0.052), 0.014, 0.011)

    zone("manche_" + cote, "bras_" + cote, CHEMISE, manche, faces=600, voxel=0.005)
    zone("bras_nu_" + cote, "avant_bras_" + cote, PEAU, avant_bras, faces=600, voxel=0.004)


# --- Tête ---
def tete(bm):
    ellipsoide(bm, (0, 1.335, 0.012), (0.117, 0.118, 0.112))
    ellipsoide(bm, (0, 1.275, -0.02), (0.108, 0.088, 0.092))
    ellipsoide(bm, (0, 1.22, -0.035), (0.062, 0.036, 0.055))
    ellipsoide(bm, (0, 1.292, -0.108), (0.016, 0.016, 0.02))
    for s in (-1, 1):
        ellipsoide(bm, (s * 0.11, 1.305, 0.015), (0.018, 0.03, 0.024))


def cheveux(bm):
    ellipsoide(bm, (0, 1.37, 0.02), (0.123, 0.105, 0.122))
    ellipsoide(bm, (0, 1.31, 0.05), (0.12, 0.11, 0.1))

    def meche(points, r0=0.03, r1=0.008):
        n = len(points)
        chaine(bm, points, [r0 + (r1 - r0) * i / (n - 1) for i in range(n)])

    # Longues mèches qui tombent jusqu'aux épaules (côtés et arrière).
    for i in range(24):
        ang = math.radians(-35 + i * (250 / 23)) + random.uniform(-0.05, 0.05)
        dx, dz = math.cos(ang), math.sin(ang)
        r = 0.112
        bas = random.uniform(1.15, 1.22)
        p0 = (dx * r, 1.39, 0.025 + dz * r)
        p1 = (dx * (r + 0.018), 1.3, 0.025 + dz * (r + 0.02))
        p2 = (dx * (r + 0.03), bas, 0.025 + dz * (r + 0.03))
        p3 = (dx * (r + random.uniform(0.04, 0.06)), bas - 0.02, 0.025 + dz * (r + 0.05))
        meche([p0, p1, p2, p3], random.uniform(0.028, 0.034), 0.008)
    # Frange en désordre sur le front.
    # Frange en désordre : mèches de longueurs et de directions variées, qui se croisent.
    for x0, dx, l in ((-0.09, -0.03, 0.065), (-0.06, 0.025, 0.09), (-0.03, -0.02, 0.1),
                      (0.0, 0.03, 0.085), (0.025, -0.015, 0.105), (0.05, 0.035, 0.08),
                      (0.075, 0.01, 0.095), (0.1, 0.03, 0.06), (-0.015, 0.05, 0.07)):
        meche([(x0, 1.43, -0.06), (x0 + dx * 0.4, 1.41, -0.1), (x0 + dx, 1.43 - l, -0.113),
               (x0 + dx * 1.3, 1.425 - l, -0.114)], 0.028, 0.006)


POSE_CHAPEAU = Matrix.Translation(B((0, 1.435, 0.015))) @ rot_x(6) @ rot_z(-4)


def chapeau(bm):
    # Bord mou : tombant devant et sur les côtés, ondulé, irrégulier.
    bord = bmesh.new()
    bmesh.ops.create_circle(bord, cap_ends=True, segments=48, radius=0.24)
    bmesh.ops.subdivide_edges(bord, edges=bord.edges[:], cuts=3, use_grid_fill=True)
    bmesh.ops.triangulate(bord, faces=bord.faces[:])
    for v in bord.verts:
        r = v.co.xy.length / 0.24
        a = math.atan2(v.co.y, v.co.x)
        v.co.z = (-0.035 + 0.02 * max(0.0, -math.sin(a))) * r * r + 0.01 * math.sin(a * 2 + 1) * r
    epais = bmesh.ops.extrude_face_region(bord, geom=bord.faces[:])
    bmesh.ops.translate(bord, vec=Vector((0, 0, 0.014)),
                        verts=[g for g in epais["geom"] if isinstance(g, bmesh.types.BMVert)])
    tmp = bpy.data.meshes.new("tmp")
    bord.to_mesh(tmp)
    bord.free()
    bm.from_mesh(tmp)
    bpy.data.meshes.remove(tmp)
    # Calotte creusée au milieu (deux bosses de chaque côté du creux).
    cylindre(bm, (0, 0.045, 0), 0.115, 0.09, r_haut=0.1)
    for s in (-1, 1):
        ellipsoide(bm, (s * 0.045, 0.095, 0), (0.06, 0.04, 0.095))
    placer(bm, POSE_CHAPEAU)


def ruban(bm):
    cylindre(bm, (0, 0.022, 0), 0.118, 0.03, segments=40, r_haut=0.115)
    placer(bm, POSE_CHAPEAU)


visage = zone("visage", "tete", PEAU, tete, faces=1300, voxel=0.004)
zone("cheveux", "tete", CHEVEUX, cheveux, faces=1800, voxel=0.005, lissage=4)
chap = groupe("chapeau_huck", "tete")
zone("chapeau", "tete", CHAPEAU, chapeau, faces=1100, voxel=0.005, lissage=3, parent=chap)
zone("ruban", "tete", RUBAN, ruban, faces=300, fondre=False, trait="trait_fin", parent=chap)

# --- Visage : yeux un peu plus petits que Tom, sourire tranquille, taches de rousseur ---
for s in (-1, 1):
    c = "g" if s < 0 else "d"
    oeil("tete", visage, VISAGE, s, IRIS, taille=1.32, ecart=0.41, hauteur=-0.04)
    detail("sourcil_" + c, "tete", SOURCIL, visage, VISAGE, (s * 0.39, 0.42, -1), (0.02, 0.0042), 0.003,
           angle=s * 8)
    detail("joue_" + c, "tete", JOUES, visage, VISAGE, (s * 0.63, -0.42, -1), (0.02, 0.012), 0.0006)
    for k, (fx, fy) in enumerate(((0.5, -0.25), (0.58, -0.3), (0.46, -0.33), (0.54, -0.2), (0.62, -0.22))):
        detail("rousseur_%s%d" % (c, k), "tete", ROUSSEUR, visage, VISAGE, (s * fx, fy, -1),
               (0.0032, 0.0032), 0.0012)
# Large sourire ouvert (image de gameplay) : bouche sombre, langue rose, lèvre du haut en peau.
# Sourire en coin : la bouche remonte d'un côté (comme sur l'image de gameplay).
detail("bouche", "tete", BOUCHE, visage, VISAGE, (0.07, -0.6, -1), (0.036, 0.018), 0.0016, angle=12)
detail("langue", "tete", (0.93, 0.50, 0.46), visage, VISAGE, (0.06, -0.7, -1), (0.016, 0.007), 0.0026, angle=12)
detail("levre", "tete", PEAU, visage, VISAGE, (0.05, -0.42, -1), (0.055, 0.015), 0.0036, angle=12)
detail("fossette", "tete", BOUCHE, visage, VISAGE, (0.36, -0.5, -1), (0.006, 0.0025), 0.0016, angle=55)

# --- Boutons de la salopette ---
salop = bpy.data.objects["salopette"]
for s in (-1, 1):
    detail("bouton_%d" % s, "corps", BOUTON, salop, (0, 1.0, 0), (s * 0.55, 0.15, -1), (0.009, 0.009), 0.002)

# --- Plis des vêtements ---
PLI_CHEMISE = (0.52, 0.12, 0.10)
PLI_SALOP = (0.40, 0.29, 0.12)
plis("pli_chemise", "corps", "chemise", PLI_CHEMISE, (0, 0.98, 0), [
    ((0.6, 0.5, 1), (0.024, 0.0028), -35), ((-0.6, 0.5, 1), (0.024, 0.0028), 35),
    ((0.75, 0.3, -1), (0.022, 0.0026), 30), ((-0.75, 0.3, -1), (0.022, 0.0026), -30)])
plis("pli_salopette", "corps", "salopette", PLI_SALOP, (0, 0.8, 0), [
    ((0.4, -0.3, -1), (0.03, 0.0026), 25), ((-0.4, -0.3, -1), (0.03, 0.0026), -25),
    ((0.3, 0.2, 1), (0.025, 0.0026), -15), ((-0.3, 0.2, 1), (0.025, 0.0026), 15)])
for cote, s in (("g", -1), ("d", 1)):
    x = s * 0.188
    plis("pli_manche_" + cote, "bras_" + cote, "manche_" + cote, PLI_CHEMISE, (x, 0.98, 0), [
        ((s, 0.3, 0.6), (0.022, 0.0026), 25 * s), ((s, -0.25, -0.5), (0.02, 0.0026), -18 * s)])
    xj = s * 0.092
    plis("pli_cuisse_" + cote, "jambe_" + cote, "salopette_" + cote, PLI_SALOP, (xj, 0.55, 0), [
        ((s * 0.2, 0.25, 1), (0.0028, 0.04), 6 * s), ((-s * 0.2, 0.5, -1), (0.03, 0.0026), -20 * s),
        ((s * 0.5, -0.3, -0.7), (0.0026, 0.035), 5 * s)])
    plis("pli_genou_" + cote, "mollet_" + cote, "salopette_bas_" + cote, PLI_SALOP, (xj, 0.33, 0), [
        ((0, 0.45, 1), (0.026, 0.0026), 10 * s), ((0, 0.5, -1), (0.024, 0.0024), -8 * s)])

exporter()
