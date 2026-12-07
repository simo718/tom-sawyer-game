# Le chien de Tom, sculpté par Blender.
#
#   /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup \
#       -P game/outils/blender/chien.py -- game/modeles/chien.glb
#
# Modèle : references/concept/charadesign-imagine.jpg
#   grand chien à poils longs couleur crème (genre berger), poils qui pendent sur les
#   flancs et les pattes, frange qui cache les yeux, longues oreilles poilues,
#   grosse truffe noire, langue rose, queue en panache relevée.

import math
import os
import random
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from commun import *  # noqa: E402,F403

random.seed(7)

POIL = (0.97, 0.96, 0.92)
POIL_OMBRE = (0.90, 0.88, 0.84)
TRUFFE = (0.12, 0.08, 0.08)
LANGUE = (0.93, 0.50, 0.52)

# Le chien regarde vers -Z (comme les personnages).
PIVOTS = {
    "corps": (0, 0, 0),
    "tete": (0, 0.46, -0.25),
    "queue": (0, 0.43, 0.25),
    "patte_ag": (-0.08, 0.27, -0.15), "patte_ad": (0.08, 0.27, -0.15),
    "patte_pg": (-0.08, 0.27, 0.17), "patte_pd": (0.08, 0.27, 0.17),
}

commencer(PIVOTS)


def meche(bm, points, r0, r1):
    n = len(points)
    chaine(bm, points, [r0 + (r1 - r0) * i / (n - 1) for i in range(n)])


# --- Corps : un gros coussin de poils qui pendent sur les flancs ---
def corps(bm):
    ellipsoide(bm, (0, 0.37, 0.0), (0.14, 0.13, 0.25))
    ellipsoide(bm, (0, 0.38, -0.17), (0.13, 0.13, 0.12))  # poitrail
    # Poils qui pendent des flancs et du ventre.
    for i in range(30):
        z = random.uniform(-0.2, 0.22)
        cote = random.choice((-1, 1))
        a = random.uniform(0.2, 1.3)  # 0 = flanc, 1.5 = dessous
        x0 = cote * 0.13 * math.cos(a * 0.8)
        y0 = 0.37 - 0.1 * math.sin(a)
        bas = random.uniform(0.17, 0.23)
        meche(bm, [(x0, y0, z), (x0 * 1.12, (y0 + bas) / 2, z + 0.01), (x0 * 1.1, bas, z + 0.02)],
              random.uniform(0.04, 0.05), random.uniform(0.012, 0.02))
    # Touffes sur le dos.
    for i in range(8):
        z = random.uniform(-0.15, 0.2)
        meche(bm, [(0, 0.48, z), (random.uniform(-0.05, 0.05), 0.51, z + 0.04)], 0.05, 0.02)


def ventre(bm):
    # Poils plus ombrés sous le ventre et derrière les pattes (donnent du relief).
    for z in (-0.06, 0.04, 0.12):
        meche(bm, [(0, 0.27, z), (0, 0.2, z + 0.02), (0, 0.17, z + 0.03)], 0.06, 0.02)


zone("poil", "corps", POIL, corps, faces=2200, voxel=0.007, lissage=4)
zone("ventre", "corps", POIL_OMBRE, ventre, faces=400, voxel=0.007)

# --- Pattes : colonnes de poils jusqu'au sol, pied rond ---
for nom in ("patte_ag", "patte_ad", "patte_pg", "patte_pd"):
    p = PIVOTS[nom]

    def patte(bm, p=p):
        x, y, z = p
        boudin(bm, (x, y, z), (x, 0.06, z - 0.01), 0.06, 0.05)
        ellipsoide(bm, (x, 0.035, z - 0.03), (0.055, 0.035, 0.065))
        for k in range(4):
            a = k * math.pi / 2 + random.uniform(-0.3, 0.3)
            meche(bm, [(x + math.cos(a) * 0.04, y - 0.05, z + math.sin(a) * 0.04),
                       (x + math.cos(a) * 0.06, 0.1, z + math.sin(a) * 0.06)], 0.035, 0.018)

    zone(nom, nom, POIL, patte, faces=500, voxel=0.006)


# --- Tête : crâne rond, museau, frange sur les yeux, longues oreilles ---
def tete(bm):
    ellipsoide(bm, (0, 0.49, -0.3), (0.115, 0.11, 0.11))
    ellipsoide(bm, (0, 0.44, -0.39), (0.07, 0.06, 0.07))   # museau
    # Barbe sous le museau.
    for x in (-0.04, 0.0, 0.04):
        meche(bm, [(x, 0.42, -0.4), (x * 1.3, 0.37, -0.41)], 0.035, 0.015)


def frange(bm):
    # Longs poils qui partent du haut du crâne et retombent devant les yeux.
    for x in (-0.08, -0.045, -0.01, 0.025, 0.06, 0.09):
        meche(bm, [(x * 0.6, 0.59, -0.3), (x, 0.57, -0.38), (x * 1.15, 0.51, -0.43)], 0.04, 0.014)


def oreilles(bm):
    for s in (-1, 1):
        meche(bm, [(s * 0.09, 0.56, -0.28), (s * 0.13, 0.5, -0.27), (s * 0.14, 0.4, -0.26),
                   (s * 0.135, 0.33, -0.25)], 0.045, 0.025)
        meche(bm, [(s * 0.1, 0.54, -0.25), (s * 0.15, 0.45, -0.23), (s * 0.15, 0.36, -0.22)], 0.035, 0.02)


def truffe(bm):
    ellipsoide(bm, (0, 0.455, -0.46), (0.03, 0.022, 0.022))


def gueule(bm):
    # Gueule ouverte (image de gameplay : chien joyeux qui halète).
    ellipsoide(bm, (0.0, 0.405, -0.425), (0.042, 0.022, 0.03), rot_x(-25))


def langue(bm):
    ellipsoide(bm, (0.008, 0.385, -0.44), (0.03, 0.012, 0.045), rot_x(-35))


zone("tete", "tete", POIL, tete, faces=900, voxel=0.006)
zone("frange", "tete", POIL, frange, faces=600, voxel=0.006, lissage=4)
zone("oreilles", "tete", POIL_OMBRE, oreilles, faces=600, voxel=0.006)
zone("truffe", "tete", TRUFFE, truffe, faces=200, voxel=0.003, trait="trait_fin")
zone("gueule", "tete", (0.35, 0.12, 0.12), gueule, faces=200, voxel=0.003, trait="trait_fin")
zone("langue", "tete", LANGUE, langue, faces=250, voxel=0.003, trait="trait_fin")


# --- Queue en panache relevée ---
def queue(bm):
    meche(bm, [(0, 0.43, 0.25), (0, 0.52, 0.31), (0, 0.6, 0.29), (0, 0.63, 0.22)], 0.045, 0.035)
    for k in range(7):
        t = k / 6
        y = 0.47 + 0.15 * t
        z = 0.29 - 0.06 * t * t
        meche(bm, [(0, y, z), (random.uniform(-0.04, 0.04), y + 0.03, z + 0.07)], 0.035, 0.012)


zone("queue", "queue", POIL, queue, faces=600, voxel=0.006)

exporter()
