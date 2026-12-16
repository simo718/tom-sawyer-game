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
const CHEMIN := [Vector2(-75.0, 10.5), Vector2(-83.0, 6.0), Vector2(-89.0, 2.0), Vector2(-94.0, -1.5), Vector2(-98.0, -4.5)]


static func hauteur(x: float, z: float) -> float:
	return Relief.hauteur(x, z)


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("Colline", Vector3.ZERO, 0.0)
	Relief.terrain(c, g, "eglise")
	Relief.route(c, g, CHEMIN)
	_eglise(c)
	_cimetiere(c)
	_arbres(c)


# --------------------------------------------------------------------------
# L'église
# --------------------------------------------------------------------------

static func _eglise(c) -> void:
	var W := 7.0
	var D := 10.0
	var H := 4.6
	var mur: ShaderMaterial = Village._planches(Color(0.84, 0.87, 0.96))
	var toit := Materiaux.decor(Color(0.34, 0.26, 0.34), {force_pinceau = 0.12, motif = 1, pas_motif = 0.22, force_motif = 0.35,
		motif_partout = true})
	var jaune := Village._unie(Color(0.90, 0.84, 0.58))
	var sol := hauteur(EGLISE.x, EGLISE.y)
	var g: StaticBody3D = c._groupe("Eglise", Vector3(EGLISE.x, sol - 0.2, EGLISE.y), 90.0)
	c._boite(g, Vector3(W + 0.3, 0.9, D + 0.3), Vector3(0, 0.45, 0), c.m.fondation)
	c._boite(g, Vector3(W, H - 0.7, D), Vector3(0, 0.7 + (H - 0.7) * 0.5, 0), mur)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			c._boite(g, Vector3(0.2, H - 0.7, 0.2), Vector3(sx * W * 0.5, 0.7 + (H - 0.7) * 0.5, sz * D * 0.5), c.m.boiserie)
	var montee: float = c._toit(g, W, D, H, 52.0, mur, toit, 0.45, jaune)
	c._collision(g, Vector3(W, H + montee * 0.7, D), Vector3(0, (H + montee * 0.7) * 0.5, 0))
	# Façade (vers +z local) : porte à double battant, grande fenêtre en arc, deux fenêtres hautes.
	var zf := D * 0.5
	c._porte(g, Vector3(0, 0.9, zf))
	c._boite(g, Vector3(2.0, 0.12, 0.8), Vector3(0, 0.6, zf + 0.4), c.m.plancher)
	c._boite(g, Vector3(2.4, 0.12, 0.8), Vector3(0, 0.45, zf + 0.75), c.m.plancher)
	c._boite(g, Vector3(2.8, 0.12, 0.8), Vector3(0, 0.3, zf + 1.1), c.m.plancher)
	for x in [-2.0, 2.0]:
		_fenetre_arc(c, g, Vector3(x, 2.9, zf), 0.0, 0.8, 2.0)
	_fenetre_arc(c, g, Vector3(0, H + 0.9, zf), 0.0, 1.0, 2.2)
	# Flancs : fenêtres hautes en arc.
	for s in [-1.0, 1.0]:
		for fz in [-3.2, -0.6, 2.0]:
			_fenetre_arc(c, g, Vector3(s * W * 0.5, 2.9, fz), 90.0 * s, 0.8, 2.0)
	# Clocheton à croix sur le faîte, côté façade.
	var tour := Node3D.new()
	tour.position = Vector3(0, H + montee - 0.6, zf - 1.5)
	g.add_child(tour)
	c._boite(tour, Vector3(2.0, 2.6, 2.0), Vector3(0, 1.3, 0), mur)
	for s in [-1.0, 1.0]:
		c._boite(tour, Vector3(0.12, 2.6, 0.12), Vector3(s * 0.95, 1.3, 0.95), jaune)
	c._boite(tour, Vector3(1.0, 1.5, 0.06), Vector3(0, 1.45, 1.03), c.m.porte)  # l'ouverture sombre du clocher
	c._boite(tour, Vector3(2.2, 0.2, 2.2), Vector3(0, 2.6, 0), jaune)
	var fleche := PrismMesh.new()
	fleche.size = Vector3(2.2, 2.6, 2.2)
	c._mesh(tour, fleche, toit, Vector3(0, 4.0, 0))
	c._boite(tour, Vector3(0.1, 1.3, 0.1), Vector3(0, 6.0, 0), jaune, Vector3.ZERO, 0.0)
	c._boite(tour, Vector3(0.6, 0.1, 0.1), Vector3(0, 6.25, 0), jaune, Vector3.ZERO, 0.0)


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
	var pierre := Materiaux.decor(Color(0.66, 0.66, 0.76), {force_pinceau = 0.1, ligne = 0.02})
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
			var haut := rng.randf_range(0.5, 0.85)
			var lacet := rng.randf_range(-10.0, 10.0)
			var p := Vector3(x, sol, z)
			if rng.randf() < 0.18:
				# Une croix.
				c._boite(g, Vector3(0.12, haut + 0.3, 0.1), p + Vector3(0, (haut + 0.3) * 0.5, 0), pierre, Vector3(0, lacet, 0))
				c._boite(g, Vector3(0.45, 0.12, 0.1), p + Vector3(0, haut * 0.8, 0), pierre, Vector3(0, lacet, 0))
			else:
				c._boite(g, Vector3(0.42, haut, 0.12), p + Vector3(0, haut * 0.5, 0), pierre, Vector3(0, lacet, 0))
				c._cylindre(g, 0.21, 0.21, 0.12, p + Vector3(0, haut, 0), pierre, Vector3(90, 0, lacet))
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
