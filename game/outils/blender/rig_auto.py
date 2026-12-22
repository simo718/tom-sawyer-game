# Pose un squelette Mixamo sur un personnage SANS passer par l'auto-rigger de Mixamo
# (il refusait le voisin et la promeneuse le 07/12/2026 : « Unknown error while generating motion »).
#
# Principe :
#   1. on reprend le squelette d'un personnage déjà riggé par Mixamo (le « modèle », ex. Polly, 41 os) ;
#   2. on déplace ses articulations sur le nouveau corps, d'après les repères (menton, poignets, coudes,
#      genoux, entrejambe) en centimètres depuis les pieds, comme ceux qu'on pose sur Mixamo
#      (mixamo.espionner() les note) ; chaque articulation est recentrée dans le membre ;
#   3. Blender calcule les poids tout seul (« poids automatiques ») ;
#   4. on replie bras et jambes à l'angle exact du modèle, et cette pose devient la pose de repos :
#      les animations téléchargées pour le modèle jouent alors telles quelles sur le nouveau personnage.
# La sortie est un .blend que assembler_mixamo.py accepte à la place du FBX de Mixamo.
#
# Commande :
#   blender -b --factory-startup -P game/outils/blender/rig_auto.py -- modele-squelette.fbx perso.fbx reperes.json sortie.blend [apercu_prefixe]
# reperes.json : {"chin":[0,90.05],"larm":[-23.5,59.4],"lelbow":[-21.3,71.9],"lknee":[-8.7,30],"groin":[0,49.9]}
#   (larm = poignet ; un seul côté suffit, l'autre est symétrique ; x en cm, y = hauteur en cm)
import bpy, sys, json, math
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
# --poids=parties : poids calculés par le script d'après les groupes « P_<partie> » du maillage (voir tom_da.py),
# au lieu des poids automatiques de Blender (qui échouent sur un maillage fait de pièces séparées).
poids_parties = "--poids=parties" in args
# --naturel : colonne droite, épaules au centre du bras, et pose de repos = pose du modèle (bras le long du corps).
# À utiliser avec animer_enfant.py. Sans lui, la colonne suivait le volume des cheveux et du ventre (zigzag de 44°)
# et les bras étaient repliés à l'angle d'un autre squelette : gestes tordus (Tom et Huck, 22/12/2026).
naturel = "--naturel" in args
args = [a for a in args if not a.startswith("--")]
src_modele, src_perso, src_reperes, dst = args[0], args[1], args[2], args[3]
apercu = args[4] if len(args) > 4 else None
reperes = json.load(open(src_reperes, encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src_modele)
arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
# Piège : le FBX de Mixamo porte une « animation » d'une image (la pose en T) qui écrase toute pose posée
# par script. On l'enlève : on travaille sur la pose de repos (bras le long du corps).
if arm.animation_data:
    arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.matrix_basis = Matrix.Identity(4)
for o in [o for o in bpy.context.scene.objects if o.type == 'MESH']:
    bpy.data.objects.remove(o, do_unlink=True)
avant = set(bpy.context.scene.objects)
if src_perso.lower().endswith(".blend"):
    # Maillage fabriqué dans Blender (tom_da.py) : on prend le premier objet maillage du fichier.
    with bpy.data.libraries.load(src_perso) as (de, vers):
        vers.objects = list(de.objects)
    for o in vers.objects:
        if o is not None:
            bpy.context.scene.collection.objects.link(o)
else:
    bpy.ops.import_scene.fbx(filepath=src_perso)
corps = next(o for o in bpy.context.scene.objects if o not in avant and o.type == 'MESH')
bpy.ops.object.select_all(action='DESELECT')
corps.select_set(True)
bpy.context.view_layer.objects.active = corps
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

mw = arm.matrix_world
mwi = mw.inverted()
pts = [corps.matrix_world @ v.co for v in corps.data.vertices]
H = max(p.z for p in pts) - min(p.z for p in pts)
z_sol = min(p.z for p in pts)


def rep(nom):
    x, y = reperes[nom]
    return abs(x) / 100.0, y / 100.0 + z_sol


def centre(x, z, rx=0.035, rz=0.035, cote=0):
    """Centre du membre autour du point (x, z) vu de face (moyenne des sommets proches)."""
    sel = [p for p in pts if abs(p.x - x) < rx and abs(p.z - z) < rz and (cote == 0 or p.x * cote > 0)]
    if not sel:
        return Vector((x, 0.0, z))
    n = len(sel)
    return Vector((sum(p.x for p in sel) / n, sum(p.y for p in sel) / n, sum(p.z for p in sel) / n))


# --- Le squelette du modèle, en coordonnées du monde ---
os_ref = {}
for b in arm.data.bones:
    os_ref[b.name] = {
        "tete": mw @ b.head_local, "queue": mw @ b.tail_local,
        "mat": b.matrix_local.copy(), "parent": b.parent.name if b.parent else None,
    }
P = "mixamorig:"


def ref(nom):
    return os_ref[P + nom]["tete"]


# Côté « Left » du modèle : signe de x.
s_g = 1.0 if ref("LeftArm").x > 0 else -1.0
avant_y = -1.0 if (ref("LeftToeBase").y - ref("LeftFoot").y) < 0 else 1.0

# --- Articulations du nouveau corps ---
_, z_menton = rep("chin")
_, z_entre = rep("groin")
xw, zw = rep("larm")
xe, ze = rep("lelbow")
xk, zk = rep("lknee")
cible = {}
for cote, s in (("Left", s_g), ("Right", -s_g)):
    cible[cote + "Hand"] = centre(s * xw, zw, cote=s)
    cible[cote + "ForeArm"] = centre(s * xe, ze, cote=s)
    cible[cote + "Leg"] = centre(s * xk, zk, rx=0.05, cote=s)
    # Cheville : au-dessus du soulier ; pointe du pied : le sommet le plus en avant au ras du sol.
    k = cible[cote + "Leg"]
    z_chev = z_sol + 0.065 * H
    cheville = centre(k.x, z_chev, rx=0.06, rz=0.015, cote=s)
    cible[cote + "Foot"] = cheville
    bas = [p for p in pts if p.z < z_sol + 0.035 * H and p.x * s > 0]
    pointe = max(bas, key=lambda p: p.y * avant_y)
    bout = Vector((cheville.x, pointe.y, z_sol + 0.02 * H))
    cible[cote + "ToeBase"] = cheville.lerp(bout, 0.7)
    cible[cote + "ToeBase"].z = z_sol + 0.025 * H
    cible[cote + "Toe_End"] = bout

# Bassin, colonne, cou, tête : hauteurs prises entre l'entrejambe et le menton, proportions du modèle.
r_entre = ref("LeftUpLeg").z - 0.04 * (ref("HeadTop_End").z - z_sol)   # entrejambe estimé du modèle
r_menton = (ref("Neck").z + ref("Head").z) * 0.5
st = (z_menton - z_entre) / max(r_menton - r_entre, 1e-3)


def hauteur(z_ref):
    return z_entre + (z_ref - r_entre) * st


def axe(z, rx=0.08):
    c = centre(0.0, z, rx=rx, rz=0.02)
    return Vector((0.0, c.y, z))


for nom in ("Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"):
    cible[nom] = axe(hauteur(ref(nom).z))
if naturel:
    y_axe = (cible["LeftFoot"].y + cible["RightFoot"].y) * 0.5 - 0.012   # bassin et tête à l'aplomb des chevilles
    for nom in ("Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"):
        cible[nom].y = y_axe
z_haut = max(p.z for p in pts)
cible["HeadTop_End"] = Vector((0.0, cible["Head"].y, min(hauteur(ref("HeadTop_End").z), z_haut - 0.01)))
for cote, s in (("Left", s_g), ("Right", -s_g)):
    k = cible[cote + "Leg"]
    cible[cote + "UpLeg"] = Vector((k.x * 0.85, cible["Hips"].y, hauteur(ref("LeftUpLeg").z)))
    # Épaule : même place relative que sur le modèle (largeur proportionnelle au coude).
    e = cible[cote + "ForeArm"]
    lg = abs(e.x) / max(abs(ref("LeftForeArm").x), 1e-3)
    for nom in ("Shoulder", "Arm"):
        r = ref("Left" + nom)
        cible[cote + nom] = Vector((s * abs(r.x) * lg, cible["Spine2"].y, hauteur(r.z)))
    if naturel:
        b = cible[cote + "Arm"]
        b.y = centre(b.x + s * 0.02, b.z - 0.05, rx=0.03, rz=0.03, cote=s).y
    # Coude : le repère posé à la main tombe souvent trop haut (bras « court ») ; on le met à mi-chemin
    # de l'épaule au poignet (bras et avant-bras de même longueur), recentré dans le membre.
    a, w = cible[cote + "Arm"], cible[cote + "Hand"]
    m = a.lerp(w, 0.5)
    cible[cote + "ForeArm"] = centre(m.x + s * 0.01, m.z, cote=s)

# --- Déplacer les os (mode édition), en gardant leur « roulis » (rotation autour de l'os) ---
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
nouv_tete = {}


def nom_court(n):
    return n[len(P):] if n.startswith(P) else n


# Ordre parent d'abord.
ordre = []
def parcourir(b):
    ordre.append(b.name)
    for c in b.children:
        parcourir(c)
for b in arm.data.bones:
    if b.parent is None:
        parcourir(b)

for n in ordre:
    c = nom_court(n)
    r = os_ref[n]
    if c in cible:
        nouv_tete[n] = cible[c]
        continue
    # Os sans cible (doigts...) : suivent leur parent, à l'échelle de l'os parent.
    p = r["parent"]
    rp = os_ref[p]
    d_old = rp["queue"] - rp["tete"]
    pt = nouv_tete[p]
    enfants_p = [m for m in ordre if os_ref[m]["parent"] == p]
    if p in nouv_tete and any(nom_court(m) in cible for m in enfants_p):
        m_c = next(m for m in enfants_p if nom_court(m) in cible)
        d_new = cible[nom_court(m_c)] - pt
        d_ref = os_ref[m_c]["tete"] - rp["tete"]
    else:
        d_new, d_ref = None, None
    if d_new is not None and d_ref.length > 1e-6:
        rot = d_ref.rotation_difference(d_new)
        k = d_new.length / d_ref.length
    else:
        gp = os_ref[p]["parent"]
        rot = Matrix.Identity(3).to_quaternion()
        k = 1.0
        if gp and gp in nouv_tete:
            d_ref = os_ref[p]["tete"] - os_ref[gp]["tete"]
            d_new = nouv_tete[p] - nouv_tete[gp]
            if d_ref.length > 1e-6:
                rot = d_ref.rotation_difference(d_new)
                k = d_new.length / d_ref.length
    nouv_tete[n] = pt + rot @ ((r["tete"] - rp["tete"]) * k)

for n in ordre:
    b = eb[n]
    r = os_ref[n]
    tete = nouv_tete[n]
    # Direction : vers l'enfant « principal » (celui vers qui l'os pointait), sinon tournée comme le parent.
    enfants = [m for m in ordre if os_ref[m]["parent"] == n]
    d_old = r["queue"] - r["tete"]
    if enfants:
        m = min(enfants, key=lambda m: (os_ref[m]["tete"] - r["queue"]).length)
        d_ref = os_ref[m]["tete"] - r["tete"]
        d_new = nouv_tete[m] - tete
        if d_ref.length < 1e-6 or d_new.length < 1e-6:
            rot = Matrix.Identity(3).to_quaternion(); k = 1.0
        else:
            rot = d_ref.rotation_difference(d_new); k = d_new.length / d_ref.length
    else:
        p = r["parent"]
        d_ref = r["tete"] - os_ref[p]["tete"]
        d_new = tete - nouv_tete[p]
        rot = d_ref.rotation_difference(d_new) if d_ref.length > 1e-6 and d_new.length > 1e-6 else Matrix.Identity(3).to_quaternion()
        k = d_new.length / d_ref.length if d_ref.length > 1e-6 else 1.0
    queue = tete + rot @ (d_old * k)
    z_old = (mw.to_3x3() @ (r["mat"].to_3x3() @ Vector((0, 0, 1)))).normalized()
    b.head = mwi @ tete
    b.tail = mwi @ queue
    b.align_roll(mwi.to_3x3() @ (rot @ z_old))
bpy.ops.object.mode_set(mode='OBJECT')

# --- Poids automatiques ---
bpy.ops.object.select_all(action='DESELECT')
corps.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
if poids_parties:
    bpy.ops.object.parent_set(type='ARMATURE_NAME')
    cote_pos = "Left" if s_g > 0 else "Right"
    cote_neg = "Right" if s_g > 0 else "Left"
    def os_de(*noms):
        return [P + n for n in noms]
    def cotes(cote, *bases):
        return [P + cote + b for b in bases]
    CARTE = {
        "tete": os_de("Head", "Neck"), "cheveux": os_de("Head"), "chapeau": os_de("Head"),
        "cou": os_de("Neck", "Head", "Spine2"),
        "torse": os_de("Hips", "Spine", "Spine1", "Spine2", "Neck"),
        "bassin": os_de("Hips", "Spine") + cotes("Left", "UpLeg") + cotes("Right", "UpLeg"),
    }
    for suf, cote in (("g", cote_pos), ("d", cote_neg)):
        CARTE["jambe_h" + suf] = os_de("Hips") + cotes(cote, "UpLeg", "Leg")
        CARTE["jambe_b" + suf] = cotes(cote, "UpLeg", "Leg", "Foot")
        CARTE["pied_" + suf] = cotes(cote, "Leg", "Foot", "ToeBase")
        CARTE["bras_" + suf] = os_de("Spine2") + cotes(cote, "Shoulder", "Arm", "ForeArm")
        CARTE["avantbras_" + suf] = cotes(cote, "Arm", "ForeArm", "Hand")
        CARTE["main_" + suf] = cotes(cote, "ForeArm", "Hand")
    segs = {}
    for b in arm.data.bones:
        segs[b.name] = (mw @ b.head_local, mw @ b.tail_local)
    def dist_seg(p, a, bb):
        ab = bb - a
        t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.dot(ab), 1e-9)))
        return (p - (a + ab * t)).length
    gro = {g.name: g.index for g in corps.vertex_groups}
    for n in segs:
        if n not in gro:
            corps.vertex_groups.new(name=n)
    mwc = corps.matrix_world
    manque = 0
    for v in corps.data.vertices:
        parts = [g for g in v.groups if corps.vertex_groups[g.group].name.startswith("P_")]
        if not parts:
            manque += 1
            continue
        part = corps.vertex_groups[parts[0].group].name[2:]
        os_ok = [n for n in CARTE.get(part, []) if n in segs]
        if not os_ok:
            manque += 1
            continue
        pw = mwc @ v.co
        ws = {n: 1.0 / (dist_seg(pw, *segs[n]) + 0.04) ** 1.5 for n in os_ok}
        # garder les 3 plus forts, enlever les poids insignifiants
        top = sorted(ws.items(), key=lambda kv: -kv[1])[:3]
        tot = sum(w for _, w in top)
        for n, w in top:
            if w / tot > 0.04:
                corps.vertex_groups[n].add([v.index], w / tot, 'REPLACE')
    for g in [g for g in corps.vertex_groups if g.name.startswith("P_")]:
        corps.vertex_groups.remove(g)
    print("POIDS (parties) : sommets sans partie reconnue", manque)
else:
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
sans = sum(1 for v in corps.data.vertices if not any(g.weight > 0.01 for g in v.groups))
print("POIDS : sommets sans os", sans, "sur", len(corps.data.vertices))

# --- Bras et jambes repliés à l'angle du modèle, puis cette pose devient la pose de repos ---
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')
membres = [n for n in ordre if any(k in nom_court(n) for k in ("Arm", "Hand", "UpLeg", "Leg", "Foot", "Toe"))
           and "Shoulder" not in n]
for n in ([] if naturel else membres):
    pb = arm.pose.bones[n]
    m = pb.matrix.copy()
    rot_ref = os_ref[n]["mat"].to_3x3().normalized()
    # Même taille que l'os actuel (l'échelle de la matrice est 1 dans l'espace du squelette).
    pb.matrix = Matrix.Translation(m.translation) @ rot_ref.to_4x4()
    bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT')
corps.select_set(True)
bpy.context.view_layer.objects.active = corps
mod = next(m for m in corps.modifiers if m.type == 'ARMATURE')
bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')
bpy.ops.pose.armature_apply(selected=False)
bpy.ops.object.mode_set(mode='OBJECT')
mod = corps.modifiers.new("Armature", 'ARMATURE')
mod.object = arm

for n in ("Hips", "LeftArm", "LeftForeArm", "LeftHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "Head"):
    print("OS", n, tuple(round(c, 3) for c in (mw @ arm.data.bones[P + n].head_local)))

# --- Aperçu : repos et une pose de test (poids à vérifier à l'œil) ---
if apercu:
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'
    sc.render.resolution_x = 420; sc.render.resolution_y = 520
    sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.5, 0.5, 0.5)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = H * 1.25
    c = Vector((0, 0, z_sol + H * 0.5))

    def photo(nom, ang):
        d = Vector((math.sin(math.radians(ang)), avant_y * math.cos(math.radians(ang)), 0.05)).normalized()
        cam.location = c + d * 10
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = f"{apercu}_{nom}.png"
        bpy.ops.render.render(write_still=True)

    photo("repos_face", 0)
    pbs = arm.pose.bones
    for nom, axe_r, ang in (("LeftArm", 'X', -70), ("RightForeArm", 'X', 80), ("LeftUpLeg", 'X', -50),
                            ("LeftLeg", 'X', 70), ("Head", 'Y', 35), ("Spine1", 'X', 15)):
        pb = pbs[P + nom]
        pb.rotation_mode = 'XYZ'
        setattr(pb.rotation_euler, axe_r.lower(), math.radians(ang))
    bpy.context.view_layer.update()
    photo("test_face", 0)
    photo("test_profil", 90)
    for pb in pbs:
        pb.rotation_euler = (0, 0, 0)
        pb.rotation_mode = 'QUATERNION'

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=dst)
print("SAUVE", dst)
