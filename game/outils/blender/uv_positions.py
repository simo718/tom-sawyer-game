# Note pour chaque triangle de la texture sa place dans l'espace (positions des coins, orientation) : un script de
# couleurs peut alors peindre d'après l'endroit du corps, sans se soucier des morceaux de texture éclatés.
# Commande : blender -b --factory-startup -P game/outils/blender/uv_positions.py -- <nom>.fbx positions.npz
import bpy, sys
import numpy as np
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
o = next(x for x in bpy.data.objects if x.type == 'MESH')
o.data.calc_loop_triangles()
uv, mw = o.data.uv_layers.active.data, o.matrix_world
rot = mw.to_3x3().normalized()
P = [mw @ v.co for v in o.data.vertices]
N = [rot @ v.normal for v in o.data.vertices]
T = o.data.loop_triangles
np.savez(a[1], uv=np.array([[uv[l].uv[:] for l in t.loops] for t in T]), pos=np.array([[P[i][:] for i in t.vertices] for t in T]),
         nor=np.array([[N[i][:] for i in t.vertices] for t in T]))
print("ZONES", len(T), "triangles")
