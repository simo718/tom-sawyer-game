# Assemble un personnage Mixamo et ses animations en un seul .glb pour Godot.
#
# Entrées : le personnage avec squelette (FBX « With Skin », T-pose, ou .blend de rig_auto.py) et un dossier d'animations
# (FBX « Without Skin »). Chaque fichier d'animation donne une animation du même nom dans Godot.
# Le script ajoute aussi « peindre » (coup de pinceau, absent de Mixamo), fabriquée à partir de
# « attendre » en remplaçant le bras droit.
# Commande :
#   blender -b --factory-startup -P game/outils/blender/assembler_mixamo.py -- perso.fbx dossier_anims sortie.glb [apercu_prefixe] [--garder-bras]
# --garder-bras : garde les bras de Mixamo (pour un adulte en robe large comme Polly : les bras refaits
# pendent trop près du corps et rentrent dans la jupe).
# --jupe : robe longue. Mixamo attache la jupe aux jambes, qui la plient et la déchirent à chaque pas.
# On la rattache surtout au bassin (un peu aux cuisses, pour qu'elle bouge) ; seuls les souliers,
# sous l'ourlet (trouvé tout seul), suivent les pieds.
import bpy, sys, os, math
from mathutils import Vector, Matrix, Quaternion

args = sys.argv[sys.argv.index("--") + 1:]
garder_bras = "--garder-bras" in args
jupe = "--jupe" in args
args = [a for a in args if a not in ("--garder-bras", "--jupe")]
src, dossier, dst = args[0], args[1], args[2]
apercu = args[3] if len(args) > 3 else None

if src.lower().endswith(".blend"):
    # Squelette posé par rig_auto.py (personnage refusé par l'auto-rigger de Mixamo).
    bpy.ops.wm.open_mainfile(filepath=src)
else:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=src)
arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
mesh = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
arm.name = "Squelette"
arm.animation_data_create()


def rendre_jupe_rigide():
    mw_m = mesh.matrix_world
    pts = [(mw_m @ v.co) for v in mesh.data.vertices]
    z0 = min(p.z for p in pts); h = max(p.z for p in pts) - z0
    cx = sum(p.x for p in pts) / len(pts); cy = sum(p.y for p in pts) / len(pts)
    # Largeur du personnage par tranche de hauteur : l'ourlet est là où elle s'élargit d'un coup.
    def largeur(a, b):
        r = [max(abs(p.x - cx), abs(p.y - cy)) for p in pts if a <= (p.z - z0) / h < b]
        return max(r) if r else 0.0
    # (Polly : 0,12 aux chevilles, 0,22 à l'ourlet.) On garde une tranche de marge sous l'ourlet.
    l_min = largeur(0.03, 0.04)
    ourlet = 0.04
    while ourlet < 0.25 and largeur(ourlet, ourlet + 0.01) < l_min * 1.5:
        l_min = min(l_min, largeur(ourlet, ourlet + 0.01))
        ourlet += 0.01
    ourlet -= 0.01
    print("JUPE ourlet a", round(ourlet, 2), "de la hauteur ; chevilles", round(l_min, 3))
    groupes = {g.name: g.index for g in mesh.vertex_groups}
    jambes = [n for n in groupes if any(k in n for k in ("UpLeg", "Leg", "Foot", "ToeBase"))]
    hanches = mesh.vertex_groups.get("mixamorig:Hips")
    n = 0
    for v, p in zip(mesh.data.vertices, pts):
        zr = (p.z - z0) / h
        rayon = max(abs(p.x - cx), abs(p.y - cy))
        if zr > 0.62 or zr < 0.03:
            continue  # au-dessus de la taille, ou semelles
        if zr < ourlet + 0.02 and rayon < l_min * 1.1:
            continue  # chevilles et souliers (l'ourlet, lui, est plus large)
        pris = 0.0
        for ge in v.groups:
            nom = mesh.vertex_groups[ge.group].name
            if nom in jambes:
                # Un peu de cuisse (la jupe ondule), rien du genou ni du pied.
                garde = ge.weight * (0.2 if "UpLeg" in nom else 0.0)
                pris += ge.weight - garde
                mesh.vertex_groups[ge.group].add([v.index], garde, 'REPLACE')
        if pris > 0:
            hanches.add([v.index], pris, 'ADD')
            n += 1
    print("JUPE sommets rattaches au bassin :", n)


if jupe:
    rendre_jupe_rigide()


def assigner(action):
    arm.animation_data.action = action
    if hasattr(action, "slots") and len(action.slots):
        arm.animation_data.action_slot = action.slots[0]


# --- Animations Mixamo ---
actions = {}
for f in sorted(os.listdir(dossier)):
    if not f.lower().endswith(".fbx"):
        continue
    avant_a = set(bpy.data.actions)
    avant_o = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(dossier, f))
    nouv = [a for a in bpy.data.actions if a not in avant_a]
    for o in set(bpy.context.scene.objects) - avant_o:
        bpy.data.objects.remove(o, do_unlink=True)
    if not nouv:
        print("PAS D'ANIMATION", f)
        continue
    a = nouv[0]
    a.name = os.path.splitext(f)[0]
    a.use_fake_user = True
    actions[a.name] = a
    print("ANIM", a.name, tuple(int(x) for x in a.frame_range))

sc = bpy.context.scene


def enlever_cles(action, noms_os):
    """Enlève d'une action les clés des os donnés (pour en poser de nouvelles)."""
    try:
        # Blender 4.4+ (actions à « slots ») : les courbes sont dans des couches.
        for layer in action.layers:
            for strip in layer.strips:
                for cb in strip.channelbags:
                    for fc in list(cb.fcurves):
                        if any(f'"{b}"' in fc.data_path for b in noms_os):
                            cb.fcurves.remove(fc)
    except AttributeError:
        for fc in list(action.fcurves):
            if any(f'"{b}"' in fc.data_path for b in noms_os):
                action.fcurves.remove(fc)


mw = arm.matrix_world
haut = Vector((0, 0, 1))
pb = arm.pose.bones
sc.frame_set(1)
bpy.context.view_layer.update()
epaule = mw @ pb["mixamorig:RightArm"].head
gauche = mw @ pb["mixamorig:LeftArm"].head
droite_dir = (epaule - gauche).normalized()          # vers la droite du personnage
avant = haut.cross(droite_dir).normalized()          # vers l'avant du personnage
print("AVANT", tuple(round(c, 2) for c in avant), "DROITE", tuple(round(c, 2) for c in droite_dir))


def orienter(nom, direction):
    """Tourne l'os pour que son axe Y (le long de l'os) suive « direction » (monde)."""
    b = pb[nom]
    m_monde = mw @ b.matrix
    y_act = (m_monde.to_3x3() @ Vector((0, 1, 0))).normalized()
    rot = y_act.rotation_difference(direction.normalized())
    nouvelle = Matrix.Translation(m_monde.translation) @ rot.to_matrix().to_4x4() @ Matrix.Translation(-m_monde.translation) @ m_monde
    b.matrix = mw.inverted() @ nouvelle
    bpy.context.view_layer.update()


def os_du_bras(cote):
    return [f"mixamorig:{cote}Arm", f"mixamorig:{cote}ForeArm", f"mixamorig:{cote}Hand"]


# --- « attendre » : Breathing Idle lève parfois les avant-bras ; sur l'image de gameplay,
# Tom laisse pendre ses bras. On garde le corps de Mixamo et on refait les deux bras. ---
base = actions["attendre"]
assigner(base)
if not garder_bras:
    enlever_cles(base, os_du_bras("Right") + os_du_bras("Left"))
f0, f1 = (int(x) for x in base.frame_range)
for f in (range(f0, f1 + 1, 5) if not garder_bras else []):
    sc.frame_set(f)
    respire = math.sin((f - f0) / 30.0 * 2.0 * math.pi / 3.3)   # une respiration toutes les ~3 s
    for cote, signe in (("Right", 1.0), ("Left", -1.0)):
        cote_dir = droite_dir * signe
        b, ab, m = os_du_bras(cote)
        orienter(b, -haut + cote_dir * (0.2 + 0.02 * respire) + avant * 0.04)
        d_av = -haut + avant * 0.28 + cote_dir * 0.06
        orienter(ab, d_av)
        orienter(m, d_av - avant * 0.1)
        for nom in (b, ab, m):
            pb[nom].keyframe_insert("rotation_quaternion", frame=f)
print("ANIM attendre (bras refaits)", (f0, f1))

# --- « marcher » / « courir » : avec ce modèle, Mixamo garde les bras écartés et pliés devant
# (effet « robot »). On refait les bras : ils pendent et se balancent à l'opposé de la jambe
# du même côté (lue dans l'animation de Mixamo), coudes pliés quand il court. ---
for nom_anim, course in (("marcher", False), ("courir", True)):
    if nom_anim not in actions or garder_bras:
        continue
    act = actions[nom_anim]
    assigner(act)
    enlever_cles(act, os_du_bras("Right") + os_du_bras("Left"))
    f0, f1 = (int(x) for x in act.frame_range)
    for f in range(f0, f1 + 1, 2):
        sc.frame_set(f)
        bpy.context.view_layer.update()
        for cote, signe in (("Right", 1.0), ("Left", -1.0)):
            cote_dir = droite_dir * signe
            cuisse = pb[f"mixamorig:{cote}UpLeg"]
            d_cuisse = ((mw @ cuisse.tail) - (mw @ cuisse.head)).normalized()
            pas = d_cuisse.dot(avant)          # > 0 : la jambe de ce côté est devant
            b, ab, m = os_du_bras(cote)
            ampleur = 1.0 if course else 1.15
            d_bras = (-haut + cote_dir * 0.16 - avant * pas * ampleur).normalized()
            orienter(b, d_bras)
            if course:
                d_av = (avant * 0.85 - haut * 0.4 + cote_dir * 0.04 - avant * pas * 0.4).normalized()
            else:
                d_av = (d_bras + avant * 0.3).normalized()
            orienter(ab, d_av)
            orienter(m, d_av - avant * 0.08)
            for nom in (b, ab, m):
                pb[nom].keyframe_insert("rotation_quaternion", frame=f)
    print("ANIM", nom_anim, "(bras refaits)", (f0, f1))

# --- « peindre » : copie de « attendre », bras droit qui donne des coups de pinceau ---
peindre = base.copy()
peindre.name = "peindre"
peindre.use_fake_user = True
assigner(peindre)
os_bras = os_du_bras("Right")
enlever_cles(peindre, os_bras)

f0, f1 = (int(x) for x in base.frame_range)
CYCLE = 30  # un coup de pinceau par seconde (montée + descente)
for f in range(f0, f1 + 1, 3):
    sc.frame_set(f)
    t = (f - f0) / CYCLE * 2.0 * math.pi
    s = math.sin(t)
    # Bras : vers l'avant, un peu vers le bas et sur le côté ; il suit légèrement le pinceau.
    d_bras = avant * 0.85 + droite_dir * 0.2 - haut * (0.3 - 0.2 * s)
    orienter("mixamorig:RightArm", d_bras)
    # Avant-bras : relevé vers l'avant, il monte et descend (le coup de pinceau).
    a = math.radians(10 + 35 * s)
    d_av = avant * math.cos(a) + haut * math.sin(a) + droite_dir * 0.05
    orienter("mixamorig:RightForeArm", d_av)
    # Main : dans le prolongement, poignet un peu cassé.
    orienter("mixamorig:RightHand", d_av + haut * 0.2 * s)
    for nom in os_bras:
        pb[nom].keyframe_insert("rotation_quaternion", frame=f)
print("ANIM peindre", (f0, f1))

# --- Une piste NLA par animation : l'exportateur glTF les exporte toutes, avec leur nom ---
arm.animation_data.action = None
for nom, a in list(actions.items()) + [("peindre", peindre)]:
    tr = arm.animation_data.nla_tracks.new()
    tr.name = nom
    st = tr.strips.new(nom, int(a.frame_range[0]), a)
    st.name = nom
    tr.mute = True

# --- Aperçu (facultatif) : une image de « peindre » à deux moments ---
if apercu:
    for tr in arm.animation_data.nla_tracks:
        tr.mute = True
    assigner(peindre)
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'FLAT'; sc.display.shading.color_type = 'TEXTURE'
    sc.render.resolution_x = 400; sc.render.resolution_y = 500
    sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.5, 0.5, 0.5)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 1.8
    c = Vector((0, 0, 0.6))
    for nom, ang in (("cote", 70), ("trois_quarts", 30)):
        d = (avant * math.cos(math.radians(ang)) + droite_dir * math.sin(math.radians(ang)) + haut * 0.1).normalized()
        cam.location = c + d * 10; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        for f in (f0 + 7, f0 + 22):
            sc.frame_set(f)
            sc.render.filepath = f"{apercu}_{nom}_{f}.png"
            bpy.ops.render.render(write_still=True)
    arm.animation_data.action = None

bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_animation_mode='NLA_TRACKS',
                          export_force_sampling=True, export_optimize_animation_size=True)
print("EXPORT", dst)
