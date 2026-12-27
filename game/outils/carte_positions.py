"""Pour chaque point de la texture : sa position sur le corps, son orientation, s'il sert, et quel triangle (données de uv_positions.py)."""
import numpy as np


def carte_positions(uv, pos, nor, W):
    P, N, proche = np.zeros((W, W, 3)), np.zeros((W, W, 3)), np.full((W, W), -9.0)
    qui = np.full((W, W), -1)          # numéro du triangle
    for i, (t, p, n) in enumerate(zip(uv, pos, nor)):
        t = np.stack([t[:, 0] * W - 0.5, (1 - t[:, 1]) * W - 0.5], 1)
        x0, y0 = np.floor(t.min(0) - 2).astype(int).clip(0, W - 1)
        x1, y1 = np.ceil(t.max(0) + 3).astype(int).clip(0, W)
        a, b, c = t
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-6:
            continue
        gy, gx = np.mgrid[y0:y1, x0:x1]
        l1 = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / det
        l2 = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / det
        l = np.stack([1 - l1 - l2, l1, l2], -1)
        # distance signée au bord en points : chaque point va au triangle qui le contient, sinon au plus proche
        dist = l.min(-1) * abs(det) / max(np.linalg.norm(b - a), np.linalg.norm(c - b), np.linalg.norm(a - c))
        S = np.s_[y0:y1, x0:x1]
        ok = (dist > -2) & (dist > proche[S])
        P[S][ok] = (l @ p)[ok]; qui[S][ok] = i; N[S][ok] = (l @ n)[ok]; proche[S][ok] = np.minimum(dist, 0)[ok]
    return P, N, proche > -9, qui
