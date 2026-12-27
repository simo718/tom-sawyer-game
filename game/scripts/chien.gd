class_name Chien
extends CharacterBody3D
## Le petit chien blanc à poils longs qui trottine à côté de Tom.
## Formes simples (boules de poils), aplat blanc et trait d'encre, comme les personnages.

const POIL := Color(0.97, 0.96, 0.93)
const POIL_OMBRE := Color(0.88, 0.87, 0.86)

var guide: Node3D
var place := Vector3(1.0, 0, 0.1)

var _modele: Node3D
var _anim: AnimationPlayer   # chien fait par IA, animé dans Blender (sinon null : formes simples)
var _pattes: Array[Node3D] = []
var _queue: Node3D
var _tete: Node3D
var _ombre: MeshInstance3D
var _phase := 0.0
var _temps := 0.0
var _perdu := 0.0


## Photos de comparaison (--pose-image) : animation imposée et regard vers la caméra.
var animation_forcee := ""
var face_camera := false


func _ready() -> void:
	floor_snap_length = 0.6  # colle au sol dans les descentes (collines)
	collision_layer = 4
	collision_mask = 1 | 8  # 8 : bords du quai
	var forme := CapsuleShape3D.new()
	forme.radius = 0.18
	forme.height = 0.5
	var cs := CollisionShape3D.new()
	cs.shape = forme
	cs.position.y = 0.25
	add_child(cs)
	_construire()
	_ombre = ModelePersonnage.creer_ombre(self, 0.7)


func _physics_process(delta: float) -> void:
	_temps += delta
	# Coincé (arbre, palissade) ou semé : il réapparaît derrière son guide plutôt que de rester bloqué au loin.
	if guide:
		var loin := global_position.distance_to(guide.global_position)
		_perdu = _perdu + delta if loin > 7.0 else 0.0
		if _perdu > 2.5 or loin > 25.0:
			_perdu = 0.0
			global_position = guide.global_position - guide.direction_regard() * 2.0 + Vector3.UP * 0.1
			velocity = Vector3.ZERO
	var vise := Vector3.ZERO
	if guide:
		var avant: Vector3 = guide.direction_regard()
		var droite := avant.cross(Vector3.UP)
		var but: Vector3 = guide.global_position + droite * place.x - avant * place.z
		var d := (but - global_position).slide(Vector3.UP)
		if d.length() > 0.3:
			vise = d.normalized() * clampf(d.length() * 2.6, 0.0, 6.5)
	var horiz := Vector3(velocity.x, 0, velocity.z).move_toward(vise, 20.0 * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - 12.0 * delta
	move_and_slide()

	var v := horiz.length()
	if v > 0.2:
		_modele.rotation.y = lerp_angle(_modele.rotation.y, atan2(-horiz.x, -horiz.z), 1.0 - exp(-10.0 * delta))
		if _anim == null:
			_phase += delta * (7.0 + v * 2.5)
	elif face_camera:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var vers_cam := cam.global_position - global_position
			_modele.rotation.y = lerp_angle(_modele.rotation.y, atan2(-vers_cam.x, -vers_cam.z), 1.0 - exp(-4.0 * delta))
	elif guide:
		# À l'arrêt, il se retourne vers Tom (et donc vers nous), comme sur l'image de gameplay.
		var vers_tom := guide.global_position - global_position
		_modele.rotation.y = lerp_angle(_modele.rotation.y, atan2(-vers_tom.x, -vers_tom.z), 1.0 - exp(-4.0 * delta))
	if _anim:
		_choisir_animation(v)
		ModelePersonnage.placer_ombre(self, _ombre)
		return
	var amp := clampf(v / 2.0, 0.0, 1.0) * 0.6
	# Trot : pattes en diagonale (avant gauche avec arrière droite).
	for i in 4:
		var s := 1.0 if i == 0 or i == 3 else -1.0
		_pattes[i].rotation.x = sin(_phase) * amp * s
	_modele.position.y = absf(sin(_phase)) * 0.03 * amp
	# La queue remue toujours, plus vite quand il est content de courir.
	_queue.rotation.y = sin(_temps * (9.0 + v * 3.0)) * 0.5
	_tete.rotation.x = sin(_phase * 2.0) * 0.05 * amp
	ModelePersonnage.placer_ombre(self, _ombre)


const MODELE_BLENDER := "res://modeles/chien.glb"
## Chien fait par IA (Hunyuan3D), squelette et animations faits dans Blender (outils/blender/animer_chien.py).
const MODELE_IA := "res://modeles/chien_ia.glb"
## Taille du chien (le fichier fait 0,8 m, queue et touffe de la tête comprises).
const ECHELLE_IA := 0.85
## Vitesses (m/s) auxquelles « trotter » et « courir » ont été faits, à l'échelle du jeu.
const VITESSE_TROT := 0.8
const VITESSE_COURSE := 2.1
const FONDU := 0.2


func _choisir_animation(v: float) -> void:
	var nom := "attendre"
	var allure := 1.0
	if animation_forcee != "":
		if _anim.current_animation != animation_forcee:
			_anim.play(animation_forcee, FONDU)
			_anim.speed_scale = 1.0
		return
	if v > 1.6:
		nom = "courir"
		allure = clampf(v / VITESSE_COURSE, 0.7, 2.6)
	elif v > 0.2:
		nom = "trotter"
		allure = clampf(v / VITESSE_TROT, 0.6, 2.0)
	_anim.speed_scale = allure
	if _anim.current_animation != nom:
		_anim.play(nom, FONDU)


func _construire() -> void:
	if ResourceLoader.exists(MODELE_IA):
		var p := ModelePersonnage.charger_anime(self, MODELE_IA, ECHELLE_IA, 0.018)
		_modele = p.modele
		_anim = p.anim
		if p.maillage.material_override is ShaderMaterial:
			# Poil blanc : ombre gris-bleu très claire (la teinte des autres personnages le rosissait).
			p.maillage.material_override.set_shader_parameter("teinte_ombre", Color(0.86, 0.88, 0.94))
		return
	# Le modèle sculpté avec Blender (outils/blender/chien.py), s'il existe.
	if ResourceLoader.exists(MODELE_BLENDER):
		var p := ModelePersonnage.charger(self, MODELE_BLENDER, true,
			["corps", "tete", "queue", "patte_ag", "patte_ad", "patte_pg", "patte_pd"])
		_modele = p.modele
		_tete = p.tete
		_queue = p.queue
		_pattes.assign([p.patte_ag, p.patte_ad, p.patte_pg, p.patte_pd])
		_ajouter_poils()
		return
	var poil := Materiaux.personnage(POIL)
	var poil2 := Materiaux.personnage(POIL_OMBRE)
	var noir := Materiaux.personnage(Color(0.08, 0.05, 0.05), 0.0)
	var rose := Materiaux.personnage(Color(0.93, 0.45, 0.5), 0.006)
	_modele = Node3D.new()
	_modele.name = "Modele"
	add_child(_modele)
	# Corps : une grosse boule allongée + touffes de poils.
	_f(_modele, _sph(0.2), poil, Vector3(0, 0.34, 0), Vector3(1, 0.95, 1.45))
	for p in [Vector3(-0.13, 0.3, -0.1), Vector3(0.13, 0.3, -0.1), Vector3(-0.13, 0.3, 0.14),
			Vector3(0.13, 0.3, 0.14), Vector3(0, 0.46, 0.05), Vector3(0, 0.26, 0.22)]:
		_f(_modele, _sph(0.11), poil, p)
	# Pattes (pivot en haut).
	for p in [Vector3(-0.1, 0.25, -0.16), Vector3(0.1, 0.25, -0.16), Vector3(-0.1, 0.25, 0.17), Vector3(0.1, 0.25, 0.17)]:
		var pivot := Node3D.new()
		pivot.position = p
		_modele.add_child(pivot)
		_f(pivot, _sph(0.065), poil, Vector3(0, -0.12, 0), Vector3(1, 1.9, 1))
		_f(pivot, _sph(0.05), poil2, Vector3(0, -0.23, -0.02), Vector3(1, 0.7, 1.3))
		_pattes.append(pivot)
	# Tête : boule poilue, museau, truffe noire, yeux, oreilles tombantes, langue.
	_tete = Node3D.new()
	_tete.position = Vector3(0, 0.52, -0.27)
	_modele.add_child(_tete)
	_f(_tete, _sph(0.15), poil, Vector3.ZERO)
	_f(_tete, _sph(0.09), poil, Vector3(0, 0.1, 0.02))  # houppette
	_f(_tete, _sph(0.085), poil, Vector3(0, -0.05, -0.12), Vector3(1, 0.85, 1))
	_f(_tete, _sph(0.03), noir, Vector3(0, -0.02, -0.2))
	for s in [-1.0, 1.0]:
		_f(_tete, _sph(0.018), noir, Vector3(s * 0.06, 0.03, -0.13))
		_f(_tete, _sph(0.07), poil2, Vector3(s * 0.14, -0.02, 0.0), Vector3(0.6, 1.4, 0.9))
	_f(_tete, _sph(0.03), rose, Vector3(0, -0.1, -0.17), Vector3(0.9, 0.4, 1.3))
	# Queue en panache.
	_queue = Node3D.new()
	_queue.position = Vector3(0, 0.42, 0.28)
	_modele.add_child(_queue)
	_f(_queue, _sph(0.08), poil, Vector3(0, 0.06, 0.05), Vector3(1, 1.4, 1))
	for p in [_modele, _tete, _queue]:
		Fusion.fusionner_personnage(p, false)
	for p in _pattes:
		Fusion.fusionner_personnage(p, false)


func _f(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, ech := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = ech
	parent.add_child(mi)


func _sph(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


# --------------------------------------------------------------------------
# Pelage touffu (image de gameplay : chien blanc façon bobtail).
# Des touffes de poils dessinées (cartes tournées vers la caméra, voir shaders/feuillage.gdshader)
# recouvrent le corps, la tête, les pattes et la queue, et bougent avec eux.
# --------------------------------------------------------------------------

const SHADER_POILS := preload("res://shaders/feuillage.gdshader")


func _ajouter_poils() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_POILS
	mat.set_shader_parameter("forme", 0)
	mat.set_shader_parameter("feuilles_forme", preload("res://textures/feuilles_forme.png"))
	mat.set_shader_parameter("feuilles_encre", preload("res://textures/feuilles_encre.png"))
	mat.set_shader_parameter("recevoir_projection", false)  # le chien n'est pas dans la peinture
	mat.set_shader_parameter("couleur_lumiere", Color(0.98, 0.97, 0.93))
	mat.set_shader_parameter("couleur_ombre", Color(0.86, 0.85, 0.86))
	mat.set_shader_parameter("couleur_reflet", Color(1.0, 0.98, 0.94))
	mat.set_shader_parameter("couleur_trait", Color(0.62, 0.56, 0.52))
	mat.set_shader_parameter("trait_fin_distance", 30.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# Corps : un gros coussin de poils (centre et rayons, repère du corps).
	_poils(_modele.get_node("corps"), Vector3(0, 0.36, 0.0), Vector3(0.16, 0.15, 0.27), 55, 0.13, mat, rng)
		# (La tête garde le modèle sculpté : frange, truffe et langue restent bien lisibles.)
	for pa in _pattes:
		_poils(pa, Vector3(0, -0.11, 0), Vector3(0.06, 0.12, 0.06), 16, 0.05, mat, rng)
	_poils(_queue, Vector3(0, 0.12, 0.05), Vector3(0.06, 0.1, 0.07), 14, 0.055, mat, rng)


## Pose « nb » touffes sur un ellipsoïde (centre, rayons) dans le repère de « partie ».
## sans_visage : pas de touffe devant la face (vers -Z, au milieu).
func _poils(partie: Node3D, centre: Vector3, rayons: Vector3, nb: int, taille: float,
		mat: Material, rng: RandomNumberGenerator, sans_visage := false) -> void:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var n_pose := 0
	while n_pose < nb:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if d.length() < 0.2 or d.length() > 1.0:
			continue
		d = d.normalized()
		if sans_visage and d.z < -0.45 and absf(d.x) < 0.6 and d.y < 0.35:
			continue
		n_pose += 1
		var pos := centre + d * rayons * rng.randf_range(0.85, 1.05)
		var base := v.size()
		var t := taille * rng.randf_range(0.8, 1.2)
		for coin in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(pos)
			nrm.append(d)
			uv2.append(coin)
			col.append(Color(rng.randf(), rng.randf(), t / 4.0, 1.0))
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = v
	tab[Mesh.ARRAY_NORMAL] = nrm
	tab[Mesh.ARRAY_TEX_UV2] = uv2
	tab[Mesh.ARRAY_COLOR] = col
	tab[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	var mi := MeshInstance3D.new()
	mi.name = "Poils"
	mi.mesh = am
	mi.material_override = mat
	mi.extra_cull_margin = 0.3
	partie.add_child(mi)
