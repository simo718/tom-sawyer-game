# Hunyuan3D-2 sur Kaggle : un personnage en multi-vues (forme) puis texture.
# Changer NOM (fichiers <NOM>-face.png, -profil.png, -profil-droit.png, -dos.png dans le dataset).
NOM = "polly"
import os, subprocess, sys, glob, time, traceback

def sh(cmd, cwd=None):
    print(">>", cmd, flush=True)
    r = subprocess.run(cmd, shell=True, cwd=cwd, capture_output=True, text=True)
    print(r.stdout[-3000:], r.stderr[-3000:], flush=True)
    return r.returncode

T0 = time.time()
OUT = "/kaggle/working"
src = glob.glob(f"/kaggle/input/**/{NOM}-face.png", recursive=True)
print("images:", src, flush=True)
DIR = os.path.dirname(src[0])

sh("nvcc --version; python --version")
sh("git clone --depth 1 https://github.com/Tencent-Hunyuan/Hunyuan3D-2.git /kaggle/h3d || git clone --depth 1 https://github.com/Tencent/Hunyuan3D-2.git /kaggle/h3d")
sh("pip install -q -r requirements.txt", cwd="/kaggle/h3d")
sh("pip install -q -e .", cwd="/kaggle/h3d")
sh("pip install -q \"transformers==4.49.0\" \"diffusers==0.32.2\" \"huggingface_hub<0.30\"; pip list 2>/dev/null | grep -iE \"^(transformers|diffusers|huggingface)\"")
sys.path.insert(0, "/kaggle/h3d")

import torch
from PIL import Image
from hy3dgen.rembg import BackgroundRemover
from hy3dgen.shapegen import Hunyuan3DDiTFlowMatchingPipeline, FloaterRemover, DegenerateFaceRemover, FaceReducer

rembg = BackgroundRemover()
vues = {"front": f"{NOM}-face.png", "left": f"{NOM}-profil.png", "back": f"{NOM}-dos.png", "right": f"{NOM}-profil-droit.png"}
imgs = {}
for k, f in vues.items():
    im = Image.open(os.path.join(DIR, f)).convert("RGBA")
    im = rembg(im.convert("RGB"))
    im.save(f"{OUT}/sans_fond_{k}.png")
    imgs[k] = im

mesh = None
try:
    pipe = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained(
        "tencent/Hunyuan3D-2mv", subfolder="hunyuan3d-dit-v2-mv", variant="fp16")
    mesh = pipe(image=imgs, num_inference_steps=50, octree_resolution=380,
                num_chunks=20000, generator=torch.manual_seed(12345), output_type="trimesh")[0]
    mesh = FloaterRemover()(mesh); mesh = DegenerateFaceRemover()(mesh)
    mesh.export(f"{OUT}/{NOM}_forme_brute.glb")
    mesh = FaceReducer()(mesh, max_facenum=60000)
    mesh.export(f"{OUT}/{NOM}_forme.glb")
    print("FORME OK", len(mesh.faces), "faces", round(time.time() - T0), "s", flush=True)
    del pipe; torch.cuda.empty_cache()
except Exception:
    traceback.print_exc()

if mesh is not None:
    try:
        sh("pip install -q --no-build-isolation .", cwd="/kaggle/h3d/hy3dgen/texgen/custom_rasterizer")
        sh("bash compile_mesh_painter.sh", cwd="/kaggle/h3d/hy3dgen/texgen/differentiable_renderer")
        from hy3dgen.texgen import Hunyuan3DPaintPipeline
        paint = Hunyuan3DPaintPipeline.from_pretrained("tencent/Hunyuan3D-2")
        try:
            paint.enable_model_cpu_offload()
        except Exception:
            pass
        tex = paint(mesh, image=imgs["front"])
        tex.export(f"{OUT}/{NOM}_texture.glb")
        print("TEXTURE OK", round(time.time() - T0), "s", flush=True)
    except Exception:
        traceback.print_exc()

print("FIN", round(time.time() - T0), "s")
