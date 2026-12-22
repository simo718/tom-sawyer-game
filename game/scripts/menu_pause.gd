class_name MenuPause
extends CanvasLayer
## Le menu de pause (Échap, ou Start sur la manette) : Reprendre, Nouvelle partie, Quitter.
## Souris, clavier (flèches + Entrée) et manette (croix + ✕).

signal nouvelle_partie
signal quitter

const BOIS := Color(0.47, 0.29, 0.15)
const BOIS_FONCE := Color(0.24, 0.14, 0.07)
const PAPIER := Color(0.96, 0.91, 0.77)
const CREME := Color(1.0, 0.98, 0.92)

var police: Font
var _reprendre: Button
var _nouvelle: Button
var _confirmer := false


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS  # vivant pendant que le jeu est arrêté
	visible = false
	var voile := ColorRect.new()
	voile.color = Color(0.10, 0.07, 0.04, 0.55)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", _boite(PAPIER, BOIS_FONCE, 5, 18, 30))
	centre.add_child(cadre)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 14)
	cadre.add_child(pile)
	var titre := Label.new()
	titre.text = "Pause"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_override("font", police)
	titre.add_theme_font_size_override("font_size", 38)
	titre.add_theme_color_override("font_color", BOIS_FONCE)
	pile.add_child(titre)
	_reprendre = _bouton(pile, "Reprendre", fermer)
	_nouvelle = _bouton(pile, "Nouvelle partie", _demander_nouvelle)
	_bouton(pile, "Quitter le jeu", func(): quitter.emit())


func _boite(fond: Color, bord: Color, epaisseur: int, rayon: int, marge: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	return s


func _bouton(parent: Node, texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(340, 54)
	b.add_theme_font_override("font", police)
	b.add_theme_font_size_override("font_size", 24)
	for etat in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(etat, CREME)
	b.add_theme_stylebox_override("normal", _boite(BOIS, BOIS_FONCE, 3, 12, 8))
	var clair := _boite(BOIS.lightened(0.16), Color(0.97, 0.78, 0.36), 3, 12, 8)
	b.add_theme_stylebox_override("hover", clair)
	b.add_theme_stylebox_override("focus", clair)
	b.add_theme_stylebox_override("pressed", _boite(BOIS.darkened(0.2), BOIS_FONCE, 3, 12, 8))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func ouvrir() -> void:
	_confirmer = false
	_nouvelle.text = "Nouvelle partie"
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_reprendre.grab_focus()


func fermer() -> void:
	visible = false
	get_tree().paused = false


## Il faut appuyer deux fois : la partie en cours sera effacée.
func _demander_nouvelle() -> void:
	if not _confirmer:
		_confirmer = true
		_nouvelle.text = "Tout recommencer ? (sûr)"
		return
	fermer()
	nouvelle_partie.emit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible:
			fermer()
		else:
			ouvrir()
		get_viewport().set_input_as_handled()
