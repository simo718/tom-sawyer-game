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
## Entrepôt derrière le quai.
const ENTREPOT := Vector2(56.0, -17.5)
## L'île Jackson : centre et demi-axes (x, z).
const ILE := Vector2(-58.0, -74.0)
const ILE_RAYON := Vector2(36.0, 11.5)


static func construire(c) -> void:
	_quai(c)
	_entrepot(c)
	_ile(c)


## Ouverture du mur invisible de la rive : le ponton doit rester accessible.
static func ouverture_mur() -> Vector2:
	return Vector2(PONTON_X - PONTON_LARGEUR * 0.5 - 0.5, PONTON_X + PONTON_LARGEUR * 0.5 + 0.5)


## Altitude du terre-plein (0 ailleurs). Lue par Relief.hauteur().
static func hauteur_quai(x: float, z: float) -> float:
	if x <= QUAI_X0 or x >= QUAI_X1 or z >= Z_TERRE.y or z <= Z_PIED:
		return 0.0
	var bouts := smoothstep(QUAI_X0, QUAI_X0 + 5.0, x) * (1.0 - smoothstep(QUAI_X1 - 5.0, QUAI_X1, x))
	var pente := 1.0 - smoothstep(Z_TERRE.x, Z_TERRE.y, z)
	if z < Z_CRETE:
		pente = clampf((z - Z_PIED) / (Z_CRETE - Z_PIED), 0.0, 1.0)
	return HAUT_QUAI * bouts * pente


static func _quai(c) -> void:
	var g: StaticBody3D = c._groupe("Debarcadere", Vector3.ZERO, 0.0)
	_terre_plein(c, g)
	_ponton(c, g)
	_marchandises(c, g)
	_lanterne(c, g, Vector2(PONTON_X + PONTON_LARGEUR * 0.5 + 1.0, Z_CRETE + 0.9))
	_lanterne(c, g, Vector2(QUAI_X0 + 7.0, Z_CRETE + 0.9))
	_barque(c, g, Vector3(PONTON_X - PONTON_LARGEUR * 0.5 - 1.1, 0.0, Z_CRETE - 9.5))
	_radeau(c, g, Vector3(PONTON_X + PONTON_LARGEUR * 0.5 + 2.4, 0.0, Z_CRETE - 7.5))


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
	_nappe(c, g, [Z_CRETE, -27.0, -26.0, Z_TERRE.x, Z_PAVE], c.m.pierres)
	_nappe(c, g, [Z_PAVE, -24.25, -24.0, -23.4, -22.8, -22.2, Z_TERRE.y - 0.05], c.m.herbe, 0.012)
	# Les chemins de terre qui montent sur le quai.
	Relief.route(c, g, [Vector2(38.6, -13.0), Vector2(39.6, -17.0), Vector2(PONTON_X, -21.5), Vector2(PONTON_X, -25.0)], 3.0, true)
	Relief.route(c, g, [Vector2(56.0, -21.0), Vector2(55.6, -23.0), Vector2(55.0, -24.9)], 3.2, false, 0.06)
	var libre := func(p: Vector2) -> bool:
		return absf(p.x - PONTON_X) > 2.0 and absf(p.x - 55.6) > 2.2 and p.y > Z_PAVE - 0.25
	Abords.herbe_au_pied(c, "PrairieQuai1", [Vector2(QUAI_X0 + 1.0, Z_PAVE + 0.1), Vector2(QUAI_X1 - 1.0, Z_PAVE + 0.1)], 0.28, 920, libre, 7.0)
	Abords.prairie(c, "PrairieQuai2", Rect2(QUAI_X0 + 1.0, -24.2, QUAI_X1 - QUAI_X0 - 2.0, 4.0), 60, 921, libre, 0.15)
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
	for seg in [Vector2(QUAI_X0, o.x + 0.4), Vector2(o.y - 0.4, QUAI_X1)]:
		c._collision(murs, Vector3(seg.y - seg.x, 6.0, 0.4), Vector3((seg.x + seg.y) * 0.5, 3.0, Z_CRETE - 0.1))
	for s in [-1.0, 1.0]:
		c._collision(murs, Vector3(0.2, 6.0, PONTON_LONGUEUR + 2.0), Vector3(PONTON_X + s * (PONTON_LARGEUR * 0.5 - 0.02), 3.0, Z_CRETE - PONTON_LONGUEUR * 0.5 - 1.0))
	c._collision(murs, Vector3(PONTON_LARGEUR, 6.0, 0.2), Vector3(PONTON_X, 3.0, Z_CRETE - PONTON_LONGUEUR - 1.4))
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
		if x < o.x + 0.25 or x > o.y - 0.25:
			c._mesh(g, bloc, mats[rng.randi() % 3], Vector3(x, hauteur_quai(x, Z_CRETE) + 0.02, Z_CRETE + rng.randf_range(-0.08, 0.08)),
				Vector3(0, rng.randf_range(-14, 14), rng.randf_range(-4, 4)), Vector3(r, 0.10 + r * 0.28, 0.17 + r * 0.35))
		x += r * 0.95
	for i in 34:
		var r := rng.randf_range(0.2, 0.75)
		c._mesh(g, bloc, mats[rng.randi() % 3], Vector3(rng.randf_range(QUAI_X0, QUAI_X1), 0.0, Z_PIED + rng.randf_range(-0.3, 0.5)),
			Vector3(rng.randf_range(-10, 10), rng.randf_range(0, 180), 0), Vector3(r * 1.2, r * 0.6, r * 0.9))


## La passerelle blanche de la série, posée sur le talus, puis le ponton de bois.
static func _ponton(c, g: StaticBody3D) -> void:
	var planches: ShaderMaterial = c.m.plancher
	var bois: ShaderMaterial = Materiaux.decor(Color(0.60, 0.45, 0.32), {motif = 2, pas_motif = 0.18, force_motif = 0.35, force_pinceau = 0.16, teinte_ombre = c.OMBRE_CHAUDE})
	var blanc := Materiaux.decor(Color(0.93, 0.91, 0.84), {force_pinceau = 0.05, teinte_ombre = Color(0.74, 0.73, 0.80), assombrir_pied = 0.0})
	var sombre := Village._unie(Color(0.30, 0.27, 0.27))
	var x0 := PONTON_X
	var haut := HAUT_QUAI + 0.04
	var z0 := Z_CRETE + 0.35
	var z1 := Z_CRETE - 3.6
	var l_r := Vector2(z0 - z1, haut - HAUT_PONTON).length()
	var angle := -rad_to_deg(atan2(haut - HAUT_PONTON, z0 - z1))  # négatif : le bout côté terre (+z) monte
	var milieu := Vector3(x0, (haut + HAUT_PONTON) * 0.5 - 0.05, (z0 + z1) * 0.5)
	c._boite(g, Vector3(PONTON_LARGEUR - 0.2, 0.1, l_r), milieu, planches, Vector3(angle, 0, 0))
	c._collision(g, Vector3(PONTON_LARGEUR, 0.1, l_r + 0.1), milieu, Vector3(angle, 0, 0))
	for k in 9:  # tasseaux
		var t := (k + 0.5) / 9.0
		c._boite(g, Vector3(PONTON_LARGEUR - 0.3, 0.03, 0.06), Vector3(x0, lerpf(haut, HAUT_PONTON, t) + 0.015, lerpf(z0, z1, t)), bois, Vector3(angle, 0, 0), 0.0)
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
	var lames := [planches]
	for t in [Color(0.72, 0.61, 0.49), Color(0.60, 0.50, 0.41), Color(0.67, 0.58, 0.50)]:
		lames.append(Materiaux.decor(t, {force_pinceau = 0.16, taille_pinceau = 0.5, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.0}))
	c._boite(g, Vector3(PONTON_LARGEUR - 0.3, 0.05, l_p), Vector3(x0, HAUT_PONTON - 0.07, (z_debut + z_fin) * 0.5), bois, Vector3.ZERO, 0.0)
	var nb := int(l_p / 0.29)
	for k in nb:
		c._boite(g, Vector3(PONTON_LARGEUR + rng.randf_range(0.0, 0.16), 0.08, l_p / nb - 0.03), Vector3(x0 + rng.randf_range(-0.04, 0.04), HAUT_PONTON - 0.04, z_debut - (k + 0.5) * l_p / nb),
			lames[rng.randi() % 4], Vector3(0, rng.randf_range(-0.5, 0.5), 0), 0.0)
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
	# Le bout : deux poteaux d'angle, la lisse entre eux, trois pieux et une poutre sous le bord.
	var ze := z_fin + 0.16
	for y in [0.45, 0.86]:
		c._boite(g, Vector3(PONTON_LARGEUR - 0.16, 0.07, 0.06), Vector3(x0, HAUT_PONTON + y, ze), bois, Vector3.ZERO, 0.0)
	for s in [-1.0, 1.0]:
		c._cylindre(g, 0.08, 0.08, 1.0, Vector3(x0 + s * (PONTON_LARGEUR * 0.5 - 0.08), HAUT_PONTON + 0.47, ze), bois)
	c._boite(g, Vector3(PONTON_LARGEUR + 0.3, 0.16, 0.16), Vector3(x0, HAUT_PONTON - 0.17, z_fin + 0.02), bois, Vector3.ZERO, 0.0)
	for dx in [-1.0, 0.0, 1.0]:
		c._cylindre(g, 0.12, 0.14, 1.2, Vector3(x0 + dx * (PONTON_LARGEUR * 0.5 - 0.2), HAUT_PONTON - 0.72, z_fin - 0.04), bois)
	# Bittes d'amarrage, de chaque côté de la passerelle, avec leur corde enroulée.
	var corde := Village._unie(Color(0.72, 0.60, 0.40))
	for dx in [-2.3, 3.4]:
		var y: float = hauteur_quai(x0 + dx, Z_CRETE + 0.5)
		c._cylindre(g, 0.17, 0.14, 0.5, Vector3(x0 + dx, y + 0.25, Z_CRETE + 0.55), sombre)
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


## Balles de coton empilées (grandes, bombées, serrées par des cordes, comme dans la série), caisses, tonneaux, sacs.
static func _marchandises(c, g: StaticBody3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var coton := Materiaux.decor(Color(0.90, 0.84, 0.70), {motif = 2, pas_motif = 0.145, force_motif = 0.14, force_pinceau = 0.14, taille_pinceau = 0.5, teinte_ombre = Color(0.70, 0.66, 0.70), assombrir_pied = 0.0, ligne = 0.02})
	var corde := Village._unie(Color(0.33, 0.26, 0.21))
	var balle := _maille_balle()
	# [x, z, nombre en bas, étages, orientation]
	for t in [[35.2, -26.0, 3, 2, 3.0], [47.6, -26.2, 3, 3, -4.0], [58.2, -26.6, 2, 2, 6.0]]:
		for e in t[3]:
			for k in t[2] - e:
				var q := Vector2(t[0] + (k - (t[2] - e - 1) * 0.5) * 1.52, t[1])
				var y: float = hauteur_quai(q.x, q.y) + 0.5 + e * 0.95
				_balle(c, g, Vector3(q.x, y, q.y), t[4] + rng.randf_range(-8, 8), balle, coton, corde)
	var caisse: ShaderMaterial = Materiaux.decor(Color(0.70, 0.54, 0.36), {motif = 1, pas_motif = 0.2, force_motif = 0.4, teinte_ombre = c.OMBRE_CHAUDE})
	var latte: ShaderMaterial = Materiaux.decor(Color(0.60, 0.44, 0.29), {teinte_ombre = c.OMBRE_CHAUDE})
	for t in [[43.9, -26.7, 0.0, 0.9, 12.0], [44.0, -26.7, 0.9, 0.66, -8.0], [43.0, -26.2, 0.0, 0.7, 30.0]]:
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
	var coque := Village._planches(Color(0.28, 0.40, 0.30), 0.12)
	var clair := Village._unie(Color(0.60, 0.50, 0.36))
	var n := Node3D.new()
	n.position = p + Vector3(0, 0.0, 0)
	n.rotation_degrees.y = 90.0
	g.add_child(n)
	c._mesh(n, c._sphere(1.0, 14, 7), coque, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1.0, 0.38, 2.0))
	c._mesh(n, c._sphere(0.82, 12, 6), clair, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(0.85, 0.2, 1.72))
	for dz in [-0.6, 0.5]:
		c._boite(n, Vector3(1.4, 0.07, 0.22), Vector3(0, 0.3, dz), clair, Vector3.ZERO, 0.0)
	c._tige(n, Vector3(0.7, 0.35, 0.3), Vector3(1.6, 0.75, 0.9), 0.03, 0.03, clair)


static func _radeau(c, g: Node3D, p: Vector3) -> void:
	var tronc: ShaderMaterial = c.m.tronc
	var corde := Village._unie(Color(0.48, 0.40, 0.28))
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


## L'entrepôt (modèle Blender, devanture.py `entrepot`) : sa grande porte (+x du modèle) regarde le fleuve.
static func _entrepot(c) -> void:
	var g: StaticBody3D = c._groupe("Entrepot", Vector3(ENTREPOT.x, 0, ENTREPOT.y), 90.0)
	var pal: Dictionary = Village.palette_maison(c, Color(0.60, 0.44, 0.31), Color(0.46, 0.37, 0.31), Color(0.80, 0.71, 0.54))
	Village._poser_modele(c, g, "res://modeles/rue/entrepot.glb", pal)
	c._collision(g, Vector3(7.0, 6.0, 11.0), Vector3(0, 3.0, 0))
	c._collision(g, Vector3(1.0, 0.5, 3.2), Vector3(4.0, 0.1, 0))


## Île Jackson : île boisée au milieu du fleuve, plage, feu de camp avec marmite.
static func _ile(c) -> void:
	var g: StaticBody3D = c._groupe("IleJackson", Vector3(ILE.x, 0, ILE.y), 0.0)
	var sable: ShaderMaterial = c.m.sable
	var herbe: ShaderMaterial = c.m.herbe
	var tronc: ShaderMaterial = c.m.tronc
	# Banc de sable, puis dessus la butte d'herbe plus petite (légèrement décalée).
	c._mesh(g, c._sphere(1.0, 24, 6), sable, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3(ILE_RAYON.x, 0.85, ILE_RAYON.y))
	c._mesh(g, c._sphere(1.0, 24, 6), herbe, Vector3(-1.0, -0.25, -0.6), Vector3.ZERO, Vector3(ILE_RAYON.x * 0.8, 0.75, ILE_RAYON.y * 0.72))
	# Arbres serrés (saules et érables) sur la butte, groupés autour du camp.
	var ga: StaticBody3D = c._groupe("IleArbres", Vector3.ZERO, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var pris: Array[Vector2] = []
	var essais := 0
	while pris.size() < 9 and essais < 200:
		essais += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.72
		var q := Vector2(cos(a) * ILE_RAYON.x * r - 1.0, sin(a) * ILE_RAYON.y * r - 0.6)
		if q.distance_to(Vector2(3.0, 5.0)) < 5.5 or q.distance_to(Vector2(-15.0, 3.0)) < 6.0:
			continue
		var proche := false
		for p in pris:
			if p.distance_to(q) < 3.8:
				proche = true
		if proche:
			continue
		pris.append(q)
	for i in pris.size():
		var q: Vector2 = pris[i]
		var pos := Vector3(ILE.x + q.x, 0.25, ILE.y + q.y)
		c._arbre(ga, pos, rng.randf_range(0.85, 1.35), 1300 + i)
	# Le camp, du côté de la rive de Saint-Petersburg (z +) : feu, marmite sur trépied, tronc pour s'asseoir.
	# Rideau d'arbres au dos de l'île (allongée et boisée), puis les rochers et la petite caverne (épisode 14).
	Abords.lisiere(c, [Vector2(ILE.x - 27, ILE.y - 5.5), Vector2(ILE.x + 26, ILE.y - 5.5)], 5.0, 1301, 4.6)
	_caverne(c, g, Vector3(-15.0, 0.1, 2.0))
	for q in [Vector2(-24, 3), Vector2(-20, 5), Vector2(-9, 5.5), Vector2(-5, 4), Vector2(9, 4.5), Vector2(14, 5), Vector2(19, 3), Vector2(23, 1), Vector2(-27, 0)]:
		c._buisson(g, Vector3(q.x, 0.1, q.y), rng.randf_range(0.9, 1.4))
	var camp := Vector3(3.0, 0.15, 5.0)
	var braise := Village._unie(Color(0.95, 0.45, 0.14))
	var noir := Village._unie(Color(0.13, 0.11, 0.11))
	var cendre := Materiaux.decor(Color(0.22, 0.19, 0.19), {ligne = 0.0})
	c._cylindre(g, 0.55, 0.6, 0.05, camp + Vector3(0, 0.03, 0), cendre)
	for k in 6:
		var a := TAU * k / 6.0
		c._cylindre(g, 0.05, 0.05, 0.75, camp + Vector3(cos(a) * 0.2, 0.12, sin(a) * 0.2), noir, Vector3(0, rad_to_deg(-a), 70))
	c._cylindre(g, 0.0, 0.3, 0.5, camp + Vector3(0, 0.3, 0), braise)
	for k in 3:
		var a := TAU * (k + 0.2) / 3.0
		var pied := camp + Vector3(cos(a) * 0.75, 0.0, sin(a) * 0.75)
		c._tige(g, pied, camp + Vector3(0, 1.15, 0), 0.04, 0.03, tronc)
	c._mesh(g, c._sphere(0.26, 12, 6), noir, camp + Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
	c._cylindre(g, 0.2, 0.2, 0.03, camp + Vector3(0, 0.78, 0), Village._unie(Color(0.97, 0.88, 0.45)))
	c._cylindre(g, 0.17, 0.17, 2.4, camp + Vector3(-2.0, 0.2, 1.4), tronc, Vector3(90, 0, 25))
	c._cylindre(g, 0.17, 0.17, 2.0, camp + Vector3(1.4, 0.2, 2.2), tronc, Vector3(90, 0, -70))
	# Un petit abri de branches adossé aux arbres (tente de fortune).
	var feuilles := Materiaux.decor(Color(0.34, 0.50, 0.26), {force_pinceau = 0.2})
	c._boite(g, Vector3(2.4, 0.08, 2.0), Vector3(-5.0, 1.1, -0.5), feuilles, Vector3(0, 20, 22))
	for s in [-1.0, 1.0]:
		c._tige(g, Vector3(-5.0 + s * 1.1, 0.3, -1.4), Vector3(-5.0 + s * 1.1, 1.5, -1.4), 0.05, 0.04, tronc)


## Amas de gros rochers arrondis avec une ouverture sombre vers Saint-Petersburg (+z).
static func _caverne(c, g: Node3D, o: Vector3) -> void:
	var roc := Materiaux.decor(Color(0.60, 0.58, 0.48), {force_pinceau = 0.22, taille_pinceau = 0.9, couleur_reflet = Color(0.62, 0.68, 0.38), force_reflet = 0.4})
	var roc2 := Materiaux.decor(Color(0.52, 0.50, 0.43), {force_pinceau = 0.22, taille_pinceau = 0.9, couleur_reflet = Color(0.58, 0.64, 0.36), force_reflet = 0.4})
	var noir := Materiaux.decor(Color(0.07, 0.07, 0.09), {ligne = 0.0})
	var b: Mesh = c._sphere(1.0, 10, 6)
	for r in [[-2.6, 0.7, 0.4, 1.5, 1.7, 1.4], [2.5, 0.8, 0.3, 1.5, 1.9, 1.5], [0.0, 2.7, -0.3, 2.9, 1.1, 1.8], [-1.6, 1.6, -1.6, 2.2, 2.2, 1.8], [1.7, 1.7, -1.7, 2.2, 2.4, 1.9],
			[-1.75, 0.35, 0.95, 0.75, 0.6, 0.6], [1.9, 0.2, 1.0, 0.6, 0.5, 0.6], [-3.9, 0.3, 1.0, 0.9, 0.8, 0.8], [3.8, 0.3, 1.2, 1.0, 0.8, 0.9], [0.3, 3.5, -1.2, 1.7, 1.0, 1.5], [-1.5, 0.1, 1.9, 0.6, 0.4, 0.5], [1.2, 0.1, 2.1, 0.7, 0.4, 0.5],
			[-1.25, 1.95, 0.75, 0.85, 0.55, 0.6], [1.3, 2.0, 0.7, 0.8, 0.6, 0.6], [0.1, 2.25, 0.75, 0.9, 0.4, 0.5]]:  # la voûte : sans elles l'ouverture était carrée
		c._mesh(g, b, roc if r[3] > 1.6 else roc2, o + Vector3(r[0], r[1], r[2]), Vector3(0, r[0] * 20.0, r[2] * 6.0), Vector3(r[3], r[4], r[5]))
	c._mesh(g, b, noir, o + Vector3(0, 0.8, 0.25), Vector3.ZERO, Vector3(1.75, 1.6, 0.95))
