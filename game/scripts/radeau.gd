class_name Radeau
extends Node3D
## Le radeau (E) : du bout du ponton à la crique de l'île Jackson et retour, avec un fondu au noir. Huck et le chien montent aussi.

## Sur le ponton, là où l'on embarque, et le radeau amarré à côté.
const EMBARCADERE := Vector3(40.0, 0.42, -43.0)
const AMARRE := Vector3(43.0, 0.10, -43.0)

var jeu: Node
var tom: CharacterBody3D
var huck: Pnj
var chien: Chien
var camera: Node3D
var cour: Node3D

var en_passage := false
var _voile: ColorRect


func _ready() -> void:
	var calque := CanvasLayer.new()
	calque.layer = 5
	add_child(calque)
	_voile = ColorRect.new()
	_voile.color = Color(0, 0, 0, 0)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(_voile)
	var g: StaticBody3D = cour._groupe("RadeauAmarre", Vector3.ZERO, 0.0)
	Village.accessoire(cour, g, "radeau", AMARRE, 90.0, Vector3.ZERO, 1.15)


## Ce que la touche E propose ici ({} = rien).
func invite() -> Dictionary:
	if en_passage or not tom.is_on_floor() or tom.occupe():
		return {}
	for aller: bool in [true, false]:
		var q := EMBARCADERE if aller else QuartierFleuve.crique()
		if Vector2(tom.global_position.x - q.x, tom.global_position.z - q.z).length() < 2.0 and absf(tom.global_position.y - q.y) < 1.2:
			return {texte = "Aller sur l'île" if aller else "Rentrer au village", position = q + Vector3(0, 2.1, 0), aller = aller}
	return {}


func agir(aller: bool) -> void:
	if en_passage:
		return
	en_passage = true
	tom.velocity = Vector3.ZERO
	tom.en_trajet = true
	jeu._peche.annuler()
	jeu._son("plouf", null, -10.0)
	var t := create_tween()
	t.tween_property(_voile, "color:a", 1.0, 0.3)
	await t.finished
	var ou: Vector3 = QuartierFleuve.crique() if aller else EMBARCADERE
	var vers := Vector3(-0.4, 0, -1.0).normalized() if aller else Vector3(0, 0, 1)
	tom.global_position = ou + Vector3(0, 0.15, 0)
	tom._modele.rotation.y = atan2(-vers.x, -vers.z)
	huck.global_position = ou + vers * 1.3 + Vector3(0.6, 0.3, 0)
	chien.global_position = ou + vers * 1.3 - Vector3(0.6, -0.3, 0)
	huck.velocity = Vector3.ZERO
	chien.velocity = Vector3.ZERO
	camera.lacet = atan2(-vers.x, -vers.z)
	camera.placer_immediatement()
	for i in 3:
		await get_tree().physics_frame
	t = create_tween()
	t.tween_property(_voile, "color:a", 0.0, 0.4)
	await t.finished
	tom.en_trajet = false
	en_passage = false
