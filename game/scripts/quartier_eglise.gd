@tool
class_name QuartierEglise
extends RefCounted
## La colline de l'église, avec son cimetière, à l'ouest de la rue principale.
##
## D'après la série (references/lieux/eglise, cimetiere) : petite église en planches blanc-bleu, toit sombre très pentu,
## pignon à fenêtres en arc, clocheton à croix ; à côté, un cimetière aux stèles grises entouré d'une barrière blanche,
## et un chemin de terre qui y monte depuis le village.
##
## C'est le premier relief du jeu : le reste du sol est plat. `hauteur(x, z)` donne l'altitude du sol, pour poser
## des objets ou des personnages dessus.

## La colline elle-même est dans relief.gd (id « eglise »).
## Position de l'église (centre du plan au sol) ; sa façade regarde +x.
const EGLISE := Vector2(-104.0, -5.0)
## Le cimetière (rectangle x, z) : un grand pré derrière l'église, qui descend un peu vers le fleuve (ép. 39 06:48, 46 06:12).
const CIMETIERE := Rect2(-101.0, -25.0, 25.0, 16.0)
## Le grand arbre mort couvert de mousse (ép. 38 15:57, 39 06:48).
const ARBRE_MORT := Vector2(-86.5, -18.5)
## Le chemin de terre qui monte de la rue au parvis.
const CHEMIN := [Vector2(-71.0, 13.0), Vector2(-76.0, 10.2), Vector2(-83.0, 6.0), Vector2(-89.0, 2.0), Vector2(-94.0, -1.5), Vector2(-98.0, -4.5)]


static func hauteur(x: float, z: float) -> float:
	return Relief.hauteur(x, z)


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("Colline", Vector3.ZERO, 0.0)
	Relief.terrain(c, g, "eglise")
	Relief.route(c, g, CHEMIN, 3.4, true)
	_eglise(c)
	_cimetiere(c)
	c.m.feuilles_arbre = c.m.feuilles_soleil
	c.m.coeur = c.m.coeur_soleil
	var ecorce: Material = c.m.tronc
	c.m.tronc = c.m.tronc_soleil
	_arbres(c)
	c.m.erase("feuilles_arbre")
	c.m.erase("coeur")
	c.m.tronc = ecorce


# --------------------------------------------------------------------------
# L'église
# --------------------------------------------------------------------------

## Modèle Blender (devanture.py, `eglise`) : façade vers +z du modèle, tournée vers +x.
static func _eglise(c) -> void:
	var g: StaticBody3D = c._groupe("Eglise", Vector3(EGLISE.x, hauteur(EGLISE.x, EGLISE.y), EGLISE.y), 90.0)
	var pal: Dictionary = Village.palette_maison(c, Color(0.94, 0.89, 0.77), Color(0.29, 0.23, 0.24), Color(0.93, 0.90, 0.77))
	pal.mur = Village._planches(Color(0.94, 0.89, 0.77), 0.25)
	pal.socle = Materiaux.decor(Color(0.70, 0.62, 0.52), {ligne = 0.014, force_pinceau = 0.1, motif = 5, matiere = c.TEX_PIERRES, pas_motif = 2.6, force_motif = 0.9, teinte_ombre = c.OMBRE_CHAUDE})
	pal.plancher = Village.mats_accessoires().bordure
	pal.cloche = Materiaux.decor(Color(0.72, 0.52, 0.20), {seuil = -0.1, ligne = 0.014})
	pal.ombre = Materiaux.decor(Color(0.30, 0.25, 0.24), {ligne = 0.0})
	pal.croix = Village._unie(Color(0.95, 0.90, 0.68))
	pal.porte = Materiaux.decor(Color(0.48, 0.30, 0.20), {seuil = -0.4, ligne = 0.014})
	Village._poser_modele(c, g, "res://modeles/rue/eglise.glb", pal)
	c._collision(g, Vector3(7.0, 8.0, 10.0), Vector3(0, 4.0, 0))
	Abords.perron(c, g, 0.0, 5.0, 6.3, 7.6, 2.3, 0.75, 2.6)


# --------------------------------------------------------------------------
# Le cimetière : stèles grises, barrière blanche, portillon sur le chemin
# --------------------------------------------------------------------------

static func _cimetiere(c) -> void:
	var g: StaticBody3D = c._groupe("Cimetiere", Vector3.ZERO, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1840
	var blanc := Materiaux.decor(Color(0.90, 0.89, 0.83), {force_pinceau = 0.18, taille_pinceau = 0.3, force_taches = 0.14, ligne = 0.014, teinte_ombre = Color(0.74, 0.72, 0.78)})
	var fleurs: Array = []
	# Petites stèles et croix blanches, éparses et un peu penchées, avec de grands vides entre elles.
	var r := CIMETIERE
	for i in 6:
		for j in 9:
			if rng.randf() < 0.22:
				continue
			var x := r.position.x + 1.5 + j * (r.size.x - 3.0) / 8.0 + rng.randf_range(-0.7, 0.7) + (0.7 if i % 2 == 1 else -0.3)
			var z := r.position.y + 1.4 + i * (r.size.y - 3.0) / 5.0 + rng.randf_range(-0.5, 0.5)
			if Vector2(x, z).distance_to(ARBRE_MORT) < 1.8:
				continue
			var sol := hauteur(x, z)
			var lacet := rng.randf_range(-14.0, 14.0)
			if rng.randf() < 0.36:
				var n := Node3D.new()
				n.position = Vector3(x, sol - 0.04, z)
				n.rotation_degrees = Vector3(rng.randf_range(-6, 6), lacet, rng.randf_range(-9, 9))
				g.add_child(n)
				var h := rng.randf_range(0.7, 1.0)
				c._boite(n, Vector3(0.13, h, 0.09), Vector3(0, h * 0.5, 0), blanc)
				c._boite(n, Vector3(0.52, 0.12, 0.08), Vector3(0, h * 0.72, 0), blanc)
				c._collision(g, Vector3(0.5, 1.0, 0.25), Vector3(x, sol + 0.5, z))
			else:
				var modele: String = ["stele_a", "stele_b", "stele_c", "stele_d"][rng.randi() % 4]
				Village.accessoire(c, g, modele, Vector3(x, sol - 0.04, z), lacet, Vector3(0.55, 0.9, 0.3), rng.randf_range(0.7, 1.05))
			if rng.randf() < 0.14:  # quelques fleurs, pas partout
				for k in 6:
					fleurs.append([Vector3(x + rng.randf_range(-0.22, 0.22), sol + rng.randf_range(0.08, 0.22), z + rng.randf_range(0.24, 0.42)), Vector3.UP, rng.randf_range(0.05, 0.07), rng.randf(), rng.randf()])
	c._cartes(g, fleurs, c.m.fleur_blanche)
	# La barrière de bois à deux lisses, qui suit la pente, ouverte du côté du chemin (z grand).
	var bois: Material = Materiaux.decor(Color(0.62, 0.48, 0.30), {force_pinceau = 0.2, taille_pinceau = 0.3, force_taches = 0.14, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.016})
	var coins := [Vector2(r.position.x, r.end.y), r.position, Vector2(r.end.x, r.position.y), r.end]
	var bouts := [[coins[0], coins[1]], [coins[1], coins[2]], [coins[2], coins[3]], [coins[3], Vector2(-90.5, r.end.y)], [Vector2(-93.0, r.end.y), coins[0]]]
	for seg: Array in bouts:
		var da: Vector2 = seg[0]
		var vers: Vector2 = seg[1]
		var nb := maxi(1, int(round(da.distance_to(vers) / 2.1)))
		for k in nb + 1:
			var q := da.lerp(vers, k / float(nb))
			var p := Vector3(q.x, hauteur(q.x, q.y), q.y)
			c._boite(g, Vector3(0.14, 1.2, 0.14), p + Vector3(0, 0.55, 0), bois, Vector3(rng.randf_range(-4, 4), rng.randf_range(-20, 20), rng.randf_range(-4, 4)))
			if k == nb:
				continue
			var q2 := da.lerp(vers, (k + 1) / float(nb))
			var p2 := Vector3(q2.x, hauteur(q2.x, q2.y), q2.y)
			for y: float in [0.45, 0.88]:
				c._tige(g, p + Vector3(0, y + rng.randf_range(-0.05, 0.05), 0), p2 + Vector3(0, y + rng.randf_range(-0.05, 0.05), 0), 0.05, 0.045, bois)
			var d := Vector2(q2 - q)
			c._collision(g, Vector3(d.length(), 1.6, 0.14), (p + p2) * 0.5 + Vector3(0, 0.7, 0), Vector3(0, rad_to_deg(-d.angle()), 0))
	_arbre_mort(c, g)


## Un vieux tronc tordu sans une feuille, avec des mèches de mousse qui pendent.
static func _arbre_mort(c, g: StaticBody3D) -> void:
	var bois: Material = Materiaux.decor(Color(0.40, 0.33, 0.28), {force_pinceau = 0.3, taille_pinceau = 0.4, force_taches = 0.22, teinte_ombre = Color(0.70, 0.64, 0.66), ligne = 0.02})
	var mousse := Materiaux.decor(Color(0.55, 0.60, 0.46), {ligne = 0.0, force_pinceau = 0.2})
	var rng := RandomNumberGenerator.new()
	rng.seed = 388
	var pied := Abords.sol(ARBRE_MORT.x, ARBRE_MORT.y, -0.1)
	var fourche := pied + Vector3(0.35, 2.3, 0.1)
	c._tige(g, pied, pied + Vector3(0.0, 1.2, 0.0), 0.46, 0.33, bois)
	c._tige(g, pied + Vector3(0.0, 1.2, 0.0), fourche, 0.33, 0.27, bois)
	for k in 5:  # les racines
		var a := TAU * k / 5.0 + 0.4
		c._tige(g, pied + Vector3(0, 0.45, 0), pied + Vector3(cos(a) * 0.85, 0.02, sin(a) * 0.85), 0.16, 0.05, bois)
	for b: Vector3 in [Vector3(-2.3, 1.5, 0.3), Vector3(1.9, 1.9, -0.4), Vector3(0.1, 2.8, 0.5), Vector3(-0.9, 2.4, -1.2), Vector3(1.2, 1.0, 1.3)]:
		var coude := fourche + b * 0.55 + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, 0.4), rng.randf_range(-0.3, 0.3))
		var bout := fourche + b + Vector3(0, rng.randf_range(0.1, 0.6), 0)
		c._tige(g, fourche, coude, 0.2, 0.11, bois)
		c._tige(g, coude, bout, 0.11, 0.035, bois)
		for k in 3:
			var depart := coude.lerp(bout, rng.randf())
			var fin := depart + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.1, 0.9), rng.randf_range(-0.8, 0.8))
			c._tige(g, depart, fin, 0.045, 0.01, bois)
		for k in 5:
			var p := fourche.lerp(coude, rng.randf()) if k < 2 else coude.lerp(bout, rng.randf())
			var l := rng.randf_range(0.25, 0.8)
			c._tige(g, p, p - Vector3(rng.randf_range(-0.06, 0.06), l, 0), 0.022, 0.004, mousse)
	c._collision(g, Vector3(0.7, 3.0, 0.7), pied + Vector3(0, 1.5, 0))


# --------------------------------------------------------------------------
# Arbres et buissons de la colline
# --------------------------------------------------------------------------

static func _arbres(c) -> void:
	var g: StaticBody3D = c._groupe("CollineArbres", Vector3.ZERO, 0.0)
	var places := [
		[Vector2(-114.0, -14.0), 1.5], [Vector2(-112.0, 0.0), 1.3], [Vector2(-106.0, -20.0), 1.4],
		[Vector2(-72.5, -18.0), 1.1],
		[Vector2(-118.0, -6.0), 1.6], [Vector2(-80.5, -1.5), 0.95], [Vector2(-107.0, 8.0), 1.0],
	]
	for i in places.size():
		var p: Vector2 = places[i][0]
		var pos := Vector3(p.x, hauteur(p.x, p.y), p.y)
		c._arbre(g, pos, places[i][1], 300 + i)
		c.positions_arbres.append(pos)
	for p in [Vector2(-100.0, 0.5), Vector2(-110.0, -3.0), Vector2(-82.0, 1.0)]:
		c._buisson(g, Vector3(p.x, hauteur(p.x, p.y), p.y), 0.8)
	for p in [Vector2(-97.5, -9.8), Vector2(-108.5, 2.0), Vector2(-99.5, 3.0), Vector2(-91.0, 6.5), Vector2(-79.0, -6.0), Vector2(-88.0, -4.6)]:
		c._buisson(g, Vector3(p.x, hauteur(p.x, p.y), p.y), 0.95)
	Abords.prairie(c, "PrairieEglise", Rect2(-100, -7.5, 24, 17), 330, 310, _libre, 0.11)
	Abords.prairie(c, "PrairieCimetiere", Rect2(-98, -24, 26, 16), 200, 311, _libre, 0.10)
	for q in [[-93.5, 3.6, 0.45], [-90.3, 5.2, 0.28], [-99.6, 0.9, 0.38], [-84.0, 2.6, 0.5], [-79.5, 11.4, 0.4]]:
		Abords.rocher(c, g, Abords.sol(q[0], q[1]), q[2], int(q[2] * 100.0) + 31, Village.mats_accessoires().pierre)
	Abords.plate_bande(c, g, Vector2(-98.6, -8.2), Vector2(-98.6, -6.6), 312, c.m.fleur_blanche)
	Abords.plate_bande(c, g, Vector2(-98.6, -3.4), Vector2(-98.6, -1.8), 313, c.m.fleur_blanche)
	Abords.plate_bande(c, g, Vector2(-87.0, 6.2), Vector2(-83.5, 8.6), 314, c.m.fleur_blanche, 1.0)
	# Les bois sombres derrière le cimetière.
	Abords.lisiere(c, [Vector2(-110, -28.0), Vector2(-74, -28.0)], 2.0, 303, 3.6)
	Abords.lisiere(c, [Vector2(-116, 20), Vector2(-117, -22)], 9.0, 302, 4.2, Village.TROUEE)


static func _libre(p: Vector2) -> bool:
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < 2.0:
			return false
	return not Rect2(-109.5, -9.0, 14.0, 8.0).has_point(p) and p.y < 8.5
