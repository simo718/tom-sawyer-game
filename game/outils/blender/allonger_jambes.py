# Allonge les jambes d'un personnage IA déjà préparé (FBX de preparer_ia.py) : tout ce qui est au-dessus de l'entrejambe monte de dz,
# ce qui est dessous est étiré pour que les pieds restent au sol. La texture et les UV ne bougent pas.
# Commande : blender -b --factory-startup -P game/outils/blender/allonger_jambes.py -- entree.fbx sortie.fbx entrejambe_m dz_m
import bpy, sys
a = sys.argv[sys.argv.index("--") + 1:]
src, dst, gz, dz = a[0], a[1], float(a[2]), float(a[3])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src)
o = next(x for x in bpy.data.objects if x.type == 'MESH')
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
k = (gz + dz) / gz
for v in o.data.vertices:
    z = v.co.z
    v.co.z = z * k if z < gz else z + dz
o.data.update()
bpy.ops.export_scene.fbx(filepath=dst, path_mode='COPY', embed_textures=True, use_selection=True, object_types={'MESH'}, apply_unit_scale=True, axis_forward='-Z', axis_up='Y')
print("OK", dst, "hauteur", max(v.co.z for v in o.data.vertices))
