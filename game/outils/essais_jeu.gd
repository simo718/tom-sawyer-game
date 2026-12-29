extends Node
## Essais automatiques du jeu (pour Claude), chargés par jeu.gd avec --essai=nom :
##   quete   : joue la quête de Huck en entier, en marchant vraiment (clairière, boîtes, cabane), avec des photos ;
##   sauver  : peint les morceaux 2, 5 et 7, avance la quête, écrit la partie (à lancer avec --partie=essai) ;
##   relire  : vérifie, dans un jeu relancé, que tout est revenu, puis efface la partie d'essai ;
##   film    : marche, course, saut, arrêt et dialogue, photographiés 10 fois par seconde (lancer avec --fixed-fps 30) ;
##   pieds   : mesure le glissement du pied posé au sol, en marche et en course, avec des photos de côté (--fixed-fps 60) ;
##   habitants : chaque habitant au repos, en dialogue et en marche, de près ; glissement du pied des promeneurs (--fixed-fps 30) ;
##   maison  : Tom monte sous le porche de Polly, fait le tour par la ruelle, va à la porte de la cuisine, monte au balcon et redescend, avec des photos ;
##   rive    : Tom fonce vers l'eau en sept endroits de l'anse (il doit rester au sec) puis lance sa ligne ;
##   palissade : toute la quête de la clôture : trois morceaux, Ben arrive, on le persuade (après une mauvaise réponse),
##             il peint le reste, Polly est ravie ; avec des photos ;
##   peche   : lance, trop tôt, trop tard, puis une prise de chaque espèce, le carnet, et la marche qui range la canne ;
##   outils  : Tom avec le pinceau, le lance-pierre et la canne, et Ben qui peint, de près et en mouvement (photos seulement) ;
##   interieur : les trois portes de la maison de Tom (E pour entrer et sortir), le parcours dedans avec l'escalier, sortie par le balcon,
##             une sauvegarde abîmée ; avec 8 photos (« lieu-interieur-… ») et la vitesse dedans ;
##   sauver_interieur / relire_interieur : partie enregistrée à l'étage puis relancée (--partie=essaiint) ;
##   audit   : compare ce qui se voit et ce qui arrête Tom (objets traversables, murs invisibles) ;
##   errance : Tom court au hasard depuis 37 endroits (lancer --graine=1, 2 et 3 en même temps) : chute, eau, sortie du monde, blocage ;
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
func _aller(but: Vector2, portee := 1.2, court := true) -> bool:
	var tom: Node3D = jeu._tom
	Input.action_press("avancer")
	if court:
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
	if not arrive:
		var contre := []
		for i in tom.get_slide_collision_count():
			var k: KinematicCollision3D = tom.get_slide_collision(i)
			if k.get_normal().y < 0.7:
				contre.append("%s en %s" % [k.get_collider().get_path() if k.get_collider() else "?", k.get_position()])
		print("  arrêté en %s, vers %s, dialogue %s, occupé %s, contre %s" % [tom.global_position, but, jeu._parle_avec, tom.occupe(), contre])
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
	var base := Basis(Vector3.UP, deg_to_rad(cour.MAISON_ROT))
	# Points donnés dans le repère de la maison (façade vers +z sur z = 0) : travail/polly/contrat.md.
	var w := func(x: float, z: float) -> Vector2:
		var p: Vector3 = cour.MAISON_CENTRE + base * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	var suivre := func(points: Array, portee := 0.4) -> bool:
		for q: Vector2 in points:
			if not await _aller(w.call(q.x, q.y), portee):
				return false
		return true
	var xp: float = cour.PERRON_X
	tom.global_position = Vector3(12.6, 0.1, cour.Z_PORTILLON)
	await _attendre(0.3)
	jeu._camera.lacet = deg_to_rad(50.0)
	await _attendre(0.5)
	await _photo("maison-1-jardin")
	_verifier(await suivre.call([Vector2(3.3, 3.6), Vector2(xp, 3.3)]), "Tom arrive au pied des marches")
	_verifier(await suivre.call([Vector2(xp, 1.0)]) and tom.global_position.y > 0.4, "il monte sous le porche (hauteur %.2f m)" % tom.global_position.y)
	_verifier(await suivre.call([Vector2(3.1, 1.0)]) and tom.global_position.y > 0.4, "il longe le porche jusqu'au bout")
	jeu._camera.lacet = deg_to_rad(20.0)
	await _attendre(0.5)
	await _photo("maison-2-porche")
	_verifier(await suivre.call([Vector2(xp, 1.0), Vector2(xp, 3.3)]) and tom.global_position.y < 0.2, "il redescend")
	# La ruelle à droite, l'arrière, puis la cour.
	_verifier(await suivre.call([Vector2(3.3, 3.6), Vector2(5.0, 2.0), Vector2(5.0, -4.2), Vector2(5.0, -6.6), Vector2(5.0, -15.3)], 0.35), "il passe le portillon de la ruelle et la suit jusqu'au fond")
	await _photo("maison-3-ruelle")
	_verifier(await suivre.call([Vector2(-4.3, -15.3), Vector2(-4.5, -12.8)], 0.5), "il arrive dans la cour par l'arrière")
	jeu._camera.lacet = deg_to_rad(-90.0)
	await _attendre(0.5)
	await _photo("maison-4-cour")
	_verifier(await suivre.call([Vector2(-2.4, -12.45), Vector2(-2.4, -10.0)]) and tom.global_position.y > 0.2, "il monte la rampe du porche de cuisine (hauteur %.2f m)" % tom.global_position.y)
	_verifier(await suivre.call([Vector2(-2.5, -8.4)], 0.3) and tom.global_position.y > 0.2, "il touche la porte de la cuisine")
	await _photo("maison-5-cuisine")
	_verifier(await suivre.call([Vector2(-2.4, -10.0), Vector2(-2.4, -12.45), Vector2(-4.5, -12.8)]) and tom.global_position.y < 0.2, "il ressort du porche")
	_verifier(await suivre.call([Vector2(-4.2, -13.75), Vector2(0.8, -13.75)]) and tom.global_position.y > 2.7, "il monte l'escalier extérieur (hauteur %.2f m)" % tom.global_position.y)
	_verifier(await suivre.call([Vector2(2.9, -12.4)]) and tom.global_position.y > 2.7, "il va jusqu'à la porte du balcon")
	await _photo("maison-6-balcon")
	_verifier(await suivre.call([Vector2(0.8, -13.75), Vector2(-4.2, -13.75)]) and tom.global_position.y < 0.2, "il redescend l'escalier")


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
	_verifier(jeu._peche.active(), "il peut pêcher au bord")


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
	await _aller(QuartierBois.CLAIRIERE + Vector2(0.0, 3.2))   # en contournant les tonneaux
	await _aller(QuartierBois.CLAIRIERE + Vector2(3.5, 0.8))
	for p in QuartierBois.SENTIER_CABANE:
		_verifier(await _aller(p), "sentier de la cabane (%.0f, %.0f)" % [p.x, p.y])
	_verifier(await _grimper_a_la_cabane(), "Tom grimpe à la cabane")
	for i in 200:
		if jeu._parle_avec:
			break
		await _attendre(0.1)
	_verifier(q.etape == QueteHuck.FINIE, "la quête se termine à la cabane")
	await _attendre(0.6)
	await _photo("quete-4-cabane")
	await _fin_dialogue()
	_verifier(jeu._tom.peut_bouger and jeu._hud.quetes[0].fini, "Tom est libre, la quête est cochée")


## Va au pied des marches, appuie sur E et attend d'être en haut.
func _grimper_a_la_cabane() -> bool:
	var cab: CabaneHuck = jeu._cabane
	var pied := cab.pied()
	await _aller(Vector2(pied.x - 0.3, pied.z + 0.9), 0.5)
	await _attendre(0.2)
	if jeu._cible.get("type") != "cabane":
		print("  pas d'invite : Tom %s, pied %s, cible %s, au sol %s, dialogue %s" % [jeu._tom.global_position, pied, jeu._cible.get("type"), jeu._tom.is_on_floor(), jeu._parle_avec])
		return false
	jeu._interagir()
	for i in 80:
		await _attendre(0.1)
		if i == 24:
			await _photo("cabane-0-grimper")
		if cab.etat == CabaneHuck.EN_HAUT:
			return cab.sur_le_plancher(jeu._tom.global_position)
	return false


## La cabane de Huck : grimper, entrer, faire le tour, Huck qui s'assied, descendre, remonter, sauter du bord, revenir au sentier.
func _essai_cabane() -> void:
	var tom: Node3D = jeu._tom
	var cab: CabaneHuck = jeu._cabane
	var o := QuartierBois.ARBRE_CABANE
	var h := QuartierBois.CABANE_H
	tom.global_position = Vector3(QuartierBois.SENTIER_CABANE[1].x, 0.1, QuartierBois.SENTIER_CABANE[1].y)
	await _attendre(0.5)
	for p in QuartierBois.SENTIER_CABANE.slice(1):
		await _aller(p)
	_verifier(await _grimper_a_la_cabane(), "Tom grimpe (%.2f m)" % tom.global_position.y)
	jeu._camera.lacet = deg_to_rad(-60.0)
	await _photo("cabane-1-plancher")
	_verifier(await _aller(o + Vector2(-1.9, 0.2), 0.35) and await _aller(o + Vector2(0.0, 0.3), 0.35), "il passe la porte")
	_verifier(cab.dans_la_piece(tom.global_position) and jeu._camera.limite < 3.0, "il est dans la pièce, la caméra se rapproche")
	await _attendre(0.6)
	await _photo("cabane-2-dedans")
	# Contre chaque mur : il s'arrête, il ne passe pas au travers.
	for d in [Vector2(6, 0.9), Vector2(1.7, 6), Vector2(1.9, -6)]:
		await _aller(o + Vector2(0.1, 0.8 if d.y > -1 else -0.9), 0.35)
		jeu._camera.lacet = atan2(-(d.x - 0.1), -(d.y - 0.8))
		Input.action_press("avancer")
		await _attendre(1.6)
		Input.action_release("avancer")
		_verifier(cab.dans_la_piece(tom.global_position), "le mur vers (%.0f, %.0f) l'arrête" % [d.x, d.y])
		await _aller(o + Vector2(0.0, 0.3), 0.4)
	for i in 120:
		if cab.huck_etat == CabaneHuck.ASSIS:
			break
		await _attendre(0.1)
	_verifier(cab.huck_etat == CabaneHuck.ASSIS and jeu._huck.global_position.distance_to(cab.monde(CabaneHuck.PLACE)) < 0.4, "Huck est monté et s'est assis contre le tronc")
	jeu._camera.lacet = deg_to_rad(-75.0)
	await _attendre(0.8)
	await _photo("cabane-3-huck")
	_verifier(jeu.get_node("Chien").global_position.y < 0.5, "le chien attend en bas")
	_verifier(await _aller(o + Vector2(-1.9, 0.3), 0.35) and await _aller(o + Vector2(CabaneHuck.ARRIVEE.x, CabaneHuck.ARRIVEE.z), 0.35), "il ressort jusqu'aux marches")
	await _attendre(0.3)
	jeu._interagir()
	await _attendre(5.5)
	_verifier(cab.etat == CabaneHuck.EN_BAS and tom.global_position.y < 0.3, "il redescend")
	for i in 150:
		if cab.huck_etat == CabaneHuck.AVEC_TOM:
			break
		await _attendre(0.1)
	_verifier(cab.huck_etat == CabaneHuck.AVEC_TOM and jeu._huck.guide == tom and jeu._huck.global_position.y < 0.5, "Huck redescend et suit Tom de nouveau")
	_verifier(jeu._huck.animation_forcee == "" and jeu.get_node("Chien").guide == tom, "le chien aussi")
	_verifier(await _grimper_a_la_cabane(), "il peut remonter")
	# Il saute du bord : il retombe sur ses pieds, et n'est coincé nulle part.
	jeu._camera.lacet = deg_to_rad(90.0)
	Input.action_press("avancer")
	await _attendre(2.5)
	Input.action_release("avancer")
	await _attendre(1.0)
	_verifier(tom.global_position.y < 0.3 and cab.etat == CabaneHuck.EN_BAS, "il saute du bord et atterrit (%.2f m)" % tom.global_position.y)
	_verifier(await _aller(QuartierBois.SENTIER_CABANE[2]) and await _aller(QuartierBois.SENTIER_CABANE[1]) and await _aller(QuartierBois.SENTIER_CABANE[0]), "il repart par le sentier")
	await _attendre(4.0)
	_verifier(jeu._huck.guide == tom and jeu._huck.global_position.distance_to(tom.global_position) < 6.0, "Huck l'a rejoint")
	# Une partie enregistrée là-haut : tout le monde est à sa place, et on peut parler à Huck assis.
	tom.global_position = cab.monde(Vector3(-0.3, h + 0.05, 0.6))
	cab.reprendre()
	await _attendre(1.0)
	_verifier(tom.global_position.y > h - 0.1 and cab.huck_etat == CabaneHuck.ASSIS and jeu._huck.global_position.y > h - 0.1, "partie reprise dans la cabane")
	var mots: Array[String] = ["On est bien, ici."]
	jeu._ouvrir_dialogue(jeu._huck, mots)
	await _attendre(1.5)
	await _photo("cabane-4-parler")
	_verifier(jeu._huck.animation_forcee == "assis", "il parle assis")
	await _fin_dialogue()
	# Tom part très loin d'un coup (ce qui arrive en changeant de partie) : Huck ne reste pas perché.
	tom.global_position = Vector3(30, 0.1, -9)
	await _attendre(2.0)
	_verifier(jeu._huck.guide == tom and jeu._huck.global_position.distance_to(tom.global_position) < 6.0, "Huck n'est pas oublié là-haut")


const PEINTS := [2, 5, 7]

func _essai_sauver() -> void:
	for i in PEINTS:
		jeu._cible = {type = "palissade", cible = i}
		jeu._interagir()
	jeu._palissade.etape = QuetePalissade.PERSUADER
	jeu._peche.carnet = {bass = {n = 2, record = 44}}
	jeu._palissade.tresors.assign(["pomme"])
	await _attendre(0.4)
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
	_verifier(jeu._palissade.etape == QuetePalissade.PERSUADER and jeu._palissade.tresors == ["pomme"], "même étape avec Ben, même trésor")
	_verifier(jeu._palissade.ben.global_position.distance_to(Vector3(5, 0, 9.7)) < 2.0, "Ben attend près de la clôture")
	_verifier(int(jeu._peche.carnet.bass.n) == 2 and int(jeu._peche.carnet.bass.record) == 44, "même carnet de pêche")
	jeu._partie_prete = false
	Sauvegarde.effacer()


## Partie enregistrée sur l'île en pleine aventure, relue par un autre lancement (--partie=essaiile).
func _essai_sauver_ile() -> void:
	var av: Aventures = jeu._aventures
	av.pirates = 3
	av.tresor = Aventures.TRESOR_FINI
	av.suivie = "pirates"
	av.trouvees.assign([10, 0])
	jeu._tom.global_position = Aventures.sol(Aventures.lieu_feu() + Vector2(0, 1.5)) + Vector3(0, 0.1, 0)
	await _attendre(0.8)
	jeu._sauver_partie()
	_verifier(not Sauvegarde.lire().is_empty(), "la partie est écrite")


func _essai_relire_ile() -> void:
	await _attendre(1.5)
	var av: Aventures = jeu._aventures
	var tom: CharacterBody3D = jeu._tom
	_verifier(Vector2(tom.global_position.x, tom.global_position.z).distance_to(Aventures.lieu_feu()) < 2.5 and tom.is_on_floor(), "Tom est toujours sur l'île : %s" % tom.global_position)
	_verifier(av.pirates == 3 and av.tresor == Aventures.TRESOR_FINI and av.trouvees.size() == 2, "mêmes étapes et trouvailles")
	_verifier(av._flammes.visible and av._coffre.visible, "le feu brûle et le coffre est là")
	_verifier(jeu._huck.global_position.distance_to(tom.global_position) < 5.0 and jeu.get_node("Chien").global_position.distance_to(tom.global_position) < 5.0, "Huck et le chien sont avec lui : %s %s" % [jeu._huck.global_position, jeu.get_node("Chien").global_position])
	await _photo("ile-coffre")
	jeu._partie_prete = false
	Sauvegarde.effacer()


## Partie enregistrée dans la cabane, puis relue par un autre lancement (--partie=essaicab).
func _essai_sauver_cabane() -> void:
	jeu._tom.global_position = jeu._cabane.monde(Vector3(-0.3, QuartierBois.CABANE_H + 0.05, 0.6))
	await _attendre(0.5)
	jeu._sauver_partie()
	_verifier(not Sauvegarde.lire().is_empty(), "la partie est écrite")


func _essai_relire_cabane() -> void:
	await _attendre(1.0)
	var cab: CabaneHuck = jeu._cabane
	_verifier(cab.dans_la_piece(jeu._tom.global_position), "Tom est toujours dans la pièce : %s" % jeu._tom.global_position)
	_verifier(cab.huck_etat == CabaneHuck.ASSIS and cab.dans_la_piece(jeu._huck.global_position), "Huck est assis à sa place")
	_verifier(jeu.get_node("Chien").global_position.y < 0.5, "le chien est en bas")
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
	jeu._peche.carnet = {chat = {n = 3, record = 61}, botte = {n = 1, record = 30}}
	jeu._palissade.tresors.assign(["pomme", "bille"])
	jeu._menu._montrer_page(true)
	_verifier("61 cm" in jeu._menu._textes[0].text and "bille" in jeu._menu._textes[1].text, "le carnet montre les prises et les trésors")
	await _photo("menu-carnet")
	jeu._menu.fermer()
	_verifier(not get_tree().paused, "Reprendre relance le jeu")


func _repondre(n: int) -> void:
	for i in n:
		Input.action_press("reculer")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("reculer")
		await get_tree().process_frame
	_verifier(jeu._choisie == n, "réponse %d surlignée" % (n + 1))
	jeu._interagir()
	await _attendre(0.1)


func _peindre_un(i: int, photo := "") -> void:
	var tom: CharacterBody3D = jeu._tom
	var c: Vector3 = jeu._cour.sections_a_peindre[i].centre
	tom.global_position = Vector3(c.x, 0.1, c.z + 1.0)
	tom._modele.rotation.y = 0.0
	jeu._camera.lacet = deg_to_rad(38.0)
	await _attendre(0.3)
	_verifier(jeu._cible.get("type", "") == "palissade", "la clôture est à portée (cible %s, Huck à %.1f m, Tom %s)" % [str(jeu._cible.get("type", "rien")), jeu._huck.global_position.distance_to(tom.global_position), tom.global_position])
	jeu._interagir()
	await _attendre(0.3)
	_verifier(tom.occupe() and jeu._cible.is_empty(), "pas de deuxième coup pendant le premier")
	if photo != "":
		for k in 4:
			await _photo("%s-%d" % [photo, k])
			await _attendre(0.42)
	while tom.occupe():
		await get_tree().process_frame


func _essai_palissade() -> void:
	var q: QuetePalissade = jeu._palissade
	var tom: CharacterBody3D = jeu._tom
	_verifier("ne va pas se peindre" in q.polly.repliques[0], "Polly réclame le travail")
	await _peindre_un(9, "palissade-1-tom")
	await _peindre_un(8)
	_verifier(q.etape == QuetePalissade.SEUL, "Ben n'est pas encore là")
	await _peindre_un(7)
	_verifier(q.etape == QuetePalissade.BEN_VIENT, "au troisième morceau, Ben arrive")
	for i in 200:
		if jeu._parle_avec:
			break
		await _attendre(0.1)
	_verifier(jeu._parle_avec == q.ben, "Ben engage la conversation (distance %.1f m)" % q.ben.global_position.distance_to(tom.global_position))
	await _attendre(0.5)
	await _photo("palissade-2-ben")
	jeu._interagir()
	jeu._interagir()
	_verifier(not jeu._question.is_empty() and jeu._question.reponses.size() == 3, "trois réponses possibles")
	await _repondre(1)
	await _fin_dialogue()
	_verifier(q.etape == QuetePalissade.PERSUADER and tom.peut_bouger, "mauvaise réponse : Ben refuse")
	jeu._ouvrir_dialogue(q.ben)
	jeu._interagir()
	jeu._interagir()
	await _attendre(0.4)
	await _photo("palissade-3-question")
	await _repondre(0)
	jeu._interagir()
	jeu._interagir()
	await _attendre(0.2)
	await _photo("palissade-4-question")
	await _repondre(0)
	await _fin_dialogue()
	_verifier(q.etape == QuetePalissade.BEN_PEINT and "pomme" in q.tresors, "Ben donne sa pomme et prend le pinceau")
	# Tom regarde faire, de trois quarts.
	tom.global_position = Vector3(7.8, 0.1, 11.0)
	var debut := Time.get_ticks_msec()
	var photo := 0
	if photos == "":
		Engine.time_scale = 3.0  # sans photos, pas la peine d'attendre
	var loin_max := 0.0
	while q.etape == QuetePalissade.BEN_PEINT and Time.get_ticks_msec() - debut < 90000:
		var d := q.ben.global_position - tom.global_position
		jeu._camera.lacet = atan2(-d.x, -d.z) + 0.25
		if q.ben.peint and photo < 5:
			await _photo("palissade-5-ben-%d" % photo)
			photo += 1
		if q.ben.peint and q._t > 1.0 and q._t < 3.0:
			var poils: Vector3 = q._pinceau_ben.global_transform * Vector3(0, 0.31, 0)
			loin_max = maxf(loin_max, absf(poils.z - 8.22))
		await _attendre(0.23)
	_verifier(loin_max > 0.0 and loin_max < 0.12, "le pinceau de Ben reste contre le bois (%.2f m au plus)" % loin_max)
	Engine.time_scale = 1.0
	_verifier(q.compter() == 10 and q.etape == QuetePalissade.A_MONTRER, "Ben finit la clôture en %.0f s" % ((Time.get_ticks_msec() - debut) / 1000.0))
	await _attendre(1.3)
	_verifier(jeu._parle_avec == q.ben and "bille" in q.tresors, "il offre sa bille")
	await _fin_dialogue()
	await _photo("palissade-6-fini")
	tom.global_position = q.polly.global_position + Vector3(1.4, 0.1, 0.6)
	await _attendre(0.3)
	jeu._ouvrir_dialogue(q.polly)
	await _attendre(0.5)
	await _photo("palissade-7-polly")
	await _fin_dialogue()
	_verifier(q.etape == QuetePalissade.FINIE and jeu._hud.quetes[1].fini and "tarte" in q.tresors, "Polly est ravie, la quête est cochée")


func _essai_outils() -> void:
	var tom: CharacterBody3D = jeu._tom
	jeu._huck.visible = false
	jeu.get_node("Chien").visible = false
	jeu.get_node("Interface").visible = false
	var cam := Camera3D.new()
	cam.fov = 40
	jeu.add_child(cam)
	var ben: Pnj = jeu._palissade.ben
	tom.global_position = Vector3(6.1, 0.1, 8.98)
	ben.global_position = Vector3(3.0, 0.1, 8.91)
	ben.regarder(Vector3(3.0, 0, 8.0))
	await _attendre(0.4)
	for a in [["peindre", 1.6, tom], ["ben", 1.6, ben], ["tirer", 0.8, tom], ["pecher_lancer", 1.6, tom], ["pecher_attendre", 1.0, tom]]:
		if a[0] == "ben":
			jeu._palissade._montrer_pinceau(true)
			await _attendre(0.8)
		else:
			tom.jouer_action(a[0], 6.0, Vector3(6.1, 0, 0))
		cam.global_position = a[2].global_position + (Vector3(2.7, 1.5, 1.5) if not "pecher" in a[0] else Vector3(5.0, 1.8, 2.2))
		cam.look_at(a[2].global_position + Vector3(0, 1.0 if not "pecher" in a[0] else 1.5, -0.3))
		cam.current = true
		var p: Node3D = tom.outils._objets.pinceau if a[0] == "peindre" else jeu._palissade._pinceau_ben
		var mini_z := INF
		var maxi_z := -INF
		var maxi_y := -INF
		for k in 24:
			if k % 6 == 0:
				await _photo("outil-%s-%d" % [a[0], k / 6])
			await _attendre(a[1] / 24.0)
			var poils: Vector3 = p.global_transform * Vector3(0, 0.31, 0)
			mini_z = minf(mini_z, poils.z)
			maxi_z = maxf(maxi_z, poils.z)
			maxi_y = maxf(maxi_y, poils.y)
		if a[0] in ["peindre", "ben"]:
			print("  %s : bout des poils entre %.2f et %.2f m du bois, au plus haut %.2f m" % [a[0], mini_z - 8.22, maxi_z - 8.22, maxi_y])
	_verifier(tom.outils.outil == "canne", "la canne est en main")


func _attendre_etat(etat: int, limite := 12.0) -> bool:
	var fin := Time.get_ticks_msec() + int(limite * 1000)
	while Time.get_ticks_msec() < fin and jeu._peche.etat != etat:
		await get_tree().process_frame
	return jeu._peche.etat == etat


func _essai_peche() -> void:
	var tom: CharacterBody3D = jeu._tom
	var p: Peche = jeu._peche
	p.rng.seed = 5
	jeu._hud.outil = 1
	tom.global_position = Vector3(16.5, 0.1, 5.0)
	await _attendre(0.2)
	jeu._utiliser_outil()
	_verifier(not p.active(), "pas de pêche loin du fleuve")
	tom.global_position = Vector3(16.5, 0.1, jeu._cour.rive(16.5) + 0.9)
	jeu._camera.lacet = 0.0
	jeu._camera.placer_immediatement()
	await _attendre(0.4)
	jeu._utiliser_outil()
	for k in 4:
		await _attendre(0.42)
		await _photo("peche-1-lancer-%d" % k)
	_verifier(await _attendre_etat(Peche.ATTENTE), "le bouchon flotte, à %.1f m" % p._but.distance_to(tom.global_position))
	_verifier(p._but.z < jeu._cour.rive(p._but.x) - 0.5, "il est bien dans l'eau")
	p._touche = 1.2
	await _attendre(0.5)
	await _photo("peche-2-attente")
	p.ferrer()
	_verifier(not p.active() and p.carnet.is_empty() and tom.outils.outil == "", "trop tôt : la ligne remonte vide")
	jeu._utiliser_outil()
	await _attendre_etat(Peche.ATTENTE)
	p._touche = 0.3
	_verifier(await _attendre_etat(Peche.MORD), "ça mord")
	await _attendre(0.25)
	_verifier(jeu._hud.invite.get("texte", "") == "Ferrer !", "l'invite s'affiche")
	await _photo("peche-3-mord")
	_verifier(await _attendre_etat(Peche.ATTENTE), "trop tard : la ligne reste à l'eau")
	p._touche = 0.3
	await _attendre_etat(Peche.MORD)
	jeu._interagir()
	_verifier(p.etat == Peche.PRISE and p.carnet.size() == 1, "E ferre : %s" % str(p.carnet))
	await _attendre(1.6)
	await _photo("peche-4-prise")
	for id in Peche.POISSONS:   # chaque espèce, pour la photo
		p._poisson.queue_free()
		p._attraper(id)
		await _attendre(1.5)
		await _photo("peche-5-%s" % id)
	_verifier(p.carnet.size() == Peche.POISSONS.size(), "le carnet est complet")
	Input.action_press("avancer")
	await _attendre(0.3)
	Input.action_release("avancer")
	_verifier(not p.active() and not tom.occupe(), "marcher range la canne")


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
## La maison de Becky : de la rue au portail, puis à la porte, et la clôture arrête bien Tom.
func _essai_becky() -> void:
	jeu._huck.visible = false
	jeu._huck.global_position = Vector3(0, 0.1, 40)
	jeu._tom.global_position = Vector3(-65.5, 0.1, 14.0)
	var ok := true
	for p in [Vector2(-65.5, 24), Vector2(-64.6, 33), Vector2(-61.5, 42), Vector2(-59.2, 54), Vector2(-58.8, 66.5)]:
		ok = ok and await _aller(p, 1.0)
	_verifier(ok, "Tom monte de la rue au portail")
	_verifier(jeu._tom.global_position.y > 4.2, "il est en haut de la colline (%.1f m)" % jeu._tom.global_position.y)
	ok = await _aller(QuartierThatcher.PORTAIL + Vector2(-1.5, 0), 0.8) and await _aller(QuartierThatcher.PORTE, 0.8)
	_verifier(ok, "il passe le portail et va jusqu'à l'arche")
	ok = await _aller(QuartierThatcher.PORTE + Vector2(-3.4, 0), 0.6)
	_verifier(ok and jeu._tom.global_position.y > QuartierThatcher.HAUT + 0.2, "il monte sous le porche (%.2f m)" % (jeu._tom.global_position.y - QuartierThatcher.HAUT))
	ok = await _aller(QuartierThatcher.PORTE + Vector2(-3.2, -5.0), 0.6) and await _aller(QuartierThatcher.PORTE + Vector2(1.0, -5.0), 0.8)
	_verifier(ok, "il longe la galerie et redescend sur la pelouse")
	# Becky se promène dans son jardin ; Tom la rejoint et lui parle.
	var becky: Pnj = null
	for p in jeu._pnjs:
		if p.nom == "Becky Thatcher":
			becky = p
	_verifier(becky != null and becky._anim != null, "Becky est là, avec ses animations")
	var parcouru := 0.0
	var avant := becky.global_position
	var xs := Vector2(avant.x, avant.x)
	for i in 48:   # 24 s : un aller-retour, pauses de 2 à 5 s comprises
		await _attendre(0.5)
		parcouru += avant.distance_to(becky.global_position)
		avant = becky.global_position
		xs = Vector2(minf(xs.x, avant.x), maxf(xs.y, avant.x))
	_verifier(xs.x < -70.2 and xs.y > -65.4, "elle va d'un bout à l'autre de sa promenade (x de %.1f à %.1f)" % [xs.x, xs.y])
	_verifier(parcouru > 1.5 and absf(becky.global_position.y - Relief.hauteur(avant.x, avant.z)) < 0.25, "elle se promène au sol dans le jardin (%.1f m)" % parcouru)
	jeu._tom.global_position = Abords.sol(becky.global_position.x, becky.global_position.z + 1.4, 0.1)
	await _attendre(0.2)
	jeu._ouvrir_dialogue(becky)
	await _attendre(1.5)
	_verifier(becky._anim.current_animation == "parler", "elle parle à Tom")
	await _photo("becky-dialogue")
	for i in 10:
		if jeu._parle_avec:
			jeu._interagir()
			await _attendre(0.3)
	_verifier(jeu._parle_avec == null, "le dialogue se termine")
	jeu._tom.global_position = Abords.sol(-60.8, 72.0, 0.1)
	await get_tree().physics_frame
	jeu._camera.lacet = PI * 0.5
	Input.action_press("avancer")
	await _attendre(1.5)
	Input.action_release("avancer")
	_verifier(jeu._tom.global_position.x > QuartierThatcher.X_CLOTURE, "la haie l'arrête")


## Amy devant la boulangerie, Joe devant la boucherie : au sol, avec leur nouveau modèle, et Tom leur parle.
func _essai_amy() -> void:
	await _essai_parler_a("Amy Lawrence", "amy")


func _essai_joe() -> void:
	await _essai_parler_a("Joe Harper", "joe")


func _essai_parler_a(nom: String, photo: String) -> void:
	jeu._huck.visible = false
	jeu._huck.global_position = Vector3(0, 0.1, 40)
	var pnj: Pnj = null
	for p in jeu._pnjs:
		if p.nom == nom:
			pnj = p
	_verifier(pnj != null and pnj._anim != null, nom + " est là, avec ses animations")
	jeu._tom.global_position = pnj.global_position + Vector3(0.3, 0, 5.0)
	_verifier(await _aller(Vector2(pnj.global_position.x + 0.3, pnj.global_position.z + 1.7), 0.5), "Tom s'approche")
	_verifier(absf(pnj.global_position.y) < 0.2, "les pieds sont au sol")
	await _attendre(0.3)
	jeu._ouvrir_dialogue(pnj)
	await _attendre(1.5)
	_verifier(pnj._anim.current_animation == "parler", "le personnage parle à Tom")
	await _photo(photo + "-dialogue")
	for i in 10:
		if jeu._parle_avec:
			jeu._interagir()
			await _attendre(0.3)
	_verifier(jeu._parle_avec == null, "le dialogue se termine")
	await _attendre(1.0)
	_verifier(pnj._anim.current_animation == "attendre", "la pose de repos revient")


## Tous les points de vue fixes du monde en un seul lancement (--essai=lieux [--lieu=debut1,debut2] --photos=dossier).
const VUES := {
	# La maison de Polly, aux mêmes endroits que l'animé (ép. 32 22:53, 47 03:17, 25 08:53, 25 11:26, 26 02:11, 09 05:29).
	"polly-facade": [2.4, -5.6, 0, 6, 6, 2.4], "polly-coin": [14.0, -5.0, 45, 4, 5, 2.4], "polly-ruelle": [9.4, -20.6, 172, 3, 4, 2.2],
	"polly-cour": [-4.9, -18.2, -92, 6, 3.5, 2.2], "polly-arriere": [5.5, -27.2, 180, 4, 6, 2.6], "polly-escalier": [-0.4, -24.0, -135, 6, 4.5, 2.3],
	"depart": [15.4, 5.6, 0, -4.6, 3.6, 1.6], "becky-chemin": [-59.6, 80.0, 6, -5, 5, 2.6], "becky-portail": [-58.6, 70.0, 68, -5, 5, 2.4],
	"becky-jardin": [-64.6, 67.0, 94, 2, 5.5, 2.6], "becky-montee": [-62.0, 41.0, 150, 0, 6, 2.8],
	"rue-enfilade": [-28, 13, 90, -5, 6, 2.4], "rue-nord": [-40, 16.5, 20, -3, 4, 2.4], "place": [-70, 13, 90, -4, 7, 2.5],
	"rue-est": [-12, 13, 90, -3, 7, 2.6], "maisons": [-2.6, 31, 215, -2, 6, 2.6], "douglas": [41.5, 34, 180, 3, 6, 2.6], "douglas-jardin": [42, 43, 178, 6, 5, 2.4],
	"cabane": [76.6, -15.0, -68, 13, 5, 2.4], "cabane-sentier": [71.0, -6.6, -48, 4, 5, 2.4], "cabane-dessous": [82.8, -12.6, -22, 22, 4.5, 2.0], "clairiere": [51.5, 4.5, -48, -3, 6, 2.4],
	"cabane-dedans": [84.6, -17.6, -80, -6, 3, 1.5, 4.3], "cabane-fenetre": [85.6, -16.7, 12, -4, 3, 1.5, 4.3], "cabane-plancher": [83.0, -17.4, 28, -6, 3.2, 1.6, 4.3], "cabane-entree": [82.7, -17.9, -78, -5, 3.2, 1.6, 4.3], "ile": [40, -40, 72, -1, 5, 2.4], "ile-pres": [-52, -68, 8, -6, 7, 3.0], "ile-camp": [-50, -84, 20, -8, 6, 2.8], "ile-sommet": [-66.5, -90.5, 62, -4, 6, 2.8], "ile-crique": [-45, -80.5, 0, -4, 6, 2.8], "ile-loin": [-5, -40, 62, -2, 5, 2.4], "cimetiere": [-90, -5, 20, -5, 6, 2.6],
	"maison-b": [-13.6, 14.5, 180, -4, 6, 2.6], "maison-d": [29, 13.5, 180, -4, 6, 2.6], "maison-d-cote": [38, 18, 135, -12, 7, 2.6], "maison-e": [-33, 40, -90, -6, 6, 2.6], "maison-c": [-8, -3, 90, -3, 6, 2.6], "ecole-loin": [-3, 46, 180, 4, 6, 2.6], "maison-f": [3, 33, 70, -14, 6, 2.6], "pont": [-2.9, 25.5, 184, -4, 5, 2.6], "pont-cote": [-5.8, 30.8, -118, -8, 5, 2.8], "pont-dedans": [-2.6, 34.5, 184, -2, 3.5, 2.0], "ruisseau": [-12, 33.0, -90, -12, 6, 3.0], "cim-pre": [-91.5, -5.5, 0, -6, 6, 2.8], "cim-loin": [-73.5, -12, 82, -6, 7, 3.2], "eglise-loin": [-85, 5.0, 62, 6, 7, 2.6], "eglise": [-92, 0.5, 66, -2, 5, 2.6], "ecole": [-3, 52, 180, 2, 7, 2.8], "bois": [57, 7, -60, -3, 6, 2.2], "belvedere": [-36, -6, 55, -2, 6, 2.6], "belvedere-haut": [-47, -10, 0, -6, 6, 2.6], "grand-pre": [62, 36, -105, -2, 6, 2.6], "mare": [62, 8, -115, -10, 6, 2.6], "quai": [40, -18.5, 0, -4, 7, 2.6],  "puits": [-74.5, 17.5, 55, -4, 6, 2.6], "puits-face": [-78, 20, 0, -2, 4, 2.6], "place-loin": [-64, 13.5, 90, -5, 7, 2.8], "place-epicerie": [-73, 17.5, -28, -2, 6, 2.6], "saloon": [-35, 9.5, 180, -2, 5.5, 2.6], "port-rang": [39.5, -23.5, -105, 0, 7, 3.0], "port-vapeur": [44, -26.8, -35, -6, 6, 2.8], "port-estacade": [50, -28.6, 0, -3, 4, 2.6], "port-bout": [50, -39.5, 0, 0, 5, 2.8], "port-ponton": [40, -43, -115, -2, 6, 2.6], "quai-haut": [45.5, -26.6, -62, -8, 6, 2.2], "quai-ponton": [40, -43, 163, -3, 6, 2.2],
	"est-rue": [-60, 13, -90, -4, 6, 2.4], "est-croisement": [0, 13, -90, -4, 6, 2.4], "est-carrefour": [14.8, 10.5, 0, -14, 5, 2.4], "est-ecole": [-3.5, 58, 0, -6, 6, 2.6], "est-manoir": [42, 42, 0, -4, 6, 2.6],
}

func _essai_lieux() -> void:
	var filtre := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lieu="):
			filtre = a.get_slice("=", 1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for nom: String in VUES:
		if not Array(filtre.split(",")).any(func(f): return nom.begins_with(f)):
			continue
		var v: Array = VUES[nom]
		jeu._tom.global_position = Vector3(v[0], (v[6] if v.size() > 6 else Relief.hauteur(v[0], v[1])) + 0.1, v[1])
		if v.size() > 6:
			jeu._cabane.reprendre()
		if v.size() <= 6:
			jeu._huck.global_position = jeu._tom.global_position + Vector3(-1.2, 0.2, -0.6)
		jeu._camera.lacet = deg_to_rad(v[2])
		jeu._camera.tangage = deg_to_rad(v[3])
		jeu._camera.distance = v[4]
		jeu._camera.hauteur_visee = v[5]
		await _attendre(0.9)
		var debut := Time.get_ticks_usec()
		for i in 60:
			await RenderingServer.frame_post_draw
		print("VITESSE %-14s %.1f i/s" % [nom, 60.0e6 / (Time.get_ticks_usec() - debut)])
		await _photo("lieu-" + nom)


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
		if "--ben" in OS.get_cmdline_user_args():  # seulement Ben, à qui on donne une promenade
			if h.nom != "Ben Rogers":
				continue
			h.ronde.assign([h.global_position + Vector3(9, 0, -2), h.global_position + Vector3(-9, 0, -2)])
			h.vitesse_ronde = 1.6
		if "--amy" in OS.get_cmdline_user_args():  # seulement Amy, à qui on donne une promenade
			if h.nom != "Amy Lawrence":
				continue
			h.ronde.assign([h.global_position + Vector3(6, 0, 1.5), h.global_position + Vector3(-6, 0, 1.5)])
			h.vitesse_ronde = 0.7
		if "--joe" in OS.get_cmdline_user_args():  # seulement Joe, à qui on donne une promenade
			if h.nom != "Joe Harper":
				continue
			h.ronde.assign([h.global_position + Vector3(8, 0, 3.0), h.global_position + Vector3(-8, 0, 3.0)])
			h.vitesse_ronde = 1.75
		if "--marchands" in OS.get_cmdline_user_args():  # le boulanger et l'épicier, à qui on donne une promenade dans la rue
			if h.nom not in ["Le boulanger", "L'épicier"]:
				continue
			h.ronde.assign([h.global_position + Vector3(6, 0, 3.0), h.global_position + Vector3(-6, 0, 3.0)])
			h.vitesse_ronde = 0.85
		if "--becky" in OS.get_cmdline_user_args() and h.nom != "Becky Thatcher":
			continue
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


## Tom marche jusqu'à la porte de chaque lieu refait : il doit la toucher (moins d'un mètre), en haut des marches, sans la traverser.
## Le quai : monter la pente, aller au bout du ponton, en revenir ; ne pas pouvoir sauter dans l'eau ; atteindre l'entrepôt.
func _essai_quai() -> void:
	jeu._huck.visible = false
	jeu._huck.global_position = Vector3(0, 0.1, 40)
	var tom: Node3D = jeu._tom
	tom.global_position = Vector3(39.4, 0.1, -16.5)
	await _attendre(0.2)
	var ok: bool = await _aller(Vector2(40, -20.5), 0.6)
	ok = ok and await _aller(Vector2(40, -26.5), 0.6)
	_verifier(ok and tom.global_position.y > 1.2, "Tom monte sur le quai (hauteur %.2f m)" % tom.global_position.y)
	ok = await _aller(Vector2(40, -35), 0.6)
	ok = ok and await _aller(Vector2(40, -42.8), 0.6)
	_verifier(ok and absf(tom.global_position.y - QuartierFleuve.HAUT_PONTON) < 0.15, "il descend la passerelle jusqu'au bout du ponton (%.2f m)" % tom.global_position.y)
	ok = await _aller(Vector2(40, -35), 0.6)
	ok = ok and await _aller(Vector2(40, -26.4), 0.6)
	_verifier(ok and tom.global_position.y > 1.2, "il remonte sur le quai (%s)" % tom.global_position)
	# L'estacade : on y marche jusqu'au bout sans tomber.
	tom.global_position = Vector3(50, Relief.hauteur(50, -26.5) + 0.1, -26.5)
	await _attendre(0.2)
	ok = await _aller(Vector2(50, -41.0), 0.6)
	_verifier(ok and tom.global_position.y > 1.5, "il marche jusqu'au bout de l'estacade (%s)" % tom.global_position)
	for q: Array in [[0.0, 50.0, -40.5], [PI * 0.5, 47.0, -36.0], [-PI * 0.5, 53.0, -33.0]]:
		tom.global_position = Vector3(q[1], 1.8, q[2])
		jeu._camera.lacet = q[0]
		Input.action_press("avancer")
		await _attendre(0.5)
		Input.action_press("sauter")
		await _attendre(1.0)
		Input.action_release("sauter")
		Input.action_release("avancer")
		_verifier(tom.global_position.y > 1.4, "il ne tombe pas de l'estacade (%s)" % tom.global_position)
	for x: float in [32.0, 38.0, 42.2, 57.0, 62.0]:
		tom.global_position = Vector3(x, Relief.hauteur(x, -26.0) + 0.1, -26.0 if x != 57.0 else -23.6)
		jeu._camera.lacet = 0.0
		Input.action_press("avancer")
		for k in 3:
			await _attendre(0.5)
			Input.action_press("sauter")
			await _attendre(0.1)
			Input.action_release("sauter")
		await _attendre(0.7)
		Input.action_release("avancer")
		var p := tom.global_position
		_verifier(p.z > QuartierFleuve.Z_CRETE and p.y > Relief.hauteur(p.x, p.z) - 0.2, "x = %.0f : il ne tombe pas à l'eau en sautant (z = %.2f, y = %.2f)" % [x, p.z, p.y])
	# Au bout du ponton non plus.
	tom.global_position = Vector3(40, 0.6, -42.0)
	Input.action_press("avancer")
	await _attendre(0.4)
	Input.action_press("sauter")
	await _attendre(1.2)
	Input.action_release("sauter")
	Input.action_release("avancer")
	_verifier(tom.global_position.y > 0.3, "il ne saute pas du bout du ponton")
	tom.global_position = Vector3(55.3, 1.5, -25.6)
	jeu._camera.lacet = PI
	Input.action_press("avancer")
	await _attendre(3.0)
	Input.action_release("avancer")
	_verifier(tom.global_position.z > -22.4, "il atteint la porte de l'entrepôt (z = %.2f)" % tom.global_position.z)
	tom.global_position = Vector3(45.5, 1.5, -27.3)
	jeu._camera.lacet = 0.0
	await _attendre(0.3)
	jeu._hud.outil = 1
	jeu._utiliser_outil()
	_verifier(jeu._peche.active(), "il peut pêcher du haut du quai")


## Huck et le chien suivent Tom sur le quai et le ponton sans tomber à l'eau.
## Le radeau : du ponton à l'île Jackson, le camp, le sommet, la grotte, et retour.
func _essai_ile() -> void:
	var tom: Node3D = jeu._tom
	tom.global_position = Vector3(40, 0.6, -42.6)
	await _attendre(0.6)
	_verifier(jeu._cible.get("type") == "radeau", "E propose le radeau au bout du ponton")
	jeu._interagir()
	await _attendre(2.5)
	var ici := Vector2(tom.global_position.x, tom.global_position.z)
	_verifier(ici.distance_to(Vector2(QuartierFleuve.crique().x, QuartierFleuve.crique().z)) < 2.5, "il arrive à la crique (%s)" % tom.global_position)
	await _photo("ile-1-arrivee")
	var w := func(x: float, z: float) -> Vector2: return QuartierFleuve.ILE + Vector2(x, z)
	_verifier(await _aller(w.call(9.0, 6.0), 0.8) and await _aller(w.call(5.0, 3.0), 0.8), "il marche jusqu'au camp")
	await _photo("ile-2-camp")
	var s: Vector2 = QuartierFleuve.SOMMET
	var monte: bool = await _aller(w.call(-3.0, 0.0), 1.0) and await _aller(w.call(s.x + 2.0, s.y + 1.0), 1.0)
	_verifier(monte and tom.global_position.y > 4.5, "il monte au sommet (%.1f m)" % tom.global_position.y)
	await _photo("ile-3-sommet")
	await _aller(w.call(-13.0, 30.0), 1.0)
	_verifier(tom.global_position.z < QuartierFleuve.ILE.y + QuartierFleuve.ILE_RAYON.y + 0.5 and tom.global_position.y > -0.2, "le bord de l'eau l'arrête (%s)" % tom.global_position)
	tom.global_position = QuartierFleuve.crique() + Vector3(0, 0.2, 0)
	await _attendre(0.6)
	_verifier(jeu._cible.get("type") == "radeau", "E propose de rentrer")
	jeu._interagir()
	await _attendre(2.5)
	_verifier(tom.global_position.distance_to(Radeau.EMBARCADERE) < 1.5, "il est de retour au ponton (%s)" % tom.global_position)


## Toutes les aventures, du début à la fin, avec la touche E.
func _essai_aventures() -> void:
	var tom: CharacterBody3D = jeu._tom
	var av: Aventures = jeu._aventures
	var aller_la := func(p: Vector2) -> void:
		tom.global_position = Aventures.sol(p) + Vector3(0, 0.15, 0)
		tom.velocity = Vector3.ZERO
		await _attendre(0.5)
	var parler := func(nom: String) -> void:
		var pnj: Pnj = null
		for h: Pnj in jeu._pnjs:
			if h.nom == nom:
				pnj = h
		jeu._ouvrir_dialogue(pnj, av.repliques(nom))
		await _fin_dialogue()
		await _attendre(0.2)
	# Les trouvailles : chacune se ramasse en passant dessus.
	for i in Aventures.TROUVAILLES.size():
		var p: Vector2 = Aventures.TROUVAILLES[i][1]
		await aller_la.call(p)
		_verifier(i in av.trouvees, "%s se ramasse (%s, Tom en %s)" % [Aventures.TROUVAILLES[i][0], p, tom.global_position])
	# Et chacune s'atteint vraiment à pied : depuis 5 m, d'au moins un des quatre côtés.
	for i in Aventures.TROUVAILLES.size():
		var p: Vector2 = Aventures.TROUVAILLES[i][1]
		var atteint := false
		for d: Vector2 in [Vector2(0, 5), Vector2(5, 0), Vector2(-5, 0), Vector2(0, -5)]:
			av.trouvees.erase(i)
			av._poser_trouvailles()
			await aller_la.call(p + d)
			if Vector2(tom.global_position.x, tom.global_position.z).distance_to(p) < 1.5:
				continue  # posé trop près : ce côté ne prouve rien
			await _aller(p, 0.4, false)
			if i in av.trouvees:
				atteint = true
				break
		_verifier(atteint, "%s s'atteint à pied" % Aventures.TROUVAILLES[i][0])
	# Le trésor.
	await parler.call("Muff Potter")
	_verifier(av.tresor == 1, "Muff lance le trésor")
	for etape in range(1, Aventures.TRESOR_FINI):
		await aller_la.call(Aventures._lieu_tresor(etape) + Vector2(0, 0.6))
		_verifier(jeu._cible.get("type") == "aventure", "indice %d : E propose de chercher (%s, %s)" % [etape, tom.global_position, jeu._cible.get("type")])
		jeu._interagir()
		await _attendre(1.0)
	_verifier(av.tresor == Aventures.TRESOR_FINI, "le trésor est trouvé")
	# Les pirates.
	await aller_la.call(Vector2(-50.0, 11.5))   # (Tom est resté sur l'île après le trésor)
	await parler.call("Joe Harper")
	_verifier(av.pirates == 1, "Joe lance les pirates")
	await aller_la.call(Vector2(QuartierFleuve.crique().x, QuartierFleuve.crique().z))
	_verifier(av.pirates == 2, "arrivée sur l'île")
	await aller_la.call(Aventures.lieu_feu() + Vector2(0, 1.2))
	_verifier(jeu._cible.get("type") == "aventure", "E propose d'allumer le feu")
	jeu._interagir()
	await _attendre(1.0)
	await aller_la.call(QuartierFleuve.ILE + QuartierFleuve.SOMMET + Vector2(2, 1))
	_verifier(av.pirates == 4, "le sommet est atteint (%.1f m)" % tom.global_position.y)
	await parler.call("Joe Harper")
	_verifier(av.pirates == Aventures.PIRATES_FINI, "les pirates sont terminés")
	# La course.
	await aller_la.call(Vector2(-20.0, 15.0))
	await parler.call("John Rogers")
	_verifier(av.course_reste > 10.0, "la course démarre (%.0f s)" % av.course_reste)
	await aller_la.call(Aventures.ARRIVEE_COURSE)
	_verifier(av.course_reste == 0.0 and av.course_record > 0.0, "la course se gagne")
	# Sauvegarde : ce qui est écrit se relit.
	var copie: Dictionary = JSON.parse_string(JSON.stringify(av.pour_sauvegarde()))
	av.trouvees.clear()
	av.tresor = 0
	av.reprendre(copie)
	_verifier(av.trouvees.size() == Aventures.TROUVAILLES.size() and av.tresor == Aventures.TRESOR_FINI, "la progression se relit")
	await _photo("aventures")


func _essai_quai_amis() -> void:
	var tom: Node3D = jeu._tom
	var amis := [jeu._huck, jeu.get_node("Chien")]
	tom.global_position = Vector3(39.4, 0.1, -16.5)
	for a: Node3D in amis:
		a.global_position = tom.global_position + Vector3(0.9 if a == jeu._huck else -0.9, 0.1, 1.5)
	var bas := 99.0
	for but in [Vector2(40, -24), Vector2(41.6, -26.6), Vector2(44.9, -27.0), Vector2(41.6, -26.6), Vector2(40, -27), Vector2(40, -42), Vector2(40, -27), Vector2(38.2, -24.2), Vector2(32.0, -24.2)]:  # côté terre : les balles de coton barrent le bord
		_verifier(await _aller(but, 0.7), "Tom arrive en %s (%s)" % [but, tom.global_position])
		await _attendre(1.2)
		for a: Node3D in amis:
			bas = minf(bas, a.global_position.y - (0.0 if a.global_position.z > -20.0 else 0.25))
			_verifier(a.global_position.distance_to(tom.global_position) < 9.0, "%s suit (%s)" % ["Huck" if a == jeu._huck else "le chien", a.global_position])
	_verifier(bas > -0.05, "personne à l'eau (point le plus bas : %.2f m)" % bas)


func _essai_village() -> void:
	jeu._huck.visible = false
	jeu._huck.global_position = Vector3(0, 0.1, 40)
	for t in [
			["l'école", [Vector2(-8, 13), Vector2(-3.5, 19), Vector2(-3, 52), Vector2(-1.6, 62.6)], Vector2(-1.6, 64.5), 0.2],
			["l'église", [Vector2(-80, 13), Vector2(-86, 3), Vector2(-92, -3), Vector2(-95.6, -5)], Vector2(-99, -5), 0.7],
			["le manoir Douglas", [Vector2(38, 13), Vector2(39.5, 24), Vector2(42, 38), Vector2(42, 46.5)], Vector2(42, 51.1), 1.15],
			["la banque", [Vector2(-20, 13), Vector2(-23.5, 15.0)], Vector2(-23.5, 18.4), 0.0],
			["la maison des Harper", [Vector2(8, 15), Vector2(13, 18.0), Vector2(13, 19.6)], Vector2(13, 23.5), 0.45],
			["la maison de Mme Watson", [Vector2(-10, 14), Vector2(-14.35, 16.0), Vector2(-14.35, 18.0)], Vector2(-14.35, 21.75), 0.45]]:
		var chemin: Array = t[1]
		jeu._tom.global_position = Abords.sol(chemin[0].x, chemin[0].y, 0.1)
		await _attendre(0.2)
		var ok := true
		for p in chemin.slice(1):
			ok = ok and await _aller(p, 0.6)
		_verifier(ok, "Tom arrive devant " + t[0])
		var porte: Vector2 = t[2]
		var d: Vector2 = porte - Vector2(jeu._tom.global_position.x, jeu._tom.global_position.z)
		jeu._camera.lacet = atan2(-d.x, -d.y)
		Input.action_press("avancer")
		await _attendre(4.0)
		Input.action_release("avancer")
		var tom: Vector3 = jeu._tom.global_position
		var reste := porte - Vector2(tom.x, tom.z)
		var haut := tom.y - Relief.hauteur(porte.x, porte.y)
		_verifier(reste.length() < 1.0 and reste.dot(d) > 0.0 and haut >= t[3] - 0.03, "il touche la porte (%.2f m, marche de %.2f m)" % [reste.length(), haut])


## Chasse aux défauts, sans fenêtre (--headless --essai=audit [--zone=x0,z0,x1,z1]) : compare ce qu'on VOIT et ce qui ARRÊTE Tom.
##   TRAVERSE  : un décor solide à hauteur de corps, mais rien n'arrête Tom ;   INVISIBLE : Tom est arrêté, mais il n'y a rien à voir.
## Une ligne par amas : genre, noeud, centre, étendue, nombre de cases de 40 cm.
func _essai_audit() -> void:
	var zone := Rect2(-125, -40, 230, 145)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--zone="):
			var v := a.get_slice("=", 1).split_floats(",")
			zone = Rect2(v[0], v[1], v[2] - v[0], v[3] - v[1])
	const COUCHE_VUE := 1 << 19
	for mi: MeshInstance3D in jeu._cour.find_children("*", "MeshInstance3D", true, false):
		var mat := mi.material_override as ShaderMaterial
		if mat == null and mi.mesh and mi.mesh.get_surface_count() > 0:
			mat = mi.mesh.surface_get_material(0) as ShaderMaterial
		if mi.mesh == null or not mi.is_visible_in_tree() or mat == null or mat.shader == null or not mat.shader.resource_path.ends_with("decor.gdshader") or mat.get_shader_parameter("motif") == 6:
			continue
		var forme := mi.mesh.create_trimesh_shape()
		if forme == null:
			continue
		forme.backface_collision = true
		var corps := StaticBody3D.new()
		corps.collision_layer = COUCHE_VUE
		corps.collision_mask = 0
		corps.set_meta("vient_de", str(jeu._cour.get_path_to(mi)))
		var cs := CollisionShape3D.new()
		cs.shape = forme
		corps.add_child(cs)
		jeu.add_child(corps)
		corps.global_transform = mi.global_transform
	await get_tree().physics_frame
	await get_tree().physics_frame
	var espace: PhysicsDirectSpaceState3D = jeu._tom.get_world_3d().direct_space_state
	var tronc := CylinderShape3D.new()
	tronc.radius = 0.12
	tronc.height = 0.7
	var large := CylinderShape3D.new()
	large.radius = 0.45
	large.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	var persos: Array[RID] = []
	for p in jeu.find_children("*", "CharacterBody3D", true, false):
		persos.append(p.get_rid())
	q.exclude = persos
	const PAS := 0.4
	var cases := {}
	var bloquees := {}
	for i in int(zone.size.x / PAS):
		for j in int(zone.size.y / PAS):
			var x := zone.position.x + i * PAS
			var z := zone.position.y + j * PAS
			# Au-dessus du sol réel (trottoir, terre-plein, perron) : on lance un rayon vers le bas depuis la hauteur du ventre.
			var h := Relief.hauteur(x, z)
			q.transform = Transform3D(Basis(), Vector3(x, h + 1.0, z))
			q.shape = tronc
			q.collision_mask = COUCHE_VUE
			var vus := espace.intersect_shape(q, 1)
			q.collision_mask = 1 | 8
			var arrete := not espace.intersect_shape(q, 1).is_empty()
			if arrete:
				bloquees[Vector2i(i, j)] = true
			if not vus.is_empty() and not arrete:
				# Rien non plus à 45 cm autour : Tom entrerait vraiment dedans.
				q.shape = large
				if not espace.intersect_shape(q, 1).is_empty():
					continue
				cases[Vector2i(i, j)] = "TRAVERSE  " + String(vus[0].collider.get_meta("vient_de"))
			elif vus.is_empty() and arrete:
				q.shape = large
				q.collision_mask = COUCHE_VUE
				if espace.intersect_shape(q, 1).is_empty():
					q.shape = tronc
					q.collision_mask = 1 | 8
					cases[Vector2i(i, j)] = "INVISIBLE " + str(jeu.get_path_to(espace.intersect_shape(q, 1)[0].collider))
	# L'intérieur creux d'une maison n'est pas un défaut : on ne garde que le bord, là où Tom peut arriver.
	for k: Vector2i in cases.keys():
		if cases[k].begins_with("INVISIBLE") and bloquees.has(k + Vector2i.LEFT) and bloquees.has(k + Vector2i.RIGHT) and bloquees.has(k + Vector2i.UP) and bloquees.has(k + Vector2i.DOWN):
			cases.erase(k)
	var lignes := []
	while not cases.is_empty():
		var depart: Vector2i = cases.keys()[0]
		var genre: String = cases[depart]
		var pile := [depart]
		var bornes := Rect2(Vector2(depart), Vector2.ZERO)
		var n := 0
		while not pile.is_empty():
			var k: Vector2i = pile.pop_back()
			if cases.get(k, "") != genre:
				continue
			cases.erase(k)
			n += 1
			bornes = bornes.expand(Vector2(k))
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					pile.append(k + Vector2i(dx, dz))
		var c := zone.position + bornes.get_center() * PAS
		lignes.append([n, "%4d cases  %s  centre (%.1f, %.1f)  étendue %.1f x %.1f" % [n, genre, c.x, c.y, bornes.size.x * PAS, bornes.size.y * PAS]])
	lignes.sort_custom(func(a, b): return a[0] > b[0])
	for l in lignes:
		print("AUDIT " + l[1])
	print("AUDIT total : %d amas" % lignes.size())


## Vagabondage (--headless --essai=errance [--graine=n]) : Tom court dans une direction au hasard depuis partout dans le monde.
## Défauts : il tombe sous le sol, sort du monde, entre dans l'eau, ou reste coincé (aucune direction ne le libère).
func _essai_errance() -> void:
	var tom: CharacterBody3D = jeu._tom
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--graine="):
			rng.seed = int(a.get_slice("=", 1))
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 60
	jeu._huck.set_physics_process(false)
	var departs := []
	for nom: String in VUES:
		if not nom.begins_with("ile"):
			var v: Array = VUES[nom]
			departs.append(Vector3(v[0], v[6] if v.size() > 6 else Relief.hauteur(v[0], v[1]), v[1]))   # v[6] : le plancher de la cabane
	for d in [Vector2(-110, 14), Vector2(-100, 60), Vector2(-60, 95), Vector2(0, 92), Vector2(60, 70), Vector2(80, 30), Vector2(78, -8), Vector2(-105, -18), Vector2(-60, -20), Vector2(-20, -20), Vector2(20, -8), Vector2(75, -22)]:
		departs.append(Vector3(d.x, Relief.hauteur(d.x, d.y), d.y))
	Input.action_press("avancer")
	Input.action_press("courir")
	for n in range(int(rng.seed) % 3, departs.size(), 3):   # un tiers des départs par graine : lancer 1, 2 et 3 en même temps
		var d: Vector3 = departs[n]
		tom.velocity = Vector3.ZERO
		tom.global_position = d + Vector3(0, 0.3, 0)
		var cap := rng.randf() * TAU
		var immobile := 0
		var avant := tom.global_position
		for pas in 40:   # 40 x 0,5 s
			jeu._camera.lacet = cap
			await _attendre(0.5)
			var p := tom.global_position
			if p.y < Relief.hauteur(p.x, p.z) - 0.6 or not is_finite(p.y):
				_verifier(false, "tombé sous le sol en (%.1f, %.1f, %.1f), parti de %s" % [p.x, p.y, p.z, d])
				break
			if p.z < jeu.get_node("CourPolly").rive(p.x) - 1.2 and (p.x < QuartierFleuve.QUAI_X0 or p.x > QuartierFleuve.QUAI_X1):
				_verifier(false, "dans l'eau en (%.1f, %.1f, %.1f), parti de %s" % [p.x, p.y, p.z, d])
				break
			if absf(p.x) > 129.0 or p.z > 110.0 or p.z < -50.0:
				_verifier(false, "sorti du monde en (%.1f, %.1f), parti de %s" % [p.x, p.z, d])
				break
			if p.distance_to(avant) < 0.25:
				immobile += 1
				cap += rng.randf_range(1.2, 2.6)
				if immobile == 9:
					_verifier(false, "coincé en (%.1f, %.1f, %.1f), parti de %s" % [p.x, p.y, p.z, d])
					break
			else:
				immobile = 0
				cap += rng.randf_range(-0.25, 0.25)
			avant = p
	Input.action_release("avancer")
	Input.action_release("courir")
	Engine.time_scale = 1.0
	print("  %d départs parcourus" % departs.size())


# --------------------------------------------------------------------------
# L'intérieur de la maison de Tom (portes_polly.gd, interieur_polly.gd)
# --------------------------------------------------------------------------

## Appuie sur E devant une porte et attend la fin du fondu.
func _porte_e() -> void:
	jeu._interagir()
	await _attendre(0.1)
	while jeu._portes.en_passage:
		await get_tree().physics_frame


## Vrai si Tom tiendrait debout là sans rien à travers le corps.
func _libre(p: Vector3) -> bool:
	var forme := CapsuleShape3D.new()
	forme.radius = 0.26
	forme.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.75, 0))
	q.collision_mask = 1 | 8
	q.exclude = [jeu._tom.get_rid()]
	var r: Array = jeu._tom.get_world_3d().direct_space_state.intersect_shape(q, 3)
	for h in r:
		print("    gêne en %s : %s" % [p, h.collider.get_path()])
	return r.is_empty()


## Vrai si un rayon vers le bas, à ce point, touche une forme de l'intérieur.
func _bloque_dedans(p: Vector3) -> bool:
	var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -1.0, 0), 1)
	r.exclude = [jeu._tom.get_rid()]
	var choc: Dictionary = jeu._tom.get_world_3d().direct_space_state.intersect_ray(r)
	return not choc.is_empty() and jeu._portes.interieur.is_ancestor_of(choc.collider)


func _huck_et_chien_dehors() -> bool:
	var chien: Node3D = jeu.get_node("Chien")
	return jeu._huck.guide == null and chien.guide == null and jeu._huck.global_position.x < 100.0 and chien.global_position.x < 100.0 \
			and jeu._huck.global_position.y < 1.0 and chien.global_position.y < 1.0


func _essai_interieur() -> void:
	var tom: CharacterBody3D = jeu._tom
	var portes = jeu._portes
	var int_: Node3D = portes.interieur
	var cour: Node3D = jeu._cour
	_verifier(int_ != null, "l'intérieur existe")
	if int_ == null:
		return
	var premiere: Vector3 = portes.point(int_.PORTES[0], true)
	_verifier(not portes.dedans and not int_.visible and not _bloque_dedans(premiere), "dehors, l'intérieur est caché et sans collision")
	for porte: Dictionary in int_.PORTES:
		var devant: Vector3 = portes.point(porte, false)
		_verifier(_libre(devant), "%s : la place devant la porte, dehors, est libre" % porte.id)
		tom.velocity = Vector3.ZERO
		tom.global_position = devant + Vector3(0, 0.05, 0)
		jeu._camera.placer_immediatement()
		await _attendre(0.8)
		_verifier(jeu._cible.get("type") == "porte" and jeu._hud.invite.get("texte") == "Entrer", "%s : E propose d'entrer (%s, Tom en %s)" % [porte.id, jeu._cible.get("type"), tom.global_position])
		await _porte_e()
		_verifier(portes.dedans and int_.visible and int_.dans_la_maison_dedans(tom.global_position), "%s : il est dedans" % porte.id)
		await _attendre(1.2)
		_verifier(tom.is_on_floor() and absf(tom.global_position.y - portes.point(porte, true).y) < 0.25, "%s : debout sur le plancher (hauteur %.2f)" % [porte.id, tom.global_position.y])
		_verifier(_huck_et_chien_dehors(), "%s : Huck et le chien attendent dehors (%s, %s)" % [porte.id, jeu._huck.global_position, jeu.get_node("Chien").global_position])
		_verifier(jeu._hud.invite.get("texte") == "Sortir" and not jeu._hud._couches["carte"].visible and not jeu._hud._couches["outils"].visible, "%s : E propose de sortir, carte et outils cachés" % porte.id)
		await _porte_e()
		await _attendre(1.2)
		_verifier(not portes.dedans and not int_.visible and not _bloque_dedans(premiere) and tom.is_on_floor() and tom.global_position.distance_to(devant) < 0.6,
				"%s : il ressort au même endroit (à %.2f m)" % [porte.id, tom.global_position.distance_to(devant)])
		_verifier(jeu._camera.distance > 3.0 and jeu._camera.tangage > -0.25 and not jeu._camera.dedans, "%s : la caméra est redevenue comme avant" % porte.id)
		if porte.id == "balcon":
			_verifier(jeu._huck.guide == null and jeu._huck.global_position.y < 1.0, "balcon : Huck attend au pied de l'escalier (%s)" % jeu._huck.global_position)
		else:
			_verifier(jeu._huck.guide == tom and jeu._huck.global_position.distance_to(tom.global_position) < 6.0, "%s : Huck revient avec Tom" % porte.id)
	# Les places où Huck et le chien attendent : libres, et ils n'en bougent pas.
	for id: String in portes.ATTENTE:
		for k in 2:
			var lieu: Vector3 = cour.MAISON_CENTRE + portes.ATTENTE[id][k]
			_verifier(_libre(lieu), "attente %s %d : place libre" % [id, k])
	# Tout le parcours à pied, de la porte d'entrée au balcon.
	var dehors_entree: Vector3 = portes.point(portes.porte("entree"), false)
	tom.global_position = dehors_entree + Vector3(0, 0.05, 0)
	await _attendre(0.8)
	await _porte_e()
	var n := 0
	var haut := false
	for p: Vector3 in int_.PARCOURS:
		var but: Vector3 = int_.to_global(p)
		var ok := await _aller(Vector2(but.x, but.z), 0.22, false)   # au pas : en courant il déborde des portes
		if ok:
			await _attendre(0.25)
		var bien := ok and absf(tom.global_position.y - but.y) < 0.45
		if not bien:
			_verifier(false, "parcours, point %d %s : Tom en %s" % [n, p, int_.to_local(tom.global_position)])
			break
		haut = haut or int_.to_local(tom.global_position).y > 2.5
		n += 1
	_verifier(n == int_.PARCOURS.size() and haut, "tout le parcours, escalier compris (%d points sur %d)" % [n, int_.PARCOURS.size()])
	await _attendre(0.4)
	_verifier(jeu._cible.get("type") == "porte" and jeu._cible.get("porte") == "balcon", "au bout du parcours, E propose la porte du balcon (%s en %s)" % [jeu._cible, int_.to_local(tom.global_position)])
	if jeu._cible.get("porte") != "balcon":
		tom.global_position = portes.point(portes.porte("balcon"), true) + Vector3(0, 0.05, 0)
		await _attendre(0.4)
	await _porte_e()
	await _attendre(1.0)
	_verifier(not portes.dedans and tom.global_position.y > 2.7 and tom.is_on_floor(), "il sort sur la terrasse (hauteur %.2f)" % tom.global_position.y)
	await _photo("interieur-balcon-dehors")
	var w := func(x: float, z: float) -> Vector2:
		var q: Vector3 = cour.MAISON_CENTRE + Vector3(x, 0, z)
		return Vector2(q.x, q.z)
	var descendu := await _aller(w.call(0.8, -13.75), 0.4)
	descendu = await _aller(w.call(-4.2, -13.75), 0.4) and descendu
	_verifier(descendu and tom.global_position.y < 0.3, "il redescend l'escalier extérieur (hauteur %.2f)" % tom.global_position.y)
	await _attendre(1.5)
	_verifier(jeu._huck.guide == tom and jeu.get_node("Chien").guide == tom and jeu._huck.global_position.distance_to(tom.global_position) < 5.0, "Huck et le chien le rejoignent en bas")
	# Sauvegarde abîmée : un point dans le vide ramène devant la porte, à l'intérieur.
	portes.reprendre([40.0, 0.0, 40.0], "entree")
	await _attendre(0.8)
	_verifier(portes.dedans and tom.is_on_floor() and tom.global_position.distance_to(portes.point(portes.porte("entree"), true)) < 0.6, "une partie qui pointe dans le vide : il est posé derrière la porte")
	await _photos_interieur()


## Les huit vues de l'intérieur (place de Tom dans le repère de l'intérieur, lacet de la caméra en degrés, inclinaison, recul).
const VUES_DEDANS := [
	["1-salon", Vector3(0.45, 0.3, -2.9), 20.0, -32.0, 4.8],
	["2-cuisine", Vector3(-0.55, 0.3, -7.0), -25.0, -32.0, 5.0],
	["3-couloir-escalier", Vector3(-2.4, 0.3, -6.6), 180.0, -24.0, 4.2],
	["4-palier", Vector3(-1.6, 2.95, -1.1), 115.0, -34.0, 4.4],
	["5-chambre-tom", Vector3(-0.1, 2.95, -7.2), -50.0, -32.0, 4.8],
	["6-chambre-polly", Vector3(2.45, 0.3, -12.55), 45.0, -38.0, 4.2],
	["7-salon-canape", Vector3(0.6, 0.3, -4.0), 85.0, -18.0, 4.4],
	["8-chambre-tom-fond", Vector3(-0.1, 2.95, -10.2), 140.0, -32.0, 4.8],
]


func _photos_interieur() -> void:
	var portes = jeu._portes
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for v: Array in VUES_DEDANS:
		jeu._tom.velocity = Vector3.ZERO
		jeu._tom.global_position = portes.interieur.to_global(v[1]) + Vector3(0, 0.05, 0)
		jeu._camera.lacet = deg_to_rad(v[2])
		jeu._camera.tangage = deg_to_rad(v[3])
		jeu._camera.distance = v[4]
		jeu._camera.placer_immediatement()
		await _attendre(0.9)
		var debut := Time.get_ticks_usec()
		for i in 40:
			await get_tree().process_frame
		print("VITESSE %-20s %.1f i/s" % [v[0], 40.0e6 / (Time.get_ticks_usec() - debut)])
		await _photo("lieu-interieur-" + v[0])


func _essai_sauver_interieur() -> void:
	var portes = jeu._portes
	jeu._tom.global_position = portes.point(portes.porte("entree"), false) + Vector3(0, 0.05, 0)
	await _attendre(0.8)
	await _porte_e()
	# Un point de l'étage, pris au milieu de ceux du parcours.
	var haut: Array = Array(portes.interieur.PARCOURS).filter(func(p: Vector3): return p.y > 2.5)
	jeu._tom.global_position = portes.interieur.to_global(haut[haut.size() / 2]) + Vector3(0, 0.05, 0)
	await _attendre(0.8)
	jeu._sauver_partie()
	var d := Sauvegarde.lire()
	_verifier(d.has("dedans") and d.get("porte") == "entree" and d.position[0] < 100.0, "la partie est écrite : dedans %s, côté village %s" % [d.get("dedans"), d.get("position")])


func _essai_relire_interieur() -> void:
	await _attendre(1.2)
	var portes = jeu._portes
	var tom: CharacterBody3D = jeu._tom
	var ici: Vector3 = portes.interieur.to_local(tom.global_position)
	var d := Sauvegarde.lire()
	_verifier(portes.dedans and tom.is_on_floor() and ici.distance_to(Vector3(d.dedans[0], d.dedans[1], d.dedans[2])) < 0.4, "Tom revient dedans au même endroit : %s" % ici)
	_verifier(_huck_et_chien_dehors(), "Huck et le chien attendent dehors")
	await _porte_e_apres("entree")
	_verifier(not portes.dedans and tom.is_on_floor() and jeu._camera.tangage > -0.25 and jeu._huck.guide == tom, "il peut ressortir, caméra et Huck comme avant (inclinaison %.2f)" % jeu._camera.tangage)
	jeu._partie_prete = false
	Sauvegarde.effacer()


func _porte_e_apres(id: String) -> void:
	jeu._tom.global_position = jeu._portes.point(jeu._portes.porte(id), true) + Vector3(0, 0.05, 0)
	await _attendre(0.6)
	await _porte_e()
	await _attendre(1.0)

