"""Hunyuan3D 2 sur Colab : peint la texture de la forme faite par forme.py.

Usage : python texture.py <nom> [faces_max=60000]
Lit /content/sortie/<nom>-forme.glb et <nom>-face-detouree.png, écrit /content/sortie/<nom>-hunyuan.glb.
(Hunyuan allège à 40 000 faces avant de peindre ; au-delà, le dépliage des UV devient très long.)
"""
import os, sys, time, resource

DEBUT = time.time()
nom = sys.argv[1]
faces_max = int(sys.argv[2]) if len(sys.argv) > 2 else 60000
SORTIE = "/content/sortie"


def etape(texte):
    ram = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1e6
    print(f"[{time.time() - DEBUT:4.0f} s | {ram:.1f} Go RAM] {texte}", flush=True)


etape("import")
import trimesh
from PIL import Image
os.chdir("/content/Hunyuan3D-2")
from hy3dgen.shapegen import FaceReducer
from hy3dgen.texgen import Hunyuan3DPaintPipeline
etape("bibliothèques chargées")

maillage = trimesh.load(f"{SORTIE}/{nom}-forme.glb", force="mesh")
face = Image.open(f"{SORTIE}/{nom}-face-detouree.png")
maillage = FaceReducer()(maillage, max_facenum=faces_max)
etape(f"allégé à {len(maillage.faces)} faces")

peintre = Hunyuan3DPaintPipeline.from_pretrained("tencent/Hunyuan3D-2")
etape("peintre chargé")
try:
    peintre.enable_model_cpu_offload()  # économise la mémoire de la carte graphique
except Exception as e:
    print("(pas de déchargement mémoire :", e, ")")
peint = peintre(maillage, image=face)
etape("texture peinte")
peint.export(f"{SORTIE}/{nom}-hunyuan.glb")
etape("TEXTURE OK")
