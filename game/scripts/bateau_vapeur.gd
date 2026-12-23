class_name BateauVapeur
extends Node3D
## Le bateau à vapeur qui descend le fleuve, au bout du chemin.
## Coque sombre, ponts blancs, tambour en demi-cercle, timonerie, une grosse cheminée noire
## qui fume, et la roue à aubes rouge à l'arrière.
## Il glisse lentement le long du fleuve, puis revient (boucle).

## Va-et-vient le long du fleuve, sur l'axe X (mètres).
@export var x_depart := 140.0
@export var x_arrivee := -140.0
@export var vitesse := 2.2

var _roue: Node3D
var _fumees: Array[MeshInstance3D] = []
var _temps := 0.0
var _fumee_sombre: Material
var _fumee_claire: Material

const BLANC := Color(0.96, 0.95, 0.91)
const ROUGE := Color(0.52, 0.20, 0.18)
const NOIR := Color(0.16, 0.13, 0.14)
const TOIT := Color(0.36, 0.30, 0.33)
## Place de la cheminée (repère du bateau, proue vers +X).
const X_CHEMINEE := 3.9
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
	var sombre := Materiaux.decor(Color(0.36, 0.28, 0.29), {force_brume = BRUME})
	var dore := Materiaux.decor(Color(0.80, 0.66, 0.38), {ligne = 0.0, force_brume = BRUME})
	var corps := Node3D.new()
	corps.name = "Corps"
	add_child(corps)
	# Silhouette relevée sur l'image de gameplay (22/12/2026). Proue du côté +X ; le bateau entier est tourné de 180° :
	# vu du chemin, il va vers la gauche, la cheminée devant, la roue et la fumée à droite.
	rotation.y = PI
	# Coque basse et sombre, proue en pointe.
	_boite(corps, Vector3(17.0, 1.5, 4.4), Vector3(-0.6, 0.45, 0), coque)
	var proue := PrismMesh.new()
	proue.size = Vector3(4.4, 3.4, 1.5)
	_mesh(corps, proue, coque, Vector3(9.55, 0.45, 0))
	# Triangle couché à plat, pointe vers l'avant (+X), largeur le long de Z.
	corps.get_child(-1).basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	_boite(corps, Vector3(17.2, 0.14, 4.6), Vector3(-0.6, 1.2, 0), rouge)
	# Pont principal : cabines blanches, coupées par la salle des machines, plus sombre.
	_boite(corps, Vector3(13.6, 1.5, 3.4), Vector3(-1.3, 1.9, 0), sombre)
	for s in [-1.0, 1.0]:
		for c in [[4.3, 3.0], [-6.3, 3.8]]:
			_boite(corps, Vector3(c[1], 1.4, 0.2), Vector3(c[0], 1.95, s * 1.75), blanc)
			for i in 4:
				_boite(corps, Vector3(0.3, 0.7, 0.06), Vector3(c[0] + (i - 1.5) * c[1] * 0.23, 2.05, s * 1.87), vitre)
		# Tambour : grand demi-cercle crème au-dessus du panneau qui porte le nom.
		_boite(corps, Vector3(4.7, 1.35, 0.3), Vector3(-1.8, 1.95, s * 2.32), blanc)
		_boite(corps, Vector3(3.4, 0.28, 0.06), Vector3(-1.8, 2.05, s * 2.49), sombre)
		_cylindre(corps, 1.95, 1.95, 0.3, Vector3(-1.8, 2.6, s * 2.18), sombre, Vector3(90, 0, 0))
		_cylindre(corps, 1.75, 1.75, 0.3, Vector3(-1.8, 2.6, s * 2.24), blanc, Vector3(90, 0, 0))
		_cylindre(corps, 0.5, 0.5, 0.3, Vector3(-1.8, 3.2, s * 2.28), dore, Vector3(90, 0, 0))
	# Pont supérieur ouvert : plancher et toit sombres, poteaux fins, balustrade, petite cabine au milieu.
	_boite(corps, Vector3(16.2, 0.2, 4.7), Vector3(-0.4, 2.72, 0), toit)
	_boite(corps, Vector3(10.0, 1.2, 2.4), Vector3(-1.4, 3.35, 0), blanc)
	for i in 6:
		for s in [-1.0, 1.0]:
			_boite(corps, Vector3(0.5, 0.55, 0.06), Vector3(-5.6 + i * 1.7, 3.45, s * 1.23), vitre)
	for s in [-1.0, 1.0]:
		_boite(corps, Vector3(15.6, 0.1, 0.1), Vector3(-0.4, 3.25, s * 2.2), blanc)
		for i in 10:
			_boite(corps, Vector3(0.14, 1.2, 0.14), Vector3(-7.4 + i * 1.5, 3.35, s * 2.2), blanc)
	_boite(corps, Vector3(14.4, 0.22, 4.7), Vector3(-0.6, 4.0, 0), toit)
	# Timonerie.
	_boite(corps, Vector3(2.0, 1.4, 2.0), Vector3(1.4, 4.8, 0), blanc)
	for s in [-1.0, 1.0]:
		_boite(corps, Vector3(1.5, 0.55, 0.06), Vector3(1.4, 5.1, s * 1.02), vitre)
	_boite(corps, Vector3(2.7, 0.35, 2.7), Vector3(1.4, 5.65, 0), toit)
	_boite(corps, Vector3(1.6, 0.3, 1.6), Vector3(1.4, 5.95, 0), toit)
	# Une grosse cheminée noire, deux mâts, le mât de charge à l'avant et le drapeau à l'arrière.
	_cylindre(corps, 0.58, 0.58, 4.4, Vector3(X_CHEMINEE, 6.1, 0), noir)
	_cylindre(corps, 0.68, 0.62, 0.3, Vector3(X_CHEMINEE, 8.25, 0), noir)
	_cylindre(corps, 0.13, 0.16, 3.0, Vector3(-2.1, 5.4, 0), noir)
	_cylindre(corps, 0.13, 0.17, 5.8, Vector3(7.8, 4.0, 0), noir)
	_boite(corps, Vector3(3.9, 0.18, 0.18), Vector3(8.95, 3.75, 0), noir, Vector3(0, 0, 53))
	_boite(corps, Vector3(0.07, 4.0, 0.07), Vector3(10.4, 3.3, 0), noir, Vector3(0, 0, 10))
	_boite(corps, Vector3(0.12, 3.2, 0.12), Vector3(-7.7, 4.3, 0), noir)
	_boite(corps, Vector3(1.3, 0.75, 0.06), Vector3(-8.4, 5.5, 0), rouge)
	_boite(corps, Vector3(1.3, 0.2, 0.09), Vector3(-8.4, 5.5, 0), blanc)
	# Grande roue à aubes à l'arrière.
	_roue = Node3D.new()
	_roue.position = Vector3(-9.8, 1.3, 0)
	corps.add_child(_roue)
	_cylindre(_roue, 1.35, 1.35, 3.6, Vector3.ZERO, rouge, Vector3(90, 0, 0))
	for i in 8:
		var a := TAU * i / 8.0
		_boite(_roue, Vector3(0.15, 1.0, 3.7), Vector3(cos(a), sin(a), 0) * 1.15, rouge, Vector3(0, 0, rad_to_deg(a) + 90))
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
	position.x -= vitesse * delta
	if position.x < x_arrivee:
		position.x = x_depart
	_roue.rotation.z -= delta * 1.6
	# Chaque bouffée monte en dérivant vers l'arrière (le bateau avance).
	for i in _fumees.size():
		var f := _fumees[i]
		var k := fmod(_temps * 0.09 + i / float(_fumees.size()), 1.0)
		var cote := -0.9 if i % 2 == 0 else 0.9
		f.position = Vector3(X_CHEMINEE - k * k * 13.0, 8.6 + sqrt(k) * 4.6 + sin(k * 9.0 + i) * 0.25, cote * 0.2 + sin(i * 1.7) * k * 0.8)
		f.scale = Vector3.ONE * (0.45 + k * 1.15) * (1.0 - smoothstep(0.85, 1.0, k))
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
