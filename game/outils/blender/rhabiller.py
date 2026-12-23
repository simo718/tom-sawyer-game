# Rhabille un adulte fait par IA d'après l'image de gameplay (22/12/2026), sans nouvelle génération : la texture est en aplats,
# donc chaque couleur peut être changée ; la position 3D de chaque point de la texture dit si c'est une barbe, une sangle, un chapeau...
#   blender -b --factory-startup -P game/outils/blender/rhabiller.py -- voisin|promeneuse [--apercu=dossier]
# Entrées : modeles/ia/mixamo/<nom>-naturel.blend et <nom>_couleur.png. Sorties, au même endroit : <nom>-image.blend et <nom>_couleur_image.png.
# Suite : animer_enfant.py sur <nom>-image.blend AVEC L'ANCIENNE texture (il reconnaît les paumes à leur clarté),
# puis changer_texture_glb.py met la nouvelle dans le .glb.
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
NOM = args[0]
DOS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "modeles", "ia", "mixamo")
bpy.ops.wm.open_mainfile(filepath=os.path.join(DOS, NOM + "-naturel.blend"))
corps = next(o for o in bpy.data.objects if o.type == 'MESH')
me, M = corps.data, corps.matrix_world.copy()
img = bpy.data.images.load(os.path.abspath(os.path.join(DOS, NOM + "_couleur.png")))
L, H = img.size
px = np.empty(L * H * 4, np.float32)
img.pixels.foreach_get(px)
px = px.reshape(H, L, 4)
C = px[:, :, :3].copy() * 255

# ---------------------------------------------------------------- position 3D de chaque point de la texture
POS = np.full((H, L, 3), np.nan, np.float32)
me.calc_loop_triangles()
uv = me.uv_layers.active.data
P = [np.array(M @ v.co) for v in me.vertices]
for t in me.loop_triangles:
    q = np.array([uv[l].uv for l in t.loops]) * (L, H) - 0.5
    p = np.array([P[i] for i in t.vertices])
    x0, y0 = np.floor(q.min(0)).astype(int) - 1
    x1, y1 = np.ceil(q.max(0)).astype(int) + 2
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, L), min(y1, H)
    d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
    if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0:
        continue
    X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
    a = ((q[1, 1] - q[2, 1]) * (X - q[2, 0]) + (q[2, 0] - q[1, 0]) * (Y - q[2, 1])) / d
    b = ((q[2, 1] - q[0, 1]) * (X - q[2, 0]) + (q[0, 0] - q[2, 0]) * (Y - q[2, 1])) / d
    c = 1 - a - b
    ok = (a > -0.02) & (b > -0.02) & (c > -0.02)
    POS[Y[ok], X[ok]] = (a[ok][:, None] * p[0] + b[ok][:, None] * p[1] + c[ok][:, None] * p[2])
for _ in range(6):                                  # marge autour des îles
    vide = np.isnan(POS[:, :, 0])
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        v = np.roll(POS, (dy, dx), (0, 1))
        m = vide & ~np.isnan(v[:, :, 0])
        POS[m] = v[m]
        vide &= ~m
x, y, z = POS[:, :, 0], POS[:, :, 1], POS[:, :, 2]
r, g, b = C[:, :, 0], C[:, :, 1], C[:, :, 2]
lum = C.mean(2)
vu = ~np.isnan(x)
N = C.copy()


def teindre(masque, couleur, ref=None, plage=(0.35, 1.12)):
    """Aplat de la couleur voulue ; les traits et ombres dessinés (plus sombres que « ref ») sont gardés."""
    m = masque & vu
    ref = ref or float(np.median(lum[m]))
    k = np.clip(lum[m] / ref, *plage)
    N[m] = np.clip(np.array(couleur) * k[:, None], 0, 255)
    print("TEINTE", couleur, int(m.sum()), "points, clarte de reference", round(ref))


peau = (r > 150) & (r - b > 75) & (g > 95)
creme = (lum > 105) & ~peau

bm = bmesh.new()
bm.from_mesh(me)
MI = M.inverted()
if NOM == "voisin":
    # Image : chemise bleu-gris, chapeau rond brun, ni barbe ni sangle.
    chapeau = (z > 0.985) & ~peau & (r - b > 20) & ((np.hypot(x, y) > 0.062) | (z > 1.035))
    haut = (z > 0.640) & (z < 0.925) & ~peau
    haut |= creme & (z > 0.52) & (z < 0.955)                          # poignets, col
    haut |= (z > 0.70) & (z < 0.93) & (np.abs(x) > 0.062)             # épaules : plus de bout de peau sous la sangle
    menton = (z > 0.905) & (y < -0.012) & (np.abs(x) < 0.06)           # la barbe descend sous le menton
    barbe = (z > 0.895) & (z < 0.972) & (y < 0.004) & ~peau & (r - b > 15) & (lum < 130) & (np.abs(x) < 0.075)
    haut &= ~(menton & (r - b > 15) & (lum < 130))
    teindre(haut & creme, (108, 119, 146))
    teindre(haut & ~creme, (108, 119, 146), plage=(0.97, 1.0))        # la sangle disparaît dans la chemise
    teindre(peau & ~haut, (232, 176, 138))
    for _ in range(4):                              # bord de la barbe : traits et demi-teintes
        gros = barbe.copy()
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            gros |= np.roll(barbe, (dy, dx), (0, 1))
        barbe = gros & (z > 0.895) & (z < 0.974) & (np.abs(x) < 0.08) & (y < 0.008) & ~haut
    teindre(barbe, (232, 176, 138), plage=(0.985, 1.0))
    bouche = (np.abs(z - (0.9515 + 6.0 * x * x)) < 0.0017) & (np.abs(x) < 0.019) & (y < -0.03)
    N[bouche & vu] = (138, 74, 62)                  # elle était cachée dans la barbe
    teindre(chapeau, (134, 78, 55))
    teindre(creme & (z > 1.012), (92, 50, 38))      # ruban
    for v in bm.verts:                              # bord du chapeau plus court (chapeau rond de l'image)
        p = M @ v.co
        q = math.hypot(p.x, p.y)
        if 0.985 < p.z < 1.045 and q > 0.066:
            f = (0.066 + (q - 0.066) * 0.50) / q
            v.co = MI @ Vector((p.x * f, p.y * f, p.z))
else:
    # Image : cheveux bruns, petit chapeau brun-rouge, chemisier crème, jupe brun-mauve.
    cheveux = (z > 0.90) & (r > 90) & (r - b > 95) & (g < 105)
    jupe = (z < 0.70) & (r - g > 40) & (r < 190) & (g < 90)
    teindre(jupe, (101, 58, 58))
    teindre(cheveux, (124, 74, 50))
    teindre((z > 0.52) & (z < 0.93) & (lum > 60) & ~peau & (r - b < 60) & (np.abs(r - g) < 40), (226, 209, 176))
    teindre((z < 0.13) & (lum > 110), (98, 90, 86))                   # bas gris
    teindre((z < 0.13) & (r > g) & (g > b + 25) & (lum < 110) & ~jupe, (88, 58, 48))
    TOP = 1.053
    for v in bm.verts:                              # le chignon rentre sous le chapeau
        p = M @ v.co
        if p.z > TOP:
            p.z = TOP + (p.z - TOP) * 0.3
        q = math.hypot(p.x, p.y + 0.036)
        if p.z > 1.034 and q > 0.068:
            f = 0.068 / q
            p.x, p.y = p.x * f, -0.036 + (p.y + 0.036) * f
        v.co = MI @ p
    # Jupe plus courte (image : on voit les bottines) : le tissu remonte vers la taille, les mollets s'allongent d'autant.
    HAUT_J, MONTE = 0.66, 0.085
    lisse = lambda t: (lambda u: u * u * (3 - 2 * u))(max(0.0, min(1.0, t)))
    tissu = np.zeros(len(me.vertices))              # part de la couleur de la jupe autour de chaque sommet
    for l in me.loops:
        q_ = uv[l.index].uv
        tissu[l.vertex_index] += 1 if jupe[min(H - 1, max(0, int(q_[1] * H))), min(L - 1, max(0, int(q_[0] * L)))] else -1
    autour = [[] for _ in tissu]
    for e in me.edges:
        i_, j_ = e.vertices
        autour[i_].append(j_)
        autour[j_].append(i_)
    tissu = np.sign(tissu)
    for _ in range(3):                              # points isolés : l'avis des voisins (sinon un coin de jupe reste en bas)
        tissu = np.sign([tissu[i_] * 0.9 + sum(tissu[j_] for j_ in q_) for i_, q_ in enumerate(autour)])
    for v in bm.verts:
        p = M @ v.co
        if p.z > HAUT_J or (p.z > 0.44 and abs(p.x) > 0.20):   # pas les mains
            continue
        jambe = p.z < 0.105 and (v.index >= len(tissu) or tissu[v.index] < 0) and min(math.hypot(p.x - s_ * 0.168, p.y + 0.030) for s_ in (-1, 1)) < 0.052
        if jambe or p.z < 0.05:
            p.z += MONTE * lisse((p.z - 0.050) / 0.050)
        else:
            u = (HAUT_J - p.z) / (HAUT_J - 0.09)
            p.z += MONTE * u
            p.x *= 1 - 0.06 * min(1.0, u)
            p.y *= 1 + 0.60 * min(1.0, u)           # de profil, la jupe était plate : un vrai cône
        v.co = MI @ p
    # Le chapeau : calotte ronde, bord relevé, ruban. Deux pastilles de couleur dans un coin vide de la texture.
    libre = np.argwhere(~vu[8:H - 8:8, 8:L - 8:8])
    coins = []
    for i, j in libre:
        i, j = 8 + i * 8, 8 + j * 8
        if not vu[i - 8:i + 9, j - 8:j + 9].any() and all(abs(i - a_) + abs(j - b_) > 40 for a_, b_ in coins):
            coins.append((i, j))
            if len(coins) == 2:
                break
    for (i, j), col in zip(coins, ((139, 72, 52), (92, 45, 36))):
        N[i - 7:i + 8, j - 7:j + 8] = col
    couche = bm.loops.layers.uv.active
    dl = bm.verts.layers.deform.active
    tete = corps.vertex_groups["mixamorig:Head"].index
    CX, CY, CZ, S = 0.0, -0.036, 1.043, 28
    profil = [(0.090, -0.004), (0.112, -0.006), (0.128, 0.004), (0.137, 0.022), (0.133, 0.025), (0.122, 0.011), (0.106, 0.004), (0.093, 0.006),
              (0.093, 0.026), (0.090, 0.030), (0.088, 0.048), (0.078, 0.066), (0.058, 0.080), (0.030, 0.087)]
    profil = [(q * 0.85, h * 0.85) for q, h in profil]
    anneaux = []
    for q, h in profil:
        an = []
        for k in range(S):
            a = math.tau * k / S
            pt = Vector((CX + math.cos(a) * q, CY + math.sin(a) * q * 1.06, CZ + h - 0.10 * (-math.sin(a)) * q * 0.9))   # incliné vers le front
            v = bm.verts.new(MI @ pt)
            v[dl][tete] = 1.0
            an.append(v)
        anneaux.append(an)
    faces = []
    for n in range(len(anneaux) - 1):
        for k in range(S):
            faces.append((bm.faces.new((anneaux[n][k], anneaux[n][(k + 1) % S], anneaux[n + 1][(k + 1) % S], anneaux[n + 1][k])), n == 7))
    faces.append((bm.faces.new(anneaux[-1]), False))
    for f, ruban in faces:
        f.smooth = True
        f.material_index = bm.faces[0].material_index if hasattr(bm.faces, "ensure_lookup_table") and not bm.faces.ensure_lookup_table() else 0
        i, j = coins[1 if ruban else 0]
        for k, l in enumerate(f.loops):             # un petit carré, pas un point : les tangentes restent calculables
            l[couche].uv = ((j + 0.5 + 3 * (k % 2)) / L, (i + 0.5 + 3 * (k // 2 % 2)) / H)
bm.normal_update()
bm.to_mesh(me)
bm.free()

px[:, :, :3] = N / 255
sortie = bpy.data.images.new(NOM + "_couleur_image", L, H)
sortie.pixels.foreach_set(px.ravel())
sortie.filepath_raw = os.path.abspath(os.path.join(DOS, NOM + "_couleur_image.png"))
sortie.file_format = 'PNG'
sortie.save()
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.path.join(DOS, NOM + "-image.blend")))

ap = next((a.split("=", 1)[1] for a in args if a.startswith("--apercu=")), None)
if ap:
    for m in me.materials:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE':
                n.image = sortie
                m.node_tree.nodes.active = n
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'FLAT'
    sc.display.shading.color_type = 'TEXTURE'
    sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x, sc.render.resolution_y = 500, 700
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = 'ORTHO'
    for nom, ang, ech, h in (("face", 0, 1.25, 0.55), ("tete", 0, 0.42, 0.97), ("tq", 40, 0.42, 0.97), ("dos", 180, 1.25, 0.55)):
        a = math.radians(ang)
        cam.data.ortho_scale = ech
        cam.location = Vector((math.sin(a) * 3, -math.cos(a) * 3, h))
        cam.rotation_euler = (Vector((0, 0, h)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(ap, "%s_%s.png" % (NOM, nom))
        bpy.ops.render.render(write_still=True)
