@tool
class_name QuartierDouglas
extends RefCounted
## Le manoir de la veuve Douglas, près de l'école (references/lieux/maison-veuve-douglas) : brique rouge, corniches blanches, toit vert
## à la Mansart avec balustrade, grille de fer forgé, allée pavée entre des haies, vases de fleurs. Façade vers le village (-z).

const MANOIR := Vector2(42.0, 58.0)
const Z_GRILLE := 40.0
const CHEMIN := [Vector2(39.0, 14.0), Vector2(39.5, 24.0), Vector2(41.6, 32.5), Vector2(42.0, 39.5)]


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("ManoirDouglas", Vector3(MANOIR.x, 0, MANOIR.y), 180.0)
	var pal: Dictionary = Village.palette_maison(c, Color(0.63, 0.31, 0.24), Color(0.27, 0.40, 0.33), Color(0.92, 0.91, 0.86))
	pal.mur = Materiaux.decor(Color(0.70, 0.36, 0.26), {motif = 4, pas_motif = 0.11, force_motif = 0.26, seuil = -0.4, force_pinceau = 0.16, force_taches = 0.12, ligne = 0.018})
	pal.toit = Materiaux.decor(Color(0.36, 0.50, 0.37), {motif = 7, pas_motif = 0.26, force_motif = 0.35, force_pinceau = 0.14, teinte_ombre = Color(0.74, 0.76, 0.78)})
	pal.socle = Materiaux.decor(Color(0.80, 0.77, 0.69), {force_pinceau = 0.12, seuil = -0.3})
	pal.fondation = Village._unie(Color(0.82, 0.80, 0.73))
	pal.pot = Village.mats_accessoires().pierre
	pal.porte = Materiaux.decor(Color(0.17, 0.25, 0.21), {seuil = -0.4, ligne = 0.014})
	pal.volet = Materiaux.decor(Color(0.24, 0.40, 0.29), {seuil = -0.4, ligne = 0.012, force_pinceau = 0.14})
	pal.volet_fin = Materiaux.decor(Color(0.12, 0.23, 0.18), {ligne = 0.0})
	Village._poser_modele(c, g, "res://modeles/rue/manoir_douglas.glb", pal)
	# Le lierre a gagné le coin est de la façade.
	Abords.grimpant(c, g, [Vector3(-7.75, 0.1, 5.04), Vector3(-7.7, 3.0, 5.04), Vector3(-7.75, 5.6, 5.04), Vector3(-7.6, 7.2, 5.04)], Vector3(0, 0, 1), 0.42, 865, null, 46.0)
	Abords.grimpant(c, g, [Vector3(-7.7, 4.2, 5.1), Vector3(-6.2, 4.45, 5.1), Vector3(-4.6, 4.3, 5.1), Vector3(-3.6, 4.55, 5.1)], Vector3(0, 0, 1), 0.2, 866, null, 34.0)
	Abords.grimpant(c, g, [Vector3(-8.05, 0.1, 4.6), Vector3(-8.05, 3.8, 3.9), Vector3(-8.05, 6.4, 4.4)], Vector3(-1, 0, 0), 0.6, 867, null, 46.0)
	c._collision(g, Vector3(16.0, 10.0, 10.0), Vector3(0, 5.0, 0))
	c._collision(g, Vector3(5.4, 10.0, 2.6), Vector3(0, 5.0, 5.6))
	Abords.perron(c, g, 0.0, 6.9, 8.9, 10.8, 3.3, 1.2, 4.8)
	var a: StaticBody3D = c._groupe("JardinDouglas", Vector3.ZERO, 0.0)
	Relief.route(c, a, CHEMIN, 3.2, true, 0.07, [3.2, 3.2, 8.5, 6.0])
	# Devant la grille, la terre s'élargit : les voitures y font demi-tour.
	# La grille : pans de 3 m de part et d'autre de l'entrée, puis haies sur les côtés.
	var fer := Materiaux.decor(Color(0.13, 0.12, 0.13), {ligne = 0.0, force_pinceau = 0.05})
	for s in [-1.0, 1.0]:
		for k in 4:
			var p: StaticBody3D = c._groupe("Grille", Vector3(MANOIR.x + s * (3.6 + k * 3.0), 0, Z_GRILLE), 0.0 if s > 0.0 else 180.0)
			Village._poser_modele(c, p, "res://modeles/rue/grille_douglas.glb", {fer = fer, socle = pal.socle, fondation = pal.fondation, brique = pal.mur})
			c._collision(p, Vector3(3.2, 2.4, 0.4), Vector3(0, 1.2, 0))
		# Portail ouvragé grand ouvert vers le chemin, lanternes sur les piliers.
		var bat: StaticBody3D = c._groupe("PortailDouglas", Vector3(MANOIR.x + s * 1.8, 0, Z_GRILLE - 0.1), 78.0 if s > 0.0 else 102.0)
		Village._poser_modele(c, bat, "res://modeles/rue/portail_douglas.glb", {fer = Materiaux.effacable(fer.duplicate())})
		c._collision(bat, Vector3(1.75, 2.2, 0.12), Vector3(0.87, 1.1, 0))
		for k in [1]:
			Village.accessoire(c, a, "lampe_pilier", Vector3(MANOIR.x + s * (2.1 + k * 3.0), 2.3, Z_GRILLE))
		var xc: float = MANOIR.x + s * 14.4
		Abords.haie(c, a, Vector2(xc, Z_GRILLE), Vector2(xc, MANOIR.y + 6.0), 850 + int(s), 1.4, 0.9)
		# Haies basses et fleurs le long de l'allée, vases au pied du perron.
		Abords.haie(c, a, Vector2(MANOIR.x + s * 2.1, Z_GRILLE + 1.4), Vector2(MANOIR.x + s * 2.1, 46.2), 853 + int(s), 0.6, 0.55)
		Abords.plate_bande(c, a, Vector2(MANOIR.x + s * 2.9, Z_GRILLE + 1.4), Vector2(MANOIR.x + s * 2.9, 46.2), 856 + int(s), c.m.fleur_rouge if s > 0 else c.m.fleur_rose, 0.6)
		Abords.plate_bande(c, a, Vector2(MANOIR.x + s * 3.2, 52.2), Vector2(MANOIR.x + s * 7.8, 52.2), 859 + int(s), c.m.fleur_blanche)
		var fleurs: Array = []
		var rng := RandomNumberGenerator.new()
		rng.seed = 860 + int(s)
		for k in 18:
			fleurs.append([Vector3(MANOIR.x + s * 2.25 + rng.randf_range(-0.3, 0.3), 1.6 + rng.randf_range(0.0, 0.35), MANOIR.y - 10.8 + rng.randf_range(-0.3, 0.3)), Vector3.UP, rng.randf_range(0.07, 0.11), rng.randf(), rng.randf()])
		c._cartes(a, fleurs, c.m.fleur_rouge)
		c._collision(a, Vector3(1.2, 1.6, 0.7), Vector3(MANOIR.x + s * 2.15, 0.8, 47.2))   # touche le perron : Tom se coinçait entre les deux
	# La pelouse : fontaine d'un côté, banc et rosiers de l'autre ; deux gros rosiers devant la grille.
	Village.accessoire(c, a, "fontaine", Vector3(35.6, 0, 46.2), 0.0, Vector3(2.5, 1.0, 2.5))
	Village.accessoire(c, a, "banc", Vector3(48.6, 0, 47.6), 200.0, Vector3(1.7, 0.8, 0.5))
	Abords.massif(c, a, Vector2(48.2, 44.2), Vector2(2.0, 0.9), 890, [c.m.fleur_rose, c.m.fleur_rouge, c.m.fleur_blanche])
	Abords.massif(c, a, Vector2(35.6, 43.6), Vector2(1.6, 0.6), 891, [c.m.fleur_bleue, c.m.fleur_blanche])
	for q in [[47.4, 38.4, 1.15, c.m.fleur_rouge], [36.4, 38.3, 1.2, c.m.fleur_blanche]]:
		var p := Vector3(q[0], 0, q[1])
		c._buisson(a, p, q[2])
		var rng := RandomNumberGenerator.new()
		rng.seed = int(q[0])
		var roses: Array = []
		for k in 30:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 1.0), rng.randf_range(-1.0, 0.7)).normalized()
			roses.append([p + Vector3(0, 0.45, 0) * q[2] + d * Vector3(0.92, 0.72, 0.72) * q[2], d, rng.randf_range(0.08, 0.12), rng.randf(), rng.randf()])
		c._cartes(a, roses, q[3])
	var paves := [Village._unie(Color(0.74, 0.68, 0.60)), Village._unie(Color(0.68, 0.61, 0.54)), Village._unie(Color(0.79, 0.73, 0.64))]
	Abords.allee_briques(c, a, Vector2(MANOIR.x, Z_GRILLE - 0.4), Vector2(MANOIR.x, 47.0), 2.8, paves, 862)
	var i := 0
	for q in [[30.5, 47.0, 1.3], [54.0, 46.0, 1.35], [31.0, 63.0, 1.5], [53.5, 64.0, 1.45], [42.0, 68.5, 1.5], [35.0, 34.0, 1.2], [49.0, 33.0, 1.25], [36.0, 69.0, 1.3], [48.5, 70.0, 1.4]]:
		c._arbre(a, Vector3(q[0], 0, q[1]), q[2], 870 + i)
		i += 1
	for q in [[34.6, 51.2], [49.4, 51.2], [33.2, 55.0], [50.8, 56.0], [32.0, 41.6], [52.5, 41.6], [33.4, 37.6], [51.0, 37.8]]:
		c._buisson(a, Vector3(q[0], 0, q[1]), 1.0)
	Abords.prairie(c, "PrairieDouglas", Rect2(29, 40.5, 26, 11.5), 140, 880, _libre, 0.2)
	for s in [-1.0, 1.0]:
		Abords.herbe_au_pied(c, "HerbeDouglas", CHEMIN.map(func(p: Vector2) -> Vector2: return p + Vector2(s * 2.3, 2.5)), 0.6, 881 + int(s), _libre, 6.0)


static func _libre(p: Vector2) -> bool:
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < (1.9 if p.y < 26.0 else 4.6):
			return false
	if p.distance_to(Vector2(35.6, 46.2)) < 1.5:
		return false
	return p.y < 52.0 and (absf(p.x - MANOIR.x) > 3.3 or p.y < Z_GRILLE - 1.0)
