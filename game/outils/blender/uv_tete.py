# Repère les zones « tête » (visage, cheveux) et « chapeau » d'un modèle IA de 1,1 m (sortie de preparer_ia.py) et note leurs
# coordonnées de texture dans un .json, pour finir_texture_huck.py. Réglé sur Huck (bord du chapeau penché vers l'arrière).
# Commande : blender -b --factory-startup -P game/outils/blender/uv_tete.py -- huck.fbx zones.json
import bpy, sys, json
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
o = next(x for x in bpy.data.objects if x.type == 'MESH')
uv = o.data.uv_layers.active.data
z = {"tete": [], "chapeau": []}
for p in o.data.polygons:
    c = p.center
    if c.z < 0.835:
        continue
    t = [(uv[l].uv.x, uv[l].uv.y) for l in p.loop_indices]
    bord = 0.943 - 0.36 * c.y   # plan du bord du chapeau
    chapeau = c.z > bord - 0.012 or abs(c.x) > 0.125 or c.y > 0.135
    z["chapeau" if chapeau else "tete"].append(t)
json.dump(z, open(a[1], "w"))
print("ZONES", {k: len(v) for k, v in z.items()})
