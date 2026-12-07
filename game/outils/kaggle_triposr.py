# TripoSR sur Kaggle : un personnage a partir d'UNE image (la vue de face).
# Leger (~6 Go de carte graphique) mais moins precis que Hunyuan3D.
# Changer NOM (fichier <NOM>-face.png dans le dataset <compte>/tom-sawyer-persos).
NOM = "polly"
import os, subprocess, glob, time

def sh(cmd, cwd=None):
    print(">>", cmd, flush=True)
    r = subprocess.run(cmd, shell=True, cwd=cwd, capture_output=True, text=True)
    print(r.stdout[-3000:], r.stderr[-3000:], flush=True)
    return r.returncode

T0 = time.time()
OUT = "/kaggle/working"
src = glob.glob(f"/kaggle/input/**/{NOM}-face.png", recursive=True)[0]
print("image:", src, flush=True)

sh("git clone --depth 1 https://github.com/VAST-AI-Research/TripoSR.git /kaggle/tsr")
# un paquet par commande : une version epinglee qui ne compile pas ne doit pas tout bloquer
for paq in ["omegaconf", "einops", "trimesh", "rembg", "onnxruntime", "xatlas", "moderngl", "imageio[ffmpeg]", "huggingface_hub", "transformers==4.49.0"]:
    sh(f"pip install -q {paq}")
# torchmcubes ne compile pas sous Python 3.13 : on le remplace par PyMCubes (deja compile).
# torchmcubes rend les sommets en ordre (x,y,z) inverse des indices du tableau : on imite ca.
sh("pip install -q PyMCubes")
p = "/kaggle/tsr/tsr/models/isosurface.py"
s = open(p).read().replace("from torchmcubes import marching_cubes", '''import mcubes, numpy as _np
def marching_cubes(vol, thr):
    v, f = mcubes.marching_cubes(vol.detach().cpu().numpy(), float(thr))
    v = _np.ascontiguousarray(v[:, ::-1]).astype("float32")
    f = _np.ascontiguousarray(f[:, ::-1]).astype("int64")
    return torch.from_numpy(v).to(vol.device), torch.from_numpy(f).to(vol.device)''')
open(p, "w").write(s)
# Qualite maximale : grille de marching cubes plus fine + texture cuite
sh(f"python run.py {src} --output-dir {OUT}/sortie --mc-resolution 384 "
   f"--model-save-format glb --bake-texture --texture-resolution 2048", cwd="/kaggle/tsr")
for f in glob.glob(f"{OUT}/sortie/**/*", recursive=True):
    print(f, os.path.getsize(f) if os.path.isfile(f) else "")
print("FIN", round(time.time() - T0), "s")
