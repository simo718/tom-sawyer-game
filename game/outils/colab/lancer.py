"""Exécuté dans le noyau Colab par `colab exec -f lancer.py --env SCRIPT=forme.py --env ARGS="tom"`.

Lance /content/<SCRIPT> dans un processus à part (aucun module déjà chargé ne gêne) et recopie
sa sortie ligne par ligne, pour que `colab exec` l'affiche au fur et à mesure.
"""
import os, shlex, subprocess, sys

script = os.environ["SCRIPT"]
args = shlex.split(os.environ.get("ARGS", ""))
p = subprocess.Popen([sys.executable, "-u", f"/content/{script}", *args], cwd="/content",
                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
for ligne in p.stdout:
    if "it/s]" in ligne or "s/it]" in ligne:  # barres de progression : trop bavardes
        continue
    print(ligne.rstrip()[:400], flush=True)
p.wait()
if p.returncode != 0:
    raise SystemExit(f"{script} a échoué (code {p.returncode})")
