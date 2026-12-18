"""Fabrique des personnages en 3D sur Google Colab (carte graphique gratuite), avec Pixal3D.

    python game/outils/colab_3d.py ben
    python game/outils/colab_3d.py ben john boulanger epicier

Pour chaque nom : envoie references/concept/personnages/<nom>-face.png sur Colab, fabrique le modèle texturé
et le range dans game/modeles/ia/<nom>-pixal3d/<nom>.glb. La machine Colab est éteinte à la fin
(ajouter --garder pour la laisser allumée entre deux essais).
L'ancien modèle reste disponible avec --hunyuan (Hunyuan3D 2.1, résultat dans <nom>-colab/).

Il faut le Colab CLI connecté au compte Google (~/.colab-cli). Le travail sur Colab est dans colab/pixal_vm.py.
Les quatre briques CUDA de Pixal3D mettent ~40 min à compiler : la première fois, elles sont gardées dans
~/.colab-cli/roues-pixal3d puis renvoyées telles quelles aux machines suivantes.
"""
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

RACINE = Path(__file__).resolve().parents[2]
COLAB = Path.home() / ".colab-cli" / "Scripts" / "colab.exe"
ROUES = Path.home() / ".colab-cli" / "roues-pixal3d"
ENV = {**os.environ, "PYTHONIOENCODING": "utf-8", "PYTHONUTF8": "1"}

MODELES = {
    "pixal": {"script": "pixal_vm.py", "etapes": ["generer"], "dossier": "{}-pixal3d"},
    "hunyuan": {"script": "hunyuan_vm.py", "etapes": ["forme", "texture"], "dossier": "{}-colab"},
}
MODELE = "hunyuan" if "--hunyuan" in sys.argv else "pixal"
SESSION = MODELE
SCRIPT = MODELES[MODELE]["script"]


def colab(*args, delai=180):
    r = subprocess.run([str(COLAB), *map(str, args)], capture_output=True, env=ENV, timeout=delai)
    sortie = (r.stdout + r.stderr).decode("utf-8", errors="replace")
    return r.returncode, sortie


def executer(code):
    """Lance quelques lignes de Python sur la machine Colab et rend ce qu'elles affichent."""
    with tempfile.NamedTemporaryFile("w", suffix=".py", delete=False, encoding="utf-8") as f:
        f.write(code)
    try:
        return colab("exec", "-s", SESSION, "-f", f.name, "--timeout", "90", delai=120)[1]
    finally:
        os.unlink(f.name)


def envoyer(local, distant):
    sortie = colab("upload", "-s", SESSION, local, distant, delai=600)[1]
    if "Uploaded" not in sortie:
        sys.exit(f"Envoi de {Path(local).name} raté :\n{sortie}")


def recuperer(distant, local):
    sortie = colab("download", "-s", SESSION, distant, local, delai=600)[1]
    if "Downloaded" not in sortie:
        sys.exit(f"Téléchargement de {Path(local).name} raté :\n{sortie}")


def etape(*mots, minutes=45):
    """Lance une étape du script Colab en arrière-plan et attend qu'elle finisse."""
    print(f"--- {' '.join(mots)}", flush=True)
    cmd = f"python -u /content/{SCRIPT} {' '.join(mots)} > /content/journal.txt 2>&1; echo $? > /content/code"
    executer("import os, subprocess\n"
             "if os.path.exists('/content/code'): os.remove('/content/code')\n"
             f"subprocess.Popen({cmd!r}, shell=True, start_new_session=True)\n")
    debut, silences = time.time(), 0
    while True:
        time.sleep(20)
        try:
            r = executer("import os\nprint('CODE=' + (open('/content/code').read().strip() if os.path.exists('/content/code') else ''))")
        except subprocess.TimeoutExpired:
            r = ""
        if "CODE=" not in r:
            silences += 1
            if silences >= 6:
                sys.exit("Colab ne répond plus (machine reprise par Google ?). Relancer plus tard.")
            continue
        silences = 0
        code = r.split("CODE=", 1)[1].split()
        if code:
            break
        if time.time() - debut > minutes * 60:
            sys.exit(f"L'étape « {' '.join(mots)} » dure depuis plus de {minutes} minutes, j'arrête.")
    if code[0] != "0":
        print(executer("print(open('/content/journal.txt', errors='replace').read()[-3000:])"))
        sys.exit(f"L'étape « {' '.join(mots)} » a échoué (voir au-dessus).")
    print(f"    fini en {round((time.time() - debut) / 60)} min", flush=True)


def installer():
    if MODELE != "pixal":
        etape("installer")
        return
    gardees = sorted(ROUES.glob("*.whl"))
    present = "OUI" in executer("import os\nos.makedirs('/content/roues', exist_ok=True)\n"
                                "print('OUI' if os.path.exists('/content/pixal/.installe') else 'NON')")
    if not present:
        for roue in gardees:
            envoyer(roue, f"/content/roues/{roue.name}")
    etape("installer", minutes=90)
    if not gardees:
        ROUES.mkdir(parents=True, exist_ok=True)
        noms = executer("import os\nprint('\\n'.join(os.listdir('/content/roues')))").split()
        for nom in noms:
            if nom.endswith(".whl"):
                recuperer(f"/content/roues/{nom}", ROUES / nom)


def main():
    noms = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not noms:
        sys.exit(__doc__)
    images = {n: RACINE / "references" / "concept" / "personnages" / f"{n}-face.png" for n in noms}
    for n, image in images.items():
        if not image.exists():
            sys.exit(f"Il manque la vue de face de {n} : {image}")

    if f"[{SESSION}]" not in colab("sessions")[1]:
        print("--- ouverture d'une machine Colab avec carte graphique", flush=True)
        sortie = colab("new", "-s", SESSION, "--gpu", "T4")[1]
        if "READY" not in sortie:
            sys.exit("Colab n'a pas donné de carte graphique (quota gratuit épuisé ?). Réessayer plus tard.\n" + sortie)
    try:
        envoyer(Path(__file__).resolve().parent / "colab" / SCRIPT, f"/content/{SCRIPT}")
        installer()
        for n, image in images.items():
            envoyer(image, f"/content/{n}.png")
            for e in MODELES[MODELE]["etapes"]:
                etape(e, n)
            dossier = RACINE / "game" / "modeles" / "ia" / MODELES[MODELE]["dossier"].format(n)
            dossier.mkdir(parents=True, exist_ok=True)
            recuperer(f"/content/sortie/{n}.glb", dossier / f"{n}.glb")
            print(f"=== {n} est prêt : {dossier / f'{n}.glb'}", flush=True)
    finally:
        if "--garder" not in sys.argv:
            colab("stop", "-s", SESSION)
            print("--- machine Colab éteinte", flush=True)


if __name__ == "__main__":
    main()
