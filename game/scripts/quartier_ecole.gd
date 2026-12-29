@tool
class_name QuartierEcole
extends RefCounted
## L'école, sur sa colline au sud du village.
##
## D'après la série (references/lieux/ecole, épisode 1 et photo-tv-ecole-sur-la-colline) : grande bâtisse de bois à deux étages,
## en L, planches vert-olive, toit sombre, pignon central avec fenêtre en arc au grenier, nombreuses fenêtres à petits carreaux
## blancs, double porte blanche, deux cheminées de brique, clocheton à girouette. Elle regarde le village (vers -z) au bout
## d'un chemin de terre qui monte, avec une petite remise à côté et de grands arbres.

## Centre du bâtiment principal ; la façade regarde -z (le village).
const ECOLE := Vector2(-4.0, 70.0)
## Le chemin de terre qui part de l'ouverture entre les maisons de la rue et monte au perron.
const CHEMIN := [Vector2(-3.5, 15.4), Vector2(-3.5, 19.0), Vector2(-3.0, 30.0), Vector2(-2.0, 44.0), Vector2(-2.6, 54.0), Vector2(-4.0, 63.4)]
const L := 12.0   # longueur de la façade (x)
const P := 7.0    # profondeur du corps principal (z)
const H := 6.2    # hauteur des murs (deux étages)


## Le ruisseau sous l'école et le pont couvert rouge que les enfants traversent (ép. 2 04:13, 3 04:35, 20 19:02).
const Z_RUISSEAU := 35.5
const X_PONT := -2.6
const RUISSEAU_X := Vector2(-44.0, 2.2)  # des rochers d'où il sort jusqu'au bois de l'ouest


static func z_ruisseau(x: float) -> float:
	var ecart := clampf((absf(x - X_PONT) - 3.0) / 6.0, 0.0, 1.0)  # droit sous le pont, sinueux ailleurs
	return Z_RUISSEAU + (sin(x * 0.31) * 0.7 + sin(x * 0.83) * 0.25) * ecart


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("CollineEcole", Vector3.ZERO, 0.0)
	Relief.terrain(c, g, "ecole")
	Relief.route(c, g, CHEMIN, 3.4, true)
	_batiment(c)
	_ruisseau(c)
	_pont(c)
	c.m.feuilles_arbre = c.m.feuilles_soleil
	c.m.coeur = c.m.coeur_soleil
	var ecorce: Material = c.m.tronc
	c.m.tronc = c.m.tronc_soleil
	_abords(c)
	c.m.erase("feuilles_arbre")
	c.m.erase("coeur")
	c.m.tronc = ecorce


static func _pont(c) -> void:
	var g: StaticBody3D = c._groupe("PontCouvert", Vector3(X_PONT, 0, Z_RUISSEAU), 4.0)
	var opt := {force_pinceau = 0.22, taille_pinceau = 0.5, force_taches = 0.18, teinte_ombre = c.OMBRE_CHAUDE}
	var pal: Dictionary = Village.palette_maison(c, Color(0.55, 0.23, 0.16), Color(0.23, 0.19, 0.20), Color(0.36, 0.19, 0.13))
	pal.mur = Materiaux.decor(Color(0.58, 0.24, 0.17), opt)
	pal.mur2 = Materiaux.decor(Color(0.49, 0.19, 0.14), opt)
	pal.plancher = Materiaux.decor(Color(0.50, 0.37, 0.26), opt)
	pal.fondation = Village.mats_accessoires().pierre
	Village._poser_modele(c, g, "res://modeles/rue/pont_couvert.glb", pal)
	for s: float in [-1.0, 1.0]:
		c._collision(g, Vector3(0.45, 3.0, 8.0), Vector3(s * 2.05, 1.5, 0))


## Un ruisseau sombre entre deux rangs de rochers, avec son écume ; on ne le traverse que par le pont.
static func _ruisseau(c) -> void:
	var g: StaticBody3D = c._groupe("Ruisseau", Vector3.ZERO, 0.0)
	var eau := Materiaux.decor(Color(0.20, 0.34, 0.40), {force_pinceau = 0.3, taille_pinceau = 0.6, force_taches = 0.25, ligne = 0.0, seuil = -0.6})
	var ecume := Materiaux.decor(Color(0.88, 0.95, 0.97), {ligne = 0.0, seuil = -0.9})
	var rives := [Materiaux.decor(Color(0.55, 0.53, 0.50), {force_pinceau = 0.22, taille_pinceau = 0.4, force_taches = 0.2, ligne = 0.018, teinte_ombre = Color(0.70, 0.68, 0.74)}), Village.mats_accessoires().pierre]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 355
	var x := RUISSEAU_X.x
	while x < RUISSEAU_X.y:
		var x1 := minf(x + 0.8, RUISSEAU_X.y)
		var a := Vector3(x, 0.035, z_ruisseau(x) - 1.3)
		var b := Vector3(x1, 0.035, z_ruisseau(x1) - 1.3)
		var d := Vector3(x1, 0.035, z_ruisseau(x1) + 1.3)
		var e := Vector3(x, 0.035, z_ruisseau(x) + 1.3)
		for q: Vector3 in [a, b, d, a, d, e]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
		if rng.randf() < 0.42:  # l'écume brise en travers du courant, en paquets irréguliers (ép. 3 04:35)
			var zc := z_ruisseau(x) + rng.randf_range(-0.8, 0.8)
			for k in rng.randi_range(3, 7):
				c._boite(g, Vector3(rng.randf_range(0.06, 0.16), 0.02, rng.randf_range(0.1, 0.3)), Vector3(x + rng.randf_range(-0.12, 0.12), 0.048, zc + (k - 3) * 0.17), ecume, Vector3(0, rng.randf_range(-35, 35), 0), 0.0)
		x = x1
	st.index()
	c._mesh(g, st.commit(), eau, Vector3.ZERO)
	var k := 0
	x = RUISSEAU_X.x
	while x < RUISSEAU_X.y:
		for s: float in [-1.0, 1.0]:
			if absf(x - X_PONT) > 2.6:
				Abords.rocher(c, g, Vector3(x + rng.randf_range(-0.2, 0.2), -0.04, z_ruisseau(x) + s * rng.randf_range(1.3, 1.65)), rng.randf_range(0.22, 0.5), 3000 + k, rives[k % 2])
				k += 1
		if absf(x - X_PONT) > 3.0 and rng.randf() < 0.2:  # un rocher au milieu du courant, avec son remous
			var z := z_ruisseau(x) + rng.randf_range(-0.6, 0.6)
			Abords.rocher(c, g, Vector3(x, -0.08, z), 0.3, 3000 + k, rives[0])
			c._mesh(g, QuartierFleuve._anneau(0.34, 0.035), ecume, Vector3(x, 0.045, z), Vector3.ZERO, Vector3(1.3, 0.25, 1.0))
			k += 1
		x += 0.85
	# La source : un amas de gros rochers d'où l'eau tombe en cascade (ép. 3 04:35).
	var z0 := z_ruisseau(RUISSEAU_X.y)
	var i := 0
	for r: Array in [[0.9, -1.2, 0.7, 0.0], [1.1, 1.2, 0.75, 0.0], [1.7, 0.0, 1.0, 0.0], [2.6, -0.8, 0.8, 0.1], [2.6, 0.9, 0.85, 0.1], [1.8, 0.1, 0.55, 0.75]]:
		Abords.rocher(c, g, Vector3(RUISSEAU_X.y + r[0], r[3], z0 + r[1]), r[2], 3900 + i, rives[i % 2])
		i += 1
	for dz: float in [-0.3, 0.0, 0.32]:
		c._tige(g, Vector3(RUISSEAU_X.y + 0.95, 0.95, z0 + dz), Vector3(RUISSEAU_X.y + 0.25, 0.05, z0 + dz * 1.4), 0.07, 0.13, ecume)
	# Les berges ferment le passage, sauf au pont.
	var xa := RUISSEAU_X.x
	while xa < RUISSEAU_X.y - 0.1:
		var xb := minf(xa + 2.0, RUISSEAU_X.y)
		if xa < X_PONT - 2.3 and xb > X_PONT - 2.3:
			xb = X_PONT - 2.3
		if xa >= X_PONT - 2.3 - 0.01 and xa < X_PONT + 2.3:
			xa = X_PONT + 2.3
			continue
		var zm := (z_ruisseau(xa) + z_ruisseau(xb)) * 0.5
		c._collision(g, Vector3(xb - xa + 0.1, 1.4, 2.9), Vector3((xa + xb) * 0.5, 0.7, zm))
		xa = xb
	c._collision(g, Vector3(2.8, 1.6, 3.2), Vector3(RUISSEAU_X.y + 1.6, 0.8, z0))
	# De grands arbres au bord de l'eau (ép. 2 04:13).
	var n := 0
	for q: Array in [[-7.8, 32.2, 1.15], [-6.6, 39.6, 1.0], [2.4, 39.2, 1.1], [-14.0, 33.0, 0.95], [-30.0, 38.6, 1.2], [-37.0, 32.6, 1.1]]:
		c._arbre(g, Vector3(q[0], 0, q[1]), q[2], 700 + n)
		n += 1


## Modèle Blender (devanture.py, `ecole`) : façade vers -z.
static func _batiment(c) -> void:
	var g: StaticBody3D = c._groupe("Ecole", Vector3(ECOLE.x, Relief.hauteur(ECOLE.x, ECOLE.y), ECOLE.y), 0.0)
	var pal: Dictionary = Village.palette_maison(c, Color(0.63, 0.56, 0.33), Color(0.25, 0.20, 0.21), Color(0.90, 0.87, 0.74))
	pal.porte = Village._unie(Color(0.93, 0.91, 0.82))
	pal.mur = Village._planches(Color(0.63, 0.56, 0.33), 0.25)
	pal.fondation = Village.mats_accessoires().pierre
	pal.socle = pal.fondation
	pal.moulure = Materiaux.decor(Color(0.66, 0.61, 0.52), {ligne = 0.0})
	pal.cloche = Materiaux.decor(Color(0.80, 0.58, 0.20), {seuil = -0.1, ligne = 0.012})
	pal.ombre = Materiaux.decor(Color(0.17, 0.14, 0.14), {ligne = 0.0})
	Village._poser_modele(c, g, "res://modeles/rue/ecole.glb", pal)
	c._collision(g, Vector3(L, 8.0, P), Vector3(0, 4.0, 0))
	c._collision(g, Vector3(6.0, 8.0, 8.0), Vector3(4.5, 4.0, 6.5))
	c._collision(g, Vector3(5.0, 8.0, 2.0), Vector3(0, 4.0, -4.5))
	Abords.perron(c, g, 0.0, 5.5, 5.5, 6.6, 2.6, 0.5, 0.0, -1.0)


## Remise, barrière d'entrée, arbres et buissons autour de l'école.
static func _abords(c) -> void:
	var g: StaticBody3D = c._groupe("EcoleAbords", Vector3.ZERO, 0.0)
	# La remise à gauche (cabanon en planches brunes, petit toit).
	var p := Vector3(-12.5, Relief.hauteur(-12.5, 68.0), 68.0)
	var mur := Village._planches(Color(0.60, 0.46, 0.33), 0.2)
	var toit := Materiaux.decor(Color(0.28, 0.22, 0.22), {force_pinceau = 0.12, motif = 1, pas_motif = 0.2, motif_partout = true})
	var r: StaticBody3D = c._maison("Remise", p, 90.0, 3.4, 4.2, 2.4, mur, toit, c.m.boiserie)
	c._porte(r, Vector3(1.7, 0.0, -0.9), 90.0)
	# Arbres : un groupe à gauche de l'école (photo), un gros arbre devant à droite, quelques autres.
	var places := [
		[Vector2(-18.0, 66.0), 1.3], [Vector2(-21.0, 69.0), 1.4], [Vector2(-16.0, 72.0), 1.2],
		[Vector2(8.0, 58.0), 1.6], [Vector2(16.0, 70.0), 1.3], [Vector2(20.0, 62.0), 1.2],
		[Vector2(-24.0, 56.0), 1.3], [Vector2(2.0, 84.0), 1.4], [Vector2(-10.0, 86.0), 1.3], [Vector2(12.0, 84.0), 1.2],
	]
	for i in places.size():
		var q: Vector2 = places[i][0]
		var pos := Vector3(q.x, Relief.hauteur(q.x, q.y), q.y)
		c._arbre(g, pos, places[i][1], 500 + i)
		c.positions_arbres.append(pos)
	for q in [Vector2(-7.0, 61.0), Vector2(5.5, 62.0), Vector2(-15.0, 62.0), Vector2(11.0, 66.0)]:
		c._buisson(g, Vector3(q.x, Relief.hauteur(q.x, q.y), q.y), 0.8)
	for q in [Vector2(-9.0, 66.0), Vector2(3.8, 65.0), Vector2(-20.0, 60.0), Vector2(-11.0, 50.0), Vector2(6.0, 50.0), Vector2(14.0, 60.0), Vector2(-13.0, 73.0), Vector2(8.5, 70.0)]:
		c._buisson(g, Vector3(q.x, Relief.hauteur(q.x, q.y), q.y), 1.0)
	# La cour de récréation : balançoire, clôture de bois fendu, banc, bûches, cerceau.
	var h := func(x: float, z: float) -> float: return Relief.hauteur(x, z)
	for cote in [[-15.0, -1.0, 4], [2.8, 1.0, 5]]:
		for k in cote[2]:
			var xa: float = cote[0] + cote[1] * k * 3.0
			var xb: float = xa + cote[1] * 3.0
			var ya: float = h.call(xa, 64.0)
			var yb: float = h.call(xb, 64.0)
			var n := Node3D.new()
			n.position = Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, 64.0)
			n.rotation.z = atan2(yb - ya, xb - xa) if xb > xa else atan2(ya - yb, xa - xb)
			g.add_child(n)
			Village.accessoire(c, n, "cloture", Vector3.ZERO, 0.0, Vector3(3.0, 1.2, 0.25))
	var ys: float = h.call(-18.0, 66.0)
	var yb: float = h.call(-14.0, 62.9)
	c._tige(g, Vector3(-18.0, ys + 4.1, 66.0), Vector3(-13.0, yb + 4.75, 62.2), 0.18, 0.07, c.m.tronc)
	Village.accessoire(c, g, "balancoire", Vector3(-14.0, yb + 0.72, 62.9), 24.0)
	Village.accessoire(c, g, "banc", Vector3(0.9, h.call(0.9, 65.9), 65.9), 180.0, Vector3(1.7, 0.8, 0.5))
	Village.accessoire(c, g, "buches", Vector3(-13.3, h.call(-13.3, 65.7), 65.7), 0.0, Vector3(2.2, 1.0, 0.7))
	c._mesh(g, QuartierFleuve._anneau(0.42, 0.02), Village.mats_accessoires().traverse, Vector3(-7.6, h.call(-7.6, 66.2) + 0.40, 66.2), Vector3(76, 0, 12))
	for q in [[1.4, 58.2, 0.55], [4.6, 54.5, 0.42], [-8.0, 57.0, 0.65], [-8.9, 57.6, 0.35], [-11.5, 56.0, 0.5], [2.6, 59.5, 0.3]]:
		Abords.rocher(c, g, Vector3(q[0], h.call(q[0], q[1]), q[1]), q[2], int(q[2] * 100.0) + 7, Village.mats_accessoires().pierre)
	# Herbe et fleurs de la colline (Abords), et bords du chemin.
	Abords.prairie(c, "PrairieEcole", Rect2(-26, 46, 22, 26), 360, 510, _libre, 0.16)
	Abords.prairie(c, "PrairieEcole2", Rect2(-1, 46, 24, 26), 360, 511, _libre, 0.16)
	for s in [-1.0, 1.0]:
		Abords.herbe_au_pied(c, "HerbeCheminEcole", CHEMIN.slice(1).map(func(p: Vector2) -> Vector2: return p + Vector2(s * 2.4, 0)), 0.6, 512 + int(s), _libre, 6.0)
	Abords.plate_bande(c, g, Vector2(-9.8, 66.0), Vector2(-7.0, 66.0), 516, c.m.fleur_blanche)
	Abords.plate_bande(c, g, Vector2(-1.2, 66.0), Vector2(-0.3, 66.0), 517, c.m.fleur_blanche)


static func _libre(p: Vector2) -> bool:
	if absf(p.y - z_ruisseau(p.x)) < 2.0 and p.x > RUISSEAU_X.x and p.x < RUISSEAU_X.y + 3.5:
		return false
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < 2.0:
			return false
	return not Rect2(-10.4, 64.0, 14.6, 17.0).has_point(p) and not Rect2(-15.0, 65.5, 5.0, 5.0).has_point(p)
