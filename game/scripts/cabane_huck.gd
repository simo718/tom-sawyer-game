class_name CabaneHuck
extends Node3D
## La vie de la cabane de Huck (28/12/2026) : grimper aux marches clouées sur le tronc jumeau et en redescendre, Huck qui suit Tom puis
## s'assied contre la branche qui traverse la pièce (épisodes 13 et 29), le chien qui attend en bas, et la vue :
## le mur ou le toit placé entre la caméra et Tom s'efface. Décor et mesures : quartier_bois.gd. Ajoutée par jeu.gd.

enum {EN_BAS, MONTE, EN_HAUT, DESCEND}
enum {AVEC_TOM, VA_AU_PIED, GRIMPE, S_INSTALLE, ASSIS, REPART, REDESCEND}

const VITESSE := 1.15            # montée, en m/s
const HAUTEUR_CYCLE := 0.84      # deux marches par cycle de l'animation « grimper »
## Où se tient celui qui grimpe, devant le tronc jumeau (la face sud, où sont clouées les marches).
const RECUL := 0.52
## Repère de la cabane : l'arrivée sur le plancher, puis le trajet de Huck jusqu'à sa place.
const ARRIVEE := Vector3(-2.0, QuartierBois.CABANE_H, 2.15)
const VERS_SA_PLACE := [Vector3(-1.95, QuartierBois.CABANE_H, 0.3), Vector3(-0.6, QuartierBois.CABANE_H, 0.1)]
const PLACE := Vector3(0.52, QuartierBois.CABANE_H, -0.12)

var tom: Node3D
var huck: Pnj
var chien: Node3D
var camera: Node3D
var cour: Node3D
var etat := EN_BAS
var huck_etat := AVEC_TOM
var _temps := 0.0
var _chemin: Array[Vector3] = []
var _murs: Array[Dictionary] = []
var _vitesse_huck := 1.0


func _ready() -> void:
	position = Vector3(QuartierBois.ARBRE_CABANE.x, 0, QuartierBois.ARBRE_CABANE.y)
	var p := QuartierBois.PIECE
	var h := QuartierBois.CABANE_H
	var hm := QuartierBois.HAUT_MUR
	# Nom, face extérieure, un point du mur, puis la place qu'il occupe (l'entrée avec sa porte ouverte).
	for d in [["CabaneO", Vector3.LEFT, Vector3(p.position.x, 0, 0), AABB(Vector3(p.position.x - 0.55, h, p.position.y), Vector3(0.65, hm, p.size.y + 0.6))],
			["CabaneE", Vector3.RIGHT, Vector3(p.end.x, 0, 0), AABB(Vector3(p.end.x - 0.1, h, p.position.y), Vector3(0.2, hm, p.size.y))],
			["CabaneN", Vector3.FORWARD, Vector3(0, 0, p.position.y), AABB(Vector3(p.position.x, h, p.position.y - 0.1), Vector3(p.size.x, hm, 0.2))],
			["CabaneS", Vector3.BACK, Vector3(0, 0, p.end.y), AABB(Vector3(p.position.x, h, p.end.y - 0.1), Vector3(p.size.x, hm, 0.2))],
			["CabaneToit", Vector3.UP, Vector3(0, h + hm, 0), AABB(Vector3(p.position.x - 0.45, h + hm - 0.15, p.position.y - 0.45), Vector3(p.size.x + 0.9, 2.4, p.size.y + 0.9))]]:
		var n: Node3D = cour.get_node_or_null(d[0])
		if n:
			var pieces: Array = []
			for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
				pieces.append([g, g.cast_shadow])
			_murs.append({normale = d[1], point = d[2], place = d[3].grow(0.12), pieces = pieces, efface = false})


func monde(p: Vector3) -> Vector3:
	return to_global(p)


## Le pied des marches, dans le monde.
func pied() -> Vector3:
	return monde(_sur_le_tronc(0.0))


static func _sur_le_tronc(y: float) -> Vector3:
	var b: Array = QuartierBois.BRANCHES_CABANE[6]
	for i in b.size() - 1:
		if y <= b[i + 1][1]:
			var k: float = (y - b[i][1]) / (b[i + 1][1] - b[i][1])
			return Vector3(lerpf(b[i][0], b[i + 1][0], k), y, lerpf(b[i][2], b[i + 1][2], k) + RECUL)
	return Vector3(b[-1][0], y, b[-1][2] + RECUL)


func sur_le_plancher(p: Vector3) -> bool:
	var q := to_local(p)
	return q.y > QuartierBois.CABANE_H - 0.6 and q.y < QuartierBois.CABANE_H + 2.0 and QuartierBois.PLATE_FORME.grow(0.3).has_point(Vector2(q.x, q.z))


func dans_la_piece(p: Vector3) -> bool:
	var q := to_local(p)
	return sur_le_plancher(p) and QuartierBois.PIECE.has_point(Vector2(q.x, q.z))


# --------------------------------------------------------------------------
# Monter, descendre
# --------------------------------------------------------------------------

## Ce que la touche E propose ici ({} = rien).
func invite() -> Dictionary:
	if tom.en_trajet or not tom.is_on_floor():
		return {}
	var q := to_local(tom.global_position)
	var bas := _sur_le_tronc(0.0)
	if q.y < 1.0 and Vector2(q.x - bas.x, q.z - bas.z).length() < 1.5:
		return {texte = "Grimper", position = monde(bas + Vector3(0, 2.15, -0.3))}
	if absf(q.y - QuartierBois.CABANE_H) < 0.6 and Vector2(q.x - ARRIVEE.x, q.z - ARRIVEE.z).length() < 0.95:
		return {texte = "Descendre", position = monde(ARRIVEE + Vector3(-0.7, 1.35, 0.7))}
	return {}


func agir() -> void:
	if to_local(tom.global_position).y < 1.0:
		etat = MONTE
		chien.guide = null
		_grimper(tom, true, func(): etat = EN_HAUT)
	else:
		etat = DESCEND
		_grimper(tom, false, func(): etat = EN_BAS)


## Trajet guidé : le personnage ne tombe pas et ne cogne rien pendant ce temps (en_trajet).
func _grimper(qui: Node3D, monte: bool, fini: Callable) -> void:
	qui.en_trajet = true
	qui.velocity = Vector3.ZERO
	var modele: Node3D = qui._modele if qui == tom else qui._pieces.modele
	var haut := monde(_sur_le_tronc(QuartierBois.CABANE_H))
	var duree := QuartierBois.CABANE_H / VITESSE
	var face := func(): _tourner(modele, 0.0)               # le modèle regarde vers -z : face au tronc
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if monte:
		t.tween_callback(func(): _jouer(qui, "marcher", 0.8); face.call())
		t.tween_property(qui, "global_position", pied(), 0.3)
		t.tween_callback(_jouer.bind(qui, "grimper", VITESSE / HAUTEUR_CYCLE))
		t.tween_method(func(y: float): qui.global_position = monde(_sur_le_tronc(y)), 0.0, QuartierBois.CABANE_H, duree)
		t.tween_callback(func(): _jouer(qui, "marcher", 0.8); _tourner(modele, _cap(haut, monde(ARRIVEE))))
		t.tween_property(qui, "global_position", monde(ARRIVEE), 0.75)
	else:
		t.tween_callback(func(): _jouer(qui, "marcher", 0.8); _tourner(modele, _cap(qui.global_position, haut)))
		t.tween_property(qui, "global_position", haut, 0.75)
		t.tween_callback(func(): _jouer(qui, "grimper", -VITESSE / HAUTEUR_CYCLE); face.call())
		t.tween_method(func(y: float): qui.global_position = monde(_sur_le_tronc(y)), QuartierBois.CABANE_H, 0.0, duree)
		t.tween_property(qui, "global_position", pied() + Vector3(0, 0.02, 0.35), 0.25)
	t.tween_callback(func():
		qui.en_trajet = false
		fini.call())


static func _cap(de: Vector3, vers: Vector3) -> float:
	return atan2(de.x - vers.x, de.z - vers.z)


func _tourner(modele: Node3D, angle: float) -> void:
	create_tween().tween_property(modele, "rotation:y", modele.rotation.y + wrapf(angle - modele.rotation.y, -PI, PI), 0.25)


static func _jouer(qui: Node3D, nom: String, vitesse: float) -> void:
	var a: AnimationPlayer = qui._anim
	if a and a.has_animation(nom):
		a.speed_scale = 1.0
		a.play(nom, 0.2, vitesse, vitesse < 0.0)


# --------------------------------------------------------------------------
# Huck et le chien
# --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_temps += delta
	var loin := Vector2(tom.global_position.x, tom.global_position.z).distance_to(QuartierBois.ARBRE_CABANE) > 14.0
	if etat == EN_HAUT and not tom.en_trajet and to_local(tom.global_position).y < QuartierBois.CABANE_H - 1.0:
		etat = EN_BAS                                      # il a sauté du bord
	elif etat == EN_BAS and not tom.en_trajet and tom.is_on_floor() and sur_le_plancher(tom.global_position):
		etat = EN_HAUT
	var la_haut := etat == MONTE or etat == EN_HAUT
	if chien.guide == null and not la_haut and etat == EN_BAS:
		chien.guide = tom
	if loin and huck_etat != AVEC_TOM and not huck.en_trajet:
		_rendre_huck()
		return
	match huck_etat:
		AVEC_TOM:
			if la_haut and not loin:
				huck.guide = null
				chien.guide = null
				_vitesse_huck = huck.vitesse_ronde
				huck.vitesse_ronde = 2.0
				_envoyer([pied()], VA_AU_PIED)
		VA_AU_PIED:
			if not la_haut:
				_rendre_huck()
			elif _arrive(4.0) and etat == EN_HAUT and (_libre(ARRIVEE) or _temps > 7.0):
				huck_etat = GRIMPE
				_grimper(huck, true, func(): _envoyer(VERS_SA_PLACE.map(monde) + [monde(PLACE)], S_INSTALLE))
		S_INSTALLE:
			if not la_haut:
				_repartir()
			elif _arrive(5.0):
				_asseoir()
		ASSIS:
			if not la_haut:
				_repartir()
		REPART:
			if la_haut:
				_envoyer(VERS_SA_PLACE.map(monde) + [monde(PLACE)], S_INSTALLE)
			elif _arrive(5.0) and etat == EN_BAS and (_libre(_sur_le_tronc(0.0)) or _temps > 7.0):
				huck_etat = REDESCEND
				_grimper(huck, false, _rendre_huck)


func _libre(p: Vector3) -> bool:
	return tom.global_position.distance_to(monde(p)) > 0.8


func _envoyer(points: Array, nouvel_etat: int) -> void:
	_chemin.assign(points)
	huck_etat = nouvel_etat
	_temps = 0.0
	huck.aller_a(_chemin[0])


## Huck a-t-il fini son trajet ? Après « limite » secondes, on l'y pose (coincé derrière un tronc, par exemple).
func _arrive(limite: float) -> bool:
	if _chemin.is_empty():
		return true
	if _temps > limite:
		huck.arreter()
		huck.velocity = Vector3.ZERO
		huck.global_position = _chemin[-1] + Vector3(0, 0.03, 0)
		_chemin.clear()
		return true
	if not huck.en_route() and not huck.en_dialogue:
		_chemin.pop_front()
		if _chemin.is_empty():
			return true
		huck.aller_a(_chemin[0])
	return false


func _asseoir() -> void:
	huck_etat = ASSIS
	huck.arreter()
	huck.velocity = Vector3.ZERO
	huck._regard_cible = PI * 0.5                           # le dos au tronc, tourné vers l'entrée
	huck.animation_forcee = "assis"
	huck.hauteur_tete = 1.1


func _lever() -> void:
	huck.animation_forcee = ""
	huck.hauteur_tete = 1.6


func _repartir() -> void:
	_lever()
	var retour := VERS_SA_PLACE.map(monde)
	retour.reverse()
	_envoyer(retour + [monde(ARRIVEE)], REPART)


func _rendre_huck() -> void:
	_lever()
	huck.arreter()
	huck.vitesse_ronde = _vitesse_huck
	huck.guide = tom
	huck_etat = AVEC_TOM
	if etat == EN_BAS:
		chien.guide = tom


## Partie enregistrée là-haut : Huck est déjà à sa place, le chien au pied de l'arbre.
func reprendre() -> void:
	if not sur_le_plancher(tom.global_position):
		return
	etat = EN_HAUT
	huck.guide = null
	chien.guide = null
	_vitesse_huck = huck.vitesse_ronde
	huck.vitesse_ronde = 2.0
	huck.global_position = monde(PLACE) + Vector3(0, 0.03, 0)
	chien.global_position = pied() + Vector3(0.9, 0.1, 0.8)
	_chemin.clear()
	_asseoir()


## Tom et Huck sont en haut tous les deux, Huck assis : la scène de la quête peut commencer.
func reunis() -> bool:
	return etat == EN_HAUT and huck_etat == ASSIS and not tom.en_trajet


# --------------------------------------------------------------------------
# La vue
# --------------------------------------------------------------------------

func _process(_delta: float) -> void:
	var haut := sur_le_plancher(tom.global_position)
	var dedans := haut and dans_la_piece(tom.global_position)
	camera.limite = 2.7 if dedans else (3.3 if haut else INF)
	if tom.en_trajet:
		camera.cap_voulu = 0.45                           # derrière lui, un peu de côté : on voit les marches et le plancher qui approche
	elif huck_etat == ASSIS and camera.interlocuteur == huck:
		# Face à Huck, depuis l'entrée ; un peu de biais si Tom est entre les deux.
		var vers: Vector3 = huck.global_position - tom.global_position
		var ecart := wrapf(atan2(-vers.x, -vers.z) + PI * 0.5, -PI, PI)
		camera.cap_voulu = -PI * 0.5 + (ecart - 0.8 * (1.0 if ecart >= 0.0 else -1.0) if absf(ecart) < 0.8 else 0.0)
	else:
		camera.cap_voulu = NAN
	var oeil := get_viewport().get_camera_3d()
	if oeil == null:
		return
	var c := to_local(oeil.global_position)
	var t := to_local(tom.global_position) + Vector3(0, 1.2, 0)
	for m in _murs:
		var cache := false
		if haut:
			var ec: float = (c - m.point).dot(m.normale)
			# Dedans : le mur derrière la caméra. Toujours : ce que traverse le regard, de la caméra jusqu'à Tom.
			cache = m.place.intersects_segment(c, t) != null or m.place.has_point(c) or (dedans and m.normale != Vector3.UP and ec > -0.25)
		if cache != m.efface:
			m.efface = cache
			for q in m.pieces:
				if q[1] == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					q[0].visible = not cache
				else:                                         # effacé pour l'oeil, mais la pièce reste à l'ombre
					q[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if cache else q[1]
