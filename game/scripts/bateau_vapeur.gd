class_name BateauVapeur
extends Node3D
## Le bateau à vapeur qui descend le fleuve, au bout du chemin.
## Coque blanche, deux ponts à balustrades, timonerie, deux hautes cheminées noires
## qui fument, et la grande roue à aubes rouge à l'arrière.
## Il glisse lentement le long du fleuve, puis revient (boucle).

## Va-et-vient le long du fleuve, sur l'axe X (mètres).
@export var x_depart := -140.0
@export var x_arrivee := 140.0
@export var vitesse := 2.2

var _roue: Node3D
var _fumees: Array[MeshInstance3D] = []
var _temps := 0.0
var _fumee_sombre: Material
var _fumee_claire: Material

const BLANC := Color(0.96, 0.95, 0.91)
const ROUGE := Color(0.70, 0.22, 0.16)
const NOIR := Color(0.16, 0.13, 0.14)
const TOIT := Color(0.55, 0.40, 0.36)
const FUMEE := Color(0.27, 0.26, 0.29)
const COQUE := Color(0.21, 0.17, 0.17)   # coque sombre, ponts blancs (image de gameplay)
## Peu de brume : on doit bien reconnaître le bateau, même loin.
const BRUME := 0.1


func _ready() -> void:
	var blanc := Materiaux.decor(BLANC, {motif = 1, pas_motif = 0.25, force_motif = 0.15, force_brume = BRUME,
		teinte_ombre = Color(0.86, 0.83, 0.84)})
	var coque := Materiaux.decor(COQUE, {force_brume = BRUME})
	var rouge := Materiaux.decor(ROUGE, {force_brume = BRUME})
	var noir := Materiaux.decor(NOIR, {force_brume = BRUME})
	var toit := Materiaux.decor(TOIT, {force_brume = BRUME})
	var vitre := Materiaux.decor(Color(0.25, 0.25, 0.35), {ligne = 0.0, force_brume = BRUME})
	var corps := Node3D.new()
	corps.name = "Corps"
	add_child(corps)
	# Le bateau avance vers +X (sa proue est du côté +X).
	# Coque basse avec une proue en pointe.
	_boite(corps, Vector3(16, 1.2, 4.2), Vector3(0, 0.4, 0), coque)
	var proue := PrismMesh.new()
	proue.size = Vector3(4.2, 3.0, 1.2)
	_mesh(corps, proue, coque, Vector3(9.5, 0.4, 0))
	# Triangle couché à plat, pointe vers l'avant (+X), largeur le long de Z.
	corps.get_child(-1).basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	_boite(corps, Vector3(16.2, 0.18, 4.3), Vector3(0, 1.05, 0), rouge)
	# Premier pont (salle des machines) et ses fenêtres.
	_boite(corps, Vector3(13, 2.0, 3.6), Vector3(-0.5, 2.1, 0), blanc)
	for i in 9:
		for s in [-1.0, 1.0]:
			_boite(corps, Vector3(0.6, 0.7, 0.05), Vector3(-6.0 + i * 1.4, 2.3, s * 1.81), vitre)
	_boite(corps, Vector3(15, 0.15, 4.6), Vector3(0, 3.15, 0), blanc)
	# Deuxième pont (cabines) avec balustrade.
	_boite(corps, Vector3(11, 1.6, 3.2), Vector3(-1.0, 4.0, 0), blanc)
	for i in 8:
		for s in [-1.0, 1.0]:
			_boite(corps, Vector3(0.5, 0.6, 0.05), Vector3(-5.5 + i * 1.4, 4.1, s * 1.61), vitre)
	for s in [-1.0, 1.0]:
		_boite(corps, Vector3(15, 0.08, 0.06), Vector3(0, 3.85, s * 2.25), blanc)
		_boite(corps, Vector3(15, 0.6, 0.03), Vector3(0, 3.5, s * 2.25), blanc)
	_boite(corps, Vector3(12, 0.15, 3.8), Vector3(-1.0, 4.85, 0), toit)
	# Timonerie (cabine de pilotage) sur le toit.
	_boite(corps, Vector3(2.0, 1.4, 2.0), Vector3(1.5, 5.6, 0), blanc)
	_boite(corps, Vector3(2.4, 0.15, 2.4), Vector3(1.5, 6.35, 0), toit)
	for s in [-1.0, 1.0]:
		_boite(corps, Vector3(1.2, 0.5, 0.05), Vector3(1.5, 5.8, s * 1.01), vitre)
	# Deux hautes cheminées noires, côte à côte, avec leur couronne.
	for s in [-1.0, 1.0]:
		_cylindre(corps, 0.35, 0.35, 6.5, Vector3(4.6, 7.6, s * 0.9), noir)
		_cylindre(corps, 0.55, 0.38, 0.5, Vector3(4.6, 11.0, s * 0.9), noir)
	# Grande roue à aubes à l'arrière.
	_roue = Node3D.new()
	_roue.position = Vector3(-9.2, 1.6, 0)
	corps.add_child(_roue)
	_cylindre(_roue, 2.0, 2.0, 3.6, Vector3.ZERO, rouge, Vector3(90, 0, 0))
	for i in 8:
		var a := TAU * i / 8.0
		_boite(_roue, Vector3(0.15, 2.3, 3.7), Vector3(cos(a), sin(a), 0) * 1.4, rouge, Vector3(0, 0, rad_to_deg(a) + 90))
	_boite(corps, Vector3(1.0, 2.6, 4.0), Vector3(-9.0, 3.1, 0), blanc)  # carter au-dessus de la roue
	Fusion.fusionner(corps, false)
	Fusion.fusionner(_roue, false)
	# Fumée : des petites bouffées qui montent, s'étirent vers l'arrière et s'éclaircissent.
	_fumee_sombre = Materiaux.decor(FUMEE, {ligne = 0.0, force_pinceau = 0.15, douceur = 0.25, seuil = -0.2,
		teinte_ombre = Color(0.80, 0.80, 0.86), force_brume = 0.1})
	_fumee_claire = Materiaux.decor(Color(0.60, 0.60, 0.64), {ligne = 0.0, force_pinceau = 0.15, douceur = 0.25, seuil = -0.2,
		teinte_ombre = Color(0.85, 0.85, 0.90), force_brume = 0.2})
	for i in 34:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.8
		sp.height = 1.6
		sp.radial_segments = 12
		sp.rings = 6
		mi.mesh = sp
		mi.material_override = _fumee_sombre
		add_child(mi)
		_fumees.append(mi)


func _process(delta: float) -> void:
	_temps += delta
	position.x += vitesse * delta
	if position.x > x_arrivee:
		position.x = x_depart
	_roue.rotation.z -= delta * 1.6
	# Chaque bouffée monte en dérivant vers l'arrière (le bateau avance).
	for i in _fumees.size():
		var f := _fumees[i]
		var k := fmod(_temps * 0.09 + i / float(_fumees.size()), 1.0)
		var cote := -0.9 if i % 2 == 0 else 0.9
		f.position = Vector3(4.6 - k * k * 15.0, 11.7 + sqrt(k) * 6.5 + sin(k * 9.0 + i) * 0.25, cote * (1.0 - k) + sin(i * 1.7) * k * 0.8)
		f.scale = Vector3.ONE * (0.45 + k * 1.6) * (1.0 - smoothstep(0.85, 1.0, k))
		f.material_override = _fumee_sombre if k < 0.45 else _fumee_claire


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)


func _boite(parent: Node3D, taille: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = taille
	_mesh(parent, b, mat, pos, rot)


func _cylindre(parent: Node3D, rh: float, rb: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	var c := CylinderMesh.new()
	c.top_radius = rh
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 16
	c.rings = 1
	_mesh(parent, c, mat, pos, rot)
