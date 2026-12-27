# Répare les triangles de texture posés par-dessus d'autres (ils prenaient la couleur d'un autre endroit : « taches noires
# de cuisson »). Chacun reçoit une place vide à lui ; finir_texture_* y peint d'après sa position. À lancer entre preparer_ia.py et uv_positions.py.
# Commande : blender -b --factory-startup -P game/outils/blender/reparer_uv.py -- <nom>.fbx <nom>.fbx
import bpy, sys, os
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from carte_positions import carte_positions
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
o = next(x for x in bpy.data.objects if x.type == 'MESH')
o.data.calc_loop_triangles()
uvd, T, mw = o.data.uv_layers.active.data, o.data.loop_triangles, o.matrix_world
rot = mw.to_3x3().normalized()
uv = np.array([[uvd[l].uv[:] for l in t.loops] for t in T])
pos = np.array([[(mw @ o.data.vertices[i].co)[:] for i in t.vertices] for t in T])
nor = np.array([[(rot @ t.normal)[:]] * 3 for t in T])
W = 2048
P = carte_positions(uv, pos, nor, W)[0]
c, m = uv.mean(1), pos.mean(1)
mauvais = np.zeros(len(uv), bool)
for poids in ((1, 1, 1), (6, 1, 1), (1, 6, 1), (1, 1, 6), (4, 4, 1), (4, 1, 4), (1, 4, 4)):      # sept points par triangle : recouvert même en partie
    f = np.array(poids, float) / sum(poids)
    q, r = f @ uv, f @ pos
    mauvais |= np.linalg.norm(P[((1 - q[:, 1]) * W - 0.5).round().astype(int).clip(0, W - 1), (q[:, 0] * W - 0.5).round().astype(int).clip(0, W - 1)] - r, axis=1) > 0.002
# Place libre : on cherche dans la texture un coin vide assez grand pour chaque triangle à déplacer.
bons = ~mauvais
occupe = carte_positions(uv[bons], pos[bons], nor[bons], W)[2]
for i in sorted(np.flatnonzero(mauvais), key=lambda i: -np.ptp(uv[i], axis=0).max()):
    bas = uv[i].min(0)
    lx, ly = (np.ceil(np.ptp(uv[i], axis=0) * W).astype(int) + 8).tolist()
    q = np.pad(occupe, ((1, 0), (1, 0))).astype(np.int32).cumsum(0).cumsum(1)
    vide = np.argwhere(q[ly:, lx:] - q[:-ly, lx:] - q[ly:, :-lx] + q[:-ly, :-lx] == 0)
    if not len(vide):
        print("OK pas de place pour un triangle"); continue
    y, x = vide[0]
    occupe[y:y + ly, x:x + lx] = True
    for k, l in enumerate(T[i].loops):
        uvd[l].uv = ((uv[i][k][0] - bas[0]) + (x + 4) / W, 1 - (y + ly - 4) / W + (uv[i][k][1] - bas[1]))
print("OK", int(mauvais.sum()), "triangles réparés")
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=a[1], path_mode='COPY', embed_textures=True, mesh_smooth_type='FACE', add_leaf_bones=False)
