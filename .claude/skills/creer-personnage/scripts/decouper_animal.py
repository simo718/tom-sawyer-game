import sys
from PIL import Image, ImageOps

src, dossier, nom = sys.argv[1], sys.argv[2], sys.argv[3]
img = Image.open(src).convert("RGB")
w, h = img.size
px = img.convert("L").load()
SEUIL = 235

cols = [any(px[x, y] < SEUIL for y in range(0, h, 2)) for x in range(w)]
groupes, debut = [], None
for x, c in enumerate(cols + [False]):
    if c and debut is None:
        debut = x
    elif not c and debut is not None:
        if x - debut > 20:
            groupes.append([debut, x])
        debut = None
fus = []
for g in groupes:
    if fus and g[0] - fus[-1][1] < 40:
        fus[-1][1] = g[1]
    else:
        fus.append(g)
assert len(fus) == 3, fus

boites = []
for x0, x1 in fus:
    rows = [y for y in range(h) if any(px[x, y] < SEUIL for x in range(x0, x1))]
    boites.append((x0, rows[0], x1, rows[-1] + 1))

TAILLE, MARGE = 1024, 70
larg = max(b[2] - b[0] for b in boites)
haut = max(b[3] - b[1] for b in boites)
echelle = min((TAILLE - 2 * MARGE) / larg, (TAILLE - 2 * MARGE) / haut)   # même échelle pour les trois vues
sol = TAILLE - MARGE   # les pattes touchent la même ligne

for n, b in zip(["face", "profil", "dos"], boites):
    morceau = img.crop(b)
    morceau = morceau.resize((round(morceau.width * echelle), round(morceau.height * echelle)), Image.LANCZOS)
    fond = Image.new("RGB", (TAILLE, TAILLE), (255, 255, 255))
    fond.paste(morceau, ((TAILLE - morceau.width) // 2, sol - morceau.height))
    fond.save(f"{dossier}/{nom}-{n}.png")
    if n == "profil":
        ImageOps.mirror(fond).save(f"{dossier}/{nom}-profil-droit.png")
    print(n, b, "->", morceau.size)
print("echelle", round(echelle, 3))
