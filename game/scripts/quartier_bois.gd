@tool
class_name QuartierBois
extends RefCounted
## Les bois à l'est du chemin du fleuve, avec la clairière de Huck et sa cabane dans l'arbre.
##
## D'après la série (references/lieux/bois-collines, cabane-de-huck) : hauts arbres serrés, sous-bois de buissons, troncs tombés
## dans la clairière ; Huck dort dans de gros tonneaux ; sa cabane est une plate-forme de planches dans un grand arbre, avec une
## cabane à fenêtre à carreaux, au-dessus de la rive, face au fleuve.

## Centre et demi-axes (x, z) du bois.
const CENTRE := Vector2(64.0, 6.0)
const RAYON := Vector2(30.0, 22.0)
## La clairière des tonneaux de Huck.
const CLAIRIERE := Vector2(52.0, -7.0)
const R_CLAIRIERE := 8.0
## L'arbre de la cabane (au bord du fleuve).
## (22/12/2026 : déplacé de x = 60 à x = 73, il poussait À TRAVERS l'entrepôt du débarcadère.)
const ARBRE_CABANE := Vector2(73.0, -19.0)
## Le sentier qui part du chemin du fleuve.
## (Départ avancé le 22/12/2026 : l'anse du fleuve arrive maintenant à z = -14,5 au bout du chemin.)
const SENTIER := [Vector2(16.2, -7.3), Vector2(25.0, -7.8), Vector2(31.0, -12.0), Vector2(38.0, -12.5), Vector2(47.0, -9.0)]
## De la clairière à la cabane.
const SENTIER_CABANE := [Vector2(58.0, -9.0), Vector2(65.0, -11.5), Vector2(71.5, -15.5)]


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("Bois", Vector3.ZERO, 0.0)
	Relief.route(c, g, SENTIER, 1.8, true)
	Relief.route(c, g, SENTIER_CABANE, 1.3)
	_arbres(c, g)
	_clairiere(c, g)
	_cabane(c, g)


static func _sur_sentier(p: Vector2, marge: float) -> bool:
	for sentier in [SENTIER, SENTIER_CABANE]:
		for k in sentier.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, sentier[k], sentier[k + 1]).distance_to(p) < marge:
				return true
	return false


static func _arbres(c, g: StaticBody3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	var pris: Array[Vector2] = []
	var essais := 0
	while pris.size() < 36 and essais < 800:
		essais += 1
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := CENTRE + Vector2(cos(ang) * RAYON.x, sin(ang) * RAYON.y) * r
		if p.distance_to(CLAIRIERE) < R_CLAIRIERE + 1.5 or p.distance_to(ARBRE_CABANE) < 6.0:
			continue
		if p.x < 31.0 or p.y < -22.0:
			continue
		# Pas sur le sentier.
		if _sur_sentier(p, 2.2):
			continue
		var trop_pres := false
		for q in pris:
			if q.distance_to(p) < 4.4:
				trop_pres = true
		if trop_pres:
			continue
		pris.append(p)
	for i in pris.size():
		var p: Vector2 = pris[i]
		var pos := Vector3(p.x, 0, p.y)
		c._arbre(g, pos, rng.randf_range(1.2, 1.9), 700 + i)
		c.positions_arbres.append(pos)
	# Sous-bois : buissons entre les troncs et au bord de la clairière.
	for i in 34:
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := CENTRE + Vector2(cos(ang) * RAYON.x, sin(ang) * RAYON.y) * r
		if p.distance_to(CLAIRIERE) < R_CLAIRIERE - 1.0 or p.x < 31.0 or p.y < -23.0 or _sur_sentier(p, 1.6):
			continue
		c._buisson(g, Vector3(p.x, 0, p.y), rng.randf_range(0.6, 1.1))


## Troncs tombés, tonneaux de Huck, foyer de pierres.
static func _clairiere(c, g: StaticBody3D) -> void:
	var o := Vector3(CLAIRIERE.x, 0, CLAIRIERE.y)
	var bois: ShaderMaterial = c.m.tronc
	# Troncs tombés (couchés dans l'herbe, avec une branche cassée).
	for t in [[Vector3(-4.5, 0, 3.5), 25.0, 3.6], [Vector3(3.5, 0, -3.8), -70.0, 3.0], [Vector3(5.5, 0, 3.0), 95.0, 2.4]]:
		var n := Node3D.new()
		n.position = o + t[0]
		n.rotation_degrees.y = t[1]
		g.add_child(n)
		var l: float = t[2]
		c._cylindre(n, 0.26, 0.34, l, Vector3(0, 0.3, 0), bois, Vector3(0, 0, 90))
		c._cylindre(n, 0.07, 0.12, 1.1, Vector3(-l * 0.2, 0.62, 0.3), bois, Vector3(35, 0, 70))
		c._collision(n, Vector3(l, 0.6, 0.6), Vector3(0, 0.3, 0))
	# Les tonneaux : l'un debout, l'autre couché, ouverture vers la caméra de départ (sud).
	var cercle := Materiaux.decor(Color(0.24, 0.20, 0.22), {ligne = 0.0})
	var sombre := Materiaux.decor(Color(0.16, 0.11, 0.09), {ligne = 0.0})
	var tonneau_debout := Node3D.new()
	tonneau_debout.position = o + Vector3(-0.6, 0, -0.4)
	g.add_child(tonneau_debout)
	c._cylindre(tonneau_debout, 0.58, 0.58, 1.25, Vector3(0, 0.63, 0), c.m.bois_brut)
	for y in [0.3, 0.95]:
		c._cylindre(tonneau_debout, 0.6, 0.6, 0.07, Vector3(0, y, 0), cercle, Vector3.ZERO)
	c._cylindre(tonneau_debout, 0.5, 0.5, 0.03, Vector3(0, 1.26, 0), c.m.tuteur, Vector3.ZERO)
	c._collision(tonneau_debout, Vector3(1.1, 1.25, 1.1), Vector3(0, 0.63, 0))
	var tonneau_couche := Node3D.new()
	tonneau_couche.position = o + Vector3(0.8, 0, 0.5)
	tonneau_couche.rotation_degrees.y = -12.0
	g.add_child(tonneau_couche)
	c._cylindre(tonneau_couche, 0.58, 0.58, 1.3, Vector3(0, 0.58, 0), c.m.bois_brut, Vector3(90, 0, 0))
	for z in [-0.4, 0.4]:
		c._cylindre(tonneau_couche, 0.6, 0.6, 0.07, Vector3(0, 0.58, z), cercle, Vector3(90, 0, 0))
	c._cylindre(tonneau_couche, 0.48, 0.48, 0.04, Vector3(0, 0.58, 0.66), sombre, Vector3(90, 0, 0))  # l'ouverture, sombre
	c._collision(tonneau_couche, Vector3(1.1, 1.1, 1.3), Vector3(0, 0.58, 0))
	# Foyer de pierres à côté.
	var pierre := Materiaux.decor(Color(0.60, 0.58, 0.64), {force_pinceau = 0.1})
	for k in 8:
		var a := TAU * k / 8.0
		c._boite(g, Vector3(0.32, 0.22, 0.26), o + Vector3(-3.2 + cos(a) * 0.65, 0.11, -3.0 + sin(a) * 0.65), pierre, Vector3(0, rad_to_deg(a), 0))
	c._cylindre(g, 0.45, 0.5, 0.05, o + Vector3(-3.2, 0.03, -3.0), sombre, Vector3.ZERO)


## La cabane dans l'arbre : plate-forme de planches, cabane à fenêtre, échelle de barreaux.
static func _cabane(c, g: StaticBody3D) -> void:
	var ox := ARBRE_CABANE.x
	var oz := ARBRE_CABANE.y
	c._arbre(g, Vector3(ox, 0, oz), 2.0, 900)
	c.positions_arbres.append(Vector3(ox, 0, oz))
	var h := 4.6   # hauteur de la plate-forme
	var cab: StaticBody3D = c._groupe("CabaneHuck", Vector3(ox, 0, oz), 0.0)
	var planches: ShaderMaterial = Village._planches(Color(0.52, 0.40, 0.30), 0.14)
	var vieux: ShaderMaterial = Village._unie(Color(0.40, 0.30, 0.24))
	# Plate-forme (vers le fleuve, -z) posée sur des poutres obliques qui partent du tronc.
	c._boite(cab, Vector3(4.6, 0.18, 4.2), Vector3(0, h, -1.6), c.m.plancher)
	for s in [-1.0, 1.0]:
		c._tige(cab, Vector3(s * 0.3, h - 1.6, -0.2), Vector3(s * 1.8, h - 0.1, -2.8), 0.1, 0.09, c.m.tronc)
		c._boite(cab, Vector3(0.12, 1.0, 0.1), Vector3(s * 2.15, h + 0.55, -3.65), vieux)
	c._boite(cab, Vector3(4.6, 0.1, 0.1), Vector3(0, h + 1.0, -3.65), vieux)
	# La cabane au fond (côté +z), ouverte sur la plate-forme : murs, toit en pente, fenêtre à carreaux.
	c._boite(cab, Vector3(3.2, 2.5, 0.12), Vector3(0.2, h + 1.34, 0.45), planches)         # mur du fond
	c._boite(cab, Vector3(0.12, 2.5, 2.3), Vector3(-1.4, h + 1.34, -0.65), planches)       # mur gauche
	c._boite(cab, Vector3(0.12, 2.5, 2.3), Vector3(1.8, h + 1.34, -0.65), planches)        # mur droit
	c._boite(cab, Vector3(3.9, 0.12, 2.9), Vector3(0.2, h + 2.75, -0.7), vieux, Vector3(-9.0, 0, 0))  # toit
	c._fenetre(cab, Vector3(1.8, h + 1.5, -0.65), 90.0, 1.0, 1.2, null)
	# Échelle de barreaux le long du tronc.
	for s in [-0.35, 0.35]:
		c._boite(cab, Vector3(0.07, h + 0.4, 0.07), Vector3(s + 0.9, (h + 0.4) * 0.5, 0.9), vieux)
	for k in int(h / 0.45):
		c._boite(cab, Vector3(0.8, 0.06, 0.06), Vector3(0.9, 0.35 + k * 0.45, 0.9), vieux, Vector3.ZERO, 0.0)
	# Rien ne bloque Tom sous la plate-forme ; le tronc a déjà sa collision (arbre).
