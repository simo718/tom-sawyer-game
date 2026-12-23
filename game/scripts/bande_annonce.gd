extends Node
## Bande-annonce jouée toute seule, pour la filmer avec le « Movie Maker » de Godot :
##   godot --path . --write-movie ../export/bande-annonce.avi --fixed-fps 30 --resolution 1920x1080 -- --bande-annonce
## Le jeu calcule chaque image sans se presser : la vidéo est fluide même sur un petit PC.
## Plans : départ comme l'image (titre) / Tom et Huck de face / la palissade / Huck parle /
## le fleuve et le bateau / carton final avec les liens. Le jeu se ferme à la fin.

var jeu: Node
var _cam: Node3D
var _tom: CharacterBody3D
var _noir: ColorRect
var _titre: Control
var _carton: Control

const DUREE_FONDU := 0.5


func _ready() -> void:
	_cam = jeu._camera
	_tom = jeu._tom
	_preparer_calques()
	_jouer()


func _preparer_calques() -> void:
	var calque := CanvasLayer.new()
	calque.layer = 10
	add_child(calque)
	_noir = ColorRect.new()
	_noir.color = Color.BLACK
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(_noir)

	# Titre en haut de l'écran, au-dessus du ciel.
	_titre = VBoxContainer.new()
	_titre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_titre.offset_top = 150
	_titre.add_theme_constant_override("separation", 4)
	_titre.add_child(_texte("TOM SAWYER", 104))
	_titre.add_child(_texte("an open-world fan game · inspired by the 1980 anime", 26))
	_titre.modulate.a = 0.0
	calque.add_child(_titre)

	_carton = Control.new()
	_carton.set_anchors_preset(Control.PRESET_FULL_RECT)
	_carton.modulate.a = 0.0
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.04, 0.03, 0.72)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_carton.add_child(fond)
	var lignes := VBoxContainer.new()
	lignes.set_anchors_preset(Control.PRESET_FULL_RECT)
	lignes.alignment = BoxContainer.ALIGNMENT_CENTER
	lignes.add_theme_constant_override("separation", 18)
	_carton.add_child(lignes)
	for l in [["TOM SAWYER", 88], ["Free · non-commercial · open source (Godot 4)", 36], ["", 10],
			["Looking for help: 3D artists, Godot devs, animators, musicians, testers", 32],
			["", 10], ["github.com/simo718/tom-sawyer-game", 40], ["discord.gg/KAG2pttuvv", 40],
			["", 6], ["Fan-jeu gratuit et open source · on cherche des contributeurs !", 28]]:
		var e := _texte(l[0], l[1])
		lignes.add_child(e)
	calque.add_child(_carton)


func _texte(t: String, taille: int) -> Label:
	var e := Label.new()
	e.text = t
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var police := SystemFont.new()
	police.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
	police.font_weight = 700
	e.add_theme_font_override("font", police)
	e.add_theme_font_size_override("font_size", taille)
	e.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	e.add_theme_color_override("font_outline_color", Color(0.18, 0.1, 0.05))
	e.add_theme_constant_override("outline_size", maxi(4, taille / 8))
	return e


func _attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _fondu(vers: float, duree := DUREE_FONDU) -> void:
	var t := create_tween()
	t.tween_property(_noir, "color:a", vers, duree)
	await t.finished


func _camera(lacet_deg: float, tangage_deg: float, distance: float, visee: float) -> void:
	_cam.lacet = deg_to_rad(lacet_deg)
	_cam.tangage = deg_to_rad(tangage_deg)
	_cam.distance = distance
	_cam.hauteur_visee = visee
	_cam.placer_immediatement()


func _bouger_camera(lacet_deg: float, tangage_deg: float, duree: float) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_cam, "lacet", deg_to_rad(lacet_deg), duree)
	t.tween_property(_cam, "tangage", deg_to_rad(tangage_deg), duree)


func _placer(x: float, z: float) -> void:
	_tom.global_position = Vector3(x, 0, z)
	_tom.velocity = Vector3.ZERO
	var huck: Node3D = jeu._huck
	huck.global_position = _tom.global_position + Vector3(-0.7, 0, -0.55)
	var chien: Node3D = jeu.get_node("Chien")
	chien.global_position = _tom.global_position + Vector3(0.9, 0, -0.2)


func _marcher(touche: String, duree: float) -> void:
	Input.action_press(touche)
	await _attendre(duree)
	Input.action_release(touche)


func _jouer() -> void:
	# On laisse le monde se construire et les ombres se poser.
	for i in 8:
		await get_tree().process_frame

	# 1. Départ, comme l'image de gameplay, avec le titre. Tom part vers le fleuve.
	_camera(0, -1.7, 3.95, 1.5)
	await _fondu(0.0, 1.0)
	var t := create_tween()
	t.tween_property(_titre, "modulate:a", 1.0, 0.8)
	t.tween_interval(2.4)
	t.tween_property(_titre, "modulate:a", 0.0, 0.8)
	await _attendre(1.2)
	_marcher("avancer", 4.8)
	await _attendre(4.0)
	await _fondu(1.0)

	# 2. Tom, Huck et le chien de face, qui marchent vers nous.
	_placer(14.5, 2.0)
	_camera(180, -4, 3.4, 1.25)
	await _fondu(0.0)
	_marcher("reculer", 5.0)
	_bouger_camera(200, -2, 5.0)
	await _attendre(4.5)
	await _fondu(1.0)

	# 3. La palissade de tante Polly : deux coups de pinceau (la vraie quête du jeu).
	_placer(4.6, 7.25)
	_camera(20, -30, 3.4, 1.1)
	await _fondu(0.0)
	for i in [4, 5]:
		jeu._cible = {type = "palissade", cible = i}
		_tom.global_position = Vector3(jeu._cour.sections_a_peindre[i].centre.x, 0, 7.25)
		jeu._huck.global_position = _tom.global_position + Vector3(-1.9, 0, -0.9)
		jeu._interagir()
		await _attendre(2.2)
	_bouger_camera(-15, -26, 1.5)
	await _attendre(1.0)
	await _fondu(1.0)

	# 4. Huck parle à Tom.
	_placer(14.0, 0.0)
	jeu._huck.global_position = Vector3(12.9, 0, -0.9)
	_camera(150, -6, 3.0, 1.3)
	await _fondu(0.0)
	jeu._ouvrir_dialogue(jeu._huck)
	await _attendre(2.4)
	jeu._interagir()
	await _attendre(2.2)
	jeu._fermer_dialogue()
	await _fondu(1.0)

	# 5. Le Mississippi et le bateau à vapeur : Tom lance sa ligne.
	RenderingServer.global_shader_parameter_set("proj_active", 0.0)
	_placer(16.0, -11.5)
	_camera(-25, -8, 5.5, 1.6)
	await _fondu(0.0)
	jeu._hud.outil = 1
	_tom.jouer_action("pecher_lancer", 2.5, Vector3(20, 0, -40), "pecher_attendre")
	_bouger_camera(10, -5, 6.0)
	await _attendre(5.5)
	await _fondu(1.0)

	# 6. Retour au départ, et le carton final avec les liens.
	RenderingServer.global_shader_parameter_set("proj_active", 1.0)
	_placer(14.5, 5.55)
	jeu._huck.regarder(_tom.global_position + Vector3(1.0, 0, 7.0))
	_camera(0, -1.7, 3.95, 1.5)
	jeu._hud.outil = 0
	await _fondu(0.0)
	await _attendre(1.0)
	var c := create_tween()
	c.tween_property(_carton, "modulate:a", 1.0, 1.0)
	await _attendre(6.0)
	await _fondu(1.0, 1.0)
	get_tree().quit()
