# Hunyuan3D 2.1 (dernière version open source) sur une machine Colab gratuite (T4, 15 Go de mémoire vidéo, 12 Go de RAM).
# Ce fichier tourne SUR COLAB. Depuis le PC, passer par game/outils/colab_3d.py --hunyuan.
#
#   python hunyuan_vm.py installer
#   python hunyuan_vm.py forme   <nom>    # /content/<nom>.png   -> /content/sortie/<nom>-forme.glb
#   python hunyuan_vm.py texture <nom>    # <nom>-forme.glb      -> /content/sortie/<nom>.glb
#
# Forme et texture sont deux lancements séparés : ensemble elles demandent 29 Go de mémoire vidéo.
import os, subprocess, sys, time, types

DEPOT = "/content/h3d"
SORTIE = "/content/sortie"
T0 = time.time()


def dire(*a):
    print(f"[{time.time() - T0:6.0f} s]", *a, flush=True)


def sh(cmd, cwd=None):
    dire(">>", cmd)
    subprocess.run(cmd, shell=True, check=True, cwd=cwd)


def installer():
    os.makedirs(SORTIE, exist_ok=True)
    if os.path.exists(f"{DEPOT}/.installe"):
        dire("INSTALLATION OK (déjà faite)")
        return
    if not os.path.isdir(DEPOT):
        sh(f"git clone -q --depth 1 https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1.git {DEPOT}")
    # Pas le requirements.txt de Tencent : il épingle numpy 1.24, bpy 4.0... impossibles en Python 3.13.
    # On garde le torch de Colab et on n'ajoute que ce qui sert.
    sh('pip install -q "diffusers==0.30.3" "transformers==4.46.3" "huggingface-hub<0.31" "accelerate<1.2" '
       "einops omegaconf trimesh pymeshlab scikit-image pytorch-lightning timm xatlas pybind11 pygltflib "
       "torchdiffeq spandrel rembg onnxruntime fast-simplification")
    env = 'TORCH_CUDA_ARCH_LIST=7.5 MAX_JOBS=2'
    sh(f"{env} pip install -q --no-build-isolation .", cwd=f"{DEPOT}/hy3dpaint/custom_rasterizer")
    sh("c++ -O3 -shared -std=c++11 -fPIC $(python -m pybind11 --includes) mesh_inpaint_processor.cpp "
       "-o mesh_inpaint_processor$(python -c 'import sysconfig; print(sysconfig.get_config_var(\"EXT_SUFFIX\"))')",
       cwd=f"{DEPOT}/hy3dpaint/DifferentiableRenderer")
    os.makedirs(f"{DEPOT}/hy3dpaint/ckpt", exist_ok=True)
    sh("wget -q -nc https://github.com/xinntao/Real-ESRGAN/releases/download/v0.1.0/RealESRGAN_x4plus.pth",
       cwd=f"{DEPOT}/hy3dpaint/ckpt")
    open(f"{DEPOT}/.installe", "w").close()
    dire("INSTALLATION OK")


def image_detouree(nom):
    from PIL import Image
    chemin = f"{SORTIE}/{nom}-detoure.png"
    if not os.path.exists(chemin):
        from rembg import remove
        remove(Image.open(f"/content/{nom}.png").convert("RGB")).save(chemin)
    return Image.open(chemin).convert("RGBA")


def forme(nom):
    import functools, torch
    os.makedirs(SORTIE, exist_ok=True)
    if os.path.exists(f"{SORTIE}/{nom}-detoure.png"):
        os.remove(f"{SORTIE}/{nom}-detoure.png")  # l'image a pu changer depuis le dernier essai
    img = image_detouree(nom)
    dire("image détourée")
    sys.path.insert(0, f"{DEPOT}/hy3dshape")
    from hy3dshape.pipelines import Hunyuan3DDiTFlowMatchingPipeline
    from hy3dshape.postprocessors import DegenerateFaceRemover, FaceReducer, FloaterRemover

    # 3,3 milliards de paramètres : en float32 sur le processeur (le défaut) ça ferait 13 Go de RAM.
    lire = torch.load
    torch.load = functools.partial(lire, mmap=True)
    torch.set_default_dtype(torch.float16)
    pipe = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained("tencent/Hunyuan3D-2.1")
    torch.set_default_dtype(torch.float32)
    torch.load = lire
    dire("modèle de forme chargé")

    mesh = pipe(image=img, num_inference_steps=50, octree_resolution=384, num_chunks=8000,
                generator=torch.manual_seed(1234), output_type="trimesh")[0]
    if mesh is None:
        sys.exit("ÉCHEC : Hunyuan n'a produit aucune surface")
    mesh = FloaterRemover()(mesh)
    mesh = DegenerateFaceRemover()(mesh)
    mesh.export(f"{SORTIE}/{nom}-forme-brute.glb")
    dire("forme brute", len(mesh.faces), "faces")
    mesh = FaceReducer()(mesh, max_facenum=40000)
    mesh.export(f"{SORTIE}/{nom}-forme.glb")
    dire("FORME OK", len(mesh.faces), "faces")


def texture(nom):
    import numpy as np, torch, trimesh
    from PIL import Image
    img = image_detouree(nom)
    os.chdir(DEPOT)  # les chemins de config de Tencent sont relatifs
    sys.path.insert(0, f"{DEPOT}/hy3dpaint")
    sys.modules["bpy"] = types.ModuleType("bpy")  # ne sert qu'à leur export GLB, qu'on fait avec trimesh

    # Agrandisseur RealESRGAN chargé par spandrel (basicsr ne s'installe plus).
    class Agrandisseur:
        def __init__(self, config):
            from spandrel import ModelLoader
            self.m = ModelLoader().load_from_file(config.realesrgan_ckpt_path).half().cuda().eval()

        @torch.no_grad()
        def __call__(self, image):
            x = torch.from_numpy(np.array(image.convert("RGB"))).permute(2, 0, 1)[None].half().cuda() / 255
            y = self.m(x).clamp(0, 1)[0].permute(1, 2, 0).float().cpu().numpy()
            torch.cuda.empty_cache()
            return Image.fromarray((y * 255).round().astype("uint8"))

    faux = types.ModuleType("utils.image_super_utils")
    faux.imageSuperNet = Agrandisseur
    sys.modules["utils.image_super_utils"] = faux

    from textureGenPipeline import Hunyuan3DPaintConfig, Hunyuan3DPaintPipeline
    vues = int(os.environ.get("VUES", "6"))
    taille = int(os.environ.get("TAILLE", "512"))
    conf = Hunyuan3DPaintConfig(max_num_view=vues, resolution=taille)
    conf.realesrgan_ckpt_path = f"{DEPOT}/hy3dpaint/ckpt/RealESRGAN_x4plus.pth"
    # Même précaution que pour la forme, sinon la machine (12 Go de RAM) tue le programme au chargement.
    lire = torch.load

    def lire_econome(f, *a, **k):
        if isinstance(f, (str, os.PathLike)):
            k["mmap"] = True
        return lire(f, *a, **k)

    torch.load = lire_econome
    torch.set_default_dtype(torch.float16)
    peintre = Hunyuan3DPaintPipeline(conf)
    torch.set_default_dtype(torch.float32)
    torch.load = lire
    dire(f"modèles de texture chargés ({vues} vues, {taille} px)")

    travail = f"/content/travail-{nom}"
    os.makedirs(travail, exist_ok=True)
    trimesh.load(f"{SORTIE}/{nom}-forme.glb", force="mesh").export(f"{travail}/forme.obj")
    obj = peintre(mesh_path=f"{travail}/forme.obj", image_path=img, output_mesh_path=f"{travail}/peint.obj",
                  use_remesh=False, save_glb=False)
    dire("peinture finie")

    m = trimesh.load(obj, force="mesh", process=False)
    couleur = Image.open(obj.replace(".obj", ".jpg")).convert("RGB")
    m.visual = trimesh.visual.TextureVisuals(uv=m.visual.uv, material=trimesh.visual.material.PBRMaterial(
        baseColorTexture=couleur, metallicFactor=0.0, roughnessFactor=1.0))
    m.export(f"{SORTIE}/{nom}.glb")
    dire("TEXTURE OK", "mémoire vidéo max", round(torch.cuda.max_memory_allocated() / 1e9, 1), "Go")


if __name__ == "__main__":
    etape = sys.argv[1]
    {"installer": installer, "forme": lambda: forme(sys.argv[2]), "texture": lambda: texture(sys.argv[2])}[etape]()
