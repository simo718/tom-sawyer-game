"""Coud une pièce de tissu dans les trous qu'un modèle IA a laissés dans un tablier (on voyait la jambe à travers).
blender -b --factory-startup -P boucher_trous.py -- entree.fbx sortie.fbx x_couleur,z_couleur  x0,x1,z0,z1,creux [...]   (mètres ; devant = -Y)
Chaque zone : rectangle vu de face contenant le trou ; est un trou ce qui s'enfonce de plus de « creux » par rapport au tissu
en haut et en bas du rectangle.
La pièce prolonge le tissu autour, 2 mm en retrait ; sa couleur est celle du tissu au point x_couleur,z_couleur."""
import bpy
import sys
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
bpy.context.view_layer.update()
o = next(x for x in bpy.data.objects if x.type == 'MESH')
d, sc, inv = bpy.context.evaluated_depsgraph_get(), bpy.context.scene, o.matrix_world.inverted()
tir = lambda x, z: sc.ray_cast(d, Vector((x, -1, z)), Vector((0, 1, 0)))
uvs = o.data.uv_layers.active.data
xc, zc = map(float, a[2].split(","))
f = o.data.polygons[tir(xc, zc)[3]]
U = sum((Vector(uvs[l].uv) for l in f.loop_indices), Vector((0, 0))) / len(f.loop_indices)
PAS, V, F = 0.005, [], []
for zone in a[3:]:
    x0, x1, z0, z1, creux = map(float, zone.split(","))
    nx, nz = round((x1 - x0) / PAS) + 1, round((z1 - z0) / PAS) + 1
    y, vide = {}, set()
    for i in range(nx):
        for k in range(nz):
            ok, l, *_ = tir(x0 + i * PAS, z0 + k * PAS)
            y[i, k] = l.y if ok else 0.0
        for k in range(nz):
            t = k / (nz - 1)
            if y[i, k] > y[i, 0] * (1 - t) + y[i, nz - 1] * t + creux:
                vide.add((i, k))
    assert not any(i in (0, nx - 1) or k in (0, nz - 1) for i, k in vide), "zone trop petite : le trou touche le bord"
    vois = lambda c: [(c[0] + 1, c[1]), (c[0] - 1, c[1]), (c[0], c[1] + 1), (c[0], c[1] - 1)]
    large = vide | {n for c in vide for n in vois(c)}                 # le bord du trou, arrondi, est refait aussi
    moy = sum(y[c] for c in y if c not in large) / (len(y) - len(large))
    for c in large:
        y[c] = moy
    inter = [c for c in large if 0 < c[0] < nx - 1 and 0 < c[1] < nz - 1]
    for _ in range(600):
        for c in inter:
            y[c] = sum(y[n] for n in vois(c)) / 4
    num = {}
    for i in range(nx - 1):
        for k in range(nz - 1):
            q = [(i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1)]
            if any(c in large for c in q):
                for c in q:
                    if c not in num:
                        num[c] = len(V)
                        V.append(inv @ Vector((x0 + c[0] * PAS, y[c] + 0.002, z0 + c[1] * PAS)))
                F.append([num[c] for c in q])
    print("TROU", len(vide), "points vides,", len(num), "sommets cousus")
m = bpy.data.meshes.new("piece")
m.from_pydata(V, [], F)
m.materials.append(o.data.materials[0])
m.uv_layers.new(name=o.data.uv_layers.active.name)
for l in m.uv_layers.active.data:
    l.uv = U
for p in m.polygons:
    p.use_smooth = True
p = bpy.data.objects.new("piece", m)
sc.collection.objects.link(p)
p.matrix_world = o.matrix_world
bpy.ops.object.select_all(action='DESELECT')
p.select_set(True); o.select_set(True)
bpy.context.view_layer.objects.active = o
bpy.ops.object.join()
bpy.ops.export_scene.fbx(filepath=a[1], path_mode='COPY', embed_textures=True, mesh_smooth_type='FACE', add_leaf_bones=False)
print("OK")
