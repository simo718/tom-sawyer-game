import sys
from PIL import Image, ImageOps

src, dossier, nom = sys.argv[1], sys.argv[2], sys.argv[3]
img = Image.open(src).convert("RGB")
w, h = img.size
gris = img.convert("L")
px = gris.load()
SEUIL = 235

# colonnes contenant du dessin
cols = [any(px[x, y] < SEUIL for y in range(0, h, 2)) for x in range(w)]
groupes, debut = [], None
for x, c in enumerate(cols + [False]):
    if c and debut is None:
        debut = x
    elif not c and debut is not None:
        if x - debut > 20:
            groupes.append([debut, x])
        debut = None
# fusionner les petits trous (bord de chapeau, etc.)
fus = []
for g in groupes:
    if fus and g[0] - fus[-1][1] < 40:
        fus[-1][1] = g[1]
    else:
        fus.append(g)
print("groupes:", fus)
assert len(fus) == 3, fus

noms = ["face", "profil", "dos"]
TAILLE, HAUT_PERSO = 1024, 920
for (x0, x1), n in zip(fus, noms):
    rows = [y for y in range(h) if any(px[x, y] < SEUIL for x in range(x0, x1))]
    y0, y1 = rows[0], rows[-1] + 1
    morceau = img.crop((x0, y0, x1, y1))
    echelle = HAUT_PERSO / (y1 - y0)
    morceau = morceau.resize((round((x1 - x0) * echelle), HAUT_PERSO), Image.LANCZOS)
    fond = Image.new("RGB", (TAILLE, TAILLE), (255, 255, 255))
    fond.paste(morceau, ((TAILLE - morceau.width) // 2, (TAILLE - HAUT_PERSO) // 2))
    fond.save(f"{dossier}/{nom}-{n}.png")
    if n == "profil":
        ImageOps.mirror(fond).save(f"{dossier}/{nom}-profil-droit.png")
    print(n, (x0, y0, x1, y1), "->", morceau.size)
