class_name MenuPause
extends CanvasLayer
## Le menu de pause (Échap, ou Start sur la manette) : Reprendre, Carnet de Tom, Affichage, Nouvelle partie, Quitter.
## Souris, clavier (flèches + Entrée) et manette (croix + ✕).

signal nouvelle_partie
signal quitter
signal recharger

const BOIS := Color(0.47, 0.29, 0.15)
const BOIS_FONCE := Color(0.24, 0.14, 0.07)
const PAPIER := Color(0.96, 0.91, 0.77)
const CREME := Color(1.0, 0.98, 0.92)

var police: Font
var _reprendre: Button
var _nouvelle: Button
var _confirmer := false
## Vrai si le jeu tourne en ce moment en mode Vitesse (donné par jeu.gd).
var vitesse_active := false
var _vitesse := false  # le choix affiché, appliqué au prochain chargement
var _affichage: Button
var _note: Label
var _recharger: Button
## Fonction de jeu.gd : [texte du carnet de pêche, texte des trésors].
var carnet: Callable
var _pile: VBoxContainer
var _page: VBoxContainer
var _retour: Button
var _textes: Array[Label] = []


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
	_pile = pile
	_ecrit(pile, "Pause", 38, true)
	_reprendre = _bouton(pile, "Reprendre", fermer)
	_bouton(pile, "Carnet de Tom", _montrer_page.bind(true))
	_affichage = _bouton(pile, "", _changer_affichage)
	_note = _ecrit(pile, "", 18, true)
	_recharger = _bouton(pile, "Recharger maintenant", _demander_rechargement)
	_nouvelle = _bouton(pile, "Nouvelle partie", _demander_nouvelle)
	_bouton(pile, "Quitter le jeu", func(): quitter.emit())
	# La page du carnet : les poissons pêchés et les trésors.
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 12)
	_page.visible = false
	cadre.add_child(_page)
	_ecrit(_page, "Carnet de Tom", 34, true)
	for t in ["Poissons du Mississippi", "Trésors"]:
		_ecrit(_page, t, 24, true).add_theme_color_override("font_color", Color(0.62, 0.30, 0.14))
		_textes.append(_ecrit(_page, "", 21, false))
	_retour = _bouton(_page, "Retour", _montrer_page.bind(false))


func _ecrit(parent: Node, texte: String, taille: int, centre: bool) -> Label:
	var l := Label.new()
	l.text = texte
	if centre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", police)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", BOIS_FONCE)
	parent.add_child(l)
	return l


func _montrer_page(oui: bool) -> void:
	if oui and carnet.is_valid():
		var textes: Array = carnet.call()
		for i in _textes.size():
			_textes[i].text = textes[i]
	_pile.visible = not oui
	_page.visible = oui
	(_retour if oui else _reprendre).grab_focus()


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


func _changer_affichage() -> void:
	_vitesse = not _vitesse
	Reglages.choisir_vitesse(_vitesse)
	_montrer_affichage()


func _montrer_affichage() -> void:
	var imposee := Reglages.vitesse_imposee()
	_affichage.text = "Affichage : " + ("Vitesse" if _vitesse else "Qualité")
	_affichage.disabled = imposee
	var attente := _vitesse != vitesse_active
	if imposee:
		_note.text = "Imposé par l'option --leger"
	elif attente:
		_note.text = "Recharger le jeu pour appliquer\n(la partie est gardée)"
	else:
		_note.text = "Plus fluide, un peu moins beau" if _vitesse else "Le plus beau rendu, mais plus lent"
	_recharger.visible = attente


func _demander_rechargement() -> void:
	fermer()
	recharger.emit()


func ouvrir() -> void:
	# (Sans fichier de réglages, pendant les tests, on montre le mode en cours.)
	_vitesse = vitesse_active if Reglages.vitesse_imposee() or Reglages.chemin() == "" else Reglages.vitesse_choisie()
	_montrer_affichage()
	_confirmer = false
	_nouvelle.text = "Nouvelle partie"
	visible = true
	_montrer_page(false)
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
