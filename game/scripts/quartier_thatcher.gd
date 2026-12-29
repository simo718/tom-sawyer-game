@tool
class_name QuartierThatcher
extends RefCounted
## La maison de Becky (famille du juge Thatcher), sur la colline au sud-ouest du village.
##
## Forme et couleurs d'après l'ANIMÉ (audit du 28/12/2026, docs/10-audit-anime.md) : épisode 3 à 11:24, épisode 5 à 7:35,
## captures « jardin-caesar » et « portail-tom ». Bardage bleu-vert, porche et galerie à arches de bois clair, étage en
## débord sur une grande baie, portail blanc à piliers de brique, haie taillée au carré, pelouse dégagée.
## (La maison ocre d'avant venait de « vue-du-chemin », sans doute une voisine : modeles/rue/maison_thatcher.glb.)

## Centre de la maison ; sa façade (+z du modèle) regarde le portail et le chemin (+x).
const MAISON := Vector2(-76.5, 62.0)
const HAUT := 4.5
const CHEMIN := [Vector2(-65.5, 13.6), Vector2(-65.5, 22.0), Vector2(-65.0, 32.0), Vector2(-61.5, 42.0), Vector2(-59.2, 54.0), Vector2(-58.5, 66.0),
	Vector2(-59.5, 78.0), Vector2(-64.0, 92.0)]
const LARGEUR_CHEMIN := 3.8
## Clôture du jardin côté chemin, et portail.
const X_CLOTURE := -62.2
const PORTAIL := Vector2(-62.2, 67.5)
const Z_FOND := 76.0
const X_OUEST := -79.0
## Devant l'arche d'entrée.
const PORTE := Vector2(-72.0, 62.65)


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("CollineThatcher", Vector3.ZERO, 0.0)
	Relief.terrain(c, g, "thatcher")
	Relief.route(c, g, CHEMIN, LARGEUR_CHEMIN, true)
	_maison(c)
	_jardin(c)
	_vegetation(c)


static func _maison(c) -> void:
	var g: StaticBody3D = c._groupe("MaisonThatcher", Vector3(MAISON.x, HAUT, MAISON.y), 90.0)
	var pal: Dictionary = Village.palette_maison(c, Color(0.43, 0.57, 0.58), Color(0.32, 0.19, 0.21), Color(0.87, 0.83, 0.73))
	var ombre := Color(0.78, 0.74, 0.76)
	(pal.mur as ShaderMaterial).set_shader_parameter("usure", 0.0)   # planches bien peintes, teinte unie
	pal.volet = Materiaux.decor(Color(0.81, 0.77, 0.65), {seuil = -0.3, teinte_ombre = ombre, ligne = 0.014})
	pal.volet_fin = Materiaux.decor(Color(0.66, 0.62, 0.51), {seuil = -0.3, teinte_ombre = ombre, ligne = 0.0})
	pal.porte = Materiaux.decor(Color(0.48, 0.33, 0.38), {seuil = -0.4, teinte_ombre = ombre, ligne = 0.014})
	pal.porte_jaune = Materiaux.decor(Color(0.79, 0.65, 0.43), {seuil = -0.4, teinte_ombre = ombre, ligne = 0.014})
	pal.plancher = Materiaux.decor(Color(0.66, 0.52, 0.41), {seuil = -0.4, teinte_ombre = ombre, ligne = 0.012})
	pal.pot = Village._unie(Color(0.66, 0.20, 0.13))
	Village._poser_modele(c, g, "res://modeles/rue/maison_becky.glb", pal)
	var face := Vector3(0, 0, 1)
	# La plante grimpante en fleurs, entre la baie et l'arche ; les pots jaunes de la fenêtre d'où Becky lance une fleur.
	var feuilles: Array = []
	var fleurs: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for x in [-5.92, -5.5, -5.08]:
		for k in 9:
			var d := Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, 0.16), rng.randf_range(-0.12, 0.12))
			feuilles.append([Vector3(x, 4.1, 4.46) + d, (d + Vector3.UP * 0.2).normalized(), rng.randf_range(0.07, 0.1), rng.randf(), rng.randf()])
			fleurs.append([Vector3(x, 4.2, 4.48) + d, (d + face * 0.2).normalized(), rng.randf_range(0.055, 0.075), rng.randf(), rng.randf()])
	c._cartes(g, feuilles, c.m.feuilles_bas)
	c._cartes(g, fleurs, c.m.fleur_jaune)
	var masse: Array = []   # rosier grimpant : pied large, deux pointes inégales, un rameau sur la poutre du porche
	var roses: Array = []
	for k in 520:
		var q: Array = [[-3.05, 0.50, 3.05], [-3.05, 0.50, 3.05], [-2.38, 0.46, 2.35], [-2.75, 0.85, 1.05]][k % 4]   # centre, demi-largeur, hauteur
		var t := pow(rng.randf(), 1.15)
		var p := Vector3(q[0] + sin(t * 5.0 + q[0]) * 0.12 + rng.randf_range(-1.0, 1.0) * q[1] * (sqrt(1.0 - t) * 0.92 + 0.08), 0.1 + t * q[2], 3.80 + rng.randf_range(0.0, 0.16) * (1.2 - t))
		if k > 470:
			t = rng.randf()
			p = Vector3(-2.5 + t * 1.9, 2.35 + sin(t * PI * 0.6) * 0.62 + rng.randf_range(-0.09, 0.09), 3.86)
		var d := Vector3(rng.randf_range(-0.4, 0.4), 0.35, 1.0).normalized()
		masse.append([p, d, rng.randf_range(0.10, 0.17), rng.randf(), rng.randf()])
		if k % 5 == 0:
			roses.append([p + face * 0.09, d, rng.randf_range(0.05, 0.075), rng.randf(), rng.randf()])
	c._cartes(g, masse, c.m.feuilles_bas)
	c._cartes(g, roses, c.m.fleur_rose)
	# Murs, baie, plancher du porche et de la galerie, poteaux, balustrades.
	c._collision(g, Vector3(5.5, 7.0, 7.5), Vector3(-4.65, 3.5, 0))
	c._collision(g, Vector3(2.4, 1.9, 0.5), Vector3(-5.45, 1.9, 3.95))
	c._collision(g, Vector3(10.1, 7.0, 4.4), Vector3(3.15, 3.5, -2.4))
	Abords.perron(c, g, -0.65, -0.2, 3.8, 4.5, 2.2, 0.3, 2.5)
	Abords.perron(c, g, 4.38, -0.2, 2.27, 2.95, 2.2, 0.3, 7.6)
	c._collision(g, Vector3(0.78, 0.2, 1.3), Vector3(0.911, 0.058, 2.95), Vector3(0, 0, -23.2))   # marche de l'arche de côté
	for q in [[0.6, 3.65], [0.6, 2.15], [3.13, 2.15], [5.67, 2.15], [8.1, 2.15]]:
		c._collision(g, Vector3(0.2, 2.6, 0.2), Vector3(q[0], 1.6, q[1]))
	c._collision(g, Vector3(2.5, 0.9, 0.12), Vector3(1.87, 0.75, 2.15))
	c._collision(g, Vector3(2.4, 0.9, 0.12), Vector3(6.88, 0.75, 2.15))
	c._collision(g, Vector3(0.12, 0.9, 2.3), Vector3(8.1, 0.75, 1.0))


static func _jardin(c) -> void:
	var g: StaticBody3D = c._groupe("JardinThatcher", Vector3.ZERO, 0.0)
	# Haie taillée au carré des deux côtés du portail et autour de la pelouse (« portail-tom », « jardin-caesar »).
	Abords.haie(c, g, Vector2(X_CLOTURE, 53.4), Vector2(X_CLOTURE, PORTAIL.y - 2.7), 80, 1.0)
	Abords.haie(c, g, Vector2(X_CLOTURE, PORTAIL.y + 2.7), Vector2(X_CLOTURE, Z_FOND), 81, 1.0)
	Abords.haie(c, g, Vector2(X_CLOTURE, Z_FOND), Vector2(X_OUEST, Z_FOND), 82, 1.0)
	Abords.haie(c, g, Vector2(X_OUEST, Z_FOND), Vector2(X_OUEST, 69.9), 83, 1.0)
	Abords.haie(c, g, Vector2(-73.4, 53.4), Vector2(X_CLOTURE, 53.4), 84, 1.0)
	var p: StaticBody3D = c._groupe("PortailThatcher", Abords.sol(PORTAIL.x, PORTAIL.y), 90.0)
	Village._poser_modele(c, p, "res://modeles/rue/portail_thatcher.glb", {pot = Village._unie(Color(0.72, 0.38, 0.24))})
	for s in [-1.0, 1.0]:
		c._collision(p, Vector3(0.95, 1.6, 0.65), Vector3(s * 2.0, 0.8, 0))
		c._collision(p, Vector3(0.1, 1.3, 1.4), Vector3(s * 1.68, 0.7, -0.85))
		var feuilles: Array = []
		var fleurs: Array = []
		var rng := RandomNumberGenerator.new()
		rng.seed = 90 + int(s)
		for k in 16:
			var d := Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(0.0, 0.5), rng.randf_range(-0.33, 0.33))
			feuilles.append([Vector3(s * 2.17, 1.33, 0) + d, (d + Vector3.UP * 0.3).normalized(), rng.randf_range(0.1, 0.15), rng.randf(), rng.randf()])
			fleurs.append([Vector3(s * 2.17, 1.5, 0) + d * Vector3(1.1, 1.0, 1.1), Vector3.UP, rng.randf_range(0.055, 0.085), rng.randf(), rng.randf()])
		c._cartes(p, feuilles, c.m.feuilles_bas)
		c._cartes(p, fleurs, c.m.fleur_rouge)
	# Large allée de briques : du portail, en biais jusqu'à l'arche, puis le long de la galerie (épisode 5 à 7:35).
	var briques := [Village._unie(Color(0.56, 0.29, 0.25)), Village._unie(Color(0.50, 0.25, 0.22)), Village._unie(Color(0.62, 0.34, 0.29))]
	Abords.allee_briques(c, g, Vector2(X_CLOTURE, PORTAIL.y), Vector2(-63.4, PORTAIL.y), 2.4, briques, 83)
	Abords.allee_briques(c, g, Vector2(-62.9, PORTAIL.y), PORTE + Vector2(-0.3, 0.2), 2.4, briques, 84)
	Abords.allee_briques(c, g, Vector2(-73.05, 61.6), Vector2(-73.05, 56.3), 1.9, briques, 85)
	Abords.allee_briques(c, g, Vector2(-72.55, 63.4), Vector2(-72.55, 60.6), 1.5, briques, 86)
	# Table et chaise brunes sous le gros arbre, sur la pelouse.
	_salon(c, g, Abords.sol(-68.4, 72.6))
	# De l'autre côté du chemin : la haute clôture de planches.
	var vieux_bois: Array = []
	for k in [0.0, 0.06, 0.13]:
		vieux_bois.append(Materiaux.decor(Color(0.66, 0.52, 0.35).darkened(k), {force_pinceau = 0.2, seuil = -0.5, teinte_ombre = Color(0.80, 0.74, 0.72), ligne = 0.018}))
	Abords.cloture_planches(c, g, [Vector2(-56.0, 47.5), Vector2(-54.8, 56.0), Vector2(-54.4, 74.0), Vector2(-55.6, 82.0)], 2.2, vieux_bois, 89)


static func _salon(c, g: Node3D, p: Vector3) -> void:
	var bois := Village._unie(Color(0.33, 0.17, 0.15))
	var nappe := Village._unie(Color(0.95, 0.93, 0.86))
	c._cylindre(g, 0.62, 0.62, 0.05, p + Vector3(0, 0.76, 0), bois)
	c._cylindre(g, 0.56, 0.56, 0.09, p + Vector3(0, 0.69, 0), bois)
	for k in 4:   # pieds courbes au bord du plateau (« jardin-becky-caesar-servante »)
		var a := (k + 0.5) * PI * 0.5
		var dir := Vector3(cos(a), 0, sin(a))
		for q in [[0.50, 0.60, 16.0], [0.52, 0.36, -4.0], [0.46, 0.12, -20.0]]:
			c._cylindre(g, 0.032, 0.032, 0.27, p + dir * q[0] + Vector3(0, q[1], 0), bois, Vector3(0, rad_to_deg(-a), q[2]))
	c._collision(g, Vector3(1.2, 0.9, 1.2), p + Vector3(0, 0.45, 0))
	c._cylindre(g, 0.10, 0.08, 0.13, p + Vector3(0.05, 0.85, 0.1), Village._unie(Color(0.80, 0.86, 0.90)))
	for s in [-1.0, 1.0]:
		c._cylindre(g, 0.05, 0.035, 0.06, p + Vector3(s * 0.33, 0.82, -0.12), nappe)
		var o: Vector3 = p + Vector3(s * 1.05, 0, 0)
		c._boite(g, Vector3(0.44, 0.05, 0.44), o + Vector3(0, 0.46, 0), bois)
		for dx in [-0.18, 0.18]:
			for dz in [-0.18, 0.18]:
				c._boite(g, Vector3(0.045, 0.46, 0.045), o + Vector3(dx, 0.23, dz), bois)
		for dz in [-0.19, -0.065, 0.065, 0.19]:
			c._boite(g, Vector3(0.035, 0.55, 0.04), o + Vector3(s * 0.2, 0.74, dz), bois)
		for q in [[-0.17, 0.98, 32.0], [0.0, 1.03, 0.0], [0.17, 0.98, -32.0]]:   # dossier arrondi
			c._boite(g, Vector3(0.045, 0.08, 0.2), o + Vector3(s * 0.2, q[1], q[0]), bois, Vector3(-q[2], 0, 0))


## Vrai si l'on peut planter là : ni chemin, ni maison, ni allée.
static func _libre(p: Vector2) -> bool:
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < LARGEUR_CHEMIN * 0.5 + 0.35:
			return false
	if Rect2(-81.9, 53.0, 10.1, 17.2).has_point(p) or p.distance_to(Vector2(-68.4, 72.6)) < 1.7:
		return false
	if absf(p.y - PORTAIL.y) < 1.5 and p.x > -63.6 and p.x < -58.0:
		return false
	return Geometry2D.get_closest_point_to_segment(p, Vector2(-62.9, PORTAIL.y), PORTE).distance_to(p) > 1.45 and p.y > 17.5


static func _vegetation(c) -> void:
	var g: StaticBody3D = c._groupe("VegetationThatcher", Vector3.ZERO, 0.0)
	# Les arbres encadrent les deux vues de l'animé : gros tronc devant la clôture, grand arbre à droite du chemin,
	# masses derrière la maison et derrière la clôture de planches.
	var arbres := [[-67.2, 78.6, 1.3], [-53.0, 53.0, 1.3], [-52.6, 66.5, 1.4], [-71.2, 73.4, 1.35], [-84.5, 58.0, 1.4], [-83.0, 47.0, 1.4], [-59.0, 29.0, 1.15],
		[-70.5, 41.5, 1.1], [-51.0, 44.0, 1.1], [-83.0, 74.0, 1.5], [-69.5, 36.5, 1.05]]
	for i in arbres.size():
		c._arbre(g, Abords.sol(arbres[i][0], arbres[i][1]), arbres[i][2], 700 + i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 95
	for q in [[-72.0, 69.3], [-72.1, 65.9], [-82.4, 66.4], [-82.8, 54.6], [-81.4, 72.0], [-56.8, 45.6], [-56.2, 43.0], [-64.4, 47.0],
			[-68.0, 48.8], [-74.0, 48.6], [-52.8, 61.0], [-52.6, 71.0], [-56.4, 84.0], [-62.6, 81.0], [-55.0, 38.0], [-68.4, 40.0]]:
		c._buisson(g, Abords.sol(q[0], q[1]), rng.randf_range(0.8, 1.35) if q[0] < -73.0 or q[0] > -70.0 else 0.75)
	Abords.prairie(c, "PrairieThatcher", Rect2(-84, 32, 36, 56), 360, 96, _libre)
	Abords.herbe_au_pied(c, "HerbeClotures", [Vector2(X_CLOTURE + 0.5, 53.4), Vector2(X_CLOTURE + 0.5, Z_FOND + 0.6), Vector2(X_OUEST, Z_FOND + 0.6)], 0.35, 97, _libre, 7.0)
	Abords.herbe_au_pied(c, "HerbeClotures2", [Vector2(-56.4, 47.5), Vector2(-55.2, 56.0), Vector2(-54.8, 74.0), Vector2(-56.0, 82.0)], 0.4, 98, _libre, 7.0)
	for s in [-1.0, 1.0]:
		var bord: Array = CHEMIN.slice(2).map(func(p: Vector2) -> Vector2: return p + Vector2(s * (LARGEUR_CHEMIN * 0.5 + 0.7), 0))
		Abords.herbe_au_pied(c, "HerbeChemin", bord, 0.6, 99 + int(s), _libre, 7.0)
