# Commande : blender -b --factory-startup -P game/outils/blender/normaliser_hyper3d.py -- base_basic_shaded.glb sortie.glb
# Met un modèle Hyper3D (Rodin, variante « shaded ») au format de la chaîne : 1,1 m, pieds à z=0, couleur en Base Color.
import bpy, sys
from mathutils import Vector
a = sys.argv[sys.argv.index("--")+1:]
src, dst = a[0], a[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o = next(x for x in bpy.data.objects if x.type == 'MESH')
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for x in [x for x in bpy.data.objects if x != o]: bpy.data.objects.remove(x)
P = [v.co for v in o.data.vertices]
mn = Vector([min(p[i] for p in P) for i in range(3)]); mx = Vector([max(p[i] for p in P) for i in range(3)])
k = 1.1 / (mx.z - mn.z)
c = Vector(((mn.x+mx.x)/2, (mn.y+mx.y)/2, mn.z))
for v in o.data.vertices: v.co = (v.co - c) * k
for m in o.data.materials:
    nt = m.node_tree
    tex = next(n for n in nt.nodes if n.type == 'TEX_IMAGE')
    img = tex.image
    nt.nodes.clear()
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
    b = nt.nodes.new('ShaderNodeBsdfPrincipled'); s = nt.nodes.new('ShaderNodeOutputMaterial')
    b.inputs['Roughness'].default_value = 1.0
    nt.links.new(t.outputs['Color'], b.inputs['Base Color']); nt.links.new(b.outputs[0], s.inputs['Surface'])
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB')
print("OK", dst)
