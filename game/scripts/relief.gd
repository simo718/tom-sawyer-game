@tool
class_name Relief
extends RefCounted
## Le relief du monde : une liste de collines posées sur un sol plat.
##
## `Relief.hauteur(x, z)` donne l'altitude du sol partout (0 hors des collines) : c'est ce qu'il faut utiliser
## pour poser un objet ou un personnage. Chaque colline est un maillage généré (avec sa collision) :
## `Relief.terrain(...)`. Les chemins de terre qui la gravissent : `Relief.route(...)`.
##
## Chaque colline : ovale (rayon x, z), hauteur au sommet, `pente` = part du rayon couverte par la pente
## (le reste est un plateau plat où l'on construit).

const COLLINES := [
	{id = "eglise", centre = Vector2(-96.0, -11.0), rayon = Vector2(34.0, 19.5), haut = 4.0, pente = 0.5},
	{id = "ecole", centre = Vector2(-4.0, 70.0), rayon = Vector2(32.0, 24.0), haut = 5.0, pente = 0.55},
	{id = "thatcher", centre = Vector2(-67.0, 63.0), rayon = Vector2(28.0, 31.0), haut = 4.5, pente = 0.52},
	{id = "belvedere", centre = Vector2(-47.0, -13.0), rayon = Vector2(16.0, 14.0), haut = 3.5, pente = 0.55},
]


const COLONNES := 6

static func _hauteur_colline(col: Dictionary, x: float, z: float) -> float:
	var dx: float = (x - col.centre.x) / col.rayon.x
	var dz: float = (z - col.centre.y) / col.rayon.y
	var d := sqrt(dx * dx + dz * dz)
	if d >= 1.0:
		return 0.0
	var t := clampf((1.0 - d) / col.pente, 0.0, 1.0)
	return col.haut * t * t * (3.0 - 2.0 * t)


static func hauteur(x: float, z: float) -> float:
	var h := 0.0
	for col in COLLINES:
		h = maxf(h, _hauteur_colline(col, x, z))
	return maxf(maxf(maxf(h, QuartierFleuve.hauteur_quai(x, z)), QuartierFleuve.hauteur_estacade(x, z)), QuartierFleuve.hauteur_ile(x, z))


## Vrai si le point est à moins de `marge` mètres du bord d'une colline (pour écarter le décor lointain).
static func proche(p: Vector2, marge: float) -> bool:
	for col in COLLINES:
		if p.distance_to(col.centre) < maxf(col.rayon.x, col.rayon.y) + marge:
			return true
	return false


## Normale du sol (vers le haut) d'après la pente.
static func normale(x: float, z: float) -> Vector3:
	var e := 0.5
	var dhx := hauteur(x + e, z) - hauteur(x - e, z)
	var dhz := hauteur(x, z + e) - hauteur(x, z - e)
	return Vector3(-dhx / (2.0 * e), 1.0, -dhz / (2.0 * e)).normalized()


## La colline `id` : maillage (matériau herbe) + collision, dans `g` (un StaticBody3D).
static func terrain(c, g: StaticBody3D, id: String) -> void:
	var col: Dictionary = {}
	for k in COLLINES:
		if k.id == id:
			col = k
	var pas := 1.5
	var x0: float = col.centre.x - col.rayon.x
	var z0: float = col.centre.y - col.rayon.y
	var nx := int(ceil(2.0 * col.rayon.x / pas))
	var nz := int(ceil(2.0 * col.rayon.y / pas))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nx:
		for j in nz:
			var xa := x0 + i * pas
			var za := z0 + j * pas
			var xb := xa + pas
			var zb := za + pas
			var ha := hauteur(xa, za)
			var hb := hauteur(xb, za)
			var hc := hauteur(xa, zb)
			var hd := hauteur(xb, zb)
			if ha + hb + hc + hd <= 0.0:
				continue
			# Un centimètre et demi au-dessus du sol plat : pas de scintillement sur le bord.
			var a := Vector3(xa, ha + 0.015, za)
			var b := Vector3(xb, hb + 0.015, za)
			var cc := Vector3(xa, hc + 0.015, zb)
			var d := Vector3(xb, hd + 0.015, zb)
			for p in [a, b, cc, b, d, cc]:
				st.set_normal(normale(p.x, p.z))
				st.add_vertex(p)
	var mesh := st.commit()
	c._mesh(g, mesh, c.m.herbe, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	g.add_child(cs)


## Place du point t en travers du ruban (0 à 1). Les deux bandes du bord ne font que 20 cm : c'est là que le ruban plonge sous
## l'herbe ; plus larges, elles coupaient le chemin en dents anguleuses avant l'herbe peinte.
static func _travers(t: int, ruban: float) -> float:
	var e := 0.2 / ruban
	if t == 0 or t == COLONNES:
		return float(t) / COLONNES
	return lerpf(e, 1.0 - e, float(t - 1) / (COLONNES - 2))


## Une bande de terre qui suit le relief le long de `points` (courbe adoucie). `largeurs` : une largeur par point (chemin qui s'évase).
static func route(c, g: Node3D, points: Array, largeur := 3.4, depart_enfoui := false, y_max := 0.07, largeurs: Array = []) -> void:
	# Le ruban est plus large que le chemin : le shader peint l'herbe sur ses bords (UV2.x = écart au centre, en mètres).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	var larg: Array[float] = []
	for k in points.size() - 1:
		var p0: Vector2 = points[maxi(k - 1, 0)]
		var p1: Vector2 = points[k]
		var p2: Vector2 = points[k + 1]
		var p3: Vector2 = points[mini(k + 2, points.size() - 1)]
		var n := maxi(int(p1.distance_to(p2) * 2.5), 1)
		for s in n:
			pts.append(p1.cubic_interpolate(p2, p0, p3, float(s) / n))
			larg.append(lerpf(largeurs[k], largeurs[k + 1], float(s) / n) if largeurs else largeur)
	pts.append(points[points.size() - 1])
	larg.append(largeurs[-1] if largeurs else largeur)
	var rangs: Array = []
	for k in pts.size():
		var ruban := larg[k] + 1.6
		var av: Vector2 = pts[maxi(k - 1, 0)]
		var ap: Vector2 = pts[mini(k + 1, pts.size() - 1)]
		var nor := Vector2(-(ap - av).normalized().y, (ap - av).normalized().x) * ruban * 0.5
		# Bords irréguliers, chacun à sa façon (en ligne droite, le chemin avait l'air découpé aux ciseaux).
		var q := pts[k].x + pts[k].y
		var pg := pts[k] + nor * (1.0 + 0.13 * sin(q * 1.9) + 0.07 * sin(q * 4.3))
		var pd := pts[k] - nor * (1.0 + 0.13 * sin(q * 1.6 + 2.0) + 0.07 * sin(q * 5.1))
		# Départ enfoui : le bout du chemin sort peu à peu d'un autre chemin, sinon son coin carré se voit.
		var y := y_max * (smoothstep(0.0, 5.0, float(k)) if depart_enfoui else 1.0)
		# Six points en travers : avec deux, le ruban coupait à travers la bosse et disparaissait sous l'herbe.
		var rang: Array[Vector3] = []
		for t in COLONNES + 1:
			var p := pg.lerp(pd, _travers(t, ruban))
			rang.append(Vector3(p.x, hauteur(p.x, p.y) + (-0.03 if t == 0 or t == COLONNES else y * (0.3 if t == 1 or t == COLONNES - 1 else 1.0)), p.y))  # bords enfouis en pente douce : sinon un trait d'encre dans l'herbe
		rangs.append(rang)
	for k in rangs.size() - 1:
		for t in COLONNES:
			var quad := [rangs[k][t], rangs[k][t + 1], rangs[k + 1][t], rangs[k][t + 1], rangs[k + 1][t + 1], rangs[k + 1][t]]
			for i in 6:
				st.set_normal(normale(quad[i].x, quad[i].z))
				var l := larg[k + 1 if i in [2, 4, 5] else k]
				var u := _travers(t + (1 if i in [1, 3, 4] else 0), l + 1.6)
				st.set_uv2(Vector2((0.5 - u) * (l + 1.6), l * 0.5))
				st.add_vertex(quad[i])
	c._mesh(g, st.commit(), c.m.terre_ruban, Vector3.ZERO)
