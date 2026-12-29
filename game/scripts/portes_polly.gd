extends Node3D
## Les portes de la maison de Tom (29/12/2026) : E pour entrer et sortir, avec un fondu au noir. L'intérieur est un lieu à part,
## loin du village (interieur_polly.gd). Dedans : caméra en « maison de poupée », Huck et le chien attendent dehors, carte cachée,
## outils rangés. Ajouté par jeu.gd (à l'origine du monde : l'intérieur se place lui-même).

const SCRIPT_INTERIEUR := "res://scripts/interieur_polly.gd"
## Distance à une porte à partir de laquelle E la propose.
const PORTEE := 1.1
## La vue dans chaque pièce (noms de interieur_polly.gd) : [groupe, recul de la caméra, meilleur angle en degrés].
## NAN : on ne tourne pas (le passage étroit). Changer de groupe = entrer dans une pièce.
const VUES_PIECES := {
	salon = ["salon", 4.4, 20.0], niche = ["salon", 4.4, 20.0], cuisine = ["cuisine", 4.4, -25.0],
	couloir = ["couloir", 3.4, 180.0], cage = ["couloir", 3.4, 180.0],
	palier = ["palier", 3.4, 115.0], galerie = ["palier", 3.4, NAN], passage = ["palier", 3.4, NAN], passage2 = ["palier", 3.4, NAN],
	polly = ["polly", 3.4, 45.0], tom = ["tom", 3.8, -50.0],
}
## La visée va de Tom vers le milieu de la pièce : cette part du chemin, et pas plus de tant de mètres.
const VERS_LE_CENTRE := 0.35
const CENTRE_MAX := 1.2
## Temps pendant lequel la caméra tourne vers le meilleur angle avant de rendre la main.
const DUREE_TOUR := 1.0
## Où Huck et le chien attendent, près de chaque porte (repère de la maison extérieure : façade vers +z).
const ATTENTE := {
	entree = [Vector3(-1.1, 0, 3.5), Vector3(1.4, 0, 3.6)],       # au pied des marches (Tante Polly est plus à droite)
	cuisine = [Vector3(-4.7, 0, -10.0), Vector3(-4.8, 0, -11.2)],  # dans la cour, au bord du porche
	balcon = [Vector3(-4.4, 0, -12.6), Vector3(-4.6, 0, -11.5)],   # au pied de l'escalier extérieur
}

var jeu: Node
var tom: CharacterBody3D
var huck: Pnj
var chien: Chien
var camera: Node3D
var cour: Node3D
var hud: Hud
var cabane: CabaneHuck

var interieur: Node3D          # null si le script de l'intérieur manque : les portes restent fermées
var dedans := false
var en_passage := false
var _porte := {}               # la dernière porte prise
var _voile: ColorRect
var _monde_cache: Array[Node3D] = []
var _chien_face_camera := false
## Sorti par le balcon : Huck et le chien restent au pied de l'escalier tant que Tom est sur la terrasse.
var _attendent_en_bas := false
var _piece := ""          # la pièce où est Tom (nom de interieur_polly.gd)
var _cap_en_attente := NAN
var _temps_tour := 0.0


func _ready() -> void:
	process_priority = 1   # après la caméra : les murs s'effacent selon sa place de cette image
	if ResourceLoader.exists(SCRIPT_INTERIEUR):
		interieur = load(SCRIPT_INTERIEUR).new()
		interieur.name = "InterieurPolly"
		add_child(interieur)
		interieur.montrer(false)
	var calque := CanvasLayer.new()
	calque.layer = 5   # au-dessus de l'interface (3), sous le menu de pause (10)
	add_child(calque)
	_voile = ColorRect.new()
	_voile.color = Color(0, 0, 0, 0)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(_voile)


func porte(id: String) -> Dictionary:
	for p: Dictionary in interieur.PORTES:
		if p.id == id:
			return p
	return interieur.PORTES[0]


func _base_maison() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(cour.MAISON_ROT))


## Point du monde où Tom arrive devant une porte (dedans ou dehors).
func point(p: Dictionary, cote_dedans: bool) -> Vector3:
	if cote_dedans:
		return interieur.to_global(p.dedans)
	return cour.MAISON_CENTRE + _base_maison() * p.dehors


## La direction où il regarde en arrivant (il tourne le dos à la porte).
func _regard(p: Dictionary, cote_dedans: bool) -> Vector3:
	var d: Vector3 = interieur.global_basis * p.vers_dedans if cote_dedans else _base_maison() * p.vers_dehors
	return (d * Vector3(1, 0, 1)).normalized()


## Ce que la touche E propose ici ({} = rien).
func invite() -> Dictionary:
	if interieur == null or en_passage or not tom.is_on_floor() or tom.occupe():
		return {}
	var choix := {}
	var pres := PORTEE
	for p: Dictionary in interieur.PORTES:
		var q := point(p, dedans)
		var d := tom.global_position - q
		var plat := Vector2(d.x, d.z).length()
		if plat < pres and absf(d.y) < 0.8:
			pres = plat
			# Dedans, la caméra plonge : l'invite se met au-dessus du chapeau, jamais sur le visage.
			var ou: Vector3 = tom.global_position + Vector3(0, 2.2, 0) if dedans else q - _regard(p, dedans) * 0.55 + Vector3(0, 1.85, 0)
			choix = {texte = "Sortir" if dedans else "Entrer", position = ou, porte = p.id}
	return choix


## Franchit la porte « id » : fondu au noir, changement de lieu, retour de l'image.
func agir(id: String) -> void:
	if interieur == null or en_passage:
		return
	en_passage = true
	var p := porte(id)
	var entrer := not dedans
	tom.velocity = Vector3.ZERO
	tom.en_trajet = true   # ni commandes, ni gravité, ni outils pendant le passage
	jeu._peche.annuler()
	jeu._son("pinceau", null, -16.0)
	var t := create_tween()
	t.tween_property(_voile, "color:a", 1.0, 0.22)
	await t.finished
	_placer(p, entrer)
	for i in 3:
		await get_tree().physics_frame
	t = create_tween()
	t.tween_property(_voile, "color:a", 0.0, 0.28)
	await t.finished
	tom.en_trajet = false
	en_passage = false


func _placer(p: Dictionary, entrer: bool) -> void:
	_porte = p
	_mode(entrer)
	tom.global_position = point(p, entrer) + Vector3(0, 0.04, 0)
	tom.velocity = Vector3.ZERO
	var vers := _regard(p, entrer)
	tom._modele.rotation.y = atan2(-vers.x, -vers.z)
	_attendre_dehors(p)
	if entrer:
		_attendent_en_bas = false
		camera.lacet = atan2(-vers.x, -vers.z)
		_voir_la_piece(true)
	else:
		camera.lacet = _lacet_dehors(vers)
		if p.id == "balcon":
			_attendent_en_bas = true
		else:
			_suivre()
	camera.placer_immediatement()


## En sortant, la caméra se met derrière Tom s'il y a la place ; sinon (le mur de la porte) sur le côté.
func _lacet_dehors(vers: Vector3) -> float:
	var devant := atan2(-vers.x, -vers.z)
	var depart := tom.global_position + Vector3.UP * 1.6
	var meilleur := devant
	var long := -1.0
	for ecart: float in [0.0, PI * 0.5, -PI * 0.5, PI * 0.72, -PI * 0.72, PI]:
		var l := devant + ecart
		var r := PhysicsRayQueryParameters3D.create(depart, depart + Vector3(sin(l), 0.08, cos(l)) * camera.distance, 1)
		r.exclude = [tom.get_rid()]
		var choc := tom.get_world_3d().direct_space_state.intersect_ray(r)
		var libre: float = camera.distance if choc.is_empty() else depart.distance_to(choc.position)
		if libre > 2.8:
			return l
		if libre > long:
			long = libre
			meilleur = l
	return meilleur


## Tout ce qui change entre dedans et dehors.
func _mode(oui: bool) -> void:
	if oui == dedans:
		return
	dedans = oui
	_piece = ""
	_cap_en_attente = NAN
	_temps_tour = 0.0
	camera.molette = 0.0
	interieur.montrer(oui)
	camera.mode_dedans(oui)
	tom.peut_sauter = not oui
	hud.dedans = oui
	cabane.process_mode = Node.PROCESS_MODE_DISABLED if oui else Node.PROCESS_MODE_INHERIT   # sinon elle rappelle le chien
	if jeu._sons:
		jeu._sons.interieur(oui)
	# Le village n'est pas dessiné : on ne doit rien voir autour de la maison de poupée (le soleil reste, pour les personnages).
	if oui:
		_monde_cache.clear()
		for n in cour.get_children():
			if n is Node3D and n.visible and not n is Light3D:
				n.visible = false
				_monde_cache.append(n)
	else:
		for n in _monde_cache:
			if is_instance_valid(n):
				n.visible = true
		_monde_cache.clear()


## Huck et le chien vont attendre près de la porte « p » : plus de guide, donc jamais ramenés auprès de Tom.
func _attendre_dehors(p: Dictionary) -> void:
	if chien.guide != null or chien.face_camera:
		_chien_face_camera = chien.face_camera
	huck.arreter()
	huck.guide = null
	chien.guide = null
	chien.face_camera = false
	var lieux: Array = ATTENTE.get(p.id, ATTENTE.entree)
	var vers_porte := point(p, false)
	huck.global_position = cour.MAISON_CENTRE + _base_maison() * lieux[0] + Vector3(0, 0.05, 0)
	chien.global_position = cour.MAISON_CENTRE + _base_maison() * lieux[1] + Vector3(0, 0.05, 0)
	huck.velocity = Vector3.ZERO
	chien.velocity = Vector3.ZERO
	huck.regarder(vers_porte)
	var d := vers_porte - chien.global_position
	chien._modele.rotation.y = atan2(-d.x, -d.z)


func _suivre() -> void:
	_attendent_en_bas = false
	huck.guide = tom
	chien.guide = tom
	chien.face_camera = _chien_face_camera


## Ce que la sauvegarde doit ajouter quand on est dedans. « position » reste la porte côté village : sûre dans tous les cas.
func completer_sauvegarde(d: Dictionary) -> void:
	if not dedans:
		return
	var dehors := point(_porte, false)
	var ici := interieur.to_local(tom.global_position)
	d.position = [dehors.x, dehors.y, dehors.z]
	d.dedans = [ici.x, ici.y, ici.z]
	d.porte = _porte.id
	d.tangage = camera.tangage_dehors()
	d.tangage_dedans = camera.tangage


## Partie enregistrée dans la maison : Tom y revient au même endroit (ou devant la porte s'il n'y a plus de plancher là).
func reprendre(ici: Array, id: String, tangage := NAN) -> void:
	if interieur == null or ici.size() != 3:
		return
	_porte = porte(id)
	_mode(true)
	_attendre_dehors(_porte)
	tom.global_position = interieur.to_global(Vector3(ici[0], ici[1], ici[2])) + Vector3(0, 0.04, 0)
	tom.velocity = Vector3.ZERO
	if is_finite(tangage):
		camera.tangage = clampf(tangage, -1.2, -0.25)
	var lacet: float = camera.lacet
	_voir_la_piece(true)
	camera.lacet = lacet   # on garde l'angle enregistré
	camera.placer_immediatement()
	for i in 3:
		await get_tree().physics_frame
	if not _bien_pose():
		tom.global_position = point(_porte, true) + Vector3(0, 0.04, 0)
		camera.placer_immediatement()


## Vrai si Tom est dans la maison, un plancher sous les pieds et rien à travers le corps.
func _bien_pose() -> bool:
	if not interieur.dans_la_maison_dedans(tom.global_position):
		return false
	var espace := tom.get_world_3d().direct_space_state
	var r := PhysicsRayQueryParameters3D.create(tom.global_position + Vector3.UP * 0.4, tom.global_position + Vector3.DOWN * 0.8, 1)
	r.exclude = [tom.get_rid()]
	if espace.intersect_ray(r).is_empty():
		return false
	var forme: CollisionShape3D = tom.find_children("*", "CollisionShape3D", true, false)[0]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme.shape
	q.transform = forme.global_transform.translated(Vector3(0, 0.3, 0))
	q.collision_mask = 1
	q.exclude = [tom.get_rid()]
	return espace.intersect_shape(q, 1).is_empty()


## La pièce sous les pieds de Tom. On n'en change que franchement entré (25 cm), pas en restant sur un seuil.
func _trouver_piece() -> String:
	var t := interieur.to_local(tom.global_position)
	var pieces: Dictionary = interieur._s
	var marge := 0.0 if _piece == "" else 0.25
	var sur := func(nom: String, m: float) -> bool:
		var b: AABB = pieces[nom]
		return t.x > b.position.x + m and t.x < b.end.x - m and t.z > b.position.z + m and t.z < b.end.z - m \
				and t.y > b.position.y - 0.3 and t.y < b.end.y - 0.2
	if _piece != "" and sur.call(_piece, 0.0) and not (_piece == "cage" and t.y > 2.6):
		return _piece
	for nom: String in VUES_PIECES:
		if pieces.has(nom) and not (nom == "cage" and t.y > 2.6) and sur.call(nom, marge):
			return nom
	return _piece


## Recul et meilleur angle quand Tom entre dans une pièce, visée tirée vers son milieu.
func _voir_la_piece(tout_de_suite: bool, delta := 0.0) -> void:
	var nom := _trouver_piece()
	if nom == "":
		return
	var vue: Array = VUES_PIECES[nom]
	if nom != _piece:
		var nouvelle: bool = _piece == "" or VUES_PIECES[_piece][0] != vue[0]
		_piece = nom
		if nouvelle:
			camera.distance = clampf(vue[1] + camera.molette, 3.0, 6.5)
			camera.bougee = false
			camera.cap_voulu = NAN
			_temps_tour = 0.0
			_cap_en_attente = deg_to_rad(vue[2]) if not is_nan(vue[2]) else NAN
	var b: AABB = interieur._s[nom]
	var t := interieur.to_local(tom.global_position)
	var vers := Vector3(b.get_center().x - t.x, 0, b.get_center().z - t.z)
	var voulu := (vers * VERS_LE_CENTRE).limit_length(CENTRE_MAX)
	if tout_de_suite:
		camera.decalage = voulu
		if not is_nan(_cap_en_attente):
			camera.lacet = _cap_en_attente
			_cap_en_attente = NAN
		return
	camera.decalage = camera.decalage.lerp(voulu, 1.0 - exp(-3.0 * delta))
	if camera.bougee:
		_cap_en_attente = NAN
	# Le tour attend que le joueur lâche les touches : tourner pendant qu'il avance dévierait sa marche.
	if not is_nan(_cap_en_attente) and Input.get_vector("gauche", "droite", "avancer", "reculer") == Vector2.ZERO:
		camera.cap_voulu = _cap_en_attente
		_cap_en_attente = NAN
		_temps_tour = DUREE_TOUR
	elif _temps_tour > 0.0:
		_temps_tour -= delta
		if _temps_tour <= 0.0 or Input.get_vector("gauche", "droite", "avancer", "reculer") != Vector2.ZERO:
			_temps_tour = 0.0
			camera.cap_voulu = NAN


func _process(delta: float) -> void:
	if dedans:
		if not en_passage:
			_voir_la_piece(false, delta)
		interieur.voir(camera.get_node("Bras/Camera3D").global_position, tom.global_position)


func _physics_process(_delta: float) -> void:
	if en_passage:
		return
	if dedans and tom.global_position.y < interieur.global_position.y - 2.0:   # tombé à travers le plancher
		tom.global_position = point(_porte, true) + Vector3(0, 0.1, 0)
		tom.velocity = Vector3.ZERO
	elif not dedans and _attendent_en_bas and tom.is_on_floor() \
			and (tom.global_position.y < 1.2 or tom.global_position.distance_to(point(_porte, false)) > 9.0):
		_suivre()
