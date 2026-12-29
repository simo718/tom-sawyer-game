class_name Aventures
extends Node3D
## Ce qu'il y a à faire sur la carte (29/12/2026, « une map où on ne s'ennuie pas »), d'après les épisodes :
##   TROUVAILLES : des petits trésors de garçon cachés dans tous les lieux, ramassés en passant dessus ;
##   TRÉSOR      : Muff Potter raconte un trésor de pirates (ép. 10-11) ; on suit les indices et on creuse avec E ;
##   PIRATES     : Joe Harper veut jouer aux pirates sur l'île Jackson (ép. 13-16) : feu, sommet, grotte ;
##   COURSE      : John Rogers parie que Tom n'atteint pas le pont couvert à temps (ép. 35).
## Une seule aventure est suivie à l'écran à la fois (la dernière commencée) ; tout est dans le « Carnet de Tom ».

## Ramassées en passant dessus : [nom, endroit (x, z), ce que dit Tom].
const TROUVAILLES := [
	["Une bille d'agate", Vector2(43.5, -27.0), "Sur le quai, entre deux caisses."],
	["Un bouton de cuivre", Vector2(-76.0, 14.8), "Au pied du puits."],
	["Un sifflet en os", Vector2(-89.0, -13.0), "Dans l'herbe du cimetière."],
	["Une clef rouillée", Vector2(-2.6, 33.0), "Sous le toit du pont couvert."],
	["Une toupie", Vector2(-9.0, 57.0), "Dans la cour de l'école."],
	["Une dent de chat", Vector2(64.0, 4.5), "Au bord de la mare."],
	["Un fer à cheval", Vector2(74.0, 40.0), "Dans le grand pré."],
	["Un hameçon d'argent", Vector2(-45.0, -10.0), "Sur la colline fleurie."],
	["Une bouteille bleue", Vector2(31.0, 46.0), "Près de la maison de la veuve Douglas."],
	["Un scarabée doré", Vector2(-70.0, 46.0), "Sur le chemin de chez Becky."],
	["Une plume de héron", Vector2(-41.0, -83.0), "Au bord de l'eau, sur l'île."],
	["Un doublon d'or", Vector2(-71.0, -95.5), "Tout en haut de l'île."],
]

const TRESOR_FINI := 5
## Pour chaque étape : ce qu'affiche le suivi, le lieu (x, z) et ce que Tom lit en creusant ou en cherchant.
const TRESOR := {
	1: ["Cherche là où tout le village puise son eau", Vector2(-76.4, 12.0),
		"Coincé entre deux briques : un billet. « Va voir celui qui n'a plus de feuilles, parmi ceux qui dorment. »"],
	2: ["Cherche l'arbre sans feuilles, parmi ceux qui dorment", Vector2(-86.5, -16.8),
		"Sous une racine de l'arbre mort : « Sur la colline aux fleurs, l'arbre seul regarde passer les vapeurs. »"],
	3: ["Creuse au pied de l'arbre seul, sur la colline fleurie", Vector2(-49.0, -10.6),
		"Une boîte en fer... vide ! Au fond, gravé au couteau : « La grotte de l'île. »"],
	4: ["Le trésor est dans la grotte de l'île Jackson", Vector2.ZERO,   # posé d'après l'île (_lieu)
		"Des pièces d'or ! Le trésor des pirates est à toi et à Huck."],
}
const PIRATES_FINI := 5
const PIRATES := {
	1: "Prends le radeau au bout du ponton",
	2: "Allume le feu du camp, sur l'île",
	3: "Monte tout en haut de l'île",
	4: "Retourne le dire à Joe Harper",
}
const NOMS_MUFF := "Muff Potter"
const NOMS_JOE := "Joe Harper"
const NOMS_JOHN := "John Rogers"
const ARRIVEE_COURSE := Vector2(-2.6, 31.5)

signal message(texte: String, duree: float)
## L'affichage ou la sauvegarde doivent être refaits.
signal change

var tom: CharacterBody3D
## Fonctions de jeu.gd.
var son: Callable

var trouvees: Array[int] = []
var tresor := 0
var pirates := 0
var course_record := 0.0
var suivie := ""           # "tresor" ou "pirates"
var course_reste := 0.0    # > 0 : la course est lancée
var _course_temps := 0.0
var _objets: Dictionary = {}
var _flammes: Node3D   # le feu du camp, une fois allumé
var _coffre: Node3D    # l'or des pirates, une fois trouvé
var _seconde := -1
var _t := 0.0


func _ready() -> void:
	_poser_trouvailles()
	_flammes = Node3D.new()
	_flammes.position = sol(lieu_feu())
	add_child(_flammes)
	var braise := Materiaux.decor(Color(0.98, 0.52, 0.16), {ligne = 0.0, seuil = -0.9})
	for k in 6:
		var a := TAU * k / 6.0
		_piece(_flammes, _cone(0.1, 0.38), braise, Vector3(cos(a) * 0.12, 0.24, sin(a) * 0.12), Vector3(8.0 * sin(a), 0, -8.0 * cos(a)))
	_coffre = Node3D.new()
	_coffre.position = sol(_lieu_tresor(4) + Vector2(0.0, -0.9))
	add_child(_coffre)
	var bois := Materiaux.decor(Color(0.45, 0.27, 0.15), {ligne = 0.014})
	var or_ := Materiaux.decor(Color(1.0, 0.80, 0.22), {ligne = 0.008, seuil = -0.9})
	_piece(_coffre, _boite(Vector3(0.9, 0.4, 0.55)), bois, Vector3(0, 0.2, 0))
	_piece(_coffre, _boite(Vector3(0.9, 0.12, 0.55)), bois, Vector3(0, 0.66, -0.36), Vector3(-70, 0, 0))
	for x: float in [-0.38, 0.38]:
		_piece(_coffre, _boite(Vector3(0.07, 0.43, 0.58)), or_, Vector3(x, 0.2, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 49
	for k in 40:
		var p := Vector3(rng.randfn(0.0, 0.17), 0.42 + rng.randf() * 0.07, rng.randfn(0.0, 0.1))
		if k >= 30:  # quelques pièces tombées par terre
			p = Vector3(rng.randf_range(-0.75, 0.75), 0.02, rng.randf_range(0.3, 0.6))
		_piece(_coffre, _cone(0.075, 0.025, 0.075), or_, p, Vector3(rng.randf_range(-25, 25), 0, rng.randf_range(-25, 25)))
	_montrer()


func _montrer() -> void:
	_flammes.visible = pirates >= 3
	_coffre.visible = tresor >= TRESOR_FINI


static func _boite(taille: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = taille
	return m


static func _cone(bas: float, haut: float, sommet := 0.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bas
	m.top_radius = sommet
	m.height = haut
	m.radial_segments = 10
	m.rings = 1
	return m


static func _piece(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)


static func sol(p: Vector2) -> Vector3:
	return Vector3(p.x, Relief.hauteur(p.x, p.y), p.y)


func _poser_trouvailles() -> void:
	for o: Node3D in _objets.values():
		o.queue_free()
	_objets.clear()
	var or_ := Materiaux.decor(Color(1.0, 0.82, 0.25), {ligne = 0.012, seuil = -0.9})
	var bleu := Materiaux.decor(Color(0.35, 0.68, 0.92), {ligne = 0.01, seuil = -0.9})
	for i in TROUVAILLES.size():
		if i in trouvees:
			continue
		var n := Node3D.new()
		n.position = sol(TROUVAILLES[i][1]) + Vector3(0, 0.55, 0)
		var bille := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.11
		s.height = 0.22
		bille.mesh = s
		bille.material_override = bleu
		n.add_child(bille)
		var anneau := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.17
		t.outer_radius = 0.22
		anneau.mesh = t
		anneau.material_override = or_
		anneau.rotation.x = PI * 0.5
		n.add_child(anneau)
		add_child(n)
		_objets[i] = n


func _process(delta: float) -> void:
	_t += delta
	for i: int in _objets:
		var o: Node3D = _objets[i]
		o.rotation.y = _t * 2.0
		o.position.y = Relief.hauteur(o.position.x, o.position.z) + 0.55 + sin(_t * 2.5 + i) * 0.08


func _physics_process(delta: float) -> void:
	if tom == null or tom.en_trajet:
		return
	var p := Vector2(tom.global_position.x, tom.global_position.z)
	for i: int in _objets.keys():
		var o: Node3D = _objets[i]
		if p.distance_to(TROUVAILLES[i][1]) < 1.1 and absf(o.global_position.y - tom.global_position.y - 0.55) < 1.3:
			_ramasser(i)
	if pirates == 1 and p.distance_to(QuartierFleuve.ILE) < 32.0:
		_pirates_suite(2, "L'île Jackson est à nous !")
	elif pirates == 3 and tom.global_position.y > 4.2 and p.distance_to(QuartierFleuve.ILE + QuartierFleuve.SOMMET) < 9.0:
		_pirates_suite(4, "De là-haut, on voit tout le village. Ils doivent nous chercher partout !")
	if course_reste > 0.0:
		_course_temps += delta
		course_reste -= delta
		if p.distance_to(ARRIVEE_COURSE) < 3.0:
			_fin_course(true)
		elif course_reste <= 0.0:
			_fin_course(false)
		elif int(course_reste) != _seconde:
			_seconde = int(course_reste)
			change.emit()


func _ramasser(i: int) -> void:
	trouvees.append(i)
	_objets[i].queue_free()
	_objets.erase(i)
	son.call("plouf", null, -14.0)
	var fin := "\nTu les as toutes : le plus riche garçon du Mississippi !" if trouvees.size() == TROUVAILLES.size() else ""
	message.emit("%s ! (%d/%d)\n%s%s" % [TROUVAILLES[i][0], trouvees.size(), TROUVAILLES.size(), TROUVAILLES[i][2], fin], 4.0)
	change.emit()


# --------------------------------------------------------------------------
# Les gestes avec E (chercher, creuser, allumer)
# --------------------------------------------------------------------------

static func _lieu_tresor(etape: int) -> Vector2:
	if etape == 4:
		return QuartierFleuve.ILE + QuartierFleuve.CLAIRIERE + Vector2(-0.7, -6.8)
	return TRESOR[etape][1]


static func lieu_feu() -> Vector2:
	return QuartierFleuve.ILE + QuartierFleuve.CLAIRIERE + Vector2(0.6, 0.8)


## Ce que la touche E propose ici ({} = rien).
func invite() -> Dictionary:
	if not tom.is_on_floor() or tom.occupe():
		return {}
	var p := Vector2(tom.global_position.x, tom.global_position.z)
	if tresor > 0 and tresor < TRESOR_FINI and p.distance_to(_lieu_tresor(tresor)) < 2.2:
		return {texte = "Creuser" if tresor >= 3 else "Chercher", position = sol(_lieu_tresor(tresor)) + Vector3(0, 1.6, 0), quoi = "tresor"}
	if pirates == 2 and p.distance_to(lieu_feu()) < 2.2:
		return {texte = "Allumer le feu", position = sol(lieu_feu()) + Vector3(0, 1.6, 0), quoi = "feu"}
	return {}


func agir(quoi: String) -> void:
	var ou := tom.global_position
	if quoi == "feu":
		ou = sol(lieu_feu())
		tom.jouer_action("atterrir", 0.8, ou)
		son.call("impact", null, -6.0)
		_pirates_suite(3, "Le feu prend ! Un vrai camp de pirates.")
		return
	tom.jouer_action("atterrir", 0.8, sol(_lieu_tresor(tresor)))
	son.call("impact", null, -4.0)
	message.emit(TRESOR[tresor][2], 6.0)
	tresor += 1
	_montrer()
	if tresor == TRESOR_FINI and suivie == "tresor":
		suivie = "pirates" if pirates > 0 and pirates < PIRATES_FINI else ""
	change.emit()


# --------------------------------------------------------------------------
# Les habitants qui proposent quelque chose
# --------------------------------------------------------------------------

## Ce que dit ce personnage à cause d'une aventure ([] = ses répliques habituelles).
func repliques(nom: String) -> Array[String]:
	var r: Array[String] = []
	match nom:
		NOMS_MUFF:
			if tresor == 0:
				r.assign(["Hé, Tom... Approche. Un vieux Muff entend des choses, la nuit.",
					"Il paraît que des pirates ont laissé un trésor par ici. De l'or !",
					"Le premier indice, c'est là où tout le village puise son eau. Moi, j'ai trop mal au dos pour creuser."])
			elif tresor < TRESOR_FINI:
				r.assign(["Toujours à chercher ton trésor ? Rappelle-toi : " + TRESOR[tresor][0].to_lower() + "."])
			else:
				r.assign(["De l'or ! Et moi qui n'y croyais qu'à moitié. Tu penseras à ton vieux Muff, hein ?"])
		NOMS_JOE:
			if pirates == 0:
				r.assign(["Personne ne nous aime, Tom. Si on devenait pirates ?",
					"Moi, je serai Joe la Terreur des Mers. L'île Jackson sera notre repaire.",
					"Prends le radeau au bout du ponton, allume un feu et monte tout en haut pour guetter !"])
			elif pirates == 4:
				r.assign(["Tu as fait le feu et tu as guetté du sommet ? Alors tu es le Vengeur Noir des Mers !",
					"Les pirates, ça ne va pas à l'école. Enfin... jusqu'à lundi."])
			elif pirates < PIRATES_FINI:
				r.assign(["Alors, pirate ? " + PIRATES[pirates] + "."])
		NOMS_JOHN:
			if course_reste > 0.0:
				r.assign(["Qu'est-ce que tu fais encore là ? Cours !"])
			else:
				var record := "" if course_record <= 0.0 else " Ton record : %.1f secondes." % course_record
				r.assign(["Je parie que tu n'arrives pas au pont couvert avant que j'aie fini de compter !" + record,
					"Prêt ? Un... deux... trois... Cours !"])
	return r


## À la fin d'un dialogue avec ce personnage.
func dialogue_fini(nom: String) -> void:
	match nom:
		NOMS_MUFF:
			if tresor == 0:
				tresor = 1
				suivie = "tresor"
				message.emit("Nouvelle aventure : le trésor des pirates", 3.0)
				change.emit()
		NOMS_JOE:
			if pirates == 0:
				pirates = 1
				suivie = "pirates"
				message.emit("Nouvelle aventure : les pirates de l'île Jackson", 3.0)
				change.emit()
			elif pirates == 4:
				_pirates_suite(PIRATES_FINI, "Aventure terminée : les pirates de l'île Jackson !")
		NOMS_JOHN:
			if course_reste <= 0.0:
				var d := Vector2(tom.global_position.x, tom.global_position.z).distance_to(ARRIVEE_COURSE)
				course_reste = d / 2.6 + 8.0
				_course_temps = 0.0
				message.emit("Cours jusqu'au pont couvert !", 2.5)
				change.emit()


func _pirates_suite(etape: int, texte_message: String) -> void:
	pirates = etape
	_montrer()
	if etape == PIRATES_FINI and suivie == "pirates":
		suivie = "tresor" if tresor > 0 and tresor < TRESOR_FINI else ""
	message.emit(texte_message, 4.0)
	change.emit()


func _fin_course(gagnee: bool) -> void:
	course_reste = 0.0
	if gagnee:
		var record := course_record <= 0.0 or _course_temps < course_record
		if record:
			course_record = _course_temps
		message.emit("Gagné ! %.1f secondes%s" % [_course_temps, " : nouveau record !" if record else "."], 4.0)
	else:
		message.emit("Trop tard ! John a fini de compter. Retourne le voir pour recommencer.", 4.0)
	change.emit()


# --------------------------------------------------------------------------
# Affichage et sauvegarde
# --------------------------------------------------------------------------

## La ligne du suivi à l'écran, coupée pour tenir dans le cadre.
func texte() -> String:
	var lignes: Array[String] = []
	for ligne in _texte_entier().split("\n"):
		var debut := ""
		for mot in ligne.split(" "):
			if debut != "" and (debut + " " + mot).length() > 27:
				lignes.append(debut)
				debut = mot
			else:
				debut = mot if debut == "" else debut + " " + mot
		lignes.append(debut)
	return "\n".join(lignes)


func _texte_entier() -> String:
	if course_reste > 0.0:
		return "Course jusqu'au pont\nIl te reste %d s" % ceili(course_reste)
	if suivie == "tresor" and tresor < TRESOR_FINI:
		return "Le trésor des pirates\n" + TRESOR[tresor][0]
	if suivie == "pirates" and pirates < PIRATES_FINI:
		return "Les pirates de l'île\n" + PIRATES[pirates]
	return "Trouvailles : %d/%d" % [trouvees.size(), TROUVAILLES.size()]


## L'étoile de la carte (null = l'aventure n'en a pas : les indices du trésor sont des devinettes).
func objectif():
	if course_reste > 0.0:
		return ARRIVEE_COURSE
	if suivie == "pirates":
		match pirates:
			1: return Vector2(Radeau.EMBARCADERE.x, Radeau.EMBARCADERE.z)
			2: return lieu_feu()
			3: return QuartierFleuve.ILE + QuartierFleuve.SOMMET
			4: return Vector2(-50.0, 11.0)
	return null


func texte_carnet() -> String:
	var lignes: Array[String] = []
	lignes.append("Trésor des pirates : " + ("trouvé !" if tresor >= TRESOR_FINI else ("parle à Muff Potter, devant le saloon" if tresor == 0 else TRESOR[tresor][0])))
	lignes.append("Pirates de l'île : " + ("terminé !" if pirates >= PIRATES_FINI else ("parle à Joe Harper, devant la boucherie" if pirates == 0 else PIRATES[pirates])))
	lignes.append("Course au pont : " + ("parle à John Rogers" if course_record <= 0.0 else "record %.1f s" % course_record))
	var noms: Array[String] = []
	for i in trouvees:
		noms.append(TROUVAILLES[i][0].to_lower())
	lignes.append("Trouvailles %d/%d" % [trouvees.size(), TROUVAILLES.size()] + (" : " + ", ".join(noms) if not noms.is_empty() else ""))
	return "\n".join(lignes)


func pour_sauvegarde() -> Dictionary:
	return {trouvees = trouvees, tresor = tresor, pirates = pirates, record = course_record, suivie = suivie}


func reprendre(d) -> void:
	if not d is Dictionary:
		return
	trouvees.clear()
	for i in d.get("trouvees", []):
		if int(i) >= 0 and int(i) < TROUVAILLES.size() and not int(i) in trouvees:
			trouvees.append(int(i))
	tresor = clampi(int(d.get("tresor", 0)), 0, TRESOR_FINI)
	pirates = clampi(int(d.get("pirates", 0)), 0, PIRATES_FINI)
	course_record = float(d.get("record", 0.0))
	suivie = str(d.get("suivie", ""))
	_poser_trouvailles()
	_montrer()
	change.emit()
