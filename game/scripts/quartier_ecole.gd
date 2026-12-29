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
const CHEMIN := [Vector2(-3.5, 15.4), Vector2(-3.5, 19.0), Vector2(-3.0, 30.0), Vector2(-2.0, 44.0), Vector2(-2.6, 54.0), Vector2(-1.6, 63.4)]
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
		c._collision(g, Vector3(xb - xa + 0.1, 1.4, 4.6), Vector3((xa + xb) * 0.5, 0.7, zm))
		xa = xb
	c._collision(g, Vector3(2.8, 1.6, 3.2), Vector3(RUISSEAU_X.y + 1.6, 0.8, z0))
	_berges(c, g, rives)
	# Une rangée de troncs fins de chaque côté : le ruisseau coule dans un bois (ép. 3 04:35).
	var fin := RUISSEAU_X.x + 1.0
	while fin < RUISSEAU_X.y:
		for s: float in [-1.0, 1.0]:
			var q := Vector2(fin + rng.randf_range(-0.8, 0.8), z_ruisseau(fin) + s * rng.randf_range(2.7, 3.2))
			if absf(q.x - X_PONT) > 4.0 and _libre_de_maisons(q):
				var h := rng.randf_range(4.2, 6.0)
				c._tige(g, Vector3(q.x, -0.1, q.y), Vector3(q.x + rng.randf_range(-0.5, 0.5), h, q.y + s * 0.4), 0.17, 0.09, c.m.tronc)
				for o: Vector3 in [Vector3(0, h, 0), Vector3(0.7, h - 0.6, s * 0.5), Vector3(-0.6, h + 0.5, 0)]:
					var feuilles: Array = []
					for f in 16:
						var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 1), rng.randf_range(-1, 1)).normalized()
						feuilles.append([Vector3(q.x, 0, q.y) + o + d * 0.8, d, rng.randf_range(0.6, 0.95), rng.randf(), rng.randf()])
					c._cartes(g, feuilles, c.m.feuilles)
		fin += 3.4
	# De grands arbres au bord de l'eau (ép. 2 04:13).
	var n := 0
	for q: Array in [[-6.3, 32.2, 0.95], [-14.0, 33.0, 0.95], [-30.0, 38.6, 1.2], [-37.0, 32.6, 1.1], [1.6, 38.4, 0.9], [-8.6, 38.6, 0.85],
			[-18.5, 37.8, 1.0], [-23.0, 33.0, 0.9], [-41.5, 38.0, 1.0]]:
		if QuartierMaisons.chez_quelqu_un(Vector2(q[0], q[1])):
			continue
		c._arbre(g, Vector3(q[0], 0, q[1]), q[2], 700 + n)
		n += 1


## Le ruisseau est « en contrebas » (ép. 2 04:13, 3 04:35) : le sol du jeu est plat, alors ce sont les berges qui montent,
## un bourrelet d'herbe de chaque côté avec un second rang de gros rochers et des marches d'écume dans le courant.
static func _berges(c, g: StaticBody3D, rives: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 356
	var ecume := Materiaux.decor(Color(0.88, 0.95, 0.97), {ligne = 0.0, seuil = -0.9})
	# Profil d'une berge, du bord de l'eau vers le pré : (écart au milieu du ruisseau, hauteur).
	var profil := [Vector2(1.35, 0.0), Vector2(1.75, 0.62), Vector2(2.15, 0.78), Vector2(2.85, 0.0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var herbes: Array = []
	var haut := func(x: float, s: float) -> float:
		if absf(x - X_PONT) < 3.2 or x > RUISSEAU_X.y - 0.4 or QuartierMaisons.chez_quelqu_un(Vector2(x, z_ruisseau(x) + s * 2.4)):
			return 0.0
		return clampf((absf(x - X_PONT) - 3.2) / 1.2, 0.0, 1.0) * (1.0 + 0.2 * sin(x * 1.7 + s))
	var x := RUISSEAU_X.x
	var k := 0
	while x < RUISSEAU_X.y:
		var x1 := minf(x + 0.6, RUISSEAU_X.y)
		for s: float in [-1.0, 1.0]:
			var h0: float = haut.call(x, s)
			var h1: float = haut.call(x1, s)
			if h0 <= 0.0 and h1 <= 0.0:
				continue
			for i in profil.size() - 1:
				var p: Vector2 = profil[i]
				var q: Vector2 = profil[i + 1]
				var a := Vector3(x, p.y * h0 + 0.01, z_ruisseau(x) + s * p.x)
				var b := Vector3(x1, p.y * h1 + 0.01, z_ruisseau(x1) + s * p.x)
				var d := Vector3(x1, q.y * h1 + 0.01, z_ruisseau(x1) + s * q.x)
				var e := Vector3(x, q.y * h0 + 0.01, z_ruisseau(x) + s * q.x)
				var n := Vector3(0, q.x - p.x, -s * (q.y - p.y)).normalized()
				for v: Vector3 in ([a, d, b, a, e, d] if s < 0.0 else [a, b, d, a, d, e]):
					st.set_normal(n)
					st.add_vertex(v)
			for j in 5:
				var z := z_ruisseau(x) + s * rng.randf_range(1.9, 2.7)
				herbes.append([Vector3(x + rng.randf_range(0.0, 0.6), h0 * (0.75 if absf(z - z_ruisseau(x)) < 2.2 else 0.25), z), Vector3.UP, rng.randf_range(0.25, 0.6), rng.randf(), rng.randf()])
			if h0 > 0.6 and rng.randf() < 0.85:
				Abords.rocher(c, g, Vector3(x + rng.randf_range(0.0, 0.6), rng.randf_range(0.12, 0.42), z_ruisseau(x) + s * rng.randf_range(1.55, 1.8)), rng.randf_range(0.34, 0.6), 4200 + k, rives[k % 2])
			k += 1
		x = x1
	st.index()
	c._mesh(g, st.commit(), c.m.herbe, Vector3.ZERO)
	c._cartes(g, herbes, c.m.herbe_pre)
	for m: float in [-33.0, -21.0, -10.5, -7.2]:  # de petits seuils de rochers, l'eau éclabousse contre la pierre
		var z := z_ruisseau(m)
		for j in 4:
			var ou := Vector3(m + rng.randf_range(-0.25, 0.25), -0.1, z - 1.0 + j * 0.66 + rng.randf_range(-0.12, 0.12))
			Abords.rocher(c, g, ou, rng.randf_range(0.24, 0.38), 4600 + int(-m) * 5 + j, rives[j % 2])
			for e in 4:  # l'eau coule vers l'ouest : les éclats sont de ce côté des pierres
				var long := rng.randf_range(0.1, 0.34)
				c._tige(g, ou + Vector3(-0.22, 0.15, rng.randf_range(-0.2, 0.2)), ou + Vector3(-0.3 - long, 0.14, rng.randf_range(-0.35, 0.35)), 0.035, 0.008, ecume)
	# Les piles de pierres empilées sous les deux bouts du pont.
	for s: float in [-1.0, 1.0]:
		for dx: float in [-1.9, 1.9]:
			for etage in 5:
				for k2 in 2:
					Abords.rocher(c, g, Vector3(X_PONT + dx + rng.randf_range(-0.1, 0.1) + (k2 - 0.5) * 0.35, etage * 0.24 - 0.08, Z_RUISSEAU + s * 1.55), 0.24, 4700 + etage * 4 + k2 + int(dx + s * 8), rives[(etage + k2) % 2])


static func _libre_de_maisons(q: Vector2) -> bool:
	return not QuartierMaisons.chez_quelqu_un(q) and Geometry2D.get_closest_point_to_segment(q, CHEMIN[1], CHEMIN[2]).distance_to(q) > 3.0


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
	c._collision(g, Vector3(5.0, 8.0, 2.0), Vector3(3.5, 4.0, -4.5))
	Abords.perron(c, g, 2.4, 5.5, 5.5, 6.6, 2.6, 0.5, 0.0, -1.0)


## La colline nue de l'animé (ép. 1, plans 1895 et 1901) : herbe rase, un très gros arbre au bord du chemin, quelques arbres isolés.
static func _abords(c) -> void:
	var g: StaticBody3D = c._groupe("EcoleAbords", Vector3.ZERO, 0.0)
	# La petite remise, à gauche et en retrait (on la devine au loin).
	var p := Vector3(-18.0, Relief.hauteur(-18.0, 74.0), 74.0)
	var mur := Village._planches(Color(0.46, 0.34, 0.27), 0.2)
	var toit := Materiaux.decor(Color(0.25, 0.20, 0.21), {force_pinceau = 0.12, motif = 1, pas_motif = 0.2, motif_partout = true})
	var r: StaticBody3D = c._maison("Remise", p, 90.0, 3.0, 3.4, 2.2, mur, toit, c.m.boiserie)
	c._porte(r, Vector3(1.5, 0.0, -0.7), 90.0)
	var places := [[Vector2(7.5, 54.0), 1.9], [Vector2(-21.0, 66.0), 1.2], [Vector2(-23.5, 70.0), 1.1], [Vector2(17.0, 72.0), 1.2], [Vector2(2.0, 86.0), 1.3], [Vector2(-10.0, 88.0), 1.2]]
	for i in places.size():
		var q: Vector2 = places[i][0]
		var pos := Vector3(q.x, Relief.hauteur(q.x, q.y), q.y)
		c._arbre(g, pos, places[i][1], 500 + i)
		c.positions_arbres.append(pos)
	c._buisson(g, Abords.sol(-8.8, 56.0), 1.0)  # un seul buisson sombre, au premier plan (1895)
	# Herbe rase, presque sans fleurs.
	Abords.prairie(c, "PrairieEcole", Rect2(-26, 46, 22, 26), 150, 510, _libre, 0.02)
	Abords.prairie(c, "PrairieEcole2", Rect2(-1, 46, 24, 26), 150, 511, _libre, 0.02)
	for s in [-1.0, 1.0]:
		Abords.herbe_au_pied(c, "HerbeCheminEcole", CHEMIN.slice(1).map(func(q: Vector2) -> Vector2: return q + Vector2(s * 2.4, 0)), 0.5, 512 + int(s), _libre, 4.0)


static func _libre(p: Vector2) -> bool:
	if absf(p.y - z_ruisseau(p.x)) < 2.0 and p.x > RUISSEAU_X.x and p.x < RUISSEAU_X.y + 3.5:
		return false
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < 2.0:
			return false
	return not Rect2(-10.4, 64.0, 14.6, 17.0).has_point(p) and not Rect2(-20.0, 71.5, 4.5, 5.0).has_point(p) and not QuartierMaisons.chez_quelqu_un(p)
