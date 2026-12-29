# L'arbre de la cabane de Huck (épisodes 5, 6, 13, 29) : tronc court, fourche basse, grosses branches ouvertes comme une main,
# un tronc jumeau. Les branches viennent de BRANCHES_CABANE (game/scripts/quartier_bois.gd) : le jeu y pose ses collisions.
# Des tubes effilés, fondus ensemble par un remaillage en voxels (aucun trou aux fourches), puis allégés.
#   blender -b --factory-startup -P game/outils/blender/arbre_huck.py -- game/modeles/arbres/arbre_huck.glb [apercu.png]
import bpy, sys, os, re, json, math, random
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
src = open(os.path.join(RACINE, "game", "scripts", "quartier_bois.gd"), encoding="utf-8").read()
BR = json.loads(re.search(r"const BRANCHES_CABANE := (\[.*?\n\])", src, re.S).group(1))
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(29)
V, F, LOBES = [], [], []


def vers(p):
    return Vector((p[0], -p[2], p[1]))       # Godot -> Blender


def courbe(pts, pas=0.22):
    """Catmull-Rom sur (position, rayon)."""
    r = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = (pts[max(0, min(len(pts) - 1, i + k))] for k in (-1, 0, 1, 2))
        n = max(2, int((p2[0] - p1[0]).length / pas))
        for k in range(n):
            t = k / n
            q = 0.5 * ((2 * p1[0]) + (p2[0] - p0[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t * t + (3 * p1[0] - p0[0] - 3 * p2[0] + p3[0]) * t ** 3)
            r.append((q, p1[1] + (p2[1] - p1[1]) * t))
    r.append(pts[-1])
    return r


def tube(pts, n=12, plat=1.0):
    axe = courbe(pts)
    dep = len(V)
    x = None
    for i, (p, r) in enumerate(axe):
        d = (axe[min(i + 1, len(axe) - 1)][0] - axe[max(i - 1, 0)][0]).normalized()
        if x is None:
            x = d.cross(Vector((0.3, 0.9, 0.1))).normalized()
        x = (x - d * x.dot(d)).normalized()
        y = d.cross(x)
        for m in range(n):
            a = math.tau * m / n
            V.append(p + (x * math.cos(a) + y * math.sin(a)) * r * (1 + 0.07 * math.sin(3 * a + i * 0.35)))
    for i in range(len(axe) - 1):
        for m in range(n):
            a, b = dep + i * n + m, dep + i * n + (m + 1) % n
            F.append((a, b, b + n, a + n))
    F.append(tuple(reversed(range(dep, dep + n))))
    F.append(tuple(range(dep + (len(axe) - 1) * n, dep + len(axe) * n)))


def racines(c, rayon, long, nb, a0):
    for k in range(nb):
        a = a0 + math.tau * k / nb + rng.uniform(-0.25, 0.25)
        d = Vector((math.cos(a), math.sin(a), 0))
        co = Vector((-d.y, d.x, 0)) * rng.uniform(-0.25, 0.25)
        l = long * rng.uniform(0.8, 1.2)
        tube([(c + d * rayon * 0.35 + Vector((0, 0, 0.95)), rayon * 0.40), (c + d * rayon * 0.95 + Vector((0, 0, 0.36)), rayon * 0.36),
              (c + d * (rayon + l * 0.45) + co * 0.5 + Vector((0, 0, 0.09)), rayon * 0.27), (c + d * (rayon + l) + co + Vector((0, 0, -0.12)), rayon * 0.12)], 8)


for i, b in enumerate(BR):
    pts = [(vers(p), p[3]) for p in b]
    tube(pts, 14)
    if b[-1][1] < 6:
        continue                               # le tronc et la branche coupée : pas de rameaux
    p, r = pts[-1]
    d = (p - pts[-2][0]).normalized()
    dehors = Vector((p.x - 0.4, p.y, 0)).normalized()
    centrale = i == 1
    for k in range(4 if centrale else 3):
        a = math.tau * (k + 0.5 * i) / (4 if centrale else 3)
        cote = Vector((math.cos(a), math.sin(a), 0.0))
        nd = (d * 0.8 + cote * (0.95 if centrale else 0.65) + dehors * (0.0 if centrale else 0.5) + Vector((0, 0, 0.35))).normalized()
        l = rng.uniform(1.5, 2.3)
        m = p + nd * l * 0.5 + Vector((rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15), 0))
        e = p + nd * l + Vector((0, 0, 0.25))
        tube([(p - d * 0.35, r * 0.9), (m, r * 0.62), (e, 0.045)], 8)
        LOBES.append((e + nd * 0.35, rng.uniform(1.35, 1.75)))
    LOBES.append((p + d * 1.0, 1.35))

# Rameaux de côté : du feuillage à mi-hauteur, seulement derrière la cabane (est), au nord-est et au sud-est ;
# à l'ouest (l'entrée) et au nord-ouest (le fleuve), la vue reste ouverte.
for (x, y, z), (ex, ey, ez), ra in (((3.05, 5.0, 2.85), (4.9, 5.9, 2.0), 1.35), ((3.4, 6.0, 3.1), (3.0, 6.9, 5.0), 1.45), ((3.25, 5.2, -2.95), (5.1, 6.1, -2.1), 1.35),
                                    ((3.75, 6.6, -3.2), (3.5, 7.4, -5.0), 1.4), ((3.9, 7.0, 3.35), (6.0, 7.3, 0.6), 1.6), ((-3.1, 6.6, 3.4), (-3.0, 7.7, 5.4), 1.4),
                                    ((-3.1, 6.6, -3.4), (-4.7, 7.9, -4.3), 1.3)):
    a, e = vers((x, y, z)), vers((ex, ey, ez))
    tube([(a, 0.12), (a.lerp(e, 0.55) + Vector((0, 0, 0.15)), 0.085), (e, 0.045)], 8)
    LOBES.append((e + (e - a).normalized() * 0.3, ra))

# Les longs rameaux fins qui montent en éventail (épisode 6), chacun avec son bouquet : ils enveloppent le toit sans boucher
# l'entrée (ouest) ni la fenêtre du fleuve (nord) : rien plus bas que 6,9 m de ces côtés.
for (x, y, z), (ex, ey, ez), ra in (((-2.4, 4.9, -2.9), (-5.2, 8.0, -2.0), 1.3), ((-2.9, 6.0, -3.2), (-1.4, 9.2, -5.0), 1.35), ((-3.4, 7.6, -3.45), (-5.4, 9.6, -5.0), 1.4),
                                    ((3.0, 4.8, 2.85), (5.8, 6.6, 4.2), 1.5), ((3.6, 6.3, 3.2), (1.6, 8.6, 5.0), 1.5), ((4.0, 7.6, 3.4), (6.2, 9.6, 4.8), 1.5),
                                    ((3.2, 5.0, -2.9), (6.2, 7.2, -3.9), 1.5), ((3.8, 6.7, -3.25), (6.0, 9.4, -5.0), 1.5), ((-2.85, 5.1, 3.0), (-5.0, 8.3, 3.6), 1.3),
                                    ((-3.2, 7.2, 3.5), (-1.6, 9.3, 4.6), 1.4), ((3.0, 4.8, 2.8), (4.6, 5.3, 0.6), 1.45), ((3.1, 5.1, -2.9), (4.7, 4.7, -1.5), 1.35), ((3.2, 5.4, 3.0), (2.4, 6.3, 4.9), 1.3), ((1.18, 6.6, 0.05), (3.4, 9.2, 0.6), 1.5), ((1.16, 7.0, 0.1), (-1.2, 9.6, 0.4), 1.4)):
    a, e = vers((x, y, z)), vers((ex, ey, ez))
    m = a.lerp(e, 0.5) + (Vector((e.x, e.y, 0)) - Vector((a.x, a.y, 0))).normalized() * 0.35 - Vector((0, 0, 0.15))
    tube([(a, 0.105), (m, 0.07), (e, 0.035)], 7)
    LOBES.append((e, ra))
    f = m + (m - a).normalized() * 0.4 + Vector((rng.uniform(-0.9, 0.9), rng.uniform(-0.9, 0.9), 1.3))
    tube([(m, 0.06), (m.lerp(f, 0.5), 0.045), (f, 0.028)], 6)

racines(vers((0.13, 0, 0.07)), 0.60, 1.3, 6, 0.4)
racines(vers((-2.52, 0, 3.12)), 0.34, 0.75, 5, 0.9)

me = bpy.data.meshes.new("tronc")
me.from_pydata([tuple(v) for v in V], [], F)
o = bpy.data.objects.new("tronc", me)
bpy.context.scene.collection.objects.link(o)
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.object.mode_set(mode='OBJECT')
r = o.modifiers.new("voxels", 'REMESH')
r.mode = 'VOXEL'
r.voxel_size = 0.032
li = o.modifiers.new("lisse", 'SMOOTH')
li.factor, li.iterations = 0.5, 6
tex = bpy.data.textures.new("noeuds", 'CLOUDS')
tex.noise_scale = 0.4
de = o.modifiers.new("noeuds", 'DISPLACE')
de.texture, de.strength, de.mid_level = tex, 0.055, 0.5
al = o.modifiers.new("alleger", 'DECIMATE')
for m in list(o.modifiers):
    if m.name == "alleger":
        m.ratio = min(1.0, 15000 / sum(len(p.vertices) - 2 for p in o.data.polygons))
    bpy.ops.object.modifier_apply(modifier=m.name)
bpy.ops.object.shade_smooth()
for n, (p, ra) in enumerate(LOBES):
    e = bpy.data.objects.new("lobe_%d" % n, None)
    e.location, e.scale = p, (ra, ra, ra)
    bpy.context.scene.collection.objects.link(e)
print("ARBRE_HUCK triangles", sum(len(p.vertices) - 2 for p in o.data.polygons), "lobes", len(LOBES), "haut", round(max(v.co.z for v in o.data.vertices), 2))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(args[0]), export_format='GLB', export_materials='NONE', export_extras=False)
if len(args) > 1:
    sc = bpy.context.scene
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.location, cam.rotation_euler = (-13, 11, 3.2), (math.radians(97), 0, math.radians(-130))
    cam.data.lens = 26
    sc.camera = cam
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.render.resolution_x, sc.render.resolution_y = 1100, 900
    sc.render.filepath = os.path.abspath(args[1])
    bpy.ops.render.render(write_still=True)
