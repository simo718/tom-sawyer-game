class_name QueteHuck
extends Node3D
## La quête « Explorer la forêt avec Huck » (22/12/2026), du début à la fin :
##   PARLER  : Huck propose d'aller voir sa cachette ;
##   SENTIER : suivre le sentier jusqu'à la clairière des tonneaux ;
##   TIR     : renverser trois boîtes au lance-pierre ;
##   CABANE  : grimper à la cabane dans l'arbre, au bord du fleuve (cabane_huck.gd) ; Huck s'y assied et raconte ;
##   FINIE.
## Les lieux viennent de quartier_bois.gd. L'étape et les boîtes tombées sont dans la sauvegarde (sauvegarde.gd).

enum {PARLER, SENTIER, TIR, CABANE, FINIE}

const TITRE := "Explorer la forêt avec Huck"

const REPLIQUES := {
	PARLER: ["Salut Tom ! T'as vu le vapeur ? Il descend jusqu'à Saint-Louis, celui-là.",
		"Viens, on file dans la forêt. J'ai repéré une cachette géniale !",
		"Le sentier part à droite du chemin, juste avant le fleuve. Et prends ton lance-pierre..."],
	SENTIER: ["Le sentier est à droite du chemin, un peu avant le fleuve. Regarde ta carte, je te suis !"],
	TIR: ["Vise les boîtes sur le tronc couché. Tourne-toi vers elles et tire !"],
	CABANE: ["Ma cabane est au bout du sentier, cachée dans un grand arbre, au bord de l'eau.",
		"Y a des marches clouées sur le tronc. Grimpe, je te suis !"],
	FINIE: ["Ma cabane, c'est notre secret, hein ? Pas un mot à Sid !",
		"La prochaine fois, on ira pêcher juste en dessous."],
}
## Ce que Huck dit de lui-même en arrivant quelque part (le dialogue s'ouvre tout seul).
const ARRIVEE_CLAIRIERE: Array[String] = ["Voilà, c'est ici ! Les tonneaux, c'est là que je dors quand il pleut.",
	"J'ai posé trois vieilles boîtes sur le tronc. Voyons si tu sais encore viser, Tom Sawyer !"]
const APRES_TIR: Array[String] = ["Les trois ! Même mon père ne tire pas aussi bien.",
	"Allez, tu l'as mérité : je te montre ma cabane. C'est dans le grand arbre, au bord du fleuve."]
const ARRIVEE_CABANE: Array[String] = ["Et voilà ma cabane ! Personne ne me dit de me laver, ici.",
	"Par la fenêtre, on voit passer tous les vapeurs du Mississippi.",
	"C'est notre repaire maintenant. Juré, craché : pas un mot à Sid !"]

## Le tronc couché de la clairière qui porte les boîtes (quartier_bois.gd, _clairiere) : centre, angle.
const TRONC := Vector3(-4.5, 0, 3.5)
const TRONC_ANGLE := 25.0
const PLACES_BOITES := [-1.35, 0.15, 1.25]

## Prévient jeu.gd : l'étape a changé (mettre à jour l'interface, sauvegarder).
signal avancee(message: String)

var etape := PARLER
## Boîtes déjà renversées (numéros).
var tombees: Array[int] = []
var tom: Node3D
var huck: Pnj
var cabane: CabaneHuck
## Fonction de jeu.gd qui ouvre un dialogue : appeler(pnj, répliques).
var ouvrir_dialogue: Callable
var _boites: Array[StaticBody3D] = []


func _ready() -> void:
	reprendre(etape, tombees)


## Remet la quête à une étape donnée (nouvelle partie ou partie chargée).
func reprendre(nouvelle_etape: int, boites_tombees: Array[int]) -> void:
	etape = clampi(nouvelle_etape, PARLER, FINIE)
	tombees = boites_tombees
	for b in _boites:
		b.queue_free()
	_boites.clear()
	for i in PLACES_BOITES.size():
		if etape <= TIR and not i in tombees:
			_poser_boite(i)
	if etape == TIR and tombees.size() >= PLACES_BOITES.size():
		etape = CABANE
	_repliques_huck()


func _repliques_huck() -> void:
	huck.repliques.assign(REPLIQUES[etape])


func texte() -> String:
	match etape:
		SENTIER: return TITRE + "\nPrends le sentier à droite"
		TIR: return TITRE + "\nRenverse les boîtes (%d/%d)" % [tombees.size(), PLACES_BOITES.size()]
		CABANE: return TITRE + "\nGrimpe dans la cabane de Huck"
	return TITRE


## Le lieu à montrer sur la carte (null = rien à montrer).
func objectif():
	match etape:
		SENTIER, TIR: return QuartierBois.CLAIRIERE
		CABANE: return QuartierBois.ARBRE_CABANE
	return null


## Appelé à la fin de chaque dialogue.
func dialogue_fini(p: Pnj) -> void:
	if p == huck and etape == PARLER:
		_passer(SENTIER, "Nouvelle étape : suis le sentier avec Huck")


func _passer(nouvelle: int, message: String) -> void:
	etape = nouvelle
	_repliques_huck()
	avancee.emit(message)


## Arrivées : Tom et Huck doivent être là tous les deux, et Tom disponible (pas déjà en dialogue).
func _physics_process(_delta: float) -> void:
	if not (etape == SENTIER or etape == CABANE) or not tom.peut_bouger or not tom.is_on_floor():
		return
	if etape == CABANE:
		if cabane.reunis():
			_passer(FINIE, "Quête terminée : Explorer la forêt avec Huck !")
			ouvrir_dialogue.call(huck, ARRIVEE_CABANE)
		return
	var lieu: Vector2 = objectif()
	if Vector2(tom.global_position.x, tom.global_position.z).distance_to(lieu) > 6.5 \
			or huck.global_position.distance_to(tom.global_position) > 5.0:
		return
	_passer(TIR, "La clairière de Huck !")
	ouvrir_dialogue.call(huck, ARRIVEE_CLAIRIERE)


# --------------------------------------------------------------------------
# Les boîtes de conserve
# --------------------------------------------------------------------------

func _poser_boite(i: int) -> void:
	var b := StaticBody3D.new()
	b.name = "Boite%d" % i
	b.set_meta("numero", i)
	b.add_to_group("cibles")  # jeu.gd aide un peu à viser ce groupe
	var tourne := Basis(Vector3.UP, deg_to_rad(TRONC_ANGLE))
	b.position = Vector3(QuartierBois.CLAIRIERE.x, 0.72, QuartierBois.CLAIRIERE.y) + TRONC + tourne * Vector3(PLACES_BOITES[i], 0, 0)
	var forme := CylinderShape3D.new()
	forme.radius = 0.16  # un peu plus large que la boîte : plus agréable à viser
	forme.height = 0.36
	var cs := CollisionShape3D.new()
	cs.shape = forme
	b.add_child(cs)
	for piece in [[0.095, 0.26, 0.0, Color(0.72, 0.74, 0.76)], [0.099, 0.15, 0.0, Color(0.80, 0.27, 0.20)]]:
		var c := CylinderMesh.new()
		c.top_radius = piece[0]
		c.bottom_radius = piece[0]
		c.height = piece[1]
		c.radial_segments = 14
		c.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.position.y = piece[2]
		mi.material_override = Materiaux.decor(piece[3], {ligne = 0.008})
		b.add_child(mi)
	add_child(b)
	_boites.append(b)


## Un caillou a touché quelque chose (appelé par caillou.gd).
func toucher(corps: Object, vitesse: Vector3) -> void:
	if not corps in _boites or etape > TIR:
		return
	var b: StaticBody3D = corps
	_boites.erase(b)
	b.remove_from_group("cibles")
	b.collision_layer = 0
	tombees.append(int(b.get_meta("numero")))
	# Elle saute, tourne et retombe derrière le tronc.
	var but := b.position + vitesse.slide(Vector3.UP).normalized() * 1.3
	var t := create_tween()
	t.tween_property(b, "position", b.position.lerp(but, 0.45) + Vector3(0, 0.45, 0), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(b, "rotation", Vector3(2.5, 0.4, 1.2), 0.5)
	t.tween_property(b, "position", Vector3(but.x, 0.1, but.z), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# On peut s'entraîner avant que Huck le demande : le compte est gardé.
	if etape == TIR and tombees.size() >= PLACES_BOITES.size():
		_passer(CABANE, "Trois sur trois !")
		get_tree().create_timer(1.0).timeout.connect(func():
			if tom.peut_bouger:
				ouvrir_dialogue.call(huck, APRES_TIR))
	else:
		avancee.emit("Touché ! (%d/%d)" % [tombees.size(), PLACES_BOITES.size()])
