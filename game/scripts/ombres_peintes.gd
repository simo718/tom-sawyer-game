class_name OmbresPeintes
extends Node3D
## Ombres portées « peintes » : les maisons, la véranda, les palissades et les arbres
## projettent des ombres lavande à bord net, comme sur les fonds de la série.
##
## Les lumières de Godot ne marchent pas sur le Mac du projet : on fabrique donc
## nous-mêmes une « carte d'ombres », une image du décor vue depuis le soleil.
## Elle est calculée UNE SEULE FOIS au chargement (le décor ne bouge pas),
## ce qui ne coûte presque rien ensuite.

## Couche d'affichage réservée aux copies qui servent à calculer la carte.
## La caméra du joueur ne la voit pas.
const COUCHE := 20
const SHADER_CARTE := preload("res://shaders/ombre_carte.gdshader")

## Zone couverte par les ombres (carré centré sur « centre », en mètres).
@export var centre := Vector3(0, 0, 5)
@export var taille := 100.0
## Finesse de la carte (pixels de côté). 2048 = un pixel tous les 5 cm environ.
@export var resolution := 2048

var _materiaux := {}


## « sources » : les objets du décor qui projettent une ombre.
func preparer(sources: Array[MeshInstance3D]) -> void:
	var dir: Vector3 = ProjectSettings.get_setting("shader_globals/direction_soleil")["value"]
	var soleil := dir.normalized()

	var vp := SubViewport.new()
	vp.name = "CarteOmbres"
	vp.size = Vector2i(resolution, resolution)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(vp)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = taille
	cam.near = 1.0
	cam.far = 400.0
	cam.cull_mask = 1 << (COUCHE - 1)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	vp.add_child(cam)
	var haut := Vector3.UP if absf(soleil.y) < 0.95 else Vector3.FORWARD
	cam.global_transform = Transform3D(Basis.looking_at(-soleil, haut), centre + soleil * 150.0)

	for src in sources:
		var copie := MeshInstance3D.new()
		copie.mesh = src.mesh
		copie.layers = 1 << (COUCHE - 1)
		copie.material_override = _materiau_carte(src.material_override)
		src.add_child(copie)

	RenderingServer.global_shader_parameter_set("ombre_carte", vp.get_texture())
	RenderingServer.global_shader_parameter_set("ombre_centre", centre)
	RenderingServer.global_shader_parameter_set("ombre_axe_x", cam.global_basis.x)
	RenderingServer.global_shader_parameter_set("ombre_axe_y", -cam.global_basis.y)
	RenderingServer.global_shader_parameter_set("ombre_soleil", soleil)
	RenderingServer.global_shader_parameter_set("ombre_taille", taille)
	RenderingServer.global_shader_parameter_set("ombre_active", 1.0)


## Le feuillage bosselé garde ses bosses dans la carte (sinon l'ombre ne collerait pas).
func _materiau_carte(source: Material) -> ShaderMaterial:
	var relief := 0.0
	var frequence := 1.6
	if source is ShaderMaterial:
		var r = source.get_shader_parameter("relief")
		var f = source.get_shader_parameter("frequence_relief")
		relief = r if r != null else 0.0
		frequence = f if f != null else 1.6
	var cle := "%f/%f" % [relief, frequence]
	if not _materiaux.has(cle):
		var m := ShaderMaterial.new()
		m.shader = SHADER_CARTE
		m.set_shader_parameter("relief", relief)
		m.set_shader_parameter("frequence_relief", frequence)
		_materiaux[cle] = m
	return _materiaux[cle]
