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
## (28/12/2026 : reculée au coeur du bois ; à z = -7 l'entrepôt du quai se dressait à cinq mètres de la cachette.)
const CLAIRIERE := Vector2(54.0, 1.0)
const R_CLAIRIERE := 8.0
## L'arbre de la cabane (au bord du fleuve).
## (22/12/2026 : déplacé de x = 60 à x = 73, il poussait À TRAVERS l'entrepôt du débarcadère.)
const ARBRE_CABANE := Vector2(85.0, -18.0)
## Rien ne pousse sur les trois entrepôts du quai ni dans leur cour de terre.
const ENTREPOT_LIBRE := Rect2(34.0, -26.0, 35.0, 19.0)
## Le sentier qui part du chemin du fleuve.
## (Départ avancé le 22/12/2026 : l'anse du fleuve arrive maintenant à z = -14,5 au bout du chemin.)
const SENTIER := [Vector2(16.2, -7.3), Vector2(25.0, -7.8), Vector2(31.0, -12.0), Vector2(38.0, -11.5), Vector2(45.0, -5.5), Vector2(49.5, -1.0)]
## De la clairière à la cabane.
const SENTIER_CABANE := [Vector2(58.5, -1.0), Vector2(66.5, -2.5), Vector2(72.5, -8.0), Vector2(75.8, -13.5), Vector2(79.0, -15.6), Vector2(81.6, -13.9)]

## La cabane, dans la fourche (épisodes 6, 13 et 29). Repère : pied de l'arbre, y vers le haut, l'entrée vers -x, le fleuve vers -z.
## Ces nombres sont LUS par outils/blender/arbre_huck.py et devanture.py : une seule source pour l'image et les collisions.
const CABANE_H := 4.3
## (x, z, largeur, profondeur) : le plancher, puis la pièce posée dessus.
const PLATE_FORME := Rect2(-2.9, -2.6, 5.8, 5.2)
const PIECE := Rect2(-0.95, -1.85, 3.6, 3.7)
## L'ouverture de l'entrée, en z ; la porte est rabattue dehors, du côté des z positifs.
const OUVERTURE := Vector2(-0.75, 1.25)
const HAUT_MUR := 2.4
## Points [x, y, z, rayon] : tronc ; branche qui traverse la pièce ; nord-ouest ; sud-est ; nord-est ; branche coupée ; tronc jumeau (les marches).
const BRANCHES_CABANE := [
	[[0.15, -0.3, 0.1, 0.62], [0.1, 0.6, 0.05, 0.52], [0.2, 1.4, 0.0, 0.47], [0.25, 2.1, 0.0, 0.46]],
	[[0.25, 1.9, 0.0, 0.42], [0.65, 3.0, -0.1, 0.36], [1.0, 4.3, -0.15, 0.30], [1.2, 5.6, -0.1, 0.27], [1.15, 7.2, 0.1, 0.24], [1.0, 8.8, 0.3, 0.17]],
	[[0.25, 1.8, 0.0, 0.38], [-0.55, 2.8, -0.9, 0.31], [-1.7, 3.75, -2.1, 0.27], [-2.5, 5.0, -2.95, 0.23], [-3.2, 6.8, -3.4, 0.19], [-3.6, 8.6, -3.5, 0.13]],
	[[0.25, 1.8, 0.0, 0.38], [1.2, 2.8, 1.0, 0.31], [2.3, 3.75, 2.1, 0.27], [3.1, 5.0, 2.9, 0.23], [3.8, 6.8, 3.3, 0.19], [4.2, 8.6, 3.5, 0.13]],
	[[0.25, 1.9, 0.0, 0.36], [1.3, 2.9, -1.1, 0.29], [2.5, 3.9, -2.2, 0.25], [3.3, 5.3, -3.0, 0.21], [4.0, 7.2, -3.3, 0.17], [4.4, 9.0, -3.3, 0.12]],
	[[0.25, 1.9, 0.0, 0.30], [-0.7, 2.8, 0.6, 0.25], [-1.6, 3.8, 1.15, 0.21]],
	[[-2.5, -0.3, 3.15, 0.36], [-2.6, 1.0, 3.0, 0.29], [-2.72, 2.6, 2.9, 0.25], [-2.76, 4.3, 2.86, 0.23], [-3.0, 6.0, 3.2, 0.20], [-3.4, 8.2, 3.8, 0.14]]
]


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("Bois", Vector3.ZERO, 0.0)
	Relief.route(c, g, SENTIER, 1.8, true)
	Relief.route(c, g, SENTIER_CABANE, 1.3)
	c.m.feuilles_arbre = c.m.feuilles_soleil
	c.m.coeur = c.m.coeur_soleil
	var ecorce: Material = c.m.tronc
	c.m.tronc = c.m.tronc_bois
	_arbres(c, g)
	_clairiere(c, g)
	_cabane(c, g)
	_cachette(c)
	_sous_bois(c)
	c.m.tronc = ecorce
	c.m.erase("feuilles_arbre")
	c.m.erase("coeur")
	_fougeres(c)


static func _sur_sentier(p: Vector2, marge: float) -> bool:
	for sentier in [SENTIER, SENTIER_CABANE]:
		for k in sentier.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, sentier[k], sentier[k + 1]).distance_to(p) < marge:
				return true
	return false


## La forêt est découpée en carrés de 15 m : d'un seul bloc, elle était dessinée en entier dès qu'un arbre était à l'écran.
static func _carre(c, pos: Vector3) -> StaticBody3D:
	var nom := "Bois_%d_%d" % [int(floor(pos.x / 15.0)), int(floor(pos.z / 15.0)) + 5]
	var g: StaticBody3D = c.get_node_or_null(nom)
	return g if g != null else c._groupe(nom, Vector3.ZERO, 0.0)


static func _arbres(c, g: StaticBody3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	var pris: Array[Vector2] = []
	var essais := 0
	while pris.size() < 52 and essais < 2000:
		essais += 1
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := CENTRE + Vector2(cos(ang) * RAYON.x, sin(ang) * RAYON.y) * r
		if p.distance_to(CLAIRIERE) < R_CLAIRIERE + 1.5 or p.distance_to(ARBRE_CABANE) < 6.0:
			continue
		if p.x < 31.0 or p.y < -22.0:
			continue
		if ((p - QuartierNature.MARE) / (QuartierNature.RAYON_MARE + Vector2(1.5, 1.5))).length() < 1.0:
			continue
		# Pas sur le sentier.
		if _sur_sentier(p, 2.2):
			continue
		var trop_pres := false
		for q in pris:
			if q.distance_to(p) < 3.1:
				trop_pres = true
		if trop_pres:
			continue
		pris.append(p)
	for i in pris.size():
		var p: Vector2 = pris[i]
		var pos := Vector3(p.x, 0, p.y)
		var t := rng.randf_range(0.85, 1.4)
		if absf(p.y - 13.0) < 5.0 or (absf(p.x - 40.0) < 4.0 and p.y > 10.0):
			continue  # la rue et le chemin du manoir
		if ENTREPOT_LIBRE.has_point(p):
			continue  # un arbre sortait du toit de l'entrepôt
		if absf(p.x - 41.5) < 5.0 and p.y < -4.0:
			continue  # une clairière au débouché du quai : un rideau de troncs fermait la vue depuis le ponton
		if p.y < -18.5:
			continue  # le talus du quai
		c._arbre(_carre(c, pos), pos, t, 700 + i)
		c.positions_arbres.append(pos)
	# Sous-bois : buissons entre les troncs et au bord de la clairière.
	for i in 36:
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := CENTRE + Vector2(cos(ang) * RAYON.x, sin(ang) * RAYON.y) * r
		if ((p - QuartierNature.MARE) / (QuartierNature.RAYON_MARE + Vector2(0.8, 0.8))).length() < 1.0 or p.distance_to(CLAIRIERE) < R_CLAIRIERE - 1.0 or p.x < 31.0 or p.y < -20.5 or ENTREPOT_LIBRE.has_point(p) or _sur_sentier(p, 1.6) or absf(p.y - 13.0) < 4.5 or (absf(p.x - 40.0) < 3.5 and p.y > 10.0):
			continue
		c._buisson(_carre(c, Vector3(p.x, 0, p.y)), Vector3(p.x, 0, p.y), rng.randf_range(0.7, 1.3))


## Ce qui cache la cabane : des arbres serrés derrière elle et sur les côtés (pas au nord-ouest, où passe le vapeur), et un rideau
## de jeunes arbres et de hauts buissons entre la clairière et l'entrepôt du quai.
static func _cachette(c) -> void:
	# Les quatre premiers, jeunes et bas de branches, ferment la vue depuis la clairière : la cabane se découvre au bout du sentier.
	for a in [[63.8, -6.6, 0.62, 940], [67.6, -9.0, 0.66, 941], [70.6, -12.4, 0.70, 942], [74.5, -18.0, 0.72, 943],
			[91.5, -22.0, 1.15, 921], [92.5, -17.0, 1.35, 902], [91.0, -11.5, 1.25, 923], [85.5, -9.8, 1.05, 904], [67.0, -17.6, 1.0, 905],
			[79.6, -8.8, 1.1, 906], [58.5, -9.2, 0.85, 907], [53.5, -9.6, 0.80, 908], [48.6, -9.4, 0.85, 909], [54.8, -3.2, 1.3, 931], [77.0, -22.0, 0.95, 932]]:
		var pos := Vector3(a[0], 0, a[1])
		c._arbre(_carre(c, pos), pos, a[2], a[3])
	for b in [[46.6, -10.6, 1.4], [68.6, -14.6, 1.6], [70.0, -18.2, 1.5], [89.6, -14.2, 1.6], [80.6, -22.2, 1.7], [84.2, -22.8, 1.8], [88.2, -22.2, 1.8]]:
		var pos := Vector3(b[0], 0, b[1])
		c._buisson(_carre(c, pos), pos, b[2])
	_noisetier(c, Vector3(68.9, 0, -7.9), 1.1)
	for x in [50.8, 53.8, 56.8, 60.0]:   # devant l'entrepôt : ni mur ni fenêtre depuis la clairière
		_noisetier(c, Vector3(x, 0, -11.2 - 0.5 * sin(x * 2.0)), 0.74)
	_noisetier(c, Vector3(77.8, 0, -10.2), 1.15)


## Un haut noisetier, feuillu depuis le sol : ce qu'il faut pour cacher une cabane à quatre mètres de haut.
static func _noisetier(c, pos: Vector3, t: float) -> void:
	var n := Node3D.new()
	n.position = pos
	_carre(c, pos).add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pos)
	for k in 5:
		var a := TAU * k / 5.0
		c._cylindre(n, 0.03, 0.07, 3.6 * t, Vector3(cos(a) * 0.55, 1.75 * t, sin(a) * 0.55), c.m.tronc, Vector3(sin(a) * 14.0, 0, -cos(a) * 14.0))
	var lobes: Array = [[Vector3(0, 1.3, 0) * t, 1.1 * t], [Vector3(0.9, 2.5, 0.3) * t, 1.1 * t], [Vector3(-0.9, 2.7, -0.2) * t, 1.1 * t], [Vector3(0.1, 3.8, 0.5) * t, 1.2 * t], [Vector3(-0.2, 4.7, -0.4) * t, 1.0 * t]]
	c._feuillage_en_paquets(n, lobes, Vector3(0, 2.4, 0) * t, 0.8, c.m.feuilles_arbre, rng)
	c._collision(_carre(c, pos), Vector3(0.9, 2.0, 0.9), pos + Vector3(0, 1.0, 0))


## Troncs tombés, tonneaux de Huck, foyer de pierres.
static func _clairiere(c, g: StaticBody3D) -> void:
	var o := Vector3(CLAIRIERE.x, 0, CLAIRIERE.y)
	var bois: ShaderMaterial = c.m.tronc
	# Troncs tombés (couchés dans l'herbe, avec une branche cassée).
	for t in [[Vector3(-4.5, 0, 3.5), 25.0, 3.6], [Vector3(7.0, 0, -6.0), -25.0, 3.0], [Vector3(5.5, 0, 3.0), 95.0, 2.4]]:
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
	for y in [0.12, 0.45, 0.80, 1.13]:
		c._cylindre(tonneau_debout, 0.6, 0.6, 0.07, Vector3(0, y, 0), cercle, Vector3.ZERO)
	c._cylindre(tonneau_debout, 0.5, 0.5, 0.03, Vector3(0, 1.26, 0), c.m.tuteur, Vector3.ZERO)
	tonneau_debout.scale = Vector3.ONE * 1.12
	c._collision(tonneau_debout, Vector3(1.1, 1.25, 1.1), Vector3(0, 0.63, 0))
	var tonneau_couche := Node3D.new()
	tonneau_couche.position = o + Vector3(0.8, 0, 0.5)
	tonneau_couche.rotation_degrees.y = -12.0
	g.add_child(tonneau_couche)
	c._cylindre(tonneau_couche, 0.58, 0.58, 1.3, Vector3(0, 0.58, 0), c.m.bois_brut, Vector3(90, 0, 0))
	for z in [-0.55, -0.2, 0.2, 0.55]:
		c._cylindre(tonneau_couche, 0.6, 0.6, 0.07, Vector3(0, 0.58, z), cercle, Vector3(90, 0, 0))
	c._cylindre(tonneau_couche, 0.48, 0.48, 0.04, Vector3(0, 0.58, 0.66), sombre, Vector3(90, 0, 0))  # l'ouverture, sombre
	tonneau_couche.scale = Vector3.ONE * 1.14
	c._collision(tonneau_couche, Vector3(1.1, 1.1, 1.3), Vector3(0, 0.58, 0))
	# Foyer de pierres à côté.
	var pierre := Materiaux.decor(Color(0.60, 0.58, 0.64), {force_pinceau = 0.1})
	for k in 8:
		var a := TAU * k / 8.0
		c._boite(g, Vector3(0.32, 0.22, 0.26), o + Vector3(-3.2 + cos(a) * 0.65, 0.11, -3.0 + sin(a) * 0.65), pierre, Vector3(0, rad_to_deg(a), 0))
	c._cylindre(g, 0.45, 0.5, 0.05, o + Vector3(-3.2, 0.03, -3.0), sombre, Vector3.ZERO)


## La cabane (épisodes 5, 6, 13 et 29) : l'arbre à fourche basse, le plancher, la pièce traversée par une grosse branche.
## cabane_huck.gd s'occupe de monter, de Huck et de la vue ; les murs sont des groupes à part, pour pouvoir les effacer.
static func _cabane(c, _g: StaticBody3D) -> void:
	var pied := Vector3(ARBRE_CABANE.x, 0, ARBRE_CABANE.y)
	c.positions_arbres.append(pied)
	var arbre: StaticBody3D = c._groupe("ArbreCabane", pied, 0.0)
	var modele: Node3D = (load("res://modeles/arbres/arbre_huck.glb") as PackedScene).instantiate()
	var lobes: Array = []
	for n in modele.find_children("*", "", true, false):
		if n is MeshInstance3D:
			c._mesh(arbre, n.mesh, c.m.tronc, n.position)
		elif n is Node3D and String(n.name).begins_with("lobe"):
			lobes.append([n.position, n.scale.x])
	modele.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	c._feuillage_en_paquets(arbre, lobes, Vector3(0.5, 7.0, 0), 0.76, c.m.feuilles_soleil, rng)
	# Couche 1 (la caméra bute aussi) : troncs et plancher. Couche 8 (la caméra passe) : murs, porte et branches.
	var murs: StaticBody3D = c._groupe("CabaneMurs", pied, 0.0)
	murs.collision_layer = 8
	for i in BRANCHES_CABANE.size():
		var b: Array = BRANCHES_CABANE[i]
		for k in b.size() - 1:
			var p := Vector3(b[k][0], b[k][1], b[k][2])
			var q := Vector3(b[k + 1][0], b[k + 1][1], b[k + 1][2])
			if p.y > 6.5:
				break
			var forme := CapsuleShape3D.new()
			forme.radius = (b[k][3] + b[k + 1][3]) * 0.46
			forme.height = p.distance_to(q) + forme.radius * 2.0
			var cs := CollisionShape3D.new()
			cs.shape = forme
			cs.position = (p + q) * 0.5
			cs.quaternion = Quaternion(Vector3.UP, (q - p).normalized())
			(arbre if i == 0 or (i == 6 and p.y < 2.0) else murs).add_child(cs)
	var h := CABANE_H
	var pf := PLATE_FORME
	c._collision(arbre, Vector3(pf.size.x, 0.24, pf.size.y), Vector3(pf.get_center().x, h - 0.12, pf.get_center().y))
	var r := PIECE
	var m := r.get_center()
	c._collision(murs, Vector3(0.14, HAUT_MUR, r.size.y), Vector3(r.end.x, h + HAUT_MUR * 0.5, m.y))
	for z in [r.position.y, r.end.y]:
		c._collision(murs, Vector3(r.size.x, HAUT_MUR, 0.14), Vector3(m.x, h + HAUT_MUR * 0.5, z))
	for bout: Vector2 in [Vector2(r.position.y, OUVERTURE.x), Vector2(OUVERTURE.y, r.end.y)]:
		c._collision(murs, Vector3(0.14, HAUT_MUR, bout.y - bout.x), Vector3(r.position.x, h + HAUT_MUR * 0.5, (bout.x + bout.y) * 0.5))
	c._collision(murs, Vector3(0.10, 2.1, 1.1), Vector3(r.position.x - 0.32, h + 1.05, OUVERTURE.y + 0.57), Vector3(0, -20, 0))
	# Couleurs mesurées sur les planches d'épisodes : bois gris-brun, toit et rondins plus sombres, paille, couverture gris-bleu.
	var bois := {seuil = -0.45, fil_vertical = true, force_taches = 0.14, force_pinceau = 0.2, taille_pinceau = 0.5, ligne = 0.014, assombrir_pied = 0.0, teinte_ombre = Color(0.73, 0.66, 0.68)}
	var pal := {}
	pal.planche_a = Materiaux.decor(Color(0.67, 0.555, 0.465), bois)
	pal.planche_b = Materiaux.decor(Color(0.565, 0.46, 0.385), bois)
	pal.toit_a = Materiaux.decor(Color(0.55, 0.44, 0.37), bois)
	pal.toit_b = Materiaux.decor(Color(0.47, 0.375, 0.32), bois)
	pal.rondin = Materiaux.decor(Color(0.36, 0.28, 0.23), {force_pinceau = 0.2, taille_pinceau = 0.4, ligne = 0.014, teinte_ombre = Color(0.62, 0.56, 0.62)})
	pal.fin = Materiaux.decor(Color(0.47, 0.38, 0.31), {ligne = 0.0, force_pinceau = 0.1})
	pal.paille = Materiaux.decor(Color(0.90, 0.74, 0.40), {ligne = 0.0, force_pinceau = 0.2, taille_pinceau = 0.2, teinte_ombre = Color(0.66, 0.58, 0.58)})
	pal.paille_b = Materiaux.decor(Color(0.66, 0.50, 0.25), {ligne = 0.0, teinte_ombre = Color(0.66, 0.58, 0.58)})
	pal.couverture = Materiaux.decor(Color(0.76, 0.73, 0.74), {ligne = 0.010, force_pinceau = 0.15, taille_pinceau = 0.3, teinte_ombre = Color(0.64, 0.61, 0.64)})
	pal.verre = Materiaux.decor(Color(0.36, 0.22, 0.13), {ligne = 0.008})
	pal.fer = Village.mats_accessoires().fer
	for q in [["CabaneBase", "base"], ["CabaneO", "o"], ["CabaneN", "n"], ["CabaneE", "e"], ["CabaneS", "s"], ["CabaneToit", "toit"]]:
		var g: StaticBody3D = c._groupe(q[0], pied, 0.0)
		Village._poser_modele(c, g, "res://modeles/rue/cabane_huck_%s.glb" % q[1], pal)


## Fougères et champignons au pied des arbres et le long des sentiers.
static func _fougeres(c) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 629
	var verts := [Materiaux.decor(Color(0.52, 0.70, 0.30), {ligne = 0.0, seuil = -0.35, force_pinceau = 0.14, taille_pinceau = 0.3, assombrir_pied = 0.35, hauteur_pied = 0.3, teinte_ombre = Color(0.66, 0.76, 0.66)}),
		Materiaux.decor(Color(0.43, 0.61, 0.26), {ligne = 0.0, seuil = -0.35, force_pinceau = 0.14, taille_pinceau = 0.3, assombrir_pied = 0.35, hauteur_pied = 0.3, teinte_ombre = Color(0.66, 0.76, 0.66)})]
	var chapeau := Materiaux.decor(Color(0.68, 0.45, 0.29), {ligne = 0.008, force_taches = 0.1})
	var pied_c := Materiaux.decor(Color(0.90, 0.84, 0.72), {ligne = 0.006})
	var modele := _maille_fougere()
	var places: Array[Vector2] = []
	for sentier in [SENTIER, SENTIER_CABANE]:
		for k in sentier.size() - 1:
			var a: Vector2 = sentier[k]
			var b: Vector2 = sentier[k + 1]
			var nor := (b - a).normalized().orthogonal()
			for i in int(a.distance_to(b) / 3.8):
				places.append(a.lerp(b, rng.randf()) + nor * rng.randf_range(1.7, 3.6) * (1.0 if rng.randf() < 0.5 else -1.0))
	for i in 18:
		places.append(CLAIRIERE + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(R_CLAIRIERE - 1.5, R_CLAIRIERE + 9.0))
	var par_carre := {}
	for p in places:
		if p.y < -21.0 or p.x < 31.0 or _sur_sentier(p, 1.3) or ENTREPOT_LIBRE.has_point(p) or absf(p.x - 39.6) < 2.5:
			continue
		var cle := Vector2i(int(p.x / 15.0), int(p.y / 15.0))
		if not par_carre.has(cle):
			var g := Node3D.new()
			g.name = "Fougeres_%d_%d" % [cle.x, cle.y]
			g.add_to_group("prairies")
			c.add_child(g)
			par_carre[cle] = g
		var g: Node3D = par_carre[cle]
		c._mesh(g, modele, verts[rng.randi() % 2], Abords.sol(p.x, p.y), Vector3(0, rng.randf() * 360.0, 0), Vector3.ONE * rng.randf_range(0.7, 1.25))
		if rng.randf() < 0.35:
			for k in 3:
				var q := p + Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7))
				var t := rng.randf_range(0.6, 1.15)
				c._cylindre(g, 0.022 * t, 0.032 * t, 0.12 * t, Abords.sol(q.x, q.y, 0.06 * t), pied_c)
				c._mesh(g, c._sphere(1.0, 10, 5), chapeau, Abords.sol(q.x, q.y, 0.125 * t), Vector3(rng.randf_range(-8, 8), 0, 0), Vector3(0.085, 0.05, 0.085) * t)


## Une fougère : neuf frondes en arc, chacune faite de folioles qui raccourcissent vers la pointe (deux faces).
static func _maille_fougere() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for f in 9:
		var base := Basis(Vector3.UP, TAU * f / 9.0 + rng.randf_range(-0.2, 0.2))
		var long := rng.randf_range(0.65, 0.9)
		var leve := rng.randf_range(0.7, 1.05)
		var axe := func(u: float) -> Vector3: return base * Vector3(0, leve * sin(u * 2.0) * 0.75, long * (u * 0.55 + u * u * 0.45))
		for k in 14:
			var u := 0.12 + 0.86 * k / 13.0
			var p: Vector3 = axe.call(u)
			var av: Vector3 = (axe.call(u + 0.05) - p).normalized()
			var l := 0.18 * sin(minf(u * 1.5 + 0.35, PI * 0.96)) * (1.05 - u * 0.62)
			for s in [-1.0, 1.0]:
				var cote: Vector3 = base * Vector3(s, 0, 0)
				var pointe := p + cote * l + av * l * 0.35 - Vector3(0, l * 0.22, 0)
				var a := p - av * 0.012
				var b := p + av * 0.05
				var m1 := a.lerp(pointe, 0.45) - av * 0.012
				var n := av.cross(cote).normalized()
				n = (n if n.y > 0.0 else -n)
				for tri in [[a, b, m1], [m1, b, pointe]]:
					for ordre in [[0, 1, 2], [0, 2, 1]]:
						for i in ordre:
							st.set_normal(n)
							st.add_vertex(tri[i])
	st.index()
	return st.commit()


## Herbes hautes, fougères et fleurs du sous-bois.
static func _sous_bois(c) -> void:
	var libre := func(p: Vector2) -> bool:
		if p.y < -11.0 and absf(p.x - 39.6) < 2.1:
			return false  # le chemin du quai
		return not _sur_sentier(p, 1.1) and p.y > (-20.8 if p.x < 65.0 else -22.0) and p.distance_to(CLAIRIERE) > 2.6
	# Rideau d'arbres à l'est : le bois ne laisse plus voir l'horizon.
	Abords.lisiere(c, [Vector2(97, -20), Vector2(96, 9), Vector2(98, 46)], 8.0, 913, 4.0, Rect2(85, 18, 60, 60))
	Abords.lisiere(c, [Vector2(92, -20), Vector2(126, -21)], 5.0, 914, 5.0)  # sinon le bord du monde se voyait depuis le quai
	# Entre le dernier noisetier et la lisière, Tom pouvait se coincer (vu par le parcours automatique) : on ferme ce recoin.
	c._collision(c.get_node("BordDuMonde914"), Vector3(4.6, 30.0, 2.0), Vector3(90.3, 5.0, -21.8))
	# Deux autres culs-de-sac entre troncs et rochers (on n'en sortait que par où l'on était entré).
	for q: Vector2 in [Vector2(68.4, -9.6), Vector2(69.8, -14.0)]:
		c._collision(c.get_node("BordDuMonde914"), Vector3(1.7, 3.0, 1.7), Vector3(q.x, 1.5, q.y))
	# Le bord de la plage, tout droit, se voyait en enfilade depuis le quai : touffes et buissons.
	Abords.herbe_au_pied(c, "PrairieBois4", [Vector2(63, -23.5), Vector2(98, -23.5)], 0.7, 915, func(p: Vector2) -> bool: return p.distance_to(ARBRE_CABANE) > 1.5, 7.0)
	var g: StaticBody3D = c._groupe("BuissonsPlage", Vector3.ZERO, 0.0)
	for q in [[67.0, 0.8], [78.5, 1.0], [80.2, 0.7], [86.0, 1.1], [93.0, 0.9]]:
		c._buisson(g, Vector3(q[0], 0, -23.4), q[1])
	Abords.prairie(c, "PrairieBois1", Rect2(32, -20, 24, 22), 190, 910, libre, 0.08)
	Abords.prairie(c, "PrairieBois2", Rect2(58, -20, 32, 22), 190, 911, libre, 0.08)
	Abords.prairie(c, "PrairieBois3", Rect2(44, 2, 30, 20), 150, 912, libre, 0.05)
