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
## Le cimetière (rectangle x, z) : sur le plateau, donc plat.
const CIMETIERE := Rect2(-97.0, -17.0, 14.0, 9.0)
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
	var fleurs: Array = []
	var sol := hauteur(CIMETIERE.position.x, CIMETIERE.position.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1840
	var lignes := 4
	var colonnes := 7
	for i in lignes:
		for j in colonnes:
			if rng.randf() < 0.12:
				continue
			var x := CIMETIERE.position.x + 1.6 + j * (CIMETIERE.size.x - 3.2) / (colonnes - 1) + rng.randf_range(-0.3, 0.3)
			var z := CIMETIERE.position.y + 1.4 + i * (CIMETIERE.size.y - 3.4) / (lignes - 1) + rng.randf_range(-0.3, 0.3)
			var lacet := rng.randf_range(-9.0, 9.0)
			var modele: String = ["stele_a", "stele_b", "stele_a", "stele_c", "stele_d", "stele_b", "croix"][rng.randi() % 7]
			var corps := Vector3(0.6, 1.0, 0.3)
			Village.accessoire(c, g, modele, Vector3(x, sol - 0.02, z), lacet, corps, rng.randf_range(0.95, 1.2) if modele != "croix" else 0.8)
			if rng.randf() < 0.45:  # un bouquet au pied de la pierre
				for k in 7:
					fleurs.append([Vector3(x + rng.randf_range(-0.22, 0.22), sol + rng.randf_range(0.1, 0.28), z + rng.randf_range(0.24, 0.42)), Vector3.UP, rng.randf_range(0.05, 0.08), rng.randf(), rng.randf()])
	c._cartes(g, fleurs.slice(0, fleurs.size() / 2), c.m.fleur_blanche)
	c._cartes(g, fleurs.slice(fleurs.size() / 2), c.m.fleur_rose)
	# Barrière blanche tout autour, avec une ouverture côté chemin (milieu du côté sud, z grand).
	var r := CIMETIERE
	var a := Vector3(r.position.x, sol, r.position.y)
	var b := Vector3(r.end.x, sol, r.position.y)
	var d := Vector3(r.position.x, sol, r.end.y)
	var e := Vector3(r.end.x, sol, r.end.y)
	var milieu := (d.x + e.x) * 0.5
	c._palissade(g, a, b, 0.9)
	c._palissade(g, a, d, 0.9)
	c._palissade(g, b, e, 0.9)
	c._palissade(g, d, Vector3(milieu - 1.0, sol, d.z), 0.9)
	c._palissade(g, Vector3(milieu + 1.0, sol, e.z), e, 0.9)


# --------------------------------------------------------------------------
# Arbres et buissons de la colline
# --------------------------------------------------------------------------

static func _arbres(c) -> void:
	var g: StaticBody3D = c._groupe("CollineArbres", Vector3.ZERO, 0.0)
	var places := [
		[Vector2(-114.0, -14.0), 1.5], [Vector2(-112.0, 0.0), 1.3], [Vector2(-106.0, -20.0), 1.4],
		[Vector2(-96.0, -22.0), 1.2], [Vector2(-86.0, -22.0), 1.3], [Vector2(-78.0, -17.0), 1.1],
		[Vector2(-118.0, -6.0), 1.6], [Vector2(-80.5, -1.5), 0.95], [Vector2(-107.0, 8.0), 1.0],
	]
	for i in places.size():
		var p: Vector2 = places[i][0]
		var pos := Vector3(p.x, hauteur(p.x, p.y), p.y)
		c._arbre(g, pos, places[i][1], 300 + i)
		c.positions_arbres.append(pos)
	for p in [Vector2(-100.0, 0.5), Vector2(-92.0, -20.0), Vector2(-110.0, -3.0), Vector2(-82.0, 1.0)]:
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
	Abords.lisiere(c, [Vector2(-116, 20), Vector2(-117, -22)], 9.0, 302, 4.2, Village.TROUEE)


static func _libre(p: Vector2) -> bool:
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < 2.0:
			return false
	return not Rect2(-109.5, -9.0, 14.0, 8.0).has_point(p) and p.y < 8.5
