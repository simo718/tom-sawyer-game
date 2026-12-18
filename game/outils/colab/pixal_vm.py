# Pixal3D (image -> personnage 3D texturé, licence MIT) sur une machine Colab gratuite (T4, 15 Go de mémoire vidéo, 12 Go de RAM).
# Ce fichier tourne SUR COLAB. Depuis le PC, passer par game/outils/colab_3d.py.
#
#   python pixal_vm.py installer
#   python pixal_vm.py generer <nom>    # /content/<nom>.png  ->  /content/sortie/<nom>.glb
#
# Le modèle est prévu pour une grosse carte récente. Ce qui le fait tenir sur une T4 :
#   - un seul des gros modèles en mémoire à la fois, lu depuis le disque quand son étape arrive (Paresseux) ;
#   - la T4 ne sait pas faire de bfloat16 : poids en float32, calcul en float16 par autocast, et retour en float32
#     pour un modèle dont les calculs débordent en float16 (plus lent, mais juste) ;
#   - attention « sdpa » (pas de flash-attn sur T4) ;
#   - convolutions 3D en « im2col » par morceaux : les noyaux Triton de FlexGEMM mettent une heure à se calibrer sur T4 ;
#   - natten remplacé par le même calcul en torch pur (attention_de_voisinage) ;
#   - briques CUDA compilées en C++20 (le torch de Colab l'exige).
import gc, glob, importlib.util, json, os, subprocess, sys, time, types

DEPOT = "/content/pixal"
ROUES = "/content/roues"
SORTIE = "/content/sortie"
T0 = time.time()


def dire(*a):
    print(f"[{time.time() - T0:6.0f} s]", *a, flush=True)


def sh(cmd, cwd=None):
    dire(">>", cmd)
    subprocess.run(cmd, shell=True, check=True, cwd=cwd)


# --------------------------------------------------------------------------- installation

BRIQUES = [  # (roue attendue, dépôt git, options de clone, sous-dossier)
    ("nvdiffrast", "https://github.com/NVlabs/nvdiffrast.git", "-b v0.4.0", "nvdiffrast"),
    ("flex_gemm", "https://github.com/JeffreyXiang/FlexGEMM.git", "", "FlexGEMM"),
    ("o_voxel", "https://github.com/microsoft/TRELLIS.2.git", "", "TRELLIS.2/o-voxel"),
    ("cumesh", "https://github.com/JeffreyXiang/CuMesh.git", "", "CuMesh"),
]


def installer():
    os.makedirs(SORTIE, exist_ok=True)
    os.makedirs(ROUES, exist_ok=True)
    if os.path.exists(f"{DEPOT}/.installe"):
        dire("INSTALLATION OK (déjà faite)")
        return
    if not os.path.isdir(DEPOT):
        sh(f"git clone -q --depth 1 https://github.com/TencentARC/Pixal3D.git {DEPOT}")
    sh('pip install -q "transformers==4.57.3" "huggingface-hub<1.0" ninja easydict kornia timm zstandard plyfile '
       "trimesh einops imageio imageio-ffmpeg opencv-python-headless rembg onnxruntime")
    sh("pip install -q --no-deps git+https://github.com/EasternJournalist/utils3d.git@9a4eb15e4021b67b12c460c7057d642626897ec8")
    env = "TORCH_CUDA_ARCH_LIST=7.5 MAX_JOBS=2"
    os.makedirs("/content/ext", exist_ok=True)
    for nom, url, options, dossier in BRIQUES:
        if glob.glob(f"{ROUES}/{nom}-*.whl"):
            dire(nom, ": déjà compilé")
            continue
        racine = dossier.split("/")[0]
        if not os.path.isdir(f"/content/ext/{racine}"):
            sh(f"git clone -q --depth 1 --recursive {options} {url} /content/ext/{racine}")
        sh(f"sed -i -e 's/std=c++17/std=c++20/g' -e 's/std=c++11/std=c++20/g' /content/ext/{dossier}/setup.py")
        sh(f"{env} pip wheel -q --no-build-isolation --no-deps -w {ROUES} /content/ext/{dossier}")
    sh(f"pip install -q --no-deps --force-reinstall {ROUES}/*.whl")
    open(f"{DEPOT}/.installe", "w").close()
    dire("INSTALLATION OK")


# --------------------------------------------------------------------------- adaptations à la T4

def attention_de_voisinage(self, q, k, v, image=None, return_weights=False, **_):
    """Remplace CrossAttention.forward de NAF (natten.na2d) par le même calcul en torch.

    q est en haute résolution, k et v en basse résolution. Avec une dilatation égale au facteur d'agrandissement,
    chaque pixel regarde les 9x9 cases basse résolution autour de la sienne (fenêtre décalée aux bords)."""
    import torch
    _, C, H, W = q.shape
    h, w = k.shape[-2:]
    dh, dw = H // h, W // w
    n, K = self.num_heads, self.kernel_size[0]
    c, cv = C // n, v.shape[1] // n
    qs = q[0].reshape(n, c, h, dh, w, dw)
    kf = k[0].reshape(n, c, h * w).float()
    vf = v[0].reshape(n, cv, h * w).float()

    def voisins(L):
        debut = (torch.arange(L, device=q.device) - K // 2).clamp(0, L - K)
        return debut[:, None] + torch.arange(K, device=q.device)

    nh, nw = voisins(h), voisins(w)
    out = torch.empty(n, cv, h, dh, w, dw, device=q.device)
    for a in range(0, h, 2):
        idx = (nh[a:a + 2, None, :, None] * w + nw[None, :, None, :]).reshape(-1, K * K)
        r = idx.shape[0] // w
        qq = qs[:, :, a:a + r].permute(0, 2, 4, 3, 5, 1).reshape(n, r * w, dh * dw, c).float()
        att = ((qq @ kf[:, :, idx].permute(0, 2, 1, 3)) * self.scale).softmax(-1)
        o = att @ vf[:, :, idx].permute(0, 2, 3, 1)
        out[:, :, a:a + r] = o.reshape(n, r, w, dh, dw, cv).permute(0, 5, 1, 3, 2, 4)
    return out.reshape(1, n * cv, H, W)


def convolution_par_morceaux(feats, cache, weight, bias=None):
    """Remplace les noyaux Triton de FlexGEMM : on rassemble les 27 voisins de chaque voxel puis une multiplication
    de matrices, par paquets de voxels pour ne pas remplir la mémoire vidéo."""
    import torch
    Co, Ci = weight.shape[0], weight.shape[-1]
    voisins = cache["neighbor_map"].view(torch.int32)  # -1 = pas de voisin
    N, V = voisins.shape
    w = weight.reshape(Co, V * Ci).t()
    out = torch.empty(N, Co, device=feats.device, dtype=feats.dtype)
    pas = max(1024, (128 << 20) // (V * Ci))
    for a in range(0, N, pas):
        idx = voisins[a:a + pas].long()
        colonnes = feats[idx.clamp_min(0)]
        colonnes.masked_fill_((idx < 0)[..., None], 0)
        morceau = colonnes.reshape(-1, V * Ci) @ w
        out[a:a + pas] = morceau if bias is None else morceau + bias
    return out


def liberer():
    import ctypes, torch
    gc.collect()
    torch.cuda.empty_cache()
    ctypes.CDLL("libc.so.6").malloc_trim(0)


def preparer_pixal():
    os.environ["ATTN_BACKEND"] = "sdpa"
    os.chdir(DEPOT)
    sys.path.insert(0, DEPOT)
    import torch, transformers
    from huggingface_hub import hf_hub_download
    from safetensors import safe_open

    class Paresseux(torch.nn.Module):
        """Un modèle de Pixal3D qui n'est lu qu'au moment de .to('cuda') et disparaît au .cpu()."""

        def __init__(self, chemin):
            super().__init__()
            morceaux = chemin.split("/")
            depot, nom = "/".join(morceaux[:2]), "/".join(morceaux[2:])
            d = self.__dict__
            d["nom"] = nom
            d["cfg"] = json.load(open(hf_hub_download(depot, f"{nom}.json")))
            d["depot"] = depot
            d["m"] = None
            d["reglages"] = {}
            d["demi"] = "dtype" in d["cfg"]["args"]
            d["in_channels"] = d["cfg"]["args"].get("in_channels")
            d["resolution"] = d["cfg"]["args"].get("resolution")

        def __setattr__(self, cle, valeur):
            if cle == "low_vram":
                self.__dict__["reglages"]["low_vram"] = valeur
                if self.__dict__["m"] is not None:
                    self.__dict__["m"].low_vram = valeur
            else:
                super().__setattr__(cle, valeur)

        def set_resolution(self, r):
            self.__dict__["reglages"]["resolution"] = r
            if self.__dict__["m"] is not None:
                self.__dict__["m"].set_resolution(r)

        def to(self, device, *a, **k):
            if torch.device(device).type != "cuda" or self.__dict__["m"] is not None:
                return self
            import pixal3d.models as modeles
            t = time.time()
            liberer()
            fichier = hf_hub_download(self.depot, f"{self.nom}.safetensors")
            args = dict(self.cfg["args"])
            if "dtype" in args:
                args["dtype"] = "float32"  # poids entiers ; les gros calculs passent en float16 par autocast (forward)
            m = getattr(modeles, self.cfg["name"])(**args)
            etat = m.state_dict()
            lus = set()
            with safe_open(fichier, framework="pt") as f:
                for cle in f.keys():
                    if cle in etat:
                        etat[cle].copy_(f.get_tensor(cle))
                        lus.add(cle)
            manquants = [cle for cle in etat if cle not in lus]
            del etat
            m.eval().cuda()
            if "resolution" in self.reglages:
                m.set_resolution(self.reglages["resolution"])
            if "low_vram" in self.reglages:
                m.low_vram = self.reglages["low_vram"]
            self.__dict__["m"] = m
            liberer()
            dire(f"chargé {self.nom} en {time.time() - t:.0f} s ({len(manquants)} tenseurs non lus)")
            return self

        def cpu(self):
            if self.__dict__["m"] is not None:
                self.__dict__["m"] = None
                liberer()
                dire(f"libéré {self.nom}, mémoire vidéo max {torch.cuda.max_memory_allocated() / 1e9:.1f} Go")
                torch.cuda.reset_peak_memory_stats()
            return self

        def forward(self, *a, **k):
            if "dtype" not in self.cfg["args"]:
                return self.m(*a, **k)

            def finie(t):
                return bool(torch.isfinite(t.feats if hasattr(t, "feats") else t).all())

            if self.demi:
                with torch.autocast("cuda", dtype=torch.float16):
                    sortie = self.m(*a, **k)
                if finie(sortie):
                    return sortie.replace(sortie.feats.float()) if hasattr(sortie, "feats") else sortie.float()
                dire(f"{self.nom} déborde en float16, je le passe en float32")
                self.__dict__["demi"] = False
                del sortie
                torch.cuda.empty_cache()
            sortie = self.m(*a, **k)
            if not finie(sortie):
                entrees = [finie(x) for x in a if torch.is_tensor(x) or hasattr(x, "feats")]
                sys.exit(f"ÉCHEC : {self.nom} donne des NaN même en float32 (entrées finies : {entrees})")
            return sortie

        def upsample(self, *a, **k):
            return self.m.upsample(*a, **k)

    import pixal3d.modules.sparse.conv.config as config_conv
    from flex_gemm.ops.spconv.submanifold_conv3d import SubMConv3dFunction
    config_conv.FLEX_GEMM_ALGO = "explicit_gemm"
    SubMConv3dFunction._sparse_submanifold_conv_forward = staticmethod(convolution_par_morceaux)

    import pixal3d.models
    pixal3d.models.from_pretrained = lambda chemin, **k: Paresseux(chemin)

    # Le détourage est fait avant (rembg) : on n'a pas besoin de celui de Pixal3D, dont le modèle est sous accès restreint.
    import pixal3d.pipelines.rembg as detourage

    class SansDetourage:
        def __init__(self, *a, **k): pass
        def to(self, *a): pass
        def cpu(self): pass

    detourage.BiRefNet = SansDetourage

    # Les quatre extracteurs d'image partagent le même DINOv3 et le même NAF.
    charger_dino = transformers.DINOv3ViTModel.from_pretrained
    dinos = {}

    def un_seul_dino(nom, *a, **k):
        if nom not in dinos:
            dinos[nom] = charger_dino(nom, *a, **k)
        return dinos[nom]

    transformers.DINOv3ViTModel.from_pretrained = un_seul_dino

    faux_natten = types.ModuleType("natten")
    faux_natten.na2d = None
    faux_natten.__spec__ = importlib.util.spec_from_loader("natten", loader=None)
    sys.modules["natten"] = faux_natten
    charger_hub = torch.hub.load
    nafs = {}

    def un_seul_naf(depot, nom, *a, **k):
        if (depot, nom) not in nafs:
            naf = charger_hub(depot, nom, *a, **k)
            type(naf.upsampler).forward = attention_de_voisinage
            nafs[(depot, nom)] = naf
        return nafs[(depot, nom)]

    torch.hub.load = un_seul_naf

    import inference
    return inference.init_pipeline(inference.MODEL_PATH, low_vram=True), inference


# --------------------------------------------------------------------------- génération

def finir(glb):
    """Met le personnage d'aplomb (Pixal3D le sort penché d'une quinzaine de degrés) et lui donne une matière mate."""
    import numpy as np, trimesh
    if os.environ.get("REDRESSER", "1") == "1":
        p = glb.vertices  # glTF : Y vers le haut, Z = profondeur
        bas, haut = p[:, 1].min(), p[:, 1].max()
        h = (p[:, 1] - bas) / (haut - bas)
        jambes, torse = p[(h > 0.10) & (h < 0.25)], p[(h > 0.55) & (h < 0.70)]
        d = torse.mean(0) - jambes.mean(0)
        angle = np.arctan2(d[2], d[1])
        if abs(angle) < np.radians(30):
            glb.apply_transform(trimesh.transformations.rotation_matrix(-angle, [1, 0, 0]))
            dire(f"redressé de {np.degrees(angle):.1f} degrés")
    glb.apply_transform(trimesh.transformations.rotation_matrix(np.pi, [0, 1, 0]))  # de face, comme Hunyuan et Hyper3D
    mat = glb.visual.material
    mat.metallicRoughnessTexture = None
    mat.metallicFactor = 0.0
    mat.roughnessFactor = 1.0
    # Pixal3D peint trop sombre : on remonte la luminosité, sans toucher à la teinte ni à la saturation (CLARTE=1 : brut)
    from PIL import Image
    x = np.asarray(mat.baseColorTexture.convert("RGB"), np.float32) / 255
    v = x.max(-1, keepdims=True).clip(1e-4)
    x *= np.power(v, float(os.environ.get("CLARTE", "0.6"))) / v
    mat.baseColorTexture = Image.fromarray((x.clip(0, 1) * 255 + 0.5).astype(np.uint8))
    return glb


def detourer(nom):
    from PIL import Image
    brut = Image.open(f"/content/{nom}.png")
    if brut.mode == "RGBA" and brut.getextrema()[3][0] < 255:
        return brut
    from rembg import new_session, remove
    image = remove(brut.convert("RGB"), session=new_session("isnet-general-use"))
    image.save(f"{SORTIE}/{nom}-detoure.png")
    return image


def generer(nom):
    os.makedirs(SORTIE, exist_ok=True)
    image = detourer(nom)
    dire("image détourée")
    pipe, inference = preparer_pixal()
    import numpy as np, o_voxel, torch

    champ = float(os.environ.get("CHAMP", "0.2"))  # ouverture de la caméra en radians : petite = dessin « à plat »
    distance = inference.distance_from_fov(champ, torch.tensor([-1.0, 0.0, 0.0]), torch.tensor([0, 511]), 1.0, 512)
    camera = {"camera_angle_x": champ, "distance": distance["distance_from_x"], "mesh_scale": 1.0}

    maillages, (_, _, res) = pipe.run(
        pipe.preprocess_image(image), camera_params=camera, seed=int(os.environ.get("GRAINE", "42")),
        preprocess_image=False, return_latent=True, pipeline_type="1024_cascade",
        max_num_tokens=int(os.environ.get("JETONS", "49152")))
    m = maillages[0]
    dire(f"surface : {len(m.vertices)} sommets, {len(m.faces)} faces, couleurs finies : {bool(torch.isfinite(m.attrs).all())}")
    if len(m.faces) == 0:
        sys.exit("ÉCHEC : aucune surface produite")
    liberer()

    glb = o_voxel.postprocess.to_glb(
        vertices=m.vertices, faces=m.faces, attr_volume=m.attrs, coords=m.coords, attr_layout=pipe.pbr_attr_layout,
        grid_size=res, aabb=[[-0.5, -0.5, -0.5], [0.5, 0.5, 0.5]],
        decimation_target=int(os.environ.get("FACES", "200000")), texture_size=2048,
        remesh=True, remesh_band=1, remesh_project=0, use_tqdm=False)
    glb.apply_transform(np.array([[-1, 0, 0, 0], [0, 0, -1, 0], [0, -1, 0, 0], [0, 0, 0, 1]], dtype=np.float64))
    glb = finir(glb)
    glb.export(f"{SORTIE}/{nom}.glb")
    dire(f"MODELE OK {len(glb.faces)} faces")


if __name__ == "__main__":
    if sys.argv[1] == "installer":
        installer()
    else:
        generer(sys.argv[2])
