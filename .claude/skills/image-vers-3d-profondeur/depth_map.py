"""Génère une carte de profondeur (clair = proche, foncé = loin) à partir d'une image.

Usage : python depth_map.py chemin/vers/reference.png
Prérequis (à installer une fois, après validation) :
    py -m pip install transformers torch pillow
Modèle : depth-anything/Depth-Anything-V2-Small-hf (licence Apache-2.0).
Fonctionne sur CPU (plus lent) ou sur GPU NVIDIA si torch avec CUDA est installé.
"""
import sys
from pathlib import Path

from PIL import Image
from transformers import pipeline


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit("Usage : python depth_map.py chemin/vers/image.png")
    src = Path(sys.argv[1])
    if not src.is_file():
        sys.exit(f"Image introuvable : {src}")

    estimator = pipeline("depth-estimation", model="depth-anything/Depth-Anything-V2-Small-hf")
    result = estimator(Image.open(src).convert("RGB"))
    depth = result["depth"]  # image PIL en niveaux de gris, clair = proche

    out = src.with_name(src.stem + "_depth.png")
    depth.save(out)
    print(f"Carte de profondeur écrite : {out}")
    print("Convention : clair = proche de la caméra, foncé = loin.")


if __name__ == "__main__":
    main()
