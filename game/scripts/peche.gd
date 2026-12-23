class_name Peche
extends Node3D
## La pêche au bord du Mississippi (23/12/2026).
##   Clic droit avec la canne : Tom lance ; le bouchon flotte, de petites touches le font trembler, puis il plonge :
##   E (ou clic droit) à ce moment-là ferre le poisson. Trop tôt, la ligne remonte vide ; trop tard, il file.
##   Marcher range la canne. Les prises (nombre et record) sont dans « carnet », gardé par la sauvegarde.

enum {REPOS, LANCER, ATTENTE, MORD, PRISE}

## chance : poids du tirage ; taille : cm, du plus petit au plus grand.
const POISSONS := {
	chat = {nom = "Un poisson-chat", chance = 30, taille = [28, 75], couleur = Color(0.42, 0.44, 0.46), ventre = Color(0.86, 0.84, 0.76), mot = "Quelles moustaches !"},
	soleil = {nom = "Une perche-soleil", chance = 30, taille = [11, 24], couleur = Color(0.40, 0.56, 0.42), ventre = Color(0.95, 0.66, 0.25), mot = "Toute petite, mais toute dorée."},
	bass = {nom = "Un black-bass", chance = 18, taille = [25, 55], couleur = Color(0.40, 0.48, 0.26), ventre = Color(0.92, 0.90, 0.74), mot = "Il se défend bien !"},
	brochet = {nom = "Un brochet", chance = 10, taille = [45, 95], couleur = Color(0.36, 0.44, 0.24), ventre = Color(0.90, 0.88, 0.66), mot = "Attention aux dents !"},
	spatule = {nom = "Un poisson-spatule", chance = 5, taille = [80, 140], couleur = Color(0.46, 0.52, 0.58), ventre = Color(0.88, 0.88, 0.86), mot = "Huck ne va jamais me croire !"},
	botte = {nom = "Une vieille botte", chance = 7, taille = [30, 30], couleur = Color(0.40, 0.26, 0.17), ventre = Color(0.24, 0.16, 0.12), mot = "Il manque l'autre..."},
}
const NIVEAU_EAU := 0.06
## Temps pour ferrer quand le bouchon plonge (secondes).
const DELAI := 1.15

## Une prise vient d'être faite, ou un message doit s'afficher (jeu.gd).
signal prise(id: String, cm: int, record: bool)
signal message(texte: String)

var tom: CharacterBody3D
var cour: Node3D
## Fonction de jeu.gd : son(nom, position, volume).
var son: Callable
var etat := REPOS
## {id: {n, record}}
var carnet := {}
var rng := RandomNumberGenerator.new()

var _bouchon: Node3D
var _depart := Vector3.ZERO
var _but := Vector3.ZERO
var _t := 0.0
var _touche := 0.0        # moment où ça mord
var _fremis: Array[float] = []
var _poisson: Node3D


func _ready() -> void:
	rng.randomize()
	_bouchon = Node3D.new()
	_bouchon.visible = false
	_bouchon.scale = Vector3.ONE * 1.7  # à surveiller de loin
	add_child(_bouchon)
	var boule := SphereMesh.new()
	boule.radius = 0.065
	boule.height = 0.13
	boule.radial_segments = 12
	boule.rings = 6
	OutilsMain._piece(_bouchon, boule, Color(0.95, 0.94, 0.90), Vector3.ZERO, Vector3.ZERO, 0.008)
	OutilsMain._piece(_bouchon, OutilsMain._baton(0.045, 0.066, 0.06), Color(0.85, 0.20, 0.14), Vector3(0, 0.045, 0), Vector3.ZERO, 0.008)
	OutilsMain._piece(_bouchon, OutilsMain._baton(0.008, 0.008, 0.12), Color(0.30, 0.18, 0.12), Vector3(0, 0.12, 0), Vector3.ZERO, 0.0)


func active() -> bool:
	return etat != REPOS


## Où tombera le bouchon : devant Tom, un peu à droite pour qu'il ne le cache pas. null = pas d'eau assez près.
func _viser():
	var p := tom.global_position
	var cam := get_viewport().get_camera_3d()
	var vise := -cam.global_basis.z if cam else Vector3(0, 0, -1)
	var penche := clampf(vise.x / maxf(-vise.z, 0.35), -0.5, 0.5) if vise.z < 0.0 else 0.0
	var meilleur = null
	for ecart: float in [1.9, -1.9, 0.0, 3.5, -3.5]:
		var x := p.x + penche * 4.0 + ecart
		var z := minf(p.z - 3.6, cour.rive(x) - 1.8)
		var b := Vector3(x, NIVEAU_EAU, z)
		if meilleur == null or b.distance_to(p) < meilleur.distance_to(p) - 1.2:
			meilleur = b
	return meilleur if meilleur.distance_to(p) < 9.5 else null


## Faux si Tom est trop loin de l'eau.
func lancer() -> bool:
	if tom.global_position.z > cour.rive(tom.global_position.x) + 4.0:
		return false
	var b = _viser()
	if b == null:
		return false
	_but = b
	etat = LANCER
	_t = 0.0
	tom.jouer_action("pecher_lancer", 2.5, _but, "pecher_attendre", true)
	return true


func _armer() -> void:
	etat = ATTENTE
	_t = 0.0
	_touche = rng.randf_range(2.5, 6.5)
	_fremis.clear()
	for i in rng.randi_range(0, 2):
		_fremis.append(rng.randf_range(0.8, _touche - 0.6))


## E ou clic droit pendant la pêche.
func ferrer() -> void:
	match etat:
		ATTENTE:
			message.emit("Trop tôt ! Attends que le bouchon plonge.")
			annuler()
		MORD:
			_attraper(_tirer_au_sort())


func _tirer_au_sort() -> String:
	var total := 0
	for p in POISSONS.values():
		total += p.chance
	var r := rng.randi_range(1, total)
	for id in POISSONS:
		r -= POISSONS[id].chance
		if r <= 0:
			return id
	return "chat"


func _attraper(id: String) -> void:
	var p: Dictionary = POISSONS[id]
	# La moyenne de deux tirages : les très gros sont rares.
	var cm := roundi(lerpf(p.taille[0], p.taille[1], (rng.randf() + rng.randf()) * 0.5))
	var fiche: Dictionary = carnet.get(id, {n = 0, record = 0})
	var record: bool = cm > int(fiche.record)
	carnet[id] = {n = int(fiche.n) + 1, record = maxi(cm, int(fiche.record))}
	etat = PRISE
	_t = 0.0
	_bouchon.visible = false
	_poisson = fabriquer(id, cm)
	add_child(_poisson)
	_poisson.global_position = _but
	_cercle(_but, 1.3)
	son.call("plouf", _but, 0.0)
	tom.jouer_action("pecher_lancer", 0.85, _but, "pecher_attendre", true)
	# Il se tourne de côté pour nous montrer sa prise (de dos, il la cachait).
	var cam := get_viewport().get_camera_3d()
	if cam:
		var droite := cam.global_basis.x.slide(Vector3.UP).normalized()
		var fond := -cam.global_basis.z.slide(Vector3.UP).normalized()
		tom.se_tourner(tom.global_position + droite + fond * 0.25, 0.7)
	prise.emit(id, cm, record)


## Range tout (Tom marche, parle, ou la partie de pêche est finie).
func annuler() -> void:
	if etat == REPOS:
		return
	etat = REPOS
	_bouchon.visible = false
	if _poisson:
		_poisson.queue_free()
		_poisson = null
	if tom.outils:
		tom.outils.fil_vers = null
		tom.outils.tension = 0.0
	tom.finir_action()


func _process(delta: float) -> void:
	if etat == REPOS:
		return
	_t += delta
	if etat != LANCER and _t > 0.3 and Input.get_vector("gauche", "droite", "avancer", "reculer").length() > 0.3:
		annuler()
		return
	var outils: OutilsMain = tom.outils
	match etat:
		LANCER:
			if _t < 1.02:
				return
			if not _bouchon.visible:
				_depart = outils.bout_canne()
				_bouchon.visible = true
			var a := clampf((_t - 1.02) / 0.75, 0.0, 1.0)
			_bouchon.global_position = _depart.lerp(_but, a) + Vector3.UP * 1.6 * 4.0 * a * (1.0 - a)
			outils.fil_vers = _bouchon.global_position
			if a >= 1.0:
				son.call("plouf", _but, -6.0)
				_cercle(_but, 0.7)
				_armer()
		ATTENTE:
			var y := sin(_t * 2.1) * 0.012
			for f in _fremis:
				if _t > f and _t < f + 0.35:
					y -= 0.05 * sin((_t - f) / 0.35 * PI)
					if _t - delta <= f:
						_cercle(_but, 0.35)
			_flotter(y)
			if _t >= _touche:
				etat = MORD
				_t = 0.0
				son.call("plouf", _but, -2.0)
				_cercle(_but, 0.9)
		MORD:
			outils.tension = 1.0
			_flotter(-0.13 + sin(_t * 26.0) * 0.035)
			if _t > DELAI:
				outils.tension = 0.0
				message.emit("Trop tard, il a filé ! La ligne est toujours à l'eau...")
				_armer()
		PRISE:
			# Il jaillit de l'eau, puis pend au bout du fil devant Tom.
			outils.tension = 0.6
			var but_air := outils.bout_canne() + Vector3.DOWN * 0.55
			var a := smoothstep(0.0, 0.8, _t)
			_poisson.global_position = _but.lerp(but_air, a) + Vector3.UP * 0.7 * 4.0 * a * (1.0 - a)
			_poisson.rotation = Vector3(sin(_t * 9.0) * 0.12, tom._modele.rotation.y + sin(_t * 1.6) * 0.5, sin(_t * 13.0) * 0.20 * maxf(0.25, 1.4 - _t * 0.5))
			outils.fil_vers = _poisson.global_position
			if _t > 3.4:
				annuler()


func _flotter(y: float) -> void:
	_bouchon.global_position = _but + Vector3.UP * y
	tom.outils.fil_vers = _but + Vector3.UP * (y + 0.29)


## Rond dans l'eau qui s'élargit et s'efface.
func _cercle(ou: Vector3, rayon: float) -> void:
	var mi := MeshInstance3D.new()
	var anneau := TorusMesh.new()
	anneau.inner_radius = 0.90
	anneau.outer_radius = 1.0
	anneau.rings = 28
	anneau.ring_segments = 4
	mi.mesh = anneau
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0.85)
	mi.material_override = mat
	add_child(mi)
	mi.global_position = Vector3(ou.x, NIVEAU_EAU + 0.015, ou.z)
	mi.scale = Vector3(0.1, 0.05, 0.1)
	var t := create_tween().set_parallel()
	t.tween_property(mi, "scale", Vector3(rayon, 0.05, rayon), 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(mat, "albedo_color:a", 0.0, 1.1)
	t.chain().tween_callback(mi.queue_free)


# --------------------------------------------------------------------------
# Les poissons : la bouche en haut (y = 0), la queue vers le bas
# --------------------------------------------------------------------------

static func fabriquer(id: String, cm: int) -> Node3D:
	var p: Dictionary = POISSONS[id]
	var n := Node3D.new()
	# Agrandi un peu (Tom mesure 1,77 m dans le jeu) et borné, pour rester lisible.
	var l := clampf(cm / 100.0 * 1.35, 0.28, 1.15)
	if id == "botte":
		OutilsMain._piece(n, OutilsMain._baton(0.085, 0.075, 0.30), p.couleur, Vector3(0, -0.15, 0))
		OutilsMain._piece(n, OutilsMain._bloc(0.14, 0.11, 0.28), p.couleur, Vector3(0, -0.34, 0.08))
		OutilsMain._piece(n, OutilsMain._bloc(0.15, 0.03, 0.30), p.ventre, Vector3(0, -0.41, 0.08))
		OutilsMain._piece(n, OutilsMain._baton(0.092, 0.092, 0.04), p.ventre, Vector3(0, -0.02, 0))
		return n
	# Hauteur du corps par rapport à la longueur.
	var h: float = l * {chat = 0.24, soleil = 0.52, bass = 0.32, brochet = 0.17, spatule = 0.20}[id]
	var museau := l * (0.30 if id == "spatule" else 0.0)
	var corps := l - museau
	var boule := SphereMesh.new()
	boule.radius = 0.5
	boule.height = 1.0
	boule.radial_segments = 20
	boule.rings = 12
	var c := OutilsMain._piece(n, boule, p.couleur, Vector3(0, -museau - corps * 0.42, 0))
	c.scale = Vector3(h * 0.5, corps * 0.84, h)
	var v := OutilsMain._piece(n, boule, p.ventre, Vector3(0, -museau - corps * 0.40, h * 0.10), Vector3.ZERO, 0.0)
	v.scale = Vector3(h * 0.47, corps * 0.74, h * 0.88)
	var nageoire := PrismMesh.new()
	nageoire.size = Vector3(1, 1, 1)
	var fonce: Color = p.couleur.darkened(0.25)
	var q := OutilsMain._piece(n, nageoire, fonce, Vector3(0, -l * 0.91, 0), Vector3(0, 90, 0))
	q.scale = Vector3(h * 0.95, l * 0.20, 0.014)
	var dos := OutilsMain._piece(n, nageoire, fonce, Vector3(0, -museau - corps * 0.45, -h * 0.55), Vector3(0, 90, 0))
	dos.scale = Vector3(h * 0.55, corps * 0.34, 0.012)
	for s in [-1.0, 1.0]:
		var oeil := OutilsMain._piece(n, boule, Color(0.97, 0.95, 0.86), Vector3(s * h * 0.17, -museau - corps * 0.14, -h * 0.06), Vector3.ZERO, 0.003)
		oeil.scale = Vector3.ONE * maxf(h * 0.17, 0.022)
		var pupille := OutilsMain._piece(n, boule, Color(0.08, 0.06, 0.06), Vector3(s * (h * 0.17 + maxf(h * 0.17, 0.022) * 0.35), -museau - corps * 0.14, -h * 0.06), Vector3.ZERO, 0.0)
		pupille.scale = Vector3.ONE * maxf(h * 0.17, 0.022) * 0.6
		var cote := OutilsMain._piece(n, nageoire, fonce, Vector3(s * h * 0.27, -museau - corps * 0.32, h * 0.12), Vector3(0, 90, s * 25))
		cote.scale = Vector3(h * 0.30, corps * 0.16, 0.012)
		if id == "chat":
			for k in 2:
				OutilsMain._piece(n, OutilsMain._baton(0.003, 0.006, l * 0.24), fonce, Vector3(s * h * (0.22 + k * 0.12), -l * 0.02, h * (0.12 + k * 0.1)), Vector3(20 + k * 20, 0, -s * (60 + k * 20)), 0.0)
	if id == "spatule":
		OutilsMain._piece(n, OutilsMain._bloc(h * 0.34, museau * 1.15, 0.02), p.couleur, Vector3(0, -museau * 0.55, -h * 0.05))
	return n


## Le carnet, écrit pour le menu de pause.
func texte_carnet() -> String:
	var lignes: Array[String] = []
	for id in POISSONS:
		var p: Dictionary = POISSONS[id]
		if carnet.has(id):
			lignes.append("%s  ×%d" % [p.nom, int(carnet[id].n)] + ("" if id == "botte" else "   record : %d cm" % int(carnet[id].record)))
		else:
			lignes.append("?  ?  ?")
	return "\n".join(lignes)
