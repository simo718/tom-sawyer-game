# Extrait le maillage de Tom (sommets, triangles, UV) pour game/outils/bretelles_tom.py.
# blender -b --factory-startup -P game/outils/blender/extraire_dos.py -- tom-naturel.blend dos.npz
import bpy,sys,numpy as np
a=sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.open_mainfile(filepath=a[0]); o=next(x for x in bpy.data.objects if x.type=='MESH'); me=o.data
M=o.matrix_world; P=np.array([M@v.co for v in me.vertices]); uv=me.uv_layers.active.data
me.calc_loop_triangles()
T=np.array([[l for l in t.loops] for t in me.loop_triangles]); V=np.array([t.vertices for t in me.loop_triangles])
U=np.array([d.uv for d in uv])
np.savez(a[1],P=P,V=V,U=U[T]); print("BORNES",P.min(0),P.max(0),len(V))
