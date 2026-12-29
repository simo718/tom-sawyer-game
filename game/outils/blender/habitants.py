# Les habitants de la rue principale, sculptés par Blender (15/12/2026).
#
#   blender -b --factory-startup -P game/outils/blender/habitants.py -- game/modeles/habitants [id ...] [--apercu=dossier]
#
# Même méthode et même format que huck.py (commun.py) : zones de couleur fondues, yeux de dessin animé, plis dessinés,
# pièces posées aux pivots d'animation (corps, jambes, bras, tête, avant-bras, mollets) ; le jeu les anime comme Huck.
# Un seul script pour tous : chaque habitant est un dictionnaire (couleurs, coiffure, chapeau, tenue) d'après
# docs/01-bible-serie.md et references/personnages/ (shérif Collins, Pat, Joe Harper, Amy Lawrence, Muff Potter, ...).
# La taille finale (adulte = 1,22 environ, tête réduite) est réglée dans le jeu (habitants_rue.gd : echelle, tete).

import math
import os
import random
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from commun import *  # noqa: E402,F403
import commun  # noqa: E402

FACTEUR = 0.8   # allège tous les maillages (16 000 faces pour Huck, trop pour onze figurants)

NOIR = (0.12, 0.08, 0.07)
JOUES = (0.94, 0.56, 0.50)
BOUCHE = (0.55, 0.22, 0.18)

HABITANTS = {
    # ---------------------------------------------------------------- adultes
    "collins": dict(
        nom="Le shérif Collins", adulte=True, corpulence=1.04, peau=(0.93, 0.74, 0.60), iris=(0.30, 0.22, 0.15),
        cheveux=(0.47, 0.30, 0.19), coiffure="court", moustache=(0.40, 0.26, 0.17), moustache_taille=1.0,
        haut=(0.60, 0.80, 0.74), manches="longues", gilet=(0.09, 0.15, 0.29), etoile=(0.96, 0.80, 0.26),
        cordon=(0.08, 0.07, 0.09), bas=(0.28, 0.25, 0.26), jambes="long", chaussures=(0.17, 0.12, 0.10),
        chapeau="feutre", couleur_chapeau=(0.15, 0.12, 0.11), ruban=(0.07, 0.06, 0.06), humeur="severe", sourcil_epais=2.3, paupieres=0.55),
    "pat": dict(
        nom="Pat, l'adjoint", adulte=True, corpulence=0.86, visage_long=1.18, visage_large=0.9, nez=1.45,
        peau=(0.95, 0.75, 0.61), iris=(0.25, 0.22, 0.20),
        cheveux=(0.58, 0.26, 0.14), coiffure="mi_long", haut=(0.62, 0.55, 0.16), manches="retroussees",
        gilet=(0.36, 0.20, 0.13), etoile=(0.66, 0.86, 0.80), ceinture=(0.34, 0.20, 0.13),
        bas=(0.27, 0.22, 0.17), jambes="long", chaussures=(0.20, 0.14, 0.10), humeur="neutre", sourcil_epais=1.1),
    "boulanger": dict(
        nom="Le boulanger", adulte=True, corpulence=1.22, peau=(0.96, 0.77, 0.64), iris=(0.30, 0.22, 0.15),
        cheveux=(0.62, 0.58, 0.54), coiffure="couronne", haut=(0.82, 0.76, 0.66), manches="retroussees",
        tablier=(0.97, 0.96, 0.93), bas=(0.38, 0.32, 0.28), jambes="long", chaussures=(0.22, 0.16, 0.12),
        humeur="sourire"),
    "epicier": dict(
        nom="L'épicier", adulte=True, corpulence=1.06, peau=(0.95, 0.76, 0.62), iris=(0.28, 0.22, 0.16),
        cheveux=(0.50, 0.42, 0.34), coiffure="court", moustache=(0.38, 0.30, 0.22), moustache_taille=1.45,
        haut=(0.88, 0.84, 0.74), manches="retroussees", tablier=(0.30, 0.52, 0.36), bas=(0.32, 0.28, 0.30),
        jambes="long", chaussures=(0.22, 0.16, 0.12), humeur="sourire"),
    "john_rogers": dict(
        nom="John Rogers", adulte=True, corpulence=1.26, visage_large=1.2, double_menton=True, nez=1.3,
        peau=(0.96, 0.78, 0.64), iris=(0.28, 0.24, 0.20),
        cheveux=(0.10, 0.09, 0.10), coiffure="court", moustache=(0.10, 0.08, 0.09), moustache_taille=1.5,
        haut=(0.55, 0.58, 0.68), manches="retroussees",
        tablier=(0.88, 0.85, 0.78), bretelles=2, bretelles_couleur=(0.25, 0.18, 0.14), bas=(0.30, 0.27, 0.30),
        jambes="long", chaussures=(0.22, 0.16, 0.12), humeur="surpris", sourcil_epais=2.5),
    "muff": dict(
        nom="Muff Potter", adulte=True, corpulence=0.94, visage_long=1.08, peau=(0.94, 0.70, 0.60), iris=(0.22, 0.20, 0.22),
        cheveux=(0.12, 0.12, 0.17), coiffure="boucles", moustache=(0.12, 0.12, 0.17), moustache_taille=1.7,
        nez=1.6, haut=(0.80, 0.70, 0.20), manches="retroussees", bretelles=2, bretelles_couleur=(0.14, 0.14, 0.14),
        foulard=(0.78, 0.20, 0.28), paupieres=True, rides=True,
        bas=(0.28, 0.24, 0.22), jambes="long", chaussures=(0.20, 0.15, 0.12), chapeau="cabosse",
        couleur_chapeau=(0.82, 0.68, 0.14), ruban=(0.50, 0.38, 0.10), humeur="travers", sourcil_epais=1.2),
    # ---------------------------------------------------------------- enfants
    "joe": dict(
        nom="Joe Harper", adulte=False, corpulence=1.0, peau=(0.97, 0.78, 0.64), iris=(0.30, 0.20, 0.14),
        cheveux=(0.30, 0.18, 0.12), coiffure="sous_casquette", haut=(0.93, 0.93, 0.88), manches="retroussees",
        gilet=(0.12, 0.12, 0.14), bas=(0.62, 0.14, 0.14), jambes="culotte", chapeau="casquette",
        couleur_chapeau=(0.20, 0.30, 0.55), humeur="boude", sourcil_epais=1.8, paupieres=0.45),
    "ben": dict(
        nom="Ben Rogers", adulte=False, corpulence=1.28, ventre=1.32, bretelles=2, bretelles_couleur=(0.27, 0.22, 0.22), visage_large=1.22, double_menton=True, peau=(0.99, 0.82, 0.70),
        iris=(0.30, 0.22, 0.14), cheveux=(0.58, 0.28, 0.16), coiffure="court", haut=(0.70, 0.80, 0.68),
        manches="retroussees", bas=(0.42, 0.32, 0.24), jambes="culotte", humeur="ouvert", rousseurs=False),
    "amy": dict(
        nom="Amy Lawrence", adulte=False, corpulence=0.92, peau=(0.98, 0.83, 0.71), iris=(0.22, 0.14, 0.10),
        cheveux=(0.08, 0.07, 0.09), coiffure="carre", haut=(0.93, 0.80, 0.30), manches="courtes",
        col=(0.98, 0.90, 0.60), bas=(0.93, 0.80, 0.30), jambes="robe", chaussures=(0.25, 0.17, 0.14),
        noeud=(0.25, 0.50, 0.78), humeur="doux", rousseurs=True, fille=True),
    # ---------------------------------------------------------------- les enfants du chemin (22/12/2026)
    # D'après l'image de gameplay (couleurs relevées dessus). « leger » : on les voit de loin, moitié moins de faces.
    "fillette": dict(
        nom="La fillette au bonnet", adulte=False, corpulence=0.90, leger=0.6, epaules=0.83, peau=(0.97, 0.78, 0.65), iris=(0.24, 0.15, 0.11),
        cheveux=(0.42, 0.20, 0.13), coiffure="frange", haut=(0.89, 0.49, 0.39), manches="ballon", bas=(0.89, 0.49, 0.39),
        jambes="robe", jupe=(0.27, 0.25), ourlet=(0.66, 0.22, 0.19), taille=(0.74, 0.33, 0.27), chaussures=(0.40, 0.23, 0.18),
        chapeau="bonnet", couleur_chapeau=(0.66, 0.28, 0.23), humeur="gai", fille=True),
    "grande_soeur": dict(
        nom="La grande soeur", adulte=False, corpulence=0.92, leger=0.6, epaules=0.83, peau=(0.97, 0.79, 0.67), iris=(0.24, 0.17, 0.12),
        cheveux=(0.47, 0.27, 0.19), coiffure="releve", haut=(0.36, 0.60, 0.74), manches="ballon", bas=(0.31, 0.54, 0.70),
        jambes="robe", jupe=(0.19, 0.265), tablier_robe=(0.96, 0.93, 0.84), bas_couleur=(0.36, 0.33, 0.31), chaussures=(0.30, 0.19, 0.16),
        chapeau="capeline", couleur_chapeau=(0.90, 0.74, 0.43), ruban=(0.62, 0.42, 0.24), humeur="gai", fille=True),
    "petit": dict(
        nom="Le petit", adulte=False, corpulence=0.98, leger=0.5, epaules=0.83, peau=(0.97, 0.78, 0.65), iris=(0.26, 0.17, 0.12),
        cheveux=(0.42, 0.25, 0.15), coiffure="boucles", haut=(0.66, 0.52, 0.43), manches="retroussees", bas=(0.38, 0.42, 0.52),
        jambes="culotte", bretelles=2, bretelles_couleur=(0.42, 0.28, 0.18), humeur="gai"),
    "petite": dict(
        nom="La petite", adulte=False, corpulence=0.92, leger=0.5, epaules=0.83, peau=(0.98, 0.80, 0.68), iris=(0.28, 0.20, 0.14),
        cheveux=(0.50, 0.33, 0.22), coiffure="lisse", haut=(0.50, 0.56, 0.66), manches="courtes", bas=(0.50, 0.56, 0.66),
        jambes="robe", jupe=(0.30, 0.22), taille=(0.42, 0.46, 0.55), humeur="gai", fille=True),
    # Les gens du port (ép. 3, 5, 7 : on charge et on embarque au débarcadère).
    "debardeur": dict(
        nom="Un débardeur", adulte=True, corpulence=1.14, peau=(0.82, 0.60, 0.45), iris=(0.20, 0.14, 0.10),
        cheveux=(0.16, 0.11, 0.09), coiffure="court", moustache=(0.14, 0.10, 0.08), moustache_taille=1.1,
        haut=(0.66, 0.30, 0.24), manches="retroussees", bretelles=2, bretelles_couleur=(0.22, 0.16, 0.12), bas=(0.34, 0.33, 0.38),
        jambes="long", chaussures=(0.18, 0.12, 0.09), chapeau="casquette", couleur_chapeau=(0.30, 0.28, 0.26), humeur="neutre", sourcil_epais=1.8),
    "monsieur": dict(
        nom="Un voyageur", adulte=True, corpulence=0.96, peau=(0.96, 0.78, 0.65), iris=(0.24, 0.20, 0.18),
        cheveux=(0.55, 0.53, 0.52), coiffure="court", moustache=(0.52, 0.50, 0.50), moustache_taille=1.2,
        haut=(0.22, 0.24, 0.33), manches="longues", gilet=(0.55, 0.42, 0.26), cordon=(0.62, 0.14, 0.14), bas=(0.45, 0.42, 0.38),
        jambes="long", chaussures=(0.14, 0.10, 0.09), chapeau="feutre", couleur_chapeau=(0.18, 0.16, 0.18), ruban=(0.08, 0.07, 0.08), humeur="neutre"),
    "voyageuse": dict(
        nom="Une voyageuse", adulte=True, corpulence=0.94, epaules=0.9, peau=(0.97, 0.80, 0.68), iris=(0.26, 0.18, 0.14),
        cheveux=(0.30, 0.18, 0.12), coiffure="releve", haut=(0.55, 0.24, 0.30), manches="ballon", bas=(0.50, 0.21, 0.27),
        jambes="robe", jupe=(0.14, 0.34), taille=(0.90, 0.84, 0.70), chaussures=(0.20, 0.13, 0.12),
        chapeau="capeline", couleur_chapeau=(0.86, 0.72, 0.50), ruban=(0.45, 0.20, 0.26), humeur="doux", fille=True),
    "dame_bleue": dict(
        nom="Une dame", adulte=True, corpulence=0.98, epaules=0.9, peau=(0.96, 0.78, 0.66), iris=(0.22, 0.26, 0.34),
        cheveux=(0.62, 0.44, 0.22), coiffure="releve", haut=(0.34, 0.52, 0.72), manches="ballon", bas=(0.30, 0.47, 0.68),
        jambes="robe", jupe=(0.14, 0.35), tablier_robe=(0.90, 0.88, 0.80), chaussures=(0.20, 0.13, 0.12),
        chapeau="bonnet", couleur_chapeau=(0.90, 0.88, 0.80), humeur="sourire", fille=True),
    "dame_rose": dict(
        nom="Une dame", adulte=True, corpulence=1.02, epaules=0.9, peau=(0.80, 0.58, 0.44), iris=(0.18, 0.12, 0.08),
        cheveux=(0.10, 0.08, 0.07), coiffure="releve", haut=(0.86, 0.52, 0.58), manches="ballon", bas=(0.80, 0.44, 0.52),
        jambes="robe", jupe=(0.14, 0.36), taille=(0.95, 0.90, 0.82), chaussures=(0.18, 0.11, 0.10),
        chapeau="capeline", couleur_chapeau=(0.95, 0.88, 0.70), ruban=(0.70, 0.22, 0.28), humeur="gai", fille=True),
    "fermier": dict(
        nom="Un fermier", adulte=True, corpulence=1.08, peau=(0.90, 0.69, 0.53), iris=(0.24, 0.18, 0.12),
        cheveux=(0.62, 0.38, 0.18), coiffure="mi_long", haut=(0.50, 0.62, 0.44), manches="retroussees",
        bretelles=2, bretelles_couleur=(0.34, 0.22, 0.14), bas=(0.52, 0.40, 0.26), jambes="long", chaussures=(0.24, 0.16, 0.11),
        chapeau="feutre", couleur_chapeau=(0.82, 0.66, 0.34), ruban=(0.50, 0.32, 0.18), humeur="sourire"),
}


def construire(id_, s):
    w = s.get("corpulence", 1.0)
    ax = 0.188 + 0.14 * (w - 1.0)      # écartement des épaules
    fin = s.get("epaules", 1.0)        # < 1 : épaules étroites et bras fins (petits enfants)
    ax *= fin
    lx = 0.092 + 0.04 * (w - 1.0)      # écartement des hanches
    adulte = s["adulte"]
    PIV = {
        "corps": (0, 0, 0),
        "jambe_g": (-lx, 0.70, 0), "jambe_d": (lx, 0.70, 0),
        "bras_g": (-ax, 1.09, 0), "bras_d": (ax, 1.09, 0),
        "tete": (0, 1.23, 0),
        "avant_bras_g": (-ax - 0.018, 0.865, -0.006), "avant_bras_d": (ax + 0.018, 0.865, -0.006),
        "mollet_g": (-lx, 0.40, -0.005), "mollet_d": (lx, 0.40, -0.005),
    }
    VIS = (0, 1.31, 0)
    commencer(PIV)
    random.seed(sum(ord(c) for c in id_))
    peau = s["peau"]
    haut = s["haut"]
    F = lambda n: max(120, int(n * FACTEUR * s.get("leger", 1.0)))  # noqa: E731
    longues = s.get("manches") == "longues"
    retrousse = s.get("manches") == "retroussees"
    jambes = s.get("jambes", "long")
    robe = jambes == "robe"
    ombre_haut = tuple(max(0.0, c - 0.12) for c in haut)

    # ------------------------------------------------------------ torse
    # « ventre » > 1 : gros ventre qui dépasse (Ben) ; les bretelles suivent.
    v = s.get("ventre", 1.0)
    ronds = [((1.0, 0.005), (0.15 * w, 0.13, 0.1 * w)), ((0.87, -0.030), (0.140 * w * v, 0.135, 0.105 * w * v))]

    def devant(x, y, sens):
        """Surface du torse (z) à la hauteur y : sens -1 = devant, 1 = derrière."""
        zs = [0.06 * sens]
        for (cy, cz), (rx, ry, rz) in ronds:
            d = 1 - (x / rx) ** 2 - ((y - cy) / ry) ** 2
            if d > 0:
                zs.append(cz + sens * rz * d ** 0.5)
        return (max if sens > 0 else min)(zs)

    def chemise(bm):
        ellipsoide(bm, (0, 1.0, 0.005), (0.15 * w, 0.13, 0.1 * w))
        if v > 1:
            ellipsoide(bm, (0, 0.87, -0.030), ronds[1][1])
        ellipsoide(bm, (0, 0.9, 0.0), (0.138 * w, 0.085, 0.096 * w))
        if w > 1.1:  # ventre rond
            ellipsoide(bm, (0, 0.85, -0.035), (0.13 * w, 0.1, 0.095 * w))
        boudin(bm, (-ax + 0.03, 1.085, 0.0), (ax - 0.03, 1.085, 0.0), 0.066 * fin, 0.066 * fin)
        for sg in (-1, 1) if "tablier_robe" not in s else ():  # col ouvert
            ellipsoide(bm, (sg * 0.04, 1.105, -0.065 * w), (0.045, 0.03, 0.02), rot_z(-sg * 30) @ rot_x(-25))

    def peau_cou(bm):
        boudin(bm, (0, 1.11, 0.005), (0, 1.21, 0.01), 0.05 * (1.1 if adulte else 1.0), 0.048)
        boudin(bm, (0, 1.11, -0.04), (0, 1.06, -0.07), 0.028, 0.012)

    zone("chemise", "corps", haut, chemise, faces=F(1200), voxel=0.005)
    zone("cou", "corps", peau, peau_cou, faces=F(400), voxel=0.004)

    # ------------------------------------------------------------ gilet (shérif, Pat, Joe)
    if "gilet" in s:
        def gilet(bm):
            ellipsoide(bm, (0, 1.0, 0.03), (0.157 * w, 0.135, 0.084 * w))        # dos
            for sg in (-1, 1):
                ellipsoide(bm, (sg * 0.108 * w, 1.0, -0.02), (0.058 * w, 0.133, 0.1 * w))  # flancs
                ellipsoide(bm, (sg * 0.088 * w, 0.985, -0.078 * w), (0.056 * w, 0.115, 0.036))  # devant ouvert en V
                chaine(bm, [(sg * 0.075, 1.115, -0.068), (sg * 0.095, 1.132, 0.0), (sg * 0.085, 1.115, 0.065)],
                       [0.026, 0.028, 0.026])
            ellipsoide(bm, (0, 0.86, -0.075 * w), (0.115 * w, 0.075, 0.04))     # bas fermé
            ellipsoide(bm, (0, 0.82, 0.0), (0.15 * w, 0.06, 0.108 * w))
        zone("gilet", "corps", s["gilet"], gilet, faces=F(1300), voxel=0.005)
        if "etoile" in s:
            _etoile(s["etoile"], bpy.data.objects["gilet"], w)
        for sg in (-1, 1):
            detail("bouton_%d" % sg, "corps", (0.78, 0.66, 0.32), bpy.data.objects["gilet"], (0, 0.93, 0),
                   (sg * 0.02, -0.15, -1), (0.008, 0.008), 0.002)

    # ------------------------------------------------------------ tablier
    if "tablier" in s:
        def tablier(bm):
            # Une seule pièce continue : plastron étroit sous le cou, taille, jupe qui s'évase jusqu'aux genoux.
            haut_ = [(1.07, 0.06, 0.1), (1.0, 0.085, 0.1), (0.93, 0.108, 0.104), (0.86, 0.128, 0.108),
                     (0.78, 0.138, 0.108), (0.68, 0.132, 0.088), (0.58, 0.126, 0.082), (0.48, 0.12, 0.08)]
            for k in range(22):
                t = k / 21
                i = min(int(t * (len(haut_) - 1)), len(haut_) - 2)
                f = t * (len(haut_) - 1) - i
                y, demi, dz = (haut_[i][j] + (haut_[i + 1][j] - haut_[i][j]) * f for j in range(3))
                ellipsoide(bm, (0, y, -dz * (1 + (w - 1) * (0.9 if y > 0.78 else 0.35))), (demi * (1 + 0.08 * (w - 1)), 0.05, 0.022))
            ellipsoide(bm, (0, 0.8, 0.0), (0.156 * w, 0.02, 0.112 * w))         # ceinture
            for sg in (-1, 1):   # bretelles du tablier
                chaine(bm, [(sg * 0.055, 1.06, -0.098 * w), (sg * 0.06, 1.115, -0.045), (sg * 0.04, 1.135, 0.03)],
                       [0.011, 0.011, 0.011])
        zone("tablier", "corps", s["tablier"], tablier, faces=F(900), voxel=0.005, trait="trait_fin")
        plis("pli_tablier", "corps", "tablier", tuple(c * 0.86 for c in s["tablier"]), (0, 0.6, 0), [
            ((0.3, -0.1, -1), (0.0026, 0.05), 4), ((-0.3, -0.1, -1), (0.0026, 0.05), -4),
            ((0, 0.45, -1), (0.05, 0.0026), 0)], 0.0015)

    # ------------------------------------------------------------ bretelles (Muff, John Rogers)
    if s.get("bretelles"):
        def bretelles(bm):
            if v > 1:
                for sg in (-1, 1):
                    ys = (0.79, 0.84, 0.89, 0.94, 0.99, 1.04)
                    avant = [(sg * 0.085, y, devant(0.085, y, -1) - 0.004) for y in ys]
                    dos = [(sg * 0.085, y, devant(0.085, y, 1) + 0.004) for y in reversed(ys)]
                    chaine(bm, avant + [(sg * 0.09, 1.1, -0.072), (sg * 0.098, 1.152, 0.0), (sg * 0.09, 1.1, 0.072)] + dos, [0.016] * 15)
                return
            for sg in ((1,) if s["bretelles"] == 1 else (-1, 1)):
                chaine(bm, [(sg * 0.075 * w, 0.82, -0.1 * w), (sg * 0.08 * w, 0.96, -0.108 * w),
                            (sg * 0.09, 1.1, -0.065), (sg * 0.098, 1.14, 0.0), (sg * 0.09, 1.1, 0.065),
                            (sg * 0.08 * w, 0.96, 0.104 * w), (sg * 0.075 * w, 0.82, 0.1 * w)], [0.016] * 7)
        zone("bretelles", "corps", s["bretelles_couleur"], bretelles, faces=F(500), voxel=0.004, trait="trait_fin")

    if "ceinture" in s:
        def ceinture(bm):
            cylindre(bm, (0, 0.795, 0), 0.158 * w, 0.034, r_haut=0.158 * w, segments=36)
            ellipsoide(bm, (0, 0.795, -0.112 * w), (0.026, 0.024, 0.01))
        zone("ceinture", "corps", s["ceinture"], ceinture, faces=F(500), voxel=0.004, trait="trait_fin")
    # ------------------------------------------------------------ cordon noir (shérif) et foulard (Muff)
    if "cordon" in s:
        def cordon(bm):
            chaine(bm, [(-0.012, 1.115, -0.072), (-0.02, 1.07, -0.098), (-0.012, 1.015, -0.108)], [0.007, 0.007, 0.006])
            chaine(bm, [(0.012, 1.115, -0.072), (0.02, 1.07, -0.098), (0.016, 1.03, -0.108)], [0.007, 0.007, 0.006])
            ellipsoide(bm, (0, 1.108, -0.074), (0.014, 0.012, 0.01))
        zone("cordon", "corps", s["cordon"], cordon, faces=F(250), voxel=0.003, trait="trait_fin")
    if "foulard" in s:
        def foulard(bm):
            boudin(bm, (-0.06, 1.12, -0.045), (0.06, 1.12, -0.045), 0.032, 0.032)
            boudin(bm, (-0.06, 1.12, -0.045), (-0.062, 1.12, 0.045), 0.032, 0.032)
            boudin(bm, (0.06, 1.12, -0.045), (0.062, 1.12, 0.045), 0.032, 0.032)
            boudin(bm, (0.0, 1.12, 0.05), (0.0, 1.12, 0.05), 0.032, 0.032)
            ellipsoide(bm, (0, 1.085, -0.075), (0.032, 0.03, 0.022))
            boudin(bm, (-0.015, 1.075, -0.08), (-0.04, 0.99, -0.095), 0.024, 0.012)
            boudin(bm, (0.015, 1.075, -0.08), (0.04, 0.995, -0.092), 0.022, 0.012)
        zone("foulard", "corps", s["foulard"], foulard, faces=F(400), voxel=0.004, trait="trait_fin")
    if "col" in s:   # petit col à volants d'Amy
        def col(bm):
            for k in range(14):
                a = math.tau * k / 14
                ellipsoide(bm, (0.062 * math.cos(a), 1.118, 0.062 * math.sin(a) - 0.005), (0.026, 0.018, 0.026))
        zone("col", "corps", s["col"], col, faces=F(500), voxel=0.004, trait="trait_fin")

    # ------------------------------------------------------------ bassin et jambes
    if robe:
        def jupe(bm):
            bas_, r_ = s.get("jupe", (0.345, 0.265))       # hauteur du bas de la jupe, rayon en bas
            cylindre(bm, (0, (bas_ + 0.775) / 2, 0), r_, 0.775 - bas_, r_haut=0.14, segments=36)
            ellipsoide(bm, (0, 0.78, 0), (0.15, 0.08, 0.11))
        zone("jupe", "corps", s["bas"], jupe, faces=F(1100), voxel=0.006)
        ceinture = bpy.data.objects["jupe"]
        plis("pli_jupe", "corps", "jupe", tuple(c * 0.82 for c in s["bas"]), (0, 0.55, 0), [
            ((sx * 0.5, -0.1, -1), (0.0028, 0.07), sx * 6) for sx in (-1, 0, 1)] + [
            ((sx * 0.9, -0.1, 0.6), (0.0028, 0.07), sx * 4) for sx in (-1, 1)], 0.0015)
        del ceinture
        bas_, r_ = s.get("jupe", (0.345, 0.265))
        rayon = lambda y: 0.14 + (r_ - 0.14) * (0.775 - y) / (0.775 - bas_)  # noqa: E731
        if "ourlet" in s:
            zone("ourlet", "corps", s["ourlet"],
                 lambda bm: cylindre(bm, (0, bas_ + 0.028, 0), rayon(bas_) + 0.006, 0.07, r_haut=rayon(bas_ + 0.063) + 0.006, segments=36),
                 faces=F(300), voxel=0.006, trait="trait_fin")
        if "taille" in s:
            zone("taille", "corps", s["taille"], lambda bm: cylindre(bm, (0, 0.80, 0), 0.146, 0.03, r_haut=0.142, segments=36),
                 faces=F(200), voxel=0.005, trait="trait_fin")
        if "tablier_robe" in s:
            # Tablier de robe : une coque qui suit le cône de la jupe (celui des adultes, plat, serait noyé dedans), et la bavette.
            def tablier_robe(bm):
                ys = [0.80 - (0.80 - bas_ - 0.075) * i / 10 for i in range(11)]
                grille = {}
                for i, y in enumerate(ys):
                    for j in range(17):
                        a = math.radians(-68 + 8.5 * j)
                        for k, dr in enumerate((-0.004, 0.012)):
                            q = rayon(min(y, 0.775)) + dr
                            grille[i, j, k] = bm.verts.new(B((math.sin(a) * q, y, -math.cos(a) * q)))
                g_ = lambda *c: bm.faces.new([grille[q] for q in c])  # noqa: E731
                for i in range(10):
                    for j in range(16):
                        g_((i, j, 1), (i + 1, j, 1), (i + 1, j + 1, 1), (i, j + 1, 1))
                        g_((i, j + 1, 0), (i + 1, j + 1, 0), (i + 1, j, 0), (i, j, 0))
                    g_((i, 0, 0), (i + 1, 0, 0), (i + 1, 0, 1), (i, 0, 1))
                    g_((i, 16, 1), (i + 1, 16, 1), (i + 1, 16, 0), (i, 16, 0))
                for j in range(16):
                    g_((0, j, 0), (0, j, 1), (0, j + 1, 1), (0, j + 1, 0))
                    g_((10, j, 1), (10, j, 0), (10, j + 1, 0), (10, j + 1, 1))
                cylindre(bm, (0, 0.80, 0), 0.151, 0.03, r_haut=0.147, segments=36)   # ceinture
                for i in range(27):
                    q = i / 26
                    ellipsoide(bm, (0, 0.80 + 0.26 * q, -0.106 + 0.02 * q * q), (0.088 - 0.012 * q, 0.03, 0.02))
                for sg in (-1, 1):
                    chaine(bm, [(sg * 0.065, 1.05, -0.090), (sg * 0.078, 1.13, -0.045), (sg * 0.075, 1.15, 0.01), (sg * 0.06, 1.08, 0.085),
                                (sg * 0.03, 0.80, 0.135)], [0.017] * 5)
            zone("tablier", "corps", s["tablier_robe"], tablier_robe, faces=F(1300), voxel=0.005, trait="trait_fin")
            plis("pli_tablier", "corps", "tablier", tuple(c * 0.86 for c in s["tablier_robe"]), (0, 0.6, 0), [
                ((sx * 0.4, -0.25, -1), (0.0028, 0.07), -sx * 7) for sx in (-1, 0, 1)], 0.0015)
    else:
        def bassin(bm):
            ellipsoide(bm, (0, 0.78, 0.0), (0.148 * w, 0.12, 0.105 * w))
            ellipsoide(bm, (0, 0.71, 0.0), (0.152 * w, 0.075, 0.1 * w))
            for sg in (-1, 1):
                boudin(bm, (sg * lx, 0.72, 0), (sg * lx, 0.66, 0), 0.076, 0.072)
        zone("bassin", "corps", s["bas"], bassin, faces=F(900), voxel=0.005)

    for cote, sg in (("g", -1), ("d", 1)):
        x = sg * lx
        if robe:
            zone("cuisse_" + cote, "jambe_" + cote, s.get("bas_couleur", peau), lambda bm, x=x: boudin(bm, (x, 0.70, 0), (x, 0.40, -0.005), 0.05, 0.04),
                 faces=F(250), voxel=0.004)

            def mollet_nu(bm, x=x):
                boudin(bm, (x, 0.40, -0.005), (x, 0.16, 0.005), 0.038, 0.032)
                boudin(bm, (x, 0.16, 0.005), (x, 0.07, 0.01), 0.03, 0.026)
            zone("mollet_nu_" + cote, "mollet_" + cote, s.get("bas_couleur", peau), mollet_nu, faces=F(300), voxel=0.004)
        elif jambes == "long":
            zone("cuisse_" + cote, "jambe_" + cote, s["bas"],
                 lambda bm, x=x: boudin(bm, (x, 0.70, 0), (x, 0.40, -0.005), 0.078 * (1 + 0.1 * (w - 1)), 0.07), faces=F(450))

            def bas_long(bm, x=x):
                boudin(bm, (x, 0.40, -0.005), (x, 0.10, 0.005), 0.07, 0.058)
                cylindre(bm, (x, 0.095, 0.005), 0.062, 0.03, r_haut=0.06)
            zone("pantalon_bas_" + cote, "mollet_" + cote, s["bas"], bas_long, faces=F(450), voxel=0.005)
        else:   # culotte à revers, mollets nus (Joe, Ben)
            zone("cuisse_" + cote, "jambe_" + cote, s["bas"],
                 lambda bm, x=x: boudin(bm, (x, 0.70, 0), (x, 0.40, -0.005), 0.074, 0.068), faces=F(450))
            zone("culotte_bas_" + cote, "mollet_" + cote, s["bas"],
                 lambda bm, x=x: boudin(bm, (x, 0.40, -0.005), (x, 0.26, 0.0), 0.068, 0.072), faces=F(300))
            zone("revers_" + cote, "mollet_" + cote, tuple(max(0, c - 0.06) for c in s["bas"]),
                 lambda bm, x=x: cylindre(bm, (x, 0.24, 0.0), 0.08, 0.058, r_haut=0.077), faces=F(300), voxel=0.004)

            def jambe_nue(bm, x=x, sg=sg):
                boudin(bm, (x, 0.27, 0.0), (x, 0.16, 0.005), 0.041, 0.037)
                boudin(bm, (x, 0.16, 0.005), (x, 0.055, 0.01), 0.034, 0.027)
            zone("jambe_nue_" + cote, "mollet_" + cote, peau, jambe_nue, faces=F(400), voxel=0.004)
        # Pieds : chaussures (adultes, Amy) ou pieds nus.
        if "chaussures" in s:
            def chaussure(bm, x=x, sg=sg):
                ellipsoide(bm, (x + sg * 0.003, 0.04, -0.04), (0.046, 0.04, 0.106))
                ellipsoide(bm, (x + sg * 0.002, 0.05, -0.1), (0.042, 0.034, 0.05))
                ellipsoide(bm, (x, 0.075, 0.01), (0.05, 0.05, 0.06))
            zone("chaussure_" + cote, "mollet_" + cote, s["chaussures"], chaussure, faces=F(500), voxel=0.004)
        else:
            def pied(bm, x=x, sg=sg):
                ellipsoide(bm, (x + sg * 0.004, 0.03, -0.035), (0.039, 0.028, 0.085))
                ellipsoide(bm, (x + sg * 0.002, 0.024, -0.1), (0.035, 0.02, 0.03))
            zone("pied_" + cote, "mollet_" + cote, peau, pied, faces=F(400), voxel=0.004)
        if jambes == "long":
            plis("pli_genou_" + cote, "mollet_" + cote, "pantalon_bas_" + cote, tuple(max(0, c - 0.1) for c in s["bas"]),
                 (x, 0.33, 0), [((0, 0.45, 1), (0.026, 0.0026), 10 * sg), ((0, 0.5, -1), (0.024, 0.0024), -8 * sg),
                                ((0, -0.2, -1), (0.024, 0.0024), 6 * sg)])

    # ------------------------------------------------------------ bras
    def doigts(bm, x, sg):
        """Main entrouverte : paume plate, quatre doigts un peu repliés, pouce vers l'avant."""
        cx = x + sg * 0.021
        ellipsoide(bm, (cx, 0.594, -0.016), (0.022, 0.036, 0.036))
        for k, (dz, long) in enumerate(((-0.042, 0.050), (-0.022, 0.058), (-0.002, 0.055), (0.016, 0.044))):
            y0 = 0.578 + 0.004 * abs(k - 1.5)
            chaine(bm, [(cx, y0, dz), (cx + sg * 0.004, y0 - long * 0.55, dz - 0.002), (cx - sg * 0.006, y0 - long, dz - 0.004)],
                   [0.0105, 0.0100, 0.0082])
        chaine(bm, [(cx - sg * 0.004, 0.612, -0.040), (cx - sg * 0.010, 0.585, -0.060), (cx - sg * 0.012, 0.562, -0.064)], [0.013, 0.0115, 0.009])

    for cote, sg in (("g", -1), ("d", 1)):
        x = sg * ax
        if longues:
            def manche(bm, x=x, sg=sg):
                boudin(bm, (x, 1.09, 0), (x + sg * 0.015, 0.875, -0.005), 0.069, 0.063)
            zone("manche_" + cote, "bras_" + cote, haut, manche, faces=F(500), voxel=0.005)

            def avant_bras_manche(bm, x=x, sg=sg):
                boudin(bm, (x + sg * 0.016, 0.87, -0.006), (x + sg * 0.02, 0.63, -0.012), 0.058, 0.044)
                cylindre(bm, (x + sg * 0.02, 0.625, -0.012), 0.047, 0.04, r_haut=0.045)
            zone("avant_bras_manche_" + cote, "avant_bras_" + cote, haut, avant_bras_manche, faces=F(450), voxel=0.005)

            zone("main_" + cote, "avant_bras_" + cote, peau, lambda bm, x=x, sg=sg: doigts(bm, x, sg), faces=max(900, F(900)), voxel=0.0028, lissage=2)
        else:
            court = s.get("manches") in ("courtes", "ballon")
            ballon = s.get("manches") == "ballon"

            def manche(bm, x=x, sg=sg, court=court):
                if ballon:
                    ellipsoide(bm, (x + sg * 0.012, 1.055, 0), (0.076, 0.080, 0.076))
                    cylindre(bm, (x + sg * 0.012, 0.970, -0.002), 0.050, 0.03, segments=24)
                elif court:
                    boudin(bm, (x, 1.09, 0), (x + sg * 0.01, 0.96, -0.003), 0.066 * fin, 0.064 * fin)
                else:
                    boudin(bm, (x, 1.09, 0), (x + sg * 0.015, 0.875, -0.005), 0.069 * fin, 0.063 * fin)
                    cylindre(bm, (x + sg * 0.016, 0.86, -0.006), 0.071 * fin, 0.055, segments=24)
            zone("manche_" + cote, "bras_" + cote, haut, manche, faces=F(600), voxel=0.005)

            def avant_bras(bm, x=x, sg=sg, court=court):
                top = 0.87
                boudin(bm, (x + sg * 0.016, top, -0.006), (x + sg * 0.02, 0.64, -0.012), 0.04 * (0.5 + 0.5 * fin), 0.026)
            zone("bras_nu_" + cote, "avant_bras_" + cote, peau, avant_bras, faces=F(350), voxel=0.004)
            zone("main_" + cote, "avant_bras_" + cote, peau, lambda bm, x=x, sg=sg: doigts(bm, x, sg), faces=max(900, F(900)), voxel=0.0028, lissage=2)
            if court:   # entre la manche et le coude : ce morceau suit le bras (attaché à l'avant-bras, il reculait quand le coude plie)
                zone("bras_haut_nu_" + cote, "bras_" + cote, peau,
                     lambda bm, x=x, sg=sg: boudin(bm, (x + sg * 0.012, 0.97, -0.004), (x + sg * 0.016, 0.868, -0.006), 0.041 * (0.5 + 0.5 * fin), 0.0402 * (0.5 + 0.5 * fin)),
                     faces=F(250), voxel=0.004)
        plis("pli_manche_" + cote, "bras_" + cote, "manche_" + cote, ombre_haut, (x, 0.98, 0), [
            ((sg, 0.3, 0.6), (0.022, 0.0026), 25 * sg), ((sg, -0.25, -0.5), (0.02, 0.0026), -18 * sg)])

    # ------------------------------------------------------------ tête
    jaw = 1.12 if adulte and not s.get("fille") else 1.0
    nez = s.get("nez", 1.25 if adulte else 1.0)

    lg = s.get("visage_large", 1.0)
    lo = s.get("visage_long", 1.0)

    def tete(bm):
        ellipsoide(bm, (0, 1.335, 0.012), (0.117 * lg, 0.118, 0.112))
        ellipsoide(bm, (0, 1.275 - 0.012 * (lo - 1) * 4, -0.02), (0.108 * jaw * lg, 0.088 * lo, 0.092))
        ellipsoide(bm, (0, 1.22 - 0.03 * (lo - 1) * 2, -0.035), (0.062 * jaw * lg, 0.036 * (1.15 if adulte else 1) * lo, 0.055))
        ellipsoide(bm, (0, 1.292, -0.108), (0.016 * nez, 0.016 * nez, 0.02 * nez))
        for sg in (-1, 1):
            if s.get("chapeau") != "bonnet":   # sous un bonnet, les oreilles perceraient le tissu
                ellipsoide(bm, (sg * 0.11 * lg, 1.305, 0.015), (0.018, 0.03, 0.024))
            if s.get("double_menton") or lg > 1.1:   # joues pleines
                ellipsoide(bm, (sg * 0.06 * lg, 1.26, -0.03), (0.05 * lg, 0.06, 0.06))
        if s.get("double_menton"):
            ellipsoide(bm, (0, 1.19, -0.02), (0.06 * lg, 0.04, 0.06))

    visage = zone("visage", "tete", peau, tete, faces=F(1300), voxel=0.004)

    # cheveux ------------------------------------------------------
    ch = s["cheveux"]
    style = s.get("coiffure", "court")
    base_c = lambda bm: (ellipsoide(bm, (0, 1.37, 0.02), (0.123, 0.105, 0.122)),  # noqa: E731
                         ellipsoide(bm, (0, 1.31, 0.05), (0.12, 0.11, 0.1)))

    def meche(bm, pts, r0=0.03, r1=0.008):
        n = len(pts)
        chaine(bm, pts, [r0 + (r1 - r0) * i / (n - 1) for i in range(n)])

    def cheveux(bm):
        if style == "couronne":   # presque chauve : couronne autour des oreilles et de la nuque
            ellipsoide(bm, (0, 1.31, 0.065), (0.121, 0.07, 0.1))
            for sg in (-1, 1):
                ellipsoide(bm, (sg * 0.105, 1.335, 0.0), (0.022, 0.05, 0.06))
                ellipsoide(bm, (sg * 0.06, 1.425, 0.05), (0.05, 0.02, 0.06))
            return
        if style == "sous_casquette":   # Joe : seulement les boucles qui dépassent sous la casquette
            for sg in (-1, 1):
                for yy, zz in ((1.31, 0.0), (1.27, -0.02), (1.3, 0.06)):
                    ellipsoide(bm, (sg * 0.112, yy, zz), (0.026, 0.03, 0.034))
            for k in range(7):
                a_ = math.radians(-60 + k * 20)
                ellipsoide(bm, (math.sin(a_) * 0.105, 1.30, 0.09 + 0.02 * math.cos(a_)), (0.034, 0.04, 0.03))
            return
        if style == "frange":   # sous un bonnet : seulement le devant et deux mèches le long des joues
            for sg in (-1, 1):   # deux bandeaux lisses, raie au milieu, juste sous le bord du bonnet
                chaine(bm, [(sg * 0.004, 1.424, -0.088), (sg * 0.045, 1.408, -0.093), (sg * 0.088, 1.368, -0.070), (sg * 0.106, 1.325, -0.045)],
                       [0.022, 0.024, 0.022, 0.012])
            for sg in (-1, 1):
                meche(bm, [(sg * 0.095, 1.39, -0.055), (sg * 0.108, 1.31, -0.05), (sg * 0.10, 1.24, -0.045)], 0.024, 0.012)
            return
        base_c(bm)
        if style == "lisse":   # cheveux lisses jusqu'à la mâchoire, frange nette (tient sous un chapeau)
            ellipsoide(bm, (0, 1.30, 0.05), (0.127, 0.115, 0.105))
            ellipsoide(bm, (0, 1.41, -0.055), (0.10, 0.032, 0.055))
            for x0 in (-0.08, -0.048, -0.016, 0.016, 0.048, 0.08):
                meche(bm, [(x0 * 0.9, 1.42, -0.07), (x0, 1.40, -0.104), (x0 * 1.06, 1.368 + 0.1 * abs(x0) * 0.4, -0.112)], 0.024, 0.011)
            for sg in (-1, 1):
                for z_ in (-0.045, -0.01, 0.03):
                    meche(bm, [(sg * 0.098, 1.39, z_), (sg * 0.118, 1.30, z_), (sg * 0.112, 1.205, z_ + 0.01)], 0.028, 0.015)
            for a_ in range(-50, 51, 20):
                q = math.radians(a_)
                meche(bm, [(math.sin(q) * 0.11, 1.32, 0.05 + math.cos(q) * 0.09), (math.sin(q) * 0.115, 1.20, 0.045 + math.cos(q) * 0.085)], 0.034, 0.018)
            return
        if style == "releve":   # cheveux relevés sous le chapeau : bandeaux gonflés, chignon bas sur la nuque (grande soeur)
            ellipsoide(bm, (0, 1.33, 0.055), (0.122, 0.095, 0.092))
            for sg in (-1, 1):
                meche(bm, [(sg * 0.015, 1.425, -0.078), (sg * 0.055, 1.405, -0.100), (sg * 0.098, 1.372, -0.070), (sg * 0.116, 1.345, -0.015)], 0.026, 0.026)
                meche(bm, [(sg * 0.104, 1.36, -0.058), (sg * 0.112, 1.315, -0.052), (sg * 0.106, 1.275, -0.050)], 0.013, 0.005)
            ellipsoide(bm, (0, 1.285, 0.150), (0.058, 0.052, 0.050))
            return
        if style == "mi_long":   # Pat : cheveux auburn jusqu'à la mâchoire, raie sur le côté
            for i in range(20):
                ang = math.radians(-30 + i * (240 / 19)) + random.uniform(-0.04, 0.04)
                dx, dz = math.cos(ang), math.sin(ang)
                r = 0.114
                bas = random.uniform(1.2, 1.25)
                meche(bm, [(dx * r, 1.4, 0.025 + dz * r), (dx * (r + 0.016), 1.3, 0.025 + dz * (r + 0.018)),
                           (dx * (r + 0.026), bas, 0.025 + dz * (r + 0.028))], random.uniform(0.026, 0.032), 0.01)
            for x0, dx, ln in ((-0.09, -0.03, 0.07), (-0.05, 0.02, 0.085), (-0.01, 0.03, 0.08), (0.03, 0.04, 0.09),
                               (0.07, 0.03, 0.08), (0.1, 0.02, 0.06)):
                meche(bm, [(x0, 1.44, -0.05), (x0 + dx * 0.5, 1.425, -0.095), (x0 + dx, 1.44 - ln, -0.108)], 0.028, 0.008)
            return
        if style == "court":
            for sg in (-1, 1):  # pattes
                ellipsoide(bm, (sg * 0.108, 1.29, -0.01), (0.017, 0.045, 0.032))
            for x0, dx, ln in ((-0.08, 0.03, 0.04), (-0.04, 0.02, 0.05), (0.0, -0.02, 0.045), (0.04, 0.03, 0.05),
                               (0.075, 0.02, 0.04)):
                meche(bm, [(x0, 1.44, -0.05), (x0 + dx * 0.4, 1.43, -0.09), (x0 + dx, 1.44 - ln * 0.6, -0.1)], 0.028, 0.008)
            ellipsoide(bm, (0, 1.27, 0.1), (0.1, 0.07, 0.05))
        elif style == "boucles":
            for k in range(46):
                a = random.uniform(0, math.tau)
                b = random.uniform(-0.15, 1.2)
                r = 0.118
                p = (math.cos(a) * math.cos(b) * r, 1.335 + math.sin(b) * r, 0.015 + math.sin(a) * math.cos(b) * r)
                if p[2] < -0.07 and p[1] < 1.4:
                    continue   # pas devant le visage
                ellipsoide(bm, p, (0.034, 0.032, 0.034))
            for sg in (-1, 1):
                for yy in (1.3, 1.26):
                    ellipsoide(bm, (sg * 0.112, yy, 0.0), (0.026, 0.03, 0.034))
            ellipsoide(bm, (0, 1.25, 0.1), (0.1, 0.07, 0.05))
        elif style == "carre":    # frange et coupe au carré (Amy), queue de cheval derrière
            ellipsoide(bm, (0, 1.315, 0.05), (0.128, 0.125, 0.122))
            for sg in (-1, 1):
                ellipsoide(bm, (sg * 0.114, 1.29, 0.01), (0.02, 0.055, 0.065))
            ellipsoide(bm, (0, 1.41, -0.085), (0.1, 0.03, 0.04), rot_x(-10))   # frange
            for x0 in (-0.07, -0.035, 0.0, 0.035, 0.07):
                meche(bm, [(x0, 1.43, -0.07), (x0, 1.405, -0.11), (x0 * 1.05, 1.375, -0.118)], 0.024, 0.012)
            meche(bm, [(0, 1.38, 0.1), (0, 1.36, 0.17), (0, 1.26, 0.215), (0, 1.14, 0.22), (0, 1.04, 0.2)], 0.04, 0.012)

    zone("cheveux", "tete", ch, cheveux, faces=F(1800), voxel=0.005, lissage=4)
    if style == "carre":
        def noeud(bm):
            for sg in (-1, 1):
                ellipsoide(bm, (sg * 0.05, 1.445, -0.02), (0.05, 0.03, 0.04), rot_y(sg * 25))
            ellipsoide(bm, (0, 1.445, -0.02), (0.02, 0.02, 0.02))
        zone("noeud", "tete", s["noeud"], noeud, faces=F(300), voxel=0.003, trait="trait_fin")

    # chapeau ------------------------------------------------------
    hat = s.get("chapeau")
    if hat:
        g = groupe("chapeau_" + id_, "tete")
        if hat == "bonnet":       # béguin rond qui couvre la nuque et encadre le visage (fillette de l'image)
            def chapeau(bm):
                ellipsoide(bm, (0, 1.375, 0.036), (0.138, 0.122, 0.122))
                ellipsoide(bm, (0, 1.29, 0.055), (0.132, 0.12, 0.105))
                ellipsoide(bm, (0, 1.185, 0.055), (0.10, 0.075, 0.075))
                pts = [(math.cos(math.radians(a_)) * 0.124, 1.325 + math.sin(math.radians(a_)) * 0.124, -0.048 - 0.022 * math.sin(math.radians(a_)))
                       for a_ in range(-50, 231, 20)]
                chaine(bm, pts, [0.027] * len(pts))          # bourrelet autour du visage
            zone("chapeau", "tete", s["couleur_chapeau"], chapeau, faces=F(1200), voxel=0.005, lissage=5, parent=g)
        elif hat == "capeline":   # chapeau de paille : large bord un peu tombant, calotte ronde
            pose = Matrix.Translation(B((0, 1.425, 0.02))) @ rot_x(5)

            def chapeau(bm):
                for k_ in range(9):
                    q = k_ / 8
                    cylindre(bm, (0, 0.004 - 0.030 * q * q, 0), 0.115 + 0.095 * q, 0.016, segments=40)
                ellipsoide(bm, (0, 0.015, 0), (0.121, 0.092, 0.121))
                placer(bm, pose)

            def ruban_c(bm):
                cylindre(bm, (0, 0.024, 0), 0.124, 0.03, segments=40, r_haut=0.119)
                placer(bm, pose)
            zone("chapeau", "tete", s["couleur_chapeau"], chapeau, faces=F(1200), voxel=0.005, lissage=5, parent=g)
            zone("ruban_chapeau", "tete", s["ruban"], ruban_c, faces=F(300), fondre=False, trait="trait_fin", parent=g)
        elif hat == "cabosse":      # bord mou (comme Huck)
            pose = Matrix.Translation(B((0, 1.435, 0.015))) @ rot_x(6) @ rot_z(-4)

            def chapeau(bm):
                bord = bmesh.new()
                bmesh.ops.create_circle(bord, cap_ends=True, segments=48, radius=0.25)
                bmesh.ops.subdivide_edges(bord, edges=bord.edges[:], cuts=3, use_grid_fill=True)
                bmesh.ops.triangulate(bord, faces=bord.faces[:])
                for v in bord.verts:
                    r = v.co.xy.length / 0.25
                    a = math.atan2(v.co.y, v.co.x)
                    v.co.z = (-0.04 + 0.02 * max(0.0, -math.sin(a))) * r * r + 0.012 * math.sin(a * 2 + 1) * r
                epais = bmesh.ops.extrude_face_region(bord, geom=bord.faces[:])
                bmesh.ops.translate(bord, vec=Vector((0, 0, 0.014)),
                                    verts=[g_ for g_ in epais["geom"] if isinstance(g_, bmesh.types.BMVert)])
                tmp = bpy.data.meshes.new("tmp")
                bord.to_mesh(tmp)
                bord.free()
                bm.from_mesh(tmp)
                bpy.data.meshes.remove(tmp)
                cylindre(bm, (0, 0.05, 0), 0.118, 0.1, r_haut=0.104)
                for sg in (-1, 1):
                    ellipsoide(bm, (sg * 0.045, 0.1, 0), (0.06, 0.04, 0.098))
                placer(bm, pose)

            def ruban_c(bm):
                cylindre(bm, (0, 0.024, 0), 0.121, 0.032, segments=40, r_haut=0.118)
                placer(bm, pose)
            zone("chapeau", "tete", s["couleur_chapeau"], chapeau, faces=F(1100), voxel=0.005, lissage=3, parent=g)
            zone("ruban_chapeau", "tete", s["ruban"], ruban_c, faces=F(300), fondre=False, trait="trait_fin", parent=g)
        elif hat == "feutre":     # chapeau de shérif : bord plat relevé sur les côtés, calotte pincée
            pose = Matrix.Translation(B((0, 1.405, 0.01))) @ rot_x(2)

            def chapeau(bm):
                bord = bmesh.new()
                bmesh.ops.create_circle(bord, cap_ends=True, segments=48, radius=0.235)
                bmesh.ops.subdivide_edges(bord, edges=bord.edges[:], cuts=3, use_grid_fill=True)
                bmesh.ops.triangulate(bord, faces=bord.faces[:])
                for v in bord.verts:
                    r = v.co.xy.length / 0.235
                    a = math.atan2(v.co.y, v.co.x)
                    v.co.z = 0.03 * (r ** 3) * abs(math.cos(a)) - 0.008 * r
                epais = bmesh.ops.extrude_face_region(bord, geom=bord.faces[:])
                bmesh.ops.translate(bord, vec=Vector((0, 0, 0.012)),
                                    verts=[g_ for g_ in epais["geom"] if isinstance(g_, bmesh.types.BMVert)])
                tmp = bpy.data.meshes.new("tmp")
                bord.to_mesh(tmp)
                bord.free()
                bm.from_mesh(tmp)
                bpy.data.meshes.remove(tmp)
                cylindre(bm, (0, 0.06, 0), 0.118, 0.12, r_haut=0.1)
                ellipsoide(bm, (0, 0.12, 0), (0.1, 0.03, 0.115))
                for sg in (-1, 1):   # creux de la calotte
                    ellipsoide(bm, (sg * 0.05, 0.14, 0), (0.05, 0.026, 0.1))
                placer(bm, pose)

            def ruban_c(bm):
                cylindre(bm, (0, 0.035, 0), 0.121, 0.04, segments=40, r_haut=0.119)
                placer(bm, pose)
            zone("chapeau", "tete", s["couleur_chapeau"], chapeau, faces=F(1100), voxel=0.005, lissage=3, parent=g)
            zone("ruban_chapeau", "tete", s["ruban"], ruban_c, faces=F(300), fondre=False, trait="trait_fin", parent=g)
        elif hat == "casquette":
            def chapeau(bm):
                ellipsoide(bm, (0, 1.405, 0.012), (0.131, 0.088, 0.128))
                ellipsoide(bm, (0, 1.378, -0.13), (0.082, 0.009, 0.07), rot_x(-14))   # visière
                ellipsoide(bm, (0, 1.49, 0.012), (0.014, 0.01, 0.014))
            zone("chapeau", "tete", s["couleur_chapeau"], chapeau, faces=F(900), voxel=0.004, lissage=3, parent=g)
            if "ruban" in s:
                zone("ruban_chapeau", "tete", s["ruban"],
                     lambda bm: cylindre(bm, (0, 1.385, 0.012), 0.131, 0.03, r_haut=0.129, segments=36),
                     faces=F(300), fondre=False, trait="trait_fin", parent=g)

    if "lunettes" in s:   # essai du 15/12 : le fil fin sort granuleux après le remaillage, donc inutilisé
        def lunettes(bm):
            for sg in (-1, 1):
                pts = [(sg * 0.05 + 0.034 * math.cos(a_), 1.303 + 0.034 * math.sin(a_), -0.131) for a_ in
                       [math.tau * k / 20 for k in range(21)]]
                chaine(bm, pts, [0.0058] * len(pts))
            chaine(bm, [(-0.016, 1.31, -0.131), (0, 1.318, -0.134), (0.016, 1.31, -0.131)], [0.0052] * 3)
            for sg in (-1, 1):
                chaine(bm, [(sg * 0.084, 1.31, -0.12), (sg * 0.112, 1.31, -0.05), (sg * 0.118, 1.31, 0.0)], [0.0052] * 3)
        zone("lunettes", "tete", s["lunettes"], lunettes, faces=F(700), voxel=0.0035, lissage=5, fondre=False, trait="trait_fin")

    # moustache ----------------------------------------------------
    if "moustache" in s:
        t = s.get("moustache_taille", 1.0)

        def moustache(bm):
            for sg in (-1, 1):
                chaine(bm, [(sg * 0.004, 1.266, -0.108), (sg * 0.03 * t, 1.264, -0.106), (sg * 0.058 * t, 1.258, -0.094),
                            (sg * 0.075 * t, (1.25 if t > 1.3 else 1.262), -0.08)],
                       [0.015 * t, 0.014 * t, 0.01 * t, 0.005 * t])
        zone("moustache", "tete", s["moustache"], moustache, faces=F(500), voxel=0.003, trait="trait_fin")

    # visage -------------------------------------------------------
    taille_oeil = 1.0 if adulte else 0.92 if "leger" in s else 1.28   # de loin, de gros yeux font des taches
    for sg in (-1, 1):
        c = "g" if sg < 0 else "d"
        oeil("tete", visage, VIS, sg, s["iris"], taille=taille_oeil, ecart=0.41, hauteur=-0.04)
        fort = (0.0058 if adulte else 0.0042) * s.get("sourcil_epais", 1.0)
        detail("sourcil_" + c, "tete", tuple(max(0, v - 0.05) for v in ch) if style != "couronne" else (0.4, 0.35, 0.3),
               visage, VIS, (sg * 0.39, 0.42, -1), (0.021 if adulte else 0.02, fort), 0.003, angle=sg * {"neutre": 0, "severe": -10, "boude": -6, "surpris": 10, "gai": -2}.get(s.get("humeur"), 7))
        if not adulte:
            detail("joue_" + c, "tete", JOUES, visage, VIS, (sg * 0.63, -0.42, -1), (0.02, 0.012), 0.0006)
        if s.get("paupieres"):   # regard fatigué : paupière qui tombe sur la moitié de l'oeil
            pa = float(s["paupieres"])
            detail("paupiere_" + c, "tete", peau, visage, VIS, (sg * 0.41, 0.09 + (1 - pa) * 0.06, -1), (0.027, 0.0135 * (0.5 + 0.5 * pa)), 0.0045, angle=-sg * 10)
            detail("pli_paupiere_" + c, "tete", tuple(p * 0.6 for p in peau), visage, VIS, (sg * 0.41, -0.02 + (1 - pa) * 0.11, -1), (0.027, 0.0016), 0.0048, angle=-sg * 10)
        if s.get("rides"):
            for k_ in range(2):
                detail("patte_%s%d" % (c, k_), "tete", tuple(p * 0.7 for p in peau), visage, VIS, (sg * 0.68, -0.02 - 0.09 * k_, -1), (0.016, 0.0016), 0.0012, angle=sg * (15 - 25 * k_))
        if s.get("rousseurs"):
            for k, (fx, fy) in enumerate(((0.5, -0.25), (0.58, -0.3), (0.46, -0.33), (0.54, -0.2), (0.62, -0.22))):
                detail("rousseur_%s%d" % (c, k), "tete", (0.80, 0.52, 0.38), visage, VIS, (sg * fx, fy, -1),
                       (0.0032, 0.0032), 0.0012)
        if s.get("rides_sourire"):   # rides du sourire (désactivées par défaut : trait parasite sous le nez)
            detail("ride_" + c, "tete", tuple(p * 0.85 for p in peau), visage, VIS, (sg * 0.3, -0.5, -1),
                   (0.0035, 0.02), 0.0012, angle=sg * 15)
    humeur = s.get("humeur", "sourire")
    if humeur in ("neutre", "severe"):
        detail("bouche", "tete", BOUCHE, visage, VIS, (0.0, -0.6, -1), (0.03, 0.0055), 0.0016)
    elif humeur == "travers":
        detail("bouche", "tete", BOUCHE, visage, VIS, (0.07, -0.62, -1), (0.036, 0.017), 0.0016, angle=14)
        detail("levre", "tete", peau, visage, VIS, (0.05, -0.45, -1), (0.05, 0.013), 0.0036, angle=14)
    elif humeur in ("boude", "surpris", "ouvert"):
        detail("bouche", "tete", BOUCHE, visage, VIS, (0.0, -0.62, -1), (0.022 if humeur != "ouvert" else 0.03, 0.007 if humeur == "boude" else 0.018), 0.0016)
        if humeur == "ouvert":
            detail("langue", "tete", (0.93, 0.50, 0.46), visage, VIS, (0.0, -0.68, -1), (0.016, 0.008), 0.0026)
    elif humeur == "doux":
        detail("bouche", "tete", BOUCHE, visage, VIS, (0.0, -0.58, -1), (0.026, 0.012), 0.0016)
        detail("langue", "tete", (0.93, 0.50, 0.46), visage, VIS, (0.0, -0.66, -1), (0.012, 0.005), 0.0026)
        detail("levre", "tete", peau, visage, VIS, (0.0, -0.45, -1), (0.036, 0.01), 0.0036)
    else:
        detail("bouche", "tete", BOUCHE, visage, VIS, (0.04, -0.6, -1), (0.036, 0.016), 0.0016, angle=8)
        detail("langue", "tete", (0.93, 0.50, 0.46), visage, VIS, (0.04, -0.69, -1), (0.015, 0.006), 0.0026, angle=8)
        detail("levre", "tete", peau, visage, VIS, (0.03, -0.43, -1), (0.052, 0.014), 0.0036, angle=8)

    # plis de chemise ----------------------------------------------
    plis("pli_chemise", "corps", "chemise", ombre_haut, (0, 0.98, 0), [
        ((0.6, 0.5, 1), (0.024, 0.0028), -35), ((-0.6, 0.5, 1), (0.024, 0.0028), 35),
        ((0.75, 0.3, -1), (0.022, 0.0026), 30), ((-0.75, 0.3, -1), (0.022, 0.0026), -30)])


def _etoile(couleur, surface, w):
    """Étoile du shérif : cinq branches et un centre, collées sur le gilet (côté gauche du personnage)."""
    for k in range(5):
        a = 90 + 72 * k
        d = (-0.55, 0.28, -1)
        detail("etoile_%d" % k, "corps", couleur, surface, (0.0, 1.0, 0.0), d, (0.0065, 0.023), 0.003, angle=a - 90)
    detail("etoile_c", "corps", couleur, surface, (0.0, 1.0, 0.0), (-0.55, 0.28, -1), (0.015, 0.015), 0.0035)


def exporter_vers(chemin):
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=chemin, export_format='GLB', export_vertex_color='ACTIVE',
                              export_normals=True, export_apply=False, export_materials='EXPORT', export_yup=True)
    total = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
    print("EXPORTE :", chemin, "| faces :", total)


def apercu(id_, dossier):
    """Deux vues (face, trois quarts) en Workbench, couleurs des sommets."""
    os.makedirs(dossier, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.render.resolution_x, sc.render.resolution_y = 600, 800
    sh = sc.display.shading
    sh.light = 'STUDIO'
    sh.color_type = 'VERTEX'
    sh.show_cavity = False
    sh.show_object_outline = True
    sh.object_outline_color = (0.08, 0.05, 0.05)
    sc.view_settings.view_transform = 'Standard'
    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 60
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    cible = Vector((0, 0, 0.78))
    for nom, ang, dist, h in (("face", 0, 4.2, 0.78), ("tete", 25, 1.5, 1.28), ("trois_quarts", 40, 4.2, 0.8)):
        a = math.radians(ang)
        cam.location = Vector((math.sin(a) * dist, math.cos(a) * dist, h if nom != "tete" else 1.3))
        cible = Vector((0, 0, 0.78 if nom != "tete" else 1.3))
        cam.rotation_euler = (cible - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(dossier, "%s_%s.png" % (id_, nom))
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    dossier = args[0]
    apercu_dir = next((a.split("=", 1)[1] for a in args if a.startswith("--apercu=")), None)
    voulus = [a for a in args[1:] if not a.startswith("--")] or list(HABITANTS)
    for id_ in voulus:
        construire(id_, HABITANTS[id_])
        exporter_vers(os.path.join(dossier, id_ + ".glb"))
        if apercu_dir:
            apercu(id_, apercu_dir)
