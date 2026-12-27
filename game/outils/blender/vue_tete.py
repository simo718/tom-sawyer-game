"""Vues de la tête d'un personnage (face, trois quarts, profil), 1000 pixels = 22 cm de face, centre à 93 cm du sol.
Usage : blender -b --factory-startup -P vue_tete.py -- modele.glb|fbx <prefixe> [texture.png]
"""
# Vues à plat (texture seule) + grille en cm. blender -b --factory-startup -P vues.py -- modele prefixe [grille]
import bpy,sys,math
from mathutils import Vector
a=sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
(bpy.ops.import_scene.fbx if a[0].endswith("fbx") else bpy.ops.import_scene.gltf)(filepath=a[0])
sc=bpy.context.scene
import os
if len(a) > 2:
  im=bpy.data.images.load(os.path.abspath(a[2]))
  for m in bpy.data.materials:
    for n in (m.node_tree.nodes if m.node_tree else []):
      if n.type=='TEX_IMAGE': n.image=im
o=[x for x in sc.objects if x.type=='MESH']
pts=[m.matrix_world@v.co for m in o for v in m.data.vertices]
H=max(p.z for p in pts);print("HAUT",H,"X",min(p.x for p in pts),max(p.x for p in pts),"FACES",sum(len(m.data.polygons) for m in o))
if False:
    for i in range(0,int(H*20)+2):
        z=i*.05;bpy.ops.mesh.primitive_cube_add(location=(0,-.6,z));c=bpy.context.object;c.scale=(.5,.0005,.0012 if i%2==0 else .0005)
    for i in range(-8,9):
        bpy.ops.mesh.primitive_cube_add(location=(i*.05,-.6,H/2));c=bpy.context.object;c.scale=(.0012 if i%2==0 else .0005,.0005,H/2)
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c"));sc.collection.objects.link(cam);sc.camera=cam
cam.data.type='ORTHO';cam.data.ortho_scale=H*1.04
sc.render.engine='BLENDER_WORKBENCH';sh=sc.display.shading;sh.light='FLAT';sh.color_type='TEXTURE'
sc.render.film_transparent=False;sc.view_settings.view_transform='Standard'
sc.render.resolution_x=sc.render.resolution_y=1000
def v(n,ang,z=H/2,s=H*1.04):
    r=math.radians(ang);cam.location=(3*math.sin(r),-3*math.cos(r),z);cam.rotation_euler=(math.pi/2,0,r);cam.data.ortho_scale=s
    import os;sc.render.filepath=os.path.abspath(a[1])+n+".png";bpy.ops.render.render(write_still=True)

v("visage",0,.93,.22); v("trois",30,.93,.30); v("prof",90,.93,.36)
