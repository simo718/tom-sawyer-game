"""Fabrique tous les sons du jeu (ambiances et bruitages) : rien n'est téléchargé, tout est calculé ici.

Usage (depuis la racine du dépôt) :
    python game/outils/fabriquer_sons.py            -> écrit game/sons/*.wav
    godot --headless --path game --import           -> pour que Godot les voie

Seulement la bibliothèque standard de Python (pas de numpy). Les sons sont en mono, 22 050 Hz, 16 bits.
Les graines du hasard sont fixes : relancer le script redonne exactement les mêmes fichiers.
Les « boucles » sont fondues bout à bout (le début et la fin se rejoignent sans claquement).
Ces sons sont créés par script : ils ne viennent d'aucune série ni banque de sons.
"""
import math
import os
import random
import struct
import sys
import wave

SR = 22050
DOSSIER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sons")
TAU = 2.0 * math.pi


# --------------------------------------------------------------------------
# Briques de base
# --------------------------------------------------------------------------

class Biquad:
    """Filtre à deux pôles (formules « Audio EQ Cookbook ») : passe-bas, passe-haut, passe-bande."""

    def __init__(self, genre, fc, q=0.707):
        w = TAU * min(fc, SR * 0.45) / SR
        alpha = math.sin(w) / (2.0 * q)
        cw = math.cos(w)
        if genre == "bas":
            b0, b1, b2 = (1 - cw) / 2, 1 - cw, (1 - cw) / 2
        elif genre == "haut":
            b0, b1, b2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2
        else:  # bande
            b0, b1, b2 = alpha, 0.0, -alpha
        a0, a1, a2 = 1 + alpha, -2 * cw, 1 - alpha
        self.b0, self.b1, self.b2 = b0 / a0, b1 / a0, b2 / a0
        self.a1, self.a2 = a1 / a0, a2 / a0
        self.x1 = self.x2 = self.y1 = self.y2 = 0.0

    def __call__(self, x):
        y = self.b0 * x + self.b1 * self.x1 + self.b2 * self.x2 - self.a1 * self.y1 - self.a2 * self.y2
        self.x2, self.x1 = self.x1, x
        self.y2, self.y1 = self.y1, y
        return y

    def appliquer(self, liste):
        return [self(x) for x in liste]


def bruit(n, rng):
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def duree(s):
    return int(s * SR)


def mixer(*pistes):
    n = max(len(p) for p in pistes)
    sortie = [0.0] * n
    for p in pistes:
        for i, v in enumerate(p):
            sortie[i] += v
    return sortie


def gain(liste, g):
    return [v * g for v in liste]


def normaliser(liste, crete=0.9):
    m = max(max(abs(v) for v in liste), 1e-9)
    return [v * crete / m for v in liste]


def enveloppe_lisse(n, rng, periode, profondeur):
    """Variation lente et douce entre 1 - profondeur et 1 (rafales, vagues)."""
    pas = max(1, int(periode * SR))
    points = [rng.random() for _ in range(n // pas + 3)]
    sortie = []
    for i in range(n):
        k, f = divmod(i, pas)
        t = f / pas
        t = t * t * (3 - 2 * t)  # adoucit
        v = points[k] * (1 - t) + points[k + 1] * t
        sortie.append(1.0 - profondeur + profondeur * v)
    return sortie


def fondu_boucle(x, n, fondu):
    """x fait n + fondu échantillons : on garde n, et la queue est mêlée au début (boucle sans claquement)."""
    sortie = x[:n]
    for i in range(fondu):
        t = i / fondu
        sortie[i] = x[i] * math.sqrt(t) + x[n + i] * math.sqrt(1.0 - t)   # racines : pas de creux de volume au raccord
    return sortie


def ecrire(nom, liste, crete=0.9):
    liste = normaliser(liste, crete) if crete else liste
    os.makedirs(DOSSIER, exist_ok=True)
    chemin = os.path.join(DOSSIER, nom + ".wav")
    with wave.open(chemin, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(b"".join(struct.pack("<h", max(-32767, min(32767, int(v * 32767)))) for v in liste))
    print("%-18s %5.2f s  %4d Ko" % (nom, len(liste) / SR, os.path.getsize(chemin) // 1024))


def sinus_glissant(n, f0, f1, harmoniques=(1.0,), vibrato=0.0, vib_hz=0.0):
    """Sinus dont la hauteur glisse de f0 à f1 (en suivant une courbe douce)."""
    phase = 0.0
    sortie = []
    for i in range(n):
        t = i / max(1, n - 1)
        f = f0 + (f1 - f0) * t
        if vibrato:
            f *= 1.0 + vibrato * math.sin(TAU * vib_hz * i / SR)
        phase += TAU * f / SR
        sortie.append(sum(a * math.sin(phase * (k + 1)) for k, a in enumerate(harmoniques)))
    return sortie


def env_ad(n, attaque, relache, forme=2.0):
    """Enveloppe : montée rapide puis descente en courbe (forme > 1 = plus sèche)."""
    na = max(1, int(attaque * SR))
    sortie = []
    for i in range(n):
        if i < na:
            sortie.append(i / na)
        else:
            t = (i - na) / max(1, n - na)
            sortie.append(max(0.0, 1.0 - t) ** forme)
    return sortie


def multiplier(a, b):
    return [x * y for x, y in zip(a, b)]


# --------------------------------------------------------------------------
# Ambiances (boucles)
# --------------------------------------------------------------------------

def fleuve():
    rng = random.Random(1)
    n, f = duree(12), duree(2)
    brut = bruit(n + f, rng)
    grave = Biquad("bas", 380).appliquer(brut)
    medium = Biquad("bande", 900, 0.8).appliquer(brut)
    haut = Biquad("haut", 2500).appliquer(Biquad("bas", 5000).appliquer(brut))
    # Le courant ondule lentement ; le clapotis (aigus) vient par petites vagues.
    onde = enveloppe_lisse(n + f, rng, 1.6, 0.55)
    clapotis = enveloppe_lisse(n + f, rng, 0.35, 0.9)
    x = mixer(gain(multiplier(grave, onde), 1.0),
              gain(multiplier(medium, onde), 0.55),
              gain(multiplier(haut, clapotis), 0.22))
    ecrire("fleuve", fondu_boucle(x, n, f), 0.55)


def vent():
    rng = random.Random(2)
    n, f = duree(14), duree(2)
    brut = bruit(n + f, rng)
    souffle = Biquad("bande", 520, 0.6).appliquer(brut)
    rafales = enveloppe_lisse(n + f, rng, 2.4, 0.85)
    feuilles = Biquad("haut", 3200).appliquer(Biquad("bas", 7000).appliquer(brut))
    frissons = enveloppe_lisse(n + f, rng, 0.5, 0.95)
    x = mixer(gain(multiplier(souffle, rafales), 1.0), gain(multiplier(feuilles, multiplier(rafales, frissons)), 0.45))
    ecrire("vent", fondu_boucle(x, n, f), 0.4)


def machine_bateau():
    """Le « tchou-tchou » lent du bateau à vapeur et le battement de sa roue à aubes (boucle de 2,4 s)."""
    rng = random.Random(3)
    n, f = duree(2.4), duree(0.4)
    total = n + f
    brut = bruit(total, rng)
    vapeur = Biquad("bande", 700, 0.9).appliquer(brut)
    grave = Biquad("bas", 140).appliquer(brut)
    sortie = [0.0] * total
    pas = 0.6
    for k in range(int((total / SR) / pas) + 2):
        debut = int(k * pas * SR)
        for j, (retard, force) in enumerate(((0.0, 1.0), (0.17, 0.6))):  # « tchou-tchou »
            d = debut + int(retard * SR)
            longueur = duree(0.22)
            for i in range(min(longueur, total - d)):
                e = (1.0 - i / longueur) ** 2.2 * (min(1.0, i / 120.0))
                sortie[d + i] += (vapeur[d + i] * 0.9 + grave[d + i] * 1.6) * e * force
    roue = multiplier(Biquad("bas", 1200).appliquer(brut), enveloppe_lisse(total, rng, 0.6, 0.8))
    x = mixer(sortie, gain(roue, 0.25))
    ecrire("machine_bateau", fondu_boucle(x, n, f), 0.5)


# --------------------------------------------------------------------------
# Oiseaux
# --------------------------------------------------------------------------

def note(f0, f1, secondes, force=1.0, vibrato=0.0, vib_hz=0.0):
    n = duree(secondes)
    s = sinus_glissant(n, f0, f1, (1.0, 0.18, 0.05), vibrato, vib_hz)
    e = [math.sin(math.pi * i / n) ** 1.5 for i in range(n)]
    return gain(multiplier(s, e), force)


def silence(secondes):
    return [0.0] * duree(secondes)


def oiseau_1():
    # « tiu-tiu-tiu » montant
    x = []
    for k in range(3):
        x += note(2600 + 300 * k, 3300 + 300 * k, 0.09) + silence(0.07)
    ecrire("oiseau_1", x, 0.5)


def oiseau_2():
    # trille rapide
    x = []
    for k in range(14):
        x += note(3600, 4300 if k % 2 == 0 else 3300, 0.035, 1.0 - k * 0.04) + silence(0.012)
    ecrire("oiseau_2", x, 0.45)


def oiseau_3():
    # sifflement qui descend, avec un petit vibrato
    x = note(3900, 2300, 0.38, 1.0, 0.03, 38.0) + silence(0.06) + note(3400, 2000, 0.3, 0.8, 0.03, 38.0)
    ecrire("oiseau_3", x, 0.5)


def oiseau_4():
    # deux notes graves, genre pigeon / coucou
    x = note(720, 690, 0.22) + silence(0.06) + note(560, 520, 0.4) + silence(0.5) + note(720, 690, 0.22) + silence(0.06) + note(560, 500, 0.45)
    ecrire("oiseau_4", x, 0.45)


# --------------------------------------------------------------------------
# Bruitages
# --------------------------------------------------------------------------

def pas_terre(i):
    """Pied nu sur la terre battue : un « pof » sourd et un peu de sable."""
    rng = random.Random(10 + i)
    n = duree(0.17)
    brut = bruit(n, rng)
    sable = multiplier(Biquad("bande", 1500 + 250 * i, 0.7).appliquer(brut), env_ad(n, 0.004, 0.17, 2.6))
    poum = multiplier(sinus_glissant(n, 120 - 8 * i, 70), env_ad(n, 0.003, 0.14, 3.0))
    ecrire("pas_terre_%d" % (i + 1), mixer(gain(sable, 0.8), gain(poum, 0.9)), 0.6)


def pas_herbe(i):
    """Pied nu dans l'herbe : un froissement doux, sans choc."""
    rng = random.Random(20 + i)
    n = duree(0.2)
    brut = bruit(n, rng)
    froissement = multiplier(Biquad("bande", 3200 + 300 * i, 0.6).appliquer(brut), env_ad(n, 0.025, 0.18, 1.6))
    doux = multiplier(Biquad("bas", 300).appliquer(brut), env_ad(n, 0.01, 0.18, 2.4))
    ecrire("pas_herbe_%d" % (i + 1), mixer(froissement, gain(doux, 0.8)), 0.4)


def saut():
    rng = random.Random(30)
    n = duree(0.22)
    souffle = multiplier(Biquad("bande", 1100, 0.7).appliquer(bruit(n, rng)), env_ad(n, 0.07, 0.15, 1.3))
    ecrire("saut", souffle, 0.35)


def atterrissage():
    rng = random.Random(31)
    n = duree(0.22)
    sable = multiplier(Biquad("bande", 1300, 0.7).appliquer(bruit(n, rng)), env_ad(n, 0.004, 0.2, 2.4))
    poum = multiplier(sinus_glissant(n, 100, 55), env_ad(n, 0.003, 0.2, 2.8))
    ecrire("atterrissage", mixer(gain(sable, 0.7), gain(poum, 1.2)), 0.6)


def pinceau():
    """Deux coups de pinceau : « shhk... shhk »."""
    rng = random.Random(40)
    coups = []
    for k in range(2):
        n = duree(0.24)
        bande = Biquad("bande", 2600 - 500 * k, 0.5).appliquer(bruit(n, rng))
        e = [math.sin(math.pi * (i / n) ** 0.8) ** 1.4 for i in range(n)]
        coups.append(multiplier(bande, e))
    x = coups[0] + silence(0.12) + coups[1]
    ecrire("pinceau", x, 0.5)


def elastique():
    """Le lance-pierre : claquement de l'élastique puis souffle du caillou."""
    rng = random.Random(41)
    n = duree(0.45)
    claque = multiplier(sinus_glissant(n, 640, 210, (1.0, 0.4, 0.15)), env_ad(n, 0.002, 0.2, 3.0))
    souffle = multiplier(Biquad("bande", 2200, 0.7).appliquer(bruit(n, rng)), env_ad(n, 0.04, 0.4, 1.8))
    ecrire("elastique", mixer(claque, gain(souffle, 0.5)), 0.55)


def impact():
    """Le caillou qui tape : « toc »."""
    rng = random.Random(42)
    n = duree(0.14)
    toc = multiplier(sinus_glissant(n, 420, 190, (1.0, 0.5)), env_ad(n, 0.001, 0.12, 3.2))
    gravier = multiplier(Biquad("bande", 2400, 0.8).appliquer(bruit(n, rng)), env_ad(n, 0.001, 0.07, 2.5))
    ecrire("impact", mixer(toc, gain(gravier, 0.5)), 0.55)


def plouf():
    """La ligne de pêche tombe dans l'eau."""
    rng = random.Random(43)
    n = duree(0.6)
    bulle = multiplier(sinus_glissant(n, 220, 620, (1.0, 0.2)), env_ad(n, 0.01, 0.5, 3.5))
    eclat = multiplier(Biquad("bande", 1800, 0.6).appliquer(bruit(n, rng)), env_ad(n, 0.003, 0.35, 2.5))
    ecrire("plouf", mixer(gain(bulle, 0.8), gain(eclat, 0.9)), 0.55)


def blip():
    """La « voix » d'un personnage qui parle (un petit bip doux, hauteur variée dans le jeu)."""
    n = duree(0.075)
    s = sinus_glissant(n, 480, 500, (1.0, 0.3, 0.1))
    e = [math.sin(math.pi * i / n) ** 0.8 for i in range(n)]
    ecrire("blip", multiplier(s, e), 0.35)


def sifflet():
    """Le sifflet à vapeur du bateau : un accord grave et rauque, un long coup puis un court."""
    rng = random.Random(50)

    def coup(secondes):
        n = duree(secondes)
        notes = [(233.0, 1.0), (294.0, 0.8), (349.0, 0.6)]
        accord = [0.0] * n
        for f, a in notes:
            for detune in (0.997, 1.003):
                s = sinus_glissant(n, f * detune * 1.02, f * detune, (1.0, 0.5, 0.35, 0.2, 0.1), 0.004, 5.5)
                accord = [u + v * a * 0.5 for u, v in zip(accord, s)]
        souffle = Biquad("bande", 2400, 0.7).appliquer(bruit(n, rng))
        corps = mixer(accord, gain(souffle, 0.18))
        attaque, relache = 0.12, 0.35
        e = []
        for i in range(n):
            t = i / SR
            if t < attaque:
                e.append(t / attaque)
            elif t > secondes - relache:
                e.append(max(0.0, (secondes - t) / relache) ** 1.5)
            else:
                e.append(1.0)
        return multiplier(corps, e)

    x = coup(1.7) + silence(0.2) + coup(0.7)
    ecrire("sifflet", x, 0.6)


def main():
    fleuve()
    vent()
    machine_bateau()
    oiseau_1(), oiseau_2(), oiseau_3(), oiseau_4()
    for i in range(3):
        pas_terre(i)
        pas_herbe(i)
    saut()
    atterrissage()
    pinceau()
    elastique()
    impact()
    plouf()
    blip()
    sifflet()
    print("Terminé : %s" % os.path.normpath(DOSSIER))


if __name__ == "__main__":
    sys.exit(main())
