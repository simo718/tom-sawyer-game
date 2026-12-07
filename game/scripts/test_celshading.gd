extends Node3D
## Scène de test du cel-shading.
## - Flèches / ZQSD : faire tourner la caméra autour de la scène.
## - Lancement avec « -- --capture=chemin.png » : prend une image et quitte (sert aux tests automatiques).

@onready var pivot: Node3D = $PivotCamera
@onready var camera: Camera3D = $PivotCamera/Camera3D

var _capture_chemin := ""


func _ready() -> void:
	# Caméra : en recul, légèrement en hauteur, regarde Tom.
	camera.position = Vector3(0, 2.6, 6.5)
	camera.look_at(Vector3(0, 1.2, -1))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_chemin = arg.trim_prefix("--capture=")
	if _capture_chemin != "":
		_capturer()


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		pivot.rotate_y(delta * 1.2)
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		pivot.rotate_y(-delta * 1.2)


func _capturer() -> void:
	for i in 30:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_capture_chemin)
	print("Capture enregistrée : ", _capture_chemin)
	get_tree().quit()
