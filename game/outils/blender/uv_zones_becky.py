# Note dans un .json les triangles de texture de Becky, rangés par endroit du corps, pour finir_texture_becky.py.
# Commande : blender -b --factory-startup -P game/outils/blender/uv_zones_becky.py -- becky.fbx zones.json
import bpy, sys, json
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
o = next(x for x in bpy.data.objects if x.type == 'MESH')
uv = o.data.uv_layers.active.data
z = {n: [] for n in ("tete", "cou", "bras", "noeuds", "jambes", "pieds", "pan")}
z["visage"] = []   # [triangle de texture, positions (x, z) vues de face] : le visage est peint par projection
COUDE, MAIN = Vector((0.150, 0, 0.590)), Vector((0.245, 0, 0.42))
for p in o.data.polygons:
    c = o.matrix_world @ p.center
    x = abs(c.x)
    t = [tuple(round(k, 5) for k in uv[l].uv) for l in p.loop_indices]
    devant = c.y < 0
    if c.z > 0.83:
        z["tete"].append(t)
    if 0.79 < c.z < 0.872 and x < 0.05:
        z["cou"].append(t)
    n = o.matrix_world.to_3x3() @ p.normal
    if c.y < 0.03 and x < 0.10 and 0.83 < c.z < 1.03 and n.y < 0.35:
        z["visage"].append([t, [[round(k, 5) for k in (q.x, q.z)] for q in (o.matrix_world @ o.data.vertices[i].co for i in p.vertices)]])
    d = MAIN - COUDE
    k = max(-0.45, min(1.1, ((c.x if c.x > 0 else -c.x) - COUDE.x) * d.x / d.length_squared + (c.z - COUDE.z) * d.z / d.length_squared))
    q = COUDE + d * k
    if ((x - q.x) ** 2 + (c.z - q.z) ** 2) ** 0.5 < 0.05 and c.z < 0.67:
        z["bras"].append(t)
    if devant and 0.035 < x < 0.12 and 0.735 < c.z < 0.775:
        z["noeuds"].append(t)
    if c.z < 0.235 and x < 0.10:
        z["jambes"].append(t)
    # Pan arrière gauche du tablier, oublié par l'IA : même largeur que le droit.
    if c.y > -0.03 and 0.28 < c.z < 0.63 and 0.02 < c.x < 0.21:
        z["pan"].append([t, [[round(k, 5) for k in (q.x, q.z)] for q in (o.matrix_world @ o.data.vertices[i].co for i in p.vertices)]])
    if c.z < 0.075:
        z["pieds"].append(t)
json.dump(z, open(a[1], "w"))
print("ZONES", {k: len(v) for k, v in z.items()})
