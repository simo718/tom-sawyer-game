@tool
class_name QuartierFleuve
extends RefCounted
## Le débarcadère et l'île Jackson.
##
## D'après la série (references/lieux/debarcadere, ile-jackson) : à St. Petersburg, le bateau à vapeur accoste à un quai de
## pierres rondes au bord du fleuve, avec une passerelle blanche, des balles de coton empilées et un entrepôt de planches au toit
## sombre. L'île Jackson est une île boisée au milieu du fleuve, avec une plage et un feu de camp (marmite sur trépied).

## Le ponton de bois (axe x), qui part de la rive (z = Z_RIVE) vers le fleuve.
const PONTON_X := 40.0
const PONTON_LARGEUR := 2.6
const PONTON_LONGUEUR := 15.0
const HAUT_PONTON := 0.32
## Rive en pierre : de part et d'autre du ponton.
const QUAI_X0 := 29.0  # 22 jusqu'au 22/12/2026 : il dépassait à gauche des arbres, vu du chemin
const QUAI_X1 := 64.0
## Entrepôt derrière le quai.
const ENTREPOT := Vector2(56.0, -17.5)
## L'île Jackson : centre et demi-axes (x, z).
const ILE := Vector2(-58.0, -74.0)
const ILE_RAYON := Vector2(20.0, 9.0)


static func construire(c) -> void:
	_quai(c)
	_entrepot(c)
	_ile(c)


## Ouverture du mur invisible de la rive : le ponton doit rester accessible.
static func ouverture_mur() -> Vector2:
	return Vector2(PONTON_X - PONTON_LARGEUR * 0.5 - 0.5, PONTON_X + PONTON_LARGEUR * 0.5 + 0.5)


static func _quai(c) -> void:
	var zr: float = c.Z_RIVE
	var g: StaticBody3D = c._groupe("Debarcadere", Vector3.ZERO, 0.0)
	var pierre := Materiaux.decor(Color(0.60, 0.57, 0.52), {teinte_ombre = Color(0.76, 0.74, 0.78), force_pinceau = 0.18, motif = 1, pas_motif = 0.5, force_motif = 0.25})
	var sombre := Village._unie(Color(0.34, 0.30, 0.30))
	var planches: ShaderMaterial = c.m.plancher
	var bois: ShaderMaterial = c.m.bois_brut
	var o := ouverture_mur()
	# Soubassement de pierres le long de la rive, de chaque côté du ponton ; en dessous, un talus de cailloux.
	for seg in [Vector2(QUAI_X0, o.x), Vector2(o.y, QUAI_X1)]:
		var l: float = seg.y - seg.x
		c._boite(g, Vector3(l, 0.8, 0.9), Vector3((seg.x + seg.y) * 0.5, 0.3, zr + 0.2), pierre)
		c._boite(g, Vector3(l, 0.12, 1.1), Vector3((seg.x + seg.y) * 0.5, 0.72, zr + 0.2), c.m.sable)  # dalle de couronnement
		# Joints : lignes verticales sombres espacées irrégulièrement.
		var x: float = seg.x + 0.6
		var rng := RandomNumberGenerator.new()
		rng.seed = int(seg.x * 10.0)
		while x < seg.y - 0.3:
			c._boite(g, Vector3(0.05, 0.7, 0.02), Vector3(x, 0.3, zr - 0.27), sombre, Vector3.ZERO, 0.0)
			x += rng.randf_range(0.5, 1.1)
		c._boite(g, Vector3(l, 0.04, 0.02), Vector3((seg.x + seg.y) * 0.5, 0.2, zr - 0.27), sombre, Vector3.ZERO, 0.0)
		c._boite(g, Vector3(l, 0.04, 0.02), Vector3((seg.x + seg.y) * 0.5, 0.5, zr - 0.27), sombre, Vector3.ZERO, 0.0)
	# Pavage de pierre devant le quai (on y descend du chemin sans marche).
	c._plan(g, Vector2(QUAI_X1 - QUAI_X0, 8.0), Vector3((QUAI_X0 + QUAI_X1) * 0.5, 0.022, zr + 4.6), pierre)
	# La rampe qui monte sur le ponton, puis le ponton lui-même.
	var x0 := PONTON_X
	var rampe_l := 3.0
	var z_rampe := zr + 3.2
	var angle := rad_to_deg(atan2(HAUT_PONTON, rampe_l))
	c._boite(g, Vector3(PONTON_LARGEUR, 0.1, rampe_l + 0.05), Vector3(x0, HAUT_PONTON * 0.5 - 0.02, z_rampe - rampe_l * 0.5 + 0.2),
		planches, Vector3(angle, 0, 0))
	c._collision(g, Vector3(PONTON_LARGEUR, 0.1, rampe_l + 0.05), Vector3(x0, HAUT_PONTON * 0.5 - 0.02, z_rampe - rampe_l * 0.5 + 0.2),
		Vector3(angle, 0, 0))
	var z_debut := zr + 0.2 - 0.0
	var z_fin := zr - PONTON_LONGUEUR
	var l_p: float = z_debut - z_fin
	c._boite(g, Vector3(PONTON_LARGEUR, 0.1, l_p), Vector3(x0, HAUT_PONTON - 0.05, (z_debut + z_fin) * 0.5), planches)
	c._collision(g, Vector3(PONTON_LARGEUR, 0.2, l_p), Vector3(x0, HAUT_PONTON - 0.1, (z_debut + z_fin) * 0.5))
	# Lames de rive et poutres transversales dessous (donnent des lignes aux planches).
	for k in int(l_p / 1.2):
		var z := z_debut - 0.5 - k * 1.2
		c._boite(g, Vector3(PONTON_LARGEUR + 0.3, 0.14, 0.16), Vector3(x0, HAUT_PONTON - 0.2, z), bois, Vector3.ZERO, 0.0)
	# Pilotis qui plongent dans l'eau, garde-corps (poteaux + lisse) et petite butée au bout.
	for k in int(l_p / 2.5) + 1:
		var z := z_debut - 0.8 - k * 2.5
		for s in [-1.0, 1.0]:
			var px: float = x0 + s * (PONTON_LARGEUR * 0.5 - 0.08)
			c._cylindre(g, 0.11, 0.12, 2.2, Vector3(px, HAUT_PONTON - 1.0, z), bois)
			c._cylindre(g, 0.07, 0.07, 0.85, Vector3(px, HAUT_PONTON + 0.42, z), bois)
	for s in [-1.0, 1.0]:
		var px: float = x0 + s * (PONTON_LARGEUR * 0.5 - 0.08)
		c._boite(g, Vector3(0.07, 0.07, l_p), Vector3(px, HAUT_PONTON + 0.82, (z_debut + z_fin) * 0.5), bois, Vector3.ZERO, 0.0)
		c._collision(g, Vector3(0.2, 1.4, l_p), Vector3(px, 0.9, (z_debut + z_fin) * 0.5))
	c._boite(g, Vector3(PONTON_LARGEUR, 0.07, 0.07), Vector3(x0, HAUT_PONTON + 0.82, z_fin), bois, Vector3.ZERO, 0.0)
	c._collision(g, Vector3(PONTON_LARGEUR, 1.4, 0.2), Vector3(x0, 0.9, z_fin))
	# Bittes d'amarrage et lanterne sur poteau à l'entrée du ponton.
	for s in [-1.0, 1.0]:
		c._cylindre(g, 0.1, 0.13, 0.4, Vector3(x0 + s * (PONTON_LARGEUR * 0.5 + 1.2), 0.9, zr + 0.2), sombre)
	var poteau := Vector3(x0 + PONTON_LARGEUR * 0.5 + 0.9, 0, zr + 2.0)
	c._cylindre(g, 0.07, 0.09, 3.0, poteau + Vector3(0, 1.5, 0), bois)
	c._boite(g, Vector3(0.3, 0.38, 0.3), poteau + Vector3(0, 3.1, 0), Village._unie(Color(0.96, 0.84, 0.44)))
	c._boite(g, Vector3(0.42, 0.08, 0.42), poteau + Vector3(0, 3.36, 0), sombre)
	c._collision(g, Vector3(0.3, 3.0, 0.3), poteau + Vector3(0, 1.5, 0))
	# Balles de coton empilées sur le quai (comme dans la série) et quelques caisses.
	var coton := Materiaux.decor(Color(0.66, 0.62, 0.56), {force_pinceau = 0.12, motif = 1, pas_motif = 0.18, force_motif = 0.2})
	var cerclage := Village._unie(Color(0.25, 0.20, 0.17))
	var piles := [Vector3(30.0, 0, zr + 3.0), Vector3(33.0, 0, zr + 4.0), Vector3(54.0, 0, zr + 3.5), Vector3(57.5, 0, zr + 3.0)]
	for i in piles.size():
		var p: Vector3 = piles[i]
		var n := 3 if i % 2 == 0 else 2
		for k in n:
			_balle(c, g, p + Vector3(k * 1.25, 0.0, 0.0), 0.0, coton, cerclage)
		if n == 3:
			_balle(c, g, p + Vector3(0.62, 0.62, 0.0), 0.0, coton, cerclage)
		else:
			_balle(c, g, p + Vector3(0.62, 0.62, 0.0), 8.0, coton, cerclage)
	var caisse: ShaderMaterial = c.m.bois_brut
	c._boite(g, Vector3(0.9, 0.7, 0.9), Vector3(41.0 + 3.6, 0.38, zr + 4.2), caisse, Vector3(0, 12, 0))
	c._boite(g, Vector3(0.7, 0.55, 0.7), Vector3(41.0 + 3.7, 1.0, zr + 4.3), caisse, Vector3(0, -8, 0))
	c._collision(g, Vector3(1.0, 1.3, 1.0), Vector3(44.6, 0.65, zr + 4.2))
	# L'embarcation à rames amarrée le long du ponton, et le radeau des garçons (futur voyage vers l'île).
	_barque(c, g, Vector3(x0 - PONTON_LARGEUR * 0.5 - 1.1, 0.0, zr - 7.0))
	_radeau(c, g, Vector3(x0 + PONTON_LARGEUR * 0.5 + 1.9, 0.0, zr - 4.0))


## Une balle de coton (boîte arrondie, deux cercles de fer).
static func _balle(c, g: Node3D, p: Vector3, rot: float, coton: Material, cerclage: Material) -> void:
	var n := Node3D.new()
	n.position = p + Vector3(0, 0.3, 0)
	n.rotation_degrees.y = rot
	g.add_child(n)
	c._boite(n, Vector3(1.15, 0.6, 0.7), Vector3.ZERO, coton)
	c._boite(n, Vector3(1.2, 0.5, 0.74), Vector3.ZERO, coton)
	for dx in [-0.3, 0.3]:
		c._boite(n, Vector3(0.05, 0.62, 0.76), Vector3(dx, 0, 0), cerclage, Vector3.ZERO, 0.0)
	c._collision(n, Vector3(1.15, 0.6, 0.7), Vector3.ZERO)


static func _barque(c, g: Node3D, p: Vector3) -> void:
	var coque := Village._planches(Color(0.28, 0.40, 0.30), 0.12)
	var clair := Village._unie(Color(0.60, 0.50, 0.36))
	var n := Node3D.new()
	n.position = p + Vector3(0, 0.0, 0)
	n.rotation_degrees.y = 90.0
	g.add_child(n)
	c._mesh(n, c._sphere(1.0, 14, 7), coque, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1.0, 0.38, 2.0))
	c._mesh(n, c._sphere(0.82, 12, 6), clair, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(0.85, 0.2, 1.72))
	for dz in [-0.6, 0.5]:
		c._boite(n, Vector3(1.4, 0.07, 0.22), Vector3(0, 0.3, dz), clair, Vector3.ZERO, 0.0)
	c._tige(n, Vector3(0.7, 0.35, 0.3), Vector3(1.6, 0.75, 0.9), 0.03, 0.03, clair)


static func _radeau(c, g: Node3D, p: Vector3) -> void:
	var tronc: ShaderMaterial = c.m.tronc
	var corde := Village._unie(Color(0.48, 0.40, 0.28))
	var n := Node3D.new()
	n.position = p + Vector3(0, 0.1, 0)
	n.rotation_degrees.y = 14.0
	g.add_child(n)
	for k in 7:
		c._cylindre(n, 0.15, 0.15, 3.0, Vector3(-0.9 + k * 0.3, 0.0, 0.0), tronc, Vector3(90, 0, 0))
	for dz in [-0.9, 0.9]:
		c._boite(n, Vector3(2.3, 0.08, 0.12), Vector3(0, 0.2, dz), corde, Vector3.ZERO, 0.0)
	c._tige(n, Vector3(0.0, 0.2, 0.0), Vector3(0.0, 2.4, 0.0), 0.04, 0.03, tronc)
	c._boite(n, Vector3(0.9, 0.7, 0.03), Vector3(0.46, 1.9, 0.0), Village._unie(Color(0.88, 0.80, 0.64)), Vector3.ZERO, 0.0)


## L'entrepôt de planches au toit sombre, derrière le quai : grande porte à deux battants face au fleuve.
static func _entrepot(c) -> void:
	var mur := Village._planches(Color(0.50, 0.40, 0.31), 0.2)
	var toit := Materiaux.decor(Color(0.30, 0.25, 0.27), {force_pinceau = 0.12})
	var W := 7.0
	var D := 11.0
	var h := 4.2
	var e: StaticBody3D = c._maison("Entrepot", Vector3(ENTREPOT.x, 0, ENTREPOT.y), 90.0, W, D, h, mur, toit, c.m.boiserie)
	# Local +x = côté fleuve (rotation 90° : x local → -z monde).
	var porte_m: ShaderMaterial = c.m.porte
	c._boite(e, Vector3(0.1, 3.0, 3.6), Vector3(W * 0.5 + 0.02, 1.7, 0.0), c.m.boiserie)
	for s in [-1.0, 1.0]:
		c._boite(e, Vector3(0.12, 2.8, 1.7), Vector3(W * 0.5 + 0.06, 1.65, s * 0.9), porte_m)
	c._boite(e, Vector3(0.12, 0.08, 3.4), Vector3(W * 0.5 + 0.1, 1.65, 0.0), Village._unie(Color(0.20, 0.15, 0.12)), Vector3.ZERO, 0.0)
	# Fenêtres sur les côtés, lucarne de chargement dans le pignon (poulie).
	for z in [-3.5, 3.5]:
		c._fenetre(e, Vector3(W * 0.5, 2.1, z), 90.0, 0.8, 1.0, null)
	for z in [-3.2, 0.0, 3.2]:
		c._fenetre(e, Vector3(-W * 0.5, 2.1, z), -90.0, 0.8, 1.0, null)
	c._boite(e, Vector3(0.12, 0.12, 2.0), Vector3(W * 0.5 + 0.8, h + 1.3, 0.0), c.m.bois_brut)


## Île Jackson : île boisée au milieu du fleuve, plage, feu de camp avec marmite.
static func _ile(c) -> void:
	var g: StaticBody3D = c._groupe("IleJackson", Vector3(ILE.x, 0, ILE.y), 0.0)
	var sable: ShaderMaterial = c.m.sable
	var herbe: ShaderMaterial = c.m.herbe
	var tronc: ShaderMaterial = c.m.tronc
	# Banc de sable, puis dessus la butte d'herbe plus petite (légèrement décalée).
	c._mesh(g, c._sphere(1.0, 24, 6), sable, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3(ILE_RAYON.x, 0.85, ILE_RAYON.y))
	c._mesh(g, c._sphere(1.0, 24, 6), herbe, Vector3(-1.0, -0.25, -0.6), Vector3.ZERO, Vector3(ILE_RAYON.x * 0.8, 0.75, ILE_RAYON.y * 0.72))
	# Arbres serrés (saules et érables) sur la butte, groupés autour du camp.
	var ga: StaticBody3D = c._groupe("IleArbres", Vector3.ZERO, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var pris: Array[Vector2] = []
	var essais := 0
	while pris.size() < 10 and essais < 200:
		essais += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.72
		var q := Vector2(cos(a) * ILE_RAYON.x * r - 1.0, sin(a) * ILE_RAYON.y * r - 0.6)
		if q.distance_to(Vector2(3.0, 2.0)) < 4.5:
			continue
		var proche := false
		for p in pris:
			if p.distance_to(q) < 3.8:
				proche = true
		if proche:
			continue
		pris.append(q)
	for i in pris.size():
		var q: Vector2 = pris[i]
		var pos := Vector3(ILE.x + q.x, 0.25, ILE.y + q.y)
		c._arbre(ga, pos, rng.randf_range(0.7, 1.05), 1300 + i)
	# Le camp, du côté de la rive de Saint-Petersburg (z +) : feu, marmite sur trépied, tronc pour s'asseoir.
	var camp := Vector3(3.0, 0.3, 2.0)
	var braise := Village._unie(Color(0.95, 0.45, 0.14))
	var noir := Village._unie(Color(0.13, 0.11, 0.11))
	var cendre := Materiaux.decor(Color(0.22, 0.19, 0.19), {ligne = 0.0})
	c._cylindre(g, 0.55, 0.6, 0.05, camp + Vector3(0, 0.03, 0), cendre)
	for k in 6:
		var a := TAU * k / 6.0
		c._cylindre(g, 0.05, 0.05, 0.75, camp + Vector3(cos(a) * 0.2, 0.12, sin(a) * 0.2), noir, Vector3(0, rad_to_deg(-a), 70))
	c._cylindre(g, 0.0, 0.3, 0.5, camp + Vector3(0, 0.3, 0), braise)
	for k in 3:
		var a := TAU * (k + 0.2) / 3.0
		var pied := camp + Vector3(cos(a) * 0.75, 0.0, sin(a) * 0.75)
		c._tige(g, pied, camp + Vector3(0, 1.15, 0), 0.04, 0.03, tronc)
	c._mesh(g, c._sphere(0.26, 12, 6), noir, camp + Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
	c._cylindre(g, 0.2, 0.2, 0.03, camp + Vector3(0, 0.78, 0), Village._unie(Color(0.97, 0.88, 0.45)))
	c._cylindre(g, 0.17, 0.17, 2.4, camp + Vector3(-2.0, 0.2, 1.4), tronc, Vector3(90, 0, 25))
	c._cylindre(g, 0.17, 0.17, 2.0, camp + Vector3(1.4, 0.2, 2.2), tronc, Vector3(90, 0, -70))
	# Un petit abri de branches adossé aux arbres (tente de fortune).
	var feuilles := Materiaux.decor(Color(0.34, 0.50, 0.26), {force_pinceau = 0.2})
	c._boite(g, Vector3(2.4, 0.08, 2.0), Vector3(-5.0, 1.1, -0.5), feuilles, Vector3(0, 20, 22))
	for s in [-1.0, 1.0]:
		c._tige(g, Vector3(-5.0 + s * 1.1, 0.3, -1.4), Vector3(-5.0 + s * 1.1, 1.5, -1.4), 0.05, 0.04, tronc)
