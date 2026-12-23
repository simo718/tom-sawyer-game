@tool
class_name Materiaux
extends RefCounted
## Fabrique les matériaux du jeu, dans le style de la série (1980).
## - personnage() : aplat de couleur + trait d'encre brun foncé.
## - decor() : peinture façon gouache + trait de la couleur de l'objet en plus sombre.

const SHADER_PERSONNAGE := preload("res://shaders/personnage.gdshader")
const SHADER_DECOR := preload("res://shaders/decor.gdshader")
const SHADER_CONTOUR := preload("res://shaders/contour.gdshader")
const SHADER_OMBRE := preload("res://shaders/ombre_ronde.gdshader")

## L'encre des cellulos : brun très foncé plutôt que noir pur.
const ENCRE := Color(0.17, 0.09, 0.07)

## Réglages du décor qui ne sont pas des paramètres du shader.
const _CLES_SPECIALES := ["ligne", "couleur_ligne"]


static func personnage(couleur: Color, ligne := 0.022, couleur_ligne := ENCRE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_PERSONNAGE
	m.set_shader_parameter("couleur", couleur)
	if ligne > 0.0:
		m.next_pass = contour(couleur_ligne, ligne)
	return m


## Personnage peint d'une texture (modèles faits par IA) : même ombre et même trait que les autres.
static func personnage_texture(tex: Texture2D, ligne := 0.016, couleur_ligne := ENCRE) -> ShaderMaterial:
	var m := personnage(Color.WHITE, ligne, couleur_ligne)
	m.set_shader_parameter("utiliser_texture", true)
	m.set_shader_parameter("texture_couleur", tex)
	# Cel-shading net des jeux d'animation (et de l'image cible) : vraie zone d'ombre, bord franc,
	# ombre chaude un peu lavande, liseré de lumière côté soleil.
	m.set_shader_parameter("teinte_ombre", STYLE_OMBRE)
	m.set_shader_parameter("seuil", STYLE_SEUIL)
	m.set_shader_parameter("force_liseret", STYLE_LISERET)
	m.set_shader_parameter("lumiere_personnage", true)
	if m.next_pass:
		# « ligne » en mètres d'avant -> pixels à l'écran (0.024 -> ~2,6 px en 1080p).
		m.next_pass.set_shader_parameter("trait_ecran", ligne * 80.0)
	return m


## Réglages du style « anime » des personnages IA (07/12/2026).
const STYLE_OMBRE := Color(0.82, 0.76, 0.80)
const STYLE_SEUIL := -0.08
const STYLE_LISERET := 0.35


## Matériau partagé par tous les personnages regroupés : la couleur est sur les sommets.
## Un seul matériau par épaisseur de trait (0 = sans trait).
static var _par_sommets := {}

static func personnage_sommets(ligne: float) -> ShaderMaterial:
	var cle := snappedf(ligne, 0.001)
	if not _par_sommets.has(cle):
		var m := ShaderMaterial.new()
		m.shader = SHADER_PERSONNAGE
		m.set_shader_parameter("couleur_sommets", true)
		if ligne > 0.0:
			m.next_pass = contour(ENCRE, ligne)
			m.next_pass.set_shader_parameter("trait_ecran", ligne * 80.0)   # trait à l'écran, comme les personnages IA
		_par_sommets[cle] = m
	return _par_sommets[cle]


static func contour(couleur: Color, epaisseur: float, options := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_CONTOUR
	m.set_shader_parameter("couleur_contour", couleur)
	m.set_shader_parameter("epaisseur", epaisseur)
	for cle in ["relief", "frequence_relief", "force_brume", "brume_debut", "brume_fin"]:
		if options.has(cle):
			m.set_shader_parameter(cle, options[cle])
	return m


## Couleur du trait d'un décor : la couleur de l'objet, assombrie et un peu bleutée.
static func ligne_de(couleur: Color) -> Color:
	# Image de gameplay : trait d'encre franc, brun très sombre, à peine teinté par l'objet.
	return couleur.darkened(0.72).lerp(Color(0.13, 0.10, 0.09), 0.45)


## options : n'importe quel paramètre du shader décor (motif, pas_motif, relief...),
## plus « ligne » (épaisseur du contour, 0 = aucun) et « couleur_ligne ».
static func decor(couleur: Color, options := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_DECOR
	m.set_shader_parameter("couleur", couleur)
	for cle in options:
		if not cle in _CLES_SPECIALES:
			m.set_shader_parameter(cle, options[cle])
	var ligne: float = options.get("ligne", 0.021)
	if ligne > 0.0:
		var opts := options.duplicate()
		if not opts.has("force_brume"):
			opts["force_brume"] = 0.55
		m.next_pass = contour(options.get("couleur_ligne", ligne_de(couleur)), ligne, opts)
		m.next_pass.set_shader_parameter("recevoir_projection", true)
	return m


static func ombre(opacite := 0.4) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_OMBRE
	m.set_shader_parameter("opacite", opacite)
	return m
