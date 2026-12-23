# Remplace l'image de couleur d'un .glb sans rien toucher d'autre (squelette, animations, forme).
#   python game/outils/changer_texture_glb.py modele.glb nouvelle.png
# Le jeu lit ensuite <modele>_<nom>.png à côté du .glb : relancer « godot --headless --path . --import ».
import json
import struct
import sys

glb, png = sys.argv[1:3]
d = open(glb, "rb").read()
n = struct.unpack("<I", d[12:16])[0]
j = json.loads(d[20:20 + n])
binaire = d[20 + n + 8:]
nouvelle = open(png, "rb").read()
assert len(j["images"]) == 1, "une seule image attendue"
cible = j["images"][0]["bufferView"]
sortie = b""
for i, v in enumerate(j["bufferViews"]):
    bloc = nouvelle if i == cible else binaire[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
    sortie += b"\0" * (-len(sortie) % 4)
    v["byteOffset"], v["byteLength"] = len(sortie), len(bloc)
    sortie += bloc
sortie += b"\0" * (-len(sortie) % 4)
j["buffers"][0]["byteLength"] = len(sortie)
t = json.dumps(j, separators=(",", ":")).encode()
t += b" " * (-len(t) % 4)
open(glb, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(sortie)) + struct.pack("<II", len(t), 0x4E4F534A) + t
                      + struct.pack("<II", len(sortie), 0x004E4942) + sortie)
print("OK", glb, len(nouvelle), "octets d'image")
