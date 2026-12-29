extends Node3D
## Caméra qui suit Tom par-derrière (vue « à la troisième personne »).
## - Souris (après un clic dans la fenêtre) ou stick droit : tourner autour de Tom.
## - Molette : rapprocher / éloigner.  - Échap : menu de pause, qui libère la souris.
## Le « bras » (SpringArm3D) raccourcit tout seul quand un mur passe derrière Tom.

@export var cible: NodePath
## Réglages calqués sur l'image de gameplay : caméra à hauteur d'épaule, presque horizontale,
## horizon au milieu, chapeau de Tom à hauteur de l'horizon, pieds près du bas de l'écran.
## 3,95 m : Tom aussi loin de la caméra que sur l'image de gameplay.
@export var distance := 3.6
@export var hauteur_visee := 1.6
## Distance à ne pas dépasser ici (la petite pièce de la cabane de Huck).
var limite := INF
## Direction vers laquelle la caméra se tourne doucement toute seule (NAN : aucune) : la montée à la cabane, Huck assis.
var cap_voulu := NAN
@export var sensibilite_souris := 0.0035
@export var vitesse_manette := 2.5

## Celui à qui Tom parle : la caméra se centre entre eux deux, un peu plus bas, pour laisser la place à la boîte de dialogue.
var interlocuteur: Node3D

## Angle minimal entre le regard de la caméra et la ligne Tom - interlocuteur.
const ANGLE_DIALOGUE := 0.95

## Rotation horizontale (lacet) et verticale (tangage), en radians.
var lacet := 0.0
var tangage := -0.08  # horizon mesuré sur l'image : juste au-dessus du chapeau de Tom (-0,115 : 25 px trop haut) ; -0.03 jusqu'au 22/12/2026 : l'horizon passait derrière les têtes ; sur l'image il est au-dessus

@onready var _bras: SpringArm3D = $Bras
@onready var _cible: Node3D = get_node(cible)


func _ready() -> void:
	top_level = true
	placer_immediatement()


func placer_immediatement() -> void:
	global_position = _cible.global_position + Vector3.UP * hauteur_visee
	rotation = Vector3(tangage, lacet, 0.0)
	_bras.spring_length = distance


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			MOUSE_BUTTON_WHEEL_UP:
				distance = clampf(distance - 0.4, 2.0, 9.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				distance = clampf(distance + 0.4, 2.0, 9.0)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		lacet -= event.relative.x * sensibilite_souris
		tangage -= event.relative.y * sensibilite_souris


func _process(delta: float) -> void:
	var stick := Input.get_vector("camera_gauche", "camera_droite", "camera_haut", "camera_bas")
	lacet -= stick.x * vitesse_manette * delta
	tangage -= stick.y * vitesse_manette * delta
	tangage = clampf(tangage, -1.1, 0.35)
	if is_finite(cap_voulu):
		lacet += wrapf(cap_voulu - lacet, -PI, PI) * (1.0 - exp(-3.0 * delta))
	elif interlocuteur:
		# Vu dans l'axe, Tom cache celui qui lui parle : la caméra glisse sur le côté jusqu'à les voir tous les deux.
		var vers := interlocuteur.global_position - _cible.global_position
		var ecart := wrapf(atan2(-vers.x, -vers.z) - lacet, -PI, PI)
		if absf(ecart) < ANGLE_DIALOGUE:
			var voulu := ANGLE_DIALOGUE * (1.0 if ecart >= 0.0 else -1.0)
			lacet += (ecart - voulu) * (1.0 - exp(-3.0 * delta))
	rotation = Vector3(tangage, lacet, 0.0)

	var but := _cible.global_position + Vector3.UP * hauteur_visee
	if interlocuteur and interlocuteur.global_position.distance_to(_cible.global_position) < 6.0:
		but = _cible.global_position.lerp(interlocuteur.global_position, 0.5) + Vector3.UP * (hauteur_visee - 0.45)
	global_position = global_position.lerp(but, 1.0 - exp((-4.0 if interlocuteur else -10.0) * delta))
	_bras.spring_length = lerpf(_bras.spring_length, minf(distance, limite), 1.0 - exp(-8.0 * delta))
