@tool
class_name QuartierThatcher
extends RefCounted
## La maison de Becky (famille du juge Thatcher), sur la colline au sud-ouest du village.
##
## Lieu MODÈLE de la refonte du monde (docs/09-plan-monde.md). Forme d'après references/lieux/maison-thatcher :
## « vue-du-chemin » (longue maison ocre à toit pentu, deux pignons côté jardin, tour derrière, haute cheminée ;
## le chemin descend vers le village et le fleuve) et « portail-tom » (portail blanc à têtes taillées, piliers de brique
## fleuris, allée de briques, haie, haute clôture de planches en face). Couleurs et densité : image de gameplay.

## Centre de la maison ; son pignon regarde le chemin (+x), sa façade le jardin (+z).
const MAISON := Vector2(-69.5, 55.5)
const HAUT := 4.5
const CHEMIN := [Vector2(-65.5, 13.6), Vector2(-65.5, 22.0), Vector2(-65.0, 32.0), Vector2(-61.5, 42.0), Vector2(-59.2, 54.0), Vector2(-58.5, 66.0),
	Vector2(-59.5, 78.0), Vector2(-64.0, 92.0)]
const LARGEUR_CHEMIN := 3.8
## Clôture du jardin côté chemin, et portail.
const X_CLOTURE := -62.2
const PORTAIL := Vector2(-62.2, 67.5)
const Z_FOND := 76.0
const X_OUEST := -79.0
## Pied des marches de la porte d'entrée (sous l'avant-corps).
const PORTE := Vector2(-71.2, 61.9)


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("CollineThatcher", Vector3.ZERO, 0.0)
	Relief.terrain(c, g, "thatcher")
	Relief.route(c, g, CHEMIN, LARGEUR_CHEMIN, true)
	_maison(c)
	_jardin(c)
	_vegetation(c)


static func _maison(c) -> void:
	var g: StaticBody3D = c._groupe("MaisonThatcher", Vector3(MAISON.x, HAUT, MAISON.y), 90.0)
	var pal: Dictionary = Village.palette_maison(c, Color(0.72, 0.60, 0.39), Color(0.50, 0.39, 0.32), Color(0.88, 0.83, 0.67))
	pal.mur_vertical = Materiaux.decor(Color(0.67, 0.53, 0.33), {seuil = -0.45, teinte_ombre = Color(0.80, 0.73, 0.72), force_pinceau = 0.12, ligne = 0.014})
	pal.joint = Village._unie(Color(0.42, 0.31, 0.20))
	pal.porte = Materiaux.decor(Color(0.40, 0.25, 0.16), {seuil = -0.4, teinte_ombre = Color(0.78, 0.72, 0.72), ligne = 0.014})
	Village._poser_modele(c, g, "res://modeles/rue/maison_thatcher.glb", pal)
	c._collision(g, Vector3(7.5, 5.5, 12.5), Vector3(0, 2.75, 0))
	c._collision(g, Vector3(3.5, 11.0, 3.5), Vector3(2.0, 5.5, -3.9))
	c._collision(g, Vector3(1.0, 5.0, 3.7), Vector3(-4.25, 2.5, -1.7))
	c._collision(g, Vector3(1.1, 0.4, 2.2), Vector3(-5.3, 0.1, -1.7))
	c._collision(g, Vector3(4.2, 0.4, 1.3), Vector3(0, 0.12, 6.9))


static func _jardin(c) -> void:
	var g: StaticBody3D = c._groupe("JardinThatcher", Vector3.ZERO, 0.0)
	# Piquets blancs devant la maison, puis le portail, puis la haie (comme sur les deux captures).
	Abords.cloture(c, g, [Vector2(X_CLOTURE, 60.6), Vector2(X_CLOTURE, PORTAIL.y - 2.6)])
	Abords.haie(c, g, Vector2(X_CLOTURE, PORTAIL.y + 2.7), Vector2(X_CLOTURE, Z_FOND), 81)
	Abords.haie(c, g, Vector2(X_CLOTURE, Z_FOND), Vector2(X_OUEST, Z_FOND), 82)
	Abords.cloture(c, g, [Vector2(X_OUEST, Z_FOND), Vector2(X_OUEST, 52.0), Vector2(-76.0, 52.0)])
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
	# Allée de briques : du chemin au portail, puis jusqu'à la porte.
	var briques := [Village._unie(Color(0.56, 0.32, 0.26)), Village._unie(Color(0.49, 0.28, 0.23)), Village._unie(Color(0.62, 0.38, 0.30))]
	Abords.allee_briques(c, g, Vector2(-60.4, PORTAIL.y), Vector2(PORTE.x + 0.9, PORTAIL.y), 1.8, briques, 83)
	Abords.allee_briques(c, g, Vector2(PORTE.x, PORTAIL.y + 0.85), PORTE + Vector2(0, -0.5), 1.8, briques, 84)
	# Fleurs au pied des murs et de l'allée.
	Abords.plate_bande(c, g, Vector2(-69.0, 59.9), Vector2(-63.6, 59.9), 85, c.m.fleur_rouge)
	Abords.plate_bande(c, g, Vector2(-75.6, 59.9), Vector2(-73.5, 59.9), 86, c.m.fleur_rose)
	Abords.plate_bande(c, g, Vector2(-69.6, 66.2), Vector2(-64.6, 66.2), 87, c.m.fleur_jaune, 0.35)
	Abords.plate_bande(c, g, Vector2(X_CLOTURE - 0.6, 61.0), Vector2(X_CLOTURE - 0.6, 64.4), 88, c.m.fleur_rose)
	# Table et chaises du thé (épisode 12), sous l'arbre du jardin.
	_salon(c, g, Abords.sol(-73.6, 70.8))
	# De l'autre côté du chemin : la haute clôture de planches.
	var vieux_bois: Array = []
	for k in [0.0, 0.06, 0.13]:
		vieux_bois.append(Materiaux.decor(Color(0.66, 0.52, 0.35).darkened(k), {force_pinceau = 0.2, seuil = -0.5, teinte_ombre = Color(0.80, 0.74, 0.72), ligne = 0.018}))
	Abords.cloture_planches(c, g, [Vector2(-56.0, 47.5), Vector2(-54.8, 56.0), Vector2(-54.4, 74.0), Vector2(-55.6, 82.0)], 2.2, vieux_bois, 89)


static func _salon(c, g: Node3D, p: Vector3) -> void:
	var bois := Village._unie(Color(0.42, 0.26, 0.18))
	var nappe := Village._unie(Color(0.95, 0.93, 0.86))
	c._cylindre(g, 0.62, 0.66, 0.05, p + Vector3(0, 0.76, 0), nappe)
	c._cylindre(g, 0.66, 0.60, 0.16, p + Vector3(0, 0.67, 0), nappe)
	c._cylindre(g, 0.06, 0.09, 0.7, p + Vector3(0, 0.36, 0), bois)
	c._cylindre(g, 0.28, 0.34, 0.06, p + Vector3(0, 0.05, 0), bois)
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
		c._boite(g, Vector3(0.045, 0.09, 0.46), o + Vector3(s * 0.2, 1.02, 0), bois)


## Vrai si l'on peut planter là : ni chemin, ni maison, ni allée.
static func _libre(p: Vector2) -> bool:
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < LARGEUR_CHEMIN * 0.5 + 0.35:
			return false
	if Rect2(-76.2, 50.6, 13.6, 11.6).has_point(p) or p.distance_to(Vector2(-73.6, 70.8)) < 1.6:
		return false
	if absf(p.y - PORTAIL.y) < 1.15 and p.x > PORTE.x - 1.2 and p.x < -58.0:
		return false
	return not (absf(p.x - PORTE.x) < 1.1 and p.y > 61.0 and p.y < 68.5) and p.y > 17.5


static func _vegetation(c) -> void:
	var g: StaticBody3D = c._groupe("VegetationThatcher", Vector3.ZERO, 0.0)
	# Les arbres encadrent les deux vues de l'animé : gros tronc devant la clôture, grand arbre à droite du chemin,
	# masses derrière la maison et derrière la clôture de planches.
	var arbres := [[-67.2, 78.6, 1.3], [-53.0, 53.0, 1.3], [-52.6, 66.5, 1.4], [-76.5, 72.5, 1.15], [-80.5, 60.0, 1.4], [-83.0, 47.0, 1.4], [-59.0, 29.0, 1.15],
		[-70.5, 41.5, 1.1], [-51.0, 44.0, 1.1], [-83.0, 74.0, 1.5], [-69.5, 36.5, 1.05]]
	for i in arbres.size():
		c._arbre(g, Abords.sol(arbres[i][0], arbres[i][1]), arbres[i][2], 700 + i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 95
	for q in [[-77.6, 54.0], [-77.4, 57.5], [-78.0, 64.0], [-77.8, 68.0], [-66.0, 74.9], [-70.5, 75.0], [-64.0, 73.6], [-56.8, 45.6], [-56.2, 43.0], [-64.4, 47.0],
			[-68.0, 48.8], [-74.0, 48.6], [-52.8, 61.0], [-52.6, 71.0], [-56.4, 84.0], [-62.6, 81.0], [-55.0, 38.0], [-68.4, 40.0]]:
		c._buisson(g, Abords.sol(q[0], q[1]), rng.randf_range(0.8, 1.35))
	Abords.prairie(c, "PrairieThatcher", Rect2(-84, 32, 36, 56), 360, 96, _libre)
	Abords.herbe_au_pied(c, "HerbeClotures", [Vector2(X_CLOTURE + 0.5, 60.0), Vector2(X_CLOTURE + 0.5, Z_FOND + 0.6), Vector2(X_OUEST, Z_FOND + 0.6)], 0.35, 97, _libre, 7.0)
	Abords.herbe_au_pied(c, "HerbeClotures2", [Vector2(-56.4, 47.5), Vector2(-55.2, 56.0), Vector2(-54.8, 74.0), Vector2(-56.0, 82.0)], 0.4, 98, _libre, 7.0)
	for s in [-1.0, 1.0]:
		var bord: Array = CHEMIN.slice(2).map(func(p: Vector2) -> Vector2: return p + Vector2(s * (LARGEUR_CHEMIN * 0.5 + 0.7), 0))
		Abords.herbe_au_pied(c, "HerbeChemin", bord, 0.6, 99 + int(s), _libre, 7.0)
