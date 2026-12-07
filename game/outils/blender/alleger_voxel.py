# Allège un modèle détaillé en le refaisant « étanche » (remaillage par voxels), puis décimation.
# Pourquoi : Mixamo refuse le maillage simplement décimé (« Unknown error while generating motion »,
# voisin le 07/12/2026) ; un maillage d'un seul tenant, fermé et sans trous, passe beaucoup mieux.
# Le résultat sert de « version allégée » pour preparer_ia.py (qui y recopie la couleur du modèle détaillé).
# Commande :
#   blender -b --factory-startup -P game/outils/blender/alleger_voxel.py -- detaille.glb sortie.glb [nb_faces] [voxel_relatif]
import bpy, sys
args = sys.argv[sys.argv.index("--") + 1:]
# --quad : quadrilatères réguliers (grille de voxels plus grosse, ~14 000 quads) au lieu de triangles décimés.
# Mixamo refusait aussi les triangles irréguliers ; le maillage de Polly (quads de Hunyuan) passait.
quad = "--quad" in args
args = [a for a in args if not a.startswith("--")]
src, dst = args[0], args[1]
cible = int(args[2]) if len(args) > 2 else 24000
# Taille du voxel en fraction de la hauteur : 1/400 garde les doigts et le nez sans exploser la mémoire.
voxel_relatif = float(args[3]) if len(args) > 3 else (1.0 / 110.0 if quad else 1.0 / 400.0)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
maillages = [o for o in bpy.data.objects if o.type == 'MESH']
for o in maillages:
    o.select_set(True)
bpy.context.view_layer.objects.active = maillages[0]
if len(maillages) > 1:
    bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
hauteur = max(o.dimensions)
n0 = len(o.data.polygons)

r = o.modifiers.new("etanche", 'REMESH')
r.mode = 'VOXEL'
r.voxel_size = hauteur * voxel_relatif
r.adaptivity = 0.0
r.use_smooth_shade = True
bpy.ops.object.modifier_apply(modifier=r.name)
n1 = len(o.data.polygons)

# Garder le plus gros morceau (le remaillage peut laisser de petites bulles détachées).
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='DESELECT')
bpy.ops.object.mode_set(mode='OBJECT')
import bmesh
bm = bmesh.new()
bm.from_mesh(o.data)
bm.verts.ensure_lookup_table()
vus, morceaux = set(), []
for v in bm.verts:
    if v.index in vus:
        continue
    pile, morceau = [v], []
    vus.add(v.index)
    while pile:
        x = pile.pop()
        morceau.append(x)
        for e in x.link_edges:
            y = e.other_vert(x)
            if y.index not in vus:
                vus.add(y.index)
                pile.append(y)
    morceaux.append(morceau)
morceaux.sort(key=len, reverse=True)
a_enlever = [v for m in morceaux[1:] for v in m]
if a_enlever:
    bmesh.ops.delete(bm, geom=a_enlever, context='VERTS')
bm.to_mesh(o.data)
bm.free()

if quad:
    pass  # voxels assez gros (voxel_relatif) : la grille de quads réguliers sert telle quelle
          # (QuadriFlow ne tourne pas en ligne de commande : c'est une tâche de fond de Blender)
else:
    d = o.modifiers.new("alleger", 'DECIMATE')
    d.decimate_type = 'COLLAPSE'
    d.ratio = min(1.0, cible / max(2 * len(o.data.polygons), 1))  # quadrilatères -> 2 triangles chacun
    d.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=d.name)
o.data.materials.clear()
print("FACES", n0, "-> voxels", n1, "->", len(o.data.polygons), "| morceaux enlevés", len(morceaux) - 1)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_materials='NONE')
