# Allège un modèle détaillé avec Blender (quand on n'a plus d'essais « 低模拓扑 » de Hunyuan3D).
# Le résultat sert de « version allégée » pour preparer_ia.py (qui le déplie et y recopie la couleur).
# Commande :
#   blender -b --factory-startup -P game/outils/blender/alleger_decimation.py -- detaille.glb sortie.glb [nb_faces]
import bpy, sys
args = sys.argv[sys.argv.index("--") + 1:]
src, dst = args[0], args[1]
cible = int(args[2]) if len(args) > 2 else 24000

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o = next(o for o in bpy.data.objects if o.type == 'MESH')
bpy.context.view_layer.objects.active = o
o.select_set(True)
n0 = len(o.data.polygons)
m = o.modifiers.new("alleger", 'DECIMATE')
m.decimate_type = 'COLLAPSE'
m.ratio = min(1.0, cible / n0)
m.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=m.name)
o.data.materials.clear()
print("FACES", n0, "->", len(o.data.polygons))
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_materials='NONE')
