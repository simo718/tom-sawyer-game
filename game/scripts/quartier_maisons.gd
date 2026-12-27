@tool
class_name QuartierMaisons
extends RefCounted
## Les maisons des familles du village (Harper, Rogers, Lawrence, Mme Watson...), chacune avec sa clôture blanche, ses fleurs et son arbre.
## La série ne montre pas leurs façades une par une : formes communes des vues aériennes (references/lieux/rue-principale), deux modèles
## Blender (devanture.py : `maison_village`, `maison_etage`), une palette par maison. Positions : table Village.LIEUX (clé `modele`).

## Murs, toit, boiseries, porte.
const TEINTES := [
	[Color(0.72, 0.74, 0.66), Color(0.50, 0.40, 0.33), Color(0.90, 0.88, 0.80), Color(0.30, 0.42, 0.44)],
	[Color(0.92, 0.90, 0.82), Color(0.52, 0.41, 0.34), Color(0.40, 0.56, 0.44), Color(0.36, 0.52, 0.42)],
	[Color(0.83, 0.68, 0.46), Color(0.46, 0.36, 0.30), Color(0.92, 0.87, 0.72), Color(0.46, 0.28, 0.20)],
	[Color(0.64, 0.70, 0.73), Color(0.48, 0.40, 0.35), Color(0.92, 0.91, 0.85), Color(0.56, 0.26, 0.20)],
	[Color(0.90, 0.82, 0.60), Color(0.53, 0.40, 0.32), Color(0.94, 0.92, 0.84), Color(0.33, 0.44, 0.34)],
	[Color(0.70, 0.50, 0.38), Color(0.45, 0.37, 0.32), Color(0.90, 0.84, 0.70), Color(0.28, 0.36, 0.42)],
]


static func construire(c) -> void:
	for i in Village.LIEUX.size():
		if Village.LIEUX[i].has("modele"):
			_maison(c, Village.LIEUX[i], i)


static func _maison(c, l: Dictionary, graine: int) -> void:
	var t: Array = TEINTES[l.teinte]
	var g: StaticBody3D = c._groupe("Maison_" + l.id, Vector3(l.x, 0, l.z), l.rot)
	var pal: Dictionary = Village.palette_maison(c, t[0], t[1], t[2])
	pal.porte = Materiaux.decor(t[3], {seuil = -0.4, ligne = 0.014})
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
	# Jardin : tout est calculé dans le repère de la maison puis posé dans le monde.
	var base := Basis(Vector3.UP, deg_to_rad(l.rot))
	var w := func(x: float, z: float) -> Vector2:
		var p: Vector3 = Vector3(l.x, 0, l.z) + base * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	var j: StaticBody3D = c._groupe("Jardin_" + l.id, Vector3.ZERO, 0.0)
	var wy := W * 0.5 + 1.7
	var zf := avant + 2.1
	if l.id != "maison_c":  # la maison des Rogers touche au jardin de Polly : pas de clôture
		Abords.cloture(c, j, [w.call(-wy, -D * 0.5), w.call(-wy, zf), w.call(porte_x - 0.9, zf)], 1.05)
		Abords.cloture(c, j, [w.call(porte_x + 0.9, zf), w.call(wy, zf), w.call(wy, -D * 0.5)], 1.05)
	Relief.route(c, j, [w.call(porte_x, avant + 0.8), w.call(porte_x, zf + 0.6)], 1.1)
	var fleurs := [c.m.fleur_rouge, c.m.fleur_jaune, c.m.fleur_rose, c.m.fleur_blanche]
	Abords.plate_bande(c, j, w.call(-W * 0.5 + 0.3, avant + 0.35), w.call(porte_x - 1.3, avant + 0.35), graine * 10, fleurs[graine % 4])
	Abords.plate_bande(c, j, w.call(porte_x + 1.5, avant + 0.35), w.call(maxf(W * 0.5 - 0.2, porte_x + 2.0), avant + 0.35), graine * 10 + 1, fleurs[(graine + 1) % 4])
	for q in [Vector2(-W * 0.5 - 0.7, -1.5), Vector2(W * 0.5 + 0.7, 0.5), Vector2(-W * 0.5 - 0.6, 2.2)]:
		var p: Vector2 = w.call(q.x, q.y)
		c._buisson(j, Vector3(p.x, 0, p.y), 0.75)
	var libre := func(p: Vector2) -> bool:
		var q: Vector3 = base.inverse() * Vector3(p.x - l.x, 0, p.y - l.z)
		if absf(q.x) < W * 0.5 + 0.2 and q.z > -D * 0.5 and q.z < avant + 0.2:
			return false
		return absf(q.x - porte_x) > 0.8 or q.z < 0.0
	Abords.herbe_au_pied(c, "HerbeJardin_" + l.id, [w.call(-wy, -D * 0.5), w.call(-wy, zf), w.call(wy, zf), w.call(wy, -D * 0.5)], 0.35, graine * 10 + 2, libre, 7.0)
	var arbre: Vector2 = w.call(W * 0.5 + 2.6 if graine % 2 == 0 else -W * 0.5 - 2.6, -D * 0.5 - 1.5)
	c._arbre(j, Vector3(arbre.x, 0, arbre.y), 1.05 + (graine % 3) * 0.12, 820 + graine)
