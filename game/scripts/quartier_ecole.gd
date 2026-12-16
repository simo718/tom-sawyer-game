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
const CHEMIN := [Vector2(-3.5, 17.5), Vector2(-3.0, 30.0), Vector2(-2.0, 44.0), Vector2(-1.5, 54.0), Vector2(-1.0, 62.5)]
const L := 12.0   # longueur de la façade (x)
const P := 7.0    # profondeur du corps principal (z)
const H := 6.2    # hauteur des murs (deux étages)


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("CollineEcole", Vector3.ZERO, 0.0)
	Relief.terrain(c, g, "ecole")
	Relief.route(c, g, CHEMIN)
	_batiment(c)
	_abords(c)


static func _batiment(c) -> void:
	var mur: ShaderMaterial = Village._planches(Color(0.66, 0.61, 0.34), 0.22)
	var mur_ombre: ShaderMaterial = mur
	var toit := Materiaux.decor(Color(0.28, 0.24, 0.30), {force_pinceau = 0.12, motif = 1, pas_motif = 0.22, force_motif = 0.3,
		motif_partout = true})
	var blanc: ShaderMaterial = c.m.boiserie
	var sol := Relief.hauteur(ECOLE.x, ECOLE.y)
	var g: StaticBody3D = c._groupe("Ecole", Vector3(ECOLE.x, sol - 0.2, ECOLE.y), 0.0)
	# Corps principal (long, deux étages) et aile en retour (le L) vers le fond, côté est.
	c._boite(g, Vector3(L + 0.3, 0.8, P + 0.3), Vector3(0, 0.4, 0), c.m.fondation)
	c._boite(g, Vector3(L, H - 0.6, P), Vector3(0, 0.6 + (H - 0.6) * 0.5, 0), mur)
	var aile_x := L * 0.5 - 1.5
	var aile_l := 6.0
	var aile_p := 8.0
	c._boite(g, Vector3(aile_l + 0.3, 0.8, aile_p + 0.3), Vector3(aile_x, 0.4, P * 0.5 + aile_p * 0.5 - 1.0), c.m.fondation)
	c._boite(g, Vector3(aile_l, H - 0.6, aile_p), Vector3(aile_x, 0.6 + (H - 0.6) * 0.5, P * 0.5 + aile_p * 0.5 - 1.0), mur)
	# Pignon central en avant de la façade (côté -z), avec la double porte.
	var pr := 2.0
	var pl := 5.0
	c._boite(g, Vector3(pl, H - 0.6, pr), Vector3(0, 0.6 + (H - 0.6) * 0.5, -P * 0.5 - pr * 0.5), mur)
	c._boite(g, Vector3(pl + 0.3, 0.8, pr + 0.3), Vector3(0, 0.4, -P * 0.5 - pr * 0.5), c.m.fondation)
	# Planches d'angle blanches.
	for sx in [-1.0, 1.0]:
		c._boite(g, Vector3(0.16, H - 0.6, 0.16), Vector3(sx * L * 0.5, 0.6 + (H - 0.6) * 0.5, -P * 0.5), blanc)
		c._boite(g, Vector3(0.14, H - 0.6, 0.14), Vector3(sx * pl * 0.5, 0.6 + (H - 0.6) * 0.5, -P * 0.5 - pr), blanc)
	# Toit du corps principal : faîte le long de x (nœud tourné de 90° : son axe z devient x).
	var toit_p := Node3D.new()
	toit_p.position = Vector3(0, H, 0)
	toit_p.rotation_degrees.y = 90.0
	g.add_child(toit_p)
	var montee: float = c._toit(toit_p, P, L, 0.0, 38.0, mur, toit, 0.5, blanc)
	# Toit de l'aile (faîte le long de z) et du pignon central (faîte le long de z aussi, plus petit).
	var toit_a := Node3D.new()
	toit_a.position = Vector3(aile_x, H, P * 0.5 + aile_p * 0.5 - 1.0)
	g.add_child(toit_a)
	c._toit(toit_a, aile_l, aile_p, 0.0, 38.0, mur, toit, 0.5, blanc)
	var toit_g := Node3D.new()
	toit_g.position = Vector3(0, H, -P * 0.5 - pr * 0.5 + 1.2)
	g.add_child(toit_g)
	var montee_g: float = c._toit(toit_g, pl, pr + 2.4, 0.0, 50.0, mur, toit, 0.35, blanc)
	# Fenêtre en arc dans le pignon (grenier).
	QuartierEglise._fenetre_arc(c, g, Vector3(0, H + 0.9, -P * 0.5 - pr - 0.02), 180.0, 0.5, 0.7)
	# Façade : fenêtres à petits carreaux, deux étages, de part et d'autre du pignon central.
	var zf := -P * 0.5
	for e in 2:
		var y := 1.9 + e * 2.9
		for x in [-5.0, -3.4, -1.8 - 0.0, 1.8, 3.4, 5.0]:
			if absf(x) < 2.6:
				continue
			c._fenetre(g, Vector3(x, y, zf), 180.0, 0.95, 1.45, null)
		# Pignon : fenêtres du haut ; en bas, la porte.
		if e == 1:
			for x in [-1.0, 1.0]:
				c._fenetre(g, Vector3(x, y, zf - pr), 180.0, 0.95, 1.45, null)
	for x in [-1.9, 1.9]:
		c._fenetre(g, Vector3(x, 1.9, zf - pr), 180.0, 0.95, 1.45, null)
	# Double porte blanche et perron de trois marches.
	c._boite(g, Vector3(1.7, 2.5, 0.08), Vector3(0, 0.6 + 1.25, zf - pr - 0.04), blanc)
	c._boite(g, Vector3(1.4, 2.3, 0.1), Vector3(0, 0.6 + 1.15, zf - pr - 0.06), Village._unie(Color(0.93, 0.92, 0.88)))
	c._boite(g, Vector3(0.05, 2.3, 0.12), Vector3(0, 0.6 + 1.15, zf - pr - 0.08), c.m.porte, Vector3.ZERO, 0.0)
	for k in 3:
		c._boite(g, Vector3(2.6 - k * 0.3, 0.2, 0.7), Vector3(0, 0.1 + k * 0.2, zf - pr - 0.4 - (2 - k) * 0.5), c.m.fondation)
	# Flancs et arrière : fenêtres.
	for e in 2:
		var y := 1.9 + e * 2.9
		for fz in [-1.5, 1.5]:
			c._fenetre(g, Vector3(-L * 0.5, y, fz), -90.0, 0.95, 1.45, null)
		for fz in [P * 0.5 + 1.8, P * 0.5 + 4.6, P * 0.5 + 7.0]:
			c._fenetre(g, Vector3(aile_x + aile_l * 0.5, y, fz), 90.0, 0.95, 1.45, null)
			c._fenetre(g, Vector3(aile_x - aile_l * 0.5, y, fz), -90.0, 0.95, 1.45, null)
	# Cheminées de brique aux deux bouts du faîte.
	for sx in [-1.0, 1.0]:
		c._boite(g, Vector3(0.9, 2.4, 0.9), Vector3(sx * (L * 0.5 - 1.2), H + montee + 0.1, 0.6), c.m.brique)
		c._boite(g, Vector3(1.1, 0.18, 1.1), Vector3(sx * (L * 0.5 - 1.2), H + montee + 1.35, 0.6), c.m.fondation)
	# Clocheton à girouette au milieu du faîte.
	var tour := Node3D.new()
	tour.position = Vector3(0, H + montee - 0.2, 0)
	g.add_child(tour)
	c._boite(tour, Vector3(1.5, 1.4, 1.5), Vector3(0, 0.7, 0), mur)
	c._boite(tour, Vector3(0.9, 0.7, 0.06), Vector3(0, 0.75, -0.78), c.m.porte)
	c._boite(tour, Vector3(1.8, 0.14, 1.8), Vector3(0, 1.45, 0), blanc)
	var toiture := CylinderMesh.new()
	toiture.top_radius = 0.0
	toiture.bottom_radius = 1.15
	toiture.height = 1.5
	toiture.radial_segments = 4
	c._mesh(tour, toiture, toit, Vector3(0, 2.25, 0), Vector3(0, 45, 0))
	c._boite(tour, Vector3(0.06, 1.2, 0.06), Vector3(0, 3.4, 0), toit, Vector3.ZERO, 0.0)
	c._boite(tour, Vector3(0.7, 0.06, 0.06), Vector3(0, 3.7, 0), toit, Vector3.ZERO, 0.0)
	# Collision : un bloc pour le corps, un pour l'aile.
	c._collision(g, Vector3(L, H + montee * 0.7, P), Vector3(0, (H + montee * 0.7) * 0.5, 0))
	c._collision(g, Vector3(aile_l, H + montee * 0.7, aile_p), Vector3(aile_x, (H + montee * 0.7) * 0.5, P * 0.5 + aile_p * 0.5 - 1.0))
	c._collision(g, Vector3(pl, H, pr), Vector3(0, H * 0.5, -P * 0.5 - pr * 0.5))


## Remise, barrière d'entrée, arbres et buissons autour de l'école.
static func _abords(c) -> void:
	var g: StaticBody3D = c._groupe("EcoleAbords", Vector3.ZERO, 0.0)
	# La remise à gauche (cabanon en planches brunes, petit toit).
	var p := Vector3(-12.5, Relief.hauteur(-12.5, 68.0), 68.0)
	var mur := Village._planches(Color(0.45, 0.33, 0.26), 0.2)
	var toit := Materiaux.decor(Color(0.30, 0.24, 0.26), {force_pinceau = 0.12})
	var r: StaticBody3D = c._maison("Remise", p, 90.0, 3.4, 4.2, 2.4, mur, toit, c.m.boiserie)
	c._porte(r, Vector3(0, 0.0, 2.1))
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
