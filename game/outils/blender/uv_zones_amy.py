# Note dans un .json les triangles de texture d'Amy, rangés par endroit du corps, pour finir_texture_amy.py.
# Commande : blender -b --factory-startup -P game/outils/blender/uv_zones_amy.py -- amy.fbx zones.json
import bpy, sys, json
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
o = next(x for x in bpy.data.objects if x.type == 'MESH')
uv = o.data.uv_layers.active.data
z = {n: [] for n in ("tete", "cou", "bras", "jambes", "pieds", "haut", "queue", "col", "oreille", "ruban", "nuque", "derriere", "visage", "jupe", "meches")}   # visage : [triangle, positions (x, z)], peint par projection
COUDE, MAIN = Vector((0.146, 0, 0.584)), Vector((0.215, 0, 0.42))
d = MAIN - COUDE
for p in o.data.polygons:
    c = o.matrix_world @ p.center
    n = o.matrix_world.to_3x3() @ p.normal
    x = abs(c.x)
    t = [tuple(round(k, 5) for k in uv[l].uv) for l in p.loop_indices]
    if c.z > 0.815:
        z["tete"].append(t)
    if 0.78 < c.z < 0.83 and x < 0.05:
        z["cou"].append(t)
    if c.z > 0.7:
        z["haut"].append(t)
    if c.y < 0.02 and x < 0.112 and 0.80 < c.z < 1.045 and n.y < 0.35:
        z["visage"].append([t, [[round(k, 5) for k in (q.x, q.z)] for q in (o.matrix_world @ o.data.vertices[i].co for i in p.vertices)]])
    k = max(-0.4, min(1.1, ((x - COUDE.x) * d.x + (c.z - COUDE.z) * d.z) / d.length_squared))
    q = COUDE + d * k
    if ((x - q.x) ** 2 + (c.z - q.z) ** 2) ** 0.5 < 0.045 and c.z < 0.66:
        z["bras"].append(t)
    if c.y > 0.07 and x < 0.08 and 0.59 < c.z < 0.90:
        z["queue"].append(t)
    if 0.755 < c.z < 0.835 and x < 0.055 and c.y < 0.06:
        z["col"].append(t)
    if x > 0.091 and 0.85 < c.z < 0.910 and c.y < 0.03:
        z["oreille"].append(t)
    pos = [[round(k, 5) for k in o.matrix_world @ o.data.vertices[i].co] for i in p.vertices]
    if 0.225 < c.z < 0.60 and (c.y < 0.2 and n.x * c.x + n.y * c.y > 0) and (x < 0.20):
        z["jupe"].append([t, pos])      # plis peints d'après l'angle autour du corps
    if c.y > 0.07 and n.y > 0 and 0.59 < c.z < 1.04:
        z["meches"].append([t, pos])    # reflets des cheveux, vus de dos
    if c.y > 0.02 and c.z < 0.872 and x < 0.075:
        z["nuque"].append(t)
    if c.y > 0.045 and 0.842 < c.z < 0.89 and x < 0.09:
        z["derriere"].append(t)   # fente entre le bandeau et les cheveux
    if c.z > 1.05:
        z["ruban"].append(t)
    if c.z < 0.33 and abs(x - 0.051) < 0.043 and abs(c.y) < 0.055:
        z["jambes"].append(t)
    if c.z < 0.07:
        z["pieds"].append(t)
json.dump(z, open(a[1], "w"))
print("ZONES", {k: len(v) for k, v in z.items()})
