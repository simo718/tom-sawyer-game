class_name QuetePalissade
extends Node3D
## La quête « Repeindre la clôture de Tante Polly », d'après l'épisode 1 (23/12/2026) :
##   SEUL       : Tom peint ; au troisième morceau, Ben Rogers arrive de la rue ;
##   BEN_VIENT  : il marche jusqu'à lui ;
##   PERSUADER  : lui faire croire que peindre est un plaisir (deux questions, une seule bonne réponse à chacune) ;
##   BEN_PEINT  : Ben donne sa pomme et peint les morceaux qui restent (Tom peut continuer aussi) ;
##   A_MONTRER  : tout est blanc, il faut le montrer à Tante Polly ;
##   FINIE.
## Si Tom peint tout lui-même, on passe directement à A_MONTRER.

enum {SEUL, BEN_VIENT, PERSUADER, BEN_PEINT, A_MONTRER, FINIE}

const MORCEAUX_AVANT_BEN := 3
## Temps que Ben met à peindre un morceau (secondes).
const DUREE_BEN := 4.0
const Z_CLOTURE := 8.2

const ARRIVEE: Array[String] = ["Hé, Tom ! Alors, on est de corvée un samedi ?",
	"Moi, je vais me baigner. Mais toi, tu dois travailler, pas vrai ?"]
const REPONSES_1: Array[String] = ["Travailler ? On n'a pas tous les jours une clôture à peindre !",
	"Oui... Aide-moi, s'il te plaît !", "Laisse-moi tranquille, Ben."]
const HESITE: Array[String] = ["Tu veux dire que... ça te plaît ?", "Dis, Tom... tu me laisses essayer un petit peu ?"]
const REPONSES_2: Array[String] = ["Impossible. Tante Polly veut un vrai artiste.", "Bien sûr, prends le pinceau !"]
const RATE_AIDE: Array[String] = ["Travailler un samedi ? Ah non alors ! Débrouille-toi !"]
const RATE_FACHE: Array[String] = ["Oh, ça va, ne te fâche pas. Je regardais, c'est tout."]
const RATE_FACILE: Array[String] = ["Hum. Si tu me le donnes si vite, c'est que ce n'est pas si amusant..."]
const ACCEPTE: Array[String] = ["Juste un morceau ! Je ferai très attention !", "Tiens, je te donne ma pomme. Toute la pomme !"]
const BEN_CONTENT: Array[String] = ["Pousse-toi, Tom, tu me caches la lumière. C'est un travail d'artiste, tu sais !"]
const BEN_FINI: Array[String] = ["Ouf ! C'est tout blanc ! Tiens, prends aussi ma bille bleue : je me suis bien amusé.",
	"Mais maintenant... j'ai une de ces faims !"]
const POLLY := {
	SEUL: ["Tom ! Te voilà enfin. Cette palissade ne va pas se peindre toute seule !",
		"Le seau et la brosse t'attendent au coin de la rue. Dix morceaux, et proprement !",
		"Et ne crois pas que je n'ai pas vu la confiture qui manque dans le placard..."],
	BEN_PEINT: ["J'entends des rires du côté de la clôture... Tu travailles, au moins ?"],
	FINIE: ["Quand je pense à cette belle clôture toute blanche... Tu vois, quand tu veux !",
		"Allez, file t'amuser. Et sois rentré avant le souper."],
}
const POLLY_EN_COURS: Array[String] = ["Tu as commencé, c'est bien. Mais je vois encore du bois gris !"]
const POLLY_RAVIE: Array[String] = ["Toute la palissade ? Voyons voir ça... Mais... elle est entièrement blanche !",
	"Eh bien, je n'aurais jamais cru ! Quand tu veux, tu sais travailler, mon garçon.",
	"Tiens, voilà une part de tarte. Et tu ne l'as pas volée, celle-là !"]

const TRESORS := {pomme = "La pomme de Ben (à peine croquée)", bille = "Une bille bleue", tarte = "Une part de tarte de Tante Polly"}

signal avancee(message: String)
## Ben vient de finir un morceau (jeu.gd le compte et sauvegarde).
signal ben_a_peint(i: int)

var etape := SEUL
var tresors: Array[String] = []
var tom: CharacterBody3D
var cour: Node3D
var ben: Pnj     # null si les habitants sont retirés (--sans-habitants)
var polly: Pnj
## Fonctions de jeu.gd.
var ouvrir_dialogue: Callable   # (pnj, répliques)
var demander: Callable          # (pnj, question, réponses, fonction(numéro))
var son: Callable

var _peints := 0
var _caisse: Node3D
## Les caisses sur lesquelles Tom et Ben montent pour atteindre le haut du mur (animé, ép. 2).
var _marche: Node3D
var _marche_ben: Node3D
const HAUT_MARCHE := 0.36
var _pinceau_ben: Node3D
var _outils_ben: OutilsMain   # Ben à squelette : le pinceau suit sa main, comme pour Tom
var _repliques_ben: Array[String] = []
var _morceau := -1
var _t := 0.0
var _a_salue := false
var _suite := Callable()


func _ready() -> void:
	_caisse = OutilsMain.caisse_et_seau()
	add_child(_caisse)
	_marche = _caisse_nue()
	_marche_ben = _caisse_nue()
	_poser_caisse(9)
	if ben:
		_repliques_ben = ben.repliques.duplicate()
		var bras: Node3D = ben._pieces.get("avant_bras_d")
		if bras:
			_pinceau_ben = OutilsMain.pinceau()
			_pinceau_ben.position = Vector3(0.02, -0.29, -0.02)
			_pinceau_ben.rotation_degrees = Vector3(-150, 0, 0)
			_pinceau_ben.visible = false
			bras.add_child(_pinceau_ben)
		elif ben._anim:
			_outils_ben = OutilsMain.new()
			_outils_ben.squelette = ben._pieces.modele.find_children("*", "Skeleton3D", true, false)[0]
			_outils_ben.anim = ben._anim
			_outils_ben.modele = ben._pieces.modele
			ben.add_child(_outils_ben)
			_pinceau_ben = _outils_ben._objets.pinceau
	_repliques()


## Morceaux blancs, comptés sur la clôture elle-même : Tom et Ben peuvent peindre en même temps.
func compter() -> int:
	return cour.sections_a_peindre.filter(func(s): return s.peinte).size()


func _caisse_nue() -> Node3D:
	var n := Node3D.new()
	var sombre := Color(0.38, 0.29, 0.25)
	var bois := Color(0.50, 0.40, 0.34)
	OutilsMain._piece(n, OutilsMain._bloc(0.6, HAUT_MARCHE, 0.44), sombre, Vector3(0, HAUT_MARCHE * 0.5, 0))
	for z: float in [-0.225, 0.225]:
		for y: float in [0.035, HAUT_MARCHE - 0.035]:
			OutilsMain._piece(n, OutilsMain._bloc(0.62, 0.07, 0.02), bois, Vector3(0, y, z))
		OutilsMain._piece(n, OutilsMain._bloc(0.6, 0.055, 0.018), bois, Vector3(0, HAUT_MARCHE * 0.5, z), Vector3(0, 0, 27))
	n.visible = false
	add_child(n)
	return n


## Tom grimpe sur la caisse le temps de ses deux coups de brosse (seul son modèle monte : la collision ne bouge pas).
func _monter_sur_la_caisse(i: int) -> void:
	var c: Vector3 = cour.sections_a_peindre[i].centre
	var cote := 1.0 if tom.global_position.z > c.z else -1.0
	var modele: Node3D = tom._modele
	if modele == null or tom.global_position.distance_to(c) > 2.0:
		return
	_marche.position = Vector3(c.x - 0.15, 0, c.z + 0.76 * cote)
	_marche.visible = true
	var t := tom.create_tween()
	t.tween_property(modele, "position:y", HAUT_MARCHE, 0.2)
	t.tween_interval(1.85)
	t.tween_property(modele, "position:y", 0.0, 0.15)
	t.tween_callback(func(): _marche.visible = false)


## La caisse et le seau, sur le trottoir d'herbe, à côté du morceau en cours.
func _poser_caisse(i: int) -> void:
	var c: Vector3 = cour.sections_a_peindre[i].centre
	_caisse.position = Vector3(c.x + 0.95, 0, Z_CLOTURE + 0.62)
	_caisse.rotation_degrees.y = 8.0


## Remet la quête là où elle en était (partie chargée).
func reprendre(nouvelle: int, liste: Array) -> void:
	_peints = compter()
	tresors.assign(liste)
	etape = clampi(nouvelle, SEUL, FINIE)
	if _peints >= 10 and etape < A_MONTRER:
		etape = A_MONTRER
	elif etape == BEN_VIENT:
		etape = PERSUADER
	if ben == null and etape in [PERSUADER, BEN_PEINT]:
		etape = SEUL
	if etape == PERSUADER or etape == BEN_PEINT:
		_a_salue = true
		ben.ronde.clear()
		ben.global_position = Vector3(cour.sections_a_peindre[5].centre.x, 0.1, Z_CLOTURE + 1.5)
	for i in 10:
		if not cour.sections_a_peindre[i].peinte:
			_poser_caisse(i)
	_repliques()


func texte() -> String:
	var t := "Repeindre la\nclôture de Tante Polly (%d/10)" % _peints
	match etape:
		PERSUADER: t += "\nPersuade Ben de t'aider"
		BEN_PEINT: t += "\nBen peint à ta place !"
		A_MONTRER: t += "\nVa voir Tante Polly"
	return t


## Lieu à montrer sur la carte (null = rien).
func objectif():
	match etape:
		A_MONTRER: return Vector2(polly.global_position.x, polly.global_position.z)
		FINIE: return null
	return Vector2(cour.X_COIN_PALISSADE - 5.0, Z_CLOTURE)


## Tom vient de peindre le morceau i.
func tom_a_peint(i: int) -> void:
	_monter_sur_la_caisse(i)
	_peints = compter()
	_poser_caisse(i)
	if _peints >= 10:
		_tout_blanc()
	elif etape == SEUL and _peints >= MORCEAUX_AVANT_BEN and ben:
		_faire_venir_ben(i)
	_repliques()


func _faire_venir_ben(i: int) -> void:
	etape = BEN_VIENT
	_a_salue = false
	# Il apparaît au loin dans la rue, là où la caméra ne regarde pas.
	var cam := get_viewport().get_camera_3d()
	var depart := Vector3(-14.0, 0.1, 11.6)
	if cam and cam.is_position_in_frustum(depart + Vector3.UP):
		depart = Vector3(25.0, 0.1, 12.0)
	ben.global_position = depart
	ben.velocity = Vector3.ZERO
	ben.vitesse_ronde = 2.0
	var x: float = cour.sections_a_peindre[i].centre.x
	ben.aller_a(Vector3(x + (-1.5 if depart.x < x else 2.4), 0, Z_CLOTURE + 1.9))
	_t = 0.0


func _repliques() -> void:
	if polly:
		polly.repliques.assign(POLLY[FINIE] if etape == FINIE else (POLLY_RAVIE if etape == A_MONTRER else
			(POLLY[BEN_PEINT] if etape == BEN_PEINT else (POLLY_EN_COURS if _peints > 0 else POLLY[SEUL]))))
	if ben:
		match etape:
			BEN_VIENT: ben.repliques.clear()
			PERSUADER: ben.repliques.assign(ARRIVEE)
			BEN_PEINT: ben.repliques.assign(BEN_CONTENT)
			A_MONTRER, FINIE: ben.repliques.assign(["J'ai peint une clôture, Tom ! Une vraie ! Les autres vont être jaloux."] if "pomme" in tresors else _repliques_ben)
			_: ben.repliques.assign(_repliques_ben)


## Appelé par jeu.gd à la fin de chaque dialogue.
func dialogue_fini(p: Pnj) -> void:
	if _suite.is_valid():
		var s := _suite
		_suite = Callable()
		s.call()
	elif p == ben and etape == PERSUADER:
		_premiere_question()
	elif p == polly and etape == A_MONTRER:
		etape = FINIE
		_gagner("tarte")
		_repliques()
		avancee.emit("Quête terminée : la clôture de Tante Polly !")


func _premiere_question() -> void:
	demander.call(ben, ARRIVEE[1], REPONSES_1, func(n: int):
		if n == 0:
			_suite = _seconde_question
			ouvrir_dialogue.call(ben, HESITE)
		else:
			_rater(RATE_AIDE if n == 1 else RATE_FACHE))


func _seconde_question() -> void:
	demander.call(ben, HESITE[1], REPONSES_2, func(n: int):
		if n == 0:
			_suite = _ben_accepte
			ouvrir_dialogue.call(ben, ACCEPTE)
		else:
			_rater(RATE_FACILE))


func _rater(lignes: Array[String]) -> void:
	_suite = func(): avancee.emit("Ben n'est pas convaincu... Reparle-lui !")
	ouvrir_dialogue.call(ben, lignes)


func _ben_accepte() -> void:
	etape = BEN_PEINT
	_morceau = -1
	_gagner("pomme")
	_repliques()
	avancee.emit("Ben t'a donné sa pomme et prend le pinceau !")


func _gagner(id: String) -> void:
	if not id in tresors:
		tresors.append(id)


func _tout_blanc() -> void:
	var avec_ben := etape == BEN_PEINT
	if etape == BEN_VIENT and ben:
		ben.arreter()
	etape = A_MONTRER
	_montrer_pinceau(false)
	if avec_ben:
		_gagner("bille")
		_t = 0.0
		_dire_fini = true


var _dire_fini := false


func _montrer_pinceau(oui: bool) -> void:
	if ben:
		ben.peint = oui
		# Lui aussi monte sur une caisse pour atteindre le haut.
		var modele: Node3D = ben._pieces.get("modele")
		if modele and _marche_ben.visible != oui:
			modele.position.y = HAUT_MARCHE if oui else 0.0
		_marche_ben.visible = oui and _morceau >= 0
		if _marche_ben.visible:
			_marche_ben.position = Vector3(cour.sections_a_peindre[_morceau].centre.x - 0.12, 0, Z_CLOTURE + 0.71)
	if _outils_ben:
		_outils_ben.montrer("pinceau" if oui else "")
	elif _pinceau_ben:
		_pinceau_ben.visible = oui


func _physics_process(delta: float) -> void:
	if ben == null:
		return
	_t += delta
	match etape:
		BEN_VIENT, PERSUADER:
			if etape == BEN_VIENT:
				if not ben.en_route():
					etape = PERSUADER
					ben.regarder(tom.global_position)
					_repliques()
					avancee.emit("")
				elif _t > 22.0:   # coincé quelque part : il finit par arriver
					ben.global_position = ben.destination + Vector3.UP * 0.1
			# Il engage la conversation tout seul, la première fois.
			if etape == PERSUADER and not _a_salue and tom.peut_bouger and not tom.occupe() \
					and ben.global_position.distance_to(tom.global_position) < 4.5:
				_a_salue = true
				ouvrir_dialogue.call(ben, ARRIVEE)
		BEN_PEINT:
			_ben_travaille()
		A_MONTRER:
			if _dire_fini and _t > 0.8 and tom.peut_bouger and not tom.occupe():
				_dire_fini = false
				if ben.global_position.distance_to(tom.global_position) < 9.0:
					ouvrir_dialogue.call(ben, BEN_FINI)


func _ben_travaille() -> void:
	if ben.en_dialogue:
		_montrer_pinceau(false)
		if ben.velocity.length() < 0.1:
			_t = 0.0  # il reprendra le morceau au début
		return
	if _morceau < 0 or (cour.sections_a_peindre[_morceau].peinte and not ben.peint):
		_morceau = -1
		var pres := INF
		for i in cour.sections_a_peindre.size():
			var s: Dictionary = cour.sections_a_peindre[i]
			var d := absf(s.centre.x - ben.global_position.x)
			if not s.peinte and d < pres:
				pres = d
				_morceau = i
		if _morceau < 0:
			return
		ben.vitesse_ronde = 1.3
		ben.aller_a(Vector3(cour.sections_a_peindre[_morceau].centre.x - 0.12, 0, Z_CLOTURE + 0.71))
		_t = 0.0
	if ben.en_route():
		if _t > 12.0:
			ben.global_position = ben.destination + Vector3.UP * 0.1
		return
	if not ben.peint:
		_montrer_pinceau(true)
		# aller_a() s'arrête à une dizaine de centimètres près : un dernier petit pas, pour que les poils touchent le bois.
		var pas := ben.create_tween().set_parallel()
		pas.tween_property(ben, "global_position:z", Z_CLOTURE + 0.71, 0.35)
		pas.tween_property(ben, "global_position:x", cour.sections_a_peindre[_morceau].centre.x - 0.12, 0.35)
		ben.regarder(ben.global_position + Vector3(0.12, 0, -0.86))  # face au bois, vu de sa place finale
		_t = 0.0
		return
	if _t > 0.5 and not cour.sections_a_peindre[_morceau].peinte:
		cour.peindre_section(_morceau, DUREE_BEN - 0.8)
		_poser_caisse(_morceau)
		son.call("pinceau", ben.global_position, -8.0)
	if _t > DUREE_BEN:
		var fait := _morceau
		_morceau = -1
		_montrer_pinceau(false)
		_peints = compter()
		ben_a_peint.emit(fait)
		if _peints >= 10:
			_tout_blanc()
			_repliques()
			avancee.emit("La clôture est toute blanche ! Va le dire à Tante Polly.")


## Pour le menu de pause.
func texte_tresors() -> String:
	if tresors.is_empty():
		return "Poches vides... pour l'instant."
	return "\n".join(tresors.map(func(id): return TRESORS.get(id, id)))
