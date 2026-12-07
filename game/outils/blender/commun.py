# Outils communs pour sculpter les personnages avec Blender (sans ouvrir sa fenêtre).
# Utilisés par tom.py, huck.py, chien.py.
#
# Principe : pour chaque zone de couleur, on pose des formes simples qui se chevauchent,
# puis Blender les FOND en une seule surface (remaillage « voxel »), la LISSE et l'ALLÈGE.
# Chaque zone reste un objet séparé : le trait d'encre se dessine entre les zones,
# comme sur les dessins animés. Les détails du visage (yeux, bouche...) sont des
# pastilles plates posées exactement sur la peau.
#
# On écrit les positions comme dans Godot (Y = haut, le personnage regarde vers -Z) ;
# B() convertit pour Blender (Z = haut).

import bpy
import bmesh
import math
import sys
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

PIVOTS = {}
PARTIES = {}
MATERIAUX = {}


def B(v):
    """Godot (x, y, z) -> Blender (x, -z, y)."""
    return Vector((v[0], -v[2], v[1]))


def BS(s):
    return Vector((s[0], s[2], s[1]))


def rot_x(deg):
    return Matrix.Rotation(math.radians(deg), 4, 'X')


def rot_y(deg):
    """Rotation autour de l'axe vertical de Godot (= Z de Blender)."""
    return Matrix.Rotation(math.radians(deg), 4, 'Z')


def rot_z(deg):
    """Rotation autour de l'axe avant-arrière de Godot (= -Y de Blender)."""
    return Matrix.Rotation(math.radians(-deg), 4, 'Y')


def commencer(pivots):
    """Scène vide + un repère (« empty ») par partie animée, posé à son pivot."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PIVOTS.clear()
    PARTIES.clear()
    MATERIAUX.clear()
    for nom, p in pivots.items():
        PIVOTS[nom] = p
        e = bpy.data.objects.new(nom, None)
        e.location = B(p)
        bpy.context.scene.collection.objects.link(e)
        PARTIES[nom] = e


# --------------------------------------------------------------------------
# Formes de base
# --------------------------------------------------------------------------

def ellipsoide(bm, c, r, rot=None, seg=24):
    m = Matrix.Translation(B(c))
    if rot:
        m = m @ rot
    m = m @ Matrix.Diagonal(BS(r).to_4d())
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(8, seg // 2 + 2), radius=1.0, matrix=m)


def boudin(bm, a, b, ra, rb, bouts=True):
    """Cône arrondi de a vers b (rayons ra -> rb), avec une boule à chaque bout."""
    a, b = B(a), B(b)
    d = b - a
    if d.length < 1e-5:
        return
    rot = d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    m = Matrix.Translation((a + b) / 2) @ rot
    bmesh.ops.create_cone(bm, cap_ends=True, segments=18, radius1=ra, radius2=rb,
                          depth=d.length, matrix=m)
    if bouts:
        for p, r in ((a, ra), (b, rb)):
            bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=9, radius=r,
                                      matrix=Matrix.Translation(p))


def chaine(bm, points, rayons):
    """Une suite de boudins (mèche courbe, queue...)."""
    for i in range(len(points) - 1):
        boudin(bm, points[i], points[i + 1], rayons[i], rayons[i + 1])


def cylindre(bm, c, r, h, rot=None, segments=28, r_haut=None):
    m = Matrix.Translation(B(c))
    if rot:
        m = m @ rot
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=r,
                          radius2=r if r_haut is None else r_haut, depth=h, matrix=m)


def placer(bm, matrice):
    bmesh.ops.transform(bm, matrix=matrice, verts=bm.verts[:])


# --------------------------------------------------------------------------
# Zones et détails
# --------------------------------------------------------------------------

def materiau(nom):
    """Le nom dit au jeu quel trait dessiner : trait, trait_fin ou sans_trait."""
    if nom not in MATERIAUX:
        MATERIAUX[nom] = bpy.data.materials.new(nom)
    return MATERIAUX[nom]


def _colorer(me, couleur, trait):
    for p in me.polygons:
        p.use_smooth = True
    attr = me.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER')
    for c in attr.data:
        c.color_srgb = (*couleur, 1.0)
    me.color_attributes.active_color = attr
    me.materials.append(materiau(trait))


def zone(nom, partie, couleur, remplir, voxel=0.006, lissage=6, faces=1200,
         trait="trait", fondre=True, parent=None):
    bm = bmesh.new()
    remplir(bm)
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(ob)
    if fondre:
        r = ob.modifiers.new("fondre", 'REMESH')
        r.mode = 'VOXEL'
        r.voxel_size = voxel
        r.use_smooth_shade = True
        s = ob.modifiers.new("lisser", 'SMOOTH')
        s.factor = 0.6
        s.iterations = lissage
    d = ob.modifiers.new("alleger", 'DECIMATE')
    d.show_viewport = False
    dg = bpy.context.evaluated_depsgraph_get()
    n = len(ob.evaluated_get(dg).data.polygons)
    d.show_viewport = True
    # Le remaillage donne des carrés ; l'allègement compte en triangles (2 par carré).
    d.ratio = min(1.0, faces / max(2 * n, 1))
    dg = bpy.context.evaluated_depsgraph_get()
    nouveau = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ob.modifiers.clear()
    ob.data = nouveau
    _colorer(nouveau, couleur, trait)
    nouveau.transform(Matrix.Translation(-B(PIVOTS[partie])))
    ob.parent = parent or PARTIES[partie]
    return ob


def detail(nom, partie, couleur, surface, origine, direction, taille, decalage=0.002,
           angle=0.0, parent=None):
    """Pastille plate (ovale) posée sur une surface : on lance un rayon depuis
    « origine » + direction vers « origine » et on la colle là où il touche.
    taille = (demi-largeur, demi-hauteur) ; angle = rotation dans le plan (degrés)."""
    pivot = B(PIVOTS[partie])
    o = B(origine) - pivot
    dirb = B(direction).normalized()
    bvh = BVHTree.FromObject(surface, bpy.context.evaluated_depsgraph_get())
    loc, normale, _, _ = bvh.ray_cast(o + dirb * 0.5, -dirb)
    if loc is None:
        print("detail introuvable :", nom)
        return None
    # Repère de la pastille : Z = normale, Y = « haut » projeté sur la surface.
    haut = Vector((0, 0, 1))
    y = (haut - normale * haut.dot(normale))
    if y.length < 1e-4:
        y = Vector((0, 1, 0))
    y.normalize()
    x = y.cross(normale)
    base = Matrix((x, y, normale)).transposed().to_4x4()
    m = Matrix.Translation(loc) @ base @ Matrix.Rotation(math.radians(angle), 4, 'Z') \
        @ Matrix.Diagonal(Vector((taille[0], taille[1], 1.0, 1)))
    # Un disque plat, puis chaque point est « collé » sur la peau (comme un autocollant),
    # juste au-dessus d'elle : les détails épousent la forme de la tête.
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, segments=24, radius=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts[:])
    for v in bm.verts:
        hit, n2, _, _ = bvh.ray_cast(v.co + normale * 0.03, -normale)
        if hit is not None:
            v.co = hit + n2 * decalage
        else:
            v.co = v.co + normale * decalage
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    _colorer(me, couleur, "sans_trait")
    ob = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = parent or PARTIES[partie]
    return ob


def groupe(nom, partie):
    """Un sous-repère (ex. le chapeau, que le jeu peut cacher)."""
    g = bpy.data.objects.new(nom, None)
    g.parent = PARTIES[partie]
    bpy.context.scene.collection.objects.link(g)
    return g


def exporter():
    sortie = sys.argv[sys.argv.index("--") + 1]
    bpy.ops.export_scene.gltf(filepath=sortie, export_format='GLB', export_vertex_color='ACTIVE',
                              export_normals=True, export_apply=False, export_materials='EXPORT',
                              export_yup=True)
    total = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
    print("EXPORTE :", sortie, "| faces :", total)


def oeil(partie, surface, origine, s, iris, taille=1.0, regard=(0.0, 0.0), ecart=0.36, hauteur=0.0):
    """Œil de dessin animé : grand blanc ovale, gros iris, pupille, deux reflets,
    fin trait de cils au ras du haut de l'œil. s = -1 (gauche) ou 1 (droite)."""
    c = "g" if s < 0 else "d"
    t = taille
    d = (s * ecart, hauteur, -1)
    detail("oeil_blanc_" + c, partie, (0.99, 0.98, 0.96), surface, origine, d, (0.021 * t, 0.027 * t), 0.0008)
    di = (d[0] + regard[0] - s * 0.01, d[1] + regard[1] - 0.03, -1)
    detail("iris_" + c, partie, iris, surface, origine, di, (0.0155 * t, 0.02 * t), 0.0016)
    detail("pupille_" + c, partie, (0.06, 0.04, 0.04), surface, origine, di, (0.0085 * t, 0.011 * t), 0.0024)
    detail("reflet_" + c, partie, (1, 1, 1), surface, origine, (di[0] + 0.04, di[1] + 0.07, -1),
           (0.005 * t, 0.006 * t), 0.0032)
    detail("reflet2_" + c, partie, (1, 1, 1), surface, origine, (di[0] - 0.035, di[1] - 0.07, -1),
           (0.0024 * t, 0.0024 * t), 0.0032)
    # Trait des cils au ras du haut de l'œil, un peu plus épais vers l'extérieur.
    detail("cils_" + c, partie, (0.12, 0.07, 0.05), surface, origine, (d[0] + s * 0.01, d[1] + 0.225 * t, -1),
           (0.023 * t, 0.0032 * t), 0.0032, angle=s * 7)


def plis(nom, partie, objet, couleur, origine, traits, decalage=0.0012):
    """Plis de vêtement dessinés : de fins traits plus sombres collés sur le tissu
    (comme les plis tracés au crayon sur les cellulos). traits = [(direction, (demi-long., demi-épaisseur), angle)]."""
    surface = bpy.data.objects[objet]
    for i, (d, t, a) in enumerate(traits):
        detail("%s_%d" % (nom, i), partie, couleur, surface, origine, d, t, decalage, angle=a)
