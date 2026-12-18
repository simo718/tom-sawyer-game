# Prépare un personnage venu d'une IA « image vers 3D » (Hunyuan3D...) pour Mixamo et pour le jeu.
#
# Entrées : le modèle détaillé AVEC texture (ex. 500 000 faces) et sa version allégée « propre »
# (retopologie en quadrilatères, sans texture, faite par l'outil « 低模拓扑 » de Hunyuan3D).
# Le script :
#   - déplie la version allégée (nouvelles coordonnées de texture) ;
#   - y recopie la couleur du modèle détaillé (« bake », sans lumière) ;
#   - pose les pieds au sol, centre le personnage ;
#   - exporte en FBX (texture incluse, pour Mixamo) ou en GLB.
# Commande :
#   blender -b --factory-startup -P game/outils/blender/preparer_ia.py -- detaille.glb allege.glb sortie.fbx [taille_texture]
import bpy, sys, os
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
# --serre : cuisson plus près de la surface (bras collés au corps : sinon la couleur des mains bave sur le pantalon).
SERRE = "--serre" in args
args = [a for a in args if a != "--serre"]
src_haut, src_bas, dst = args[0], args[1], args[2]
TAILLE = int(args[3]) if len(args) > 3 else 2048


def importer(chemin):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=chemin)
    objs = [o for o in bpy.data.objects if o not in avant and o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return o


bpy.ops.wm.read_factory_settings(use_empty=True)
haut = importer(src_haut)
bas = importer(src_bas)
for o in list(bpy.data.objects):
    if o.type != 'MESH':
        bpy.data.objects.remove(o)


def boite(o):
    mn = Vector((min(v.co[i] for v in o.data.vertices) for i in range(3)))
    mx = Vector((max(v.co[i] for v in o.data.vertices) for i in range(3)))
    return mn, mx


# La retopologie de Hunyuan3D sort légèrement décalée : on recale sa boîte sur celle du modèle détaillé.
mn_h, mx_h = boite(haut); mn_b, mx_b = boite(bas)
recal = (mn_h + mx_h) / 2 - (mn_b + mx_b) / 2
print("RECALAGE", tuple(round(c, 4) for c in recal))
for v in bas.data.vertices:
    v.co += recal

# Source : couleur pure en émission (pas d'éclairage).
img_src = None
for m in haut.data.materials:
    bsdf = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    img_src = bsdf.inputs['Base Color'].links[0].from_node.image
mh = bpy.data.materials.new("source"); mh.use_nodes = True
nt = mh.node_tree; nt.nodes.clear()
t = nt.nodes.new('ShaderNodeTexImage'); t.image = img_src
e = nt.nodes.new('ShaderNodeEmission'); s = nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(t.outputs['Color'], e.inputs['Color']); nt.links.new(e.outputs[0], s.inputs['Surface'])
haut.data.materials.clear(); haut.data.materials.append(mh)

# Dépliage de la version allégée (elle seule).
bpy.ops.object.select_all(action='DESELECT')
bas.select_set(True); bpy.context.view_layer.objects.active = bas
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.004)
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.shade_smooth()

# Cible.
nom_base = os.path.splitext(os.path.basename(dst))[0]
img = bpy.data.images.new(nom_base + "_couleur", TAILLE, TAILLE)
ml = bpy.data.materials.new(nom_base); ml.use_nodes = True
cible = ml.node_tree.nodes.new('ShaderNodeTexImage'); cible.image = img
ml.node_tree.nodes.active = cible
bsdf = ml.node_tree.nodes['Principled BSDF']
bsdf.inputs['Metallic'].default_value = 0.0
bsdf.inputs['Roughness'].default_value = 1.0
ml.node_tree.links.new(cible.outputs['Color'], bsdf.inputs['Base Color'])
bas.data.materials.clear(); bas.data.materials.append(ml)

sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1
bk = sc.render.bake
bk.use_selected_to_active = True
bk.cage_extrusion = 0.006 if SERRE else 0.02
bk.max_ray_distance = 0.015 if SERRE else 0.05
bk.margin = 8
haut.select_set(True); bas.select_set(True); bpy.context.view_layer.objects.active = bas
bpy.ops.object.bake(type='EMIT')
bpy.data.objects.remove(haut)

# Pieds au sol, centré en X/Y.
mn = Vector((min(v.co[i] for v in bas.data.vertices) for i in range(3)))
mx = Vector((max(v.co[i] for v in bas.data.vertices) for i in range(3)))
decal = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z))
for v in bas.data.vertices:
    v.co += decal
bas.name = nom_base

img.filepath_raw = os.path.join(os.path.dirname(os.path.abspath(dst)), nom_base + "_couleur.png")
img.file_format = 'PNG'
img.save()
img.filepath = img.filepath_raw
print("FACES", len(bas.data.polygons), "HAUTEUR", round(mx.z - mn.z, 3))

if os.path.splitext(dst)[1].lower() == ".fbx":
    bpy.ops.export_scene.fbx(filepath=dst, path_mode='COPY', embed_textures=True,
                             apply_unit_scale=True, axis_forward='-Z', axis_up='Y')
else:
    bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB')
