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


def racines(o, graine, pts):
    """Racines qui sortent du tronc, courent au ras du sol et plongent : des tubes effilés enfoncés dans le tronc
    (faites avec le modificateur « peau », elles déchiraient le pied de l'arbre)."""
    de = random.Random(graine * 31 + 5)
    v, f = [], []
    nb = 6
    for k in range(nb):
        a = math.tau * k / nb + de.uniform(-0.3, 0.3)
        long, tourne = de.uniform(1.2, 1.95), de.uniform(-0.45, 0.45)
        ep = de.uniform(0.85, 1.15)
        axe = []
        for t, z, larg, haut in ((0.10, 1.35, 0.03, 0.05), (0.21, 0.70, 0.20, 0.30), (0.38, 0.27, 0.22, 0.27), (0.58, 0.08, 0.17, 0.18),
                                 (0.78, 0.01, 0.115, 0.115), (0.93, -0.04, 0.07, 0.07), (1.0, -0.12, 0.03, 0.03)):
            b = a + tourne * t * t + 0.10 * math.sin(t * 9 + k)
            u = min(max((z - 0.15) / 0.75, 0.0), 1.6)      # le tronc penche : la racine suit son axe en montant
            c = pts[0].lerp(pts[1], u) if u <= 1.0 else pts[1].lerp(pts[2], (u - 1.0) / 1.2)
            axe.append((Vector((c.x + math.cos(b) * long * t, c.y + math.sin(b) * long * t, z)), larg * ep, haut * ep))
        depart = len(v)
        for n, (p, larg, haut) in enumerate(axe):
            d = (axe[min(n + 1, 6)][0] - axe[max(n - 1, 0)][0]).normalized()
            cote = Vector((-d.y, d.x, 0)).normalized()
            dessus = cote.cross(d) * -1.0
            for m in range(8):
                q = math.tau * m / 8
                v.append(p + cote * math.cos(q) * larg + dessus * math.sin(q) * haut)
        for n in range(6):
            for m in range(8):
                b0, b1 = depart + n * 8 + m, depart + n * 8 + (m + 1) % 8
                f.append((b0, b1, b1 + 8, b0 + 8))
    me = bpy.data.meshes.new("racines")
    me.from_pydata([tuple(p) for p in v], [], f)
    r = bpy.data.objects.new("racines", me)
    bpy.context.scene.collection.objects.link(r)
    bpy.ops.object.select_all(action='DESELECT')
    r.select_set(True)
    bpy.context.view_layer.objects.active = r
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()


def raccords(o, sommets, aretes, rayons):
    """Le modificateur « peau » laisse parfois un trou à une fourche : la branche flotte. Là où l'axe d'une branche sort du bois,
    on remet un tronçon plein, enfoncé dans les deux morceaux. Rend les tronçons (à souder au tronc)."""
    bpy.context.view_layer.update()
    def dedans(p):
        ok, q, n, _ = o.closest_point_on_mesh(p)
        return ok and (p - q).dot(n) < 0
    v, f, nb = [], [], 0
    for a, b in aretes:
        A, B = sommets[a], sommets[b]
        if A.z < 1.5 or all(dedans(A.lerp(B, k / 8)) for k in range(9)):
            continue
        nb += 1
        d = (B - A).normalized()
        x = perpendiculaire(d)
        y = d.cross(x)
        ra, rb = min(rayons[a], rayons[b] * 1.35) * 0.66, rayons[b] * 0.68
        dep = len(v)
        for p, r in ((A - d * ra * 0.9, ra * 0.55), (A - d * ra * 0.3, ra * 0.95), (A.lerp(B, 0.5), (ra + rb) / 2), (B, rb), (B + d * rb * 1.2, rb * 0.6)):
            for m in range(8):
                q = math.tau * m / 8
                v.append(p + (x * math.cos(q) + y * math.sin(q)) * r)
        for n in range(4):
            for m in range(8):
                i, j = dep + n * 8 + m, dep + n * 8 + (m + 1) % 8
                f.append((i, j, j + 8, i + 8))
        f += [tuple(reversed(range(dep, dep + 8))), tuple(range(dep + 32, dep + 40))]
    print("RACCORDS", nb)
    return v, f


def souder(o, v, f):
    me = bpy.data.meshes.new("raccords")
    me.from_pydata([tuple(p) for p in v], [], f)
    r = bpy.data.objects.new("raccords", me)
    bpy.context.scene.collection.objects.link(r)
    bpy.ops.object.select_all(action='DESELECT')
    r.select_set(True)
    bpy.context.view_layer.objects.active = r
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()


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
    # (Tirages d'un autre dé : celui des branches et des paquets de feuilles ne doit pas bouger.)
    for k in range(5):
        rng.uniform(-0.3, 0.3)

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
    for mod in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    v, f = raccords(o, sommets, aretes, rayons)
    racines(o, graine, pts)
    if v:
        souder(o, v, f)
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
