"""Transforme les bretelles en Y du dos de Tom en X (image de gameplay), directement dans sa texture.
Usage : python bretelles_tom.py dos.npz entree.png sortie.png
dos.npz : P (sommets en mètres), V (triangles), U (UV des coins), extraits de tom-naturel.blend (dos vers +Y)."""
import sys
import numpy as np
from PIL import Image

d = np.load(sys.argv[1])
P, V, U = d['P'], d['V'], d['U']
im = np.array(Image.open(sys.argv[2]).convert('RGB')).astype(float)
H, W = im.shape[:2]
CHEMISE, BLEU, TRAIT = np.array([252., 220, 146]), np.array([66., 91, 142]), np.array([38., 52, 92])
tri = P[V]
n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])


def distance(x, z, a, b):
    a, b = np.array(a), np.array(b)
    t = np.clip(((x - a[0]) * (b - a)[0] + (z - a[1]) * (b - a)[1]) / ((b - a) ** 2).sum(), 0, 1)
    return np.hypot(x - a[0] - t * (b - a)[0], z - a[1] - t * (b - a)[1])


for t, u, nn in zip(tri, U, n):
    if nn[1] <= 0 or t[:, 1].mean() < 0 or t[:, 2].max() < 0.62 or t[:, 2].min() > 0.89 or abs(t[:, 0]).min() > 0.105:
        continue
    x, y = u[:, 0] * W, (1 - u[:, 1]) * H
    X, Y = np.meshgrid(np.arange(int(x.min()) - 1, int(x.max()) + 2), np.arange(int(y.min()) - 1, int(y.max()) + 2))
    D = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
    if abs(D) < 1e-9:
        continue
    a = ((y[1] - y[2]) * (X - x[2]) + (x[2] - x[1]) * (Y - y[2])) / D
    b = ((y[2] - y[0]) * (X - x[2]) + (x[0] - x[2]) * (Y - y[2])) / D
    c = 1 - a - b
    k = (np.minimum(np.minimum(a, b), c) > -0.15) & (X >= 0) & (Y >= 0) & (X < W) & (Y < H)
    if not k.any():
        continue
    X, Y, a, b, c = X[k], Y[k], a[k], b[k], c[k]
    xm = a * t[0, 0] + b * t[1, 0] + c * t[2, 0]
    zm = a * t[0, 2] + b * t[1, 2] + c * t[2, 2]
    col = im[Y, X]
    bleu = col[:, 2] > col[:, 0] * 0.95
    dos = (zm > 0.630) & (zm < 0.885) & (abs(xm) < 0.105)
    # 1) on efface l'ancien Y ; 2) on dessine les deux bandes croisées.
    col[dos & bleu & (zm < 0.875)] = CHEMISE
    # ... et son liseré (pixels mélangés au bord de l'ancien Y).
    ancien = np.minimum(distance(xm, zm, (0, 0.80), (0, 0.63)), np.minimum(
        distance(xm, zm, (-0.065, 0.878), (0, 0.80)), distance(xm, zm, (0.065, 0.878), (0, 0.80))))
    col[dos & (zm < 0.872) & ((ancien < 0.021) | ((abs(xm) < 0.05) & (zm < 0.655)))] = CHEMISE
    e = np.minimum(distance(xm, zm, (-0.066, 0.880), (0.072, 0.622)), distance(xm, zm, (0.066, 0.880), (-0.072, 0.622)))
    col[dos & (e < 0.0135)] = TRAIT
    col[dos & (e < 0.0115)] = BLEU
    im[Y, X] = col
Image.fromarray(im.astype(np.uint8)).save(sys.argv[3])
