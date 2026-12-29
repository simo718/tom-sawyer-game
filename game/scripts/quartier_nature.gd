class_name QuartierNature
## La nature autour du village (ép. 1, 2 et 10) : une colline fleurie au-dessus du fleuve avec son arbre seul, un grand pré
## bordé d'une vieille clôture avec une ferme rouge au fond, et une mare dans les bois.

const BELVEDERE := Vector2(-47.0, -13.0)   # la colline « belvedere » de Relief
const FERME := Vector2(82.0, 45.0)
const MARE := Vector2(70.0, 4.0)
const RAYON_MARE := Vector2(5.0, 3.6)


static func construire(c) -> void:
	_belvedere(c)
	_grand_pre(c)
	_mare(c)


static func _belvedere(c) -> void:
	var g: StaticBody3D = c._groupe("Belvedere", Vector3.ZERO, 0.0)
	Relief.terrain(c, g, "belvedere")
	Abords.au_soleil(c, true)
	_arbre_seul(c, g, BELVEDERE + Vector2(-2.0, 1.0))
	Abords.au_soleil(c, false)
	var libre := func(p: Vector2) -> bool: return p.distance_to(BELVEDERE + Vector2(-2.0, 1.0)) > 1.2 and p.y > -27.5
	Abords.prairie(c, "PrairieBelvedere", Rect2(-61, -26, 28, 25), 260, 1401, libre, 0.05)
	_nappes_roses(c)


## L'arbre seul de la colline (ep. 41, 14:39) : un tronc droit et gris, une large couronne haute.
static func _arbre_seul(c, g: StaticBody3D, p: Vector2) -> void:
	var pied := Abords.sol(p.x, p.y, -0.1)
	c._cylindre(g, 0.30, 0.48, 6.4, pied + Vector3(0, 3.2, 0), c.m.tronc_bois)
	c._collision(g, Vector3(0.8, 4.0, 0.8), pied + Vector3(0, 2.0, 0))
	for k in 6:  # les racines évasées
		var d := Vector2.from_angle(TAU * k / 6.0 + 0.3)
		c._tige(g, pied + Vector3(d.x * 0.28, 0.9, d.y * 0.28), Abords.sol(p.x + d.x * 1.05, p.y + d.y * 1.05, -0.04), 0.2, 0.06, c.m.tronc_bois)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1402
	var cartes: Array = []
	for o: Vector3 in [Vector3(0, 8.6, 0), Vector3(-2.6, 7.2, 0.4), Vector3(2.7, 7.0, -0.5), Vector3(-1.2, 8.0, -2.0), Vector3(1.4, 7.9, 2.0), Vector3(-3.6, 6.4, -0.8), Vector3(3.8, 6.2, 0.9)]:
		var centre := pied + o
		c._tige(g, pied + Vector3(0, 5.4, 0), centre, 0.16, 0.06, c.m.tronc_bois)
		c._mesh(g, c._sphere(0.8, 9, 5), c.m.coeur_soleil, centre)
		for q in 46:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.55, 0.9), rng.randf_range(-1, 1)).normalized()
			cartes.append([centre + d * rng.randf_range(0.9, 1.7), d, rng.randf_range(0.7, 1.05), rng.randf(), rng.randf()])
	c._cartes(g, cartes, c.m.feuilles_soleil)


## Les fleurs de la colline en nappes roses serrées, et non semées partout.
static func _nappes_roses(c) -> void:
	var g := Node3D.new()
	g.name = "NappesRoses"
	g.add_to_group("prairies")
	c.add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1406
	var fleurs: Array = []
	for nappe: Vector3 in [Vector3(-46, -9, 1.7), Vector3(-52, -14, 1.3), Vector3(-42, -16, 1.5), Vector3(-49, -20, 1.8), Vector3(-44, -6, 1.0), Vector3(-55, -8, 1.1), Vector3(-50, -7, 0.9)]:
		for k in int(nappe.z * nappe.z * 40.0):
			var p := Vector2(nappe.x + rng.randfn(0.0, nappe.z * 0.9), nappe.y + rng.randfn(0.0, nappe.z * 0.22))
			fleurs.append([Abords.sol(p.x, p.y, rng.randf_range(0.06, 0.14)), Vector3.UP, rng.randf_range(0.035, 0.06), rng.randf(), rng.randf()])
	c._cartes(g, fleurs, c._mat_feuillage(2, {couleur_lumiere = Color(0.80, 0.45, 0.70), couleur_trait = Color(0.34, 0.18, 0.34)}))
	for q: Array in [[-55.0, -18.0, 0.8], [-40.0, -11.0, 0.7], [-53.0, -5.0, 0.6], [-41.0, -21.0, 0.9]]:
		c._buisson(c._groupe("BuissonBelvedere", Vector3.ZERO, 0.0), Abords.sol(q[0], q[1]), q[2])


static func _grand_pre(c) -> void:
	var g: StaticBody3D = c._groupe("GrandPre", Vector3.ZERO, 0.0)
	var bois: Material = Village.mats_accessoires().poteau
	Abords.cloture(c, g, [Vector2(57.0, 24.0), Vector2(68.0, 22.5), Vector2(79.0, 23.5), Vector2(90.0, 22.0)], 1.0, bois)
	Abords.cloture(c, g, [Vector2(57.0, 24.0), Vector2(56.0, 33.0), Vector2(58.5, 42.0)], 1.0, bois)
	Abords.cloture(c, g, [Vector2(60.0, 50.0), Vector2(64.0, 62.0), Vector2(68.0, 68.0)], 1.0, bois)
	# La ferme au fond du pré (ep. 10, 18:24) : grange basse au toit presque noir, muret de pierres et perches.
	var chemin := Village.DOSSIER_MODELES + "ferme.glb"
	if ResourceLoader.exists(chemin):
		var f: StaticBody3D = c._groupe("Ferme", Abords.sol(FERME.x, FERME.y), -62.0)
		var sombre := Materiaux.decor(Color(0.22, 0.18, 0.19), {force_pinceau = 0.15})
		Village._poser_modele(c, f, chemin, {mur = Materiaux.decor(Color(0.55, 0.19, 0.15), {force_pinceau = 0.12, force_taches = 0.1}), toit = sombre,
			toit_clair = Materiaux.decor(Color(0.30, 0.24, 0.24), {force_pinceau = 0.15}), cadre = Village._unie(Color(0.62, 0.55, 0.46)),
			salle = Village._unie(Color(0.08, 0.06, 0.06)), poteau = c.m.tronc, porte = Materiaux.decor(Color(0.34, 0.14, 0.11))})
		c._collision(f, Vector3(9.0, 6.0, 10.0), Vector3(0, 3.0, 0))
		c._collision(f, Vector3(3.6, 3.0, 4.2), Vector3(8.6, 1.5, 2.5))
	# Le muret de pierres sèches devant la ferme, et la clôture de perches qui file vers l'horizon.
	var pierre: Material = Village.mats_accessoires().pierre
	var rng := RandomNumberGenerator.new()
	rng.seed = 1018
	var muret := [Vector2(72.0, 37.0), Vector2(74.0, 41.5), Vector2(74.5, 46.5), Vector2(73.5, 51.0)]
	for k in muret.size() - 1:
		var a: Vector2 = muret[k]
		var b: Vector2 = muret[k + 1]
		var n := int(a.distance_to(b) / 0.42)
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			for etage in 2:
				Abords.rocher(c, g, Abords.sol(p.x + rng.randf_range(-0.08, 0.08), p.y, etage * 0.27 - 0.06), rng.randf_range(0.2, 0.31) - etage * 0.05, 1500 + k * 40 + i * 2 + etage, pierre)
		var m := (a + b) * 0.5
		c._collision(g, Vector3(a.distance_to(b) + 0.2, 0.9, 0.5), Abords.sol(m.x, m.y, 0.4), Vector3(0, -rad_to_deg((b - a).angle()), 0))
	var piquets := [Vector2(86.0, 37.0), Vector2(94.0, 30.0), Vector2(106.0, 22.0), Vector2(122.0, 12.0)]
	for k in piquets.size() - 1:
		var a: Vector2 = piquets[k]
		var b: Vector2 = piquets[k + 1]
		var n := int(a.distance_to(b) / 2.6)
		for i in n:
			var p := a.lerp(b, float(i) / n)
			var q := a.lerp(b, float(i + 1) / n)
			c._tige(g, Abords.sol(p.x, p.y, -0.1), Abords.sol(p.x, p.y, 1.05), 0.08, 0.06, c.m.tronc)
			for h: float in [0.5, 0.88]:
				c._tige(g, Abords.sol(p.x, p.y, h + rng.randf_range(-0.07, 0.07)), Abords.sol(q.x, q.y, h + rng.randf_range(-0.07, 0.07)), 0.045, 0.04, c.m.tronc)
	_horizon_du_pre(c)
	Abords.au_soleil(c, true)
	for q: Array in [[Vector2(64.0, 57.0), 1.2], [Vector2(77.0, 62.0), 1.1], [Vector2(91.0, 37.0), 1.15], [Vector2(94.0, 53.0), 1.3]]:
		c._arbre(g, Abords.sol(q[0].x, q[0].y), q[1], 1410 + int(q[0].x))
	Abords.au_soleil(c, false)
	var libre := func(p: Vector2) -> bool: return not Rect2(FERME - Vector2(8, 7), Vector2(16, 14)).has_point(p) and p.x + p.y < 138.0
	Abords.prairie(c, "GrandPreHerbe", Rect2(57, 25, 33, 40), 420, 1403, libre, 0.14)


## Au-delà de la lisière ouverte : des prés qui ondulent, des bosquets bas et quelques arbres seuls (ep. 10 et 35).
static func _horizon_du_pre(c) -> void:
	var g: Node3D = c._groupe("HorizonPre", Vector3.ZERO, 0.0)
	var pres := [Materiaux.decor(Color(0.47, 0.66, 0.30), {ligne = 0.0, force_pinceau = 0.3, taille_pinceau = 7.0, douceur = 0.3}),
		Materiaux.decor(Color(0.40, 0.58, 0.29), {ligne = 0.0, force_pinceau = 0.3, taille_pinceau = 7.0, douceur = 0.3})]
	var bosquet := Materiaux.decor(Color(0.27, 0.45, 0.25), {relief = 1.4, frequence_relief = 0.6, ligne = 0.0, taille_pinceau = 2.5})
	var buttes := [[Vector2(135, 20), 30.0, 3.2], [Vector2(150, 62), 42.0, 5.5], [Vector2(122, 100), 30.0, 4.0], [Vector2(185, 25), 40.0, 8.0], [Vector2(175, 115), 50.0, 9.0]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1022
	for k in buttes.size():
		var centre: Vector2 = buttes[k][0]
		var r: float = buttes[k][1]
		var h: float = buttes[k][2]
		c._mesh(g, c._sphere(r, 28, 10), pres[k % 2], Vector3(centre.x, -0.3, centre.y), Vector3.ZERO, Vector3(1.0, h / r, 1.0))
		for i in 7:  # des bosquets en file sur la crête
			var p := centre + Vector2(rng.randf_range(-0.25, 0.25), -0.6 + 0.2 * i) * r
			var d2 := p.distance_to(centre) / r
			var y := h * sqrt(maxf(0.0, 1.0 - d2 * d2)) - 0.3
			var t := rng.randf_range(0.8, 1.9)
			c._mesh(g, c._sphere(t, 12, 7), bosquet, Vector3(p.x, y + t * 0.45, p.y))


static func _mare(c) -> void:
	var g: StaticBody3D = c._groupe("Mare", Vector3(MARE.x, 0, MARE.y), 0.0)
	var eau := Materiaux.decor(Color(0.17, 0.30, 0.30), {force_pinceau = 0.3, taille_pinceau = 0.6, force_taches = 0.25, ligne = 0.0, seuil = -0.6})
	var vase := Materiaux.decor(Color(0.38, 0.29, 0.20), {ligne = 0.0, force_taches = 0.3})
	c._cylindre(g, 1.0, 1.0, 0.03, Vector3(0, 0.035, 0), vase).scale = Vector3(RAYON_MARE.x + 0.5, 1.0, RAYON_MARE.y + 0.5)
	c._cylindre(g, 1.0, 1.0, 0.03, Vector3(0, 0.055, 0), eau).scale = Vector3(RAYON_MARE.x, 1.0, RAYON_MARE.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1404
	var roseaux: Array = []
	for k in 36:
		var a := TAU * k / 36.0
		var p := Vector2(cos(a), sin(a)) * RAYON_MARE
		if k % 3 == 0:
			Abords.rocher(c, g, Vector3(p.x * 1.05, -0.05, p.y * 1.05), rng.randf_range(0.14, 0.34), 1420 + k, Village.mats_accessoires().pierre)
		if k < 30:  # de hautes herbes où l'on se cache (ep. 1, 19:06)
			for j in 12:
				var recul := rng.randf_range(1.0, 1.35)
				roseaux.append([Vector3(p.x * recul + rng.randfn(0.0, 0.25), 0.0, p.y * recul + rng.randfn(0.0, 0.2)), Vector3.UP, rng.randf_range(0.7, 1.5), rng.randf(), rng.randf()])
	for k in 260:  # entre la route et l'eau
		roseaux.append([Vector3(rng.randf_range(-6.0, 6.0), 0.0, rng.randf_range(4.3, 5.4)), Vector3.UP, rng.randf_range(0.6, 1.35), rng.randf(), rng.randf()])
	c._cartes(g, roseaux, c.m.herbe_pre)
	for x: float in [-5.8, -2.4, 2.6, 6.2]:
		c._arbre(g, Vector3(x, 0, rng.randf_range(4.8, 5.4)), rng.randf_range(0.55, 0.72), 1430 + int(x * 2.0))
	for k in 28:  # le bord arrête Tom (mur que la caméra traverse)
		var a := Vector2(cos(TAU * k / 28.0), sin(TAU * k / 28.0)) * RAYON_MARE
		var b := Vector2(cos(TAU * (k + 1) / 28.0), sin(TAU * (k + 1) / 28.0)) * RAYON_MARE
		var m := (a + b) * 0.5
		var mur := g.get_node_or_null("Bord") as StaticBody3D
		if mur == null:
			mur = StaticBody3D.new()
			mur.name = "Bord"
			mur.collision_layer = 8
			mur.collision_mask = 0
			g.add_child(mur)
		c._collision(mur, Vector3(a.distance_to(b) + 0.1, 3.0, 0.2), Vector3(m.x, 1.5, m.y), Vector3(0, rad_to_deg(-(b - a).angle()), 0))
