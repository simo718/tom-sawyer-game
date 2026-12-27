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


static func construire(c) -> void:
	var g: StaticBody3D = c._groupe("CollineEcole", Vector3.ZERO, 0.0)
	Relief.terrain(c, g, "ecole")
	Relief.route(c, g, CHEMIN, 3.4, true)
	_batiment(c)
	_abords(c)


## Modèle Blender (devanture.py, `ecole`) : façade vers -z.
static func _batiment(c) -> void:
	var g: StaticBody3D = c._groupe("Ecole", Vector3(ECOLE.x, Relief.hauteur(ECOLE.x, ECOLE.y), ECOLE.y), 0.0)
	var pal: Dictionary = Village.palette_maison(c, Color(0.67, 0.62, 0.39), Color(0.37, 0.31, 0.29), Color(0.90, 0.87, 0.74))
	pal.porte = Village._unie(Color(0.93, 0.91, 0.82))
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
	var mur := Village._planches(Color(0.45, 0.33, 0.26), 0.2)
	var toit := Materiaux.decor(Color(0.44, 0.35, 0.29), {force_pinceau = 0.12, motif = 1, pas_motif = 0.2, motif_partout = true})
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
	for q in [Vector2(-9.0, 66.0), Vector2(3.8, 65.0), Vector2(-20.0, 60.0), Vector2(-11.0, 50.0), Vector2(6.0, 50.0), Vector2(14.0, 60.0), Vector2(-13.0, 73.0), Vector2(8.5, 70.0)]:
		c._buisson(g, Vector3(q.x, Relief.hauteur(q.x, q.y), q.y), 1.0)
	# Herbe et fleurs de la colline (Abords), et bords du chemin.
	Abords.prairie(c, "PrairieEcole", Rect2(-26, 46, 22, 26), 230, 510, _libre, 0.16)
	Abords.prairie(c, "PrairieEcole2", Rect2(-1, 46, 24, 26), 230, 511, _libre, 0.16)
	for s in [-1.0, 1.0]:
		Abords.herbe_au_pied(c, "HerbeCheminEcole", CHEMIN.slice(1).map(func(p: Vector2) -> Vector2: return p + Vector2(s * 2.4, 0)), 0.6, 512 + int(s), _libre, 6.0)
	Abords.plate_bande(c, g, Vector2(-9.8, 66.0), Vector2(-7.0, 66.0), 516, c.m.fleur_blanche)
	Abords.plate_bande(c, g, Vector2(-1.0, 66.0), Vector2(1.8, 66.0), 517, c.m.fleur_blanche)


static func _libre(p: Vector2) -> bool:
	for k in CHEMIN.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, CHEMIN[k], CHEMIN[k + 1]).distance_to(p) < 2.0:
			return false
	return not Rect2(-10.4, 64.0, 14.6, 17.0).has_point(p) and not Rect2(-15.0, 65.5, 5.0, 5.0).has_point(p)
