class_name Caillou
extends MeshInstance3D
## Le caillou tiré au lance-pierre : il vole, retombe, rebondit une fois et disparaît.

var vitesse := Vector3.ZERO
var _vie := 3.0
var _rebonds := 0


func _ready() -> void:
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.09
	s.radial_segments = 8
	s.rings = 4
	mesh = s
	material_override = Materiaux.personnage(Color(0.55, 0.52, 0.55), 0.01)


func _physics_process(delta: float) -> void:
	_vie -= delta
	if _vie <= 0.0:
		queue_free()
		return
	vitesse.y -= 9.8 * delta
	var depart := global_position
	var arrivee := depart + vitesse * delta
	var requete := PhysicsRayQueryParameters3D.create(depart, arrivee, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(requete)
	if r.is_empty():
		global_position = arrivee
		return
	# Choc : rebondit (en perdant de la force) contre le sol, une palissade, un arbre...
	global_position = r.position + r.normal * 0.05
	vitesse = vitesse.bounce(r.normal) * 0.35
	if _rebonds == 0:
		get_tree().call_group("touchables", "toucher", r.collider, -vitesse)
	var sons := get_tree().get_first_node_in_group("sons")
	if sons and _rebonds == 0:
		sons.jouer("impact", global_position, -4.0)
	_rebonds += 1
	if _rebonds > 2:
		queue_free()
