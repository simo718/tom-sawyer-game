class_name OutilsMain
extends Node3D
## Ce que Tom tient pendant une action : pinceau (peindre), lance-pierre (tirer), canne (pêcher).
## tom.gd appelle montrer() à chaque image ; l'outil suit les mains du squelette, orienté d'après le bras et le corps
## (plus sûr que les axes des os, qui changent d'un squelette à l'autre).
## Les fabriques (pinceau(), caisse_et_seau()...) servent aussi à Ben et à la palissade.

const BLANC := Color(0.96, 0.96, 0.93)
const BOIS_MANCHE := Color(0.66, 0.44, 0.24)

var squelette: Skeleton3D
var anim: AnimationPlayer
## Le modèle de Tom : il regarde vers -Z.
var modele: Node3D
var outil := ""
## Canne : point du monde où va le fil (null = il pend), et force avec laquelle ça tire (0 à 1).
var fil_vers = null
var tension := 0.0

var _os := {}
var _objets := {}
var _fil: MeshInstance3D
var _mat_fil: StandardMaterial3D

const LONGUEUR_CANNE := 2.5
const FOURCHE := 0.075  # demi-écart des branches du lance-pierre


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	process_priority = 100  # après l'animation : la main est déjà à sa place
	for i in squelette.get_bone_count():
		for nom in ["RightHand", "RightHandIndex1", "RightForeArm", "LeftHand", "LeftHandIndex1"]:
			if squelette.get_bone_name(i).ends_with(nom):
				_os[nom] = i
	_objets = {pinceau = pinceau(), lance_pierre = lance_pierre(), canne = canne()}
	for o: Node3D in _objets.values():
		o.visible = false
		add_child(o)
	_fil = MeshInstance3D.new()
	_fil.mesh = ImmediateMesh.new()
	_fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fil.visible = false
	_mat_fil = StandardMaterial3D.new()
	_mat_fil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_fil.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(_fil)


func montrer(nom: String) -> void:
	if nom == outil:
		return
	outil = nom
	for cle in _objets:
		_objets[cle].visible = cle == nom
	_fil.visible = nom == "canne" or nom == "lance_pierre"
	if nom != "":
		_placer()


## Bout de la canne (là où part le fil).
func bout_canne() -> Vector3:
	return _objets.canne.global_transform * Vector3(0, LONGUEUR_CANNE - 0.35, 0)


func _process(_delta: float) -> void:
	if outil != "":
		_placer()


func _point(nom: String) -> Vector3:
	return squelette.global_transform * squelette.get_bone_global_pose(_os[nom]).origin


func _paume(cote: String) -> Vector3:
	return _point(cote + "Hand").lerp(_point(cote + "HandIndex1"), 0.85)


static func _base(y: Vector3, z_voulu: Vector3) -> Basis:
	var x := y.cross(z_voulu).normalized()
	return Basis(x, y, x.cross(y))


func _placer() -> void:
	var avant := -modele.global_basis.z.slide(Vector3.UP).normalized()
	var droite := avant.cross(Vector3.UP)
	match outil:
		"pinceau":
			var main := (_point("RightHandIndex1") - _point("RightHand")).normalized()
			_objets.pinceau.global_transform = Transform3D(_base((avant + Vector3.UP * (0.25 - main.y * 0.5)).normalized(), Vector3.UP), _paume("Right"))
		"lance_pierre":
			var o: Node3D = _objets.lance_pierre
			o.global_transform = Transform3D(_base((Vector3.UP + avant * 0.12).normalized(), -avant), _paume("Left"))
			# L'élastique : tendu jusqu'à la main droite, puis relâché.
			var g := o.global_transform * Vector3(-FOURCHE, 0.21, 0)
			var d := o.global_transform * Vector3(FOURCHE, 0.21, 0)
			var tendu := anim.current_animation == "tirer" and anim.current_animation_position < 0.73
			var poche := _paume("Right") if tendu else (g + d) * 0.5 - avant * 0.03 + Vector3.DOWN * 0.07
			_tracer([[g, poche], [d, poche]], 0.011, Color(0.30, 0.17, 0.12))
		"canne":
			var bras := (_point("RightHand") - _point("RightForeArm")).normalized()
			var dir := bras.rotated(droite, deg_to_rad((24.0 if anim.current_animation == "pecher_attendre" else 34.0) - 14.0 * tension)).rotated(Vector3.UP, -0.38)
			_objets.canne.global_transform = Transform3D(_base(dir, Vector3.UP if absf(dir.y) < 0.95 else -avant), _paume("Right"))
			var bout := bout_canne()
			var fin: Vector3 = fil_vers if fil_vers is Vector3 else bout + Vector3.DOWN * 0.9
			# Le fil pend un peu entre la canne et le bouchon ; tendu quand ça mord.
			var points := []
			var creux := bout.distance_to(fin) * 0.10 * (1.0 - tension) if fil_vers is Vector3 else 0.0
			for i in 11:
				var t := i / 10.0
				points.append(bout.lerp(fin, t) + Vector3.DOWN * creux * 4.0 * t * (1.0 - t))
			_tracer([points], 0.009, Color(0.93, 0.93, 0.90))


## Lignes fines tournées vers la caméra.
func _tracer(lignes: Array, largeur: float, couleur: Color) -> void:
	var im: ImmediateMesh = _fil.mesh
	im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_mat_fil.albedo_color = couleur
	for points: Array in lignes:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat_fil)
		for i in points.size():
			var sens: Vector3 = points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
			var vers_cam: Vector3 = cam.global_position - points[i]
			# Jamais plus fin qu'un pixel et demi à l'écran, sinon le fil clignote.
			var cote := sens.cross(vers_cam).normalized() * maxf(largeur, vers_cam.length() * 0.0016) * 0.5
			im.surface_add_vertex(points[i] + cote)
			im.surface_add_vertex(points[i] - cote)
		im.surface_end()


# --------------------------------------------------------------------------
# Fabriques
# --------------------------------------------------------------------------

static func _piece(parent: Node3D, forme: Mesh, couleur: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, ligne := 0.006) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = forme
	mi.material_override = Materiaux.personnage(couleur, ligne)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _baton(r_haut: float, r_bas: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_haut
	c.bottom_radius = r_bas
	c.height = h
	c.radial_segments = 10
	c.rings = 1
	return c


static func _bloc(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


## Large brosse plate à badigeon (épisode 1). Le manche passe dans la main, les poils vers +Y.
static func pinceau() -> Node3D:
	var n := Node3D.new()
	_piece(n, _baton(0.017, 0.021, 0.26), BOIS_MANCHE, Vector3(0, 0.02, 0))
	_piece(n, _bloc(0.17, 0.055, 0.045), Color(0.42, 0.30, 0.22), Vector3(0, 0.165, 0))
	_piece(n, _bloc(0.16, 0.12, 0.036), BLANC, Vector3(0, 0.25, 0))
	return n


static func lance_pierre() -> Node3D:
	var n := Node3D.new()
	var bois := Color(0.55, 0.37, 0.22)
	_piece(n, _baton(0.019, 0.017, 0.20), bois, Vector3(0, 0.0, 0))
	for s in [-1.0, 1.0]:
		_piece(n, _baton(0.012, 0.016, 0.145), bois, Vector3(s * FOURCHE * 0.55, 0.155, 0), Vector3(0, 0, -s * 31.0))
	return n


## Canne en bambou, le talon derrière la main.
static func canne() -> Node3D:
	var n := Node3D.new()
	_piece(n, _baton(0.006, 0.019, LONGUEUR_CANNE), Color(0.80, 0.64, 0.34), Vector3(0, LONGUEUR_CANNE * 0.5 - 0.35, 0), Vector3.ZERO, 0.004)
	for i in 5:
		var y := -0.1 + i * 0.42
		_piece(n, _baton(0.0185 - i * 0.002, 0.0185 - i * 0.002, 0.018), Color(0.58, 0.42, 0.20), Vector3(0, y, 0), Vector3.ZERO, 0.0)
	return n


## Le seau de badigeon qui déborde, posé sur sa caisse (références : lieux/palissade).
static func caisse_et_seau() -> Node3D:
	var n := Node3D.new()
	var bois := Color(0.50, 0.40, 0.34)
	var sombre := Color(0.38, 0.29, 0.25)
	_piece(n, _bloc(0.52, 0.34, 0.40), sombre, Vector3(0, 0.18, 0))
	for z in [-0.205, 0.205]:
		for y in [0.045, 0.315]:
			_piece(n, _bloc(0.56, 0.07, 0.02), bois, Vector3(0, y, z))
		for x in [-0.245, 0.245]:
			_piece(n, _bloc(0.06, 0.22, 0.02), bois, Vector3(x, 0.18, z))
		_piece(n, _bloc(0.50, 0.055, 0.018), bois, Vector3(0, 0.18, z), Vector3(0, 0, 25))
	for x in [-0.265, 0.265]:
		for y in [0.045, 0.18, 0.315]:
			_piece(n, _bloc(0.02, 0.07, 0.40), bois, Vector3(x, y, 0))
	var y0 := 0.36
	_piece(n, _baton(0.135, 0.105, 0.25), Color(0.36, 0.46, 0.58), Vector3(0, y0 + 0.125, 0))
	_piece(n, _baton(0.142, 0.142, 0.03), BLANC, Vector3(0, y0 + 0.25, 0))
	# Coulures, de longueurs différentes.
	var longueurs := [0.17, 0.06, 0.11, 0.20, 0.05, 0.13, 0.09, 0.18, 0.07]
	for i in longueurs.size():
		var a := TAU * i / longueurs.size()
		var h: float = longueurs[i]
		var goutte := CapsuleMesh.new()  # langue arrondie
		goutte.radius = 0.019 + 0.007 * (i % 3)
		goutte.height = maxf(h, goutte.radius * 2.0)
		goutte.radial_segments = 10
		goutte.rings = 3
		_piece(n, goutte, BLANC, Vector3(cos(a) * (0.137 - h * 0.05), y0 + 0.25 - h * 0.5, sin(a) * (0.137 - h * 0.05)), Vector3.ZERO, 0.003)
	return n
