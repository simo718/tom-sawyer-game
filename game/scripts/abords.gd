@tool
class_name Abords
extends RefCounted
## Les abords d'un lieu : ce qui fait qu'une maison n'est pas posée sur une pelouse vide (image de gameplay).
## Tout est posé sur le relief (`Relief.hauteur`). `c` = la cour (cour_polly.gd), qui fournit matériaux et outils.


static func sol(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, Relief.hauteur(x, z) + y, z)


## Herbe haute par bouquets et fleurs dans un rectangle. `libre` : fonction (Vector2) -> bool, faux = ne rien planter là.
static func prairie(c, nom: String, zone: Rect2, bouquets: int, graine: int, libre: Callable, part_fleurs := 0.12) -> void:
	var g := Node3D.new()
	g.name = nom
	g.add_to_group("prairies")
	c.add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var herbes: Array = []
	var plantes: Array = []
	var fleurs := {c.m.fleur_jaune: [], c.m.fleur_blanche: [], c.m.fleur_rose: []}
	for i in bouquets:
		var o := Vector2(rng.randf_range(zone.position.x, zone.end.x), rng.randf_range(zone.position.y, zone.end.y))
		var gros := rng.randf()  # peu de grands massifs, beaucoup de petites touffes
		var t := lerpf(0.24, 0.85, gros * gros)
		var fleuri := rng.randf() < part_fleurs
		var couleur: Material = fleurs.keys()[rng.randi() % 3]
		for k in int(4.0 + 15.0 * gros * gros):
			var q := o + Vector2(rng.randfn(0.0, 0.2 + 0.25 * gros), rng.randfn(0.0, 0.2 + 0.25 * gros))
			if not libre.call(q):
				continue
			herbes.append([sol(q.x, q.y), Vector3.UP, t * rng.randf_range(0.6, 1.25), rng.randf(), rng.randf()])
			if fleuri:
				fleurs[couleur].append([sol(q.x, q.y, rng.randf_range(0.15, 0.4)), Vector3.UP, rng.randf_range(0.05, 0.08), rng.randf(), rng.randf()])
		if i % 6 == 0 and libre.call(o):
			for k in 6:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.0), rng.randf_range(-1, 1)).normalized()
				plantes.append([sol(o.x, o.y, 0.12) + d * Vector3(0.3, 0.3, 0.3), d, rng.randf_range(0.13, 0.19), rng.randf(), rng.randf()])
	c._cartes(g, herbes, c.m.herbe_pre)
	c._cartes(g, plantes, c.m.feuilles_bas)
	for mat in fleurs:
		if not fleurs[mat].is_empty():
			c._cartes(g, fleurs[mat], mat)


## Herbe au pied d'une clôture, d'une haie, d'un chemin (points = Vector2).
static func herbe_au_pied(c, nom: String, points: Array, largeur: float, graine: int, libre: Callable, densite := 9.0) -> void:
	var g := Node3D.new()
	g.name = nom
	g.add_to_group("prairies")
	c.add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var herbes: Array = []
	for k in points.size() - 1:
		var a: Vector2 = points[k]
		var b: Vector2 = points[k + 1]
		var nor := (b - a).normalized().orthogonal()
		for i in int(a.distance_to(b) * densite):
			var p := a.lerp(b, rng.randf()) + nor * rng.randf_range(-largeur, largeur)
			if libre.call(p):
				herbes.append([sol(p.x, p.y), Vector3.UP, rng.randf_range(0.2, 0.55), rng.randf(), rng.randf()])
	c._cartes(g, herbes, c.m.herbe_pre)


## Plate-bande fleurie de a à b (au pied d'un mur ou d'une clôture).
static func plate_bande(c, g: Node3D, a: Vector2, b: Vector2, graine: int, mat_fleur: Material, largeur := 0.45) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var feuilles: Array = []
	var fleurs: Array = []
	for i in int(a.distance_to(b) * 9.0):
		var p := a.lerp(b, rng.randf()) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * largeur * 0.5
		var h := rng.randf_range(0.1, 0.5)
		var d := Vector3(rng.randf_range(-1, 1), 0.8, rng.randf_range(-1, 1)).normalized()
		feuilles.append([sol(p.x, p.y, h), d, rng.randf_range(0.13, 0.2), rng.randf(), rng.randf()])
		if i % 2 == 0:
			fleurs.append([sol(p.x, p.y, h + rng.randf_range(0.1, 0.25)) + d * 0.1, Vector3.UP, rng.randf_range(0.06, 0.095), rng.randf(), rng.randf()])
	c._cartes(g, feuilles, c.m.feuilles_bas)
	c._cartes(g, fleurs, mat_fleur)


## Arbres, buissons et coeurs de feuillage plus clairs pour les lieux hors de la cour de Polly (qui garde ses couleurs mesurées).
static func au_soleil(c, oui: bool) -> void:
	if oui:
		c.m.tronc_cour = c.m.tronc
		c.m.tronc = c.m.tronc_soleil
		c.m.feuilles_arbre = c.m.feuilles_soleil
		c.m.coeur = c.m.coeur_soleil
	else:
		c.m.tronc = c.m.tronc_cour
		for k in ["tronc_cour", "feuilles_arbre", "coeur"]:
			c.m.erase(k)


## Massif rond où se mêlent toutes les fleurs : hautes au centre, basses au bord.
static func massif(c, g: Node3D, centre: Vector2, rayon: Vector2, graine: int, couleurs: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	if couleurs.is_empty():
		couleurs = [c.m.fleur_rouge, c.m.fleur_jaune, c.m.fleur_rose, c.m.fleur_blanche, c.m.fleur_bleue]
	var feuilles: Array = []
	var fleurs: Array = couleurs.map(func(_k): return [])
	for i in int(rayon.x * rayon.y * 52.0) + 14:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := centre + Vector2(cos(a) * rayon.x, sin(a) * rayon.y) * r
		var h := (0.14 + 0.42 * (1.0 - r * r)) * rng.randf_range(0.6, 1.3)
		var d := Vector3(cos(a) * r, 0.9, sin(a) * r).normalized()
		feuilles.append([sol(p.x, p.y, h * 0.55), d, rng.randf_range(0.14, 0.21), rng.randf(), rng.randf()])
		# Les couleurs vont par taches, pas en confettis.
		var k := int((sin(p.x * 2.1 + graine) + cos(p.y * 2.7 + graine * 0.7) + 2.0) * 0.25 * couleurs.size()) % couleurs.size()
		for q in (2 if i % 2 else 0):
			fleurs[k].append([sol(p.x + rng.randf_range(-0.12, 0.12), p.y + rng.randf_range(-0.12, 0.12), h + 0.06 + 0.08 * q), Vector3.UP, rng.randf_range(0.045, 0.10), rng.randf(), rng.randf()])
	c._cartes(g, feuilles, c.m.feuilles_bas)
	for k in couleurs.size():
		if not fleurs[k].is_empty():
			c._cartes(g, fleurs[k], couleurs[k])


## Plante grimpante le long de `points` (repère de g), plaquée contre un mur de normale `nor` ; `fleur` = null : du lierre.
static func grimpant(c, g: Node3D, points: Array, nor: Vector3, largeur: float, graine: int, fleur: Material = null, densite := 26.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var cote := nor.cross(Vector3.UP).normalized()
	var feuilles: Array = []
	var fleurs: Array = []
	for k in points.size() - 1:
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		for i in int(a.distance_to(b) * densite) + 1:
			var e := rng.randfn(0.0, 0.45) * largeur
			var p := a.lerp(b, rng.randf()) + cote * e + Vector3(0, rng.randfn(0.0, 0.3) * largeur, 0) + nor * rng.randf_range(0.02, 0.10)
			feuilles.append([p, (nor + Vector3(0, 0.3, 0) + cote * rng.randf_range(-0.4, 0.4)).normalized(), rng.randf_range(0.10, 0.16), rng.randf(), rng.randf()])
			if fleur != null and rng.randf() < 0.42:
				fleurs.append([p + nor * 0.07, nor, rng.randf_range(0.05, 0.08), rng.randf(), rng.randf()])
	c._cartes(g, feuilles, c.m.feuilles_buisson)
	if not fleurs.is_empty():
		c._cartes(g, fleurs, fleur)


## Pas japonais : dalles irrégulières posées dans l'herbe.
static func dalles(c, g: Node3D, points: Array, graine: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	for p: Vector2 in points:
		c._mesh(g, c._sphere(1.0, 9, 4), Village.mats_accessoires().pierre, sol(p.x, p.y, 0.0), Vector3(0, rng.randf() * 360.0, 0), Vector3(rng.randf_range(0.26, 0.38), 0.05, rng.randf_range(0.2, 0.3)))


## Petit carré potager : billons de terre et rangs de légumes. `rot` en degrés.
static func potager(c, g: Node3D, centre: Vector2, taille: Vector2, rot: float, graine: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var base := Basis(Vector3.UP, deg_to_rad(rot))
	var plants: Array = []
	var rangs := int(taille.y / 0.62)
	for r in rangs:
		var z := (r + 0.5) * taille.y / rangs - taille.y * 0.5
		var o := base * Vector3(0, 0, z)
		c._boite(g, Vector3(taille.x, 0.14, 0.42), sol(centre.x + o.x, centre.y + o.z, 0.03), c.m.terre_potager, Vector3(0, rot, 0), 0.0)
		var gros := 0.13 + 0.07 * (r % 2)
		for i in int(taille.x / 0.34):
			var q := base * Vector3((i + 0.5) * 0.34 - taille.x * 0.5 + rng.randf_range(-0.04, 0.04), 0, z)
			for k in 5:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.4, 1.0), rng.randf_range(-1, 1)).normalized()
				plants.append([sol(centre.x + q.x, centre.y + q.z, 0.12) + d * gros * 0.7, d, gros * rng.randf_range(0.7, 1.0), rng.randf(), rng.randf()])
	c._cartes(g, plants, c.m.feuilles_bas)


## Haie taillée au carré de a à b (« portail-tom ») : faces presque lisses, petites feuilles plaquées, dessus plat et clair.
static func haie(c, g: Node3D, a: Vector2, b: Vector2, graine: int, haut := 1.15, epais := 0.8) -> void:
	# Sur une pente : des tronçons courts, inclinés comme le sol (d'une pièce, elle flottait au bord des collines).
	var bosse := 0.0
	for k in 9:
		var q := a.lerp(b, k / 8.0)
		bosse = maxf(bosse, absf(Relief.hauteur(q.x, q.y) - lerpf(Relief.hauteur(a.x, a.y), Relief.hauteur(b.x, b.y), k / 8.0)))
	var nb := 1 if bosse < 0.04 else int(ceil(a.distance_to(b) / 1.6))
	for k in nb:
		_troncon_haie(c, g, a.lerp(b, float(k) / nb), a.lerp(b, float(k + 1) / nb), graine + k * 31, haut, epais)


static func _troncon_haie(c, g: Node3D, a: Vector2, b: Vector2, graine: int, haut: float, epais: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var pa := sol(a.x, a.y)
	var dy := Relief.hauteur(b.x, b.y) - pa.y
	var n: StaticBody3D = c._segment(g, pa, Vector3(b.x, pa.y, b.y))
	n.rotate_object_local(Vector3.BACK, atan2(dy, a.distance_to(b)))
	var l := Vector2(a.distance_to(b), dy).length() + (0.04 if dy != 0.0 else 0.0)
	c._boite(n, Vector3(l, haut - 0.05, epais - 0.04), Vector3(l * 0.5, (haut - 0.05) * 0.5, 0), c.m.haie, Vector3.ZERO, 0.0)
	c._boite(n, Vector3(l, 0.05, epais - 0.02), Vector3(l * 0.5, haut - 0.025, 0), c.m.haie_dessus, Vector3.ZERO, 0.0)
	c._collision(n, Vector3(l, haut, epais), Vector3(l * 0.5, haut * 0.5, 0))
	var cartes: Array = []
	for i in int(l * (haut * 2.0 + epais) * 13.0):
		var u := rng.randf() * (haut * 2.0 + epais)
		var x := rng.randf() * l
		var nor := Vector3.UP
		var p := Vector3(x, haut + 0.005, rng.randf_range(-0.5, 0.5) * epais)
		if u > epais:
			nor = Vector3(0, 0, 1.0 if u < epais + haut else -1.0)
			p = Vector3(x, rng.randf_range(0.08, haut - 0.05), nor.z * (epais * 0.5 + 0.01))
		cartes.append([p, (nor + Vector3(0, 0.06, 0)).normalized(), rng.randf_range(0.08, 0.13), rng.randf(), rng.randf()])
	c._cartes(n, cartes, c.m.feuilles_buisson)


## Clôture de piquets blancs le long de points (Vector2) ; chaque tronçon est posé à la hauteur du sol.
static func cloture(c, g: Node3D, points: Array, haut := 1.15, mat: Material = null) -> void:
	for k in points.size() - 1:
		var a: Vector2 = points[k]
		var b: Vector2 = points[k + 1]
		var nb := maxi(1, int(round(a.distance_to(b) / 3.0)))
		for i in nb:
			var p := a.lerp(b, float(i) / nb)
			var q := a.lerp(b, float(i + 1) / nb)
			var y := minf(Relief.hauteur(p.x, p.y), Relief.hauteur(q.x, q.y))
			c._palissade(g, Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), haut, mat)


## Haute clôture de planches verticales, une par une, légèrement inégales (capture « portail-tom »).
static func cloture_planches(c, g: Node3D, points: Array, haut: float, mats: Array, graine: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	for k in points.size() - 1:
		var a: Vector2 = points[k]
		var b: Vector2 = points[k + 1]
		var l := a.distance_to(b)
		var nb := int(l / 0.42)
		var angle := -rad_to_deg((b - a).angle())
		for i in nb:
			var p := a.lerp(b, (i + 0.5) / nb)
			var h := haut + rng.randf_range(-0.05, 0.05)
			c._boite(g, Vector3(0.385, h, 0.05 + 0.03 * (i % 2)), sol(p.x, p.y, h * 0.5 - 0.15), mats[rng.randi() % mats.size()], Vector3(0, angle, rng.randf_range(-0.7, 0.7)))
		for i in maxi(1, int(l / 3.0)):
			var nbc := maxi(1, int(l / 3.0))
			var p := a.lerp(b, (i + 0.5) / nbc)
			c._collision(g, Vector3(l / nbc, haut, 0.2), sol(p.x, p.y, haut * 0.5), Vector3(0, angle, 0))


## Allée de briques posées en quinconce de a à b.
static func allee_briques(c, g: Node3D, a: Vector2, b: Vector2, largeur: float, mats: Array, graine: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var d := (b - a).normalized()
	var nor := Vector2(-d.y, d.x)
	var angle := -rad_to_deg(d.angle())
	var rangs := int(a.distance_to(b) / 0.17)
	var cols := int(largeur / 0.33)
	for i in rangs:
		for j in cols + 1:
			var u := (j - cols * 0.5 + (0.25 if i % 2 == 0 else -0.25)) * 0.33
			if absf(u) > largeur * 0.5 + 0.02:
				continue
			var p := a + d * (i + 0.5) * 0.17 + nor * u
			c._boite(g, Vector3(0.158, 0.05, 0.318), sol(p.x, p.y, 0.035 + rng.randf_range(-0.006, 0.006)), mats[rng.randi() % mats.size()],
				Vector3(0, angle + rng.randf_range(-1.2, 1.2), 0), 0.0)


## Lisière de forêt : rangée de grands arbres simplifiés (vus de loin), par groupes de huit pour que Godot cache les autres.
static func lisiere(c, points: Array, profondeur: float, graine: int, pas := 5.0, trouee := Rect2(), trouee2 := Rect2()) -> void:
	# `trouee` : aucun arbre là (une vue sur les collines) ; le mur du bord du monde reste.
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	# La forêt est la limite du monde : un mur invisible derrière le premier rang d'arbres (Tom pouvait marcher jusqu'au vide).
	var bord := StaticBody3D.new()
	bord.name = "BordDuMonde%d" % graine
	bord.collision_layer = 8
	bord.collision_mask = 0
	c.add_child(bord)
	for k in points.size() - 1:
		var m0: Vector2 = points[k].lerp(points[k + 1], 0.5)
		c._collision(bord, Vector3(points[k].distance_to(points[k + 1]) + 1.0, 30.0, 1.0), Vector3(m0.x, 5.0, m0.y), Vector3(0, -rad_to_deg((points[k + 1] - points[k]).angle()), 0))
	var g: Node3D = null
	var n := 0
	for k in points.size() - 1:
		var a: Vector2 = points[k]
		var b: Vector2 = points[k + 1]
		var nor := (b - a).normalized().orthogonal()
		for i in int(a.distance_to(b) / pas):
			for rang in 2:
				if n % 8 == 0:
					g = Node3D.new()
					g.name = "Lisiere%d_%d" % [graine, n / 8]
					g.add_to_group("lisieres")
					c.add_child(g)
				n += 1
				var p := a.lerp(b, (i + rng.randf()) * pas / a.distance_to(b)) + nor * (rang * profondeur * 0.5 + rng.randf_range(0, profondeur * 0.4))
				var t := rng.randf_range(0.65, 1.35) + rang * 0.3
				if trouee.has_point(p) or trouee2.has_point(p):
					continue
				var pied := sol(p.x, p.y)
				c._cylindre(g, 0.22 * t, 0.38 * t, 4.5 * t, pied + Vector3(0, 2.2 * t, 0), c.m.tronc)
				var cartes: Array = []
				var centre := pied + Vector3(0, 5.0 * t, 0)
				for l in 5:
					var ang := TAU * l / 5.0 + rng.randf()
					var r := rng.randf_range(1.7, 2.5) * t
					var o := centre + (Vector3(cos(ang) * 1.9, rng.randf_range(-0.8, 0.6), sin(ang) * 1.9) if l < 4 else Vector3(0, 2.0, 0)) * t
					c._mesh(g, c._sphere(r * (0.60 if not c.m.has("coeur") else 0.46), 9, 5), c.m.get("coeur", c.m.coeur_arbre), o)
					for q in 13:
						var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)).normalized()
						cartes.append([o + d * r * 0.85, (d + (o - centre).normalized()).normalized(), rng.randf_range(0.8, 1.15) * t, rng.randf(), rng.randf()])
				# Sous-bois au pied : on ne voit pas l'horizon entre les troncs.
				for q in 16:
					var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1), rng.randf_range(-1, 1))
					cartes.append([pied + d * Vector3(3.6, 2.0, 2.4) + Vector3(0, 0.4, 0), Vector3(d.x, 0.35, d.z).normalized(), rng.randf_range(0.8, 1.25), rng.randf(), rng.randf()])
				c._cartes(g, cartes, c.m.get("feuilles_arbre", c.m.feuilles))


## Un rocher à facettes posé dans l'herbe ; il arrête Tom s'il est gros.
static func rocher(c, g: Node3D, p: Vector3, r: float, graine: int, mat: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	# Une boule rabotée par une douzaine de plans : des facettes nettes, comme une vraie pierre.
	var plans: Array = []
	for i in 13:
		plans.append([Vector3(rng.randfn(), absf(rng.randfn()) * 0.9, rng.randfn()).normalized(), rng.randf_range(0.62, 0.9)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var pt := func(i: int, j: int) -> Vector3:
		var d := Vector3(cos(TAU * i / 14.0) * cos(PI * 0.5 * j / 6.0), sin(PI * 0.5 * j / 6.0), sin(TAU * i / 14.0) * cos(PI * 0.5 * j / 6.0))
		var k := 1.0
		for q in plans:
			var s: float = d.dot(q[0])
			if s > 0.01:
				k = minf(k, q[1] / s)
		return d * k * r * Vector3(1.15, 1.15, 0.95)
	for i in 14:
		for j in 6:
			var q := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
			for t in ([0, 1, 2, 0, 2, 3] if j < 5 else [0, 1, 2]):
				st.add_vertex(q[t])
	st.index()
	st.generate_normals()
	c._mesh(g, st.commit(), mat, p + Vector3(0, r * 0.05, 0), Vector3(0, rng.randf() * 360.0, 0))
	if r > 0.3:
		c._collision(g, Vector3(r * 1.7, r * 1.2, r * 1.4), p + Vector3(0, r * 0.3, 0))


## Collisions d'un perron : un palier plat de z0 à z1 (hauteur `haut`), puis une pente jusqu'à z2 à la place des marches.
## sens = -1 : la façade regarde vers -z. Un bloc plein empêchait Tom d'atteindre les portes.
static func perron(c, g: Node3D, x: float, z0: float, z1: float, z2: float, larg: float, haut: float, larg_palier := 0.0, sens := 1.0) -> void:
	if z1 > z0:
		c._collision(g, Vector3(maxf(larg_palier, larg), haut, z1 - z0), Vector3(x, haut * 0.5, sens * (z0 + z1) * 0.5))
	var l := Vector2(z2 - z1, haut).length()
	var a := atan2(haut, z2 - z1)
	c._collision(g, Vector3(larg, 0.2, l), Vector3(x, haut * 0.5 - 0.1 * cos(a), sens * ((z1 + z2) * 0.5 - 0.1 * sin(a))), Vector3(sens * rad_to_deg(a), 0, 0))
