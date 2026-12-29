@tool
extends CharacterBody3D
## Tom Sawyer, le personnage qu'on dirige.
##
## Le modèle est fabriqué par ModelePersonnage (formes simples, en attendant le vrai modèle 3D).
## Tenue de l'image de gameplay : chapeau de paille jaune à ruban brun, bretelles en X.
## Couleurs et proportions relevées sur les captures de l'épisode 1
## (references/personnages/tom-sawyer) : cheveux châtain-roux bouclés, chemise beige
## à col montant, pantalon bleu, pieds nus, joues roses.

## Le chapeau de paille (Tom l'a souvent à la main ou sur la tête).
@export var chapeau := true:
	set(v):
		chapeau = v
		if is_inside_tree():
			_construire()
@export var vitesse_marche := 2.0
@export var vitesse_course := 4.8
@export var force_saut := 4.6
@export var gravite := 12.0

const MODELE_BLENDER := "res://modeles/tom.glb"
const MODELE_IA := "res://modeles/tom_h3d.glb"   # Tom d'Hyper3D (18/12/2026) ; l'ancien tom_ia.glb (Hunyuan) reste dans le dépôt
## Taille de Tom chapeau compris (comme l'ancien modèle), et celle du fichier exporté de Blender.
## 1,77 m : mesuré sur l'image de gameplay (Tom y paraît 10 % plus grand que Huck), 02/12/2026.
const HAUTEUR := 1.77
const HAUTEUR_MODELE_IA := 1.16
const PEAU := Color(0.98, 0.79, 0.63)
const CHEVEUX := Color(0.47, 0.21, 0.13)
const CHEMISE := Color(0.93, 0.84, 0.62)
const PANTALON := Color(0.15, 0.24, 0.64)
const CHAPEAU := Color(0.96, 0.78, 0.25)   # paille jaune (image de gameplay)
const RUBAN := Color(0.50, 0.27, 0.16)

var _modele: Node3D
var _pieces := {}
## Modèle animé (fait par IA) : son lecteur d'animations, et l'action en cours (peindre, tirer...).
var _anim: AnimationPlayer
var _action := ""
var _action_restante := 0.0
var _action_suite := ""
var _suite_sans_fin := false
var _ombre: MeshInstance3D

## Vie (barre verte) et endurance (barre bleue, se vide quand Tom court).
var vie := 0.85
var endurance := 1.0
## Faux pendant un dialogue : Tom ne bouge plus.
var peut_bouger := true
## Faux dans la maison (portes_polly.gd) : un saut le posait sur les tables, les lits et la rambarde, ou le coinçait.
var peut_sauter := true
## Vrai quand un trajet guidé le déplace (marches de la cabane, cabane_huck.gd) : ni gravité, ni commandes.
var en_trajet := false
## Le pinceau, le lance-pierre ou la canne dans sa main (outils_main.gd).
var outils: OutilsMain
var _essouffle := false


func _ready() -> void:
	floor_snap_length = 0.6  # colle au sol dans les descentes (collines)
	_construire()
	if Engine.is_editor_hint():
		return
	collision_layer = 2  # Tom est sur sa propre couche : la caméra passe à travers lui.
	collision_mask = 1 | 8  # 8 : murs invisibles du quai, que la caméra traverse


# --------------------------------------------------------------------------
# Déplacement
# --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if en_trajet:
		_en_l_air = false
		ModelePersonnage.placer_ombre(self, _ombre)
		return
	var entree := Input.get_vector("gauche", "droite", "avancer", "reculer")
	if not peut_bouger or _action_restante > 0.0:
		entree = Vector2.ZERO
	var dir := Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam:
		# On avance dans la direction où regarde la caméra.
		var avant := -cam.global_basis.z
		avant.y = 0.0
		avant = avant.normalized()
		var droite := cam.global_basis.x
		droite.y = 0.0
		droite = droite.normalized()
		dir = droite * entree.x - avant * entree.y
		if dir.length() > 1.0:
			dir = dir.normalized()

	# Courir vide l'endurance ; à zéro, Tom est essoufflé jusqu'à reprendre un peu de souffle.
	var court := Input.is_action_pressed("courir") and dir != Vector3.ZERO and not _essouffle
	if court:
		endurance = maxf(endurance - delta * 0.12, 0.0)
		if endurance <= 0.0:
			_essouffle = true
	else:
		endurance = minf(endurance + delta * 0.2, 1.0)
		if endurance > 0.3:
			_essouffle = false
	var cible := vitesse_course if court else vitesse_marche
	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	var accel := 18.0 if dir != Vector3.ZERO else 14.0
	if not is_on_floor():
		accel *= 0.35
	horiz = horiz.move_toward(dir * cible, accel * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z

	if is_on_floor():
		if peut_bouger and peut_sauter and _action_restante <= 0.0 and Input.is_action_just_pressed("sauter"):
			velocity.y = force_saut
	else:
		velocity.y -= gravite * delta
	move_and_slide()

	# Tom se tourne vers où il va (son modèle regarde vers -Z).
	if dir.length() > 0.1:
		var angle := atan2(-dir.x, -dir.z)
		_modele.rotation.y = lerp_angle(_modele.rotation.y, angle, 1.0 - exp(-12.0 * delta))

	if _anim:
		_choisir_animation(delta, horiz.length())
		_montrer_outil()
	else:
		ModelePersonnage.animer(_pieces, delta, horiz.length(), is_on_floor(), vitesse_marche, vitesse_course)
	ModelePersonnage.placer_ombre(self, _ombre)


# --------------------------------------------------------------------------
# Animations du modèle fait par IA (Mixamo)
# --------------------------------------------------------------------------

## Fondu entre deux animations (secondes).
const FONDU := 0.2
## Vitesse de Tom quand l'animation « marcher » / « courir » est jouée à vitesse normale.
## (affichées par outils/blender/animer_enfant.py, en mètres du modèle : le pied au sol ne patine pas).
const VITESSE_ANIM_MARCHE := 1.149 * HAUTEUR / HAUTEUR_MODELE_IA
const VITESSE_ANIM_COURSE := 2.807 * HAUTEUR / HAUTEUR_MODELE_IA
## Vitesse en dessous de laquelle Tom amortit son saut en pliant les genoux (sinon il repart en marchant ou en courant).
const VITESSE_AMORTI := 0.8
var _en_l_air := false
## Durée de l'animation enchaînée après une action (ex. attendre que ça morde).
const DUREE_SUITE := 4.0


func _choisir_animation(delta: float, vitesse: float) -> void:
	if _action == "atterrir" and vitesse > VITESSE_AMORTI:
		_action_restante = 0.0   # il repart : on n'attend pas la fin de l'amorti
	if _action_restante > 0.0:
		_action_restante -= delta
		if _action_restante <= 0.0 and _action_suite != "":
			_lancer(_action_suite)
			_action = _action_suite
			_action_suite = ""
			_action_restante = INF if _suite_sans_fin else DUREE_SUITE
		return
	_action = ""
	var nom := "attendre"
	var allure := 1.0
	if is_on_floor() and _en_l_air:
		_en_l_air = false
		if vitesse < VITESSE_AMORTI and _anim.has_animation("atterrir"):
			_action = "atterrir"
			_action_restante = _anim.get_animation("atterrir").length - 0.1
			_anim.speed_scale = 1.0
			_anim.play("atterrir", 0.06)
			return
	if not is_on_floor():
		nom = "sauter"
		_en_l_air = true
	elif vitesse > (vitesse_marche + vitesse_course) * 0.5:
		nom = "courir"
		allure = vitesse / VITESSE_ANIM_COURSE
	elif vitesse > 0.15:
		nom = "marcher"
		allure = vitesse / VITESSE_ANIM_MARCHE
	elif not peut_bouger:
		nom = "attendre"   # pendant un dialogue, Tom écoute (à deux, les gestes faisaient fouillis)
	_anim.speed_scale = clampf(allure, 0.5, 1.8)
	if _anim.current_animation != nom:
		_lancer(nom)


func _lancer(nom: String) -> void:
	_anim.play(nom, 0.08 if nom == "sauter" else FONDU)


## Joue une action (peindre, tirer, pecher, parler) pendant « duree » secondes ;
## Tom ne bouge pas pendant ce temps. « regarder » : point vers lequel il se tourne.
## « suite » : animation enchaînée à la fin (ex. attendre que ça morde après le lancer),
## pendant DUREE_SUITE, ou jusqu'à finir_action() si « sans_fin ».
func jouer_action(nom: String, duree := -1.0, regarder = null, suite := "", sans_fin := false) -> void:
	if _anim == null or not _anim.has_animation(nom):
		return
	if regarder is Vector3:
		var d: Vector3 = (regarder - global_position) * Vector3(1, 0, 1)
		if d.length() > 0.01:
			_modele.rotation.y = atan2(-d.x, -d.z)
	_action = nom
	_action_restante = duree if duree > 0.0 else _anim.get_animation(nom).length
	_action_suite = suite
	_suite_sans_fin = sans_fin
	_anim.speed_scale = 1.0
	_anim.play(nom, FONDU)
	_anim.seek(0.0, true)
	_montrer_outil()


## Arrête l'action en cours (ex. la pêche, qui dure tant qu'on ne bouge pas).
func finir_action() -> void:
	_action_restante = 0.0
	_action_suite = ""
	_action = ""
	_montrer_outil()


## Vrai pendant une action (peindre, tirer, pêcher) : on n'en commence pas une autre.
func occupe() -> bool:
	return en_trajet or (_action_restante > 0.0 and _action != "atterrir")


## Se tourne doucement vers un point (celui à qui il parle, sa prise à montrer).
func se_tourner(point: Vector3, duree := 0.35) -> void:
	var d := (point - global_position).slide(Vector3.UP)
	if d.length() > 0.05:
		var angle := _modele.rotation.y + wrapf(atan2(-d.x, -d.z) - _modele.rotation.y, -PI, PI)
		create_tween().tween_property(_modele, "rotation:y", angle, duree).set_trans(Tween.TRANS_SINE)


## Glisse d'un pas vers un point (se placer devant la palissade), sans jouer la marche.
func se_placer(point: Vector3) -> void:
	var t := create_tween()
	t.tween_property(self, "global_position", Vector3(point.x, global_position.y, point.z), 0.25).set_trans(Tween.TRANS_SINE)


const OUTIL_DE := {peindre = "pinceau", tirer = "lance_pierre", pecher_lancer = "canne", pecher_attendre = "canne"}


func _montrer_outil() -> void:
	if outils:
		outils.montrer(OUTIL_DE.get(_action, "") if _action_restante > 0.0 else "")


# --------------------------------------------------------------------------
# Fabrication du modèle (voir modele_personnage.gd)
# --------------------------------------------------------------------------

func _construire() -> void:
	for nom in ["Modele", "Ombre"]:
		var ancien := get_node_or_null(nom)
		if ancien:
			remove_child(ancien)
			ancien.free()
	# Le modèle fait par IA, avec squelette et animations (docs/05-personnages-3d.md).
	if ResourceLoader.exists(MODELE_IA):
		var p := ModelePersonnage.charger_anime(self, MODELE_IA, HAUTEUR / HAUTEUR_MODELE_IA)
		_modele = p.modele
		_anim = p.anim
		_pieces = {}
		_ombre = ModelePersonnage.creer_ombre(self)
		if not Engine.is_editor_hint():
			if outils:
				outils.queue_free()
			outils = OutilsMain.new()
			outils.squelette = _modele.find_children("*", "Skeleton3D", true, false)[0]
			outils.anim = _anim
			outils.modele = _modele
			add_child(outils)
		return
	_anim = null
	# Le modèle sculpté avec Blender (outils/blender/tom.py), s'il existe.
	if ResourceLoader.exists(MODELE_BLENDER):
		_pieces = ModelePersonnage.charger(self, MODELE_BLENDER, chapeau)
		_modele = _pieces.modele
		_ombre = ModelePersonnage.creer_ombre(self)
		return
	var tenue := {
		peau = PEAU, cheveux = CHEVEUX, haut = CHEMISE, bas = PANTALON,
		style_cheveux = "boucles", type_bas = "pantalon", bretelles = "croisees",
	}
	if chapeau:
		tenue.chapeau = "paille"
		tenue.couleur_chapeau = CHAPEAU
		tenue.ruban = RUBAN
	_pieces = ModelePersonnage.construire(self, tenue)
	_modele = _pieces.modele
	_ombre = ModelePersonnage.creer_ombre(self)


## Direction dans laquelle Tom regarde (à plat).
func direction_regard() -> Vector3:
	return -_modele.global_basis.z.slide(Vector3.UP).normalized()
