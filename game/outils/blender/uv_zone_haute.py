# Note dans un .json les triangles de texture de la tête (au-dessus d'une hauteur) et du torse (là où passent les bretelles),
# pour finir_texture_ben.py.
# Commande : blender -b --factory-startup -P game/outils/blender/uv_zone_haute.py -- perso.fbx zones.json hauteur_m
import bpy, sys, json
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
o = next(x for x in bpy.data.objects if x.type == 'MESH')
uv = o.data.uv_layers.active.data
z = {"tete": [], "torse": [], "pantalon": []}
for p in o.data.polygons:
    c = o.matrix_world @ p.center
    t = [tuple(uv[l].uv) for l in p.loop_indices]
    if c.z > float(a[2]):
        z["tete"].append(t)
    if abs(c.x) < 0.168 and 0.48 < c.z < 0.86:
        z["torse"].append(t)
    if abs(c.x) < 0.18 and 0.20 < c.z < 0.48:
        z["pantalon"].append(t)
json.dump(z, open(a[1], "w"))
print("ZONES", {k: len(v) for k, v in z.items()})
