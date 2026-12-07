# Donne un squelette de chien (4 pattes, cou, tête, queue) et des animations à un modèle préparé
# par preparer_ia.py (chien_prepare.glb : maillage déplié + texture, pattes au sol, regarde vers -Y).
# Mixamo ne sait pas animer les quadrupèdes : tout est fait ici, par le code.
# Animations (30 images/s) : attendre, trotter, courir.
# Commande :
#   blender -b --factory-startup -P game/outils/blender/animer_chien.py -- chien_prepare.glb sortie.glb [apercu_prefixe]
import bpy, sys, math
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
src, dst = args[0], args[1]
apercu = args[2] if len(args) > 2 else None

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
mesh = next(o for o in bpy.data.objects if o.type == 'MESH')
mesh.name = "Chien"

# --------------------------------------------------------------------------
# Pelage plus blanc (la fiche d'IA est crème ; l'image cible montre un chien presque blanc).
# On rapproche du blanc les pixels clairs, et on garde la truffe et les traits sombres.
# --------------------------------------------------------------------------
BLANC = 0.62   # 0 = couleur d'origine, 1 = blanc crème
try:
    import numpy as np
    image = next(m for m in mesh.data.materials).node_tree.nodes
    image = next(n.image for n in image if n.type == 'TEX_IMAGE')
    px = np.array(image.pixels[:], dtype=np.float32).reshape(-1, 4)
    lum = px[:, 0] * 0.3 + px[:, 1] * 0.59 + px[:, 2] * 0.11
    clair = np.clip((lum - 0.33) / 0.15, 0.0, 1.0) * BLANC   # 0 pour les pixels sombres
    cible = np.array([0.99, 0.975, 0.945], dtype=np.float32)
    px[:, :3] = px[:, :3] * (1 - clair[:, None]) + cible * clair[:, None]
    # Les petits traits sombres du poil (parasites du transfert depuis le modèle détaillé) sont adoucis ;
    # la truffe, plus saturée, est gardée.
    mx = px[:, :3].max(axis=1); mn = px[:, :3].min(axis=1)
    sat = (mx - mn) / np.maximum(mx, 1e-4)
    trait = (lum < 0.33) & ~((sat > 0.42) & (px[:, 0] > 0.25))
    doux = np.array([0.72, 0.66, 0.62], dtype=np.float32)
    px[trait, :3] = px[trait, :3] * 0.4 + doux * 0.6
    image.pixels.foreach_set(px.ravel())
    image.update()
    print("PELAGE éclairci")
except Exception as e:
    print("PELAGE non modifié :", e)

# --------------------------------------------------------------------------
# Squelette. Le chien regarde vers -Y, la queue est vers +Y, sa gauche est du côté +X.
# --------------------------------------------------------------------------
X = 0.095   # écart des pattes
OS = {
    # nom: (début, fin, parent, rayon d'influence, douceur)
    "racine":    ((0, 0.05, 0.0),    (0, 0.05, 0.12),   None,       0.0,   0.05),
    "dos":       ((0, 0.30, 0.45),   (0, -0.15, 0.46),  "racine",   0.17,  0.05),
    "cou":       ((0, -0.15, 0.46),  (0, -0.27, 0.55),  "dos",      0.12,  0.05),
    "tete":      ((0, -0.27, 0.55),  (0, -0.46, 0.56),  "cou",      0.17,  0.05),
    "queue1":    ((0, 0.34, 0.50),   (0, 0.42, 0.62),   "dos",      0.05,  0.03),
    "queue2":    ((0, 0.42, 0.62),   (0, 0.47, 0.78),   "queue1",   0.05,  0.03),
}
for cote, sx in (("G", 1), ("D", -1)):
    OS[f"av_haut_{cote}"] = ((sx * X, -0.15, 0.40), (sx * X, -0.15, 0.18), "dos", 0.075, 0.025)
    OS[f"av_bas_{cote}"] = ((sx * X, -0.15, 0.18), (sx * X, -0.15, 0.02), f"av_haut_{cote}", 0.065, 0.025)
    OS[f"ar_haut_{cote}"] = ((sx * X, 0.27, 0.40), (sx * X, 0.27, 0.18), "dos", 0.075, 0.025)
    OS[f"ar_bas_{cote}"] = ((sx * X, 0.27, 0.18), (sx * X, 0.27, 0.02), f"ar_haut_{cote}", 0.065, 0.025)

ad = bpy.data.armatures.new("Squelette")
arm = bpy.data.objects.new("Squelette", ad)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for nom, (d, f, parent, _r, _s) in OS.items():
    eb = ad.edit_bones.new(nom)
    eb.head = Vector(d); eb.tail = Vector(f)
    if parent:
        eb.parent = ad.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')


# --------------------------------------------------------------------------
# Poids : chaque sommet suit les os dont il est proche (distance à l'os moins son rayon).
# --------------------------------------------------------------------------
def dist_segment(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


for nom in OS:
    mesh.vertex_groups.new(name=nom)
vide = 0
for v in mesh.data.vertices:
    p = Vector(v.co)
    poids = {}
    for nom, (d, f, _p, r, s) in OS.items():
        if nom == "racine":
            continue
        ecart = max(0.0, dist_segment(p, Vector(d), Vector(f)) - r)
        w = math.exp(-(ecart * ecart) / (2 * s * s))
        if w > 0.02:
            poids[nom] = w
    if not poids:   # sommet isolé : l'os le plus proche
        nom = min((n for n in OS if n != "racine"), key=lambda n: dist_segment(p, Vector(OS[n][0]), Vector(OS[n][1])))
        poids[nom] = 1.0
        vide += 1
    top = sorted(poids.items(), key=lambda kv: -kv[1])[:4]
    tot = sum(w for _n, w in top)
    for nom, w in top:
        mesh.vertex_groups[nom].add([v.index], w / tot, 'REPLACE')
print("SOMMETS SANS OS", vide)

mesh.parent = arm
mod = mesh.modifiers.new("Armature", 'ARMATURE')
mod.object = arm

# --------------------------------------------------------------------------
# Animations
# --------------------------------------------------------------------------
sc = bpy.context.scene
sc.render.fps = 30
pb = arm.pose.bones
REPOS = {n: arm.data.bones[n].matrix_local.to_3x3() for n in OS}   # axes de chaque os au repos


def tourner(nom, axe, angle):
    """Ajoute une rotation d'« angle » (radians) autour d'un axe du MONDE (« X », « Y » ou « Z »)."""
    bm = REPOS[nom]
    q = Matrix.Rotation(angle, 3, axe)
    loc = bm.inverted() @ q @ bm
    pb[nom].rotation_quaternion = (loc @ pb[nom].rotation_quaternion.to_matrix()).to_quaternion()


def deplacer(nom, delta):
    pb[nom].location = REPOS[nom].inverted() @ Vector(delta)


def remise_a_zero():
    for b in pb:
        b.rotation_mode = 'QUATERNION'
        b.rotation_quaternion = (1, 0, 0, 0)
        b.location = (0, 0, 0)


TOUS = list(OS.keys())
actions = {}


def creer(nom, images, pose):
    """pose(phase) place les os pour une phase 0..1 du cycle."""
    a = bpy.data.actions.new(nom)
    a.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = a
    for i in range(images):
        remise_a_zero()
        pose(i / images)
        for b in TOUS:
            pb[b].keyframe_insert("rotation_quaternion", frame=i + 1)
        pb["racine"].keyframe_insert("location", frame=i + 1)
    arm.animation_data.action = None
    actions[nom] = a
    print("ANIM", nom, images)


TAU = 2 * math.pi


def attendre(ph):
    # Respiration, petit mouvement de tête, queue qui remue doucement.
    s = math.sin(TAU * ph)
    tourner("dos", 'X', 0.012 * s)
    tourner("cou", 'X', -0.02 * s)
    tourner("tete", 'X', 0.05 * math.sin(TAU * ph + 0.6))
    tourner("tete", 'Z', 0.07 * math.sin(TAU * ph * 1.0 + 1.0))
    tourner("queue1", 'Z', 0.35 * math.sin(TAU * ph * 2))
    tourner("queue2", 'Z', 0.45 * math.sin(TAU * ph * 2 - 0.7))
    deplacer("racine", (0, 0, 0.004 * s))


def patte(avant, cote, theta, flex):
    """Une patte : balancement du haut (theta) et pliage du bas (flex), autour de l'axe X du monde.
    Angle positif = le pied part vers l'arrière (le chien avance vers -Y)."""
    pre = "av" if avant else "ar"
    tourner(f"{pre}_haut_{cote}", 'X', theta)
    tourner(f"{pre}_bas_{cote}", 'X', flex)


def trot(amp, pli, rebond, queue_vit):
    def pose(ph):
        a = TAU * ph
        # Trot : avant gauche + arrière droite ensemble, puis l'autre diagonale.
        for avant, cote, dec in ((True, "G", 0.0), (False, "D", 0.0), (True, "D", 0.5), (False, "G", 0.5)):
            p = a + TAU * dec
            theta = math.sin(p) * amp * (1.0 if avant else 0.9)
            flex = max(0.0, math.cos(p)) * pli
            patte(avant, cote, theta, flex)
        tourner("dos", 'X', 0.03 * math.sin(2 * a))
        tourner("cou", 'X', -0.04 * math.sin(2 * a + 0.5))
        tourner("tete", 'X', 0.03 * math.sin(2 * a + 1.0))
        tourner("queue1", 'Z', 0.4 * math.sin(a * queue_vit))
        tourner("queue2", 'Z', 0.5 * math.sin(a * queue_vit - 0.8))
        deplacer("racine", (0, 0, rebond * abs(math.cos(a))))
    return pose


def galop(amp, pli, arc, rebond):
    def pose(ph):
        a = TAU * ph
        # Galop : les deux pattes avant ensemble, les deux arrière ensemble, décalées.
        for avant, cote, dec in ((True, "G", 0.0), (True, "D", 0.06), (False, "G", 0.45), (False, "D", 0.51)):
            p = a + TAU * dec
            patte(avant, cote, math.sin(p) * amp, max(0.0, math.cos(p)) * pli)
        tourner("dos", 'X', arc * math.sin(a + 0.8))       # le dos s'arque et s'étire
        tourner("cou", 'X', -arc * 0.7 * math.sin(a + 0.8))
        tourner("tete", 'X', 0.05 * math.sin(a + 2.0))
        tourner("queue1", 'Z', 0.4 * math.sin(a * 2))
        tourner("queue2", 'Z', 0.5 * math.sin(a * 2 - 0.8))
        deplacer("racine", (0, 0, rebond * (0.5 + 0.5 * math.sin(a + 2.2))))
    return pose


creer("attendre", 60, attendre)
creer("trotter", 24, trot(0.50, 0.95, 0.012, 1.0))
creer("courir", 14, galop(0.80, 1.20, 0.10, 0.030))

# --------------------------------------------------------------------------
# Aperçu (facultatif) : quelques images de chaque animation vues de côté
# --------------------------------------------------------------------------
if apercu:
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'FLAT'; sc.display.shading.color_type = 'TEXTURE'
    sc.render.resolution_x = 360; sc.render.resolution_y = 300
    sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.55, 0.55, 0.55)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 1.2
    d = Vector((1, 0.0, 0.05)).normalized()
    cam.location = Vector((0, 0, 0.4)) + d * 5
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    for nom, a in actions.items():
        arm.animation_data.action = a
        if hasattr(a, "slots") and len(a.slots):
            arm.animation_data.action_slot = a.slots[0]
        n = int(a.frame_range[1])
        for k in range(4):
            sc.frame_set(1 + (n * k) // 4)
            sc.render.filepath = f"{apercu}_{nom}_{k}.png"
            bpy.ops.render.render(write_still=True)
    arm.animation_data.action = None

# --------------------------------------------------------------------------
# Une piste NLA par animation (l'exportateur glTF les exporte toutes, avec leur nom)
# --------------------------------------------------------------------------
arm.animation_data_create()
arm.animation_data.action = None
for nom, a in actions.items():
    tr = arm.animation_data.nla_tracks.new()
    tr.name = nom
    st = tr.strips.new(nom, int(a.frame_range[0]), a)
    st.name = nom
    tr.mute = True
remise_a_zero()

bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_animation_mode='NLA_TRACKS',
                          export_force_sampling=True, export_optimize_animation_size=True)
print("EXPORT", dst)
