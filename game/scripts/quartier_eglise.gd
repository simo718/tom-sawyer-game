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
	_arbres(c)


# --------------------------------------------------------------------------
# L'église
# --------------------------------------------------------------------------

## Modèle Blender (devanture.py, `eglise`) : façade vers +z du modèle, tournée vers +x.
static func _eglise(c) -> void:
	var g: StaticBody3D = c._groupe("Eglise", Vector3(EGLISE.x, hauteur(EGLISE.x, EGLISE.y), EGLISE.y), 90.0)
	var pal: Dictionary = Village.palette_maison(c, Color(0.90, 0.90, 0.86), Color(0.44, 0.36, 0.33), Color(0.93, 0.90, 0.77))
	pal.croix = Village._unie(Color(0.95, 0.90, 0.68))
	pal.porte = Materiaux.decor(Color(0.48, 0.30, 0.20), {seuil = -0.4, ligne = 0.014})
	Village._poser_modele(c, g, "res://modeles/rue/eglise.glb", pal)
	c._collision(g, Vector3(7.0, 8.0, 10.0), Vector3(0, 4.0, 0))
	Abords.perron(c, g, 0.0, 5.0, 6.3, 7.6, 2.3, 0.75, 2.6)


## Fenêtre haute à sommet en pointe (vitre bleu-gris, cadre clair).
static func _fenetre_arc(c, parent: Node3D, pos: Vector3, rot_y: float, l: float, h: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	c._boite(n, Vector3(l + 0.2, h + 0.2, 0.05), Vector3(0, 0, 0.025), c.m.boiserie)
	c._boite(n, Vector3(l, h, 0.05), Vector3(0, 0, 0.06), c.m.vitre)
	c._boite(n, Vector3(0.05, h, 0.03), Vector3(0, 0, 0.09), c.m.boiserie, Vector3.ZERO, 0.0)
	var cadre := PrismMesh.new()
	cadre.size = Vector3(l + 0.2, l * 0.9, 0.05)
	c._mesh(n, cadre, c.m.boiserie, Vector3(0, h * 0.5 + l * 0.45 + 0.1, 0.025))
	var verre := PrismMesh.new()
	verre.size = Vector3(l, l * 0.8, 0.05)
	c._mesh(n, verre, c.m.vitre, Vector3(0, h * 0.5 + l * 0.4 + 0.1, 0.06))


# --------------------------------------------------------------------------
# Le cimetière : stèles grises, barrière blanche, portillon sur le chemin
# --------------------------------------------------------------------------

static func _cimetiere(c) -> void:
	var g: StaticBody3D = c._groupe("Cimetiere", Vector3.ZERO, 0.0)
	var pierre := Materiaux.decor(Color(0.72, 0.70, 0.66), {force_pinceau = 0.1, ligne = 0.02})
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
			var haut := rng.randf_range(0.38, 0.66)
			var lacet := rng.randf_range(-10.0, 10.0)
			var p := Vector3(x, sol, z)
			if rng.randf() < 0.18:
				# Une croix.
				c._boite(g, Vector3(0.12, haut + 0.3, 0.1), p + Vector3(0, (haut + 0.3) * 0.5, 0), pierre, Vector3(0, lacet, 0))
				c._boite(g, Vector3(0.36, 0.1, 0.1), p + Vector3(0, haut * 0.8, 0), pierre, Vector3(0, lacet, 0))
			else:
				c._boite(g, Vector3(0.33, haut, 0.11), p + Vector3(0, haut * 0.5, 0), pierre, Vector3(0, lacet, 0))
				c._cylindre(g, 0.165, 0.165, 0.11, p + Vector3(0, haut, 0), pierre, Vector3(90, 0, lacet))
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
		[Vector2(-118.0, -6.0), 1.6], [Vector2(-86.0, 4.0), 0.9], [Vector2(-102.0, 4.0), 1.0],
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
	Abords.prairie(c, "PrairieEglise", Rect2(-100, -7.5, 24, 17), 230, 310, _libre, 0.22)
	Abords.prairie(c, "PrairieCimetiere", Rect2(-98, -24, 26, 16), 200, 311, _libre, 0.10)
	Abords.plate_bande(c, g, Vector2(-98.6, -8.2), Vector2(-98.6, -6.6), 312, c.m.fleur_blanche)
	Abords.plate_bande(c, g, Vector2(-98.6, -3.4), Vector2(-98.6, -1.8), 313, c.m.fleur_blanche)
	Abords.plate_bande(c, g, Vector2(-87.0, 6.2), Vector2(-83.5, 8.6), 314, c.m.fleur_blanche, 1.0)
	Abords.lisiere(c, [Vector2(-116, 20), Vector2(-117, -22)], 9.0, 302, 4.2)


static func _libre(p: Vector2) -> bool:
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < 2.0:
			return false
	return not Rect2(-109.5, -9.0, 14.0, 8.0).has_point(p) and p.y < 8.5
