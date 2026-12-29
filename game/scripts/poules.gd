class_name Poules
extends Node3D
## Quelques poules qui picorent près d'un poulailler. Ajoutées par jeu.gd, hors de CourPolly :
## la fusion des décors les figerait. Elles s'écartent quand Tom court vers elles.

const RAYON := 2.6
var tom: Node3D
var _betes: Array = []
var _rng := RandomNumberGenerator.new()


func _init(centre := Vector3.ZERO, nombre := 6, joueur: Node3D = null) -> void:
	name = "Poules"
	position = centre
	tom = joueur
	_rng.seed = 31
	var mats := Village.mats_accessoires()
	for i in nombre:
		var n := Node3D.new()
		n.position = Vector3(_rng.randf_range(-RAYON, RAYON), 0, _rng.randf_range(-RAYON, RAYON))
		n.rotation.y = _rng.randf() * TAU
		add_child(n)
		var modele: Node3D = (load("res://modeles/accessoires/poule_%s.glb" % ("rousse" if i % 3 else "blanche")) as PackedScene).instantiate()
		for q in modele.find_children("*", "MeshInstance3D", true, false):
			var mi := MeshInstance3D.new()
			mi.mesh = q.mesh
			mi.material_override = mats.get(String(q.name).get_slice(".", 0))
			mi.visibility_range_end = 32.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(mi)
		modele.free()
		_betes.append({n = n, but = n.position, attente = _rng.randf_range(0.5, 4.0), phase = _rng.randf() * TAU})


func _process(dt: float) -> void:
	if tom == null or tom.global_position.distance_squared_to(global_position) > 1600.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	var ici := to_local(tom.global_position)
	for b: Dictionary in _betes:
		var n: Node3D = b.n
		var fuite := Vector3(n.position.x - ici.x, 0, n.position.z - ici.z)
		var presse := fuite.length() < 1.3
		if presse:
			b.but = (n.position + (fuite.normalized() if fuite.length() > 0.01 else Vector3.RIGHT) * 1.2).limit_length(RAYON + 1.2)
			b.attente = 0.0
		var vers: Vector3 = b.but - n.position
		if vers.length() > 0.06 and b.attente <= 0.0:
			n.position += vers.normalized() * minf(vers.length(), (2.0 if presse else 0.38) * dt)
			n.rotation.y = lerp_angle(n.rotation.y, atan2(vers.x, vers.z), minf(1.0, 8.0 * dt))
			n.rotation.x = 0.0
			n.rotation.z = sin(t * (22.0 if presse else 9.0) + b.phase) * 0.07
		else:
			if b.attente <= 0.0:
				b.attente = _rng.randf_range(2.0, 6.0)
			b.attente -= dt
			n.rotation.z = 0.0
			n.rotation.x = 0.95 * smoothstep(0.55, 0.9, sin(t * 5.0 + b.phase) * sin(t * 0.7 + b.phase))   # elle picore
			if b.attente <= 0.0:
				b.but = Vector3(_rng.randf_range(-RAYON, RAYON), 0, _rng.randf_range(-RAYON, RAYON))
