class_name InterieurPolly
extends Node3D
## L'intérieur de la maison de Tom, chez Tante Polly (29/12/2026), d'après l'animé (planches travail/polly/int-*.jpg).
## C'est un lieu À PART, loin du village (ORIGINE) : on y passe par les portes. Coordonnées locales = repère de la maison
## extérieure (façade vers +z, x à droite vu de la rue, z<0 vers le fond).
## Rez-de-chaussée : couloir vert et escalier, cuisine, salon, petite chambre de Polly. Étage : palier, chambre de Tom et Sid,
## passage vers le balcon (la chambre de Marie reste fermée). Vue en « maison de poupée » : voir() efface les murs gênants.
## Couleurs, matières et lumière sont peintes par shaders/interieur.gdshader ; meubles : modeles/interieur (outils/blender/meubles.py).

const ORIGINE := Vector3(600, 0, 0)
const SOL_BAS := 0.30
const SOL_HAUT := 2.95
const PLAF_BAS := 2.85
const PLAF_HAUT := 5.45
const EP := 0.12        # épaisseur des murs
const MUR_BAS := 0.16   # ce qui reste d'un mur effacé
const MEUBLES := "res://modeles/interieur/"
const SHADER := preload("res://shaders/interieur.gdshader")

## Escalier droit : de z -5.9 (en bas, dans le couloir) à z -2.1 (en haut, sur le palier).
const ESC_X0 := -3.30
const ESC_X1 := -1.50
const ESC_Z0 := -5.90
const ESC_Z1 := -2.10
const MARCHES := 13

## Les pièces comme on les montre : leurs rectangles au sol [x0, z0, x1, z1] (au milieu des murs) et leurs voisines par une porte.
const ZONES := {
	salon = {etage = 0, r = [[-1.44, -5.40, 3.62, -0.02], [-3.77, -2.04, -1.44, -0.02]], voisines = ["cuisine"]},
	cuisine = {etage = 0, r = [[-1.40, -11.87, 3.62, -5.40]], voisines = ["salon", "couloir", "polly"]},
	couloir = {etage = 0, r = [[-3.43, -8.02, -1.40, -5.40], [-3.43, -5.40, -1.44, -2.04]], voisines = ["cuisine"]},
	polly = {etage = 0, r = [[0.29, -14.28, 3.62, -11.87]], voisines = ["cuisine"]},
	palier = {etage = 1, r = [[-3.77, -5.40, 0.05, -0.02]], voisines = ["tom", "passage"]},
	tom = {etage = 1, r = [[-1.40, -11.87, 2.35, -5.40]], voisines = ["palier"]},
	passage = {etage = 1, r = [[2.35, -11.87, 3.62, -5.40], [0.05, -5.40, 3.62, -4.25]], voisines = ["palier"]},
}
const CLARTE_VOISINE := 0.36   # les pièces d'à côté : assombries d'environ 40 %

const PORTES := [
	{id = "entree", texte = "Porte d'entrée", dedans = Vector3(0.25, SOL_BAS, -0.8), vers_dedans = Vector3(0, 0, -1),
		dehors = Vector3(0.25, 0.5, 0.7), vers_dehors = Vector3(0, 0, 1)},
	{id = "cuisine", texte = "Porte de la cuisine", dedans = Vector3(-2.5, SOL_BAS, -7.2), vers_dedans = Vector3(0, 0, 1),
		dehors = Vector3(-2.5, 0.3, -8.75), vers_dehors = Vector3(0, 0, -1)},
	{id = "balcon", texte = "Porte du balcon", dedans = Vector3(2.95, SOL_HAUT, -11.1), vers_dedans = Vector3(0, 0, 1),
		dehors = Vector3(2.95, SOL_HAUT, -12.65), vers_dehors = Vector3(0, 0, -1)},
]

## À pied, de la porte d'entrée à la porte du balcon, par toutes les pièces : chaque segment est libre.
const PARCOURS: Array[Vector3] = [
	Vector3(0.25, SOL_BAS, -0.8), Vector3(0.45, SOL_BAS, -2.9), Vector3(0.6, SOL_BAS, -4.8), Vector3(0.6, SOL_BAS, -6.0),
	Vector3(-0.55, SOL_BAS, -6.9), Vector3(-2.4, SOL_BAS, -6.9), Vector3(-2.4, SOL_BAS, -6.0), Vector3(-2.4, SOL_HAUT, -1.75),
	Vector3(-2.4, SOL_HAUT, -1.1), Vector3(-0.75, SOL_HAUT, -1.1), Vector3(-0.75, SOL_HAUT, -4.8), Vector3(-0.75, SOL_HAUT, -6.2),
	Vector3(-0.05, SOL_HAUT, -7.0), Vector3(-0.75, SOL_HAUT, -6.2), Vector3(-0.75, SOL_HAUT, -4.8), Vector3(2.9, SOL_HAUT, -4.8),
	Vector3(2.95, SOL_HAUT, -11.1),
]

var _mats := {}                 # nom -> ShaderMaterial
var _murs: Array[Dictionary] = []
var _bas: Node3D                # le rez-de-chaussée (caché quand Tom est en haut)
var _haut: Node3D               # l'étage
var _escalier: Node3D           # toujours visible
var _corps: StaticBody3D
var _salles: Array[AABB] = []
var _fenetres: Array[Dictionary] = []
var _lampes: Array[Array] = []  # [position, portée, couleur, force]
var _ombres: Array[AABB] = []
var _etage := 0
var _volants: Array = []       # [noeud, [points locaux], rayon] : effacés quand ils passent devant Tom
var _ecrans: Array = []        # [noeud, AABB] : battants et cheminée, effacés dès qu'ils couvrent un bout de Tom
var _piece := ""               # la pièce où est Tom
var _meubles: Array = []       # [noeud, AABB] : effacés près de la caméra
var _cuisine_obj: Node3D       # meubles de la cuisine, cachés quand Tom est chez Polly
var _fosse: Node3D             # ce qu'on voit par la cage d'escalier depuis l'étage


func _ready() -> void:
	position = ORIGINE
	_bas = _noeud(self, "Bas")
	_haut = _noeud(self, "Haut")
	_escalier = _noeud(self, "Escalier")
	_fosse = _noeud(self, "Fosse")
	_corps = StaticBody3D.new()
	_corps.name = "Collisions"
	add_child(_corps)
	_pieces()
	_sols()
	_murs_du_bas()
	_murs_du_haut()
	_construire_escalier()
	_salon()
	var tout_le_bas := _bas
	_bas = _noeud(tout_le_bas, "Cuisine")
	_cuisine_obj = _bas
	_cuisine()
	_bas = tout_le_bas
	_couloir()
	_chambre_polly()
	_chambre_tom()
	_eclairer()
	_haut.visible = false
	_fosse.visible = false
	montrer(false)


# --------------------------------------------------------------------------
# Interface du jeu
# --------------------------------------------------------------------------

## Visible et solide seulement quand on est dedans.
func montrer(oui: bool) -> void:
	visible = oui
	_corps.collision_layer = 1 if oui else 0
	for c in _corps.get_children():
		(c as CollisionShape3D).disabled = not oui


func dans_la_maison_dedans(p: Vector3) -> bool:
	return AABB(Vector3(-3.8, -0.5, -14.35), Vector3(7.45, 6.3, 14.45)).has_point(to_local(p))


## Vue en maison de poupée : on efface les murs du côté de la caméra et ceux qui cachent Tom ; on ne montre que l'étage où il est.
func voir(oeil: Vector3, tom: Vector3) -> void:
	var o := to_local(oeil)
	var t := to_local(tom)
	if _etage == 0 and t.y > 1.85:
		_etage = 1
	elif _etage == 1 and t.y < 1.65:
		_etage = 0
	_bas.visible = _etage == 0
	_haut.visible = _etage == 1
	var vise := t + Vector3(0, 1.0, 0)
	_choisir_piece(t)
	_fosse.visible = _piece == "palier"
	for e: Array in _meubles:
		e[0].visible = true
	for v: Array in _volants:
		var cache_v := false
		for p: Vector3 in v[1]:
			if Geometry3D.get_closest_point_to_segment(p, o, vise).distance_to(p) < v[2] and p.distance_to(vise) > 0.45:
				cache_v = true
		v[0].visible = not cache_v
	# Battants et cheminée : des rayons de l'oeil vers tout le corps de Tom, des pieds au chapeau.
	var cote := (vise - o).cross(Vector3.UP).normalized()
	for e: Array in _ecrans:
		var boite: AABB = e[1]
		var couvre := boite.grow(0.25).has_point(o)
		for h: float in [0.15, 0.6, 1.1, 1.45, 1.8]:
			for d: float in [-0.35, 0.0, 0.35]:
				if not couvre and boite.intersects_segment(o, t + Vector3(0, h, 0) + cote * d) != null:
					couvre = true
		e[0].visible = not couvre
	# Chez Polly, rien de la cuisine ne reste devant la caméra.
	var chez_polly := _etage == 0 and t.z < -11.9
	_cuisine_obj.visible = not chez_polly
	for v: Array in _volants:
		if chez_polly and v[1][0].z > -11.8:
			v[0].visible = false
	for e: Array in _ecrans:
		if chez_polly and (e[1] as AABB).get_center().z > -11.8:
			e[0].visible = false
	for m in _murs:
		if m.etage != _etage:
			continue
		var i := 0 if m.axe == "x" else 2
		var j := 2 - i
		var cache: bool = m.ext != 0 and (o[i] - m.c) * m.ext > 0.0
		if not cache and (o[i] - m.c) * (t[i] - m.c) < 0.0:
			var k: float = (m.c - t[i]) / (o[i] - t[i])
			var u: float = lerpf(t[j], o[j], k)
			cache = u > m.a - 1.3 and u < m.b + 1.3
		if _borde(m, o):
			cache = true
		if _etage == 0 and t.z < -11.9 and not ((m.axe == "x" and m.a < -14.0) or (m.axe == "z" and m.c < -14.0)):
			cache = true
		m.haut.visible = not cache
		m.coupe.visible = cache
	# Chez Polly, sa porte ouverte est effacée ; aucun meuble à moins de 1,2 m de la caméra.
	if _piece == "polly":
		for e: Array in _ecrans:
			var c: Vector3 = (e[1] as AABB).get_center()
			if c.z < -11.8 and c.z > -13.5 and c.x < 2.4:
				e[0].visible = false
	for e: Array in _meubles:
		var b: AABB = e[1]
		if o.distance_to(o.clamp(b.position, b.end)) < 1.2:
			e[0].visible = false
		# Un meuble qui cacherait la moitié de Tom ou plus s'efface, même celui de la pièce d'à côté.
		var caches := 0
		for h: float in [0.35, 0.95, 1.55]:
			if b.intersects_segment(o, t + Vector3(0, h, 0)) != null:
				caches += 1
		if caches >= 2:
			e[0].visible = false
		# Un grand meuble adossé à un mur effacé ne montre que son dos : il part avec lui.
		if b.size.y > 1.6:
			var c := b.get_center()
			for r: Array in ZONES[_piece].r:
				if c.x > r[0] and c.x < r[2] and c.z > r[1] and c.z < r[3] and ((o.x > r[2] and b.end.x > r[2] - 0.4)
						or (o.x < r[0] and b.position.x < r[0] + 0.4) or (o.z > r[3] and b.end.z > r[3] - 0.4)
						or (o.z < r[1] and b.position.z < r[1] + 0.4)):
					e[0].visible = false


func _choisir_piece(t: Vector3) -> void:
	var nom := ""
	for cle: String in ZONES:
		if ZONES[cle].etage != _etage:
			continue
		for r: Array in ZONES[cle].r:
			if t.x >= r[0] and t.x <= r[2] and t.z >= r[1] and t.z <= r[3]:
				nom = cle
	if nom == "":
		nom = _piece if _piece != "" and ZONES[_piece].etage == _etage else ("couloir" if _etage == 0 else "palier")
	if nom != _piece:
		_piece = nom
		_montrer_zones(nom)


## Ne dessine que la pièce nommée et ses voisines assombries ("" : toute la maison).
func _montrer_zones(nom: String) -> void:
	var mini := PackedVector4Array()
	var maxi := PackedVector4Array()
	if nom != "":
		for cle: String in [nom] + ZONES[nom].voisines:
			for r: Array in ZONES[cle].r:
				mini.append(Vector4(r[0], 0, r[1], 0))
				maxi.append(Vector4(r[2], 0, r[3], 1.0 if cle == nom else CLARTE_VOISINE))
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("zone_min", mini)
		m.set_shader_parameter("zone_max", maxi)
		m.set_shader_parameter("nb_zones", mini.size())


## Ce mur doit-il disparaître à cause de la pièce ? Mur de la pièce dont le dehors regarde la caméra,
## ou mur d'une autre pièce qui se dresse entre la caméra et Tom.
func _borde(m: Dictionary, o: Vector3) -> bool:
	var i := 0 if m.axe == "x" else 2
	var a_nous := false
	for r: Array in ZONES[_piece].r:
		var u0: float = r[1] if i == 0 else r[0]
		var u1: float = r[3] if i == 0 else r[2]
		var c0: float = r[0] if i == 0 else r[1]
		var c1: float = r[2] if i == 0 else r[3]
		if m.c > c0 - 0.15 and m.c < c1 + 0.15 and minf(m.b, u1) - maxf(m.a, u0) > 0.2:
			a_nous = true
			if (o[i] - m.c) * ((c0 + c1) * 0.5 - m.c) < 0.0:
				return true
	if a_nous:
		return false
	var r0: Array = ZONES[_piece].r[0]
	var centre := Vector3((r0[0] + r0[2]) * 0.5, 0, (r0[1] + r0[3]) * 0.5)
	var milieu: float = (m.a + m.b) * 0.5
	var p := Vector3(m.c, 0, milieu) if i == 0 else Vector3(milieu, 0, m.c)
	return (p - centre).dot(Vector3(o.x - centre.x, 0, o.z - centre.z)) > 0.0


# --------------------------------------------------------------------------
# Matières
# --------------------------------------------------------------------------

func _mat(nom: String, couleur: Color, motif := 0, pas := 0.2, couleur2 := Color.BLACK, genre := 0, brillance := 0.0) -> ShaderMaterial:
	if not _mats.has(nom):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("couleur", couleur)
		m.set_shader_parameter("couleur2", couleur2)
		m.set_shader_parameter("motif", motif)
		m.set_shader_parameter("pas", pas)
		m.set_shader_parameter("genre", genre)
		m.set_shader_parameter("brillance", brillance)
		m.set_shader_parameter("origine", ORIGINE)
		_mats[nom] = m
	return _mats[nom]


## Couleurs des meubles, d'après le nom donné par outils/blender/meubles.py.
func _mat_meuble(nom: String) -> ShaderMaterial:
	match nom:
		"bois": return _mat("m_bois", Color8(118, 74, 58), 7, 0.2, Color.BLACK, 1, 0.12)
		"bois_fonce": return _mat("m_bois_fonce", Color8(84, 54, 48), 7, 0.2, Color.BLACK, 1, 0.14)
		"bois_vert": return _mat("m_bois_vert", Color8(58, 104, 98), 7, 0.2, Color.BLACK, 1, 0.16)
		"couverture": return _mat("m_couverture", Color8(180, 108, 48), 9, 0.2, Color.BLACK, 1)
		"couverture_verte": return _mat("m_couverture_verte", Color8(98, 134, 78), 9, 0.2, Color.BLACK, 1)
		"drap": return _mat("m_drap", Color8(224, 224, 214), 9, 0.2, Color.BLACK, 1)
		"fer": return _mat("m_fer", Color8(62, 60, 70), 0, 0.2, Color.BLACK, 1, 0.3)
		"zinc": return _mat("m_zinc", Color8(122, 140, 160), 0, 0.2, Color.BLACK, 1, 0.3)
		"porcelaine": return _mat("m_porcelaine", Color8(226, 228, 220), 0, 0.2, Color.BLACK, 1, 0.35)
		"faience_bleue": return _mat("m_faience", Color8(76, 108, 166), 0, 0.2, Color.BLACK, 1, 0.3)
		"nappe": return _mat("m_nappe", Color8(178, 146, 204), 4, 0.16, Color8(232, 222, 244), 1)
		"tissu_vert": return _mat("m_tissu_vert", Color8(76, 118, 86), 9, 0.2, Color.BLACK, 1, 0.05)
		"rideau": return _mat("m_rideau", Color8(186, 84, 56), 9, 0.2, Color.BLACK, 1)
		"verre": return _mat("m_verre", Color8(168, 200, 214), 0, 0.2, Color.BLACK, 1, 0.6)
		"laiton": return _mat("m_laiton", Color8(194, 152, 70), 0, 0.2, Color.BLACK, 1, 0.45)
		"fleur": return _mat("m_fleur", Color8(216, 92, 108), 0, 0.2, Color.BLACK, 1)
		"feuille": return _mat("m_feuille", Color8(92, 142, 70), 0, 0.2, Color.BLACK, 1)
		"habit_a": return _mat("m_habit_a", Color8(62, 78, 124), 9, 0.2, Color.BLACK, 1)
		"habit_b": return _mat("m_habit_b", Color8(74, 114, 82), 9, 0.2, Color.BLACK, 1)
		"paille": return _mat("m_paille", Color8(214, 178, 98), 7, 0.2, Color.BLACK, 1)
		"tableau_ciel": return _mat("m_t_ciel", Color8(70, 104, 172), 0, 0.2, Color.BLACK, 1)
		"tableau_blanc": return _mat("m_t_blanc", Color8(232, 236, 240), 0, 0.2, Color.BLACK, 1)
		"tableau_brun": return _mat("m_t_brun", Color8(110, 72, 52), 0, 0.2, Color.BLACK, 1)
		"tapis": return _mat("m_tapis", Color8(160, 72, 70), 10, 0.2, Color8(90, 36, 40), 1)
		"tapis_bord": return _mat("m_tapis_bord", Color8(204, 164, 114), 10, 0.2, Color8(130, 80, 50), 1)
		"livre_a": return _mat("m_livre_a", Color8(160, 66, 54), 0, 0.2, Color.BLACK, 1, 0.1)
		"livre_b": return _mat("m_livre_b", Color8(68, 112, 92), 0, 0.2, Color.BLACK, 1, 0.1)
		"cire": return _mat("m_cire", Color8(238, 228, 190), 0, 0.2, Color.BLACK, 1)
		"creux": return _mat("m_creux", Color8(150, 84, 40), 0, 0.2, Color.BLACK, 1)
		"pli": return _mat("m_pli", Color8(120, 64, 34), 0, 0.2, Color.BLACK, 1)
		"creux_v": return _mat("m_creux_v", Color8(82, 116, 68), 0, 0.2, Color.BLACK, 1)
		"pli_v": return _mat("m_pli_v", Color8(66, 96, 56), 0, 0.2, Color.BLACK, 1)
		"oreiller": return _mat("m_oreiller", Color8(206, 214, 204), 9, 0.2, Color.BLACK, 1)
		"linge": return _mat("m_linge", Color8(150, 160, 186), 9, 0.2, Color.BLACK, 1)
		"bande": return _mat("m_bande", Color8(112, 52, 62), 9, 0.2, Color.BLACK, 1)
		"cuvette": return _mat("m_cuvette", Color8(190, 196, 214), 0, 0.2, Color.BLACK, 1, 0.35)
		"eau": return _mat("m_eau", Color8(92, 134, 172), 0, 0.2, Color.BLACK, 1, 0.8)
	push_warning("Intérieur : matériau inconnu « %s »" % nom)
	return _mat("m_bois", Color8(146, 90, 56), 7, 0.2, Color.BLACK, 1)


func _bois(nom := "bois") -> ShaderMaterial:
	return _mat_meuble(nom)


## Un aplat pour un petit objet.
func _teinte(c: Color, brillance := 0.1) -> ShaderMaterial:
	return _mat("t_%s_%.1f" % [c.to_html(false), brillance], c, 0, 0.2, Color.BLACK, 1, brillance)


# --------------------------------------------------------------------------
# Formes
# --------------------------------------------------------------------------

func _noeud(parent: Node3D, nom := "") -> Node3D:
	var n := Node3D.new()
	if nom != "":
		n.name = nom
	parent.add_child(n)
	return n


func _maille(parent: Node3D, forme: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, echelle := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = forme
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = echelle
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _boite(parent: Node3D, taille: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = taille
	return _maille(parent, b, mat, pos, rot)


## Boîte donnée par deux coins opposés.
func _pave(parent: Node3D, a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	return _boite(parent, (b - a).abs(), (a + b) * 0.5, mat)


func _cyl(parent: Node3D, r_haut: float, r_bas: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO, n := 20) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_haut
	c.bottom_radius = r_bas
	c.height = h
	c.radial_segments = n
	c.rings = 1
	return _maille(parent, c, mat, pos, rot)


func _boule(parent: Node3D, r: float, pos: Vector3, mat: Material, echelle := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return _maille(parent, s, mat, pos, rot, echelle)


func _tige(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, r_b := -1.0) -> MeshInstance3D:
	var d := b - a
	var mi := _cyl(parent, r if r_b < 0.0 else r_b, r, d.length(), (a + b) * 0.5, mat, Vector3.ZERO, 10)
	var axe := Vector3.UP.cross(d.normalized())
	if axe.length() > 0.001:
		mi.basis = Basis(axe.normalized(), Vector3.UP.angle_to(d.normalized()))
	return mi


## Obstacle : boîte de collision par deux coins.
func _bloc(a: Vector3, b: Vector3) -> void:
	var f := BoxShape3D.new()
	f.size = (b - a).abs()
	var c := CollisionShape3D.new()
	c.shape = f
	c.position = (a + b) * 0.5
	_corps.add_child(c)


## Un meuble construit ici : obstacle et ombre de contact.
func _encombre(a: Vector3, b: Vector3, solide := true) -> void:
	_ombres.append(AABB(a, b - a))
	if solide:
		_bloc(a, b)


## Pose un meuble Blender (origine au sol au centre ; « mur » : au dos, au centre).
func _meuble(parent: Node3D, nom: String, pos: Vector3, rot := 0.0, echelle := Vector3.ONE, solide := false, mats := {}, ombre := true) -> Node3D:
	var chemin := MEUBLES + nom + ".glb"
	if not ResourceLoader.exists(chemin):
		push_warning("Meuble absent : " + chemin)
		return null
	var n: Node3D = (load(chemin) as PackedScene).instantiate()
	var tout := AABB()
	var premier := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var cle := String(mi.name).get_slice(".", 0).get_slice("_0", 0)
		mi.material_override = mats[cle] if mats.has(cle) else _mat_meuble(cle)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b: AABB = mi.transform * mi.get_aabb()
		tout = b if premier else tout.merge(b)
		premier = false
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(rot)) * Basis.from_scale(echelle), pos)
	parent.add_child(n)
	var boite: AABB = n.transform * tout
	if boite.size.y > 0.1:
		_meubles.append([n, boite])
	var sol := SOL_HAUT if pos.y > 2.0 else SOL_BAS
	if ombre and boite.position.y < sol + 0.35 and boite.size.y > 0.1:
		_ombres.append(boite)
	if solide:
		_bloc(boite.position, Vector3(boite.end.x, minf(boite.end.y, sol + 1.2), boite.end.z))
	return n


# --------------------------------------------------------------------------
# Pièces, sols, murs
# --------------------------------------------------------------------------

func _salle(x0: float, z0: float, x1: float, z1: float, y0: float, y1: float) -> AABB:
	var a := AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))
	_salles.append(a)
	return a


var _s := {}   # nom de pièce -> boîte

func _pieces() -> void:
	_s.couloir = _salle(-3.30, -7.90, -1.46, -5.40, SOL_BAS, PLAF_BAS)
	_s.cage = _salle(ESC_X0, -5.40, ESC_X1, -2.10, SOL_BAS, PLAF_HAUT)
	_s.cuisine = _salle(-1.34, -11.81, 3.50, -5.46, SOL_BAS, PLAF_BAS)
	_s.salon = _salle(-1.38, -5.34, 3.50, -0.15, SOL_BAS, PLAF_BAS)
	_s.niche = _salle(-3.65, -1.98, 0.0, -0.15, SOL_BAS, PLAF_BAS)
	_s.polly = _salle(0.35, -14.15, 3.50, -11.93, SOL_BAS, PLAF_BAS)
	_s.palier = _salle(-3.65, -2.10, 0.0, -0.15, SOL_HAUT, PLAF_HAUT)
	_s.galerie = _salle(-1.50, -5.34, -0.01, -0.15, SOL_HAUT, PLAF_HAUT)
	_s.tom = _salle(-1.30, -11.81, 2.29, -5.46, SOL_HAUT, PLAF_HAUT)
	_s.passage = _salle(0.11, -5.34, 3.50, -4.31, SOL_HAUT, PLAF_HAUT)
	_s.passage2 = _salle(2.41, -11.81, 3.50, -4.31, SOL_HAUT, PLAF_HAUT)


func _dalle(parent: Node3D, x0: float, z0: float, x1: float, z1: float, haut: float, mat: Material, epais: float) -> void:
	var sombre := _mat("fondation", Color8(62, 44, 40))
	_pave(parent, Vector3(x0, haut - 0.025, z0), Vector3(x1, haut, z1), mat)
	_pave(parent, Vector3(x0, haut - epais, z0), Vector3(x1, haut - 0.026, z1), sombre)


func _sols() -> void:
	var couloir := _mat("sol_couloir", Color8(132, 76, 66), 3, 0.16)
	var cuisine := _mat("sol_cuisine", Color8(104, 62, 60), 3, 0.17)
	var salon := _mat("sol_salon", Color8(108, 92, 82), 3, 0.15)
	var polly := _mat("sol_polly", Color8(112, 78, 66), 3, 0.14)
	var etage := _mat("sol_etage", Color8(126, 82, 70), 3, 0.16)
	var tom := _mat("sol_tom", Color8(122, 86, 68), 3, 0.17)
	_dalle(_bas, -3.36, -8.02, -1.40, -5.40, SOL_BAS, couloir, 0.3)
	_dalle(_escalier, -3.36, -5.40, -1.44, -2.04, SOL_BAS, couloir, 0.3)
	_dalle(_bas, -1.40, -11.87, 3.56, -5.40, SOL_BAS, cuisine, 0.3)
	_dalle(_bas, -1.44, -5.40, 3.56, -0.09, SOL_BAS, salon, 0.3)
	_dalle(_bas, -3.71, -2.04, -1.44, -0.09, SOL_BAS, salon, 0.3)
	_dalle(_bas, 0.29, -14.21, 3.56, -11.87, SOL_BAS, polly, 0.3)
	_bloc(Vector3(-3.75, 0.0, -14.3), Vector3(3.62, SOL_BAS, 0.0))
	for r: Array in [[-3.71, -2.04, 0.05, -0.09], [-1.50, -5.40, 0.05, -2.04], [-3.36, -5.40, -1.50, -5.20], [0.05, -5.40, 3.56, -4.25],
			[2.35, -11.87, 3.56, -5.40]]:
		_dalle(_haut, r[0], r[1], r[2], r[3], SOL_HAUT, etage, 0.12)
		_bloc(Vector3(r[0], SOL_HAUT - 0.2, r[1]), Vector3(r[2], SOL_HAUT, r[3]))
	_dalle(_haut, -1.36, -11.87, 2.35, -5.40, SOL_HAUT, tom, 0.12)
	_bloc(Vector3(-1.36, SOL_HAUT - 0.2, -11.87), Vector3(2.35, SOL_HAUT, -5.40))
	# La chambre de Marie reste fermée : un bloc sombre, coupé bas.
	_pave(_haut, Vector3(0.11, SOL_HAUT - 0.12, -4.19), Vector3(3.50, SOL_HAUT + MUR_BAS - 0.02, -0.15), _fond())


## La couleur du fond, sans lumière peinte (la chambre de Marie n'est pas montrée).
func _fond() -> Material:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.15, 0.12, 0.14)
	return m


func _styles() -> Dictionary:
	var plinthe := _mat("plinthe", Color8(104, 78, 60), 7)
	var rail := _mat("rail", Color8(112, 80, 58), 7, 0.2, Color.BLACK, 0)
	var salon := _mat("p_salon", Color8(192, 180, 130), 2, 0.22, Color8(132, 94, 90))
	return {
		couloir = {m = _mat("p_couloir", Color8(126, 142, 112), 1, 0.17), plinthe = _mat("plinthe_vert", Color8(86, 98, 78), 7),
			corniche = _mat("plinthe_vert", Color8(86, 98, 78), 7)},
		cuisine = {m = _mat("p_cuisine", Color8(186, 190, 124)), lambris = _mat("lambris", Color8(132, 98, 72), 1, 0.11), hl = 1.0,
			rail = rail, plinthe = plinthe, corniche = rail},
		salon = {m = salon, plinthe = _mat("plinthe_salon", Color8(104, 80, 66), 7), hp = 0.2, corniche = rail},
		polly = {m = _mat("p_polly", Color8(202, 208, 168), 5, 0.17, Color8(128, 140, 96)), plinthe = _mat("plinthe_polly", Color8(134, 134, 96), 7),
			corniche = _mat("plinthe_polly", Color8(134, 134, 96), 7)},
		palier = {m = _mat("p_palier", Color8(196, 192, 134)), lambris = _mat("bas_palier", Color8(124, 130, 100), 1, 0.14), hl = 0.42,
			rail = _mat("rail_palier", Color8(100, 104, 80), 7), plinthe = plinthe, corniche = rail},
		tom = {m = _mat("p_tom", Color8(196, 192, 124)), plinthe = _mat("plinthe_tom", Color8(130, 114, 80), 7), corniche = rail},
		dehors = {m = _mat("dehors", Color8(84, 60, 52), 0)},
	}


## Un mur droit : axe « x » (plan x = c, de z = a à z = b) ou « z » (plan z = c, de x = a à x = b).
## sn / sp : habillage du côté des petites / grandes coordonnées. ext : +1 ou -1 si c'est un mur extérieur (son côté dehors).
## Ouvertures : {u, l, y0, y1, t = "porte" | "porte_fermee" | "baie" | "fenetre", ...}.
func _paroi(etage: int, axe: String, c: float, a: float, b: float, sn: Dictionary, sp: Dictionary, ouvertures: Array = [], ext := 0) -> Dictionary:
	var parent := _bas if etage == 0 else _haut
	var y0 := SOL_BAS if etage == 0 else SOL_HAUT
	var y1 := PLAF_BAS if etage == 0 else PLAF_HAUT
	var mur := {etage = etage, axe = axe, c = c, a = a, b = b, ext = ext, muret = _noeud(parent), haut = _noeud(parent), coupe = _noeud(parent)}
	mur.coupe.visible = false
	_murs.append(mur)
	var ym := y0 + MUR_BAS
	var coupe := _mat("coupe", Color8(78, 52, 44))
	ouvertures.sort_custom(func(p, q): return p.u < q.u)

	# Les pans pleins, autour des ouvertures : [u0, u1, v0, v1].
	var pans: Array = []
	var u := a
	for o: Dictionary in ouvertures:
		var g: float = o.u - o.l * 0.5
		var d: float = o.u + o.l * 0.5
		pans.append([u, g, y0, y1])
		pans.append([g, d, y0, o.y0])
		pans.append([g, d, o.y1, y1])
		u = d
	pans.append([u, b, y0, y1])

	for s: int in [-1, 1]:
		var st: Dictionary = sn if s < 0 else sp
		for pan: Array in pans:
			_tranche(mur, pan, s * EP * 0.25, EP * 0.5, st.m)
			if st.has("lambris"):
				_tranche(mur, [pan[0], pan[1], pan[2], minf(pan[3], y0 + st.hl)], s * (EP * 0.5 + 0.007), 0.014, st.lambris)
			if st.has("plinthe") and pan[2] <= y0 + 0.01:
				_tranche(mur, [pan[0], pan[1], y0, minf(pan[3], y0 + float(st.get("hp", 0.11)))], s * (EP * 0.5 + 0.018), 0.022, st.plinthe)
			if st.has("rail"):
				var yr: float = y0 + st.hl
				if pan[2] < yr and pan[3] > yr + 0.05:
					_tranche(mur, [pan[0], pan[1], yr, yr + 0.055], s * (EP * 0.5 + 0.022), 0.03, st.rail)
					_tranche(mur, [pan[0], pan[1], yr - 0.02, yr], s * (EP * 0.5 + 0.016), 0.018, st.rail)
			if st.has("corniche") and pan[3] >= y1 - 0.01:
				_tranche(mur, [pan[0], pan[1], y1 - 0.08, y1 - 0.005], s * (EP * 0.5 + 0.02), 0.03, st.corniche)
				_tranche(mur, [pan[0], pan[1], y1 - 0.11, y1 - 0.08], s * (EP * 0.5 + 0.012), 0.014, st.corniche)

	# Le dessus du mur (la coupe).
	_tranche(mur, [a, b, y1 - 0.005, y1 + 0.02], 0.0, EP + 0.02, coupe)
	var passages: Array = ouvertures.filter(func(o): return o.t == "porte" or o.t == "baie")
	u = a
	for o: Dictionary in passages + [{u = b, l = 0.0}]:
		var g: float = o.u - o.l * 0.5
		if g - u > 0.01:
			_pave(mur.coupe, _pt(mur, u, ym, -EP * 0.5 - 0.02), _pt(mur, g, ym + 0.02, EP * 0.5 + 0.02), coupe)
			_bloc(_pt(mur, u, y0, -EP * 0.5), _pt(mur, g, y1, EP * 0.5))
		u = o.u + o.l * 0.5

	for o: Dictionary in ouvertures:
		_ouverture(mur, o)
	return mur


func _pt(mur: Dictionary, u: float, y: float, prof: float) -> Vector3:
	return Vector3(mur.c + prof, y, u) if mur.axe == "x" else Vector3(u, y, mur.c + prof)


## Un morceau de mur [u0, u1, y0, y1] à la profondeur donnée ; coupé en deux : le muret reste, le haut s'efface.
func _tranche(mur: Dictionary, pan: Array, prof: float, epais: float, mat: Material) -> void:
	if pan[1] - pan[0] < 0.004 or pan[3] - pan[2] < 0.004:
		return
	var ym: float = (SOL_BAS if mur.etage == 0 else SOL_HAUT) + MUR_BAS
	if pan[2] < ym:
		_pave(mur.muret, _pt(mur, pan[0], pan[2], prof - epais * 0.5), _pt(mur, pan[1], minf(pan[3], ym), prof + epais * 0.5), mat)
	if pan[3] > ym:
		_pave(mur.haut, _pt(mur, pan[0], maxf(pan[2], ym), prof - epais * 0.5), _pt(mur, pan[1], pan[3], prof + epais * 0.5), mat)


## Rotation qui tourne la face +z d'un objet vers le côté s du mur.
func _face(mur: Dictionary, s: int) -> float:
	if mur.axe == "x":
		return 90.0 if s > 0 else -90.0
	return 0.0 if s > 0 else 180.0


func _ouverture(mur: Dictionary, o: Dictionary) -> void:
	var g: float = o.u - o.l * 0.5
	var d: float = o.u + o.l * 0.5
	var cadre: Material = o.get("cadre", _mat("cadre", Color8(126, 92, 68), 7, 0.2, Color.BLACK, 1, 0.1))
	var fin := EP + 0.07
	# Chambranle mouluré, des deux côtés.
	for bord: Array in [[g - 0.07, g], [d, d + 0.07]]:
		_tranche(mur, [bord[0], bord[1], o.y0, o.y1], 0.0, fin, cadre)
	for bord: Array in [[g - 0.035, g - 0.015], [d + 0.015, d + 0.035]]:
		_tranche(mur, [bord[0], bord[1], o.y0, o.y1], 0.0, fin + 0.02, cadre)
	_tranche(mur, [g - 0.08, d + 0.08, o.y1, o.y1 + 0.085], 0.0, fin + 0.02, cadre)
	_tranche(mur, [g - 0.11, d + 0.11, o.y1 + 0.085, o.y1 + 0.12], 0.0, fin + 0.05, cadre)
	match o.t:
		"porte_fermee":
			for s: int in [-1, 1]:
				_battant(mur.haut, _pt(mur, o.u, o.y0, s * 0.018), _face(mur, s), o.l, o.y1 - o.y0, o.get("mat", null), o.get("gond", 1), false,
						o.get("quatre", false))
		"porte":
			# Battant ouvert, rabattu dans la pièce « vers ».
			var gond: int = o.get("gond", -1)
			var vers: int = o.get("vers", -1)
			var uh: float = o.u + gond * (o.l * 0.5 + 0.015)
			var centre := _pt(mur, uh, o.y0, vers * (EP * 0.5 + o.l * 0.5 + 0.02))
			var rot := 0.0 if mur.axe == "x" else 90.0
			var porte := _noeud(_bas if mur.etage == 0 else _haut)
			_battant(porte, centre, rot, o.l, o.y1 - o.y0, o.get("mat", null), 1, true)
			# Ouvert, il reste solide : on ne passe pas au travers.
			var demi := Vector3(o.l * 0.5, 0, 0.03) if mur.axe == "x" else Vector3(0.03, 0, o.l * 0.5)
			_bloc(centre - demi, centre + demi + Vector3(0, o.y1 - o.y0, 0))
			var p0 := _pt(mur, uh, 0.0, vers * EP * 0.5)
			var p1 := _pt(mur, uh, 0.0, vers * (EP * 0.5 + o.l + 0.04))
			var boite := AABB(Vector3(p0.x, o.y0, p0.z), Vector3.ZERO).expand(Vector3(p1.x, o.y1, p1.z))
			_ecrans.append([porte, boite.grow(0.07)])
		"fenetre":
			_fenetre(mur, o)


## Une porte à deux grands panneaux (quatre à l'entrée) et sa poignée ; « pos » au bas et au milieu, face tournée de « rot » degrés.
func _battant(parent: Node3D, pos: Vector3, rot: float, l: float, h: float, mat: Material, poignee := 1, deux := false, quatre := false) -> void:
	var porte: Material = mat if mat else _mat("porte", Color8(140, 90, 62), 7, 0.2, Color.BLACK, 1, 0.14)
	var creux := _mat("porte_creux", Color8(100, 62, 46), 7, 0.2, Color.BLACK, 1)
	var n := _noeud(parent)
	n.position = pos
	n.rotation_degrees.y = rot
	_boite(n, Vector3(l - 0.02, h - 0.02, 0.036), Vector3(0, h * 0.5, 0), porte)
	var faces := [1.0, -1.0] if deux else [1.0]
	for f: float in faces:
		for p: Array in [[h * 0.73, h * 0.40], [h * 0.27, h * 0.38]]:
			for sx: float in ([-1.0, 1.0] if quatre else [0.0]):
				var x := sx * l * 0.22
				var lp := l * (0.33 if quatre else 0.70)
				_boite(n, Vector3(lp, p[1], 0.008), Vector3(x, p[0], f * 0.02), creux)
				_boite(n, Vector3(lp - 0.07, p[1] - 0.09, 0.016), Vector3(x, p[0], f * 0.022), porte)
		var xp: float = poignee * (l * 0.5 - 0.09) * f
		_cyl(n, 0.035, 0.035, 0.012, Vector3(xp, h * 0.48, f * 0.026), _mat_meuble("zinc"), Vector3(90, 0, 0))
		_boule(n, 0.032, Vector3(xp, h * 0.48, f * 0.052), _mat_meuble("zinc"))


## Fenêtre à petits carreaux : « cote » = côté intérieur (-1 ou +1), « rideau » = matière, « soleil » = force de la tache.
func _fenetre(mur: Dictionary, o: Dictionary) -> void:
	var g: float = o.u - o.l * 0.5
	var d: float = o.u + o.l * 0.5
	var s: int = o.cote
	var h: float = o.y1 - o.y0
	var bois := _mat("cadre", Color8(126, 92, 68), 7, 0.2, Color.BLACK, 1, 0.1)
	var sol := SOL_BAS if mur.etage == 0 else SOL_HAUT
	var ciel := _mat("ciel_%d" % mur.etage, Color.WHITE, 6, sol + 0.95)
	_tranche(mur, [g, d, o.y0, o.y1], 0.0, 0.01, ciel)
	var p := s * 0.02
	_tranche(mur, [o.u - 0.018, o.u + 0.018, o.y0, o.y1], p, 0.02, bois)
	for i in range(1, 4):
		var y: float = o.y0 + h * i / 4.0
		var ep := 0.028 if i == 2 else 0.012
		_tranche(mur, [g, d, y - ep, y + ep], p, 0.022, bois)
	for bord: Array in [[g, g + 0.04], [d - 0.04, d]]:
		_tranche(mur, [bord[0], bord[1], o.y0, o.y1], p, 0.03, bois)
	_tranche(mur, [g, d, o.y0, o.y0 + 0.045], p, 0.03, bois)
	_tranche(mur, [g - 0.12, d + 0.12, o.y0 - 0.05, o.y0], s * (EP * 0.5 + 0.06), 0.14, bois)   # l'appui
	var rideau: Material = o.get("rideau", null)
	if rideau:
		if o.get("ferme", false):
			# Rideaux tirés : des plis en relief.
			for i in 9:
				var uc: float = g - 0.04 + (i + 0.5) * (o.l + 0.08) / 9.0
				var sombre := _rideau("ferme_ombre", Color8(150, 62, 46), 2, 0.1, Color8(118, 46, 40))
				_cyl(mur.haut, 0.055, 0.078, h + 0.14, _pt(mur, uc, o.y0 + h * 0.5 + 0.02, s * (EP * 0.5 + 0.04 + 0.03 * (i % 2))),
						rideau if i % 2 else sombre, Vector3.ZERO, 16)
			_tige(mur.haut, _pt(mur, g - 0.16, o.y1 + 0.12, s * (EP * 0.5 + 0.11)), _pt(mur, d + 0.16, o.y1 + 0.12, s * (EP * 0.5 + 0.11)), 0.022, bois)
			_tranche(mur, [g - 0.14, d + 0.14, o.y1 - 0.02, o.y1 + 0.14], s * (EP * 0.5 + 0.13), 0.025, rideau)
		else:
			_meuble(mur.haut, o.get("voile", "rideaux"), _pt(mur, o.u, o.y0 + h * 0.5, s * (EP * 0.5 + 0.005)), _face(mur, s),
					Vector3(o.l / 0.95, h / 1.65, 1.0), false,
					{rideau = rideau, bois_fonce = bois, bandeau = o.get("bandeau", rideau)}, false)
			# Un rideau tient à son mur et ne part qu'avec lui : il n'est pas soumis aux règles d'effacement des meubles.
			_meubles.pop_back()
	_fenetres.append({c = _pt(mur, o.u, o.y0 + h * 0.5, s * EP * 0.5), n = Vector3(s, 0, 0) if mur.axe == "x" else Vector3(0, 0, s),
			l = o.l * 0.5, soleil = o.get("soleil", 0.0), salle = o.salle})


func _rideau(nom: String, c: Color, motif := 9, pas := 0.11, c2 := Color.BLACK) -> ShaderMaterial:
	return _mat("rideau_" + nom, c, motif, pas, c2, 1)


func _murs_du_bas() -> void:
	var st := _styles()
	var f0 := SOL_BAS + 0.75
	var f1 := SOL_BAS + 2.25
	var p1 := SOL_BAS + 2.15
	var r_salon := _rideau("salon", Color8(160, 196, 232))
	var r_cuisine := _rideau("cuisine", Color8(186, 84, 56), 2, 0.1, Color8(146, 58, 48))
	var r_polly := _rideau("polly", Color8(120, 220, 130))
	var fen := func(u: float, cote: int, salle: AABB, rideau: Material, soleil := 0.0, ferme := false) -> Dictionary:
		return {u = u, l = 0.95, y0 = f0, y1 = f1, t = "fenetre", cote = cote, salle = salle, rideau = rideau, soleil = soleil, ferme = ferme}
	var porte := func(u: float, gond: int, vers: int) -> Dictionary:
		return {u = u, l = 0.95, y0 = SOL_BAS, y1 = p1, t = "porte", gond = gond, vers = vers}
	var close := func(u: float, mat: Material = null) -> Dictionary:
		return {u = u, l = 0.95, y0 = SOL_BAS, y1 = p1, t = "porte_fermee", mat = mat}
	var voile_salon := {voile = "voilages", bandeau = _rideau("salon_bandeau", Color8(112, 146, 216))}
	var salon_tout: AABB = (_s.salon as AABB).merge(_s.niche)

	# Façade et salon.
	_paroi(0, "z", -0.09, -3.71, 3.56, st.salon, st.dehors, [close.call(0.25, _mat("porte_entree", Color8(114, 88, 64), 7, 0.2, Color.BLACK, 1, 0.2)).merged({quatre = true}),
			fen.call(-2.2, -1, salon_tout, r_salon, 0.7).merged(voile_salon),
			fen.call(2.5, -1, salon_tout, r_salon, 0.8).merged(voile_salon)], 1)
	_paroi(0, "x", -3.71, -2.04, -0.09, st.dehors, st.salon, [], -1)
	_paroi(0, "z", -2.04, -3.71, -1.38, st.couloir, st.salon)
	_paroi(0, "x", -1.44, -5.46, -2.04, st.couloir, st.salon)
	_paroi(0, "x", 3.56, -5.40, -0.09, st.salon, st.dehors, [], 1)
	# Couloir et escalier.
	_paroi(0, "x", -3.36, -8.02, -2.04, st.dehors, st.couloir, [], -1)
	_paroi(0, "z", -7.96, -3.36, -1.40, st.dehors, st.couloir, [close.call(-2.5, _mat("porte_cuisine", Color8(128, 68, 48), 7, 0.2, Color.BLACK, 1, 0.14))], -1)
	_paroi(0, "x", -1.40, -8.02, -5.46, st.couloir, st.cuisine, [porte.call(-6.9, -1, 1)])
	# Cuisine.
	_paroi(0, "x", -1.40, -11.87, -8.02, st.dehors, st.cuisine, [fen.call(-10.2, 1, _s.cuisine, r_cuisine, 0.8)], -1)
	_paroi(0, "z", -5.40, -1.44, 3.56, st.cuisine, st.salon, [porte.call(0.6, 1, 1)])
	_paroi(0, "x", 3.56, -11.87, -5.40, st.cuisine, st.dehors,
			[fen.call(-7.3, -1, _s.cuisine, r_cuisine, 0.0, true), fen.call(-10.2, -1, _s.cuisine, r_cuisine, 0.0, true)], 1)
	var fond := _paroi(0, "z", -11.87, -1.40, 0.29, st.dehors, st.cuisine, [fen.call(-0.55, 1, _s.cuisine, r_cuisine, 0.6)], -1)
	_escalier_dehors(fond)
	_paroi(0, "z", -11.87, 0.29, 3.56, st.polly, st.cuisine, [porte.call(2.6, -1, -1)])
	# Chambre de Polly.
	_paroi(0, "x", 0.29, -14.21, -11.87, st.dehors, st.polly, [], -1)
	_paroi(0, "x", 3.56, -14.21, -11.87, st.polly, st.dehors, [], 1)
	_paroi(0, "z", -14.21, 0.29, 3.56, st.dehors, st.polly, [fen.call(2.9, 1, _s.polly, r_polly, 0.7).merged({voile = "voilages"})], -1)


func _murs_du_haut() -> void:
	var st := _styles()
	var f0 := SOL_HAUT + 0.75
	var f1 := SOL_HAUT + 2.2
	var p1 := SOL_HAUT + 2.15
	var r_palier := _rideau("palier", Color8(214, 128, 62))
	var r_tom := _rideau("tom", Color8(200, 146, 84))
	var fen := func(u: float, cote: int, salle: AABB, rideau: Material, soleil := 0.0) -> Dictionary:
		return {u = u, l = 0.95, y0 = f0, y1 = f1, t = "fenetre", cote = cote, salle = salle, rideau = rideau, soleil = soleil,
				voile = "rideaux_tom" if rideau == r_tom else "rideaux"}
	var close := func(u: float, mat: Material = null) -> Dictionary:
		return {u = u, l = 0.95, y0 = SOL_HAUT, y1 = p1, t = "porte_fermee", mat = mat}
	var bas_palier: AABB = (_s.palier as AABB).merge(_s.galerie)
	var tout_passage: AABB = (_s.passage as AABB).merge(_s.passage2)

	_paroi(1, "z", -0.09, -3.71, 0.05, st.palier, st.dehors, [fen.call(-2.2, -1, bas_palier, r_palier, 0.9)], 1)
	_paroi(1, "z", -0.09, 0.05, 3.56, st.dehors, st.dehors, [], 1)
	_paroi(1, "x", -3.71, -2.04, -0.09, st.dehors, st.palier, [], -1)
	_paroi(1, "z", -2.04, -3.71, -3.36, st.dehors, st.palier)
	_paroi(1, "x", -3.36, -5.46, -2.04, st.dehors, st.palier, [], -1)
	_paroi(1, "z", -5.40, -3.36, -1.38, st.dehors, st.palier, [], -1)
	_paroi(1, "z", -5.40, -1.38, 2.35, st.tom, st.palier,
			[{u = -0.75, l = 0.95, y0 = SOL_HAUT, y1 = p1, t = "porte", gond = -1, vers = -1, cadre = _mat("cadre_olive", Color8(118, 108, 76), 7, 0.2, Color.BLACK, 1, 0.1)}])
	_paroi(1, "x", 0.05, -5.40, -4.25, st.palier, st.palier, [{u = -4.8, l = 0.95, y0 = SOL_HAUT, y1 = p1, t = "baie"}])
	_paroi(1, "x", 0.05, -4.25, -0.09, st.palier, st.palier, [close.call(-2.8)], 1)
	_paroi(1, "z", -4.25, 0.05, 3.56, st.palier, st.dehors, [], 1)
	_paroi(1, "x", 3.56, -4.25, -0.09, st.dehors, st.dehors, [], 1)
	_paroi(1, "x", 3.56, -11.87, -4.25, st.palier, st.dehors,
			[fen.call(-7.3, -1, tout_passage, r_palier, 0.5), fen.call(-10.2, -1, tout_passage, r_palier, 0.5)], 1)
	_paroi(1, "x", 2.35, -11.87, -5.40, st.tom, st.palier)
	_paroi(1, "z", -11.87, -1.40, 2.35, st.dehors, st.tom, [fen.call(-0.55, 1, _s.tom, r_tom, 0.5)], -1)
	_paroi(1, "z", -11.87, 2.35, 3.56, st.dehors, st.palier, [close.call(2.95)], -1)
	_paroi(1, "x", -1.36, -11.87, -5.40, st.dehors, st.tom,
			[fen.call(-10.2, 1, _s.tom, r_tom, 1.0), fen.call(-7.6, 1, _s.tom, r_tom, 1.0)], -1)


## L'escalier extérieur vu par la fenêtre du fond de la cuisine (épisodes 12 et 21).
func _escalier_dehors(mur: Dictionary) -> void:
	var brun := _teinte(Color8(150, 90, 60), 0.0)
	var a := Vector3(-0.98, SOL_BAS + 0.82, -11.862)
	var b := Vector3(-0.12, SOL_BAS + 1.62, -11.862)
	_tige(mur.haut, a, b, 0.035, brun)
	_tige(mur.haut, a + Vector3(0, 0.34, 0), b + Vector3(0, 0.34, 0), 0.02, brun)
	for i in 5:
		var q := a.lerp(b, (i + 0.5) / 5.0)
		_boite(mur.haut, Vector3(0.14, 0.03, 0.008), q + Vector3(-0.02, 0.05, 0), brun)
		if i % 2 == 0:
			_boite(mur.haut, Vector3(0.025, 0.36, 0.008), q + Vector3(0, 0.17, 0), brun)


# --------------------------------------------------------------------------
# Escalier intérieur et rambarde
# --------------------------------------------------------------------------

func _construire_escalier() -> void:
	var marche := _mat("marche", Color8(134, 88, 68), 7, 0.2, Color.BLACK, 1, 0.08)
	var contre := _mat("contremarche", Color8(102, 64, 52), 7, 0.2, Color.BLACK, 1)
	var dz := (ESC_Z1 - ESC_Z0) / MARCHES
	var dh := (SOL_HAUT - SOL_BAS) / (MARCHES + 1)
	for i in MARCHES:
		var z := ESC_Z0 + i * dz
		var y := SOL_BAS + (i + 1) * dh
		_pave(_escalier, Vector3(ESC_X0, SOL_BAS, z), Vector3(ESC_X1, y - 0.04, z + dz), contre)
		_pave(_escalier, Vector3(ESC_X0, y - 0.04, z - 0.035), Vector3(ESC_X1, y, z + dz), marche)
	_pave(_escalier, Vector3(ESC_X0, SOL_BAS, ESC_Z1), Vector3(ESC_X1, SOL_HAUT - 0.04, -2.04), contre)
	_pave(_escalier, Vector3(ESC_X0, SOL_HAUT - 0.04, ESC_Z1 - 0.035), Vector3(ESC_X1, SOL_HAUT, -2.04), marche)
	# Main courante au mur (elle s'efface avec lui).
	var x := ESC_X0 + 0.07
	var pied := Vector3(x, SOL_BAS + 0.95, ESC_Z0)
	var tete := Vector3(x, SOL_HAUT + 0.9, ESC_Z1)
	_tige(_murs_de("x", -3.36, -8.02).haut, pied, pied.lerp(tete, 0.58), 0.035, marche)
	_tige(_murs_de_haut("x", -3.36, -5.46).haut, pied.lerp(tete, 0.58), tete, 0.035, marche)
	# Vu de l'étage : le fond de la cage (le rez-de-chaussée est caché).
	var paroi := _mat("fosse", Color8(96, 108, 86), 1, 0.17)
	_pave(_fosse, Vector3(ESC_X0 - 0.06, SOL_BAS, -6.7), Vector3(ESC_X0, SOL_HAUT - 0.13, -2.1), paroi)
	_pave(_fosse, Vector3(ESC_X1, SOL_BAS, -6.7), Vector3(ESC_X1 + 0.06, SOL_HAUT - 0.13, -2.1), paroi)
	_pave(_fosse, Vector3(ESC_X0, SOL_BAS, -6.76), Vector3(ESC_X1, SOL_HAUT - 0.5, -6.7), paroi)
	_pave(_fosse, Vector3(ESC_X0, SOL_BAS - 0.03, -6.7), Vector3(ESC_X1, SOL_BAS - 0.004, -5.4), _mat("sol_couloir", Color8(132, 76, 66), 3, 0.16))
	# Sous les marches, une pente invisible.
	var forme := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for q: Vector2 in [Vector2(ESC_Z0, SOL_BAS), Vector2(ESC_Z1 - 0.02, SOL_HAUT + 0.012), Vector2(-1.95, SOL_HAUT + 0.012),
			Vector2(-1.95, SOL_HAUT - 0.2), Vector2(ESC_Z1, SOL_BAS)]:
		pts.append(Vector3(ESC_X0, q.y, q.x))
		pts.append(Vector3(ESC_X1, q.y, q.x))
	forme.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = forme
	_corps.add_child(cs)
	_rambarde(Vector3(ESC_X1, SOL_HAUT, -2.14), Vector3(ESC_X1, SOL_HAUT, -5.20))
	_rambarde(Vector3(ESC_X1, SOL_HAUT, -5.24), Vector3(ESC_X0, SOL_HAUT, -5.24))


## Rambarde brune à larges barreaux plats, haute de 85 cm (palier).
func _rambarde(a: Vector3, b: Vector3) -> void:
	var bois := _mat("rambarde", Color8(128, 80, 58), 7, 0.2, Color.BLACK, 1, 0.14)
	var le_long_x := absf(b.x - a.x) > absf(b.z - a.z)
	var long := a.distance_to(b)
	var milieu := (a + b) * 0.5
	var t := func(l: float, h: float, e: float) -> Vector3:
		return Vector3(l, h, e) if le_long_x else Vector3(e, h, l)
	_boite(_haut, t.call(long, 0.06, 0.1), milieu + Vector3(0, 0.85, 0), bois)
	_boite(_haut, t.call(long, 0.05, 0.07), milieu + Vector3(0, 0.12, 0), bois)
	var n := int(long / 0.19)
	for i in range(1, n):
		_boite(_haut, t.call(0.085, 0.72, 0.025), a.lerp(b, float(i) / n) + Vector3(0, 0.48, 0), bois)
	for q: Vector3 in [a, b]:
		_boite(_haut, t.call(0.11, 0.84, 0.05), q + Vector3(0, 0.42, 0), bois)
	_bloc(a.min(b) + Vector3(-0.04, 0, -0.04), a.max(b) + Vector3(0.04, 0.9, 0.04))


# --------------------------------------------------------------------------
# Salon
# --------------------------------------------------------------------------

func _salon() -> void:
	var y := SOL_BAS
	_meuble(_bas, "table_salon", Vector3(2.2, y, -1.75), 0.0, Vector3(0.84, 0.94, 0.86), true)
	_meuble(_bas, "tapis", Vector3(1.9, y + 0.001, -2.6), 90.0, Vector3(1.05, 0.6, 1.0), false,
			{tapis = _mat("tapis_salon", Color8(98, 96, 128), 10, 0.2, Color8(60, 56, 90), 1),
			tapis_bord = _mat("tapis_salon_bord", Color8(178, 160, 128), 10, 0.2, Color8(110, 90, 80), 1)}, false)
	_canape(Vector3(-0.98, y, -3.6))
	# Le fauteuil à bascule.
	var bascule := _meuble(_bas, "fauteuil", Vector3(1.25, y + 0.09, -2.0), 205.0, Vector3(0.85, 0.96, 0.9), false,
			{tissu_vert = _mat("tissu_bascule", Color8(74, 128, 128), 9, 0.2, Color.BLACK, 1)})
	if bascule:
		var n := _noeud(_bas)
		n.position = Vector3(1.25, y, -2.0)
		n.rotation_degrees.y = 205.0
		for sx: float in [-0.27, 0.27]:
			var av := Vector3(sx, 0.11, -0.52)
			for i in range(1, 9):
				var z := -0.52 + 1.04 * i / 8.0
				var q := Vector3(sx, 0.025 + 0.32 * z * z, z)
				_tige(n, av, q, 0.028, _bois("bois_fonce"))
				av = q
	_encombre(Vector3(0.95, y, -2.35), Vector3(1.55, y + 1.0, -1.65))
	_bibliotheque(Vector3(-3.45, y, -1.1))
	_cheminee(y)
	_cadre_ovale(Vector3(-1.37, y + 1.75, -3.6))


## Canapé vert au dossier en vague, adossé au mur de l'escalier (épisode 35).
func _canape(pos: Vector3) -> void:
	var tissu := _mat("canape", Color8(78, 120, 90), 9, 0.2, Color.BLACK, 1, 0.08)
	var bois := _bois("bois_fonce")
	var n := _noeud(_bas)
	n.position = pos
	for z: float in [-0.92, 0.92]:
		for x: float in [-0.32, 0.32]:
			_tige(n, Vector3(x * 1.05, 0, z * 1.02), Vector3(x, 0.18, z), 0.03, bois, 0.045)
	_boite(n, Vector3(0.76, 0.12, 2.0), Vector3(0, 0.23, 0), bois)
	for z: float in [-0.6, 0.0, 0.6]:
		_boite(n, Vector3(0.64, 0.15, 0.585), Vector3(0.06, 0.37, z), tissu)
		_cyl(n, 0.075, 0.075, 0.585, Vector3(0.34, 0.37, z), tissu, Vector3(90, 0, 0))
	# Dossier continu, plus haut aux deux bouts, avec son liseré de bois.
	var avant := Vector3.ZERO
	for i in 41:
		var z := -0.92 + i * 0.046
		var h := 0.80 + 0.14 * pow(absf(z) / 0.9, 2.0)
		_boite(n, Vector3(0.14, h - 0.3, 0.047), Vector3(-0.29, 0.3 + (h - 0.3) * 0.5, z), tissu)
		var q := Vector3(-0.29, h, z)
		if i > 0:
			_tige(n, avant, q, 0.025, bois)
		_boule(n, 0.025, q, bois)
		avant = q
	for z: float in [-0.97, 0.97]:
		_boite(n, Vector3(0.66, 0.3, 0.1), Vector3(0.02, 0.43, z), tissu)
		_cyl(n, 0.085, 0.085, 0.7, Vector3(0.02, 0.62, z), tissu, Vector3(0, 0, 90))
		_boule(n, 0.07, Vector3(0.38, 0.62, z), bois)
	_boite(n, Vector3(0.09, 0.3, 0.34), Vector3(-0.16, 0.56, -0.66), _mat("coussin", Color8(206, 150, 90), 4, 0.09, Color8(150, 80, 70), 1), Vector3(0, 12, -14))
	_encombre(pos + Vector3(-0.42, 0, -1.04), pos + Vector3(0.42, 0.95, 1.04))


func _livres(parent: Node3D, x: float, y: float, z0: float, z1: float, graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	var mats := [_mat_meuble("livre_a"), _mat_meuble("livre_b"), _mat_meuble("habit_a"), _teinte(Color8(186, 140, 74)), _teinte(Color8(112, 66, 50))]
	var z := z0
	while z < z1 - 0.05:
		var e := r.randf_range(0.03, 0.06)
		var h := r.randf_range(0.2, 0.3)
		_boite(parent, Vector3(0.2, h, e), Vector3(x, y + h * 0.5, z + e * 0.5), mats[r.randi() % mats.size()])
		_boite(parent, Vector3(0.004, 0.02, e * 0.8), Vector3(x + 0.101, y + h * 0.75, z + e * 0.5), _teinte(Color8(214, 180, 100), 0.3))
		z += e + 0.004


## Bibliothèque sombre à portes vitrées.
func _bibliotheque(pos: Vector3) -> void:
	var bois := _mat("biblio", Color8(94, 60, 50), 7, 0.2, Color.BLACK, 1, 0.16)
	var n := _noeud(_bas)
	n.position = pos
	_boite(n, Vector3(0.04, 2.0, 1.3), Vector3(-0.18, 1.0, 0), bois)
	for z: float in [-0.63, 0.0, 0.63]:
		_boite(n, Vector3(0.4, 2.0, 0.045), Vector3(0, 1.0, z), bois)
	for y: float in [0.1, 0.62, 1.04, 1.46, 1.96]:
		_boite(n, Vector3(0.4, 0.045, 1.3), Vector3(0, y, 0), bois)
	_boite(n, Vector3(0.48, 0.07, 1.42), Vector3(0.02, 2.02, 0), bois)
	_boite(n, Vector3(0.44, 0.12, 1.34), Vector3(0, 0.06, 0), bois)
	for i in 3:
		_livres(n, 0.02, 0.645 + i * 0.42, -0.6, -0.04, 7 + i)
		_livres(n, 0.02, 0.645 + i * 0.42, 0.04, 0.6, 17 + i)
	for z: float in [-0.315, 0.315]:
		for dz: float in [-0.28, 0.0, 0.28]:
			_boite(n, Vector3(0.015, 1.3, 0.02), Vector3(0.2, 1.3, z + dz), bois)
		_boite(n, Vector3(0.012, 0.42, 0.52), Vector3(0.19, 0.36, z), bois)
		_boule(n, 0.025, Vector3(0.215, 1.2, z * 0.25), _mat_meuble("laiton"))
	_encombre(pos + Vector3(-0.2, 0, -0.68), pos + Vector3(0.24, 2.05, 0.68))


## Cheminée de brique à manteau sombre, avec la lampe et la boîte verte (épisode 34).
func _cheminee(y: float) -> void:
	var brique := _mat("brique", Color8(78, 62, 66), 8, 0.2, Color8(112, 112, 136), 0)
	var manteau := _mat("manteau", Color8(66, 50, 52), 7, 0.2, Color.BLACK, 1, 0.2)
	var n := _noeud(_murs_de("x", 3.56, -5.40).haut)
	n.position = Vector3(3.5, y, -2.95)
	_ecrans.append([n, AABB(Vector3(2.95, y, -3.9), Vector3(0.6, 1.75, 1.9))])
	for z: float in [-0.66, 0.66]:
		_boite(n, Vector3(0.34, 1.12, 0.36), Vector3(-0.17, 0.56, z), brique)
	_boite(n, Vector3(0.34, 0.34, 1.0), Vector3(-0.17, 0.95, 0), brique)
	_boite(n, Vector3(0.05, 0.8, 0.96), Vector3(-0.025, 0.4, 0), _teinte(Color8(38, 26, 26), 0.0))
	_boite(n, Vector3(0.46, 0.08, 1.86), Vector3(-0.21, 1.17, 0), manteau)
	_boite(n, Vector3(0.39, 0.18, 1.74), Vector3(-0.185, 1.04, 0), manteau)
	for z: float in [-0.74, 0.74]:
		_boite(n, Vector3(0.05, 1.05, 0.22), Vector3(-0.355, 0.525, z), manteau)
		_boite(n, Vector3(0.065, 0.1, 0.26), Vector3(-0.36, 0.05, z), manteau)
	_boite(n, Vector3(0.56, 0.035, 1.6), Vector3(-0.26, 0.018, 0), _mat("atre", Color8(122, 112, 110), 8, 0.2, Color8(90, 84, 84), 0))
	for i in 3:
		_cyl(n, 0.055, 0.06, 0.62, Vector3(-0.15 - 0.06 * (i % 2), 0.1 + 0.07 * (i / 2), -0.12 + i * 0.1), _bois("bois_fonce"), Vector3(90, 6 * i, 0))
	# La lampe à pétrole et la boîte verte sur le manteau.
	_cyl(n, 0.07, 0.09, 0.06, Vector3(-0.2, 1.24, -0.45), _mat_meuble("laiton"))
	_boule(n, 0.085, Vector3(-0.2, 1.34, -0.45), _mat_meuble("verre"))
	_cyl(n, 0.035, 0.06, 0.16, Vector3(-0.2, 1.49, -0.45), _teinte(Color8(236, 232, 214), 0.5))
	_boite(n, Vector3(0.18, 0.13, 0.3), Vector3(-0.2, 1.275, 0.42), _teinte(Color8(74, 128, 92), 0.2))
	_boite(n, Vector3(0.19, 0.035, 0.31), Vector3(-0.2, 1.36, 0.42), _teinte(Color8(60, 104, 76), 0.2))
	_cyl(n, 0.11, 0.11, 0.03, Vector3(-0.08, 1.62, 0.0), _bois("bois_fonce"), Vector3(0, 0, 90))
	_cyl(n, 0.09, 0.09, 0.035, Vector3(-0.085, 1.62, 0.0), _teinte(Color8(232, 226, 204)), Vector3(0, 0, 90))
	_encombre(Vector3(3.04, y, -3.85), Vector3(3.5, y + 1.22, -2.05))


func _cadre_ovale(pos: Vector3) -> void:
	var n := _noeud(_murs_de("x", -1.44, -5.46).haut)
	n.position = pos
	n.rotation_degrees.y = 90.0
	_cyl(n, 0.23, 0.23, 0.035, Vector3(0, 0, 0.018), _bois("bois_fonce"), Vector3(90, 0, 0))
	n.scale = Vector3(0.85, 1.2, 1.0)
	_cyl(n, 0.18, 0.18, 0.04, Vector3(0, 0, 0.022), _teinte(Color8(214, 196, 160), 0.0), Vector3(90, 0, 0))
	_boule(n, 0.07, Vector3(0, 0.035, 0.035), _teinte(Color8(150, 104, 80), 0.0), Vector3(1.0, 1.15, 0.2))
	_boule(n, 0.11, Vector3(0, -0.11, 0.032), _teinte(Color8(96, 72, 80), 0.0), Vector3(1.0, 0.7, 0.18))


# --------------------------------------------------------------------------
# Cuisine
# --------------------------------------------------------------------------

func _cuisine() -> void:
	var y := SOL_BAS
	_meuble(_bas, "table_cuisine", Vector3(1.2, y, -8.4), 0.0, Vector3(1.1, 0.98, 0.95), true)
	for c: Array in [[0.7, -9.02, 4.0], [1.72, -8.98, -5.0], [0.68, -7.8, 183.0], [1.76, -7.84, 172.0]]:
		_meuble(_bas, "chaise", Vector3(c[0], y, c[1]), c[2], Vector3(0.95, 0.95, 0.95), true)
	_meuble(_bas, "poele", Vector3(0.65, y, -11.40), 0.0, Vector3(1.0, 0.88, 1.0), true)
	var zinc := _mat_meuble("zinc")
	var tuyau := _noeud(_bas)
	var haut_tuyau := Vector3(1.01, y + 2.45, -11.57)
	_tige(tuyau, Vector3(1.01, y + 0.75, -11.57), haut_tuyau, 0.082, zinc)
	for h: float in [1.05, 1.9]:
		_cyl(tuyau, 0.094, 0.094, 0.05, Vector3(1.01, y + h, -11.57), _mat_meuble("fer"))
	_boule(tuyau, 0.09, haut_tuyau, zinc)
	_tige(tuyau, haut_tuyau, Vector3(1.55, y + 2.45, -11.81), 0.082, zinc)
	_volants.append([tuyau, [Vector3(1.01, y + 1.6, -11.57), Vector3(1.01, y + 2.0, -11.57), haut_tuyau], 1.0])
	_coffre_a_bois(Vector3(1.66, y, -11.48))
	# Le grand conduit gris-bleu à bas pointu (il s'efface avec le mur du fond).
	var fond := _murs_de("z", -11.87, 0.29)
	var conduit := _teinte(Color8(116, 132, 156), 0.25)
	_pave(fond.haut, Vector3(1.375, 1.55, -11.81), Vector3(1.825, PLAF_BAS, -11.46), conduit)
	var pointe := PrismMesh.new()
	pointe.size = Vector3(0.45, 0.2, 0.35)
	_maille(fond.haut, pointe, conduit, Vector3(1.6, 1.45, -11.635), Vector3(0, 0, 180))
	_pave(fond.haut, Vector3(1.355, 1.55, -11.81), Vector3(1.845, 1.59, -11.44), _mat_meuble("fer"))
	_meuble(_bas, "evier", Vector3(-1.00, y, -10.2), 90.0, Vector3(1.1, 1.0, 1.0), true)
	_baquet(Vector3(-0.42, y, -9.28))
	_meuble(_bas, "tonneau_eau", Vector3(-0.92, y, -5.88), 40.0, Vector3(0.95, 0.95, 0.95), true)
	_meuble(_murs_de("x", -1.40, -11.87).haut, "etagere_vaisselle", Vector3(-1.34, y + 1.66, -8.95), 90.0, Vector3(1.0, 0.92, 1.0))
	_meuble(_murs_de("x", -1.40, -11.87).haut, "barre_ustensiles", Vector3(-1.32, y + 1.58, -7.88), 90.0, Vector3(0.82, 1.0, 1.0))
	_petite_table(Vector3(-1.08, y, -8.7), 0.44, 0.72, 0.75, _bas)
	_cyl(_bas, 0.15, 0.11, 0.08, Vector3(-1.08, y + 0.82, -8.7), _mat_meuble("paille"))
	for q: Vector2 in [Vector2(-0.05, 0.02), Vector2(0.04, -0.04), Vector2(0.05, 0.05)]:
		_boule(_bas, 0.05, Vector3(-1.08 + q.x, y + 0.87, -8.7 + q.y), _teinte(Color8(178, 138, 100)))
	_meuble(_bas, "buffet", Vector3(2.93, y, -6.03), -135.0, Vector3(0.62, 0.96, 0.6), false)
	_encombre(Vector3(2.55, y, -6.35), Vector3(3.5, y + 2.1, -5.46))
	var lampe := _meuble(_bas, "lampe_suspendue", Vector3(1.2, PLAF_BAS, -8.4))
	_volants.append([lampe, [Vector3(1.2, 2.15, -8.4), Vector3(1.2, 2.55, -8.4)], 0.55])
	_lampes.append([Vector3(1.2, 2.05, -8.4), 1.9, Color(1.0, 0.70, 0.38), 0.45])
	# Applique ronde près de la table.
	var est := _murs_de("x", 3.56, -11.87)
	_cyl(est.haut, 0.15, 0.15, 0.03, Vector3(3.47, y + 1.75, -8.75), _bois("bois_fonce"), Vector3(0, 0, 90))
	_boule(est.haut, 0.08, Vector3(3.37, y + 1.8, -8.75), _teinte(Color8(246, 222, 160), 0.6))
	_cyl(est.haut, 0.03, 0.05, 0.09, Vector3(3.37, y + 1.7, -8.75), _mat_meuble("laiton"))
	_lampes.append([Vector3(3.3, y + 1.8, -8.75), 1.1, Color(1.0, 0.72, 0.4), 0.35])
	_table_mise(y + 0.79)
	_chat(Vector3(2.45, y, -7.35), 215.0)


func _murs_de(axe: String, c: float, a: float) -> Dictionary:
	for m in _murs:
		if m.axe == axe and is_equal_approx(m.c, c) and is_equal_approx(m.a, a) and m.etage == 0:
			return m
	return _murs[0]


## Le goûter sur la table (épisodes 12, 15 et 21) : légumes, tasses, corbeille de pain, cafetière.
func _table_mise(y: float) -> void:
	var porc := _mat_meuble("porcelaine")
	# Saladier de légumes.
	_cyl(_bas, 0.17, 0.09, 0.09, Vector3(0.85, y + 0.045, -8.42), porc)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 9:
		var q := Vector3(0.85 + r.randf_range(-0.09, 0.09), y + 0.1 + r.randf_range(-0.01, 0.025), -8.42 + r.randf_range(-0.09, 0.09))
		_boule(_bas, r.randf_range(0.035, 0.055), q, _teinte([Color8(120, 168, 70), Color8(92, 142, 60), Color8(150, 186, 80)][i % 3], 0.0),
				Vector3(1.0, 0.7, 1.0))
	# Tomates sur la table.
	for q: Vector2 in [Vector2(1.18, -8.12), Vector2(1.27, -8.2), Vector2(1.3, -8.08), Vector2(1.21, -8.22)]:
		_boule(_bas, 0.048, Vector3(q.x, y + 0.045, q.y), _teinte(Color8(206, 72, 52), 0.35), Vector3(1.0, 0.86, 1.0))
	# Tasses et soucoupes.
	for q: Vector2 in [Vector2(0.62, -8.68), Vector2(1.72, -8.66), Vector2(1.66, -8.12)]:
		_cyl(_bas, 0.085, 0.07, 0.012, Vector3(q.x, y + 0.006, q.y), porc)
		_cyl(_bas, 0.052, 0.038, 0.072, Vector3(q.x, y + 0.048, q.y), porc)
		_cyl(_bas, 0.043, 0.043, 0.004, Vector3(q.x, y + 0.083, q.y), _teinte(Color8(150, 90, 50), 0.3))
		var anse := TorusMesh.new()
		anse.inner_radius = 0.016
		anse.outer_radius = 0.028
		_maille(_bas, anse, porc, Vector3(q.x + 0.06, y + 0.05, q.y), Vector3(90, 0, 0))
	# Corbeille à pain.
	_cyl(_bas, 0.19, 0.14, 0.07, Vector3(1.45, y + 0.035, -8.45), _mat_meuble("paille"))
	for i in 4:
		_boule(_bas, 0.06, Vector3(1.36 + i * 0.06, y + 0.085 + 0.012 * (i % 2), -8.45 + 0.035 * (i % 3 - 1)), _teinte(Color8(196, 130, 66), 0.1),
				Vector3(0.85, 0.7, 1.7), Vector3(0, -25 + i * 14, 0))
	# Cafetière et salière.
	_cyl(_bas, 0.06, 0.1, 0.2, Vector3(1.95, y + 0.1, -8.45), porc)
	_cyl(_bas, 0.03, 0.065, 0.05, Vector3(1.95, y + 0.225, -8.45), porc)
	_boule(_bas, 0.022, Vector3(1.95, y + 0.262, -8.45), porc)
	_tige(_bas, Vector3(1.88, y + 0.08, -8.45), Vector3(1.8, y + 0.2, -8.45), 0.022, porc, 0.012)
	var poignee := TorusMesh.new()
	poignee.inner_radius = 0.04
	poignee.outer_radius = 0.062
	_maille(_bas, poignee, porc, Vector3(2.04, y + 0.11, -8.45), Vector3(90, 0, 0))
	_cyl(_bas, 0.022, 0.028, 0.08, Vector3(1.05, y + 0.04, -8.75), _mat_meuble("verre"))
	_cyl(_bas, 0.024, 0.024, 0.02, Vector3(1.05, y + 0.09, -8.75), _mat_meuble("zinc"))


## Le chat de Polly, roux, assis.
func _chat(pos: Vector3, rot: float) -> void:
	var roux := _teinte(Color8(206, 108, 52), 0.0)
	var clair := _teinte(Color8(236, 190, 140), 0.0)
	var n := _noeud(_bas)
	n.position = pos
	n.rotation_degrees.y = rot
	_boule(n, 0.12, Vector3(0, 0.13, -0.03), roux, Vector3(1.0, 1.15, 1.2), Vector3(-25, 0, 0))
	_boule(n, 0.075, Vector3(0, 0.17, 0.08), clair, Vector3(0.9, 1.15, 0.7))
	_boule(n, 0.085, Vector3(0, 0.31, 0.09), roux, Vector3(1.05, 0.95, 0.95))
	_boule(n, 0.038, Vector3(0, 0.285, 0.16), clair, Vector3(1.2, 0.8, 0.8))
	_boule(n, 0.01, Vector3(0, 0.3, 0.19), _teinte(Color8(190, 90, 90)))
	for sx: float in [-1.0, 1.0]:
		_cyl(n, 0.0, 0.038, 0.08, Vector3(sx * 0.05, 0.39, 0.08), roux, Vector3(0, 0, -sx * 16), 8)
		_boule(n, 0.013, Vector3(sx * 0.033, 0.325, 0.165), _teinte(Color8(60, 50, 30), 0.5))
		_tige(n, Vector3(sx * 0.055, 0.15, 0.08), Vector3(sx * 0.055, 0.0, 0.12), 0.027, roux)
		_boule(n, 0.035, Vector3(sx * 0.055, 0.02, 0.14), clair, Vector3(1.0, 0.6, 1.3))
	var av := Vector3(0, 0.06, -0.13)
	for i in range(1, 8):
		var a := i * 0.42
		var q := Vector3(0.17 * sin(a), 0.035, -0.13 - 0.1 * sin(a * 0.5) + 0.17 * (1.0 - cos(a)) * 0.75)
		_tige(n, av, q, 0.028, roux)
		_boule(n, 0.028, q, roux)
		av = q
	_encombre(pos + Vector3(-0.14, 0, -0.18), pos + Vector3(0.14, 0.45, 0.18))


func _coffre_a_bois(pos: Vector3) -> void:
	var bois := _bois("bois")
	var n := _noeud(_bas)
	n.position = pos
	_boite(n, Vector3(0.66, 0.5, 0.56), Vector3(0, 0.25, 0), bois)
	var coin := PrismMesh.new()
	coin.left_to_right = 0.0
	coin.size = Vector3(0.56, 0.39, 0.66)
	_maille(n, coin, bois, Vector3(0, 0.695, 0), Vector3(0, 90, 0))
	for i in 3:   # le couvercle en planches, à 35°
		var k := (i - 1) * 0.227
		_boite(n, Vector3(0.71, 0.035, 0.218), Vector3(0, 0.715 - k * sin(deg_to_rad(35)), k * cos(deg_to_rad(35))), bois, Vector3(35, 0, 0))
	for x: float in [-0.33, 0.33]:
		_boite(n, Vector3(0.04, 0.5, 0.6), Vector3(x, 0.25, 0), _bois("bois_fonce"))
	for i in 3:
		_cyl(n, 0.05, 0.05, 0.4, Vector3(0.5, 0.05 + 0.08 * (i / 2), -0.1 + i * 0.11 - 0.17 * (i / 2)), _bois("bois_fonce"), Vector3(90, 0, 0))
	_encombre(pos + Vector3(-0.35, 0, -0.32), pos + Vector3(0.35, 0.85, 0.32))


func _baquet(pos: Vector3) -> void:
	var bois := _bois("bois")
	var fer := _mat_meuble("fer")
	_cyl(_bas, 0.3, 0.26, 0.44, pos + Vector3(0, 0.22, 0), bois)
	for h: float in [0.07, 0.36]:
		_cyl(_bas, 0.262 + h * 0.11 + 0.008, 0.262 + h * 0.11 + 0.006, 0.035, pos + Vector3(0, h, 0), fer)
	_cyl(_bas, 0.31, 0.31, 0.045, pos + Vector3(0, 0.46, 0), _bois("bois_fonce"))
	_boite(_bas, Vector3(0.2, 0.035, 0.05), pos + Vector3(0, 0.52, 0), bois, Vector3(0, 30, 0))
	_encombre(pos + Vector3(-0.28, 0, -0.28), pos + Vector3(0.28, 0.5, 0.28))


func _petite_table(pos: Vector3, lx: float, lz: float, h: float, parent: Node3D) -> void:
	var bois := _bois("bois")
	_boite(parent, Vector3(lx, 0.045, lz), pos + Vector3(0, h - 0.022, 0), bois)
	_boite(parent, Vector3(lx - 0.08, 0.1, lz - 0.08), pos + Vector3(0, h - 0.09, 0), _bois("bois_fonce"))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var q := pos + Vector3(sx * (lx * 0.5 - 0.05), 0, sz * (lz * 0.5 - 0.05))
			_tige(parent, q, q + Vector3(0, h - 0.1, 0), 0.022, _bois("bois_fonce"), 0.032)
	_boule(parent, 0.022, pos + Vector3(lx * 0.5 - 0.03, h - 0.09, 0), _mat_meuble("laiton"))
	_encombre(pos + Vector3(-lx * 0.5, 0, -lz * 0.5), pos + Vector3(lx * 0.5, h, lz * 0.5))


# --------------------------------------------------------------------------
# Couloir, chambres
# --------------------------------------------------------------------------

func _couloir() -> void:
	var y := SOL_BAS
	var mur := _murs_de("x", -3.36, -8.02)
	var bois := _bois("bois_fonce")
	_boite(mur.haut, Vector3(0.04, 0.09, 0.95), Vector3(-3.28, y + 1.68, -6.85), bois)
	for i in 4:
		var z := -7.22 + i * 0.25
		_tige(mur.haut, Vector3(-3.27, y + 1.68, z), Vector3(-3.17, y + 1.72, z), 0.016, bois)
		_boule(mur.haut, 0.022, Vector3(-3.17, y + 1.72, z), bois)
	# La lanterne pendue à la deuxième patère.
	var fer := _mat_meuble("fer")
	var l := Vector3(-3.16, y + 1.38, -6.97)
	_tige(mur.haut, l + Vector3(0, 0.34, 0), l + Vector3(0, 0.12, 0), 0.008, fer)
	_cyl(mur.haut, 0.02, 0.085, 0.07, l + Vector3(0, 0.1, 0), fer)
	_cyl(mur.haut, 0.062, 0.062, 0.14, l, _teinte(Color8(244, 214, 140), 0.6))
	_cyl(mur.haut, 0.08, 0.08, 0.035, l + Vector3(0, -0.09, 0), fer)
	for a in 4:
		var q := l + Vector3(cos(a * PI / 2) * 0.068, 0, sin(a * PI / 2) * 0.068)
		_tige(mur.haut, q + Vector3(0, -0.08, 0), q + Vector3(0, 0.08, 0), 0.006, fer)
	_lampes.append([l + Vector3(0.12, 0, 0), 1.2, Color(1.0, 0.72, 0.4), 0.3])
	# Balai, seau et gamelle du chat au pied de l'escalier.
	_tige(_bas, Vector3(-3.06, y + 0.3, -6.16), Vector3(-3.27, y + 1.42, -6.08), 0.018, _bois("bois"))
	_cyl(_bas, 0.04, 0.12, 0.3, Vector3(-3.04, y + 0.17, -6.17), _mat_meuble("paille"), Vector3(0, 0, -11))
	_cyl(_bas, 0.045, 0.045, 0.04, Vector3(-3.065, y + 0.33, -6.16), _teinte(Color8(150, 70, 50)), Vector3(0, 0, -11))
	var zinc := _mat_meuble("zinc")
	_cyl(_bas, 0.15, 0.115, 0.27, Vector3(-3.1, y + 0.135, -6.52), zinc)
	_cyl(_bas, 0.14, 0.14, 0.01, Vector3(-3.1, y + 0.265, -6.52), _teinte(Color8(60, 64, 76), 0.4))
	var anse := TorusMesh.new()
	anse.inner_radius = 0.14
	anse.outer_radius = 0.152
	_maille(_bas, anse, zinc, Vector3(-3.1, y + 0.27, -6.52), Vector3(38, 0, 0))
	_cyl(_bas, 0.1, 0.13, 0.05, Vector3(-1.66, y + 0.025, -6.02), _mat_meuble("faience_bleue"))
	_cyl(_bas, 0.085, 0.085, 0.008, Vector3(-1.66, y + 0.05, -6.02), _teinte(Color8(236, 232, 214)))
	for q: Vector3 in [Vector3(-3.1, y, -6.52), Vector3(-3.05, y, -6.16)]:
		_ombres.append(AABB(q + Vector3(-0.13, 0, -0.13), Vector3(0.26, 0.3, 0.26)))
	_encombre(Vector3(-3.3, y, -6.68), Vector3(-2.93, y + 0.9, -6.05))


func _chambre_polly() -> void:
	var y := SOL_BAS
	_meuble(_bas, "lit_polly", Vector3(0.93, y, -13.16), 0.0, Vector3(0.68, 1.0, 0.85), true)
	_meuble(_bas, "commode", Vector3(3.24, y, -12.95), -90.0, Vector3(0.7, 0.86, 0.8), true)
	_meuble(_bas, "armoire_remedes", Vector3(1.95, y, -13.93))
	_encombre(Vector3(1.6, y, -14.15), Vector3(2.4, y + 2.0, -13.62))
	_bloc(Vector3(2.4, y, -13.75), Vector3(2.74, y + 1.2, -13.56))   # sa porte ouverte
	_meuble(_bas, "escabeau", Vector3(1.85, y, -13.2), 12.0, Vector3(0.9, 0.95, 0.9), true,
			{bois = _mat("m_bois_clair", Color8(170, 120, 62), 7, 0.2, Color.BLACK, 1, 0.12)})
	_meuble(_bas, "tapis", Vector3(2.2, y + 0.001, -12.95), 0.0, Vector3(0.7, 1.0, 0.95), false, {}, false)
	_meuble(_bas, "chaise", Vector3(1.72, y, -12.45), -100.0, Vector3(0.9, 0.9, 0.9), true)
	# Des fleurs jaunes sur l'appui de la fenêtre.
	var fond := _murs_de("z", -14.21, 0.29)
	var p := Vector3(2.9, y + 0.75, -14.08)
	_cyl(fond.haut, 0.035, 0.065, 0.2, p + Vector3(0, 0.1, 0), _mat_meuble("faience_bleue"))
	for i in 21:
		var k := 1.0 - 1.6 * (i + 0.5) / 21.0
		var a := i * 2.39996
		var r := sqrt(maxf(0.0, 1.0 - k * k)) * 0.14
		var q := p + Vector3(cos(a) * r, 0.37 + k * 0.11, sin(a) * r * 0.45)
		_tige(fond.haut, p + Vector3(0, 0.18, 0), q, 0.004, _mat_meuble("feuille"))
		_boule(fond.haut, 0.03, q, _teinte(Color8(236, 196, 62), 0.1), Vector3(1.0, 0.75, 0.8))
		if i % 3 == 0:
			_boule(fond.haut, 0.03, p + Vector3(cos(a) * 0.08, 0.26, sin(a) * 0.04), _mat_meuble("feuille"), Vector3(1.6, 0.35, 0.8),
					Vector3(0, -rad_to_deg(a), 30))
	_cadre_mural(_murs_de("x", 0.29, -14.21), Vector3(0.36, y + 1.75, -12.7), 90.0)
	_lampes.append([Vector3(3.15, y + 1.1, -12.95), 1.0, Color(1.0, 0.74, 0.44), 0.2])


func _cadre_mural(mur: Dictionary, pos: Vector3, rot: float) -> void:
	var n := _noeud(mur.haut)
	n.position = pos
	n.rotation_degrees.y = rot
	_boite(n, Vector3(0.34, 0.42, 0.03), Vector3(0, 0, 0.015), _bois("bois_fonce"))
	_boite(n, Vector3(0.26, 0.34, 0.035), Vector3(0, 0, 0.018), _teinte(Color8(196, 210, 188), 0.0))
	_boule(n, 0.07, Vector3(0, -0.06, 0.036), _teinte(Color8(96, 130, 92), 0.0), Vector3(1.6, 0.8, 0.1))
	_boule(n, 0.035, Vector3(0.04, 0.06, 0.036), _teinte(Color8(236, 214, 130), 0.0), Vector3(1.0, 1.0, 0.1))


func _chambre_tom() -> void:
	var y := SOL_HAUT
	for z: float in [-9.75, -7.95]:
		_meuble(_haut, "lit", Vector3(1.31, y, z), -90.0, Vector3(1.08, 0.93, 0.84), true)
	_petite_table(Vector3(2.05, y, -8.85), 0.42, 0.42, 0.6, _haut)
	_meuble(_haut, "bougeoir", Vector3(2.05, y + 0.6, -8.85))
	_lampes.append([Vector3(2.0, y + 0.95, -8.85), 0.9, Color(1.0, 0.72, 0.4), 0.3])
	_commode_tom(Vector3(1.94, y, -11.4))
	_meuble(_haut, "table_cuisine", Vector3(-0.6, y, -11.42), 0.0, Vector3(0.82, 0.94, 0.75), true)
	_meuble(_haut, "chaise", Vector3(-0.55, y, -10.82), 172.0, Vector3(0.95, 0.95, 0.95), true)
	_meuble(_haut, "bougeoir", Vector3(-1.02, y + 0.752, -11.5))
	# Sur la table : un livre ouvert, l'encrier et la plume.
	_boite(_haut, Vector3(0.2, 0.025, 0.28), Vector3(-0.68, y + 0.766, -11.34), _teinte(Color8(232, 222, 196)), Vector3(0, 14, 0))
	_boite(_haut, Vector3(0.012, 0.03, 0.28), Vector3(-0.68, y + 0.768, -11.34), _mat_meuble("livre_a"), Vector3(0, 14, 0))
	_cyl(_haut, 0.035, 0.045, 0.06, Vector3(-0.3, y + 0.783, -11.5), _mat_meuble("fer"))
	_tige(_haut, Vector3(-0.3, y + 0.8, -11.5), Vector3(-0.22, y + 1.02, -11.54), 0.012, _teinte(Color8(234, 232, 222)), 0.002)
	_meuble(_haut, "table_toilette", Vector3(-1.04, y, -8.9), 90.0, Vector3.ONE, true)
	var fond := _murs_de_haut("z", -11.87, -1.40)
	_meuble(fond.haut, "etagere_livres", Vector3(0.68, y + 1.6, -11.80), 0.0, Vector3(0.93, 0.82, 1.0), false, {}, false)
	_meuble(fond.haut, "tableau_vapeur", Vector3(1.53, y + 1.78, -11.80), 0.0, Vector3(0.66, 0.66, 1.0), false, {}, false)
	_meuble(fond.haut, "cadre_portrait", Vector3(2.07, y + 1.45, -11.80), 0.0, Vector3(0.65, 0.65, 1.0), false, {}, false)
	_meuble(_haut, "armoire", Vector3(2.05, y, -6.25), -90.0, Vector3(0.8, 0.9, 0.55), false)
	_encombre(Vector3(1.65, y, -6.8), Vector3(2.29, y + 2.05, -5.55))
	_bloc(Vector3(1.55, y, -7.3), Vector3(2.29, y + 1.2, -6.8))   # le recoin lit-armoire, juste à sa largeur : il y restait coincé
	_meuble(_haut, "chaise_chapeau", Vector3(0.06, y, -9.95), 82.0, Vector3(0.9, 0.9, 0.9), true)
	var cloison := _murs_de_haut("x", 2.35, -11.87)
	_boite(cloison.haut, Vector3(0.035, 0.08, 0.62), Vector3(2.26, y + 1.75, -7.15), _bois("bois_fonce"))
	for z: float in [-7.35, -6.95]:
		_tige(cloison.haut, Vector3(2.25, y + 1.75, z), Vector3(2.16, y + 1.79, z), 0.016, _bois("bois_fonce"))
	_cyl(cloison.haut, 0.2, 0.2, 0.014, Vector3(2.19, y + 1.77, -7.35), _mat_meuble("paille"), Vector3(0, 0, 76))
	_cyl(cloison.haut, 0.085, 0.105, 0.09, Vector3(2.15, y + 1.78, -7.35), _mat_meuble("paille"), Vector3(0, 0, 76))
	_cyl(cloison.haut, 0.108, 0.108, 0.025, Vector3(2.175, y + 1.774, -7.35), _mat_meuble("habit_a"), Vector3(0, 0, 76))
	_boite(cloison.haut, Vector3(0.04, 0.62, 0.3), Vector3(2.235, y + 1.42, -6.95), _mat_meuble("habit_b"), Vector3(3, 0, 0))
	# Chaussures sous le lit et drap jeté au pied de celui de Sid.
	var cuir := _teinte(Color8(92, 58, 42), 0.25)
	for q: Vector3 in [Vector3(0.22, y, -8.95), Vector3(0.24, y, -8.75)]:
		_boule(_haut, 0.075, q + Vector3(0, 0.045, 0), cuir, Vector3(1.6, 0.65, 0.95))
		_cyl(_haut, 0.05, 0.055, 0.08, q + Vector3(0.06, 0.09, 0), cuir)
	_meuble(_haut, "drap_jete", Vector3(1.31, y, -7.95), -90.0, Vector3(1.08, 0.93, 0.84), false, {}, false)


func _murs_de_haut(axe: String, c: float, a: float) -> Dictionary:
	for m in _murs:
		if m.axe == axe and is_equal_approx(m.c, c) and is_equal_approx(m.a, a) and m.etage == 1:
			return m
	return _murs[0]


## La commode des garçons, à trois tiroirs, avec les souliers dessus.
func _commode_tom(pos: Vector3) -> void:
	var bois := _bois("bois")
	var fonce := _bois("bois_fonce")
	_boite(_haut, Vector3(0.64, 0.7, 0.48), pos + Vector3(0, 0.4, 0), bois)
	_boite(_haut, Vector3(0.7, 0.045, 0.54), pos + Vector3(0, 0.772, 0), fonce)
	for sx: float in [-0.27, 0.27]:
		for sz: float in [-0.19, 0.19]:
			_boite(_haut, Vector3(0.07, 0.06, 0.07), pos + Vector3(sx, 0.03, sz), fonce)
	for i in 3:
		var h := 0.17 + i * 0.22
		_boite(_haut, Vector3(0.56, 0.19, 0.02), pos + Vector3(0, h, 0.245), fonce)
		_boite(_haut, Vector3(0.53, 0.16, 0.025), pos + Vector3(0, h, 0.253), bois)
		for x: float in [-0.14, 0.14]:
			_boule(_haut, 0.022, pos + Vector3(x, h, 0.28), _mat_meuble("laiton"))
	var cuir := _teinte(Color8(96, 60, 44), 0.25)
	for x: float in [-0.11, 0.11]:
		_boule(_haut, 0.07, pos + Vector3(x, 0.838, 0.03), cuir, Vector3(0.95, 0.65, 1.6))
		_cyl(_haut, 0.048, 0.055, 0.08, pos + Vector3(x, 0.875, -0.02), cuir)
	_encombre(pos + Vector3(-0.34, 0, -0.26), pos + Vector3(0.34, 0.8, 0.28))


# --------------------------------------------------------------------------
# La lumière peinte : pièces, meubles, fenêtres et lampes transmis à toutes les matières
# --------------------------------------------------------------------------

func _eclairer() -> void:
	var smin := PackedVector4Array()
	var smax := PackedVector4Array()
	for a in _salles:
		smin.append(Vector4(a.position.x, a.position.y, a.position.z, 0))
		smax.append(Vector4(a.end.x, a.end.y, a.end.z, 0))
	var bmin := PackedVector4Array()
	var bmax := PackedVector4Array()
	for a in _ombres.slice(0, 96):
		bmin.append(Vector4(a.position.x, a.position.y, a.position.z, 0))
		bmax.append(Vector4(a.end.x, a.end.y, a.end.z, 0))
	var fc := PackedVector4Array()
	var fn := PackedVector4Array()
	var fsmin := PackedVector4Array()
	var fsmax := PackedVector4Array()
	for f: Dictionary in _fenetres.slice(0, 24):
		fc.append(Vector4(f.c.x, f.c.y, f.c.z, f.l))
		fn.append(Vector4(f.n.x, f.n.y, f.n.z, f.soleil))
		var s: AABB = f.salle
		fsmin.append(Vector4(s.position.x, s.position.y, s.position.z, 0))
		fsmax.append(Vector4(s.end.x, s.end.y, s.end.z, 0))
	var lp := PackedVector4Array()
	var lc := PackedVector4Array()
	for l: Array in _lampes:
		lp.append(Vector4(l[0].x, l[0].y, l[0].z, l[1]))
		lc.append(Vector4(l[2].r, l[2].g, l[2].b, l[3]))
	if _ombres.size() > 96:
		push_warning("Intérieur : trop d'ombres de contact (%d)" % _ombres.size())
	var reglages := {salles_min = smin, salles_max = smax, nb_salles = smin.size(), boites_min = bmin, boites_max = bmax, nb_boites = bmin.size(),
			fen_c = fc, fen_n = fn, fen_salle_min = fsmin, fen_salle_max = fsmax, nb_fen = fc.size(), lampes = lp, lampes_c = lc, nb_lampes = lp.size()}
	for m: ShaderMaterial in _mats.values():
		for cle: String in reglages:
			m.set_shader_parameter(cle, reglages[cle])
