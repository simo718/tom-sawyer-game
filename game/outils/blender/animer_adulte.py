# Les adultes du village (22/12/2026) : exécuté par animer_enfant.py quand le personnage est dans PROFILS.
# Mêmes outils que pour Tom et Huck (poses en angles, jambes en cinématique inverse), mais une marche posée d'adulte,
# des gestes propres à chacun, et des vêtements longs (tablier, jupe) qui suivent les deux cuisses en douceur.
#
# Profil : ourlet = hauteur (m) du bas du tablier ou de la jupe ; jupe = robe longue ; T = durée de deux pas ; D = longueur
# au sol / longueur de jambe ; bras = balancement ; dos = penché en avant ; geste = main droite en dialogue ;
# vert = hauteurs où le tablier vert reprend sa couleur sur les bouts de manche ; pieces = tablier recousu par boucher_trous.py ; ecart = angle des bras imposé ; libre = mains loin du corps ; noir = efface les taches noires de cuisson sous la taille ; manches = manches retroussées (avant-bras nus) ; serre = pieds rapprochés (m) ; raideur = part de la cuisse dans la jupe (0,8 ; moins = ourlet plus souple) ; peau, clair = tolérances pour reconnaître la peau ; appui = jambe d'appui au repos ; mains = pose des mains au repos ("" pendantes, "hanches", "ventre").
PROFILS = {
    "pat": dict(noir=0.42, peau=1.0, clair=0.62, T=1.04, D=0.76, bras=20, dos=4, appui="g"),
    "voisin": dict(ecart=15, libre=True, serre=0.050, T=1.12, D=0.80, bras=20, dos=1, appui="d"),
    "john": dict(manches=True, noir=0.12, ourlet=0.232, T=1.16, D=0.66, bras=15, dos=-3, appui="g", mains="hanches"),
    "boulanger": dict(manches=True, pieces=True, ourlet=0.228, T=1.10, D=0.62, bras=15, dos=-2, appui="d", mains="ventre"),
    "epicier": dict(manches=True, vert=(0.55, 0.66), ourlet=0.246, T=1.04, D=0.68, bras=16, dos=3, appui="g", mains="ventre"),
    "polly": dict(peau=0.028, ourlet=0.050, jupe=True, T=0.90, D=0.46, bras=12, dos=2, appui="d", mains="hanches"),
    "promeneuse": dict(ecart=17, serre=0.065, libre=True, ourlet=0.135, jupe=True, T=0.90, D=0.54, bras=12, dos=0, appui="g"),
    # Becky (25/12/2026) : une enfant, mais sa longue jupe demande les mêmes soins ; petits pas vifs, bras écartés par la jupe.
    "becky": dict(ecart=20, libre=True, ourlet=0.205, jupe=True, T=0.74, D=0.62, bras=17, dos=0, appui="d", mains="tablier", raideur=0.52),
    "amy": dict(ecart=20, libre=True, ourlet=0.222, jupe=True, T=0.80, D=0.60, bras=14, dos=1, appui="g", mains="jointes", raideur=0.52),
}
F = PROFILS[QUI]
JAMBE = (T0["LeftLeg"] - T0["LeftUpLeg"]).length + (T0["LeftFoot"] - T0["LeftLeg"]).length
_b = T0["LeftHand"] - T0["LeftArm"]
ECART = math.degrees(math.atan2(abs(_b.x), -_b.z))      # angle des bras sur le modèle : jamais plus serrés que ça
GE = F.get("ecart", max(9.0, ECART * 0.95))             # « ecart » : bras resserrés de force (mains loin du corps seulement)


# ---------------------------------------------------------------- vêtements : qui suit quoi
def refaire_poids():
    """Les poids automatiques collaient gilet, tablier et jupe aux bras : on les rend au tronc, puis aux cuisses."""
    me, mw_ = corps.data, corps.matrix_world
    noms = {g.index: g.name[len(P):] for g in corps.vertex_groups}
    grp = {n: corps.vertex_groups[P + n] for n in noms.values()}
    pts = [mw_ @ v.co for v in me.vertices]
    tronc = ["Hips", "Spine", "Spine1", "Spine2"]

    def seg(p, a, b):
        ab = b - a
        t = max(0.0, min(1.0, (p - a).dot(ab) / ab.dot(ab)))
        return (p - a - ab * t).length, t

    # Épaisseur du bras, mesurée du côté extérieur (là où rien ne le touche).
    os_bras = {}
    for cote, s in (("Left", 1), ("Right", -1)):
        a, b, c = T0[cote + "Arm"], T0[cote + "ForeArm"], T0[cote + "Hand"]
        d = c + (c - b).normalized() * 0.10
        parts = []
        for u, v in ((a, b), (b, c), (c, d)):
            r = sorted(seg(p, u, v)[0] for p in pts if p.x * s > (u + (v - u) * seg(p, u, v)[1]).x * s
                       and 0.05 < seg(p, u, v)[1] < 0.95 and seg(p, u, v)[0] < 0.10)
            parts.append((u, v, r[int(len(r) * 0.85)] if r else 0.04))
        os_bras[cote] = parts
        print("BRAS", cote, "epaisseurs", [round(x[2], 3) for x in parts])
    # La main : ce qui tient au poignet par le maillage ET qui a la couleur de la peau. (L'IA a soudé les mains au tablier :
    # ni la distance ni le maillage seuls ne les séparent.)
    import numpy as np
    img = next(n.image for m in me.materials if m and m.use_nodes for n in m.node_tree.nodes if n.type == 'TEX_IMAGE')
    larg, haut_ = img.size
    px = np.empty(larg * haut_ * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(haut_, larg, 4)[:, :, :3]
    coul, nb = np.zeros((len(pts), 3)), np.zeros(len(pts))
    for l, uv in zip(me.loops, me.uv_layers.active.data):
        coul[l.vertex_index] += px[min(haut_ - 1, max(0, int(uv.uv[1] * haut_))), min(larg - 1, max(0, int(uv.uv[0] * larg)))]
        nb[l.vertex_index] += 1
    coul /= np.maximum(nb, 1)[:, None]
    lum = coul.sum(axis=1)
    teinte = coul / np.maximum(lum, 1e-3)[:, None]
    voisins = [[] for _ in pts]
    for e in me.edges:
        i, j = e.vertices
        voisins[i].append(j); voisins[j].append(i)
    main = {}
    for cote, s in (("Left", 1), ("Right", -1)):
        b, c = T0[cote + "ForeArm"], T0[cote + "Hand"]
        ax = (c - b).normalized()
        dedans = lambda p: -0.02 < (p - c).dot(ax) < 0.19 and (p - c).length < 0.20 and p.x * s > c.x * s - 0.075
        dos_main = [i for i, p in enumerate(pts) if 0.0 < (p - c).dot(ax) < 0.09 and p.x * s > (c + ax * (p - c).dot(ax)).x * s + 0.008
                    and (p - c).length < 0.12 and lum[i] > 0.6]
        t_ref, l_ref = np.median(teinte[dos_main], axis=0), np.median(lum[dos_main])
        peau = (np.linalg.norm(teinte - t_ref, axis=1) < F.get("peau", 0.045)) & (lum > F.get("clair", 0.45) * l_ref)
        if F.get("libre"):                               # mains loin du corps : le maillage suffit
            peau[:] = True
        pile = [i for i, p in enumerate(pts) if abs((p - c).dot(ax)) < 0.015 and seg(p, b, c)[0] < os_bras[cote][1][2] * 1.2]
        pris_ = set(pile)
        while pile:
            for j in voisins[pile.pop()]:
                if j not in pris_ and peau[j] and dedans(pts[j]):
                    pris_.add(j); pile.append(j)
        for _ in range(3):                               # petits trous (ongles, ombres de cuisson)
            bord = {j for i in pris_ for j in voisins[i] if j not in pris_ and dedans(pts[j])}
            pris_ |= {j for j in bord if sum(q in pris_ for q in voisins[j]) * 2 > len(voisins[j])}
        main[cote] = pris_
        print("MAIN", cote, len(pris_), "sommets, bord interieur a", round(min(pts[i].x * s for i in pris_), 3), "poignet", round(c.x * s, 3))
    zh = T0["LeftUpLeg"].z
    ourlet = F.get("ourlet")
    n_bras = n_hab = 0
    for v, p in zip(me.vertices, pts):
        w = {noms[g.group]: g.weight for g in v.groups if g.weight > 0}
        # 1. le bras ne garde que ce qui est vraiment dans le bras
        cote = "Left" if p.x > 0 else "Right"
        haut = os_bras[cote][0]
        dist, t = seg(p, haut[0], haut[1])
        k = min(max(0.0, min(1.0, (r * 1.45 - seg(p, a, b)[0]) / (r * 0.30))) for a, b, r in [max(os_bras[cote],
                key=lambda q: (q[2] * 1.45 - seg(p, q[0], q[1])[0]) / q[2])])
        if p.z > haut[0].z - 0.06:                       # épaule : on garde le fondu automatique
            k = max(k, min(1.0, (p.z - haut[0].z + 0.06) / 0.05))
        if v.index in main[cote]:
            k = 1.0
            w = {n: x for n, x in w.items() if any(m in n for m in ("Arm", "Hand"))} or {cote + "Hand": 1.0}
        elif (p - T0[cote + "Hand"]).dot((T0[cote + "Hand"] - T0[cote + "ForeArm"]).normalized()) > 0.015:
            k = 0.0
        elif p.z < T0[cote + "ForeArm"].z - 0.03:
            k = float(k > 0.5)                           # sous le coude : bras ou vêtement, pas d'entre-deux qui s'étire
        pris = 0.0
        for n in list(w):
            if any(m in n for m in ("Arm", "Hand")) and "Shoulder" not in n:
                pris += w[n] * (1 - k); w[n] *= k
        if pris > 0.001:
            n_bras += 1
            i = next((i for i in range(3) if p.z < T0[tronc[i + 1]].z), 2)
            a, b = T0[tronc[i]].z, T0[tronc[i + 1]].z
            u = max(0.0, min(1.0, (p.z - a) / (b - a)))
            w[tronc[i]] = w.get(tronc[i], 0) + pris * (1 - u)
            w[tronc[i + 1]] = w.get(tronc[i + 1], 0) + pris * u
        # 2. tablier ou jupe : le tissu suit la cuisse la plus proche, avec un passage doux au milieu
        if ourlet and ourlet < p.z < zh + 0.04 and v.index not in main[cote]:
            s = 1 if p.x > 0 else -1
            pied_ = F.get("jupe") and p.z < max(0.14, ourlet + 0.035) and seg(p, T0[cote + "Foot"], T0[cote + "Leg"])[0] < 0.045
            if not pied_:
                bas = sum(w.get(n, 0) for n in w if n in tronc or any(m in n for m in ("Leg", "Foot", "Toe")))
                for n in list(w):
                    if n in tronc or any(m in n for m in ("Leg", "Foot", "Toe")):
                        del w[n]
                large = (0.13 if "raideur" not in F else 0.20) if F.get("jupe") else 0.055
                g = lisse(0.5 + p.x / (2 * large))
                f = lisse((zh + 0.04 - p.z) / (0.22 if F.get("jupe") else 0.16)) * (F.get("raideur", 0.80) if F.get("jupe") else 1.0)
                w["Hips"] = bas * (1 - f); w["LeftUpLeg"] = bas * f * g; w["RightUpLeg"] = bas * f * (1 - g)
                n_hab += 1
        tot = sum(w.values())
        if tot <= 0:
            w, tot = {"Hips": 1.0}, 1.0
        w = dict(sorted(w.items(), key=lambda kv: -kv[1])[:4]); tot = sum(w.values())
        for g in list(v.groups):
            if noms[g.group] not in w:
                corps.vertex_groups[g.group].remove([v.index])
        for n, x in w.items():
            grp[n].add([v.index], x / tot, 'REPLACE')
    # Pièces cousues par boucher_trous.py (toute la pièce a la même couleur, donc le même UV) : elles suivent le tissu qui les entoure.
    if F.get("pieces"):
        from collections import Counter
        from mathutils.kdtree import KDTree
        uv_ = me.uv_layers.active.data
        cle = lambda f: tuple(round(c, 5) for l in f.loop_indices for c in uv_[l].uv)
        unis = [f for f in me.polygons if len({cle(f)[k:k + 2] for k in range(0, 2 * len(f.vertices), 2)}) == 1]
        u_ = Counter(cle(f)[:2] for f in unis).most_common(1)[0][0]
        piece = {i for f in unis if cle(f)[:2] == u_ for i in f.vertices}
        autres = [v for v in me.vertices if v.index not in piece]
        kd = KDTree(len(autres))
        for i, v in enumerate(autres):
            kd.insert(mw_ @ v.co, i)
        kd.balance()
        for i in piece:
            n_, w = me.vertices[i].normal, {}
            pres = [r for r in kd.find_n(mw_ @ me.vertices[i].co, 40) if autres[r[1]].normal.dot(n_) > 0.6][:8]
            for _, k, dist in pres:
                for g in autres[k].groups:
                    w[g.group] = w.get(g.group, 0) + g.weight / (dist + 0.004)
            w = dict(sorted(w.items(), key=lambda kv: -kv[1])[:4]); tot = sum(w.values())
            for g in corps.vertex_groups:
                g.remove([i])
            for g, x in w.items():
                corps.vertex_groups[g].add([i], x / tot, 'REPLACE')
        print("PIECE", len(piece), "sommets")
    # Taches noires de cuisson (là où la main touchait le tissu) : chaque face noire prend la couleur du tissu voisin.
    from mathutils.kdtree import KDTree
    uvs = me.uv_layers.active.data
    if "noir" in F:
        lire = lambda u: px[min(haut_ - 1, max(0, int(u[1] * haut_))), min(larg - 1, max(0, int(u[0] * larg)))].sum()
        sombres, saines = [], []
        for f in me.polygons:
            z = sum(pts[i].z for i in f.vertices) / len(f.vertices)
            if not 0.10 < z < T0["Spine1"].z or any(i in main["Left"] or i in main["Right"] for i in f.vertices):
                continue
            us = [Vector(uvs[l].uv) for l in f.loop_indices]
            mil = sum(us, Vector((0, 0))) / len(us)
            (sombres if min([lire(mil)] + [lire(mil.lerp(u, 0.7)) for u in us]) < F["noir"] else saines).append((f, mil))
        kd = KDTree(len(saines))
        for i, (f, _) in enumerate(saines):
            kd.insert(mw_ @ f.center, i)
        kd.balance()
        for f, _ in sombres:
            n_ = f.normal
            i = max(kd.find_n(mw_ @ f.center, 12), key=lambda r: saines[r[1]][0].normal.dot(n_) - r[2] * 8)[1]
            for l in f.loop_indices:
                uvs[l].uv = saines[i][1]
        print("NOIR", len(sombres), "faces repeintes sur", len(sombres) + len(saines))
    import bmesh
    bras_ = {g.index for g in corps.vertex_groups if any(m in g.name for m in ("Arm", "Hand", "Shoulder"))}
    part = [sum(g.weight for g in v.groups if g.group in bras_) for v in me.vertices]
    # La paume et l'avant-bras, très sombres du côté qui touchait le corps, prennent la couleur de la peau.
    uvs = me.uv_layers.active.data
    for cote in ("Left", "Right"):
        c_, b_ = T0[cote + "Hand"], T0[cote + "ForeArm"]
        lot = [f for f in me.polygons if any(i in main[cote] for i in f.vertices)
               or (F.get("manches") and all(part[i] > 0.5 for i in f.vertices)
                   and seg(pts[f.vertices[0]], b_.lerp(c_, 0.35), c_)[0] < os_bras[cote][1][2] * 1.3)]
        clair = {f.index: min(lum[i] for i in f.vertices) for f in lot}
        seuil = 0.72 * float(np.percentile(list(clair.values()), 70))
        ok_ = [f for f in lot if clair[f.index] >= seuil]
        kd = KDTree(len(ok_))
        for i, f in enumerate(ok_):
            kd.insert(mw_ @ f.center, i)
        kd.balance()
        for f in lot:
            if clair[f.index] < seuil:
                g_ = ok_[kd.find(mw_ @ f.center)[1]]
                u = sum((Vector(uvs[l].uv) for l in g_.loop_indices), Vector((0, 0))) / len(g_.loop_indices)
                for l in f.loop_indices:
                    uvs[l].uv = u
        print("PAUME", cote, len(lot) - len(ok_), "faces sur", len(lot))
    # Bouts de manche restés sur le tablier vert (l'IA les avait soudés) : couleur du tablier voisin.
    if "vert" in F:
        def ton(f):
            u = sum((Vector(uvs[l].uv) for l in f.loop_indices), Vector((0, 0))) / len(f.loop_indices)
            return px[min(haut_ - 1, max(0, int(u.y * haut_))), min(larg - 1, max(0, int(u.x * larg)))]
        verts_, bouts = [], []
        for f in me.polygons:
            c = mw_ @ f.center
            if F["vert"][0] < c.z < F["vert"][1] and c.y < 0.04 and sum(part[i] for i in f.vertices) < 0.85 * len(f.vertices):
                q = ton(f)
                (verts_ if q[1] > q[0] * 1.15 else bouts).append(f)
        kd = KDTree(len(verts_))
        for i, f in enumerate(verts_):
            kd.insert(mw_ @ f.center, i)
        kd.balance()
        for f in bouts:
            g_ = verts_[kd.find(mw_ @ f.center)[1]]
            u = sum((Vector(uvs[l].uv) for l in g_.loop_indices), Vector((0, 0))) / len(g_.loop_indices)
            for l in f.loop_indices:
                uvs[l].uv = u
        print("MANCHE", len(bouts), "faces recolorees")
    # Les faces qui relient encore un bras à un vêtement s'étireraient comme un chewing-gum : on les enlève, puis on rebouche
    # le trou de la main et celui du tissu CHACUN DE LEUR CÔTÉ, de la couleur de leur bord (l'intérieur du corps est noir).
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
    couche = bm.loops.layers.uv.active
    deja = {e for e in bm.edges if e.is_boundary}
    pv = {v: part[v.index] for v in bm.verts}            # par sommet : la numérotation change dès qu'on rebouche un trou
    coupe = [f for f in bm.faces if max(part[v.index] for v in f.verts) - min(part[v.index] for v in f.verts) > 0.55
             and max(pts[v.index].z for v in f.verts) < T0["LeftArm"].z - 0.10]
    n_coupe = len(coupe)
    bmesh.ops.delete(bm, geom=coupe, context='FACES')
    # petits lambeaux détachés par la coupe
    vus, miettes = set(), []
    for v0 in [v for e in bm.edges if e.is_boundary and e not in deja for v in e.verts]:
        if v0 in vus:
            continue
        lot, pile = {v0}, [v0]
        while pile:
            for e in pile.pop().link_edges:
                for v in e.verts:
                    if v not in lot:
                        lot.add(v); pile.append(v)
        vus |= lot
        if len(lot) < 60:
            miettes += lot
    bmesh.ops.delete(bm, geom=miettes, context='VERTS')
    deja = {e for e in deja if e.is_valid}
    print("MIETTES", len(miettes), "sommets")
    n_bouche = 0
    for bras_cote in (True, False):
        suivant = {}                                     # sens inverse de la face voisine : le bouchon regarde dehors
        for e in bm.edges:
            if e.is_boundary and e not in deja and all((pv[v] > 0.5) == bras_cote for v in e.verts):
                l = e.link_loops[0]
                suivant.setdefault(l.link_loop_next.vert, []).append(l.vert)
        arrivees = {b for v in suivant.values() for b in v}
        departs = [v for v in suivant if v not in arrivees] + list(suivant)
        for d in departs:
            while suivant.get(d):
                chemin, v = [d], d
                while suivant.get(v):
                    v = suivant[v].pop()
                    if v in chemin:
                        chemin = chemin[chemin.index(v):]
                        break
                    chemin.append(v)
                if len(chemin) < 3:
                    continue
                bord_ = [l for v in chemin for l in v.link_loops]
                bord_.sort(key=lambda l: -px[min(haut_ - 1, max(0, int(l[couche].uv.y * haut_))), min(larg - 1, max(0, int(l[couche].uv.x * larg)))].sum())
                u = bord_[len(bord_) // 3][couche].uv.copy()
                try:
                    f = bm.faces.new(chemin)
                except ValueError:
                    continue
                f.smooth = True
                for l in f.loops:
                    l[couche].uv = u
                bmesh.ops.triangulate(bm, faces=[f])
                n_bouche += 1
    # ce qui reste ouvert (bords à cheval entre manche et tissu)
    reste = [e for e in bm.edges if e.is_boundary and e not in deja]
    neuves = bmesh.ops.holes_fill(bm, edges=reste, sides=0)["faces"] if reste else []
    for f in neuves:
        bord_ = [l for v in f.verts for l in v.link_loops if l.face not in neuves]
        bord_.sort(key=lambda l: -px[min(haut_ - 1, max(0, int(l[couche].uv.y * haut_))), min(larg - 1, max(0, int(l[couche].uv.x * larg)))].sum())
        f.smooth = True
        for l in f.loops:
            l[couche].uv = bord_[len(bord_) // 3][couche].uv if bord_ else l[couche].uv
    if neuves:
        bmesh.ops.triangulate(bm, faces=neuves)
    print("BOUCHE", n_bouche, "trous, puis", len(neuves), "; bords encore ouverts", sum(e.is_boundary and e not in deja for e in bm.edges))
    bm.to_mesh(me); bm.free()
    print("COUPE", n_coupe, "faces entre bras et vetement")
    print("POIDS rendus au tronc : %d ; tissu : %d ; bras a %.0f deg" % (n_bras, n_hab, ECART))


refaire_poids()

# ---------------------------------------------------------------- marche
T_A, AP_A, D_A = F["T"], 0.62, F["D"] * JAMBE
OE = -F["serre"] if "serre" in F else 0.0 if F.get("jupe") else -0.25 * max(0.0, abs(T0["LeftFoot"].x) - 0.06)   # les pieds se resserrent un peu en marchant


def marche_a(t, x):
    c = dict(DEF)
    j = 0.6 if F.get("jupe") else 1.0
    pts = [(0.0, 17*j), (0.10, 0), (0.34, 0), (0.50, -14*j), (0.62, -34*j), (0.76, -22*j), (0.90, 13*j)]
    for L, ph in (("g", x), ("d", x + 0.5)):
        c[L+"a"], c[L+"h"], c[L+"p"] = pied(ph, D_A, AP_A, pts, 0.030 if F.get("jupe") else 0.042)
        c[L+"e"], c[L+"o"] = OE, 7
    s, k = sin(2*pi*x), cos(2*pi*x)
    lourd = 1.5 if QUI in ("john", "boulanger") else 1.0
    c.update(hx=0.011*lourd*s, hyaw=-5*k, hr=-2.2*lourd*s, hp=1 + F["dos"]*0.4,
             cyaw=9*k, cr=2.6*lourd*s, cp=F["dos"] + 0.8*cos(4*pi*x), tyaw=-4*k, tr=-0.8*s,
             tp=-F["dos"]*0.8 - 1 + 1.0*cos(4*pi*(x - 0.12)))
    a = F["bras"]
    kb, kc = cos(2*pi*(x - 0.03)), cos(2*pi*(x - 0.10))
    c.update(Gs=3 - a*kb, Ds=3 + a*kb, Gc=17 - 8*kc, Dc=17 + 8*kc, Ge=GE + 2, De=GE + 2, Gi=8, Di=8, Gw=4 - 5*kc, Dw=4 + 5*kc)
    return c


def bassin_adulte():
    """Le bassin remonte quand la jambe d'appui est droite et ne s'abaisse qu'autour du contact (sinon : marche accroupie)."""
    N, brut = 60, []
    for i in range(N):
        c = marche_a(0, i / N)
        brut.append(bassin_libre(c, 0.994, [n for n, L in (("Left", "g"), ("Right", "d")) if c[L + "h"] < 1e-4]))
    d = brut[:]
    for _ in range(12):
        d = [min(b, sum(d[(i + k) % N] * g for k, g in ((-2, .1), (-1, .25), (0, .3), (1, .25), (2, .1)))) for i, b in enumerate(brut)]
    bas = min(d)
    d = [bas + (v - bas) * 0.75 for v in d]
    return lambda x: d[int(x % 1 * N) % N] + (d[(int(x % 1 * N) + 1) % N] - d[int(x % 1 * N) % N]) * (x % 1 * N % 1)


def marcher_adulte(t, x):
    c = marche_a(t, x)
    if "a" not in BASSIN:
        BASSIN["a"] = bassin_adulte()
    c["hz"] = BASSIN["a"](x)
    return c


# ---------------------------------------------------------------- au repos
MAINS = {
    "": {},
    # Poings sur les hanches : coudes écartés, avant-bras qui reviennent vers la taille.
    "hanches": {"s": -14, "e": max(44, GE + 26), "c": 88, "i": 82, "w": -10},
    # Mains devant le ventre.
    # Mains jointes devant le tablier, bras presque tendus.
    "jointes": {"s": 24, "e": 10, "c": 50, "i": 66, "w": -4},
    "tablier": {"s": 25, "e": 12, "c": 50, "i": 56, "w": -4},
    "ventre": {"s": 14, "e": GE + 5, "c": 74, "i": 34, "w": 4},
}


def repos_a(t):
    """Boucle de 12 s : change lentement d'appui, respire, regarde la rue ; les mains se posent puis retombent."""
    x = t / 12.0
    ap = F["appui"]; au = "d" if ap == "g" else "g"
    q = 0.45 if F.get("jupe") or F.get("ourlet") else 0.45
    A, C = hanche(ap, q), hanche(au, q * 0.8)
    if "serre" in F:
        for q_ in (A, C):
            for L in "gd":
                q_[L+"e"] = q_.get(L+"e", 0) - F["serre"]
    k = lisse((x - 0.46) / 0.09) - lisse((x - 0.90) / 0.09)
    c = melange(A, C, k)
    r = sin(2*pi * t / 4.0)
    c["cp"] += F["dos"] - 1.1*r; c["tp"] += -F["dos"]*0.8 + 0.8*r
    for L in "GD":
        c[L+"e"] = GE + 2 + 1.0*r; c[L+"c"] = 20; c[L+"i"] = 8; c[L+"s"] = 3 + 2*sin(2*pi*t/6.0 + (0 if L == "G" else 1.6))
    reg = courbe([(0.04, 0), (0.15, 20), (0.30, 18), (0.42, -3), (0.60, -22), (0.74, -18), (0.88, 0)], x)
    c["tyaw"] += reg; c["cyaw"] += reg * 0.15
    m = MAINS[F.get("mains", "")]
    if m:
        k1 = lisse((x - 0.02) / 0.06) - lisse((x - 0.80) / 0.07)
        for L in "GD":
            for n, v in m.items():
                c[L+n] += (v - c[L+n]) * k1
    return c


def attendre_adulte(t, x):
    return debout(repos_a(t))


# ---------------------------------------------------------------- dialogue
def parler_adulte(t, x):
    """6 s en boucle : la main droite explique, la gauche ponctue ; hochements de tête. Polly gronde du doigt."""
    c = repos_a(0.0)
    r = sin(2*pi*t/3)
    c["cp"] += -r; c["tyaw"] *= 0.2
    k1 = lisse((t - 0.2) / 0.5) - lisse((t - 2.8) / 0.6)
    k2 = lisse((t - 1.2) / 0.35) - lisse((t - 1.9) / 0.4)
    k3 = lisse((t - 3.3) / 0.5) - lisse((t - 5.0) / 0.6)
    if QUI == "polly":
        poing = MAINS["hanches"]
        kp = lisse((t - 0.1) / 0.6) - lisse((t - 5.3) / 0.6)
        for n, v in poing.items():
            c["G"+n] += (v - c["G"+n]) * kp
        for n, v in {"s": 34, "e": GE + 6, "c": 96, "i": 2, "w": 12}.items():
            c["D"+n] += (v - c["D"+n]) * kp
        bat = sin(2*pi*t*2.0) * (k1 + k3)
        c["Dc"] += 11*bat; c["Dw"] += 9*bat
        c["hp"] += 2*kp; c["cp"] += 5*kp; c["tp"] += 3*bat*0.6 + 2*kp; c["tyaw"] += 7*k3 - 5*k2
        return debout(c)
    un = {"s": 20, "e": GE + 6, "c": 84, "i": -8, "w": -20}
    deux = {"s": 26, "e": GE + 16, "c": 66, "i": -24, "w": -28}
    for n in un:
        c["D"+n] += (un[n] + (deux[n] - un[n]) * k2 - c["D"+n]) * k1
        c["G"+n] += ((un[n] if n != "c" else 72) - c["G"+n]) * k3
    c["Dw"] += 6*k1*sin(2*pi*t*1.5); c["Gw"] += 6*k3*sin(2*pi*t*1.5)
    c["cyaw"] += 5*k1 - 5*k3; c["tyaw"] += -4*k1 + 5*k3; c["tr"] += 4*k2 - 3*k3
    c["cp"] += 2*(k1 + k3)
    c["tp"] += 3.0*sin(2*pi*t*4/3) * (0.4 + 0.6*max(k1, k3))
    return debout(c)


animation("attendre", 12.0, attendre_adulte, 4)
animation("marcher", T_A, marcher_adulte)
animation("parler", 6.0, parler_adulte, 2)
print("VITESSE %s marcher %.3f (m du modele / s)" % (QUI, D_A / (AP_A * T_A)))
