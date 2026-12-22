extends Node3D
## Scène témoin de la bible DA (P1) : un petit coin de la cour avec la palette « hybride »,
## un ombrage net en deux tons (vraies lumières, Forward+) et un trait d'encre constant.
## Sert à régler lumière et trait AVANT de fabriquer quoi que ce soit.
## Options (après --) : --vue=depart|face|haut|contre  --capture=fichier.png  --sans-trait  --tetes=5  --seuil=0.08

const SHADER: Shader = preload("res://shaders/temoin_da.gdshader")
const TRAIT_ECRAN: Shader = preload("res://shaders/trait_da.gdshader")

var pal: Dictionary = {}
var avec_trait: bool = true
var seuil: float = 0.08
var tetes: float = 5.0
var force_trait: float = 0.9
var largeur_trait: float = 2.0
var vue: String = "depart"
var ombres: bool = true
var chemin_capture: String = ""
var tom_da: bool = true
var tom_h3d: bool = false
var seul: bool = false
var anim_tom: String = "attendre"
var expression: int = 0
var temps_anim: float = 0.25
var tom_noeud: Node3D
var cam: Camera3D

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--sans-trait": avec_trait = false
		elif a == "--sans-ombre": ombres = false
		elif a.begins_with("--vue="): vue = a.substr(6)
		elif a == "--mannequin": tom_da = false
		elif a == "--h3d": tom_h3d = true
		elif a == "--seul": seul = true
		elif a.begins_with("--anim="): anim_tom = a.substr(7)
		elif a.begins_with("--expression="): expression = int(a.substr(13))
		elif a.begins_with("--temps="): temps_anim = float(a.substr(8))
		elif a.begins_with("--capture="): chemin_capture = a.substr(10)
		elif a.begins_with("--tetes="): tetes = float(a.substr(8))
		elif a.begins_with("--seuil="): seuil = float(a.substr(8))
		elif a.begins_with("--trait="): force_trait = float(a.substr(8))
		elif a.begins_with("--largeur="): largeur_trait = float(a.substr(10))
	_charger_palette()
	_environnement()
	_decor()
	if tom_h3d:
		_tom_h3d(Vector3(-0.55, 0, 1.2), PI * 0.12)
	elif tom_da:
		_tom_da(Vector3(-0.55, 0, 1.2), PI * 0.12)
	else:
		_mannequin(Vector3(-0.55, 0, 1.2), 1.40, "tom", PI * 0.12)
	if not seul:
		_mannequin(Vector3(-2.1, 0, 0.6), 1.42, "huck", PI * 0.06)
		_mannequin(Vector3(-4.6, 0, -2.6), 1.72, "polly", PI * 0.30)
	_camera()
	if chemin_capture != "":
		_capturer()

func _charger_palette() -> void:
	var f := FileAccess.open("res://data/palette_da.json", FileAccess.READ)
	var liste: Array = JSON.parse_string(f.get_as_text())
	for e in liste:
		pal[e["nom"]] = {"clair": Color.html(e["clair"]), "ombre": Color.html(e["ombre"])}

func _mat(nom: String, lignes_y: float = 0.0, lignes_x: float = 0.0, taches: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("clair", pal[nom]["clair"])
	m.set_shader_parameter("ombre", pal[nom]["ombre"])
	m.set_shader_parameter("seuil", seuil)
	m.set_shader_parameter("lignes_y", lignes_y)
	m.set_shader_parameter("lignes_x", lignes_x)
	m.set_shader_parameter("taches", taches)
	return m

func _env_sans_trait(m: ShaderMaterial) -> ShaderMaterial:
	return m   # (réservé : le trait est maintenant calculé à l'écran, pour tous les objets)

func _forme(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, ech: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = ech
	parent.add_child(mi)
	return mi

func _boite(parent: Node3D, taille: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = taille
	return _forme(parent, b, mat, pos, rot)

func _sphere(parent: Node3D, r: float, mat: Material, pos: Vector3, ech: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 32
	s.rings = 16
	return _forme(parent, s, mat, pos, Vector3.ZERO, ech)

func _cyl(parent: Node3D, r_haut: float, r_bas: float, h: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_haut
	c.bottom_radius = r_bas
	c.height = h
	c.radial_segments = 24
	return _forme(parent, c, mat, pos, rot)

func _environnement() -> void:
	var sol := Environment.new()
	sol.background_mode = Environment.BG_COLOR
	sol.background_color = Color(0.45, 0.64, 0.93)
	sol.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	sol.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = sol
	add_child(we)
	# Soleil haut, à droite, légèrement devant : les visages sont éclairés, les ombres tombent vers la gauche et l arrière.
	var soleil := DirectionalLight3D.new()
	soleil.light_energy = 1.0
	soleil.shadow_enabled = ombres
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 30.0
	soleil.shadow_bias = 0.12
	soleil.shadow_blur = 0.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	soleil.shadow_normal_bias = 3.0
	add_child(soleil)
	soleil.look_at_from_position(Vector3.ZERO, -Vector3(0.55, 0.78, 0.30), Vector3.UP)
	soleil.position = Vector3(0, 10, 0)

func _decor() -> void:
	var d := Node3D.new()
	d.name = "Decor"
	add_child(d)
	# sol d'herbe + chemin de terre
	var herbe := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(60, 60)
	herbe.mesh = plan
	herbe.material_override = _env_sans_trait(_mat("herbe", 0, 0, 1.0))
	herbe.name = "Herbe"
	herbe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(herbe)
	var chemin := _boite(d, Vector3(3.4, 0.02, 40), _env_sans_trait(_mat("chemin de terre", 0, 0, 1.0)), Vector3(0.3, 0.01, -4), Vector3(0, deg_to_rad(-8), 0))
	chemin.name = "Chemin"
	chemin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# maison (corps, toit, volets, boiseries) : planches horizontales
	var mur := _mat("planches de la maison", 4.5)
	_boite(d, Vector3(7.0, 2.6, 4.0), mur, Vector3(-6.5, 1.3, -6.0))
	var toit := _mat("toit", 0, 3.0)
	_boite(d, Vector3(7.8, 0.14, 2.6), toit, Vector3(-6.5, 3.05, -7.2), Vector3(deg_to_rad(-28), 0, 0))
	_boite(d, Vector3(7.8, 0.14, 2.6), toit, Vector3(-6.5, 3.05, -4.8), Vector3(deg_to_rad(28), 0, 0))
	var volet := _mat("volets olive", 0, 6.0)
	var blanc := _mat("boiseries / palissade blanche")
	for x in [-8.6, -6.5, -4.4]:
		_boite(d, Vector3(0.9, 1.1, 0.06), blanc, Vector3(x, 1.5, -3.97))
		_boite(d, Vector3(0.35, 1.0, 0.07), volet, Vector3(x - 0.62, 1.5, -3.96))
		_boite(d, Vector3(0.35, 1.0, 0.07), volet, Vector3(x + 0.62, 1.5, -3.96))
	_boite(d, Vector3(7.0, 0.1, 1.2), blanc, Vector3(-6.5, 0.1, -3.4))  # véranda
	for x in [-9.7, -3.3, -6.5]:
		_boite(d, Vector3(0.12, 1.9, 0.12), blanc, Vector3(x, 1.0, -2.8))
	# palissade blanche
	var pal_b := _mat("boiseries / palissade blanche")
	for i in 14:
		_boite(d, Vector3(0.16, 1.15 + (0.05 if i % 2 == 0 else 0.0), 0.05), pal_b, Vector3(-4.0 - i * 0.23, 0.6, 1.7), Vector3.ZERO)
	_boite(d, Vector3(3.4, 0.07, 0.05), pal_b, Vector3(-5.5, 0.35, 1.66))
	_boite(d, Vector3(3.4, 0.07, 0.05), pal_b, Vector3(-5.5, 0.85, 1.66))
	# grand arbre à droite : tronc violacé + feuillage en boules
	var tronc := _mat("tronc", 0, 9.0)
	_cyl(d, 0.35, 0.6, 5.0, tronc, Vector3(5.6, 2.5, -1.0), Vector3(0, 0, deg_to_rad(-3)))
	var feu := _mat("feuillage", 0, 0, 1.0)
	for p in [Vector3(5.4, 5.6, -1.0), Vector3(3.8, 5.0, -0.4), Vector3(7.0, 5.1, -1.6), Vector3(5.0, 6.8, -2.0), Vector3(6.4, 6.4, 0.2)]:
		_sphere(d, 1.7, feu, p)
	# bord du fleuve au fond
	var eau := MeshInstance3D.new()
	var pe := PlaneMesh.new()
	pe.size = Vector2(80, 30)
	eau.mesh = pe
	eau.material_override = _env_sans_trait(_mat("eau du fleuve"))
	eau.position = Vector3(10, 0.0, -32)
	eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(eau)
	# bande de couleurs de la palette (planche témoin) posée à plat devant, à droite du chemin
	var i := 0
	for nom in ["peau", "chemise Tom", "pantalon Tom", "chapeau de paille", "chemise Huck", "salopette Huck", "robe Polly", "pelage du chien"]:
		_boite(d, Vector3(0.45, 0.05, 0.45), _mat(nom), Vector3(2.0 + i * 0.5, 0.03, 3.4))
		i += 1

func _mannequin(pos: Vector3, hauteur: float, qui: String, lacet: float) -> void:
	var m := Node3D.new()
	m.name = "Mannequin_" + qui
	m.position = pos
	m.rotation.y = lacet
	add_child(m)
	var tete_h: float = hauteur / tetes
	if qui == "polly":
		tete_h = hauteur / 6.0
	var r: float = tete_h * 0.5
	var peau := _mat("peau")
	var haut_nom := "chemise Tom"
	var bas_nom := "pantalon Tom"
	var cheveux := "cheveux Tom (roux)"
	var chapeau := "chapeau de paille"
	if qui == "huck":
		haut_nom = "chemise Huck"
		bas_nom = "salopette Huck"
		cheveux = "cheveux Huck"
		chapeau = "chapeau Huck"
	elif qui == "polly":
		haut_nom = "robe Polly"
		bas_nom = "tablier Polly"
		cheveux = "cheveux Huck"
	var haut := _mat(haut_nom)
	var bas := _mat(bas_nom)
	var y_tete: float = hauteur - r
	# jambes ou jupe, torse, bras, cou, tête
	var long_jambes: float = hauteur * 0.46
	if qui == "polly":
		_cyl(m, r * 1.1, r * 2.2, long_jambes + 0.1, haut, Vector3(0, (long_jambes + 0.1) * 0.5, 0))
		_cyl(m, r * 0.9, r * 1.9, long_jambes * 0.9, bas, Vector3(0, long_jambes * 0.5, r * 0.55))
	else:
		for s in [-1, 1]:
			_cyl(m, r * 0.42, r * 0.38, long_jambes, bas, Vector3(s * r * 0.42, long_jambes * 0.5, 0))
	var h_torse: float = hauteur * 0.30
	_cyl(m, r * 0.9, r * 0.8, h_torse, haut, Vector3(0, long_jambes + h_torse * 0.5, 0))
	for s in [-1, 1]:
		_cyl(m, r * 0.26, r * 0.22, h_torse * 1.15, haut, Vector3(s * r * 1.12, long_jambes + h_torse * 0.45, 0), Vector3(0, 0, s * deg_to_rad(6)))
		_sphere(m, r * 0.26, peau, Vector3(s * r * 1.22, long_jambes - h_torse * 0.16, 0))
	_cyl(m, r * 0.3, r * 0.32, r * 0.5, peau, Vector3(0, hauteur - tete_h - r * 0.05, 0))
	_sphere(m, r, peau, Vector3(0, y_tete, 0), Vector3(1.0, 1.08, 1.0))
	# visage : yeux, joues, nez, bouche
	var oeil_b := _mat("nuage")
	var oeil_n := _mat("trait extérieur")
	for s in [-1, 1]:
		_sphere(m, r * 0.2, oeil_b, Vector3(s * r * 0.36, y_tete + r * 0.08, r * 0.86), Vector3(0.85, 1.25, 0.4))
		_sphere(m, r * 0.11, oeil_n, Vector3(s * r * 0.36, y_tete + r * 0.06, r * 0.93), Vector3(0.9, 1.3, 0.4))
		_sphere(m, r * 0.17, _mat("joues"), Vector3(s * r * 0.55, y_tete - r * 0.26, r * 0.78), Vector3(1.0, 0.65, 0.35))
	_sphere(m, r * 0.07, oeil_n, Vector3(0, y_tete - r * 0.45, r * 0.96), Vector3(1.6, 0.5, 0.4))
	# cheveux (calotte à l'arrière + frange) et chapeau
	_sphere(m, r * 1.06, _mat(cheveux), Vector3(0, y_tete + r * 0.16, -r * 0.1), Vector3(1.0, 1.0, 0.95))
	if qui != "polly":
		var ch := _mat(chapeau)
		_cyl(m, r * 1.35, r * 1.35, r * 0.07, ch, Vector3(0, y_tete + r * 0.62, 0))
		_cyl(m, r * 0.85, r * 0.95, r * 0.55, ch, Vector3(0, y_tete + r * 0.9, 0))

func _tom_h3d(pos: Vector3, lacet: float) -> void:
	# Tom fait par Hyper3D : même matériau que les personnages IA du jeu (Materiaux.personnage_texture).
	var scene: Node3D = load("res://modeles/tom_h3d.glb").instantiate()
	var racine := Node3D.new()
	racine.name = "Tom"
	racine.position = pos
	racine.rotation.y = lacet
	add_child(racine)
	scene.rotation.y = 0.0   # la caméra du témoin est en +Z : le modèle y regarde déjà
	scene.scale = Vector3.ONE * 1.207   # 1,16 m -> 1,40 m
	racine.add_child(scene)
	tom_noeud = racine
	var maillage: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var origine := maillage.mesh.surface_get_material(0)
	if origine is BaseMaterial3D and (origine as BaseMaterial3D).albedo_texture:
		maillage.material_override = Materiaux.personnage_texture((origine as BaseMaterial3D).albedo_texture, 0.024)
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	if ap.has_animation(anim_tom):
		ap.get_animation(anim_tom).loop_mode = Animation.LOOP_LINEAR
		ap.play(anim_tom)
		ap.seek(ap.get_animation(anim_tom).length * temps_anim, true)
		ap.pause()

func _tom_da(pos: Vector3, lacet: float) -> void:
	var scene: PackedScene = load("res://modeles/tom_da.glb")
	tom_noeud = scene.instantiate()
	tom_noeud.name = "Tom"
	tom_noeud.position = pos
	tom_noeud.rotation.y = lacet
	add_child(tom_noeud)
	# matériaux : surface 0 = corps (palette par zones), surface 1 = visage (planche d'expressions)
	var noms: Array = ["peau", "cheveux Tom (roux)", "chemise Tom", "pantalon Tom", "chapeau de paille", "ruban du chapeau", "ongles et dents", "joues"]
	var cl := PackedColorArray(); var om := PackedColorArray()
	for i in 16:
		var nom: String = noms[i] if i < noms.size() else "peau"
		cl.append(pal[nom]["clair"]); om.append(pal[nom]["ombre"])
	var mc := ShaderMaterial.new()
	mc.shader = load("res://shaders/personnage_da.gdshader")
	mc.set_shader_parameter("clair", cl); mc.set_shader_parameter("ombre", om)
	mc.set_shader_parameter("seuil", seuil)
	var mv := ShaderMaterial.new()
	mv.shader = load("res://shaders/visage_da.gdshader")
	mv.set_shader_parameter("planche", load("res://modeles/tom_da_visage.png"))
	mv.set_shader_parameter("expression", expression)
	var rp: Color = pal["peau"]["ombre"]; var cp: Color = pal["peau"]["clair"]
	mv.set_shader_parameter("ton_ombre", Vector3(rp.r / cp.r, rp.g / cp.g, rp.b / cp.b))
	mv.set_shader_parameter("seuil", seuil)
	for mi in tom_noeud.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.set_surface_override_material(0, mc)
		if m.mesh.get_surface_count() > 1:
			m.set_surface_override_material(1, mv)
	var ap: AnimationPlayer = tom_noeud.find_child("AnimationPlayer", true, false)
	if ap and ap.has_animation(anim_tom):
		var an := ap.get_animation(anim_tom)
		an.loop_mode = Animation.LOOP_LINEAR
		ap.play(anim_tom)
		if chemin_capture != "":
			ap.seek(float(OS.get_cmdline_user_args().size()) * 0.0 + _t_anim(an), true)
			ap.pause()

func _t_anim(an: Animation) -> float:
	return an.length * temps_anim

func _camera() -> void:
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.current = true
	add_child(cam)
	if avec_trait:
		# Trait d'encre calculé à l'écran (silhouettes et angles), le même pour tous les objets.
		var quad := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		quad.mesh = q
		quad.extra_cull_margin = 16384.0
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tm := ShaderMaterial.new()
		tm.shader = TRAIT_ECRAN
		tm.set_shader_parameter("couleur_encre", pal["trait extérieur"]["clair"])
		tm.set_shader_parameter("force", force_trait)
		tm.set_shader_parameter("largeur", largeur_trait)
		tm.set_shader_parameter("fondu_debut", 40.0)
		tm.set_shader_parameter("fondu_fin", 80.0)
		quad.material_override = tm
		cam.add_child(quad)
	match vue:
		"tom_face":
			cam.look_at_from_position(Vector3(-0.55, 0.95, 4.4), Vector3(-0.55, 0.78, 1.2))
		"tom_34":
			cam.look_at_from_position(Vector3(1.55, 0.95, 3.8), Vector3(-0.55, 0.78, 1.2))
		"tom_profil":
			cam.look_at_from_position(Vector3(3.6, 0.95, 1.9), Vector3(-0.55, 0.78, 1.2))
		"tom_tete":
			cam.look_at_from_position(Vector3(-0.15, 1.28, 2.6), Vector3(-0.55, 1.2, 1.2))
		"face":   # gros plan Tom et Huck, de face
			cam.look_at_from_position(Vector3(-1.2, 1.3, 5.2), Vector3(-1.2, 0.95, 1.0))
		"haut":   # vue d'ensemble
			cam.look_at_from_position(Vector3(-1.0, 7.5, 7.5), Vector3(-2.5, 0.5, -1.0))
		"contre": # contre-jour : on tourne autour du soleil
			cam.look_at_from_position(Vector3(2.5, 1.3, -3.5), Vector3(-1.2, 0.9, 1.0))
		_:        # départ : de trois quarts, maison à gauche, fleuve au fond
			cam.look_at_from_position(Vector3(1.0, 2.1, 6.6), Vector3(-2.0, 1.0, -1.0))

func _capturer() -> void:
	for i in 12:
		await get_tree().process_frame
	# Coût : temps carte graphique / processeur moyens sur 90 images (synchro verticale coupée).
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var gpu := 0.0
	var cpu := 0.0
	var t0 := Time.get_ticks_usec()
	for i in 90:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	var ms_image := float(Time.get_ticks_usec() - t0) / 1000.0 / 90.0
	print("COUT : gpu ", snappedf(gpu / 90.0, 0.01), " ms, cpu ", snappedf(cpu / 90.0, 0.01), " ms, image ", snappedf(ms_image, 0.1), " ms = ", snappedf(1000.0 / ms_image, 0.1), " i/s")
	var tris := 0
	if tom_noeud:
		for mi in tom_noeud.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			for sidx in m.mesh.get_surface_count():
				var arr := m.mesh.surface_get_arrays(sidx)
				tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		print("TOM : triangles ", tris)
	var img := get_viewport().get_texture().get_image()
	img.save_png(chemin_capture)
	print("capture : ", chemin_capture, " ", img.get_size())
	get_tree().quit()
