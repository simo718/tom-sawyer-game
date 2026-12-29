# Anime un enfant (Tom, Huck) par le calcul, sans capture de mouvement : un squelette de rig_auto.py --naturel, des poses
# décrites en angles simples, et les jambes résolues par « cinématique inverse » (le pied au sol ne glisse pas).
# Pourquoi : les captures Mixamo d'adultes donnaient genoux pliés, bras tordus et saut de grenouille (22/12/2026).
# Commande :
#   blender -b --factory-startup -P game/outils/blender/animer_enfant.py -- squelette.blend sortie.glb tom|huck|ben|<adulte> --texture=couleur.png
# Vitesses naturelles (mètres du modèle par seconde), à reporter dans le jeu : marcher V_MARCHE, courir V_COURSE (affichées à la fin).
import bpy, sys, os, math
from math import sin, cos, pi, radians
from mathutils import Vector, Matrix, Quaternion

args = sys.argv[sys.argv.index("--") + 1:]
texture = next((a.split("=", 1)[1] for a in args if a.startswith("--texture=")), None)
src, dst, QUI = [a for a in args if not a.startswith("--")][:3]
HUCK = QUI == "huck"
BEN = QUI == "ben"                                 # rond, jambes courtes : petits pas, bras écartés par le ventre, il se dandine
bpy.ops.wm.open_mainfile(filepath=src)
sc = bpy.context.scene
arm = next(o for o in sc.objects if o.type == 'ARMATURE')
corps = next(o for o in sc.objects if o.type == 'MESH')
arm.name = "Squelette"
for o in list(sc.objects):
    if o not in (arm, corps):
        bpy.data.objects.remove(o)
if texture:
    img = bpy.data.images.load(os.path.abspath(texture))
    img.name = os.path.splitext(os.path.basename(texture))[0]
    for m in corps.data.materials:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE':
                n.image = img
    img.pack()
FPS = 60
sc.render.fps = FPS
sc.render.fps_base = 1.0
arm.animation_data_create()
arm.animation_data.action = None

P = "mixamorig:"
W = arm.matrix_world.copy()
WI = W.inverted()
B = arm.data.bones
T0 = {b.name[len(P):]: W @ b.head_local for b in B}          # articulations au repos (monde)
REPOS = {b.name[len(P):]: b.matrix_local.copy() for b in B}
PERE = {b.name[len(P):]: (b.parent.name[len(P):] if b.parent else None) for b in B}
AV, HA, GA = Vector((0, -1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0))   # avant, haut, gauche du personnage
SOL = min((corps.matrix_world @ v.co).z for v in corps.data.vertices)


def rot(pitch=0.0, yaw=0.0, roll=0.0):
    """Rotation monde : pitch > 0 = penche en avant, yaw > 0 = tourne vers sa gauche, roll > 0 = penche vers sa droite."""
    return (Matrix.Rotation(radians(yaw), 3, HA) @ Matrix.Rotation(radians(pitch), 3, GA)
            @ Matrix.Rotation(radians(roll), 3, -AV if False else Vector((0, -1, 0))))


def repere(d, p):
    """Repère orthonormé : axe d, côté p."""
    d = d.normalized()
    p = (p - d * p.dot(d)).normalized()
    q = d.cross(p)
    return Matrix((d, p, q)).transposed()


DEF = dict(hx=0, hy=0, hz=0, hp=0, hyaw=0, hr=0, cp=0, cyaw=0, cr=0, tp=0, tyaw=0, tr=0,
           # pieds : écart (vers l'extérieur), avance, hauteur, pointe (deg, + = orteils levés), ouverture (deg)
           ge=0, ga=0, gh=0, gp=0, go=0, de=0, da=0, dh=0, dp=0, do=0,
           # genoux : poussés vers le haut (assis) et vers l'extérieur (en tailleur)
           ku=0, ke=0,
           # bras : écart, balancement avant, coude, rentré (avant-bras vers l'intérieur), poignet
           Ge=9, Gs=2, Gc=16, Gi=12, Gw=4, De=9, Ds=2, Dc=16, Di=12, Dw=4)


def pose(c):
    """Calcule pour chaque os son déplacement monde X (repos -> pose)."""
    c = {**DEF, **c}
    if BEN:
        for n, a in (("Ge", "Gs"), ("De", "Ds")):
            c[n] += 13 * max(0.0, 1 - abs(c[a]) / 70)   # bras levé devant : plus besoin de contourner le ventre
    X = {}

    def place(nom, tete, r):
        X[nom] = Matrix.Translation(tete) @ r.to_4x4() @ Matrix.Translation(-T0[nom])

    rh = rot(c["hp"], c["hyaw"], c["hr"])
    place("Hips", T0["Hips"] + GA * c["hx"] + AV * c["hy"] + HA * c["hz"], rh)
    pere, r = "Hips", rh
    for nom in ("Spine", "Spine1", "Spine2"):
        r = r @ rot(c["cp"] / 3, c["cyaw"] / 3, c["cr"] / 3)
        place(nom, X[pere] @ T0[nom], r)
        pere = nom
    rc = r
    for nom, k in (("Neck", 0.35), ("Head", 0.65)):
        r = r @ rot(c["tp"] * k, c["tyaw"] * k, c["tr"] * k)
        place(nom, X[pere] @ T0[nom], r)
        pere = nom
    for cote, L, ext in (("Left", "G", GA), ("Right", "D", -GA)):
        e, s, co, i, w = (radians(c[L + k]) for k in "esciw")
        d = ext * sin(e) + (AV * sin(s) - HA * cos(s)) * cos(e)
        p = AV * cos(s) + HA * sin(s)
        p = (p * cos(i) - ext * sin(i))
        p = (p - d * p.dot(d)).normalized()
        f = d * cos(co) + p * sin(co)
        pf = p * cos(co) - d * sin(co)
        leve = max(0.0, math.degrees(math.acos(max(-1, min(1, -d.z)))) - 50) * 0.3
        rs = rc @ rot(roll=-leve if cote == "Left" else leve)
        place(cote + "Shoulder", X["Spine2"] @ T0[cote + "Shoulder"], rs)
        d0 = T0[cote + "ForeArm"] - T0[cote + "Arm"]
        f0 = T0[cote + "Hand"] - T0[cote + "ForeArm"]
        ru = rc @ repere(d, p) @ repere(d0, AV).transposed()
        place(cote + "Arm", X[cote + "Shoulder"] @ T0[cote + "Arm"], ru)
        rf = rc @ repere(f, pf) @ repere(f0, AV).transposed()
        place(cote + "ForeArm", X[cote + "Arm"] @ T0[cote + "ForeArm"], rf)
        fm = f * cos(w) + pf * sin(w)
        pm = pf * cos(w) - f * sin(w)
        place(cote + "Hand", X[cote + "ForeArm"] @ T0[cote + "Hand"], rc @ repere(fm, pm) @ repere(f0, AV).transposed())
    for cote, L, ext in (("Left", "g", GA), ("Right", "d", -GA)):
        ouv = c[L + "o"] * (1 if cote == "Left" else -1)
        ry = Matrix.Rotation(radians(ouv), 3, HA)
        rp = ry @ Matrix.Rotation(radians(-c[L + "p"]), 3, GA)
        ch, ball = T0[cote + "Foot"], T0[cote + "ToeBase"].copy()
        ball.z = SOL
        talon = Vector((ch.x, ch.y + 0.028, SOL))
        depl = ext * c[L + "e"] + AV * c[L + "a"] + HA * c[L + "h"]
        # Le pied pivote sur l'avant du pied quand le talon se lève, sur le talon quand les orteils se lèvent.
        piv = ball if c[L + "p"] < 0 else talon
        base = Vector((ch.x, ch.y, SOL))
        piv_y = base + ry @ (piv - base)
        cible = piv_y + rp @ (ch - piv) + depl
        hanche = X["Hips"] @ T0[cote + "UpLeg"]
        k0, h0 = T0[cote + "Leg"], T0[cote + "UpLeg"]
        l1, l2 = (k0 - h0).length, (ch - k0).length
        v = cible - hanche
        dist = v.length
        INFO[cote] = (hanche.copy(), cible.copy(), l1 + l2)
        if dist > (l1 + l2) * 0.997:
            MANQUE.append(dist - (l1 + l2) * 0.997)
            dist = (l1 + l2) * 0.997
        u = v.normalized()
        pole = (ry @ AV) * 0.8 + (rh @ AV) * 0.4 + HA * c["ku"] + ext * c["ke"]
        pole = (pole - u * pole.dot(u)).normalized()
        ca = max(-1, min(1, (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)))
        genou = hanche + u * (l1 * ca) + pole * (l1 * math.sqrt(max(0, 1 - ca * ca)))
        fin = hanche + u * dist
        lat = u.cross(pole)
        for nom, a, b, a0, b0 in (("UpLeg", hanche, genou, h0, k0), ("Leg", genou, fin, k0, ch)):
            q = lat.cross((b - a).normalized())      # côté « avant » de l'os
            q = q if q.dot(pole) > 0 else -q
            place(cote + nom, a, repere(b - a, q) @ repere(b0 - a0, AV).transposed())
        place(cote + "Foot", fin, rp)
        # Orteils à plat tant que l'avant du pied pousse le sol.
        rt = ry if (c[L + "p"] < 0 and c[L + "h"] < 0.004) else ry @ Matrix.Rotation(radians(-c[L + "p"] * 0.6), 3, GA)
        place(cote + "ToeBase", X[cote + "Foot"] @ T0[cote + "ToeBase"], rt)
    return X


INFO = {}
MANQUE = []


def bassin_libre(c, tension=0.997, pieds=("Left", "Right")):
    """Hauteur du bassin pour que la jambe la plus sollicitée soit tendue (2 % de trop bas = genou plié de 20°)."""
    garde = len(MANQUE)
    pose({**c, "hz": 0.0})
    del MANQUE[garde:]            # simple sonde : ne compte pas dans le contrôle
    r = []
    for n in pieds:
        h, a, l = INFO[n]
        r.append(a.z + math.sqrt(max(1e-6, (l * tension) ** 2 - (h.x - a.x) ** 2 - (h.y - a.y) ** 2)) - h.z)
    return min(r)


def debout(c, tension=0.997):
    c = {**DEF, **c}
    c["hz"] += bassin_libre(c, tension)
    return c


def table_bassin(fonction, T, tension, N=60, largeur=3.0):
    """Hauteur du bassin sur un cycle : jambe(s) au sol tendues, puis courbe adoucie (sans jamais dépasser)."""
    brut = []
    for i in range(N):
        c = fonction(i / N * T, i / N)
        sol = [n for n, L in (("Left", "g"), ("Right", "d")) if c[L + "h"] < 1e-4]
        brut.append(bassin_libre(c, tension, sol) if sol else None)
    # En l'air (course) : on relie en douceur les moments au sol.
    if any(b is None for b in brut):
        for i in range(N):
            if brut[i] is None:
                a = next(k for k in range(1, N) if brut[i - k] is not None)
                b = next(k for k in range(1, N) if brut[(i + k) % N] is not None)
                u = a / (a + b)
                brut[i] = brut[i - a] * (1 - u) + brut[(i + b) % N] * u + VOL * sin(pi * u)
    doux = []
    for i in range(N):
        s = w = 0.0
        for k in range(-10, 11):
            g = math.exp(-(k / largeur) ** 2 / 2)
            s += brut[(i + k) % N] * g; w += g
        doux.append(s / w)
    trop = max(d - b for d, b in zip(doux, brut))
    doux = [d - trop for d in doux]

    def lire(x):
        x = (x % 1.0) * N
        i = int(x) % N
        return doux[i] + (doux[(i + 1) % N] - doux[i]) * (x - int(x))
    return lire


VOL = 0.03       # hauteur gagnée quand les deux pieds ont quitté le sol (course)
BASSIN = {}


def cles(X, f, prec):
    M = {n: WI @ X[n] @ W @ REPOS[n] for n in X}
    for n in X:
        pb = arm.pose.bones[P + n]
        pere = PERE[n]
        if pere is None:
            base = REPOS[n].inverted() @ M[n]
        else:
            base = (M[pere] @ (REPOS[pere].inverted() @ REPOS[n])).inverted() @ M[n]
        q = base.to_quaternion()
        if n in prec and prec[n].dot(q) < 0:
            q.negate()
        prec[n] = q
        pb.rotation_mode = 'QUATERNION'
        pb.rotation_quaternion = q
        pb.keyframe_insert("rotation_quaternion", frame=f)
        if pere is None:
            pb.location = base.to_translation()
            pb.keyframe_insert("location", frame=f)


ACTIONS = []


def animation(nom, duree, fonction, pas=1):
    global MANQUE
    MANQUE = []
    a = bpy.data.actions.new(nom)
    a.use_fake_user = True
    arm.animation_data.action = a
    n = round(duree * FPS)
    prec = {}
    for f in list(range(0, n, pas)) + [n]:
        cles(pose(fonction(f / FPS, f / n)), f, prec)
    ACTIONS.append((nom, a))
    print("ANIM %-16s %.2f s  jambe trop courte : %d fois, max %.1f mm" % (nom, duree, len(MANQUE), 1000 * max(MANQUE, default=0)))


# ---------------------------------------------------------------- outils de mouvement
def lisse(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def melange(a, b, k):
    a, b = {**DEF, **a}, {**DEF, **b}
    return {n: a[n] + (b[n] - a[n]) * k for n in a}


def suite(cles_, t):
    """Poses clés [(temps, pose), ...] reliées en douceur."""
    if t <= cles_[0][0]:
        return {**DEF, **cles_[0][1]}
    for (t0, p0), (t1, p1) in zip(cles_, cles_[1:]):
        if t <= t1:
            return melange(p0, p1, lisse((t - t0) / (t1 - t0)))
    return {**DEF, **cles_[-1][1]}


def courbe(points, x):
    """Courbe douce en boucle (0..1) passant par les points (x, y)."""
    n = len(points)
    x %= 1.0
    for i in range(n):
        x1, y1 = points[i]
        x2, y2 = points[(i + 1) % n]
        x2 += 1.0 if i == n - 1 else 0.0
        xx = x + 1.0 if (i == n - 1 and x < points[0][0]) else x
        if x1 <= xx <= x2:
            x0, y0 = points[i - 1]
            x3, y3 = points[(i + 2) % n]
            x0 -= 1.0 if i == 0 else 0.0
            x3 += 1.0 if i + 2 >= n else 0.0
            m1 = (y2 - y0) / (x2 - x0) * (x2 - x1)
            m2 = (y3 - y1) / (x3 - x1) * (x2 - x1)
            u = (xx - x1) / (x2 - x1)
            return ((2*u**3 - 3*u**2 + 1) * y1 + (u**3 - 2*u**2 + u) * m1 + (-2*u**3 + 3*u**2) * y2 + (u**3 - u**2) * m2)
    return points[0][1]


# ---------------------------------------------------------------- marche et course
def pied(ph, D, appui, pointes, haut):
    """Avance, hauteur et pointe d'un pied à la phase ph (0 = le talon touche)."""
    ph %= 1.0
    if ph < appui:
        av, h = D / 2 - D * ph / appui, 0.0          # au sol : recule à vitesse constante (ne glisse pas)
    else:
        u = (ph - appui) / (1 - appui)
        v = -D / appui * (1 - appui)                  # part et arrive à la vitesse du sol : pas d'à-coup
        av = ((2*u**3 - 3*u**2 + 1) * (-D/2) + (u**3 - 2*u**2 + u) * v + (-2*u**3 + 3*u**2) * (D/2) + (u**3 - u**2) * v)
        h = haut * sin(pi * u) ** 1.5 * (1.25 - 0.5 * u)
    return av, h, courbe(pointes, ph)


T_M, D_M, AP_M = 0.60, 0.40, 0.58
T_C, D_C, AP_C = 0.44, 0.42, 0.34
if BEN:
    T_M, D_M, T_C, D_C = 0.58, 0.30, 0.40, 0.32


def marcher_(t, x):
    c = dict(DEF)
    pts = [(0.0, 16), (0.09, 0), (0.30, 0), (0.46, -16), (0.58, -38), (0.72, -26), (0.88, 12)]
    for L, ph in (("g", x), ("d", x + 0.5)):
        c[L+"a"], c[L+"h"], c[L+"p"] = pied(ph, D_M, AP_M, pts, 0.055)
        c[L+"e"], c[L+"o"] = -0.022, 5
    s, k = sin(2*pi*x), cos(2*pi*x)                   # k = +1 : jambe gauche devant
    c.update(hx=0.013 * sin(2*pi*(x + 0.0)) ,
             hyaw=-7*k, hr=-3.0*s, hp=3,
             cyaw=15*k if not HUCK else 13*k, cr=3.5*s, cp=2 + 1.2*cos(4*pi*x),
             tyaw=-7*k, tr=-1.5*s, tp=-4 + 1.5*cos(4*pi*(x - 0.12)))
    a = 30 if not HUCK else 26
    kb = cos(2*pi*(x - 0.03))
    kc = cos(2*pi*(x - 0.10))                         # l'avant-bras suit avec un temps de retard
    c.update(Gs=4 - a*kb, Ds=4 + a*kb, Gc=24 - 14*kc, Dc=24 + 14*kc, Ge=9, De=9, Gi=16, Di=16, Gw=6 - 8*kc, Dw=6 + 8*kc)
    if HUCK:                                          # plus nonchalant : épaules qui roulent, tête un peu en avant
        c["cr"] += 2*s; c["cp"] += 3; c["tp"] -= 2; c["hx"] *= 1.3
    if BEN:
        c["cr"] += 3*s; c["hx"] *= 1.8; c["cp"] -= 5; c["tp"] += 3
        c["ge"] = c["de"] = -0.006
    return c


def courir_(t, x):
    c = dict(DEF)
    pts = [(0.0, 6), (0.08, 0), (0.18, -8), (0.34, -48), (0.55, -62), (0.78, -20), (0.92, 8)]
    for L, ph in (("g", x), ("d", x + 0.5)):
        av, h, p = pied(ph, D_C, AP_C, pts, 0.17)
        c[L+"a"], c[L+"h"], c[L+"p"] = av - 0.02, h, p
        c[L+"e"], c[L+"o"] = -0.030, 2
    s, k = sin(2*pi*x), cos(2*pi*(x - 0.02))
    c.update(hx=0.008*s, hyaw=-10*k, hr=-3*s, hp=11,
             cyaw=24*k, cr=3*s, cp=6, tyaw=-13*k, tp=-13 + 2*cos(4*pi*(x - 0.2)))
    c.update(Gs=-4 - 44*k, Ds=-4 + 44*k, Gc=82 - 16*k, Dc=82 + 16*k, Ge=12, De=12, Gi=22, Di=22, Gw=8, Dw=8)
    if BEN:
        c["cp"] -= 5; c["cr"] += 3*s; c["ge"] = c["de"] = -0.008
    return c


def marcher(t, x):
    c = marcher_(t, x)
    if "m" not in BASSIN:
        BASSIN["m"] = table_bassin(marcher_, T_M, 0.993)
    c["hz"] = BASSIN["m"](x)
    return c


def courir(t, x):
    c = courir_(t, x)
    if "c" not in BASSIN:
        BASSIN["c"] = table_bassin(courir_, T_C, 0.975)
    c["hz"] = BASSIN["c"](x)
    return c


# ---------------------------------------------------------------- au repos, en dialogue
def hanche(cote, k=1.0):
    """Appui détendu sur une jambe : bassin déporté et penché, épaules en sens inverse, l'autre genou relâché."""
    s = 1 if cote == "g" else -1
    libre = "d" if cote == "g" else "g"
    return {"hx": 0.030*s*k, "hr": -7*s*k, "cr": 9*s*k, "hyaw": 5*s*k, "cyaw": -4*s*k, "tr": -3*s*k,
            libre+"a": 0.085*k, libre+"o": 20*k, cote+"o": 5, cote+"a": -0.02, cote+"e": 0.004, libre+"e": 0.022*k,
            # bras jamais plaqués au corps : le garde-à-vous de la première version se voyait dès le départ
            "Ge": 15, "De": 15, "Gc": 26, "Dc": 30, "Gs": 4 + 5*s, "Ds": 4 - 5*s}


def repos(t):
    """Boucle de 9 s : change de jambe d'appui, respire, regarde autour de lui."""
    A, C = hanche("g" if HUCK else "d"), hanche("d" if HUCK else "g", 0.8)
    x = t / 9.0
    k = lisse((x - 0.44) / 0.09) - lisse((x - 0.90) / 0.10)
    c = melange(A, C, k)
    pas = sin(pi * max(0, min(1, (x - 0.44) / 0.09))) + sin(pi * max(0, min(1, (x - 0.90) / 0.10)))
    c["hz"] -= 0.0015 * pas
    r = sin(2*pi * t / 3.0)                           # respiration
    c["cp"] += -1.4*r; c["tp"] += 1.0*r
    c["Ge"] += 1.2*r; c["De"] += 1.2*r
    reg = courbe([(0.05, 0), (0.16, 16), (0.30, 15), (0.42, -4), (0.58, -18), (0.72, -15), (0.86, 2)], x)
    c["tyaw"] += reg; c["cyaw"] += reg * 0.2
    c["tp"] += courbe([(0.0, 0), (0.2, -3), (0.5, 3), (0.75, -2)], x)
    bal = sin(2*pi * (t / 4.5 + 0.1))
    c["Gs"] += 2 + 2*bal; c["Ds"] += 2 - 2*bal
    if HUCK:
        c["cp"] += 5; c["tp"] -= 4
    return c


def attendre(t, x):
    return debout(repos(t))


def parler(t, x):
    """Dialogue (6 s en boucle) : une main ouverte qui explique, puis l'autre qui montre au loin, hochements de tête."""
    b = repos(t * 1.5) | {}
    for n in ("tyaw", "cyaw"):
        b[n] *= 0.3
    explique = {"De": 14, "Ds": 24, "Dc": 82, "Di": -12, "Dw": -22}
    ample = {"De": 26, "Ds": 30, "Dc": 66, "Di": -26, "Dw": -30}
    montre = {"Ge": 48, "Gs": 48, "Gc": 26, "Gi": 0, "Gw": 0}
    k1 = lisse((t - 0.25) / 0.45) - lisse((t - 2.55) / 0.5)
    k2 = lisse((t - 1.15) / 0.3) - lisse((t - 1.75) / 0.35)
    k3 = lisse((t - 3.2) / 0.45) - lisse((t - 4.7) / 0.55)
    for n in explique:
        b[n] += (explique[n] + (ample[n] - explique[n]) * k2 - b[n]) * k1
    for n in montre:
        b[n] += (montre[n] - b[n]) * k3
    b["Dw"] += k1 * 8 * sin(2*pi*t*1.6)
    b["cyaw"] += 5*k1 + 9*k3 * 1.0
    b["tyaw"] += 14*k3 - 4*k1
    b["cp"] += 3*k1
    b["tp"] += (3.5*sin(2*pi*t*1.5) + 1) * (0.35 + 0.65*max(k1, 0)) * (1 - k3)
    b["tr"] += 5*k2
    return debout(b)


# ---------------------------------------------------------------- saut (la montée du corps est faite par le jeu)
def sauter(t, x):
    elan = dict(hz=0.0, hp=4, cp=-3, tp=-8, gp=-40, dp=-50, gh=-0.055, dh=-0.045, da=-0.05,
                Gs=70, Ds=84, Ge=26, De=26, Gc=30, Dc=30)
    groupe = dict(hz=0.0, hp=12, cp=6, tp=-12, gh=0.13, ga=0.12, gp=-14, dh=0.05, da=-0.07, dp=-48,
                  Gs=52, Ds=30, Ge=50, De=54, Gc=46, Dc=46)
    descend = dict(hz=0.0, hp=5, cp=4, tp=4, gh=-0.005, ga=0.06, gp=-12, dh=-0.01, da=-0.01, dp=-22,
                   Gs=26, Ds=20, Ge=58, De=60, Gc=28, Dc=28)
    return suite([(0, elan), (0.10, elan), (0.32, groupe), (0.62, descend), (0.9, descend)], t)


def atterrir(t, x):
    bas = dict(hz=-0.095, hy=-0.03, hp=24, cp=12, tp=-22, ga=0.03, da=-0.02, go=8, do=8, Gs=-18, Ds=-14, Ge=26, De=26, Gc=34, Dc=34)
    return suite([(0, dict(hz=-0.03, hp=8, Gs=20, Ds=16, Ge=46, De=46, Gc=28, Dc=28, ga=0.03, da=-0.02)), (0.10, bas), (0.42, debout(repos(0)))], t)


# ---------------------------------------------------------------- actions
CAMPE = dict(ga=0.07, da=-0.06, ge=0.01, de=0.015, do=26, go=4, hz=-0.0015)


def peindre(t, x):
    """Coups de pinceau (2 s) : le bras monte et descend, le corps accompagne, l'autre main tient l'équilibre."""
    s, r = sin(2*pi*t), sin(2*pi*(t - 0.10))
    c = {**CAMPE, "hp": 8, "hy": 0.01 + 0.006*s, "cp": 9 - 7*s, "cyaw": 14 + 3*s, "cr": 3*s, "tp": -6*s, "tyaw": -9,
         "Ds": 44 + 21*s, "De": 14, "Dc": 40 - 14*s, "Di": 10, "Dw": -26*r, "Gs": -8, "Ge": 16, "Gc": 36, "Gi": 24}
    c["hz"] = -0.004 + 0.003*s
    if BEN:                                           # bras courts et ventre rond : il peint le bras levé
        c.update(Ds=66 + 19*s, Dc=22 - 6*s, De=6, Di=4, cp=6 - 4*s, tp=-4*s)
    return debout(c)


def tirer(t, x):
    """Lance-pierre (1,2 s) : le bras gauche tient l'arme devant, la main droite tire vers la joue, puis lâche."""
    vise = {**CAMPE, "hyaw": -34, "cyaw": -22, "tyaw": 50, "tp": 2, "cp": 0, "Gs": 78, "Ge": 38, "Gc": 6, "Gi": 0, "Gw": 0,
            "Ds": 56, "De": 48, "Dc": 118, "Di": 34}
    tire = {**vise, "hy": -0.022, "cr": 4, "Ds": 48, "De": 78, "Dc": 142, "Di": 40, "tp": 4}
    lache = {**vise, "hy": 0.015, "Ds": 30, "De": 84, "Dc": 84, "Di": 10, "Gs": 84, "tp": -2}
    return debout(suite([(0, vise), (0.12, vise), (0.48, tire), (0.70, tire), (0.76, lache), (0.98, lache), (1.2, vise)], t))


TIENT = {**CAMPE, "hp": 2, "cp": 4, "tp": 6, "Ds": 30, "De": 8, "Dc": 74, "Di": 26, "Dw": -8, "Gs": 34, "Ge": 8, "Gc": 58, "Gi": 40}


def pecher_attendre(t, x):
    c = {**DEF, **TIENT}
    r = sin(2*pi*t/4)
    c["cp"] += 1.2*r; c["Dc"] += 2*r; c["tyaw"] += 6*sin(2*pi*t/8); c["hx"] = 0.012*sin(2*pi*t/8)
    return debout(c)


def pecher_lancer(t, x):
    arme = {**CAMPE, "hy": -0.04, "hp": -5, "cp": -9, "cyaw": -26, "tyaw": 22, "tp": 6, "Ds": 138, "De": 26, "Dc": 88, "Di": 0, "Dw": -20,
            "Gs": 40, "Ge": 26, "Gc": 40}
    jette = {**CAMPE, "hy": 0.05, "hz": -0.006, "hp": 12, "cp": 10, "cyaw": 18, "tyaw": -14, "tp": -14, "Ds": 84, "De": 8, "Dc": 10, "Dw": 16,
             "Gs": -16, "Ge": 26, "Gc": 30, "dp": -26}
    return debout(suite([(0, TIENT), (0.55, arme), (0.85, arme), (1.05, jette), (1.45, jette), (2.1, TIENT), (2.5, TIENT)], t))


# ---------------------------------------------------------------- la cabane de Huck : grimper aux marches clouées, s'asseoir
MONTE = 0.55       # hauteur gagnée par cycle (mètres du modèle) : deux marches de 42 cm dans le jeu


def grimper(t, x):
    """Boucle de 1 s, sur place (le jeu fait monter le corps) : main gauche et pied droit ensemble, puis l'inverse."""
    c = dict(DEF)
    for bras, pied_, ph in (("G", "d", x), ("D", "g", x + 0.5)):
        ph %= 1.0
        if ph < 0.56:                                 # la prise reste à sa place : elle descend par rapport au corps
            k = ph / 0.56
            haut, recul = 1 - k, 0.0
        else:                                         # il lâche et va chercher la marche suivante
            u = (ph - 0.56) / 0.44
            haut, recul = lisse(u), sin(pi * u)
        c[bras+"s"] = 98 + 62 * haut - 6 * recul
        c[bras+"c"] = 78 - 60 * haut + 22 * recul
        c[bras+"e"], c[bras+"i"], c[bras+"w"] = 14 + 6 * recul, 14, -10 + 18 * recul
        c[pied_+"h"] = 0.015 + MONTE * 0.56 * haut
        c[pied_+"a"], c[pied_+"p"] = 0.105 - 0.055 * recul, 6 - 26 * recul
        c[pied_+"e"], c[pied_+"o"] = 0.004, 10
    s = sin(2*pi*x)
    c.update(hz=-0.022, hy=0.0, hp=5, hx=0.012 * s, hr=4 * s, cp=2, cr=-5 * s, cyaw=5 * s, tp=-20 + 2 * cos(4*pi*x), tyaw=-3 * s)
    return c


def assis(t, x):
    """Assis en tailleur contre le tronc (épisodes 13 et 29) : il respire, tourne la tête, regarde passer le fleuve."""
    H0 = T0["Hips"].z - SOL
    r = sin(2*pi * t / 3.2)
    reg = courbe([(0.05, 0), (0.2, 20), (0.34, 18), (0.5, -4), (0.66, -14), (0.85, 3)], x)
    c = dict(hz=-(H0 - 0.105), hy=-0.04, hp=-12, cp=14 - 1.2 * r, tp=-6 + 1.0 * r, tyaw=reg, cyaw=reg * 0.15,
             ga=0.185, da=0.125, ge=-0.095, de=-0.075, gh=0.018, dh=0.018, gp=-8, dp=-8, go=48, do=52, ku=0.75, ke=1.35,
             Gs=30, Ds=26, Ge=20, De=22, Gc=58, Dc=66, Gi=36, Di=40, Gw=8, Dw=8)
    return c


def aisselle_douce():
    """Joe : manche et gilet sont soudés sous l'aisselle ; leurs poids y sont fondus avec ceux des voisins, sinon le bord se déchire en dents."""
    import numpy as np
    me = corps.data
    W_ = np.zeros((len(me.vertices), len(corps.vertex_groups)))
    for v in me.vertices:
        for g in v.groups:
            W_[v.index, g.group] = g.weight
    pts = np.array([(corps.matrix_world @ v.co)[:] for v in me.vertices])
    ar = np.array([e.vertices[:] for e in me.edges])
    nb = np.bincount(ar.ravel(), minlength=len(pts))[:, None]
    aire = (abs(pts[:, 0]) > 0.070) & (abs(pts[:, 0]) < 0.165) & (pts[:, 2] > 0.55) & (pts[:, 2] < 0.735)
    for _ in range(14):
        s = np.zeros_like(W_)
        np.add.at(s, ar[:, 0], W_[ar[:, 1]]); np.add.at(s, ar[:, 1], W_[ar[:, 0]])
        W_[aire] = (0.4 * W_ + 0.6 * s / np.maximum(nb, 1))[aire]
    for i in np.flatnonzero(aire):
        q = np.argsort(-W_[i])[:4]
        for g in corps.vertex_groups:
            g.remove([int(i)])
        for k in q:
            if W_[i, k] > 0.003:
                corps.vertex_groups[int(k)].add([int(i)], float(W_[i, k] / W_[i, q].sum()), 'REPLACE')
    print("POIDS aisselles :", int(aire.sum()), "sommets")


if QUI == "joe":
    aisselle_douce()
if QUI not in ("tom", "huck", "ben", "joe"):          # adultes et filles du village : profils et mouvements dans animer_adulte.py
    exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "animer_adulte.py"), encoding="utf-8").read(),
                 "animer_adulte.py", "exec"), globals())
else:
    animation("attendre", 9.0, attendre, 3)
    animation("marcher", T_M, marcher)
    animation("courir", T_C, courir)
    animation("parler", 6.0, parler, 2)
    animation("sauter", 0.9, sauter)
    animation("atterrir", 0.42, atterrir)
    animation("peindre", 2.0, peindre)
    animation("tirer", 1.2, tirer)
    animation("pecher_lancer", 2.5, pecher_lancer)
    animation("pecher_attendre", 8.0, pecher_attendre, 4)
if QUI in ("tom", "huck"):
    animation("grimper", 1.0, grimper)
if QUI == "huck":
    animation("assis", 9.6, assis, 4)

arm.animation_data.action = None
for nom, a in ACTIONS:
    tr = arm.animation_data.nla_tracks.new()
    tr.name = nom
    st = tr.strips.new(nom, 0, a)
    st.name = nom
    tr.mute = True
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_animation_mode='NLA_TRACKS',
                          export_force_sampling=True, export_optimize_animation_size=True)
if QUI in ("tom", "huck", "ben", "joe"):
    print("VITESSES marcher %.3f courir %.3f (m du modèle / s)" % (D_M / (AP_M * T_M), D_C / (AP_C * T_C)))
print("EXPORT", dst)
