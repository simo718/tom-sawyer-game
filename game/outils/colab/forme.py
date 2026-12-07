"""Hunyuan3D 2 sur Colab : forme 3D d'un personnage depuis ses vues découpées.

Usage (dans /content, après l'installation du carnet) :
    python forme.py <nom> [resolution=380] [graine=12345]
Lit /content/vues/<nom>-face.png, -profil.png, -profil-droit.png, -dos.png (fond blanc)
et écrit /content/sortie/<nom>-forme.glb.
"""
import os, sys, time, resource
import numpy as np
from PIL import Image
from scipy import ndimage

nom = sys.argv[1]
resolution = int(sys.argv[2]) if len(sys.argv) > 2 else 380
graine = int(sys.argv[3]) if len(sys.argv) > 3 else 12345
VUES = "/content/vues"
SORTIE = "/content/sortie"
os.makedirs(SORTIE, exist_ok=True)


def ram():
    return f"{resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1e6:.1f} Go de RAM max"


def detourer(chemin):
    """Fond blanc -> transparent, sans modèle d'IA : on enlève le blanc relié au bord de l'image
    (le blanc à l'intérieur du personnage, yeux ou chemise, est gardé)."""
    image = Image.open(chemin).convert("RGBA")
    rgb = np.asarray(image)[..., :3].astype(np.int16)
    clair = (rgb.min(axis=2) > 235)
    zones, n = ndimage.label(clair)
    bord = set(np.unique(np.concatenate([zones[0], zones[-1], zones[:, 0], zones[:, -1]]))) - {0}
    fond = np.isin(zones, list(bord))
    fond = ndimage.binary_erosion(~fond, iterations=1)  # retire le liseré blanc
    alpha = (fond * 255).astype(np.uint8)
    data = np.asarray(image).copy()
    data[..., 3] = alpha
    return Image.fromarray(data, "RGBA")


def vue(suffixe):
    chemin = os.path.join(VUES, f"{nom}-{suffixe}.png")
    return chemin if os.path.exists(chemin) else None


# Mêmes cases que sur le site : face = avant, profil = gauche, profil-droit = droite, dos = arrière
cases = {"front": vue("face"), "left": vue("profil"), "right": vue("profil-droit"), "back": vue("dos")}
cases = {k: detourer(v) for k, v in cases.items() if v}
if "front" not in cases:
    sys.exit(f"Il manque {VUES}/{nom}-face.png")
cases["front"].save(f"{SORTIE}/{nom}-face-detouree.png")
print("Vues :", list(cases), "|", ram(), flush=True)

import torch
os.chdir("/content/Hunyuan3D-2")
from hy3dgen.shapegen import Hunyuan3DDiTFlowMatchingPipeline, FloaterRemover, DegenerateFaceRemover

if len(cases) > 1:
    pipeline = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained(
        "tencent/Hunyuan3D-2mv", subfolder="hunyuan3d-dit-v2-mv", variant="fp16")
    entree = cases
else:
    pipeline = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained("tencent/Hunyuan3D-2")
    entree = cases["front"]
print("Modèle chargé |", ram(), flush=True)

debut = time.time()
maillage = pipeline(image=entree, num_inference_steps=50, octree_resolution=resolution,
                    num_chunks=20000, generator=torch.manual_seed(graine), output_type="trimesh")[0]
maillage = FloaterRemover()(maillage)
maillage = DegenerateFaceRemover()(maillage)
maillage.export(f"{SORTIE}/{nom}-forme.glb")
print(f"FORME OK : {len(maillage.faces)} faces en {time.time() - debut:.0f} s |", ram(), flush=True)
