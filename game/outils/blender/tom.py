# Tom Sawyer, sculpté par Blender.
#
#   /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup \
#       -P game/outils/blender/tom.py -- game/modeles/tom.glb
#
# Modèle : references/concept/charadesign-imagine.jpg (le design voulu pour le jeu).
#   - garçon élancé, tête plus petite que dans l'ancien modèle, longues jambes ;
#   - grands yeux bruns brillants, large sourire ouvert, joues roses, petit nez ;
#   - cheveux châtain-roux en mèches ondulées (frange sur le front, mèches sur les oreilles) ;
#   - chapeau de paille jaune à large bord, calotte ronde, ruban brun ;
#   - chemise jaune pâle à col ouvert, manches retroussées aux coudes ;
#   - pantalon bleu à la taille, bretelles bleues, retroussé à mi-mollet ; pieds nus.

import math
import os
import random
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from commun import *  # noqa: E402,F403

random.seed(1980)

PEAU = (0.99, 0.84, 0.70)
CHEVEUX = (0.56, 0.30, 0.16)
CHEMISE = (0.97, 0.91, 0.72)
PANTALON = (0.20, 0.31, 0.58)
REVERS = (0.17, 0.27, 0.52)
CHAPEAU = (0.98, 0.80, 0.24)
RUBAN = (0.52, 0.30, 0.17)
JOUES = (0.96, 0.58, 0.55)
IRIS = (0.36, 0.20, 0.10)
BOUCHE = (0.45, 0.12, 0.10)
LANGUE = (0.93, 0.48, 0.45)
SOURCIL = (0.48, 0.22, 0.10)

# Proportions (mètres) : 1,50 m sans chapeau, tête ~ 1/6 de la taille.
PIVOTS = {
    "corps": (0, 0, 0),
    "jambe_g": (-0.092, 0.74, 0), "jambe_d": (0.092, 0.74, 0),
    "bras_g": (-0.188, 1.15, 0), "bras_d": (0.188, 1.15, 0),
    "tete": (0, 1.29, 0),
    # Articulations : le jeu plie les coudes et les genoux.
    "avant_bras_g": (-0.206, 0.925, -0.006), "avant_bras_d": (0.206, 0.925, -0.006),
    "mollet_g": (-0.092, 0.43, -0.005), "mollet_d": (0.092, 0.43, -0.005),
}
VISAGE = (0, 1.37, 0)  # centre du visage (pour poser yeux, bouche...)

commencer(PIVOTS)


# --- Corps ---
def pantalon_haut(bm):
    ellipsoide(bm, (0, 0.84, 0.0), (0.142, 0.12, 0.1))    # bassin (pantalon ample)
    ellipsoide(bm, (0, 0.76, 0.0), (0.148, 0.075, 0.098))
    for s in (-1, 1):
        boudin(bm, (s * 0.09, 0.76, 0), (s * 0.092, 0.7, 0), 0.068, 0.064)
    # Ceinture du pantalon, à la taille.
    cylindre(bm, (0, 0.93, 0.0), 0.128, 0.04, segments=32)


def bretelles(bm):
    # Droites devant, croisées dans le dos, par-dessus les épaules.
    for s in (-1, 1):
        chaine(bm, [(s * 0.065, 0.92, -0.11), (s * 0.072, 1.05, -0.112), (s * 0.088, 1.16, -0.07),
                    (s * 0.095, 1.2, 0.0), (s * 0.088, 1.15, 0.078), (s * 0.04, 1.04, 0.108),
                    (0.0, 0.97, 0.112)], [0.017] * 7)
    chaine(bm, [(0.0, 0.98, 0.11), (0.0, 0.92, 0.112)], [0.018, 0.018])


def chemise(bm):
    ellipsoide(bm, (0, 1.06, 0.005), (0.15, 0.135, 0.1))   # poitrine (chemise ample)
    ellipsoide(bm, (0, 0.96, 0.0), (0.135, 0.085, 0.095))  # ventre (rentré dans le pantalon)
    boudin(bm, (-0.158, 1.145, 0.0), (0.158, 1.145, 0.0), 0.064, 0.064)  # épaules
    # Col ouvert : deux revers qui retombent sur la poitrine.
    for s in (-1, 1):
        ellipsoide(bm, (s * 0.04, 1.165, -0.065), (0.045, 0.03, 0.02), rot_z(-s * 30) @ rot_x(-25))


def peau_cou(bm):
    boudin(bm, (0, 1.17, 0.005), (0, 1.27, 0.01), 0.036, 0.034)
    # L'ouverture du col (en V sur la poitrine).
    boudin(bm, (0, 1.17, -0.04), (0, 1.11, -0.075), 0.03, 0.012)


zone("pantalon", "corps", PANTALON, pantalon_haut, faces=1200)
zone("bretelles", "corps", PANTALON, bretelles, faces=700, voxel=0.004, lissage=3, trait="trait_fin")
zone("chemise", "corps", CHEMISE, chemise, faces=1300, voxel=0.005)
zone("cou", "corps", PEAU, peau_cou, faces=400, voxel=0.004)

# --- Jambes : pantalon retroussé à mi-mollet, mollet nu, pied nu ---
for cote, s in (("g", -1), ("d", 1)):
    x = s * 0.092

    def jambe_pantalon(bm, x=x):  # cuisse (jusqu'au genou)
        boudin(bm, (x, 0.74, 0), (x, 0.43, -0.005), 0.066, 0.06)

    def mollet_pantalon(bm, x=x):  # du genou au revers
        boudin(bm, (x, 0.43, -0.005), (x, 0.29, 0.0), 0.06, 0.064)

    def revers(bm, x=x):
        cylindre(bm, (x, 0.275, 0.0), 0.071, 0.05, r_haut=0.068)

    def jambe_nue(bm, x=x, s=s):
        boudin(bm, (x, 0.3, 0.0), (x, 0.17, 0.005), 0.04, 0.037)   # mollet
        boudin(bm, (x, 0.17, 0.005), (x, 0.055, 0.01), 0.034, 0.026)  # cheville
        ellipsoide(bm, (x + s * 0.004, 0.03, -0.035), (0.038, 0.028, 0.085))  # pied
        ellipsoide(bm, (x + s * 0.002, 0.024, -0.1), (0.034, 0.02, 0.03))     # orteils

    zone("pantalon_" + cote, "jambe_" + cote, PANTALON, jambe_pantalon, faces=450)
    zone("pantalon_bas_" + cote, "mollet_" + cote, PANTALON, mollet_pantalon, faces=300)
    zone("revers_" + cote, "mollet_" + cote, REVERS, revers, faces=250, voxel=0.004)
    zone("jambe_" + cote, "mollet_" + cote, PEAU, jambe_nue, faces=500, voxel=0.004)

# --- Bras : manche retroussée au coude, avant-bras nu, main ---
for cote, s in (("g", -1), ("d", 1)):
    x = s * 0.188

    def manche(bm, x=x, s=s):
        boudin(bm, (x, 1.15, 0), (x + s * 0.015, 0.94, -0.005), 0.068, 0.062)
        # Le rouleau de la manche retroussée (bien épais).
        cylindre(bm, (x + s * 0.016, 0.92, -0.006), 0.07, 0.055, segments=24)

    def avant_bras(bm, x=x, s=s):
        boudin(bm, (x + s * 0.016, 0.93, -0.006), (x + s * 0.02, 0.69, -0.012), 0.042, 0.032)
        ellipsoide(bm, (x + s * 0.021, 0.632, -0.016), (0.033, 0.05, 0.04))         # main
        ellipsoide(bm, (x + s * 0.021, 0.592, -0.022), (0.028, 0.025, 0.034))       # doigts repliés
        boudin(bm, (x + s * 0.01, 0.665, -0.04), (x + s * 0.006, 0.628, -0.052), 0.014, 0.011)  # pouce

    zone("manche_" + cote, "bras_" + cote, CHEMISE, manche, faces=600, voxel=0.005)
    zone("bras_nu_" + cote, "avant_bras_" + cote, PEAU, avant_bras, faces=600, voxel=0.004)


# --- Tête ---
def tete(bm):
    ellipsoide(bm, (0, 1.395, 0.012), (0.117, 0.118, 0.112))   # crâne
    ellipsoide(bm, (0, 1.335, -0.02), (0.108, 0.088, 0.092))   # joues bien rondes
    ellipsoide(bm, (0, 1.28, -0.035), (0.062, 0.036, 0.055))   # menton arrondi
    ellipsoide(bm, (0, 1.352, -0.108), (0.015, 0.016, 0.022))  # petit nez
    for s in (-1, 1):
        ellipsoide(bm, (s * 0.108, 1.365, 0.015), (0.018, 0.03, 0.024))  # oreilles


def cheveux(bm):
    ellipsoide(bm, (0, 1.43, 0.02), (0.118, 0.1, 0.118))
    ellipsoide(bm, (0, 1.385, 0.05), (0.113, 0.1, 0.09))  # arrière

    def meche(points, r0=0.03, r1=0.009):
        n = len(points)
        chaine(bm, points, [r0 + (r1 - r0) * i / (n - 1) for i in range(n)])

    # Mèches ondulées qui dépassent sous le chapeau (côtés et arrière).
    for i in range(22):
        ang = math.radians(-40 + i * (260 / 21)) + random.uniform(-0.06, 0.06)
        dx, dz = math.cos(ang), math.sin(ang)
        y = random.uniform(1.39, 1.46)
        r = 0.105
        l = random.uniform(0.045, 0.075)
        p0 = (dx * r * 0.8, y, 0.02 + dz * r * 0.8)
        p1 = (dx * (r + l * 0.6), y - 0.01, 0.02 + dz * (r + l * 0.6))
        p2 = (dx * (r + l), y + random.uniform(-0.005, 0.03), 0.02 + dz * (r + l))
        meche([p0, p1, p2], random.uniform(0.026, 0.034))
    # Devant les oreilles : mèches qui descendent sur les tempes.
    for s in (-1, 1):
        meche([(s * 0.09, 1.44, -0.05), (s * 0.112, 1.39, -0.045), (s * 0.108, 1.35, -0.035)], 0.026, 0.008)
    # Frange en mèches ondulées, balayée sur le côté, qui laisse voir le front.
    for x0, dx, l in ((-0.075, -0.02, 0.06), (-0.04, -0.01, 0.075), (-0.005, 0.015, 0.07),
                      (0.03, 0.03, 0.068), (0.065, 0.035, 0.055)):
        meche([(x0, 1.49, -0.06), (x0 + dx * 0.5, 1.465, -0.1), (x0 + dx, 1.49 - l, -0.108),
               (x0 + dx * 1.4, 1.495 - l, -0.112)], 0.03, 0.007)


# Chapeau : porté un peu en arrière, large bord ondulé, calotte ronde.
POSE_CHAPEAU = Matrix.Translation(B((0, 1.49, 0.02))) @ rot_x(12)


def chapeau(bm):
    bord = bmesh.new()
    bmesh.ops.create_circle(bord, cap_ends=True, segments=48, radius=0.29)
    bmesh.ops.subdivide_edges(bord, edges=bord.edges[:], cuts=3, use_grid_fill=True)
    bmesh.ops.triangulate(bord, faces=bord.faces[:])
    for v in bord.verts:
        r = v.co.xy.length / 0.29
        a = math.atan2(v.co.y, v.co.x)
        # Bord relevé derrière, un peu tombant devant et sur les côtés, ondulé.
        v.co.z = (-0.022 + 0.03 * max(0.0, -math.sin(a))) * r * r + 0.006 * math.sin(a * 3) * r
    epais = bmesh.ops.extrude_face_region(bord, geom=bord.faces[:])
    bmesh.ops.translate(bord, vec=Vector((0, 0, 0.014)),
                        verts=[g for g in epais["geom"] if isinstance(g, bmesh.types.BMVert)])
    tmp = bpy.data.meshes.new("tmp")
    bord.to_mesh(tmp)
    bord.free()
    bm.from_mesh(tmp)
    bpy.data.meshes.remove(tmp)
    cylindre(bm, (0, 0.045, 0), 0.118, 0.09, r_haut=0.11)
    ellipsoide(bm, (0, 0.09, 0), (0.11, 0.05, 0.11))
    placer(bm, POSE_CHAPEAU)


def ruban(bm):
    cylindre(bm, (0, 0.03, 0), 0.122, 0.048, segments=40, r_haut=0.117)
    placer(bm, POSE_CHAPEAU)


visage = zone("visage", "tete", PEAU, tete, faces=1300, voxel=0.004)
zone("cheveux", "tete", CHEVEUX, cheveux, faces=1600, voxel=0.005, lissage=4)
chap = groupe("chapeau_tom", "tete")
zone("chapeau", "tete", CHAPEAU, chapeau, faces=1100, voxel=0.005, lissage=3, parent=chap)
zone("ruban", "tete", RUBAN, ruban, faces=300, fondre=False, trait="trait_fin", parent=chap)

# --- Visage ---
for s in (-1, 1):
    c = "g" if s < 0 else "d"
    oeil("tete", visage, VISAGE, s, IRIS, taille=1.3, ecart=0.4, hauteur=-0.03)
    detail("sourcil_" + c, "tete", SOURCIL, visage, VISAGE, (s * 0.42, 0.6, -1), (0.023, 0.0045), 0.003,
           angle=s * 9)
    detail("joue_" + c, "tete", JOUES, visage, VISAGE, (s * 0.63, -0.42, -1), (0.022, 0.013), 0.0006)
# Large sourire ouvert : bouche sombre, langue rose, lèvre du haut en peau
# (qui donne la forme en « D » couché du sourire).
detail("bouche", "tete", BOUCHE, visage, VISAGE, (0, -0.62, -1), (0.042, 0.026), 0.0016)
detail("langue", "tete", LANGUE, visage, VISAGE, (0, -0.76, -1), (0.022, 0.011), 0.0026)
detail("levre", "tete", PEAU, visage, VISAGE, (0, -0.4, -1), (0.06, 0.017), 0.0036)

# --- Plis des vêtements (image de gameplay : dos de chemise, manches, pantalon) ---
PLI_CHEMISE = (0.80, 0.70, 0.50)
PLI_PANTALON = (0.11, 0.18, 0.38)
plis("pli_chemise_dos", "corps", "chemise", PLI_CHEMISE, (0, 1.03, 0), [
    ((0.55, 0.45, 1), (0.024, 0.0028), -35), ((-0.55, 0.45, 1), (0.024, 0.0028), 35),
    ((0.35, -0.25, 1), (0.03, 0.0026), -72), ((-0.35, -0.25, 1), (0.03, 0.0026), 72),
    ((0.12, -0.72, 1), (0.03, 0.0024), 4), ((-0.45, -0.62, 1), (0.02, 0.0024), 58),
    ((0.5, -0.6, 1), (0.02, 0.0024), -58)])
plis("pli_chemise_avant", "corps", "chemise", PLI_CHEMISE, (0, 1.03, 0), [
    ((0.5, -0.35, -1), (0.025, 0.0026), 32), ((-0.5, -0.35, -1), (0.025, 0.0026), -32),
    ((0.15, -0.75, -1), (0.03, 0.0024), -4)])
for cote, s in (("g", -1), ("d", 1)):
    x = s * 0.188
    plis("pli_manche_" + cote, "bras_" + cote, "manche_" + cote, PLI_CHEMISE, (x, 1.04, 0), [
        ((s, 0.3, 0.6), (0.022, 0.0026), 25 * s), ((s, -0.25, -0.5), (0.02, 0.0026), -18 * s),
        ((s * 0.5, -0.5, 1), (0.018, 0.0024), 60 * s)])
    xj = s * 0.092
    plis("pli_cuisse_" + cote, "jambe_" + cote, "pantalon_" + cote, PLI_PANTALON, (xj, 0.58, 0), [
        ((s * 0.2, 0.25, 1), (0.0028, 0.04), 6 * s), ((s * 0.35, -0.45, 1), (0.0026, 0.03), -10 * s),
        ((-s * 0.2, 0.6, -1), (0.028, 0.0026), -20 * s), ((s * 0.6, 0.1, -0.6), (0.0026, 0.03), 4 * s)])
    plis("pli_genou_" + cote, "mollet_" + cote, "pantalon_bas_" + cote, PLI_PANTALON, (xj, 0.36, 0), [
        ((0, 0.45, 1), (0.026, 0.0026), 10 * s), ((0, 0.05, 1), (0.02, 0.0024), -12 * s),
        ((0, 0.6, -1), (0.022, 0.0024), 6 * s)])

exporter()
