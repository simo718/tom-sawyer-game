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
## Rien ne pousse sur l'entrepôt du quai (11 x 7 m autour de (56, -17,5)) ni contre ses murs.
const ENTREPOT_LIBRE := Rect2(48.6, -23.0, 14.8, 11.0)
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
	_sous_bois(c)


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
	while pris.size() < 48 and essais < 800:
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
			if q.distance_to(p) < 3.9:
				trop_pres = true
		if trop_pres:
			continue
		pris.append(p)
	for i in pris.size():
		var p: Vector2 = pris[i]
		var pos := Vector3(p.x, 0, p.y)
		var t := rng.randf_range(1.0, 1.6)
		if absf(p.y - 13.0) < 5.0 or (absf(p.x - 40.0) < 4.0 and p.y > 10.0):
			continue  # la rue et le chemin du manoir
		if ENTREPOT_LIBRE.has_point(p):
			continue  # un arbre sortait du toit de l'entrepôt
		if p.y < -18.5 or p.distance_to(Vector2(68.5, -9.5)) < 4.0:
			continue  # le talus du quai ; un tronc énorme bouchait la vue sur la cabane
		c._arbre(_carre(c, pos), pos, t, 700 + i)
		c.positions_arbres.append(pos)
	# Sous-bois : buissons entre les troncs et au bord de la clairière.
	for i in 48:
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := CENTRE + Vector2(cos(ang) * RAYON.x, sin(ang) * RAYON.y) * r
		if p.distance_to(CLAIRIERE) < R_CLAIRIERE - 1.0 or p.x < 31.0 or p.y < -20.5 or ENTREPOT_LIBRE.has_point(p) or _sur_sentier(p, 1.6) or absf(p.y - 13.0) < 4.5 or (absf(p.x - 40.0) < 3.5 and p.y > 10.0):
			continue
		c._buisson(_carre(c, Vector3(p.x, 0, p.y)), Vector3(p.x, 0, p.y), rng.randf_range(0.7, 1.3))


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
	var pied := Vector3(ARBRE_CABANE.x, 0, ARBRE_CABANE.y)
	c._arbre(g, pied, 2.0, 900)
	c.positions_arbres.append(pied)
	# Grosses branches qui portent et encadrent la cabane, avec leur feuillage.
	var couronne := Node3D.new()
	couronne.position = pied
	g.add_child(couronne)
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	var lobes: Array = []
	for b in [[Vector3(-0.1, 8.0, 0.3), Vector3(-3.9, 11.2, 2.0)], [Vector3(0.2, 4.0, 0.1), Vector3(4.4, 7.4, 0.8)], [Vector3(0.1, 4.4, 0.4), Vector3(1.2, 9.0, 3.4)],
			[Vector3(0.0, 6.2, 0.0), Vector3(3.9, 9.6, -3.6)], [Vector3(0.0, 8.3, 0.0), Vector3(-3.4, 11.6, -3.0)]]:
		var a: Vector3 = b[0]
		var e: Vector3 = b[1]
		var n := Node3D.new()
		n.position = (a + e) * 0.5
		n.quaternion = Quaternion(Vector3.UP, (e - a).normalized())
		couronne.add_child(n)
		c._cylindre(n, 0.05, 0.28, a.distance_to(e), Vector3.ZERO, c.m.tronc)
		lobes.append([e + Vector3(0, 0.5, 0), 1.75])
		lobes.append([a.lerp(e, 0.82), 0.95])
		lobes.append([e + Vector3(signf(e.x) * 1.3, 0.1, 0.5), 1.25])
	c._feuillage_en_paquets(couronne, lobes, Vector3(0, 7.0, 0), 0.95, c.m.feuilles, rng)
	var cab: StaticBody3D = c._groupe("CabaneHuck", pied, 0.0)
	# Modèle Blender (devanture.py, `cabane_huck`) : bois gris vieilli, écailles de peinture jaune (épisode 29).
	var pal: Dictionary = Village.palette_maison(c, Color(0.5, 0.4, 0.3), Color(0.4, 0.3, 0.25), Color(0.47, 0.38, 0.29))
	pal.planche_a = Materiaux.decor(Color(0.58, 0.48, 0.37), {seuil = -0.45, force_pinceau = 0.2, taille_pinceau = 0.5, ligne = 0.014, assombrir_pied = 0.0})
	pal.planche_b = Materiaux.decor(Color(0.48, 0.39, 0.31), {seuil = -0.45, force_pinceau = 0.2, taille_pinceau = 0.5, ligne = 0.014, assombrir_pied = 0.0})
	pal.rondin = Materiaux.decor(Color(0.40, 0.30, 0.23), {force_pinceau = 0.2, taille_pinceau = 0.4, ligne = 0.016})
	pal.ecaille = Materiaux.decor(Color(0.76, 0.66, 0.38), {ligne = 0.0, force_pinceau = 0.2})
	pal.vitre = Materiaux.decor(Color(0.23, 0.24, 0.26), {seuil = -0.6, ligne = 0.0, force_pinceau = 0.3, taille_pinceau = 0.4})
	pal.corde = Village._unie(Color(0.72, 0.60, 0.40))
	pal.ombre = Materiaux.decor(Color(0.10, 0.08, 0.08), {ligne = 0.0})
	Village._poser_modele(c, cab, "res://modeles/rue/cabane_huck.glb", pal)
	c._collision(cab, Vector3(0.9, 2.0, 0.5), Vector3(-1.35, 1.0, 1.1))


## Herbes hautes, fougères et fleurs du sous-bois.
static func _sous_bois(c) -> void:
	var libre := func(p: Vector2) -> bool:
		if p.y < -11.0 and absf(p.x - 39.6) < 2.1:
			return false  # le chemin du quai
		return not _sur_sentier(p, 1.1) and p.y > (-20.8 if p.x < 65.0 else -22.0) and p.distance_to(CLAIRIERE) > 2.6
	# Rideau d'arbres à l'est : le bois ne laisse plus voir l'horizon.
	Abords.lisiere(c, [Vector2(82, -17), Vector2(86, 9), Vector2(84, 40)], 8.0, 913, 4.0)
	Abords.lisiere(c, [Vector2(92, -20), Vector2(126, -21)], 5.0, 914, 5.0)  # sinon le bord du monde se voyait depuis le quai
	# Le bord de la plage, tout droit, se voyait en enfilade depuis le quai : touffes et buissons.
	Abords.herbe_au_pied(c, "PrairieBois4", [Vector2(63, -23.5), Vector2(98, -23.5)], 0.7, 915, func(p: Vector2) -> bool: return p.distance_to(ARBRE_CABANE) > 1.5, 7.0)
	var g: StaticBody3D = c._groupe("BuissonsPlage", Vector3.ZERO, 0.0)
	for q in [[67.0, 0.8], [78.5, 1.0], [80.2, 0.7], [86.0, 1.1], [93.0, 0.9]]:
		c._buisson(g, Vector3(q[0], 0, -23.4), q[1])
	Abords.prairie(c, "PrairieBois1", Rect2(32, -20, 24, 22), 190, 910, libre, 0.08)
	Abords.prairie(c, "PrairieBois2", Rect2(56, -20, 24, 22), 190, 911, libre, 0.08)
	Abords.prairie(c, "PrairieBois3", Rect2(44, 2, 30, 20), 150, 912, libre, 0.05)
