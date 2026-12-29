class_name QuartierNature
## La nature autour du village (ép. 1, 2 et 10) : une colline fleurie au-dessus du fleuve avec son arbre seul, un grand pré
## bordé d'une vieille clôture avec une ferme rouge au fond, et une mare dans les bois.

const BELVEDERE := Vector2(-47.0, -13.0)   # la colline « belvedere » de Relief
const FERME := Vector2(83.0, 45.0)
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
	c._arbre(g, Abords.sol(BELVEDERE.x - 2.0, BELVEDERE.y + 1.0, -0.1), 1.35, 1402)
	Abords.au_soleil(c, false)
	var libre := func(p: Vector2) -> bool: return p.distance_to(BELVEDERE + Vector2(-2.0, 1.0)) > 1.2 and p.y > -27.5
	Abords.prairie(c, "PrairieBelvedere", Rect2(-61, -26, 28, 25), 260, 1401, libre, 0.4)


static func _grand_pre(c) -> void:
	var g: StaticBody3D = c._groupe("GrandPre", Vector3.ZERO, 0.0)
	var bois: Material = Village.mats_accessoires().poteau
	Abords.cloture(c, g, [Vector2(57.0, 24.0), Vector2(68.0, 22.5), Vector2(79.0, 23.5), Vector2(90.0, 22.0)], 1.0, bois)
	Abords.cloture(c, g, [Vector2(57.0, 24.0), Vector2(56.0, 33.0), Vector2(58.5, 42.0)], 1.0, bois)
	Abords.cloture(c, g, [Vector2(60.0, 50.0), Vector2(64.0, 62.0), Vector2(68.0, 68.0)], 1.0, bois)
	# La ferme rouge au fond du pré (la façade regarde le pré).
	var chemin := Village.DOSSIER_MODELES + "grange.glb"
	if ResourceLoader.exists(chemin):
		var f: StaticBody3D = c._groupe("Ferme", Abords.sol(FERME.x, FERME.y), -90.0)
		Village._poser_modele(c, f, chemin, {mur = Village._planches(Color(0.62, 0.22, 0.17), 0.24),
			toit = Materiaux.decor(Color(0.42, 0.33, 0.32), {force_pinceau = 0.12}), corniche = Village._unie(Color(0.90, 0.86, 0.76)),
			boiserie = c.m.boiserie, volet = Village._unie(Color(0.86, 0.84, 0.76)), embleme = Village._unie(Color(0.62, 0.22, 0.17)), poteau = c.m.tronc})
		var W: float = Village.GRANGE.W
		c._collision(f, Vector3(W, 7.0, Village.GRANGE.D), Vector3(0, 3.5, 0))
		c._collision(f, Vector3(3.4, 3.0, 6.0), Vector3(W * 0.5 + 1.7, 1.5, Village.GRANGE.D * 0.5 - 3.8))
		c._collision(f, Vector3(3.5, 1.1, 0.25), Vector3(0, 0.55, Village.GRANGE.D * 0.5 + 2.8))
	Abords.au_soleil(c, true)
	for q: Array in [[Vector2(66.0, 40.0), 1.25], [Vector2(77.0, 62.0), 1.1]]:
		c._arbre(g, Abords.sol(q[0].x, q[0].y), q[1], 1410 + int(q[0].x))
	Abords.au_soleil(c, false)
	var libre := func(p: Vector2) -> bool: return not Rect2(FERME - Vector2(8, 7), Vector2(16, 14)).has_point(p) and p.x + p.y < 138.0
	Abords.prairie(c, "GrandPreHerbe", Rect2(57, 25, 33, 40), 420, 1403, libre, 0.14)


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
		if k < 24:
			for j in 5:
				roseaux.append([Vector3(p.x * 1.02 + rng.randfn(0.0, 0.25), 0.0, p.y * 1.02 + rng.randfn(0.0, 0.2)), Vector3.UP, rng.randf_range(0.35, 0.85), rng.randf(), rng.randf()])
	c._cartes(g, roseaux, c.m.herbe_pre)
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
