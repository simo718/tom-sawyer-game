@tool
class_name QuartierMaisons
extends RefCounted
## Les maisons des familles du village (Harper, Rogers, Lawrence, Mme Watson...), chacune avec sa clôture blanche, ses fleurs et son arbre.
## La série ne montre pas leurs façades une par une : formes communes des vues aériennes (references/lieux/rue-principale), deux modèles
## Blender (devanture.py : `maison_village`, `maison_etage`), une palette par maison. Positions : table Village.LIEUX (clé `modele`).

## Ce qui fait vivre chaque jardin : [objet, x, z, rotation, boîte de collision], repère de la
## maison (façade +z). "potager" : x, z, rotation, taille. `cour` = la clôture s'écarte jusqu'à ce x, côté gauche.
const JARDINS := {
	maison_a = [["linge", -7.7, 0.6, 90.0, Vector3(5.3, 2.0, 0.15)], ["billot", 5.3, 1.6, 30.0, Vector3(0.6, 0.6, 0.6)], ["buches", 5.0, -1.2, 90.0, Vector3(1.7, 0.8, 0.6)]],
	maison_b = [["pompe", -3.95, 4.6, 90.0, Vector3(1.1, 1.3, 1.1)], ["tournesols", -4.3, 7.2, -2.0], ["buches", 3.7, -2.0, 90.0, Vector3(1.7, 0.8, 0.6)]],
	maison_d = [["linge", -6.4, -2.6, 0.0, Vector3(5.3, 2.0, 0.15)], ["potager", -6.7, 2.4, 0.0, Vector2(3.0, 3.0)], ["tournesols", 2.2, 7.2, 4.4]],
	maison_e = [["linge", -8.0, 0.5, 90.0, Vector3(5.3, 2.0, 0.15)], ["pompe", 5.6, 2.6, -90.0, Vector3(1.1, 1.3, 1.1)], ["potager", -8.6, -3.4, 90.0, Vector2(3.0, 2.6)]],
	maison_f = [["linge", -7.6, -1.7, 8.0, Vector3(5.3, 2.0, 0.15)], ["potager", -7.4, 2.2, 0.0, Vector2(4.4, 3.2)], ["tournesols", -10.0, 5.6, -6.4, -90.0], ["pompe", -1.6, 8.2, 235.0, Vector3(1.1, 1.3, 1.1)],
		["billot", -4.4, 2.6, 20.0, Vector3(0.6, 0.6, 0.6)], ["buches", -3.75, 0.6, 90.0, Vector3(1.7, 0.8, 0.6)]],
}
const COUR := {maison_f = -10.5}
## Profondeur réduite de la clôture (le ruisseau passe derrière).
const CLOTURE_COURTE := {maison_f = 2.8}
## Les cours de travail de l'animé : terre battue, haute palissade de planches brutes et remise rouge-brun (ép. 1, 1879).
const COURS_DE_TERRE := ["maison_b", "maison_d", "maison_e"]
## Poulailler au bord du chemin de l'école, et ses poules (poules.gd).
const POULAILLER := Vector2(-7.6, 43.4)

## Murs, toit, boiseries, porte. Toits sombres, brun-violet : ceux de l'animé (audit du 28/12/2026) ; un seul rouge brique.
const TEINTES := [
	[Color(0.72, 0.74, 0.66), Color(0.33, 0.25, 0.25), Color(0.90, 0.88, 0.80), Color(0.22, 0.46, 0.33)],
	[Color(0.92, 0.90, 0.82), Color(0.30, 0.23, 0.25), Color(0.40, 0.56, 0.44), Color(0.36, 0.52, 0.42)],
	[Color(0.83, 0.68, 0.46), Color(0.34, 0.25, 0.23), Color(0.92, 0.87, 0.72), Color(0.46, 0.28, 0.20)],
	[Color(0.64, 0.70, 0.73), Color(0.29, 0.24, 0.27), Color(0.92, 0.91, 0.85), Color(0.24, 0.50, 0.34)],
	[Color(0.90, 0.82, 0.60), Color(0.50, 0.27, 0.21), Color(0.94, 0.92, 0.84), Color(0.33, 0.44, 0.34)],
	[Color(0.80, 0.76, 0.66), Color(0.32, 0.24, 0.24), Color(0.90, 0.86, 0.75), Color(0.30, 0.48, 0.30)],
]


static func construire(c) -> void:
	for i in Village.LIEUX.size():
		if Village.LIEUX[i].has("modele"):
			_maison(c, Village.LIEUX[i], i)
	var g: StaticBody3D = c._groupe("Poulailler", Vector3.ZERO, 0.0)
	Village.accessoire(c, g, "poulailler", Abords.sol(POULAILLER.x, POULAILLER.y), 150.0, Vector3(1.7, 1.9, 1.2))
	for k in 3:
		Village.accessoire(c, g, "cloture", Abords.sol(POULAILLER.x - 1.3 + k * 0.1, POULAILLER.y - 2.4 + k * 2.4), 90.0)


## Vrai si le point est dans une maison du village ou dans sa cour (on n'y sème pas les prés voisins).
static func chez_quelqu_un(p: Vector2) -> bool:
	for l: Dictionary in Village.LIEUX:
		if l.has("modele"):
			var q: Vector3 = Basis(Vector3.UP, deg_to_rad(l.rot)).inverse() * Vector3(p.x - l.x, 0, p.y - l.z)
			var W := 9.0 if l.modele == "maison_etage" else 6.0
			var D := 6.0 if l.modele == "maison_etage" else 7.5
			if absf(q.x) < W * 0.5 + 1.9 and q.z > -D * 0.5 - 2.8 and q.z < D * 0.5 + 4.2:
				return true
	return false


static func _maison(c, l: Dictionary, graine: int) -> void:
	var t: Array = TEINTES[l.teinte]
	var g: StaticBody3D = c._groupe("Maison_" + l.id, Vector3(l.x, 0, l.z), l.rot)
	var pal: Dictionary = Village.palette_maison(c, t[0], t[1], t[2])
	pal.porte = Materiaux.decor(t[3], {seuil = -0.4, ligne = 0.014})
	pal.volet = Materiaux.decor(t[3].lightened(0.08), {seuil = -0.45, ligne = 0.012, force_pinceau = 0.14})
	pal.volet_fin = Materiaux.decor(t[3].darkened(0.3), {ligne = 0.0})
	Village._poser_modele(c, g, "res://modeles/rue/%s.glb" % l.modele, pal)
	var etage: bool = l.modele == "maison_etage"
	var W := 9.0 if etage else 6.0          # le long de la façade
	var D := 6.0 if etage else 7.5
	var porte_x := 0.0 if etage else 0.75
	var avant := D * 0.5 + (2.0 if etage else 1.9)
	c._collision(g, Vector3(W, 6.0, D), Vector3(0, 3.0, 0))
	# Véranda : on monte par les marches, la balustrade arrête Tom ailleurs.
	var passage := 2.7 if etage else 2.0
	Abords.perron(c, g, porte_x, D * 0.5, avant, avant + 1.0, passage, 0.5)
	c._collision(g, Vector3(W, 0.5, avant - D * 0.5), Vector3(0, 0.25, (avant + D * 0.5) * 0.5))
	for s in [-1.0, 1.0]:
		var bout: float = s * W * 0.5
		var debut: float = porte_x + s * passage * 0.5
		c._collision(g, Vector3(absf(bout - debut), 1.4, 0.15), Vector3((bout + debut) * 0.5, 0.7, avant - 0.1))
		c._collision(g, Vector3(0.15, 1.4, avant - D * 0.5), Vector3(bout, 0.7, (avant + D * 0.5) * 0.5))
	# Sur la véranda : fauteuil à bascule et pots de fleurs.
	var fx := -3.3 if etage else -1.9
	Village.accessoire(c, g, "bascule", Vector3(fx, 0.5, D * 0.5 + 0.75), 25.0, Vector3(0.6, 1.1, 0.8))
	var geraniums: Array = []
	var rp := RandomNumberGenerator.new()
	rp.seed = graine
	for q in ([-4.0, -1.9, 4.0] if etage else [-2.5, -0.75, 2.45]):
		var o := Vector3(q, 0.5, avant - 0.42)
		Village.accessoire(c, g, "pot_fleurs", o)
		geraniums.append_array([o + Vector3(0, 0.3, 0)])
	var fe: Array = []
	var fl: Array = []
	for o: Vector3 in geraniums:
		for k in 12:
			var d := Vector3(rp.randf_range(-1, 1), rp.randf_range(0.1, 1), rp.randf_range(-1, 1)).normalized()
			fe.append([o + d * 0.14, d, rp.randf_range(0.08, 0.12), rp.randf(), rp.randf()])
			if k < 8:
				fl.append([o + Vector3(0, 0.05, 0) + d * 0.2, d, rp.randf_range(0.045, 0.065), rp.randf(), rp.randf()])
	c._cartes(g, fe, c.m.feuilles_bas)
	c._cartes(g, fl, c.m.fleur_rouge if graine % 2 else c.m.fleur_rose)
	# Jardin : tout est calculé dans le repère de la maison puis posé dans le monde.
	var base := Basis(Vector3.UP, deg_to_rad(l.rot))
	var w := func(x: float, z: float) -> Vector2:
		var p: Vector3 = Vector3(l.x, 0, l.z) + base * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	var j: StaticBody3D = c._groupe("Jardin_" + l.id, Vector3.ZERO, 0.0)
	var wy := W * 0.5 + 1.7
	var zf := avant + 2.1
	if l.id in COURS_DE_TERRE:
		var fond := -D * 0.5 - (1.8 if l.id == "maison_e" else 2.6)
		_palissade_haute(c, j, [w.call(-wy, zf - 2.4), w.call(-wy, fond), w.call(wy, fond), w.call(wy, zf - 2.4)], graine)
		Relief.route(c, j, [w.call(-wy + 1.6, avant + 0.9), w.call(wy - 1.6, avant + 0.9)], 2.8)
		Relief.route(c, j, [w.call(-W * 0.5 - 0.9, fond + 1.2), w.call(W * 0.5 + 0.9, fond + 1.2)], 2.2)
		var r: Vector2 = w.call(-W * 0.5 + 0.9, fond + 1.0)
		var remise: StaticBody3D = c._maison("Remise_" + l.id, Vector3(r.x, 0, r.y), l.rot, 2.4, 1.6, 2.0,
				Village._planches(Color(0.55, 0.28, 0.20), 0.2), Materiaux.decor(Color(0.26, 0.20, 0.21), {force_pinceau = 0.12, motif = 1, pas_motif = 0.2, motif_partout = true}), c.m.boiserie)
		c._porte(remise, Vector3(0.4, 0.0, 0.8), 0.0)
	elif l.id != "maison_c":  # la maison des Rogers touche au jardin de Polly : pas de clôture
		var xg: float = COUR.get(l.id, -wy)
		var bas: float = -D * 0.5 + CLOTURE_COURTE.get(l.id, 0.0)
		Abords.cloture(c, j, [w.call(xg, bas), w.call(xg, zf), w.call(porte_x - 0.9, zf)], 1.05)
		Abords.cloture(c, j, [w.call(porte_x + 0.9, zf), w.call(wy, zf), w.call(wy, bas)], 1.05)
	Relief.route(c, j, [w.call(porte_x, avant + 0.8), w.call(porte_x, zf + 0.6)], 1.1)
	var fleurs := [c.m.fleur_rouge, c.m.fleur_jaune, c.m.fleur_rose, c.m.fleur_blanche]
	Abords.plate_bande(c, j, w.call(-W * 0.5 + 0.3, avant + 0.35), w.call(porte_x - 1.3, avant + 0.35), graine * 10, fleurs[graine % 4])
	Abords.plate_bande(c, j, w.call(porte_x + 1.5, avant + 0.35), w.call(maxf(W * 0.5 - 0.2, porte_x + 2.0), avant + 0.35), graine * 10 + 1, fleurs[(graine + 1) % 4])
	_objets(c, j, JARDINS.get(l.id, []), w, l.rot, graine)
	for q in [Vector2(W * 0.5 + 0.7, 0.5)] if JARDINS.has(l.id) else [Vector2(-W * 0.5 - 0.7, -1.5), Vector2(W * 0.5 + 0.7, 0.5), Vector2(-W * 0.5 - 0.6, 2.2)]:
		var p: Vector2 = w.call(q.x, q.y)
		c._buisson(j, Vector3(p.x, 0, p.y), 0.75)
	var libre := func(p: Vector2) -> bool:
		var q: Vector3 = base.inverse() * Vector3(p.x - l.x, 0, p.y - l.z)
		if absf(q.x) < W * 0.5 + 0.2 and q.z > -D * 0.5 and q.z < avant + 0.2:
			return false
		return absf(q.x - porte_x) > 0.8 or q.z < 0.0
	Abords.herbe_au_pied(c, "HerbeJardin_" + l.id, [w.call(-wy, -D * 0.5), w.call(-wy, zf), w.call(wy, zf), w.call(wy, -D * 0.5)], 0.35, graine * 10 + 2, libre, 7.0)
	var arbre: Vector2 = w.call(W * 0.5 + 2.6 if graine % 2 == 0 else -W * 0.5 - 2.6, -D * 0.5 - 1.5)
	c._arbre(j, Vector3(arbre.x, 0, arbre.y), 0.85 + (graine % 3) * 0.08, 820 + graine)


## Palissade de planches brutes, plus haute qu'un adulte, aux planches inégales.
static func _palissade_haute(c, g: Node3D, points: Array, graine: int) -> void:
	var opt := {force_pinceau = 0.22, taille_pinceau = 0.4, force_taches = 0.2, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.014}
	var bois := [Materiaux.decor(Color(0.58, 0.47, 0.34), opt), Materiaux.decor(Color(0.50, 0.40, 0.30), opt), Materiaux.decor(Color(0.62, 0.52, 0.40), opt)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + graine
	for k in points.size() - 1:
		var a: Vector2 = points[k]
		var b: Vector2 = points[k + 1]
		var d := b - a
		var cap := rad_to_deg(-d.angle())
		var n := int(d.length() / 0.25)
		for i in n:
			var q := a.lerp(b, (i + 0.5) / n)
			var h := rng.randf_range(1.85, 2.15)
			c._boite(g, Vector3(0.23, h, 0.05), Vector3(q.x, h * 0.5, q.y), bois[rng.randi() % 3], Vector3(0, cap, rng.randf_range(-1.2, 1.2)))
		var m := (a + b) * 0.5
		c._boite(g, Vector3(d.length(), 0.09, 0.11), Vector3(m.x, 1.5, m.y), bois[1], Vector3(0, cap, 0))
		c._collision(g, Vector3(d.length(), 2.2, 0.14), Vector3(m.x, 1.1, m.y), Vector3(0, cap, 0))


static func _objets(c, j: Node3D, liste: Array, w: Callable, rot: float, graine: int) -> void:
	for o: Array in liste:
		var p: Vector2 = w.call(o[1], o[2])
		if o[0] == "potager":
			Abords.potager(c, j, p, o[4], rot + o[3], graine)
		elif o[0] == "tournesols":   # en rang de x = o[1] à x = o[3], derrière la clôture, avec des roses trémières
			var n := int(absf(o[3] - o[1]) / 0.55)
			for k in n:
				var q: Vector2 = w.call(lerpf(o[1], o[3], (k + 0.5) / n), o[2] + 0.12 * (k % 2))
				if k % 3 != 1:
					Village.accessoire(c, j, "tournesol", Vector3(q.x, 0, q.y), rot + (o[4] if o.size() > 4 else 0.0) + 25.0 * sin(k * 2.0), Vector3.ZERO, 0.85 + 0.09 * (k % 4))
				else:
					var pied := Vector3(q.x, 0.1, q.y)
					Abords.grimpant(c, j, [pied, pied + Vector3(0, 1.35, 0)], Basis(Vector3.UP, deg_to_rad(rot)) * Vector3(0, 0, 1), 0.12, graine * 7 + k, c.m.fleur_rose if k % 2 else c.m.fleur_rouge, 20.0)
		else:
			Village.accessoire(c, j, o[0], Vector3(p.x, 0, p.y), rot + o[3], o[4])
