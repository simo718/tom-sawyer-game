extends Node3D
## Scène de test : vérifie que Godot fonctionne sur ce Mac.
## Le cube tourne tout seul. Flèches OU ZQSD pour le déplacer.
## Le message en haut affiche la dernière touche reçue (pour vérifier le clavier).

const VITESSE := 2.0

@onready var cube: MeshInstance3D = $Cube
@onready var message: Label = $Interface/Message


func _ready() -> void:
	message.text = "Clique dans cette image, puis utilise les flèches ou ZQSD"


func _process(delta: float) -> void:
	cube.rotate_y(delta * 0.8)

	var direction := Vector3.ZERO
	# Flèches, ou ZQSD sur clavier français (touches physiques W A S D).
	if Input.is_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		direction.x -= 1
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		direction.x += 1
	if Input.is_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		direction.z -= 1
	if Input.is_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		direction.z += 1

	cube.position += direction.normalized() * VITESSE * delta


func _input(event: InputEvent) -> void:
	# Affiche chaque touche reçue : si rien ne s'affiche, le jeu n'a pas le clavier.
	if event is InputEventKey and event.pressed:
		message.text = "Touche reçue : " + OS.get_keycode_string(event.keycode)
