# Fabrique des troncs d'arbres « en vrai » : un seul maillage soudé, tronc en S qui se divise en grosses
# branches qui s'écartent (chênes de l'image de gameplay), au lieu de cylindres empilés.
# Le feuillage reste dessiné par le jeu (cartes de feuilles) : chaque bout de branche porte un repère
# vide « lobe_N » dont l'échelle donne le rayon du paquet de feuilles à poser là.
#
# Commande (depuis le dossier du projet) :
#   blender -b --factory-startup -P game/outils/blender/arbre.py -- game/modeles/arbres [nb_modeles] [apercu.png]
# Sortie : arbre_0.glb, arbre_1.glb, ... (1 unité = 1 m pour un arbre d'échelle 1 dans cour_polly.gd).
import bpy, sys, math, random
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
dossier = args[0]
nb_modeles = int(args[1]) if len(args) > 1 else 4
apercu = args[2] if len(args) > 2 else None


def perpendiculaire(d):
    a = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    return d.cross(a).normalized()


def fabriquer(graine):
    rng = random.Random(graine * 7919 + 13)
    sommets, aretes, rayons, bouts = [], [], [], []

    def ajouter(p, r):
        sommets.append(p.copy())
        rayons.append(r)
        return len(sommets) - 1

    def croitre(i, p, d, longueur, r0, r1, niveau, tordu):
        nb = max(2, int(longueur / 0.4))
        for s in range(1, nb + 1):
            # Branche un peu tordue, qui remonte doucement vers la lumière.
            d = (d + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.3, 0.6))) * tordu).normalized()
            p = p + d * (longueur / nb)
            j = ajouter(p, r0 + (r1 - r0) * s / nb)
            aretes.append((i, j))
            i = j
        if niveau == 0:
            bouts.append((p.copy(), d.copy()))
            return
        k = rng.choice([2, 3]) if niveau < 3 else rng.choice([2, 3, 3])
        az0 = rng.uniform(0, math.tau)
        perp0 = perpendiculaire(d)
        for c in range(k):
            az = az0 + math.tau * c / k + rng.uniform(-0.35, 0.35)
            perp = (Matrix.Rotation(az, 3, d) @ perp0).normalized()
            angle = math.radians(rng.uniform(38, 58) if niveau == 3 else rng.uniform(28, 45))
            nd = (d * math.cos(angle) + perp * math.sin(angle)).normalized()
            if nd.z < 0.18:  # pas de branche qui retombe
                nd.z = 0.18
                nd.normalize()
            rc = r1 * (0.88 if c == 0 else rng.uniform(0.68, 0.8))
            croitre(i, p, nd, longueur * rng.uniform(0.6, 0.75), rc, rc * 0.62, niveau - 1, tordu * 1.15)

    # Tronc en S : il part d'un côté puis se redresse.
    base = ajouter(Vector((0, 0, -0.3)), 0.8)
    penche = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)).normalized() * rng.uniform(0.25, 0.5)
    travers = Vector((-penche.y, penche.x, 0)) * rng.uniform(-0.6, 0.6)
    # (rayons du modificateur « peau » : le lissage les réduit d'environ un tiers)
    pts = [Vector((0, 0, 0.15)), penche * 0.3 + travers * 0.5 + Vector((0, 0, 0.9)),
           penche * 0.6 + travers + Vector((0, 0, 1.8)), penche + travers * 0.6 + Vector((0, 0, 2.6))]
    r_tronc = [0.7, 0.54, 0.49, 0.46]
    i = base
    for p, r in zip(pts, r_tronc):
        j = ajouter(p, r)
        aretes.append((i, j))
        i = j
    d = (pts[3] - pts[2]).normalized()
    croitre(i, pts[3], d, 2.9, 0.42, 0.31, 3, 0.16)
    # Racines évasées qui plongent dans l'herbe.
    for k in range(5):
        a = math.tau * k / 5 + rng.uniform(-0.3, 0.3)
        j = ajouter(Vector((math.cos(a) * 0.95, math.sin(a) * 0.95, -0.35)), 0.2)
        aretes.append((1, j))

    me = bpy.data.meshes.new("tronc")
    me.from_pydata([tuple(v) for v in sommets], aretes, [])
    o = bpy.data.objects.new("tronc", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    skin = o.modifiers.new("peau", 'SKIN')
    skin.branch_smoothing = 0.6
    for n, r in enumerate(rayons):
        sv = me.skin_vertices[0].data[n]
        sv.radius = (r, r)
        sv.use_root = (n == 0)
    sub = o.modifiers.new("lisse", 'SUBSURF')
    sub.levels = 1
    # Écorce un peu noueuse.
    tex = bpy.data.textures.new("noeuds", 'CLOUDS')
    tex.noise_scale = 0.35
    dep = o.modifiers.new("noeuds", 'DISPLACE')
    dep.texture = tex
    dep.strength = 0.07
    dep.mid_level = 0.5
    for mod in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.shade_smooth()
    # Repères des paquets de feuilles, un peu au-delà du bout de chaque branche.
    for n, (p, d) in enumerate(bouts):
        e = bpy.data.objects.new("lobe_%d" % n, None)
        r = rng.uniform(0.85, 1.2)
        e.location = p + d * 0.5
        e.scale = (r, r, r)
        bpy.context.scene.collection.objects.link(e)
    print("ARBRE", graine, "faces", len(me.polygons), "lobes", len(bouts),
          "haut", round(max(v.co.z for v in me.vertices), 2))
    return o


import os
os.makedirs(dossier, exist_ok=True)
for g in range(nb_modeles):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fabriquer(g)
    bpy.ops.export_scene.gltf(filepath=os.path.join(dossier, "arbre_%d.glb" % g), export_format='GLB',
                              export_materials='NONE', export_extras=False)

if apercu:
    # Planche : tous les modèles côte à côte, lobes figurés par des boules vertes transparentes.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    for g in range(nb_modeles):
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(dossier, "arbre_%d.glb" % g))
        for o in set(bpy.data.objects) - avant:
            if o.parent is None:
                o.location.x += g * 11.0
        for o in set(bpy.data.objects) - avant:
            if o.name.startswith("lobe"):
                bpy.ops.mesh.primitive_uv_sphere_add(radius=o.scale.x, location=o.matrix_world.translation)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cx = (nb_modeles - 1) * 5.5
    cam.location = (cx, -42, 5.0)
    cam.rotation_euler = (math.radians(88), 0, 0)
    cam.data.lens = 35
    sc.camera = cam
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.color_type = 'SINGLE'
    sc.display.shading.show_xray = False
    sc.render.resolution_x, sc.render.resolution_y = 1600, 700
    sc.render.filepath = apercu
    bpy.ops.render.render(write_still=True)
