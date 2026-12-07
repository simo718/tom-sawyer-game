"""Installe Hunyuan3D 2 sur une machine Colab (lancé par `colab exec -f installer.py`).

Chaque commande tourne dans un processus à part : pas besoin de redémarrer la session après.
Les versions sont figées parce que les plus récentes cassent Hunyuan3D 2 :
transformers 5 renomme les poids de l'encodeur d'images, diffusers 0.42 exige un huggingface-hub trop récent.
"""
import os, subprocess, time

DEBUT = time.time()


def lancer(commande, dossier="/content"):
    print(f"[{time.time() - DEBUT:4.0f} s] {commande}", flush=True)
    r = subprocess.run(commande, shell=True, cwd=dossier, capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout[-1500:], r.stderr[-3000:], flush=True)
        raise SystemExit(f"ÉCHEC : {commande}")


if not os.path.exists("/content/Hunyuan3D-2"):
    lancer("git clone -q --depth 1 https://github.com/Tencent-Hunyuan/Hunyuan3D-2.git")
D = "/content/Hunyuan3D-2"
lancer("pip install -q -r requirements.txt", D)
lancer("pip install -q -e .", D)
lancer('pip install -q "transformers<5" "diffusers==0.35.2"', D)
lancer("pip install -q --no-build-isolation .", D + "/hy3dgen/texgen/custom_rasterizer")
lancer("pip install -q --no-build-isolation .", D + "/hy3dgen/texgen/differentiable_renderer")
# Le « peintre » (texture) fabrique son réseau en pleine précision (7,3 Go) puis charge d'un bloc un fichier
# de 7,3 Go à côté : 14,6 Go pour 12 Go de RAM sur la T4 gratuite -> processus tué (code -9).
# Correction : passer le réseau en demi-précision AVANT de le remplir, et lire le fichier en mmap (page par page).
MODULES = D + "/hy3dgen/texgen/hunyuanpaint/unet/modules.py"
texte = open(MODULES, encoding="utf-8").read()
avant = """        unet_ckpt = torch.load(unet_ckpt_path, map_location='cpu', weights_only=True)
        unet.load_state_dict(unet_ckpt, strict=True)
        unet = unet.to(torch_dtype)"""
apres = """        unet = unet.to(torch_dtype)  # corrigé pour Colab : demi-précision d'abord
        unet_ckpt = torch.load(unet_ckpt_path, map_location='cpu', weights_only=True, mmap=True)
        unet.load_state_dict(unet_ckpt, strict=True)
        del unet_ckpt"""
if avant in texte:
    open(MODULES, "w", encoding="utf-8").write(texte.replace(avant, apres))
    print("Correctif mémoire du peintre appliqué.", flush=True)
elif apres not in texte:
    raise SystemExit("Le code du peintre a changé : correctif mémoire à revoir (modules.py).")
os.makedirs("/content/vues", exist_ok=True)
os.makedirs("/content/sortie", exist_ok=True)
print(f"INSTALLATION OK en {time.time() - DEBUT:.0f} s", flush=True)
