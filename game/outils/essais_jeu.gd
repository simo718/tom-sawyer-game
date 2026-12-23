extends Node
## Essais automatiques du jeu (pour Claude), chargés par jeu.gd avec --essai=nom :
##   quete   : joue la quête de Huck en entier, en marchant vraiment (clairière, boîtes, cabane), avec des photos ;
##   sauver  : peint les morceaux 2, 5 et 7, avance la quête, écrit la partie (à lancer avec --partie=essai) ;
##   relire  : vérifie, dans un jeu relancé, que tout est revenu, puis efface la partie d'essai ;
##   film    : marche, course, saut, arrêt et dialogue, photographiés 10 fois par seconde (lancer avec --fixed-fps 30) ;
##   pieds   : mesure le glissement du pied posé au sol, en marche et en course, avec des photos de côté (--fixed-fps 60) ;
##   habitants : chaque habitant au repos, en dialogue et en marche, de près ; glissement du pied des promeneurs (--fixed-fps 30) ;
##   maison  : Tom traverse le jardin, monte les marches de la véranda, longe la façade et redescend, avec des photos ;
##   rive    : Tom fonce vers l'eau en sept endroits de l'anse (il doit rester au sec) puis lance sa ligne ;
##   menu    : ouvre le menu de pause et le photographie.
## --photos=dossier : où ranger les images. Le jeu se ferme tout seul ; « ESSAI RÉUSSI » ou « ESSAI RATÉ » à la fin.

var jeu: Node
var photos := ""
var _erreurs := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func lancer(nom: String) -> void:
	await _attendre(0.5)
	await call("_essai_" + nom)
	print("ESSAI RÉUSSI : " + nom if _erreurs == 0 else "ESSAI RATÉ : %s (%d erreurs)" % [nom, _erreurs])
	get_tree().quit(0 if _erreurs == 0 else 1)


func _verifier(vrai: bool, quoi: String) -> void:
	print(("  ok   " if vrai else "  RATÉ ") + quoi)
	if not vrai:
		_erreurs += 1


func _attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _photo(nom: String) -> void:
	if photos != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [photos, nom])


## Marche (en courant) jusqu'à un point du monde ; faux si Tom n'y arrive pas à temps ou si un dialogue l'arrête.
func _aller(but: Vector2, portee := 1.2) -> bool:
	var tom: Node3D = jeu._tom
	Input.action_press("avancer")
	Input.action_press("courir")
	var limite := Time.get_ticks_msec() + 15000
	var arrive := false
	while Time.get_ticks_msec() < limite and jeu._parle_avec == null:
		var d := but - Vector2(tom.global_position.x, tom.global_position.z)
		if d.length() < portee:
			arrive = true
			break
		jeu._camera.lacet = atan2(-d.x, -d.y)
		await get_tree().physics_frame
	Input.action_release("avancer")
	Input.action_release("courir")
	return arrive


func _fin_dialogue() -> void:
	for i in 10:
		if jeu._parle_avec == null:
			return
		jeu._interagir()
		await _attendre(0.1)


func _essai_maison() -> void:
	var tom: Node3D = jeu._tom
	var cour: Node3D = jeu._cour
	var pied: Vector3 = cour.pied_perron()
	var base := Basis(Vector3.UP, deg_to_rad(cour.MAISON_ROT))
	tom.global_position = Vector3(12.6, 0.1, cour.Z_PORTILLON)
	await _attendre(0.3)
	jeu._camera.lacet = deg_to_rad(50.0)
	await _attendre(0.5)
	await _photo("maison-1-jardin")
	_verifier(await _aller(Vector2(pied.x + 1.2, pied.z), 0.4), "Tom arrive au pied des marches")
	var local := func(x: float, z: float) -> Vector2:
		var p: Vector3 = cour.MAISON_CENTRE + base * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	_verifier(await _aller(local.call(4.2, cour.Z_PERRON), 0.4) and tom.global_position.y > 0.4, "il monte sur la véranda (hauteur %.2f m)" % tom.global_position.y)
	_verifier(await _aller(local.call(4.1, 3.9), 0.4) and tom.global_position.y > 0.4, "il longe la façade jusqu'au bout")
	jeu._camera.lacet = deg_to_rad(0.0)
	await _attendre(0.5)
	await _photo("maison-2-veranda")
	await _aller(local.call(4.2, cour.Z_PERRON), 0.4)
	_verifier(await _aller(Vector2(pied.x + 1.2, pied.z), 0.4) and tom.global_position.y < 0.2, "il redescend")


func _essai_rive() -> void:
	var tom: Node3D = jeu._tom
	var cour: Node3D = jeu._cour
	# (À 13,3 m, entre la palissade et l'eau, la bande de sable est trop étroite pour descendre jusqu'au bout.)
	for x: float in [13.3, 14.5, 16.0, 18.0, 21.0, 24.5, 27.5]:
		tom.global_position = Vector3(x, 0.1, cour.rive(x) + 3.0)
		jeu._camera.lacet = 0.0
		Input.action_press("avancer")
		await _attendre(1.8)
		Input.action_release("avancer")
		var p := tom.global_position
		_verifier(p.z > cour.rive(p.x) - 0.1 and p.z < cour.rive(p.x) + (5.0 if x < 14.0 else 2.0), "x = %.1f : arrêté à %.2f m de l'eau" % [x, p.z - cour.rive(p.x)])
	jeu._hud.outil = 1
	jeu._utiliser_outil()
	_verifier("lance sa ligne" in jeu._hud._message, "il peut pêcher au bord")


func _essai_quete() -> void:
	var q: QueteHuck = jeu._quete
	jeu._ouvrir_dialogue(jeu._huck)
	await _fin_dialogue()
	_verifier(q.etape == QueteHuck.SENTIER, "parler à Huck lance la quête")
	await _aller(Vector2(14.5, -7.0))
	await _photo("quete-1-sentier")
	for p in QuartierBois.SENTIER:
		await _aller(p)
	await _aller(QuartierBois.CLAIRIERE + Vector2(-3, -2))
	for i in 30:
		if jeu._parle_avec:
			break
		await _attendre(0.1)
	_verifier(q.etape == QueteHuck.TIR and jeu._parle_avec == jeu._huck, "Tom et Huck arrivent à la clairière, Huck parle")
	await _attendre(0.6)
	await _photo("quete-2-clairiere")
	await _fin_dialogue()
	var tronc := QuartierBois.CLAIRIERE + Vector2(QueteHuck.TRONC.x, QueteHuck.TRONC.z)
	await _aller(tronc + Vector2(1.5, -5.0))
	var vers: Vector2 = tronc - Vector2(jeu._tom.global_position.x, jeu._tom.global_position.z)
	jeu._camera.lacet = atan2(-vers.x, -vers.y)
	jeu._hud.outil = 0
	await _attendre(0.5)
	var tirs := 0
	while q.etape == QueteHuck.TIR and tirs < 8:
		tirs += 1
		jeu._utiliser_outil()
		await _attendre(0.75)
		if tirs == 1:
			await _photo("quete-3-tir")
		await _attendre(0.75)
	_verifier(q.etape == QueteHuck.CABANE, "les trois boîtes tombent (%d tirs)" % tirs)
	await _attendre(1.2)
	_verifier(jeu._parle_avec == jeu._huck, "Huck félicite Tom")
	await _fin_dialogue()
	await _aller(QuartierBois.CLAIRIERE + Vector2(-1.0, -4.5))
	for p in QuartierBois.SENTIER_CABANE:
		await _aller(p)
	await _aller(QuartierBois.ARBRE_CABANE + Vector2(-1.5, 2.5), 1.0)
	for i in 30:
		if jeu._parle_avec:
			break
		await _attendre(0.1)
	_verifier(q.etape == QueteHuck.FINIE, "la quête se termine à la cabane")
	await _attendre(0.6)
	await _photo("quete-4-cabane")
	await _fin_dialogue()
	_verifier(jeu._tom.peut_bouger and jeu._hud.quetes[0].fini, "Tom est libre, la quête est cochée")


const PEINTS := [2, 5, 7]

func _essai_sauver() -> void:
	for i in PEINTS:
		jeu._cible = {type = "palissade", cible = i}
		jeu._interagir()
	jeu._tom.global_position = Vector3(30.0, 0.1, -14.5)
	jeu._hud.outil = 1
	jeu._quete.tombees.append(1)
	jeu._quete.dialogue_fini(jeu._huck)
	jeu._sauver_partie()
	_verifier(not Sauvegarde.lire().is_empty(), "la partie est écrite")


func _essai_relire() -> void:
	var peints := []
	for i in 10:
		if jeu._cour.sections_a_peindre[i].peinte:
			peints.append(i)
	_verifier(peints == PEINTS and jeu._peint == 3, "mêmes morceaux peints : %s" % str(peints))
	_verifier(jeu._quete.etape == QueteHuck.SENTIER and jeu._quete.tombees.size() == 1 and jeu._quete.tombees[0] == 1, "même étape de quête, même boîte tombée")
	_verifier(jeu._tom.global_position.distance_to(Vector3(30.0, 0.0, -14.5)) < 0.5, "même endroit : %s" % jeu._tom.global_position)
	_verifier(jeu._hud.outil == 1, "même outil")
	jeu._partie_prete = false
	Sauvegarde.effacer()


func _essai_menu() -> void:
	var ev := InputEventAction.new()
	ev.action = "pause"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _attendre(0.3)
	_verifier(get_tree().paused and jeu._menu.visible, "Échap ouvre la pause")
	await _photo("menu")
	jeu._menu.fermer()
	_verifier(not get_tree().paused, "Reprendre relance le jeu")


## Les animations dans le jeu, image par image : c'est là qu'on voit les pieds qui glissent et les transitions ratées.
func _essai_film() -> void:
	var tom: CharacterBody3D = jeu._tom
	tom.global_position = Vector3(15.6, 0.1, 4.0)
	jeu._camera.lacet = -1.1
	jeu._camera.distance = 3.6
	var n := 0
	for etape in [["arret", 15, []], ["marche", 45, ["avancer"]], ["course", 40, ["avancer", "courir"]], ["frein", 24, []],
			["saut", 40, ["sauter"]], ["dialogue", 100, []]]:
		if etape[0] == "marche" or etape[0] == "course":
			jeu._camera.lacet = 0.0
		if etape[0] == "dialogue":
			jeu._ouvrir_dialogue(jeu._huck)
		for a in etape[2]:
			Input.action_press(a)
		for i in etape[1]:
			await get_tree().process_frame
			if etape[0] == "saut" and i == 1:
				Input.action_release("sauter")
			if i % 3 == 0:
				await _photo("film-%03d-%s" % [n, etape[0]])
				n += 1
		for a in etape[2]:
			Input.action_release(a)
	_verifier(tom._anim.has_animation("atterrir"), "Tom a ses nouvelles animations")


## Les habitants au repos, en dialogue et en marche, photographiés de près ; le pied des promeneurs ne doit pas glisser.
func _essai_habitants() -> void:
	jeu._tom.visible = false
	jeu._huck.visible = false
	var cam := Camera3D.new()
	jeu.add_child(cam)
	cam.fov = 38
	cam.current = true
	var numero := 0
	for h in jeu._pnjs:
		numero += 1
		# --moitie=1 ou 2 : la cour et le côté nord de la rue, ou la suite (l'essai entier dure deux minutes).
		if ("--moitie=1" in OS.get_cmdline_user_args() and numero > 10) or ("--moitie=2" in OS.get_cmdline_user_args() and numero <= 10):
			continue
		if h == jeu._huck or ("--marcheurs" in OS.get_cmdline_user_args() and h.ronde.is_empty()):
			continue
		if "--chemin" in OS.get_cmdline_user_args() and numero > 6:
			continue  # seulement les six du chemin
		var court: String = (h.nom if h.nom != "Enfant" else "Enfant%d" % numero).replace(" ", "").replace("'", "").replace(",", "")
		for phase in (["marche"] if not h.ronde.is_empty() else []) + ([] if "--marcheurs" in OS.get_cmdline_user_args() else ["repos", "parle"]):
			h.en_dialogue = phase == "parle"
			if phase == "repos":
				h.ronde.clear()
				h.velocity = Vector3.ZERO
			elif phase == "marche":
				h._attente = 0.0
			await _attendre(0.5)
			var sq: Array = h.find_children("*", "Skeleton3D", true, false)
			var avant := [Vector3.ZERO, Vector3.ZERO]
			var glisse: Array[float] = []  # une valeur par appui : déplacement du pied entre son début et sa fin
			var appui := -1
			var images := 0
			var somme := Vector3.ZERO
			for i in 4 if phase != "marche" else 88:
				if phase == "marche":
					await get_tree().process_frame
					if not sq.is_empty():
						var pos := []
						for o in ["LeftToeBase", "RightToeBase"]:
							for b in sq[0].get_bone_count():
								if sq[0].get_bone_name(b).ends_with(o):
									pos.append(sq[0].global_transform * sq[0].get_bone_global_pose(b).origin)
						var bas := 0 if pos[0].y < pos[1].y else 1
						if bas != appui or h.velocity.length() < 0.5:  # change de pied, ou pause de sa ronde
							if images >= 5:
								glisse.append(Vector2(somme.x, somme.z).length() / (images * get_process_delta_time()))
							appui = bas
							images = 0
							somme = Vector3.ZERO
						elif i % 11 != 1:  # pas juste après une photo : des images ont pu passer
							somme += pos[bas] - avant[bas]
							images += 1
						avant = pos
				else:
					await _attendre(0.7)
				if phase != "marche" or (i % 11 == 0 and i < 44):
					var face: float = h._pieces.modele.rotation.y + (1.15 if phase == "marche" else 0.45)
					cam.global_position = h.global_position + Vector3(-sin(face) * 4.0, 1.4, -cos(face) * 4.0)
					cam.look_at(h.global_position + Vector3.UP * 1.0)
					await _photo("hab-%s-%s-%d" % [court, phase, i / (11 if phase == "marche" else 1)])
			if not glisse.is_empty():
				glisse.sort()
				var v: float = h.vitesse_ronde
				print("  %s : %.2f m/s, pied au sol %.2f m/s" % [h.nom, v, glisse[glisse.size() / 2]])
				_verifier(glisse[glisse.size() / 2] < v * 0.25, "le pied de %s ne patine pas" % h.nom)
		h.en_dialogue = false


## Glissement du pied d'appui : vitesse au sol de l'orteil le plus bas, comparée à celle de Tom (0 % = il ne patine pas).
func _essai_pieds() -> void:
	var tom: CharacterBody3D = jeu._tom
	var sq: Skeleton3D = tom.find_children("*", "Skeleton3D", true, false)[0]
	var os: Array[int] = []
	for i in sq.get_bone_count():
		if sq.get_bone_name(i).ends_with("ToeBase"):
			os.append(i)
	tom.global_position = Vector3(-20, 0.1, 13)
	jeu._camera.lacet = PI * 0.5
	Input.action_press("avancer")
	for allure in ["marche", "course"]:
		if allure == "course":
			Input.action_press("courir")
		await _attendre(1.0)
		var avant := [Vector3.ZERO, Vector3.ZERO]
		var glisse: Array[float] = []
		for i in 120:
			await get_tree().process_frame
			var pos := [sq.global_transform * sq.get_bone_global_pose(os[0]).origin, sq.global_transform * sq.get_bone_global_pose(os[1]).origin]
			var bas := 0 if pos[0].y < pos[1].y else 1
			if i > 0 and minf(pos[bas].y, avant[bas].y) - tom.global_position.y < 0.05:
				var d: Vector3 = pos[bas] - avant[bas]
				glisse.append(Vector2(d.x, d.z).length() / get_process_delta_time())
			avant = pos
			if i < 48 and i % 6 == 0:
				await _photo("pieds-%s-%02d" % [allure, i])
		glisse.sort()
		var v := Vector2(tom.velocity.x, tom.velocity.z).length()
		var mediane: float = glisse[glisse.size() / 2] if glisse.size() > 0 else 99.0
		print("  %s : Tom %.2f m/s, pied au sol %.2f m/s (médiane sur %d images)" % [allure, v, mediane, glisse.size()])
		_verifier(mediane < v * 0.2, "le pied ne patine pas en " + allure)
	Input.action_release("avancer")
	Input.action_release("courir")
