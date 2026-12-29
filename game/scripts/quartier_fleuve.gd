@tool
class_name QuartierFleuve
extends RefCounted
## Le débarcadère et l'île Jackson.
##
## D'après la série (references/lieux/debarcadere, ile-jackson) : à St. Petersburg, le bateau à vapeur accoste à un quai de
## pierres rondes au bord du fleuve, avec une passerelle blanche, des balles de coton empilées et un entrepôt de planches au toit
## sombre. L'île Jackson est une île boisée au milieu du fleuve, avec une plage et un feu de camp (marmite sur trépied).

## Le ponton de bois (axe x), qui part de la rive (z = Z_RIVE) vers le fleuve.
const PONTON_X := 40.0
const PONTON_LARGEUR := 2.6
const PONTON_LONGUEUR := 15.0
const HAUT_PONTON := 0.42
## Le terre-plein du quai (24/12/2026, references/lieux/debarcadere) : surélevé, il finit côté fleuve en talus de pierres.
const HAUT_QUAI := 1.7
const Z_CRETE := -28.0    # haut du talus
const Z_PIED := -30.8     # bas du talus, sous l'eau
const Z_PAVE := -24.7     # limite du pavage et de l'herbe
const Z_TERRE := Vector2(-25.4, -21.4)  # pente douce vers le village (haut, bas)
## Rive en pierre : de part et d'autre du ponton.
const QUAI_X0 := 29.0  # 22 jusqu'au 22/12/2026 : il dépassait à gauche des arbres, vu du chemin
const QUAI_X1 := 64.0
## Les entrepôts rouges en rang derrière le quai (ép. 7 20:48, 30 20:08), façade vers le fleuve.
const Z_ENTREPOTS := -15.5
const ENTREPOTS := [46.2, 54.8, 63.4]
## L'estacade sur pilotis (ép. 7 12:35) : elle avance dans le fleuve au niveau du quai, avec son abri au bout.
const ESTACADE_X := 50.0
const ESTACADE_LARGEUR := 8.0
const ESTACADE_LONGUEUR := 14.0
## La passerelle blanche, à côté de l'estacade : du bateau au quai (ép. 1, 21 16:44).
const PASSERELLE_X := 58.6
## Le grand vapeur à quai, devant l'estacade (ép. 5 11:37).
const VAPEUR := Vector3(52.0, 0.05, -49.0)
## L'île Jackson : centre et demi-axes (x, z).
const ILE := Vector2(-58.0, -92.0)
const ILE_RAYON := Vector2(30.0, 17.0)


static func construire(c) -> void:
	_quai(c)
	_entrepots(c)
	_vapeur(c)
	_ile(c)


## Ouverture du mur invisible de la rive : le ponton doit rester accessible.
static func ouverture_mur() -> Vector2:
	return Vector2(PONTON_X - PONTON_LARGEUR * 0.5 - 0.5, PONTON_X + PONTON_LARGEUR * 0.5 + 0.5)


## Les deux passages dans les murs de la rive, d'ouest en est : le ponton, puis l'estacade.
static func ouvertures() -> Array[Vector2]:
	return [ouverture_mur(), Vector2(ESTACADE_X - ESTACADE_LARGEUR * 0.5 - 0.1, ESTACADE_X + ESTACADE_LARGEUR * 0.5 + 0.1)]


## Altitude du terre-plein (0 ailleurs). Lue par Relief.hauteur().
static func hauteur_quai(x: float, z: float) -> float:
	if x <= QUAI_X0 or x >= QUAI_X1 or z >= Z_TERRE.y or z <= Z_PIED:
		return 0.0
	var bouts := smoothstep(QUAI_X0, QUAI_X0 + 5.0, x) * (1.0 - smoothstep(QUAI_X1 - 5.0, QUAI_X1, x))
	var pente := 1.0 - smoothstep(Z_TERRE.x, Z_TERRE.y, z)
	if z < Z_CRETE:
		pente = clampf((z - Z_PIED) / (Z_CRETE - Z_PIED), 0.0, 1.0)
	return HAUT_QUAI * bouts * pente


## Altitude du tablier de l'estacade (0 ailleurs).
static func hauteur_estacade(x: float, z: float) -> float:
	var dessus := absf(x - ESTACADE_X) <= ESTACADE_LARGEUR * 0.5 and z <= Z_CRETE and z >= Z_CRETE - ESTACADE_LONGUEUR
	return HAUT_QUAI if dessus else 0.0


static func _quai(c) -> void:
	var g: StaticBody3D = c._groupe("Debarcadere", Vector3.ZERO, 0.0)
	_terre_plein(c, g)
	_ponton(c, g)
	_estacade(c, g)
	_marchandises(c, g)
	_bagages(c, g)
	_roseaux(c)
	_lanterne(c, g, Vector2(PONTON_X + PONTON_LARGEUR * 0.5 + 1.0, Z_CRETE + 0.9))
	_lanterne(c, g, Vector2(QUAI_X0 + 7.0, Z_CRETE + 0.9))
	_barque(c, g, Vector3(PONTON_X + PONTON_LARGEUR * 0.5 + 1.15, 0.0, Z_CRETE - 11.6))
	_radeau(c, g, Vector3(PONTON_X + PONTON_LARGEUR * 0.5 + 3.4, 0.0, Z_CRETE - 7.2))


## Une nappe qui suit hauteur_quai, de z0 à z1 ; `fond` : bord bas enterré.
static func _nappe(c, g: Node3D, zs: Array, mat: Material, y := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 70
	for i in nx:
		for k in zs.size() - 1:
			var x0 := lerpf(QUAI_X0, QUAI_X1, i / float(nx))
			var x1 := lerpf(QUAI_X0, QUAI_X1, (i + 1) / float(nx))
			var coins: Array[Vector3] = []
			for q: Vector2 in [Vector2(x0, zs[k]), Vector2(x1, zs[k]), Vector2(x1, zs[k + 1]), Vector2(x0, zs[k + 1])]:
				# Talus : ses bouts descendent sous l'eau et sous l'herbe ; le pied n'est pas droit.
				var bas: float = 0.25 if q.y <= Z_PIED + 0.01 or q.x <= QUAI_X0 + 0.01 or q.x >= QUAI_X1 - 0.01 else 0.0
				var avance: float = (sin(q.x * 1.3) * 0.12 + sin(q.x * 3.1) * 0.07) if q.y <= Z_CRETE else 0.0
				if is_equal_approx(q.y, Z_PAVE):  # l'herbe mord sur les pierres
					avance = sin(q.x * 1.1) * 0.22 + sin(q.x * 2.9 + 1.0) * 0.16
				coins.append(Vector3(q.x, hauteur_quai(q.x, q.y) + y - bas, q.y + avance))
			var n := (coins[2] - coins[0]).cross(coins[1] - coins[0]).normalized()
			if n.y < 0.0:
				n = -n
			for t in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.add_vertex(coins[t])
	st.index()
	c._mesh(g, st.commit(), mat, Vector3.ZERO)


static func _terre_plein(c, g: StaticBody3D) -> void:
	# Le talus et le pavage, d'un seul tenant (mêmes pierres), puis la pente herbue vers le village.
	_nappe(c, g, [Z_PIED, -30.0, -29.4, -28.7, Z_CRETE], c.m.pierres)
	_nappe(c, g, [Z_CRETE, -27.0, -26.0, Z_TERRE.x, Z_PAVE], c.m.terre, 0.012)
	# Derrière le pavage, la cour de terre battue : ni herbe ni arbres (ép. 24 01:49).
	_nappe(c, g, [Z_PAVE, -24.25, -24.0, -23.4, -22.8, -22.2, Z_TERRE.y - 0.05], c.m.terre, 0.012)
	c._plan(g, Vector2(27.0, 11.5), Vector3(54.5, 0.022, -15.7), c.m.terre)
	Relief.route(c, g, [Vector2(38.6, -13.0), Vector2(39.6, -17.0), Vector2(PONTON_X, -21.5), Vector2(PONTON_X, -25.0)], 3.0, true)
	Relief.route(c, g, [Vector2(43.0, -17.0), Vector2(40.0, -19.0)], 3.2, false, 0.06)
	# La bordure de planches au-dessus des pierres (les roseaux et le talus restent).
	var bord: ShaderMaterial = Materiaux.decor(Color(0.52, 0.39, 0.27), {force_pinceau = 0.18, taille_pinceau = 0.4, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.014})
	var bx := QUAI_X0 + 4.0
	while bx < QUAI_X1 - 4.0:
		if absf(bx + 1.0 - PONTON_X) > 2.6 and absf(bx + 1.0 - ESTACADE_X) > ESTACADE_LARGEUR * 0.5 + 1.0:
			c._boite(g, Vector3(1.96, 0.16, 0.42), Vector3(bx + 1.0, hauteur_quai(bx + 1.0, Z_CRETE + 0.3) + 0.04, Z_CRETE + 0.3), bord)
		bx += 2.0
	# Le sol sous les pieds : grille de triangles sur la même hauteur.
	var faces := PackedVector3Array()
	var zs := [Z_CRETE - 0.4, Z_CRETE, Z_TERRE.x, -24.7, -24.0, -23.3, -22.6, Z_TERRE.y]
	var nx := 36
	for i in nx:
		var x0 := lerpf(QUAI_X0, QUAI_X1, i / float(nx))
		var x1 := lerpf(QUAI_X0, QUAI_X1, (i + 1) / float(nx))
		for k in zs.size() - 1:
			var a := Vector3(x0, hauteur_quai(x0, zs[k]), zs[k])
			var b := Vector3(x1, hauteur_quai(x1, zs[k]), zs[k])
			var d := Vector3(x1, hauteur_quai(x1, zs[k + 1]), zs[k + 1])
			var e := Vector3(x0, hauteur_quai(x0, zs[k + 1]), zs[k + 1])
			faces.append_array([a, b, d, a, d, e])
	var forme := ConcavePolygonShape3D.new()
	forme.backface_collision = true
	forme.set_faces(faces)
	var col := CollisionShape3D.new()
	col.shape = forme
	g.add_child(col)
	# Murs invisibles en haut du talus : assez hauts pour un saut, sur une couche que la caméra traverse.
	var murs := StaticBody3D.new()
	murs.name = "MursDuQuai"
	murs.collision_layer = 8
	murs.collision_mask = 0
	g.add_child(murs)
	var o := ouverture_mur()
	var ouv := ouvertures()
	for seg in [Vector2(QUAI_X0, ouv[0].x + 0.4), Vector2(ouv[0].y - 0.4, ouv[1].x + 0.2), Vector2(ouv[1].y - 0.2, QUAI_X1)]:
		c._collision(murs, Vector3(seg.y - seg.x, 6.0, 0.4), Vector3((seg.x + seg.y) * 0.5, 3.0, Z_CRETE - 0.1))
	for s in [-1.0, 1.0]:
		c._collision(murs, Vector3(0.2, 6.0, PONTON_LONGUEUR + 2.0), Vector3(PONTON_X + s * (PONTON_LARGEUR * 0.5 - 0.02), 3.0, Z_CRETE - PONTON_LONGUEUR * 0.5 - 1.0))
		c._collision(murs, Vector3(0.2, 6.0, ESTACADE_LONGUEUR), Vector3(ESTACADE_X + s * (ESTACADE_LARGEUR * 0.5 - 0.05), 3.0, Z_CRETE - ESTACADE_LONGUEUR * 0.5))
	c._collision(murs, Vector3(PONTON_LARGEUR, 6.0, 0.2), Vector3(PONTON_X, 3.0, Z_CRETE - PONTON_LONGUEUR - 1.4))
	c._collision(murs, Vector3(ESTACADE_LARGEUR, 6.0, 0.2), Vector3(ESTACADE_X, 3.0, Z_CRETE - ESTACADE_LONGUEUR + 0.05))
	# Vrais blocs : le couronnement, irrégulier, et quelques rochers au pied du talus.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1916
	var mats := []
	for t in [Color(0.70, 0.66, 0.58), Color(0.60, 0.56, 0.50), Color(0.76, 0.71, 0.60)]:
		mats.append(Materiaux.decor(t, {force_pinceau = 0.18, taille_pinceau = 0.4, ligne = 0.016, assombrir_pied = 0.0, teinte_ombre = Color(0.64, 0.61, 0.66)}))
	var bloc: Mesh = c._sphere(1.0, 8, 5)
	var x := QUAI_X0 + 1.2
	while x < QUAI_X1 - 1.2:
		var gros := rng.randf()
		var r := lerpf(0.16, 0.52, gros * gros)
		x += r * 0.95
		if (x < o.x + 0.25 or x > o.y - 0.25) and (x < ouv[1].x or x > ouv[1].y):
			c._mesh(g, bloc, mats[rng.randi() % 3], Vector3(x, hauteur_quai(x, Z_CRETE) + 0.02, Z_CRETE + rng.randf_range(-0.08, 0.08)),
				Vector3(0, rng.randf_range(-14, 14), rng.randf_range(-4, 4)), Vector3(r, 0.10 + r * 0.28, 0.17 + r * 0.35))
		x += r * 0.95
	for i in 34:
		var r := rng.randf_range(0.2, 0.75)
		c._mesh(g, bloc, mats[rng.randi() % 3], Vector3(rng.randf_range(QUAI_X0, QUAI_X1), 0.0, Z_PIED + rng.randf_range(-0.3, 0.5)),
			Vector3(rng.randf_range(-10, 10), rng.randf_range(0, 180), 0), Vector3(r * 1.2, r * 0.6, r * 0.9))


## La passerelle blanche de la série, posée sur le talus, puis le ponton de bois.
static func _ponton(c, g: StaticBody3D) -> void:
	var bois: ShaderMaterial = Materiaux.decor(Color(0.56, 0.44, 0.34), {fil_vertical = true, force_taches = 0.14, taille_pinceau = 0.4, force_pinceau = 0.18, teinte_ombre = c.OMBRE_CHAUDE})
	var blanc := Materiaux.decor(Color(0.55, 0.43, 0.32), {force_pinceau = 0.18, teinte_ombre = c.OMBRE_CHAUDE, assombrir_pied = 0.0, ligne = 0.016})
	var bois_nu := Materiaux.decor(Color(0.40, 0.31, 0.24), {teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.0})
	var sombre := Village._unie(Color(0.30, 0.27, 0.27))
	var x0 := PONTON_X
	var haut := HAUT_QUAI + 0.04
	var z0 := Z_CRETE + 0.35
	var z1 := Z_CRETE - 3.6
	var l_r := Vector2(z0 - z1, haut - HAUT_PONTON).length()
	var angle := -rad_to_deg(atan2(haut - HAUT_PONTON, z0 - z1))  # négatif : le bout côté terre (+z) monte
	var milieu := Vector3(x0, (haut + HAUT_PONTON) * 0.5 - 0.05, (z0 + z1) * 0.5)
	# Dix marches de bois entre deux limons ; Tom, lui, marche sur une pente invisible.
	var marche_bois := Materiaux.decor(Color(0.62, 0.50, 0.39), {force_pinceau = 0.18, taille_pinceau = 0.4, force_taches = 0.14, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.014})
	for k in 10:
		var t := (k + 0.5) / 10.0
		c._boite(g, Vector3(PONTON_LARGEUR - 0.24, 0.07, (z0 - z1) / 10.0 + 0.05), Vector3(x0, lerpf(haut, HAUT_PONTON, t) + 0.0, lerpf(z0, z1, t)), marche_bois)
		c._boite(g, Vector3(PONTON_LARGEUR - 0.3, 0.13, 0.04), Vector3(x0, lerpf(haut, HAUT_PONTON, t) - 0.08, lerpf(z0, z1, t) - 0.16), bois_nu)
	c._collision(g, Vector3(PONTON_LARGEUR, 0.1, l_r + 0.1), milieu, Vector3(angle, 0, 0))
	for s in [-1.0, 1.0]:
		c._boite(g, Vector3(0.09, 0.34, l_r + 0.1), milieu + Vector3(s * (PONTON_LARGEUR * 0.5 - 0.07), 0.06, 0), blanc, Vector3(angle, 0, 0))
		for k in 7:
			var t := (k + 0.5) / 7.0
			c._cylindre(g, 0.035, 0.035, 0.015, Vector3(x0 + s * (PONTON_LARGEUR * 0.5 - 0.018), lerpf(haut, HAUT_PONTON, t) + 0.02, lerpf(z0, z1, t)), sombre, Vector3(0, 0, 90))
	# Le ponton.
	var z_debut := z1 + 0.05
	var z_fin := Z_CRETE - PONTON_LONGUEUR - 1.0
	var l_p := z_debut - z_fin
	# Planche par planche : quatre bois différents, des bouts qui dépassent plus ou moins.
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var lames := []
	for t in [Color(0.70, 0.59, 0.46), Color(0.60, 0.49, 0.38), Color(0.65, 0.54, 0.43)]:
		lames.append(Materiaux.decor(t, {force_pinceau = 0.20, taille_pinceau = 0.35, force_taches = 0.16, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.0}))
	c._boite(g, Vector3(PONTON_LARGEUR - 0.3, 0.05, l_p), Vector3(x0, HAUT_PONTON - 0.07, (z_debut + z_fin) * 0.5), bois, Vector3.ZERO, 0.0)
	var nb := int(l_p / 0.29)
	for k in nb:
		c._boite(g, Vector3(PONTON_LARGEUR + rng.randf_range(0.0, 0.16), 0.08, l_p / nb - 0.03), Vector3(x0 + rng.randf_range(-0.04, 0.04), HAUT_PONTON - 0.04, z_debut - (k + 0.5) * l_p / nb),
			lames[rng.randi() % 3], Vector3(0, rng.randf_range(-0.5, 0.5), 0), 0.0)
	c._collision(g, Vector3(PONTON_LARGEUR, 0.2, l_p), Vector3(x0, HAUT_PONTON - 0.1, (z_debut + z_fin) * 0.5))
	for k in int(l_p / 1.2):
		c._boite(g, Vector3(PONTON_LARGEUR + 0.3, 0.14, 0.16), Vector3(x0, HAUT_PONTON - 0.2, z_debut - 0.5 - k * 1.2), bois, Vector3.ZERO, 0.0)
	for k in int(l_p / 2.5) + 1:
		var z := z_debut - 0.3 - k * 2.5
		for s in [-1.0, 1.0]:
			var px: float = x0 + s * (PONTON_LARGEUR * 0.5 - 0.08)
			# Gros pieux ronds, à l'extérieur du tablier : on les voit entrer dans l'eau.
			c._cylindre(g, 0.13, 0.15, 2.4, Vector3(px + s * 0.17, HAUT_PONTON - 0.15 + 0.05 * (k % 3), z), bois)
			c._cylindre(g, 0.07, 0.07, 0.95, Vector3(px, HAUT_PONTON + 0.45, z), bois)
	for s in [-1.0, 1.0]:
		var px: float = x0 + s * (PONTON_LARGEUR * 0.5 - 0.08)
		for y in [0.45, 0.86]:
			c._boite(g, Vector3(0.06, 0.07, l_p - 0.3), Vector3(px, HAUT_PONTON + y, (z_debut + z_fin) * 0.5), bois, Vector3.ZERO, 0.0)
	# Le bout, ouvert sur le fleuve (le mur invisible « MursDuQuai » retient Tom) : deux poteaux d'angle, trois pieux et une poutre sous le bord.
	var ze := z_fin + 0.16
	for s in [-1.0, 1.0]:
		c._cylindre(g, 0.08, 0.08, 1.0, Vector3(x0 + s * (PONTON_LARGEUR * 0.5 - 0.08), HAUT_PONTON + 0.47, ze), bois)
	c._boite(g, Vector3(PONTON_LARGEUR + 0.3, 0.16, 0.16), Vector3(x0, HAUT_PONTON - 0.17, z_fin + 0.02), bois, Vector3.ZERO, 0.0)
	var ecume := Village._unie(Color(0.80, 0.90, 0.91))
	for dx in [-1.0, 0.0, 1.0]:
		c._cylindre(g, 0.12, 0.14, 1.2, Vector3(x0 + dx * (PONTON_LARGEUR * 0.5 - 0.2), HAUT_PONTON - 0.72, z_fin - 0.04), bois)
		c._mesh(g, _anneau(0.17, 0.03), ecume, Vector3(x0 + dx * (PONTON_LARGEUR * 0.5 - 0.2), 0.04, z_fin - 0.04), Vector3.ZERO, Vector3(1.25, 0.25, 1.0))
	# Au bout : trois gros pieux d'amarrage ceints de corde, une corde lovée et une caisse.
	var chanvre := Village._unie(Color(0.66, 0.53, 0.35))
	for q in [Vector2(-1.0, z_fin + 0.2), Vector2(1.0, z_fin + 0.2), Vector2(1.0, z_fin + 5.2), Vector2(-1.0, z_fin + 7.7)]:
		var px: float = x0 + q.x * (PONTON_LARGEUR * 0.5 + 0.12)
		c._cylindre(g, 0.155, 0.165, 2.6, Vector3(px, HAUT_PONTON - 0.15, q.y), bois)
		c._mesh(g, _anneau(0.20, 0.03), ecume, Vector3(px, 0.04, q.y), Vector3.ZERO, Vector3(1.25, 0.25, 1.0))
		for k in 4:
			c._mesh(g, _anneau(0.175, 0.028), chanvre, Vector3(px, HAUT_PONTON + 0.62 + k * 0.05, q.y), Vector3(4.0 * (k % 2), 0, 3.0))
	for k in 9:
		c._mesh(g, _anneau(0.30 - 0.035 * (k % 4) , 0.026), chanvre, Vector3(x0 - 0.72, HAUT_PONTON + 0.03 + 0.045 * (k / 4), z_fin + 1.1), Vector3(0, k * 40.0, 0))
	Village.accessoire(c, g, "caisse", Vector3(x0 + 0.78, HAUT_PONTON, z_fin + 3.4), 8.0, Vector3(0.7, 0.6, 0.6))
	# Bittes d'amarrage, de chaque côté de la passerelle, avec leur corde enroulée.
	var corde := Village._unie(Color(0.72, 0.60, 0.40))
	for dx in [-2.3, 3.4]:
		var y: float = hauteur_quai(x0 + dx, Z_CRETE + 0.5)
		c._cylindre(g, 0.17, 0.14, 0.5, Vector3(x0 + dx, y + 0.25, Z_CRETE + 0.55), bois)
		c._cylindre(g, 0.19, 0.19, 0.16, Vector3(x0 + dx, y + 0.16, Z_CRETE + 0.55), corde)


static func _lanterne(c, g: StaticBody3D, q: Vector2) -> void:
	var bois := Materiaux.decor(Color(0.46, 0.33, 0.24), {motif = 2, pas_motif = 0.1, force_motif = 0.3, teinte_ombre = c.OMBRE_CHAUDE})
	var fer := Village._unie(Color(0.22, 0.20, 0.21))
	var p := Vector3(q.x, hauteur_quai(q.x, q.y), q.y)
	c._cylindre(g, 0.07, 0.10, 3.0, p + Vector3(0, 1.5, 0), bois)
	c._tige(g, p + Vector3(0, 2.75, 0), p + Vector3(-0.62, 2.95, 0), 0.035, 0.035, fer)
	c._tige(g, p + Vector3(0, 2.35, 0), p + Vector3(-0.45, 2.88, 0), 0.025, 0.025, fer)
	var l := p + Vector3(-0.6, 2.55, 0)
	c._cylindre(g, 0.13, 0.10, 0.30, l, Village._unie(Color(0.97, 0.88, 0.56)))
	c._cylindre(g, 0.03, 0.19, 0.14, l + Vector3(0, 0.22, 0), fer)
	c._cylindre(g, 0.13, 0.13, 0.05, l - Vector3(0, 0.17, 0), fer)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		c._boite(g, Vector3(0.02, 0.3, 0.02), l + Vector3(cos(a), 0, sin(a)) * 0.125, fer, Vector3.ZERO, 0.0)
	c._collision(g, Vector3(0.3, 3.0, 0.3), p + Vector3(0, 1.5, 0))


static func _anneau(rayon: float, corde: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = rayon - corde
	t.outer_radius = rayon + corde
	t.rings = 18
	t.ring_segments = 6
	return t


## Roseaux et quenouilles au pied des talus, les pieds dans l'eau.
static func _roseaux(c) -> void:
	var g := Node3D.new()
	g.name = "Roseaux"
	g.add_to_group("prairies")
	c.add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var herbes: Array = []
	var massette := Materiaux.decor(Color(0.42, 0.27, 0.16), {ligne = 0.0})
	var tige := Materiaux.decor(Color(0.42, 0.54, 0.26), {ligne = 0.0})
	for q in [Vector2(QUAI_X0 + 1.5, -30.6), Vector2(QUAI_X0 + 4.0, -31.0), Vector2(QUAI_X0 - 1.0, -30.6), Vector2(QUAI_X1 - 1.5, -30.6), Vector2(QUAI_X1 + 1.5, -30.4), Vector2(47.5, -31.2), Vector2(54.0, -31.3), Vector2(9.0, -30.6), Vector2(3.0, -30.8), Vector2(72.0, -30.5)]:
		for k in 46:
			var p: Vector2 = q + Vector2(rng.randfn(0.0, 0.75), rng.randfn(0.0, 0.3))
			herbes.append([Vector3(p.x, -0.05, p.y), Vector3.UP, rng.randf_range(0.7, 1.45), rng.randf(), rng.randf()])
		for k in 4:
			var p: Vector2 = q + Vector2(rng.randfn(0.0, 0.6), rng.randfn(0.0, 0.25))
			var h := rng.randf_range(0.8, 1.35)
			var haut_t := Vector3(p.x + rng.randf_range(-0.22, 0.22), h, p.y + rng.randf_range(-0.1, 0.1))
			c._tige(g, Vector3(p.x, 0, p.y), haut_t, 0.014, 0.010, tige)
			c._tige(g, haut_t, haut_t + (haut_t - Vector3(p.x, 0, p.y)).normalized() * 0.17, 0.032, 0.028, massette)
	c._cartes(g, herbes, c.m.herbe_pre)


## Balles de coton empilées (grandes, bombées, serrées par des cordes, comme dans la série), caisses, tonneaux, sacs.
static func _marchandises(c, g: StaticBody3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var coton := Materiaux.decor(Color(0.88, 0.80, 0.63), {motif = 2, pas_motif = 0.145, force_motif = 0.14, force_pinceau = 0.14, taille_pinceau = 0.5, teinte_ombre = Color(0.70, 0.66, 0.70), assombrir_pied = 0.0, ligne = 0.02})
	var corde := Village._unie(Color(0.62, 0.50, 0.33))
	var balle := _maille_balle()
	# [x, z, nombre en bas, étages, orientation]
	for t in [[35.2, -26.0, 3, 2, 3.0], [57.6, -26.4, 3, 3, -4.0], [58.2, -25.1, 2, 1, 5.0], [62.0, -24.4, 2, 2, 6.0]]:
		for e in t[3]:
			for k in t[2] - e:
				var q := Vector2(t[0] + (k - (t[2] - e - 1) * 0.5) * 1.52, t[1])
				var y: float = hauteur_quai(q.x, q.y) + 0.5 + e * 0.95
				_balle(c, g, Vector3(q.x + rng.randf_range(-0.05, 0.05) * e, y, q.y + rng.randf_range(-0.1, 0.1)), t[4] + rng.randf_range(-8, 8), balle, coton, corde)
	var caisse: ShaderMaterial = Materiaux.decor(Color(0.70, 0.54, 0.36), {motif = 1, pas_motif = 0.2, force_motif = 0.4, teinte_ombre = c.OMBRE_CHAUDE})
	var latte: ShaderMaterial = Materiaux.decor(Color(0.60, 0.44, 0.29), {teinte_ombre = c.OMBRE_CHAUDE})
	for t in [[43.9, -25.8, 0.0, 0.9, 12.0], [44.0, -25.8, 0.9, 0.66, -8.0], [43.0, -25.3, 0.0, 0.7, 30.0]]:
		var n := Node3D.new()
		n.position = Vector3(t[0], hauteur_quai(t[0], t[1]) + t[2] + t[3] * 0.5, t[1])
		n.rotation_degrees.y = t[4]
		g.add_child(n)
		var a: float = t[3]
		c._boite(n, Vector3(a, a, a), Vector3.ZERO, caisse)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				c._boite(n, Vector3(0.1, a + 0.03, 0.1), Vector3(sx, 0, sz) * (a * 0.5 - 0.03), latte, Vector3.ZERO, 0.0)
				c._boite(n, Vector3(a + 0.03, 0.09, 0.04), Vector3(0, sx * (a * 0.5 - 0.05), sz * a * 0.5), latte, Vector3.ZERO, 0.0)
		c._collision(n, Vector3(a, a, a), Vector3.ZERO)
	var cercle := Village._unie(Color(0.24, 0.21, 0.21))
	for q: Vector2 in [Vector2(51.6, -26.9), Vector2(52.5, -26.5), Vector2(33.0, -27.0), Vector2(51.9, -26.0)]:
		var p := Vector3(q.x, hauteur_quai(q.x, q.y), q.y)
		c._cylindre(g, 0.30, 0.36, 0.5, p + Vector3(0, 0.75, 0), c.m.bois_brut)
		c._cylindre(g, 0.36, 0.30, 0.5, p + Vector3(0, 0.25, 0), c.m.bois_brut)
		for y in [0.2, 0.5, 0.82]:
			var r: float = 0.375 - absf(y - 0.5) * 0.11
			c._cylindre(g, r, r, 0.06, p + Vector3(0, y, 0), cercle, Vector3.ZERO)
		c._collision(g, Vector3(0.66, 1.0, 0.66), p + Vector3(0, 0.5, 0))
	var sac := Materiaux.decor(Color(0.74, 0.64, 0.46), {force_pinceau = 0.16, taille_pinceau = 0.4, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.016})
	for t in [[61.0, -25.9, 0.0, 10.0], [61.9, -26.1, 0.0, -20.0], [61.4, -26.0, 0.36, 40.0]]:
		c._mesh(g, balle, sac, Vector3(t[0], hauteur_quai(t[0], t[1]) + 0.18 + t[2], t[1]), Vector3(0, t[3], 0), Vector3(0.62, 0.42, 0.66))
	c._collision(g, Vector3(1.9, 0.8, 0.7), Vector3(61.45, hauteur_quai(61.45, -26.0) + 0.4, -26.0))


## Boîte bombée (superellipsoïde) d'environ 1,45 x 1 x 1 m : le coton gonfle entre ses cordes.
static func _maille_balle() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var puis := func(v: float, e: float) -> float: return signf(v) * pow(absf(v), e)
	var point := func(i: int, j: int) -> Vector3:
		var a := TAU * i / 20.0 + PI / 20.0
		var b := PI * (j / 8.0 - 0.5)
		var x: float = puis.call(cos(b), 0.35) * puis.call(cos(a), 0.35)
		var z: float = puis.call(cos(b), 0.35) * puis.call(sin(a), 0.35)
		return Vector3(x * 0.73, puis.call(sin(b), 0.4) * 0.5, z * 0.5)
	for i in 20:
		for j in 8:
			for q in [[i, j], [i + 1, j + 1], [i, j + 1], [i, j], [i + 1, j], [i + 1, j + 1]]:
				st.add_vertex(point.call(q[0], q[1]))
	st.index()
	st.generate_normals()
	return st.commit()


static func _balle(c, g: Node3D, p: Vector3, rot: float, maille: Mesh, coton: Material, corde: Material) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = rot
	g.add_child(n)
	c._mesh(n, maille, coton, Vector3.ZERO)
	for dx in [-0.40, -0.13, 0.13, 0.40]:
		c._mesh(n, maille, corde, Vector3(dx, 0, 0), Vector3.ZERO, Vector3(0.028, 1.012, 1.012))
	# Une corde en long, qui passe sur les bouts, et le coton qui sort par une couture.
	c._mesh(n, maille, corde, Vector3.ZERO, Vector3.ZERO, Vector3(1.012, 1.014, 0.03))
	c._mesh(n, maille, corde, Vector3.ZERO, Vector3.ZERO, Vector3(1.012, 0.035, 1.014))
	for s in [-1.0, 1.0]:
		c._mesh(n, c._sphere(0.13, 8, 5), coton, Vector3(s * 0.70, 0.30 * s, 0.24), Vector3.ZERO, Vector3(0.7, 0.8, 1.2))
	c._collision(n, Vector3(1.4, 0.96, 0.96), Vector3.ZERO)


static func _barque(c, g: Node3D, p: Vector3) -> void:
	Village.accessoire(c, g, "barque", p, 168.0)


static func _radeau(c, g: Node3D, p: Vector3) -> void:
	var tronc := Materiaux.decor(Color(0.60, 0.45, 0.31), {fil_vertical = true, force_pinceau = 0.22, taille_pinceau = 0.4, force_taches = 0.16, teinte_ombre = c.OMBRE_CHAUDE, assombrir_pied = 0.0, ligne = 0.018})
	var corde := Village._unie(Color(0.68, 0.40, 0.28))
	var n := Node3D.new()
	n.position = p + Vector3(0, 0.1, 0)
	n.rotation_degrees.y = 14.0
	g.add_child(n)
	for k in 7:
		c._cylindre(n, 0.15, 0.15, 3.0, Vector3(-0.9 + k * 0.3, 0.0, 0.0), tronc, Vector3(90, 0, 0))
	for dz in [-0.9, 0.9]:
		c._boite(n, Vector3(2.3, 0.08, 0.12), Vector3(0, 0.2, dz), corde, Vector3.ZERO, 0.0)
	# Mât et voile de fortune (une couverture pendue à une vergue) : trop petite, on aurait dit un panneau vide.
	c._tige(n, Vector3(0.0, 0.2, 0.0), Vector3(0.0, 3.0, 0.0), 0.05, 0.035, tronc)
	c._tige(n, Vector3(-1.05, 2.75, 0.06), Vector3(1.05, 2.82, 0.06), 0.035, 0.03, tronc)
	var toile := Materiaux.decor(Color(0.90, 0.84, 0.70), {motif = 2, pas_motif = 0.42, force_motif = 0.25, force_pinceau = 0.12, seuil = -0.7, assombrir_pied = 0.0})
	for k in 4:
		c._boite(n, Vector3(0.48, 1.55 - 0.08 * (k % 2), 0.025), Vector3(-0.69 + k * 0.46, 2.0, 0.10 + 0.03 * (k % 2)), toile, Vector3(5, 8.0 if k % 2 == 0 else -8.0, 0), 0.0)


static func _palette_port(c) -> Dictionary:
	var pal: Dictionary = Village.palette_maison(c, Color(0.62, 0.27, 0.20), Color(0.25, 0.29, 0.27), Color(0.83, 0.64, 0.33))
	var opt := {force_pinceau = 0.16, taille_pinceau = 0.5, force_taches = 0.12, teinte_ombre = c.OMBRE_CHAUDE}
	pal.battant = Materiaux.decor(Color(0.52, 0.22, 0.17), opt)
	pal.salle = Materiaux.decor(Color(0.16, 0.10, 0.09), {ligne = 0.0})
	pal.lame = Materiaux.decor(Color(0.60, 0.48, 0.36), opt)
	pal.lame2 = Materiaux.decor(Color(0.52, 0.40, 0.30), opt)
	pal.pieu = Materiaux.decor(Color(0.44, 0.31, 0.22), opt)
	return pal


## Les entrepôts rouges (devanture.py `entrepot_rouge`) : portes ouvertes ou fermées, en alternance.
static func _entrepots(c) -> void:
	var pal := _palette_port(c)
	var k := 0
	for x: float in ENTREPOTS:
		var g: StaticBody3D = c._groupe("Entrepot%d" % k, Vector3(x, 0, Z_ENTREPOTS), 180.0)
		Village._poser_modele(c, g, "res://modeles/rue/entrepot_rouge_%s.glb" % ("b" if k == 1 else "a"), pal)
		c._collision(g, Vector3(7.4, 6.0, 9.5), Vector3(0, 3.0, 0))
		k += 1


## Malles et valises aux pieds des voyageurs, tas de sacs, charrette dans la cour (ép. 3 04:52, 26 15:10).
static func _bagages(c, g: StaticBody3D) -> void:
	var cuirs := []
	for t in [Color(0.50, 0.28, 0.18), Color(0.30, 0.36, 0.28), Color(0.62, 0.46, 0.24), Color(0.36, 0.22, 0.20)]:
		cuirs.append(Materiaux.decor(t, {force_pinceau = 0.2, taille_pinceau = 0.3, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.012}))
	var sangle := Village._unie(Color(0.20, 0.15, 0.12))
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	for q: Vector2 in [Vector2(47.6, -29.6), Vector2(48.2, -29.3), Vector2(52.4, -30.2), Vector2(53.0, -30.6), Vector2(48.0, -34.2), Vector2(56.2, -27.6), Vector2(55.0, -27.4), Vector2(45.6, -27.6), Vector2(57.4, -23.0), Vector2(46.8, -40.4)]:
		var t := Vector3(rng.randf_range(0.5, 0.85), rng.randf_range(0.24, 0.45), rng.randf_range(0.28, 0.45))
		var n := Node3D.new()
		n.position = Vector3(q.x, Relief.hauteur(q.x, q.y) + t.y * 0.5 + 0.02, q.y)
		n.rotation_degrees.y = rng.randf_range(-40, 40)
		g.add_child(n)
		c._boite(n, t, Vector3.ZERO, cuirs[rng.randi() % 4])
		for sx: float in [-0.27, 0.27]:
			c._boite(n, Vector3(0.05, t.y + 0.02, t.z + 0.02), Vector3(sx * t.x, 0, 0), sangle, Vector3.ZERO, 0.0)
		c._boite(n, Vector3(0.18, 0.04, 0.05), Vector3(0, t.y * 0.5 + 0.03, 0), sangle, Vector3.ZERO, 0.0)
	var sac := Materiaux.decor(Color(0.76, 0.66, 0.47), {force_pinceau = 0.16, taille_pinceau = 0.4, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.016})
	var balle := _maille_balle()
	for tas: Vector2 in [Vector2(43.6, -22.4), Vector2(59.0, -22.8)]:
		for k in 6:
			var q := tas + Vector2((k % 3 - 1) * 0.72 + (0.36 if k > 2 else 0.0), rng.randf_range(-0.1, 0.1))
			var y := Relief.hauteur(q.x, q.y) + 0.2 + (0.36 if k > 2 else 0.0)
			if k < 5:
				c._mesh(g, balle, sac, Vector3(q.x, y, q.y), Vector3(0, rng.randf_range(-20, 20), 0), Vector3(0.52, 0.4, 0.62))
		c._collision(g, Vector3(2.2, 0.8, 0.7), Vector3(tas.x, Relief.hauteur(tas.x, tas.y) + 0.4, tas.y))
	Village.accessoire(c, g, "charrette", Vector3(35.0, Relief.hauteur(35.0, -22.6), -22.6), 70.0, Vector3(1.4, 1.2, 2.4))


static func _estacade(c, g: StaticBody3D) -> void:
	var n := Node3D.new()
	n.position = Vector3(ESTACADE_X, HAUT_QUAI, Z_CRETE)
	n.rotation_degrees.y = 180.0
	g.add_child(n)
	Village._poser_modele(c, n, "res://modeles/rue/estacade.glb", _palette_port(c))
	# Le tablier commence un peu en retrait de la crête, au même niveau qu'elle.
	c._collision(g, Vector3(ESTACADE_LARGEUR, 0.3, ESTACADE_LONGUEUR + 0.5), Vector3(ESTACADE_X, HAUT_QUAI - 0.15, Z_CRETE - ESTACADE_LONGUEUR * 0.5 + 0.25))
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			c._collision(g, Vector3(0.3, 3.0, 0.3), Vector3(ESTACADE_X + sx * 3.3, HAUT_QUAI + 1.5, Z_CRETE - 6.4 - k * 3.5))
	for q: Vector2 in [Vector2(52.4, -35.2), Vector2(52.9, -35.9), Vector2(47.2, -37.0), Vector2(47.0, -38.0)]:
		Village.accessoire(c, g, "tonneau", Vector3(q.x, HAUT_QUAI, q.y), q.x * 40.0, Vector3(0.7, 1.0, 0.7))
	for q: Vector2 in [Vector2(52.6, -38.4), Vector2(52.0, -39.3)]:
		Village.accessoire(c, g, "caisse", Vector3(q.x, HAUT_QUAI, q.y), q.y * 20.0, Vector3(0.7, 0.6, 0.6))


## Le grand vapeur blanc amarré, sa passerelle et son nom sur les tambours. (Le vapeur du lointain reste celui de BateauVapeur.)
static func _vapeur(c) -> void:
	var g: StaticBody3D = c._groupe("VapeurAQuai", VAPEUR, 0.0)
	var opt := {force_pinceau = 0.10, taille_pinceau = 0.6, teinte_ombre = Color(0.80, 0.78, 0.82), ligne = 0.016, assombrir_pied = 0.0}
	var fin := func(col: Color) -> ShaderMaterial: return Materiaux.decor(col, {ligne = 0.0, force_pinceau = 0.06, teinte_ombre = Color(0.80, 0.78, 0.82), assombrir_pied = 0.0})
	var pal := {
		blanc = Materiaux.decor(Color(0.93, 0.91, 0.84), opt), coque = Materiaux.decor(Color(0.90, 0.88, 0.82), opt), coton = Materiaux.decor(Color(0.82, 0.74, 0.58), opt),
		bois = Materiaux.decor(Color(0.52, 0.34, 0.22), opt), pont = Materiaux.decor(Color(0.55, 0.26, 0.20), opt), porte = Materiaux.decor(Color(0.60, 0.42, 0.28), opt),
		noir = Materiaux.decor(Color(0.16, 0.15, 0.17), opt), roue = Materiaux.decor(Color(0.62, 0.18, 0.15), opt), lame = Materiaux.decor(Color(0.72, 0.62, 0.48), opt),
		moulure = fin.call(Color(0.62, 0.30, 0.22)), "trait" = fin.call(Color(0.55, 0.54, 0.56)), cadre = fin.call(Color(0.80, 0.77, 0.70)),
		fenetre = fin.call(Color(0.30, 0.40, 0.48)), salle = fin.call(Color(0.20, 0.14, 0.12)), cable = fin.call(Color(0.24, 0.20, 0.20)),
		dore = fin.call(Color(0.90, 0.70, 0.22)), drapeau_bleu = fin.call(Color(0.20, 0.30, 0.58)), drapeau_rouge = fin.call(Color(0.75, 0.20, 0.18)),
	}
	Village._poser_modele(c, g, "res://modeles/rue/vapeur.glb", pal)
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = Vector3(-3.2, 2.35, s * 5.02)
		n.rotation_degrees.y = 0.0 if s > 0 else 180.0
		g.add_child(n)
		Village._texte(n, "THE MISSISSIPPI", Vector3.ZERO, 5.0, Color(0.16, 0.14, 0.18))
	# La passerelle, du pont principal au bout de l'estacade.
	var z_bord := Z_CRETE - 0.6
	var p := Node3D.new()
	p.position = Vector3(PASSERELLE_X, 1.6, VAPEUR.z + 3.9)
	p.scale.z = (z_bord + 0.6 - (VAPEUR.z + 3.9)) / 8.6
	c.add_child(p)
	Village._poser_modele(c, p, "res://modeles/rue/passerelle.glb", pal)
	var mat_haut := Vector3(PASSERELLE_X - 1.6, 8.6, VAPEUR.z + 3.6)
	c._tige(c, Vector3(mat_haut.x, 1.4, mat_haut.z), mat_haut, 0.13, 0.09, pal.blanc)
	for z: float in [Z_CRETE - 1.0, (Z_CRETE + VAPEUR.z + 3.9) * 0.5]:
		for dx: float in [-0.95, 0.95]:
			c._tige(c, mat_haut, Vector3(PASSERELLE_X + dx, 1.75, z), 0.025, 0.025, pal.cable)


## Île Jackson (ép. 14 à 16) : une masse d'arbres compacte, l'herbe qui descend à une étroite bande de terre brune, un sommet herbeux
## à l'arbre fourchu isolé, le camp à toile grise dans une clairière, une grotte de gros blocs ronds. On y va en radeau (radeau.gd).
const SOMMET := Vector2(-13.0, -3.0)   # repère de l'île
const CLAIRIERE := Vector2(5.0, 1.0)
const CRIQUE_X := 13.0


## 1 au coeur de l'île, 0 au bord de l'eau, négatif au large.
static func _dedans(x: float, z: float) -> float:
	return 1.0 - pow(x / ILE_RAYON.x, 2.0) - pow(z / ILE_RAYON.y, 2.0) + sin(x * 0.55) * 0.025 + sin(z * 0.8 + x * 0.23) * 0.025


static func _sol_ile(x: float, z: float) -> float:
	var e := _dedans(x, z)
	if e <= 0.0:
		return maxf(-0.6, e * 6.0)
	var dune := 5.0 * exp(-pow(pow((x - SOMMET.x) / 11.5, 2.0) + pow((z - SOMMET.y) / 9.0, 2.0), 2.0)) * smoothstep(0.0, 0.4, e)
	return minf(e * 2.4, 0.45) + dune


## Altitude du sol de l'île au point du monde (0 ailleurs).
static func hauteur_ile(x: float, z: float) -> float:
	var lx := x - ILE.x
	var lz := z - ILE.y
	if absf(lx) > ILE_RAYON.x + 1.0 or absf(lz) > ILE_RAYON.y + 1.0:
		return 0.0
	return maxf(_sol_ile(lx, lz), 0.0)


## Point du monde où l'on met pied à terre.
static func crique() -> Vector3:
	var z := ILE_RAYON.y * 0.74
	return Vector3(ILE.x + CRIQUE_X, _sol_ile(CRIQUE_X, z), ILE.y + z)


static func _rive_ouverte(p: Vector2) -> bool:  # la pente d'herbe qui descend à l'eau, devant le camp (ép. 16)
	return p.x > CRIQUE_X - 7.0 and p.x < CRIQUE_X + 5.0 and p.y > 8.0


static func _libre_ile(p: Vector2) -> bool:  # ni arbre ni buisson : la clairière, le sommet, l'arrivée
	return not _rive_ouverte(p) and p.distance_to(CLAIRIERE) > 7.0 and p.distance_to(SOMMET) > 10.5 and not (absf(p.x - CRIQUE_X) < 3.6 and p.y > 3.0) \
			and p.distance_to(CLAIRIERE + Vector2(-1.0, -10.0)) > 3.4 and Geometry2D.get_closest_point_to_segment(p, Vector2(CRIQUE_X, 13.0), CLAIRIERE).distance_to(p) > 2.0


static func _ile(c) -> void:
	var g: StaticBody3D = c._groupe("IleJackson", Vector3(ILE.x, 0, ILE.y), 0.0)
	var terre := Materiaux.decor(Color(0.55, 0.41, 0.28), {ligne = 0.0, force_pinceau = 0.25, taille_pinceau = 0.6, force_taches = 0.2, teinte_ombre = c.OMBRE_CHAUDE})
	var pas := 1.0
	for bande: bool in [false, true]:  # l'herbe, puis la bande de terre brune du rivage
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x := -ILE_RAYON.x - 2.0
		while x < ILE_RAYON.x + 2.0:
			var z := -ILE_RAYON.y - 2.0
			while z < ILE_RAYON.y + 2.0:
				var e := _dedans(x + pas * 0.5, z + pas * 0.5)
				if e > -0.1 and (e < 0.13) == bande:
					var a := Vector3(x, _sol_ile(x, z), z)
					var b := Vector3(x + pas, _sol_ile(x + pas, z), z)
					var d := Vector3(x, _sol_ile(x, z + pas), z + pas)
					var f := Vector3(x + pas, _sol_ile(x + pas, z + pas), z + pas)
					for p: Vector3 in [a, b, d, b, f, d]:
						st.set_normal(Vector3(_sol_ile(p.x - 0.5, p.z) - _sol_ile(p.x + 0.5, p.z), 1.0, _sol_ile(p.x, p.z - 0.5) - _sol_ile(p.x, p.z + 0.5)).normalized())
						st.add_vertex(p)
				z += pas
			x += pas
		var mesh := st.commit()
		c._mesh(g, mesh, terre if bande else c.m.herbe, Vector3.ZERO)
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_trimesh_shape()
		g.add_child(cs)
	var au := func(x: float, z: float, y := 0.0) -> Vector3: return Vector3(x, _sol_ile(x, z) + y, z)
	# Le bord de l'eau arrête Tom (mur invisible que la caméra traverse).
	var murs := StaticBody3D.new()
	murs.name = "MursDeLIle"
	murs.collision_layer = 8
	murs.collision_mask = 0
	g.add_child(murs)
	for k in 64:
		var a := Vector2(cos(TAU * k / 64.0), sin(TAU * k / 64.0)) * ILE_RAYON * 0.965
		var b := Vector2(cos(TAU * (k + 1) / 64.0), sin(TAU * (k + 1) / 64.0)) * ILE_RAYON * 0.965
		var m := (a + b) * 0.5
		c._collision(murs, Vector3(a.distance_to(b) + 0.2, 6.0, 0.4), Vector3(m.x, 3.0, m.y), Vector3(0, rad_to_deg(-(b - a).angle()), 0))
	Abords.au_soleil(c, true)
	# La masse des arbres : serrés, de toutes tailles, et des buissons jusqu'au ras de l'eau.
	var ga: StaticBody3D = c._groupe("IleArbres", Vector3.ZERO, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var n := 1300
	var z := -ILE_RAYON.y + 2.0
	while z < ILE_RAYON.y - 1.0:
		var x := -ILE_RAYON.x + 2.0 + rng.randf_range(0.0, 2.0)
		while x < ILE_RAYON.x - 1.0:
			var p := Vector2(x + rng.randf_range(-1.2, 1.2), z + rng.randf_range(-1.0, 1.0))
			if _dedans(p.x, p.y) > 0.16 and _libre_ile(p):
				c._arbre(ga, Vector3(ILE.x, 0, ILE.y) + au.call(p.x, p.y, -0.15), rng.randf_range(0.8, 1.25), n)
				n += 1
			x += 4.6
		z += 3.9
	for k in 120:
		var a := TAU * k / 120.0
		var p := Vector2(cos(a), sin(a)) * ILE_RAYON * rng.randf_range(0.84, 0.93)
		if _libre_ile(p):
			c._buisson(g, au.call(p.x, p.y, -0.1), rng.randf_range(0.8, 1.5))
	for k in 150:  # de grands buissons au bord : de la rive d'en face on ne voit ni les troncs ni le camp (ép. 15)
		var a := TAU * k / 150.0
		var p := Vector2(cos(a), sin(a)) * ILE_RAYON * rng.randf_range(0.74, 0.88)
		if not (absf(p.x - CRIQUE_X) < 3.6 and p.y > 3.0):
			c._buisson(g, au.call(p.x, p.y, -0.2), rng.randf_range(1.7, 2.6))
	for k in 70:
		var a := TAU * k / 70.0
		var p := Vector2(cos(a), sin(a)) * ILE_RAYON * rng.randf_range(0.68, 0.82)
		if not _rive_ouverte(p) and _libre_ile(p):
			c._arbre(ga, Vector3(ILE.x, 0, ILE.y) + au.call(p.x, p.y, -1.2), rng.randf_range(0.55, 0.75), n)
			n += 1
	for q: Array in [[-3.6, -12.4], [1.8, -12.0], [-4.2, -8.8], [3.0, -9.4], [-6.0, -11.0]]:  # la grotte est à demi cachée
		c._buisson(g, au.call(CLAIRIERE.x + q[0], CLAIRIERE.y + q[1], -0.2), rng.randf_range(1.1, 1.7))
	var fleurs: Array = []
	for k in 260:  # fleurs de la clairière et de la pente
		var p := CLAIRIERE + Vector2(rng.randfn(3.0, 4.0), rng.randfn(5.0, 3.5))
		if _dedans(p.x, p.y) > 0.15:
			fleurs.append([au.call(p.x, p.y, rng.randf_range(0.1, 0.28)), Vector3.UP, rng.randf_range(0.05, 0.08), rng.randf(), rng.randf()])
	c._cartes(g, fleurs, c.m.fleur_blanche)
	# Les cordes pendues aux grosses branches, au bord de la clairière (ép. 15).
	var corde := Village._unie(Color(0.72, 0.60, 0.38))
	for q: Vector2 in [Vector2(6.8, -3.5), Vector2(8.2, -0.8)]:
		var p: Vector2 = CLAIRIERE + q
		var pied: Vector3 = au.call(p.x, p.y)
		c._tige(g, pied + Vector3(0, 0.9, 0), pied + Vector3(0.05, 5.0, 0), 0.035, 0.035, corde)
		c._mesh(g, c._sphere(0.11, 8, 6), corde, pied + Vector3(0, 0.9, 0))
		c._tige(g, pied + Vector3(1.8, -0.1, -0.6), pied + Vector3(0.05, 5.0, 0), 0.22, 0.1, Village.mats_accessoires().poteau)
	# Le sommet : un seul arbre fourchu, d'où l'on voit le village.
	c._arbre(ga, Vector3(ILE.x, 0, ILE.y) + au.call(SOMMET.x, SOMMET.y, -0.1), 0.78, 1301)
	var herbes: Array = []
	for k in 260:
		var p := SOMMET + Vector2(rng.randfn(0.0, 4.5), rng.randfn(0.0, 3.5))
		herbes.append([au.call(p.x, p.y, -0.03), Vector3.UP, rng.randf_range(0.2, 0.5), rng.randf(), rng.randf()])
	_camp(c, g, au)
	# La grotte de gros blocs ronds, sous les arbres, au fond de la clairière.
	var grotte := Node3D.new()
	grotte.position = au.call(CLAIRIERE.x - 1.0, CLAIRIERE.y - 10.0, -0.15)
	grotte.scale = Vector3.ONE * 1.35
	grotte.rotation_degrees.y = 8.0
	g.add_child(grotte)
	_caverne(c, grotte, Vector3.ZERO)
	# Deux grands troncs tombés dans l'eau, les racines à l'air.
	var bois: ShaderMaterial = Village.mats_accessoires().poteau
	for q: Array in [[Vector2(-9.0, 13.0), Vector2(-14.0, 20.5)], [Vector2(22.0, 8.0), Vector2(30.0, 13.5)], [Vector2(-15.0, 13.0), Vector2(-9.5, 20.0)], [Vector2(21.0, 12.0), Vector2(29.0, 8.0)], [Vector2(-7.0, 14.0), Vector2(-10.0, 21.0)]]:
		var a: Vector3 = au.call(q[0].x, q[0].y, 0.45)
		var b := Vector3(q[1].x, 0.0, q[1].y)
		c._tige(g, a, b, 0.55, 0.3, bois)
		for k in 6:
			var t := TAU * k / 6.0
			c._tige(g, a, a + (a - b).normalized() * 0.7 + Vector3(cos(t) * 0.5, sin(t) * 0.8, cos(t) * 0.5), 0.18, 0.04, bois)
		c._tige(g, a.lerp(b, 0.6), a.lerp(b, 0.7) + Vector3(0.6, 1.1, 0.4), 0.16, 0.04, bois)
	Village.accessoire(c, g, "radeau", Vector3(CRIQUE_X + 2.4, 0.10, ILE_RAYON.y * 0.95), 20.0, Vector3.ZERO, 1.15)
	for k in 30:
		var a := TAU * rng.randf()
		var p := Vector2(cos(a), sin(a)) * ILE_RAYON * rng.randf_range(0.95, 0.99)
		if absf(p.x - CRIQUE_X) > 3.0:
			Abords.rocher(c, g, Vector3(p.x, -0.05, p.y), rng.randf_range(0.12, 0.45), 60 + k, Village.mats_accessoires().pierre)
	var massette := Materiaux.decor(Color(0.42, 0.27, 0.16), {ligne = 0.0})
	for q: Vector2 in [Vector2(-22.0, 11.0), Vector2(-3.0, 16.5), Vector2(19.0, 12.5), Vector2(27.0, 6.0)]:
		for k in 44:
			var p: Vector2 = q + Vector2(rng.randfn(0.0, 0.8), rng.randfn(0.0, 0.35))
			herbes.append([Vector3(p.x, -0.05, p.y), Vector3.UP, rng.randf_range(0.7, 1.4), rng.randf(), rng.randf()])
		for k in 5:
			var p: Vector2 = q + Vector2(rng.randfn(0.0, 0.6), rng.randfn(0.0, 0.25))
			var h := rng.randf_range(1.1, 1.6)
			c._cylindre(g, 0.035, 0.035, 0.2, Vector3(p.x, h, p.y), massette)
			c._cylindre(g, 0.012, 0.016, h, Vector3(p.x, h * 0.5, p.y), c.m.tige_verte)
	for k in 500:  # l'herbe de la clairière et des sous-bois
		var p := Vector2(rng.randf_range(-ILE_RAYON.x, ILE_RAYON.x), rng.randf_range(-ILE_RAYON.y, ILE_RAYON.y))
		if _dedans(p.x, p.y) > 0.15:
			herbes.append([au.call(p.x, p.y, -0.03), Vector3.UP, rng.randf_range(0.2, 0.55), rng.randf(), rng.randf()])
	c._cartes(g, herbes, c.m.herbe_pre)
	Abords.au_soleil(c, false)


## Le camp dans la clairière (ép. 14 04:37, vignette ép. 13) : toile grise tendue, linge sur une branche, marmite pendue
## à une barre posée sur deux fourches.
static func _camp(c, g: Node3D, au: Callable) -> void:
	var toile := Materiaux.decor(Color(0.58, 0.57, 0.58), {ligne = 0.016, force_pinceau = 0.25, taille_pinceau = 0.5, force_taches = 0.18, teinte_ombre = Color(0.70, 0.68, 0.76)})
	var bois: ShaderMaterial = Village.mats_accessoires().poteau
	var noir := Village._unie(Color(0.17, 0.16, 0.16))
	var t := Node3D.new()
	t.position = au.call(CLAIRIERE.x - 4.5, CLAIRIERE.y - 1.0)
	t.rotation_degrees.y = 28.0
	g.add_child(t)
	var profil := func(i: int, k: int) -> Vector3:  # i : d'un bord au sol à l'autre ; k : de l'avant au fond
		var u := i / 12.0 * 2.0 - 1.0
		var v := k / 8.0
		var haut := 2.05 - 0.18 * sin(PI * v) - 0.35 * v
		return Vector3(u * 1.45 + sin(k * 2.1) * 0.05, haut * (1.0 - pow(absf(u), 1.25)) + sin(i * 2.3 + k * 1.7) * 0.05, 1.3 - v * 2.7)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 12:
		for k in 8:
			var q := [profil.call(i, k), profil.call(i + 1, k), profil.call(i + 1, k + 1), profil.call(i, k + 1)]
			for j: int in [0, 1, 2, 0, 2, 3, 2, 1, 0, 3, 2, 0]:  # les deux faces
				st.add_vertex(q[j])
	st.generate_normals()
	c._mesh(t, st.commit(), toile, Vector3.ZERO)
	var ombre := Village._unie(Color(0.16, 0.15, 0.20))
	var fond := SurfaceTool.new()
	fond.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		for p: Vector3 in [profil.call(i, 7), profil.call(i + 1, 7), Vector3(0, 0, -1.05), profil.call(i + 1, 7), profil.call(i, 7), Vector3(0, 0, -1.05)]:
			fond.add_vertex(p)
	fond.generate_normals()
	c._mesh(t, fond.commit(), ombre, Vector3.ZERO)
	c._mesh(t, c._sphere(0.34, 10, 6), Village._unie(Color(0.55, 0.40, 0.26)), Vector3(-0.3, 0.24, -0.4), Vector3.ZERO, Vector3(1.2, 0.75, 1.0))
	c._tige(t, Vector3(0, 0, 1.5), Vector3(0, 2.15, 1.35), 0.07, 0.05, bois)
	c._tige(t, Vector3(0, 2.1, 1.6), Vector3(0.1, 1.65, -1.7), 0.06, 0.05, bois)
	var feu := Node3D.new()
	feu.position = au.call(CLAIRIERE.x + 0.6, CLAIRIERE.y + 0.8)
	g.add_child(feu)
	for k in 8:
		var a := TAU * k / 8.0
		Abords.rocher(c, feu, Vector3(cos(a) * 0.55, 0, sin(a) * 0.55), 0.13, 40 + k, Village.mats_accessoires().pierre)
	var braise := Materiaux.decor(Color(0.98, 0.52, 0.16), {ligne = 0.0, seuil = -0.9})
	for k in 6:
		var a := TAU * k / 6.0
		c._cylindre(feu, 0.045, 0.045, 0.6, Vector3(cos(a) * 0.17, 0.08, sin(a) * 0.17), noir, Vector3(0, rad_to_deg(-a), 72))
		c._cylindre(feu, 0.0, 0.1, 0.38, Vector3(cos(a) * 0.12, 0.24, sin(a) * 0.12), braise, Vector3(8.0 * sin(a), 0, -8.0 * cos(a)))
	for s: float in [-1.0, 1.0]:  # les deux fourches
		c._tige(feu, Vector3(s * 0.75, 0, 0), Vector3(s * 0.75, 0.8, 0), 0.05, 0.04, bois)
		for dz: float in [-0.12, 0.12]:
			c._tige(feu, Vector3(s * 0.75, 0.78, 0), Vector3(s * 0.75, 0.98, dz), 0.03, 0.02, bois)
	c._tige(feu, Vector3(-0.95, 0.84, 0), Vector3(0.95, 0.84, 0), 0.03, 0.03, bois)
	c._tige(feu, Vector3(0, 0.84, 0), Vector3(0, 0.62, 0), 0.01, 0.01, noir)
	c._mesh(feu, c._sphere(0.22, 12, 6), noir, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	c._cylindre(feu, 0.23, 0.22, 0.04, Vector3(0, 0.62, 0), noir)
	# Le linge sur une branche.
	var l: Vector3 = au.call(CLAIRIERE.x + 4.8, CLAIRIERE.y - 1.5)
	c._tige(g, l + Vector3(0, 0, -0.9), l + Vector3(0, 1.7, -0.9), 0.06, 0.04, bois)
	c._tige(g, l + Vector3(0, 0, 0.9), l + Vector3(0, 1.7, 0.9), 0.06, 0.04, bois)
	c._tige(g, l + Vector3(0, 1.65, -1.0), l + Vector3(0, 1.65, 1.0), 0.03, 0.025, bois)
	for q: Array in [[-0.45, Color(0.60, 0.74, 0.55), 0.7], [0.35, Color(0.24, 0.32, 0.30), 0.6]]:
		c._boite(g, Vector3(0.04, q[2], 0.5), l + Vector3(0, 1.62 - q[2] * 0.5, q[0]), Village._unie(q[1]))
	for q: Array in [[Vector2(-0.8, 3.0), 20.0], [Vector2(3.4, 2.2), -40.0]]:  # troncs pour s'asseoir
		var p: Vector2 = CLAIRIERE + q[0]
		c._cylindre(g, 0.26, 0.26, 1.7, au.call(p.x, p.y, 0.2), bois, Vector3(0, q[1], 90))
	Village.accessoire(c, g, "caisse", au.call(CLAIRIERE.x - 0.8, CLAIRIERE.y - 4.0), 20.0)


## Amas de rochers taillés, moussus sur le dessus, autour d'une ouverture sombre tournée vers Saint-Petersburg (+z).
static func _caverne(c, g: Node3D, o: Vector3) -> void:  # de gros blocs ronds empilés autour d'une ouverture sombre (ép. 14)
	var opt := {force_pinceau = 0.3, taille_pinceau = 0.8, force_taches = 0.22, teinte_ombre = Color(0.68, 0.66, 0.72), ligne = 0.02}
	var roc := [Materiaux.decor(Color(0.66, 0.62, 0.53), opt), Materiaux.decor(Color(0.56, 0.53, 0.47), opt), Materiaux.decor(Color(0.61, 0.55, 0.46), opt)]
	var mousse := Materiaux.decor(Color(0.42, 0.54, 0.24), {ligne = 0.0, force_pinceau = 0.3, taille_pinceau = 0.3, force_taches = 0.3})
	var noir := Village._unie(Color(0.07, 0.06, 0.08))
	c._mesh(g, c._sphere(1.0, 24, 12), noir, o + Vector3(0, 0.05, 0.7), Vector3.ZERO, Vector3(1.1, 1.5, 0.55))
	var rng := RandomNumberGenerator.new()
	rng.seed = 931
	var i := 0
	# [x, y, z, rayon] : les montants, le linteau, puis la masse derrière.
	for r: Array in [[-1.6, 0.35, 0.95, 0.8], [1.65, 0.3, 0.95, 0.75], [-1.3, 1.3, 0.85, 0.62], [1.35, 1.2, 0.85, 0.66], [-0.55, 1.9, 0.8, 0.68], [0.7, 1.85, 0.75, 0.74],
			[-2.8, 0.4, 0.3, 1.05], [2.9, 0.4, 0.2, 1.15], [-2.0, 1.4, -0.4, 1.2], [2.1, 1.35, -0.5, 1.25], [0.0, 1.7, -0.8, 1.6], [0.1, 0.5, -1.6, 2.0],
			[-3.7, 0.2, 0.9, 0.55], [3.9, 0.15, 0.85, 0.65], [-2.2, 0.15, 1.7, 0.4], [2.5, 0.12, 1.8, 0.34]]:
		var p: Vector3 = o + Vector3(r[0], r[1], r[2])
		var t: Vector3 = Vector3(rng.randf_range(0.95, 1.2), rng.randf_range(0.72, 0.9), rng.randf_range(0.85, 1.05)) * float(r[3])
		var tour := Vector3(rng.randf_range(-14, 14), rng.randf() * 360.0, rng.randf_range(-14, 14))
		c._mesh(g, c._sphere(1.0, 11, 7), roc[i % 3], p, tour, t)
		if r[3] > 0.5:
			c._collision(g, Vector3(t.x * 1.6, t.y * 1.7, t.z * 1.6), p)
		if r[1] > 1.2:
			c._mesh(g, c._sphere(1.0, 10, 5), mousse, p + Vector3(0, t.y * 0.82, -0.05), Vector3(4, i * 40.0, 3), Vector3(t.x * 0.6, t.y * 0.24, t.z * 0.6))
		i += 1
	Abords.grimpant(c, g, [o + Vector3(-2.2, 1.9, 0.9), o + Vector3(-0.9, 2.45, 1.05), o + Vector3(0.9, 2.5, 1.0), o + Vector3(2.2, 2.0, 0.9)], Vector3(0, 0.5, 1).normalized(), 0.2, 905, null, 16.0)


