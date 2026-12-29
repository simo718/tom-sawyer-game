extends Node3D
## Scène principale : la cour de tante Polly et le chemin du fleuve, avec Tom qu'on dirige,
## Huck et le chien qui l'accompagnent, des villageois, et l'interface de l'image de gameplay
## (references/concept/gameplay-imagine.jpg).
##
## Commandes (clavier français) :
##   Z Q S D ou flèches : marcher     Maj : courir     Espace : sauter
##   E : parler / repeindre la palissade / ferrer un poisson        Clic droit : utiliser l'outil
##   Haut / bas puis E : choisir une réponse
##   1 / 2 : lance-pierre / canne à pêche
##   Clic dans la fenêtre puis souris : tourner la caméra     Molette : zoom
##   Échap : menu de pause        F3 : images par seconde    F4 : filtre pellicule
## Manette : stick gauche = marcher, stick droit = caméra, ✕ = parler, ○ = sauter,
##   L1 = courir, R2 = utiliser l'outil, croix gauche / droite = changer d'outil.
##
## Options de test (pour Claude) après « -- » sur la ligne de commande :
##   --capture=fichier.png  --images=60  --camera=lacet,tangage,distance (degrés)
##   --position=x,z  --marcher  --sans-chapeau  --manette (boutons de manette dans l'interface)
##   --dialogue (ouvre le dialogue avec Huck)  --sans-son  --tester-son (avec --marcher)
##   --echelle-auto (résolution 3D réglée toute seule)  --leger (habitants allégés au loin) : coupés par défaut depuis le 29/12/2026,
##   l'auteur veut le plus beau rendu, pas la vitesse.

@onready var _tom: CharacterBody3D = $Tom
@onready var _camera: Node3D = $CameraJoueur
@onready var _cour: Node3D = $CourPolly

var _etiquette_fps: Label
var _hud: Hud
var _huck: Pnj
var _cabane: CabaneHuck
## Les portes de la maison de Tom, et son intérieur (portes_polly.gd).
const PortesPolly := preload("res://scripts/portes_polly.gd")
var _portes: PortesPolly
## La case de Jim, dans la cour (case_jim.gd).
var _case_jim: CaseJim
## Le radeau vers l'île Jackson.
var _radeau: Radeau
## Ce qu'il y a à faire sur la carte (aventures.gd).
var _aventures: Aventures
## --leger : les habitants lointains perdent contour et ombre, puis disparaissent (ancien réglage, pour la vitesse).
var _leger := false
var _pnjs: Array[Pnj] = []
## Ce que Tom peut faire en appuyant sur E / ✕ : {type: "pnj"|"palissade", cible}
var _cible := {}
## Dialogue en cours : le personnage et la réplique affichée.
var _parle_avec: Pnj
var _replique := 0
var _lignes: Array[String] = []
var _peint := 0
## Question en cours : {reponses, fonction} (vide = simple dialogue), et la réponse surlignée.
var _question := {}
var _choisie := 0
var _pousse := 0
var _sons: Sons
var _quete: QueteHuck
var _palissade: QuetePalissade
var _peche: Peche
var _menu: MenuPause
## Faux tant que la partie n'est pas chargée (et pendant les tests) : on ne sauvegarde pas.
var _partie_prete := false


func _enter_tree() -> void:
	_configurer_commandes()


func _ready() -> void:
	get_viewport().mesh_lod_threshold = 3.0  # modèles éloignés simplifiés un peu plus tôt (défaut 1) : -0,7 ms dans la rue
	_etiquette_fps = Label.new()
	_etiquette_fps.position = Vector2(12, 8)
	_etiquette_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_etiquette_fps.add_theme_constant_override("outline_size", 4)
	_etiquette_fps.visible = false
	var calque := CanvasLayer.new()
	calque.layer = 2
	calque.add_child(_etiquette_fps)
	add_child(calque)
	_ajouter_filtre_pellicule()
	_leger = OS.get_cmdline_user_args().has("--leger")
	_ajouter_personnages()
	_ajouter_interface()
	_options_de_test()
	_charger_partie()


## La peinture projetée n'est juste que depuis la vue de départ : elle s'éteint quand la caméra s'en éloigne
## ou se tourne (sinon elle bave sur le lointain, ex. la maison de Polly étirée au-dessus du fleuve).
var _proj_origine := Vector3.ZERO
var _proj_avant := Vector3.ZERO
var _proj_force := -1.0


func _maj_projection() -> void:
	var cam: Camera3D = _camera.get_node("Bras/Camera3D")
	var d := cam.global_position.distance_to(_proj_origine)
	var f := clampf(1.0 - (d - 8.0) / 14.0, 0.0, 1.0)
	f *= clampf(((-cam.global_basis.z).dot(_proj_avant) - 0.55) / 0.3, 0.0, 1.0)
	if absf(f - _proj_force) > 0.01:
		_proj_force = f
		RenderingServer.global_shader_parameter_set("proj_active", f)


## Près de la clôture grise ou à la pêche, Huck reste en retrait au lieu de se coller à Tom.
func _placer_huck() -> void:
	if _portes.dedans:
		return  # il attend dehors, près de la porte
	var p := _tom.global_position
	var travail: bool = _peche.active() or (_palissade.etape < QuetePalissade.A_MONTRER and absf(p.z - QuetePalissade.Z_CLOTURE) < 1.8 \
			and p.x > _cour.X_COIN_PALISSADE - 11.0 and p.x < _cour.X_COIN_PALISSADE + 1.0)
	# (Quand Ben est là, il se met de l'autre côté.)
	var cote := 1.0 if _palissade.etape in [QuetePalissade.BEN_VIENT, QuetePalissade.PERSUADER] else -1.0
	_huck.place = Vector3(2.3 * cote, 0, 1.9) if travail else Vector3(-0.7, 0, -0.55)
	$Chien.place = Vector3(1.0, 0, 2.0) if travail else Vector3(0.9, 0, -0.2)
	# Tom parle à quelqu'un d'autre : Huck et le chien reculent derrière lui, hors du cadre.
	if _camera.interlocuteur and _camera.interlocuteur != _huck:
		_huck.place = Vector3(-0.5, 0, 3.6)
		$Chien.place = Vector3(0.7, 0, 3.8)


var _sans_contour := {}  # matériau -> le même sans ses passes suivantes

func _alleger(mat: Material) -> Material:
	if mat == null or mat.next_pass == null:
		return mat
	if not _sans_contour.has(mat):
		_sans_contour[mat] = mat.duplicate()
		_sans_contour[mat].next_pass = null
	return _sans_contour[mat]


## Avec --leger seulement : au-delà de 16 m, un habitant perd son ombre et son contour (la rue pleine de monde coûtait 5 ms).
func _alleger_habitants() -> void:
	var oeil := get_viewport().get_camera_3d()
	if oeil == null:
		return
	for h: Pnj in _pnjs:
		if h == _huck:
			continue
		var loin: bool = h.get_meta("loin", false)
		var d := h.global_position.distance_to(oeil.global_position)
		if (d > (14.0 if loin else 16.0)) == loin:  # 2 m d'écart : pas de clignotement à la limite
			continue
		h.set_meta("loin", not loin)
		for v: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
			if not loin:
				var avant := [v.cast_shadow, v.material_override]
				v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				v.material_override = _alleger(v.material_override)
				for k in v.get_surface_override_material_count():
					avant.append(v.get_surface_override_material(k))
					v.set_surface_override_material(k, _alleger(v.get_active_material(k)) if v.material_override == null else avant[-1])
				v.set_meta("de_pres", avant)
			elif v.has_meta("de_pres"):
				var avant: Array = v.get_meta("de_pres")
				v.cast_shadow = avant[0]
				v.material_override = avant[1]
				for k in v.get_surface_override_material_count():
					v.set_surface_override_material(k, avant[2 + k])


## Résolution de l'image 3D réglée toute seule (l'interface reste nette), pour ne pas passer sous 30 images/s sur une petite
## carte graphique. Coupée par défaut depuis le 29/12/2026 (toujours la pleine résolution) : --echelle-auto la remet.
const ECHELLES := [1.0, 0.9, 0.8, 0.7]
var echelle_auto := false
var _echelle := 0
var _temps_echelle := 0.0
var _images_echelle := 0
var _calme := 0

func _regler_echelle(delta: float) -> void:
	if delta > 0.25:
		return  # chargement ou fenêtre réduite : ne rien en conclure
	_temps_echelle += delta
	_images_echelle += 1
	if _temps_echelle < 1.0:
		return
	var i_s := _images_echelle / _temps_echelle
	_temps_echelle = 0.0
	_images_echelle = 0
	_calme = _calme + 1 if i_s > 39.0 else 0
	var voulu := _echelle
	if i_s < 31.5:
		voulu = mini(_echelle + 1, ECHELLES.size() - 1)
	elif _calme >= 4:
		voulu = maxi(_echelle - 1, 0)
	if voulu != _echelle:
		_echelle = voulu
		_calme = 0
		get_viewport().scaling_3d_scale = ECHELLES[_echelle]


func _process(delta: float) -> void:
	if echelle_auto:
		_regler_echelle(delta)
	if _leger and Engine.get_process_frames() % 15 == 0:
		_alleger_habitants()
	_placer_huck()
	if _proj_force >= 0.0:
		_maj_projection()
	if _etiquette_fps.visible:
		_etiquette_fps.text = "%d images/s" % Engine.get_frames_per_second()
	_chercher_cible()
	_choisir_reponse()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		_etiquette_fps.visible = not _etiquette_fps.visible
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F4:
		$Pellicule.visible = not $Pellicule.visible
	# L'interface montre les boutons de l'appareil qu'on vient d'utiliser.
	if OS.get_cmdline_user_args().has("--sans-manette"):
		pass
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_hud.manette = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_hud.manette = false
	if event.is_action_pressed("interagir"):
		_interagir()
	elif event.is_action_pressed("utiliser") and _parle_avec == null and not _portes.dedans:
		if _peche.active():
			_peche.ferrer()
		elif not _tom.occupe():
			_utiliser_outil()
	elif _peche.active():
		pass  # on ne change pas d'outil la ligne à l'eau
	elif event.is_action_pressed("outil_1"):
		_hud.outil = 0
	elif event.is_action_pressed("outil_2"):
		_hud.outil = 1


# --------------------------------------------------------------------------
# Personnages : Huck et le chien accompagnent Tom ; des habitants sur le chemin.
# --------------------------------------------------------------------------

func _ajouter_personnages() -> void:
	_huck = Pnj.creer("Huck", {
		ia = "res://modeles/huck_h3d.glb", hauteur = 1.6, hauteur_ia = 1.16, enfant = true,  # Hyper3D (22/12/2026) ; ancien : huck_ia.glb
		glb = "res://modeles/huck.glb",
		peau = Color(0.93, 0.72, 0.58), cheveux = Color(0.13, 0.10, 0.10), style_cheveux = "meches",
		haut = Color(0.72, 0.20, 0.20), manches = "retroussees",
		bas = Color(0.47, 0.37, 0.21), type_bas = "salopette",
		chapeau = "cabosse", couleur_chapeau = Color(0.47, 0.34, 0.26), ruban = Color(0.33, 0.23, 0.18),
	}, _tom.position + Vector3(-0.7, 0, -0.55), 0.0, [
		"Salut Tom ! T'as vu le vapeur ? Il descend jusqu'à Saint-Louis, celui-là.",
		"Quand t'auras fini avec ta tante, on file dans la forêt. J'ai repéré une cachette géniale.",
		"Et prends ton lance-pierre... on sait jamais ce qu'on va trouver là-bas !",
	])
	_huck.guide = _tom
	# Places mesurées sur l'image de gameplay (pieds de Huck et du chien, 02/12/2026).
	_huck.place = Vector3(-0.7, 0, -0.55)
	add_child(_huck)
	# Comme sur l'image de gameplay : Huck regarde vers nous (la caméra est derrière Tom), pas vers Tom.
	_huck.regarder(_tom.position + Vector3(1.0, 0, 7.0))

	var chien := Chien.new()
	chien.name = "Chien"
	chien.position = _tom.position + Vector3(0.9, 0, -0.2)
	chien.guide = _tom
	chien.place = Vector3(0.9, 0, -0.2)
	chien.face_camera = true  # à l'arrêt il nous regarde, comme sur l'image de gameplay
	add_child(chien)

	var x: float = _cour.X_CHEMIN
	var habitants := [
		["Le voisin", {ia = "res://modeles/voisin_ia.glb", hauteur = 2.1, hauteur_ia = 1.093, marche = 0.561,  # squelette par rig_auto.py
			peau = Color(0.95, 0.76, 0.62), cheveux = Color(0.30, 0.20, 0.15), style_cheveux = "court",
			haut = Color(0.86, 0.83, 0.74), bas = Color(0.36, 0.31, 0.30), pantalon_long = true, bretelles = "une",
			chaussures = Color(0.22, 0.15, 0.12), chapeau = "feutre", couleur_chapeau = Color(0.40, 0.30, 0.24),
			echelle = 1.28, tete = 0.82, barbe = Color(0.33, 0.22, 0.16)},
			Vector3(x - 3.5, 0, -7.5), -90.0, [  # derrière la palissade, au-delà de l'entrée (image)
			"Bonjour, jeune Sawyer. Ta tante te cherchait tout à l'heure...",
			"Il paraît que sa palissade a bien besoin d'un coup de blanc !"]],
		["Une promeneuse", {ia = "res://modeles/promeneuse_ia.glb", hauteur = 1.95, hauteur_ia = 1.108, marche = 0.451,  # rig_auto.py
			peau = Color(0.97, 0.80, 0.68), cheveux = Color(0.42, 0.24, 0.15), style_cheveux = "chignon",
			haut = Color(0.92, 0.88, 0.80), bas = Color(0.46, 0.27, 0.22), type_bas = "jupe",
			chaussures = Color(0.22, 0.15, 0.12), echelle = 1.25, tete = 0.82},
			Vector3(x - 1.5, 0, -8.0), 200.0, [  # au bord du chemin, entre Huck et Tom (image)
			"Quelle belle journée pour descendre au fleuve !",
			"Fais attention à toi près de l'eau, Tom."]],
		["Une fillette", {glb = "res://modeles/habitants/fillette.glb", allure = "calme", tete_glb = 1.05,  # habitants.py (22/12/2026)
			peau = Color(0.98, 0.80, 0.66), cheveux = Color(0.62, 0.30, 0.16), style_cheveux = "tresses",
			haut = Color(0.88, 0.45, 0.42), bas = Color(0.88, 0.45, 0.42), type_bas = "robe",
			chaussures = Color(0.25, 0.17, 0.14), echelle = 0.80},
			Vector3(x + 2.85, 0, -3.6), 172.0, [  # rapprochées le 22/12/2026 : même taille à l'écran que sur l'image
			"On regarde passer le bateau à vapeur !",
			"Un jour, moi aussi je partirai sur le Mississippi."]],
		["Sa grande sœur", {glb = "res://modeles/habitants/grande_soeur.glb", allure = "calme", tete_glb = 1.03,
			peau = Color(0.98, 0.82, 0.70), cheveux = Color(0.85, 0.68, 0.40), style_cheveux = "court",
			haut = Color(0.50, 0.64, 0.88), bas = Color(0.50, 0.64, 0.88), type_bas = "robe", tablier = Color(0.97, 0.96, 0.92),
			chapeau = "capeline", couleur_chapeau = Color(0.93, 0.83, 0.55), ruban = Color(0.40, 0.55, 0.85),
			chaussures = Color(0.25, 0.17, 0.14), echelle = 0.95},
			Vector3(x + 3.6, 0, -4.0), 135.0, [
			"Bonjour Tom. Tu ne devrais pas être en train d'aider ta tante ?"]],
		["", {glb = "res://modeles/habitants/petit.glb", allure = "vif", tete_glb = 1.15, cheveux = Color(0.55, 0.35, 0.2), haut = Color(0.85, 0.80, 0.70), bas = Color(0.35, 0.40, 0.55), echelle = 0.72, largeur = 0.86},
			Vector3(x + 1.1, 0, -11.2), 0.0, []],  # les deux petits au bout du chemin (image)
		["", {glb = "res://modeles/habitants/petite.glb", allure = "vif", tete_glb = 1.15, cheveux = Color(0.75, 0.55, 0.3), style_cheveux = "tresses", haut = Color(0.9, 0.6, 0.5),
			bas = Color(0.9, 0.6, 0.5), type_bas = "robe", echelle = 0.7, largeur = 0.86},
			Vector3(x + 1.43, 0, -11.3), 10.0, []],
	]
	# Tante Polly (modèle IA Hunyuan3D + Mixamo, 07/12/2026) : au pied de son porche, elle surveille Tom.
	habitants.append(["Tante Polly", {
		ia = "res://modeles/polly_ia.glb", hauteur = 1.95, hauteur_ia = 1.157, marche = 0.388,
		peau = Color(0.96, 0.80, 0.68), cheveux = Color(0.55, 0.50, 0.47), style_cheveux = "chignon",
		haut = Color(0.16, 0.36, 0.62), bas = Color(0.16, 0.36, 0.62), type_bas = "jupe",
		tablier = Color(0.84, 0.76, 0.62), chaussures = Color(0.15, 0.12, 0.12), echelle = 1.25, tete = 0.82},
		_cour.pied_perron() + Vector3(2.3, 0, 0.1), 0.0, [  # à droite des marches, sans les boucher
		"Tom ! Te voilà enfin."]])  # la suite : quete_palissade.gd
	for h in habitants:
		var lignes: Array[String] = []
		lignes.assign(h[4])
		var p := Pnj.creer(h[0] if h[0] != "" else "Enfant", h[1], h[2], h[3], lignes)
		add_child(p)
		_pnjs.append(p)
		if p.nom == "Tante Polly":
			p.regarder(_tom.position)
		elif p.nom == "Le voisin":   # image de gameplay : il regarde vers Tom et la caméra
			p.regarder(_tom.position + Vector3(0, 0, 3))
		elif p.nom == "Une promeneuse":   # image : tournée vers le voisin, de trois quarts
			p.regarder(p.position + Vector3(-1.0, 0, 0.45))
	if _leger:
		for p in _pnjs:
			for v: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false):
				v.visibility_range_end = 50.0
	# Les habitants de la rue principale (habitants_rue.gd) : certains restent devant leur boutique, d'autres se promènent.
	if not OS.get_cmdline_user_args().has("--sans-habitants"):
		var pb := QuartierMaisons.POULAILLER + Vector2(2.6, 0.6)
		add_child(Poules.new(Abords.sol(pb.x, pb.y), 6, _tom))
		for h in HabitantsRue.liste():
			var lignes_rue: Array[String] = []
			lignes_rue.assign(h.lignes)
			var hab := Pnj.creer(h.nom, h.tenue, h.pos, h.regard, lignes_rue)
			if h.has("ronde"):
				hab.ronde.assign(h.ronde)
				hab.vitesse_ronde = h.get("vitesse", 1.0)
			add_child(hab)
			if _leger:
				for v: GeometryInstance3D in hab.find_children("*", "GeometryInstance3D", true, false):
					v.visibility_range_end = 50.0  # vus de plus loin, ils font quelques pixels
			_pnjs.append(hab)
	_pnjs.append(_huck)


func _ajouter_interface() -> void:
	var calque := CanvasLayer.new()
	calque.name = "Interface"
	calque.layer = 3
	add_child(calque)
	_hud = Hud.new()
	_hud.name = "Hud"
	_hud.tom = _tom
	_hud.monde = _cour
	_hud.pnjs = _pnjs
	_hud.manette = not Input.get_connected_joypads().is_empty()
	if OS.get_cmdline_user_args().has("--sans-manette"):
		# Pour les captures : l'auteur joue peut-être à autre chose avec sa manette pendant ce temps.
		_hud.manette = false
		for a in InputMap.get_actions():
			for ev in InputMap.action_get_events(a):
				if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
					InputMap.action_erase_event(a, ev)
	calque.add_child(_hud)


	_quete = QueteHuck.new()
	_quete.name = "QueteHuck"
	_quete.tom = _tom
	_quete.huck = _huck
	_cabane = CabaneHuck.new()
	_cabane.name = "CabaneHuck"
	_cabane.tom = _tom
	_cabane.huck = _huck
	_cabane.chien = $Chien
	_cabane.camera = _camera
	_cabane.cour = _cour
	add_child(_cabane)
	_portes = PortesPolly.new()
	_portes.name = "PortesPolly"
	_portes.jeu = self
	_portes.tom = _tom
	_portes.huck = _huck
	_portes.chien = $Chien
	_portes.camera = _camera
	_portes.cour = _cour
	_portes.hud = _hud
	_portes.cabane = _cabane
	add_child(_portes)
	_case_jim = CaseJim.new()
	_case_jim.name = "CaseJim"
	_case_jim.tom = _tom
	_case_jim.huck = _huck
	_case_jim.chien = $Chien
	_case_jim.camera = _camera
	_case_jim.cour = _cour
	_case_jim.cabane = _cabane
	add_child(_case_jim)
	_quete.cabane = _cabane
	_radeau = Radeau.new()
	_radeau.name = "Radeau"
	_radeau.jeu = self
	_radeau.tom = _tom
	_radeau.huck = _huck
	_radeau.chien = $Chien
	_radeau.camera = _camera
	_radeau.cour = _cour
	add_child(_radeau)
	_quete.ouvrir_dialogue = _ouvrir_dialogue
	_quete.add_to_group("touchables")
	_quete.avancee.connect(_quete_avance)
	add_child(_quete)
	_palissade = QuetePalissade.new()
	_palissade.name = "QuetePalissade"
	_palissade.tom = _tom
	_palissade.cour = _cour
	for p in _pnjs:
		if p.nom == "Ben Rogers":
			_palissade.ben = p
		elif p.nom == "Tante Polly":
			_palissade.polly = p
	_palissade.ouvrir_dialogue = _ouvrir_dialogue
	_palissade.demander = _demander
	_palissade.son = _son
	_palissade.avancee.connect(_quete_avance)
	_palissade.ben_a_peint.connect(func(_i: int):
		_maj_quetes()
		_sauver_partie())
	add_child(_palissade)
	_peche = Peche.new()
	_peche.name = "Peche"
	_peche.tom = _tom
	_peche.cour = _cour
	_peche.son = _son
	_peche.message.connect(func(t: String): _hud.annoncer(t, 2.5))
	_peche.prise.connect(_poisson_pris)
	add_child(_peche)
	_aventures = Aventures.new()
	_aventures.name = "Aventures"
	_aventures.tom = _tom
	_aventures.son = _son
	_aventures.message.connect(func(t: String, d: float): _hud.annoncer(t, d))
	_aventures.change.connect(func():
		_maj_quetes()
		_sauver_partie())
	add_child(_aventures)
	_maj_quetes()
	_menu = MenuPause.new()
	_menu.name = "MenuPause"
	_menu.police = _hud._police_titre
	_menu.carnet = func() -> Array: return [_peche.texte_carnet(), _palissade.texte_tresors(), _aventures.texte_carnet()]
	_menu.nouvelle_partie.connect(_nouvelle_partie)
	_menu.quitter.connect(_quitter)
	add_child(_menu)


func _quete_avance(message: String) -> void:
	if message != "":
		_hud.annoncer(message, 3.0)
	_maj_quetes()
	_sauver_partie()


func _poisson_pris(id: String, cm: int, record: bool) -> void:
	var p: Dictionary = Peche.POISSONS[id]
	var taille := "" if id == "botte" else " de %d cm" % cm
	_hud.annoncer("%s%s !\n%s%s" % [p.nom, taille, "Première prise ! " if int(_peche.carnet[id].n) == 1 else ("Nouveau record ! " if record else ""), p.mot], 3.6)
	_sauver_partie()


func _maj_quetes() -> void:
	_peint = _palissade.compter()
	# L'étoile de la carte : la quête de Huck d'abord, puis la clôture (dès qu'on l'a commencée ou que Huck a fini).
	var but = _quete.objectif()
	if but == null and (_quete.etape == QueteHuck.FINIE or _peint > 0):
		but = _palissade.objectif()
	if _aventures and _aventures.objectif() != null:
		but = _aventures.objectif()
	_hud.objectif = but
	_hud.quetes = [
		{texte = _quete.texte(), fini = _quete.etape == QueteHuck.FINIE},
		{texte = _palissade.texte(), optionnel = true, fini = _palissade.etape == QuetePalissade.FINIE},
	]
	if _aventures:
		_hud.quetes.append({texte = _aventures.texte(), fini = false})


# --------------------------------------------------------------------------
# Interactions : parler, repeindre, outils
# --------------------------------------------------------------------------

## Cherche ce qui est à portée de Tom (le plus proche).
func _chercher_cible() -> void:
	_cible = {}
	if _parle_avec:
		_hud.invite = {}
		return
	if _peche.active():
		_cible = {type = "peche"}
		_hud.invite = {texte = "Ferrer !", position = _peche._but + Vector3(0, 0.55, 0)} if _peche.etat == Peche.MORD else {}
		return
	if _tom.occupe():
		_hud.invite = {}
		return
	# Dans la maison : il n'y a que les portes.
	if _portes.dedans:
		var sortie := _portes.invite()
		if not sortie.is_empty():
			_cible = {type = "porte", porte = sortie.porte}
		_hud.invite = sortie
		return
	# On choisit ce qui est proche ET devant Tom : pour parler à Huck, il faut le regarder.
	var meilleur := INF
	for p in _pnjs:
		if not p.repliques.is_empty():
			var note := _note_cible(p.global_position, 2.3)
			if note < meilleur:
				meilleur = note
				_cible = {type = "pnj", cible = p}
	var note_huck := meilleur if _cible.get("cible") == _huck else -1.0
	for i in _cour.sections_a_peindre.size():
		var s: Dictionary = _cour.sections_a_peindre[i]
		if not s.peinte:
			var note := _note_cible(s.centre, 1.6)
			# Huck suit Tom partout : quand Tom regarde la clôture, elle passe avant lui.
			if note < meilleur or (meilleur == note_huck and note < 1.7):
				meilleur = note
				_cible = {type = "palissade", cible = i}
	# Au pied et en haut des marches de la cabane : grimper passe avant parler à Huck, qui suit Tom partout.
	var marches := _cabane.invite()
	if not marches.is_empty() and (_cible.is_empty() or _cible.get("cible") == _huck):
		_cible = {type = "cabane"}
	# Devant une porte de la maison, entrer passe avant parler à Huck (qui suit Tom partout).
	var entree := _portes.invite()
	if not entree.is_empty() and (_cible.is_empty() or _cible.get("cible") == _huck):
		_cible = {type = "porte", porte = entree.porte}
	var radeau := _radeau.invite()
	if not radeau.is_empty() and (_cible.is_empty() or _cible.get("cible") == _huck):
		_cible = {type = "radeau", aller = radeau.aller}
	var geste := _aventures.invite()
	if not geste.is_empty() and (_cible.is_empty() or _cible.get("cible") == _huck):
		_cible = {type = "aventure", quoi = geste.quoi}
	if _cible.is_empty():
		_hud.invite = {}
	elif _cible.type == "aventure":
		_hud.invite = geste
	elif _cible.type == "radeau":
		_hud.invite = radeau
	elif _cible.type == "porte":
		_hud.invite = entree
	elif _cible.type == "cabane":
		_hud.invite = marches
	elif _cible.type == "pnj":
		var p: Pnj = _cible.cible
		_hud.invite = {texte = "Parler", position = p.global_position + Vector3(0, p.hauteur_tete + 0.12, 0)}
	else:
		var s: Dictionary = _cour.sections_a_peindre[_cible.cible]
		_hud.invite = {texte = "Peindre", position = s.centre + Vector3(0, 1.4, 0)}


## Note d'une cible (plus petit = mieux) : la distance, plus une pénalité si elle n'est
## pas devant Tom. INF si elle est trop loin.
func _note_cible(pos: Vector3, portee: float) -> float:
	var d := (pos - _tom.global_position) * Vector3(1, 0, 1)
	var dist := d.length()
	if dist > portee or absf(pos.y - _tom.global_position.y) > 2.0:  # pas à travers le plancher de la cabane
		return INF
	var devant: float = _tom.direction_regard().dot(d / maxf(dist, 0.01))
	return dist + (1.0 - devant) * 1.5


func _interagir() -> void:
	if _parle_avec and not _question.is_empty():
		var suite: Callable = _question.fonction
		var qui := _parle_avec
		_question = {}
		_parle_avec = null
		_hud.dialogue = {}
		_tom.peut_bouger = true
		_camera.interlocuteur = null
		qui.en_dialogue = false
		suite.call(_choisie)
		return
	if _parle_avec:
		_replique += 1
		if _replique >= _lignes.size():
			_fermer_dialogue()
		else:
			_hud.dialogue = {nom = _parle_avec.nom, texte = _lignes[_replique]}
			_parler(_lignes[_replique])
		return
	if _cible.is_empty():
		return
	if _cible.type == "pnj":
		_ouvrir_dialogue(_cible.cible, _aventures.repliques(_cible.cible.nom))
	elif _cible.type == "aventure":
		_aventures.agir(_cible.quoi)
	elif _cible.type == "peche":
		_peche.ferrer()
	elif _cible.type == "cabane":
		_cabane.agir()
	elif _cible.type == "porte":
		_portes.agir(_cible.porte)
	elif _cible.type == "radeau":
		_radeau.agir(_cible.aller)
	elif _cour.peindre_section(_cible.cible, 1.9):
		# Il se place juste devant, du côté où il se trouve, puis donne deux coups de brosse.
		var c: Vector3 = _cour.sections_a_peindre[_cible.cible].centre
		_tom.se_placer(Vector3(c.x - 0.15, 0, c.z + 0.78 * (1.0 if _tom.global_position.z > c.z else -1.0)))
		_tom.jouer_action("peindre", 2.2, Vector3(_tom.global_position.x, 0, c.z))
		_son("pinceau", null, -4.0)
		_son_apres(1.0, "pinceau", null, -6.0)
		_palissade.tom_a_peint(_cible.cible)
		_maj_quetes()
		if _peint >= 10:
			_hud.annoncer("La clôture est toute blanche ! Va le dire à Tante Polly.", 4.0)
		else:
			_hud.annoncer("Un coup de pinceau... (%d/10)" % _peint, 1.6)
		_sauver_partie()


## Une question à choix : haut / bas pour surligner, E pour répondre. « fonction » reçoit le numéro de la réponse.
func _demander(p: Pnj, texte: String, reponses: Array[String], fonction: Callable) -> void:
	_ouvrir_dialogue(p, [texte])
	_question = {reponses = reponses, fonction = fonction}
	_pousse = int(Input.is_action_pressed("reculer")) - int(Input.is_action_pressed("avancer"))
	_choisie = 0
	_hud.dialogue = {nom = p.nom, texte = texte, reponses = reponses, choisie = 0}


func _choisir_reponse() -> void:
	if _question.is_empty() or _parle_avec == null:
		return
	var pousse := int(Input.is_action_pressed("reculer")) - int(Input.is_action_pressed("avancer"))
	var sens := pousse if pousse != _pousse else 0  # un cran par appui (touche ou stick)
	_pousse = pousse
	if sens != 0:
		_choisie = posmod(_choisie + sens, _question.reponses.size())
		_hud.dialogue = {nom = _parle_avec.nom, texte = _hud.dialogue.texte, reponses = _question.reponses, choisie = _choisie}
		_son("blip", null, -12.0)


## « lignes » : ce qu'il dit cette fois-ci (sinon ses répliques habituelles).
func _ouvrir_dialogue(p: Pnj, lignes: Array[String] = []) -> void:
	_peche.annuler()
	_hud._message_temps = 0.0  # le message d'avant ne contredit pas ce qui va se dire
	_camera.interlocuteur = p
	_question = {}
	_lignes = lignes if not lignes.is_empty() else p.repliques.duplicate()
	_parle_avec = p
	_replique = 0
	_tom.peut_bouger = false
	p.regarder(_tom.global_position)
	_tom.se_tourner(p.global_position)
	p.en_dialogue = true
	_hud.dialogue = {nom = p.nom, texte = _lignes[0]}
	_parler(_lignes[0])


func _fermer_dialogue() -> void:
	_camera.interlocuteur = null
	var qui := _parle_avec
	if qui:
		qui.en_dialogue = false
	_parle_avec = null
	_hud.dialogue = {}
	_tom.peut_bouger = true
	if qui:
		_quete.dialogue_fini(qui)
		_palissade.dialogue_fini(qui)
		_aventures.dialogue_fini(qui.nom)


func _utiliser_outil() -> void:
	if _hud.outil == 0:
		_tirer_caillou()
	else:
		if _peche.lancer():
			_hud.annoncer("Attends que le bouchon plonge !", 3.0)
		else:
			_hud.annoncer("Il faut être au bord du fleuve pour pêcher.", 2.5)


## Lance-pierre : un caillou part droit devant (là où regarde la caméra) et retombe.
func _tirer_caillou() -> void:
	var cam := get_viewport().get_camera_3d()
	# Tom se tourne vers où vise la caméra, arme son bras, et le caillou part quand il lâche.
	var cible := _cible_du_tir(cam)
	_tom.jouer_action("tirer", 1.2, cible.global_position if cible else _tom.global_position - cam.global_basis.z * Vector3(1, 0, 1))
	await get_tree().create_timer(0.72).timeout  # le moment où la main lâche l'élastique (animation « tirer »)
	_son("elastique", null, -3.0)
	var dir := -cam.global_basis.z
	var caillou := Caillou.new()
	add_child(caillou)
	caillou.global_position = _tom.global_position + Vector3.UP * 1.25 + _tom.direction_regard() * 0.55
	caillou.vitesse = (dir + Vector3.UP * 0.12).normalized() * 16.0
	if is_instance_valid(cible):
		# Droit sur la cible, en visant un peu plus haut pour compenser la chute du caillou.
		var vers := cible.global_position - caillou.global_position
		var duree := vers.length() / 16.0
		caillou.vitesse = vers / duree + Vector3.UP * 4.9 * duree


## Aide à la visée : la cible (groupe « cibles ») la plus proche du centre de l'écran, à moins de 14 m et de 28 degrés
## de l'endroit où regarde la caméra. null = tir libre.
func _cible_du_tir(cam: Camera3D) -> Node3D:
	var meilleure: Node3D = null
	var meilleur := cos(deg_to_rad(28.0))
	for c: Node3D in get_tree().get_nodes_in_group("cibles"):
		if c.global_position.distance_to(_tom.global_position) > 14.0:
			continue
		var plat := (c.global_position - _tom.global_position).slide(Vector3.UP).normalized()
		var accord := plat.dot((-cam.global_basis.z).slide(Vector3.UP).normalized())
		if accord > meilleur:
			meilleur = accord
			meilleure = c
	return meilleure


# --------------------------------------------------------------------------
# Partie du joueur : sauvegarde automatique (sauvegarde.gd)
# --------------------------------------------------------------------------

func _sauver_partie() -> void:
	if not _partie_prete or _portes.en_passage:
		return
	var peintes: Array[int] = []
	for i in _cour.sections_a_peindre.size():
		if _cour.sections_a_peindre[i].peinte:
			peintes.append(i)
	var p := _tom.global_position
	var d := {position = [p.x, p.y, p.z], lacet = _camera.lacet, tangage = _camera.tangage, outil = _hud.outil,
		palissade = peintes, quete_huck = _quete.etape, boites = _quete.tombees,
		quete_palissade = _palissade.etape, tresors = _palissade.tresors, poissons = _peche.carnet,
		aventures = _aventures.pour_sauvegarde()}
	_portes.completer_sauvegarde(d)
	_case_jim.completer_sauvegarde(d)
	Sauvegarde.ecrire(d)


func _charger_partie() -> void:
	var d := Sauvegarde.lire()
	if not d.is_empty():
		for i in d.get("palissade", []):
			if int(i) >= 0 and int(i) < _cour.sections_a_peindre.size() and not _cour.sections_a_peindre[int(i)].peinte:
				_cour.peindre_section(int(i))
		var boites: Array[int] = []
		for i in d.get("boites", []):
			boites.append(int(i))
		_quete.reprendre(int(d.get("quete_huck", 0)), boites)
		_palissade.reprendre(int(d.get("quete_palissade", 0)), d.get("tresors", []))
		var poissons = d.get("poissons", {})
		if poissons is Dictionary:
			_peche.carnet = poissons
		_aventures.reprendre(d.get("aventures", {}))
		_hud.outil = clampi(int(d.get("outil", 0)), 0, 1)
		var p: Array = d.get("position", [])
		# Jamais dans le vide : des coordonnées d'intérieur seules (loin du village) ramènent au pied du porche.
		if p.size() == 3 and p[0] > 300.0:
			var perron: Vector3 = _cour.pied_perron()
			p = [perron.x, 0.0, perron.z]
		if p.size() == 3:
			# Partie d'avant l'anse : Tom pouvait être là où il y a de l'eau maintenant.
			if p[0] > _cour.ANSE_X0 and p[0] < _cour.ANSE_X1 and p[2] < _cour.rive(p[0]) + 1.0:
				p = [_cour.X_CHEMIN, 0.0, _cour.rive(_cour.X_CHEMIN) + 3.0]
			# Partie d'avant le 29/12/2026 : la maison de Polly a changé de place, Tom serait dans un mur.
			if _cour.dans_la_maison(Vector3(p[0], p[1], p[2])):
				var pied: Vector3 = _cour.pied_perron() + Vector3(0, 0, 0.8)
				p = [pied.x, 0.0, pied.z]
			_tom.global_position = Vector3(p[0], maxf(p[1], Relief.hauteur(p[0], p[2])) + 0.1, p[2])
			_huck.global_position = _tom.global_position + Vector3(-0.7, 0, 0.6)
			$Chien.global_position = _tom.global_position + Vector3(0.9, 0, 0.6)
			_cabane.reprendre()
			_degager_tom()
		_camera.lacet = float(d.get("lacet", 0.0))
		_camera.tangage = float(d.get("tangage", _camera.tangage))
		# Partie enregistrée sur l'île : Huck et le chien y sont aussi.
		if Vector2(_tom.global_position.x, _tom.global_position.z).distance_to(QuartierFleuve.ILE) < 33.0:
			_huck.global_position = _tom.global_position + Vector3(0.9, 0.3, 0.5)
			$Chien.global_position = _tom.global_position + Vector3(-0.9, 0.3, 0.5)
		_camera.placer_immediatement()
		if d.has("dedans"):
			_portes.reprendre(d.dedans, str(d.get("porte", "entree")), float(d.get("tangage_dedans", NAN)))
		_maj_quetes()
	_partie_prete = Sauvegarde.chemin() != ""
	if _partie_prete:
		var horloge := Timer.new()
		horloge.wait_time = 20.0
		horloge.autostart = true
		horloge.timeout.connect(_sauver_partie)
		add_child(horloge)


## Partie enregistrée avant que les bois changent (28/12/2026) : si Tom se retrouve dans un tronc, on le pose sur le sentier.
func _degager_tom() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var forme: CollisionShape3D = _tom.find_children("*", "CollisionShape3D", true, false)[0]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme.shape
	q.transform = forme.global_transform.translated(Vector3(0, 0.25, 0))
	q.collision_mask = 1 | 8
	q.exclude = [_tom.get_rid()]
	if Rect2(30, -23, 70, 60).has_point(Vector2(_tom.global_position.x, _tom.global_position.z)) and not _cabane.sur_le_plancher(_tom.global_position) \
			and not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
		var s: Vector2 = QuartierBois.SENTIER[3]
		_tom.global_position = Vector3(s.x, 0.1, s.y)
		_camera.placer_immediatement()


func _nouvelle_partie() -> void:
	_partie_prete = false
	Sauvegarde.effacer()
	get_tree().reload_current_scene()


func _quitter() -> void:
	_sauver_partie()
	get_tree().quit()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST:
		_sauver_partie()


## Les sons (sons.gd). Sans effet si --sans-son.
func _ajouter_sons() -> void:
	_sons = Sons.new()
	_sons.name = "Sons"
	_sons.tom = _tom
	_sons.cour = _cour
	add_child(_sons)


func _son(nom: String, position = null, volume := 0.0) -> void:
	if _sons:
		_sons.jouer(nom, position, volume)


func _son_apres(secondes: float, nom: String, position = null, volume := 0.0) -> void:
	await get_tree().create_timer(secondes).timeout
	_son(nom, position, volume)


func _parler(texte: String) -> void:
	if _sons:
		_sons.parler(texte)


## Trait d'encre sur tout le décor, calculé à l'écran (shaders/trait_ecran.gdshader, style des jeux
## d'animation). Forward+ seulement. --sans-trait-ecran pour le couper.
func _ajouter_trait_ecran() -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	var quad := MeshInstance3D.new()
	quad.name = "TraitEcran"
	var forme := QuadMesh.new()
	forme.size = Vector2(2, 2)
	quad.mesh = forme
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/trait_ecran.gdshader")
	quad.material_override = mat
	_camera.get_node("Bras/Camera3D").add_child(quad)


## Filtre « pellicule 1980 » sur toute l'image (F4 pour l'activer / le couper).
func _ajouter_filtre_pellicule() -> void:
	var calque := CanvasLayer.new()
	calque.name = "Pellicule"
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/pellicule.gdshader")
	rect.material = mat
	calque.add_child(rect)
	add_child(calque)


# --------------------------------------------------------------------------
# Commandes : on les déclare ici pour qu'elles soient lisibles d'un coup d'œil.
# Les touches sont « physiques » : la touche en haut à gauche des lettres
# (Z sur un clavier français, W sur un clavier anglais) sert toujours à avancer.
# --------------------------------------------------------------------------

func _configurer_commandes() -> void:
	_action("avancer", [KEY_W, KEY_UP], [], JOY_AXIS_LEFT_Y, -1.0)
	_action("reculer", [KEY_S, KEY_DOWN], [], JOY_AXIS_LEFT_Y, 1.0)
	_action("gauche", [KEY_A, KEY_LEFT], [], JOY_AXIS_LEFT_X, -1.0)
	_action("droite", [KEY_D, KEY_RIGHT], [], JOY_AXIS_LEFT_X, 1.0)
	# Manette : ✕ (en bas) = parler, comme sur l'image ; ○ (à droite) = sauter ; L1 = courir.
	_action("courir", [KEY_SHIFT], [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_STICK])
	_action("sauter", [KEY_SPACE], [JOY_BUTTON_B])
	_action("interagir", [KEY_E], [JOY_BUTTON_A])
	_action("utiliser", [], [JOY_BUTTON_RIGHT_SHOULDER], JOY_AXIS_TRIGGER_RIGHT, 1.0, [MOUSE_BUTTON_RIGHT])
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_action("outil_1", [KEY_1, KEY_KP_1], [JOY_BUTTON_DPAD_LEFT])
	_action("outil_2", [KEY_2, KEY_KP_2], [JOY_BUTTON_DPAD_RIGHT])
	_action("camera_gauche", [], [], JOY_AXIS_RIGHT_X, -1.0)
	_action("camera_droite", [], [], JOY_AXIS_RIGHT_X, 1.0)
	_action("camera_haut", [], [], JOY_AXIS_RIGHT_Y, -1.0)
	_action("camera_bas", [], [], JOY_AXIS_RIGHT_Y, 1.0)


func _action(nom: String, touches: Array, boutons: Array, axe := -1, sens := 0.0, souris: Array = []) -> void:
	if InputMap.has_action(nom):
		return
	InputMap.add_action(nom, 0.2)
	for s in souris:
		var ev := InputEventMouseButton.new()
		ev.button_index = s
		InputMap.action_add_event(nom, ev)
	for t in touches:
		var ev := InputEventKey.new()
		ev.physical_keycode = t
		InputMap.action_add_event(nom, ev)
	for b in boutons:
		var ev := InputEventJoypadButton.new()
		ev.button_index = b
		InputMap.action_add_event(nom, ev)
	if axe >= 0:
		var ev := InputEventJoypadMotion.new()
		ev.axis = axe
		ev.axis_value = sens
		InputMap.action_add_event(nom, ev)


# --------------------------------------------------------------------------
# Options de test : prendre une image du jeu et quitter.
# --------------------------------------------------------------------------

func _options_de_test() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_activer_projection(args)
	echelle_auto = args.has("echelle-auto")
	# Pas de son pendant les captures d'écran (sauf pour le test du son).
	if not args.has("sans-son") and (not args.has("capture") or args.has("tester-son")):
		_ajouter_sons()
		if args.has("tester-son"):
			_sons.tester()
	if not args.has("sans-trait-ecran"):
		_ajouter_trait_ecran()
	if args.has("sans-chapeau"):
		_tom.chapeau = false
	if args.has("manette"):
		_hud.manette = true
	if args.has("cacher"):
		# Mesure : cacher des parties du jeu (chemins de noeuds séparés par des virgules).
		for chemin in args["cacher"].split(","):
			var n := get_node_or_null(chemin)
			if n:
				n.visible = false
	if args.has("cacher-shader"):
		# Mesure : cacher tout ce qui est dessiné par un shader (ex. --cacher-shader=feuillage,decor).
		for g in find_children("*", "GeometryInstance3D", true, false):
			var mat: Material = g.material_override
			if mat == null and g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() > 0:
				mat = g.get_active_material(0)
			if mat is ShaderMaterial and mat.shader:
				for mot in args["cacher-shader"].split(","):
					if mot in mat.shader.resource_path.get_file():
						g.visible = false
	if args.has("filtre-ombre"):
		RenderingServer.directional_soft_shadow_filter_set_quality(int(args["filtre-ombre"]))
	if args.has("lod"):
		get_viewport().mesh_lod_threshold = float(args["lod"])
	if args.has("carte-ombre"):
		RenderingServer.directional_shadow_atlas_set_size(int(args["carte-ombre"]), true)
	if args.has("echelle-3d"):
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if args.has("fsr") else Viewport.SCALING_3D_MODE_BILINEAR
		get_viewport().scaling_3d_scale = float(args["echelle-3d"])
	if args.has("cacher-mat"):
		# Mesure : cacher tout ce qui porte un matériau du décor (noms de cour_polly.gd, m.xxx).
		for nom in args["cacher-mat"].split(","):
			for g in $CourPolly.find_children("*", "GeometryInstance3D", true, false):
				if g.material_override == $CourPolly.m.get(nom):
					g.visible = false
	if args.has("sans-contour"):
		# Mesure : le trait d'encre gonflé des décors (deuxième passe de chaque matériau).
		for g in $CourPolly.find_children("*", "GeometryInstance3D", true, false):
			if g.material_override != null:
				g.material_override.next_pass = null
	if args.has("cacher-arbres"):
		for c in $CourPolly.get_children():
			if String(c.name).begins_with("Arbre") or String(c.name).begins_with("@StaticBody3D"):
				c.visible = false
	if args.has("compter"):
		# Mesure : nombre de triangles par groupe du décor (pour trouver ce qui est lourd).
		for c in $CourPolly.get_children():
			var tri := 0
			for g in c.find_children("*", "MeshInstance3D", true, false) + ([c] if c is MeshInstance3D else []):
				if g.mesh:
					for k in g.mesh.get_surface_count():
						var ni: int = g.mesh.surface_get_array_index_len(k) if g.mesh is ArrayMesh else 0
						tri += (ni if ni > 0 else (g.mesh.surface_get_array_len(k) if g.mesh is ArrayMesh else 0)) / 3
			if tri > 2000:
				print("%8d triangles  %s" % [tri, c.name])
			if String(c.name) == "Arbre":
				for g in c.find_children("*", "MeshInstance3D", true, false):
					var mat = g.material_override
					var nom: String = (mat.shader.resource_path.get_file() if mat is ShaderMaterial else str(mat)) if mat else "?"
					print("      %6d tri  %s  ombre=%d  %s" % [g.mesh.surface_get_array_index_len(0) / 3 if g.mesh is ArrayMesh else -1, g.name, g.cast_shadow, nom])
	if args.has("fond-uni"):
		$CourPolly/Environnement.environment.background_mode = Environment.BG_COLOR
	if args.has("dialogue"):
		_ouvrir_dialogue(_huck)
	if args.has("position"):
		var p: PackedStringArray = args["position"].split(",")
		_tom.global_position = Vector3(float(p[0]), Relief.hauteur(float(p[0]), float(p[1])) + 0.1, float(p[1]))
		_huck.global_position = _tom.global_position + Vector3(-1.2, 0, -0.6)
		_huck.global_position.y = Relief.hauteur(_huck.global_position.x, _huck.global_position.z) + 0.1
		_huck.regarder(_tom.global_position + Vector3(1.0, 0, 7.0))
	if args.has("camera"):
		var c: PackedStringArray = args["camera"].split(",")
		_camera.lacet = deg_to_rad(float(c[0]))
		_camera.tangage = deg_to_rad(float(c[1]))
		_camera.distance = float(c[2])
	if args.has("visee"):
		_camera.hauteur_visee = float(args["visee"])  # hauteur visée (m), ex. 1.3 = la tête
	if args.has("seul"):
		# Un seul personnage (pour regarder son modèle) : --seul (Tom), --seul=huck, --seul=chien.
		var garde: Node3D = _tom
		if args["seul"] == "huck":
			garde = _huck
		elif args["seul"] == "chien":
			garde = $Chien
		else:
			# --seul=polly (ou un autre habitant) : le premier dont le nom contient ce mot.
			for p in _pnjs:
				if String(args["seul"]) in p.nom.to_lower():
					garde = p
					break
		for n in get_children():
			if (n is Pnj or n is Chien or n == _tom) and n != garde:
				n.visible = false
		if garde != _tom:
			garde.guide = null
			garde.global_position = _tom.global_position
			garde.set_physics_process(false)
			garde.get_node("Modele").rotation.y = 0.0
			for i in 3:
				await get_tree().physics_frame
			garde.get_node("Modele").rotation.y = 0.0
		$Interface.visible = false
	_camera.placer_immediatement()
	if args.has("marcher"):
		Input.action_press("avancer")
	if args.has("sans-ombre"):
		RenderingServer.global_shader_parameter_set.call_deferred("ombre_active", 0.0)
		$CourPolly/Soleil.shadow_enabled = false
	if args.has("debug-ombre"):
		RenderingServer.global_shader_parameter_set.call_deferred("ombre_active", 2.0)
	if args.has("carte"):
		_sauver_carte(args["carte"])
	if args.has("tester-actions"):
		_tester_actions()
	if args.has("tester-manette"):
		_tester_manette()
	if args.has("pose-image"):
		# Comme sur l'image de gameplay : Tom, Huck et le chien figés en pleine marche (sur place),
		# Huck et le chien tournés vers nous. --pose-image=t,h,c : moment de la marche (0 à 1) de chacun.
		var moments := [0.75, 0.25, 0.25]  # choisis sur l'image (pied gauche de Tom devant...)
		if args["pose-image"] != "":
			var m: PackedStringArray = args["pose-image"].split(",")
			for k in mini(3, m.size()):
				moments[k] = float(m[k])
		_tom.jouer_action("marcher", 600.0)
		_huck.animation_forcee = "marcher"
		$Chien.animation_forcee = "trotter"
		$Chien.face_camera = true
		await get_tree().create_timer(0.5).timeout
		var joueurs: Array = [_tom._anim, _huck._anim, $Chien._anim]
		for k in 3:
			var a: AnimationPlayer = joueurs[k]
			if a:
				a.seek(a.current_animation_length * moments[k], true)
				a.speed_scale = 0.0
	if args.has("action"):
		# Photographier Tom pendant une action : --action=peindre (tirer, pecher_lancer, parler...).
		_tom.jouer_action(args["action"], 60.0)
	if args.has("bande-annonce"):
		# Bande-annonce jouée toute seule (à filmer avec --write-movie, voir bande_annonce.gd).
		var ba: Node = load("res://scripts/bande_annonce.gd").new()
		ba.jeu = self
		add_child(ba)
	if args.has("essai"):
		# Essais automatiques (quête, sauvegarde, menu) : voir outils/essais_jeu.gd.
		var essai: Node = load(_script_essai(args["essai"])).new()
		essai.jeu = self
		essai.photos = args.get("photos", "")
		add_child(essai)
		essai.lancer(args["essai"])
	if args.has("rafale"):
		# --rafale=dossier : 16 images, une toutes les 3, pour regarder une animation (ex. avec --marcher).
		_rafale(args["rafale"])
	elif args.has("capture"):
		_capturer(args["capture"], int(args.get("images", "60")))


## Test de la manette sans manette (pour Claude) : on envoie de faux signaux de stick et de boutons.
func _tester_manette() -> void:
	for i in 10:
		await get_tree().physics_frame
	var depart := _tom.global_position
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = -1.0
	Input.parse_input_event(stick)
	for i in 45:
		await get_tree().physics_frame
	var avance := (_tom.global_position - depart).length()
	print("Manette : stick gauche vers l'avant -> Tom avance de %.2f m" % avance)
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	var cam_avant: float = _camera.lacet
	var droit := InputEventJoypadMotion.new()
	droit.axis = JOY_AXIS_RIGHT_X
	droit.axis_value = 1.0
	Input.parse_input_event(droit)
	for i in 30:
		await get_tree().physics_frame
	print("Manette : stick droit -> la caméra tourne de %.1f degrés" % absf(rad_to_deg(_camera.lacet - cam_avant)))
	droit.axis_value = 0.0
	Input.parse_input_event(droit)
	var saut := InputEventJoypadButton.new()
	saut.button_index = JOY_BUTTON_B
	saut.pressed = true
	Input.parse_input_event(saut)
	var y_max := 0.0
	for i in 40:
		await get_tree().physics_frame
		y_max = maxf(y_max, _tom.global_position.y)
	print("Manette : bouton ○ -> Tom saute de %.2f m" % y_max)
	get_tree().quit()


## Test rapide des actions (pour Claude) : peindre, tirer, pêcher.
func _tester_actions() -> void:
	for i in 5:
		await get_tree().process_frame
	print("Cible : ", _cible.get("type", "aucune"))
	_interagir()
	print("Palissade peinte : %d/10 — quête : %s" % [_peint, _hud.quetes[1].texte.replace("\n", " ")])
	_hud.outil = 0
	_utiliser_outil()
	await get_tree().create_timer(0.9).timeout
	var cailloux := get_children().filter(func(n): return n is Caillou)
	print("Cailloux en vol : ", cailloux.size())
	_hud.outil = 1
	_utiliser_outil()
	print("Message canne : ", _hud._message)


func _rafale(dossier: String) -> void:
	for i in 40:
		await RenderingServer.frame_post_draw
	for k in 16:
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/image_%02d.png" % [dossier, k])
	get_tree().quit()


func _capturer(chemin: String, images: int) -> void:
	# Sans synchronisation verticale, pour mesurer la vraie marge de vitesse.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in 10:
		await RenderingServer.frame_post_draw
	var gpu := 0.0
	var cpu := 0.0
	var debut := Time.get_ticks_usec()
	var pire := 0
	var lentes: Array[String] = []
	var t := debut
	for i in images:
		await RenderingServer.frame_post_draw
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		var maintenant := Time.get_ticks_usec()
		pire = maxi(pire, maintenant - t)
		if maintenant - t > 33000:
			lentes.append("%d:%.0fms" % [i, (maintenant - t) / 1000.0])
		t = maintenant
	var duree := (Time.get_ticks_usec() - debut) / 1000000.0
	print("Position de Tom : (%.1f, %.1f, %.1f)" % [_tom.global_position.x, _tom.global_position.y, _tom.global_position.z])
	print("Images par seconde (moyenne) : %.1f  | pire image : %.1f ms | appels de dessin : %d | objets : %d" % [
		images / duree, pire / 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	print("Temps de rendu moyen : carte graphique %.1f ms | processeur %.1f ms" % [gpu / images, cpu / images])
	if not lentes.is_empty():
		print("Images lentes (> 33 ms) : ", ", ".join(lentes))
	get_viewport().get_texture().get_image().save_png(chemin)
	print("Capture enregistrée : ", chemin)
	get_tree().quit()


func _sauver_carte(chemin: String) -> void:
	for i in 5:
		await RenderingServer.frame_post_draw
	var vp: SubViewport = $CourPolly/OmbresPeintes/CarteOmbres
	vp.get_texture().get_image().save_png(chemin)
	var cam: Camera3D = vp.get_child(0)
	for p in [Vector3(0, 4, 0), Vector3(-6.8, 5, 2), Vector3(24, 5, 6), Vector3(0, 0, 13)]:
		var d: Vector3 = p - Vector3(0, 0, 5)
		print(p, " -> x=", d.dot( cam.global_basis.x), " y=", d.dot(cam.global_basis.y), "  ecran=", cam.unproject_position(p))
	print("base camera ombre: ", cam.global_basis, " pos ", cam.global_position)


# --------------------------------------------------------------------------
# Projection peinte : depuis la caméra de départ, le décor montre exactement la peinture
# (image de gameplay sans personnages ni interface, refaite par Gemini).
# Voir shaders/projection_peinte.gdshaderinc. Coupée par défaut, --avec-peinture pour la remettre.
# --------------------------------------------------------------------------

const PEINTURE_DECOR := "res://textures/peinture_decor.jpg"

func _activer_projection(args: Dictionary) -> void:
	# Forward+ : le lissage des bords est fait par Godot (FXAA) ; le filtre pellicule, qui coûtait ~2,5 ms, est coupé (F4 le remet).
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		$Pellicule.visible = false
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	# Depuis le 22/12/2026 la peinture projetée est COUPÉE par défaut : elle délavait le ciel, le bateau et les arbres
	# du fond, et n'était juste que depuis un seul point de vue. --avec-peinture la remet.
	if not args.has("avec-peinture") or not ResourceLoader.exists(PEINTURE_DECOR):
		return
	var tex: Texture2D = load(PEINTURE_DECOR)
	# Même calcul que la caméra (camera_joueur.gd) avec ses réglages de départ :
	# pivot au-dessus de Tom, bras le long de +Z, la caméra regarde vers -Z.
	var cam: Camera3D = _camera.get_node("Bras/Camera3D")
	var base := Basis.from_euler(Vector3(_camera.tangage, _camera.lacet, 0.0))
	var origine: Vector3 = _tom.global_position + Vector3.UP * _camera.hauteur_visee + base.z * _camera.distance
	RenderingServer.global_shader_parameter_set("proj_image", tex)
	RenderingServer.global_shader_parameter_set("proj_origine", origine)
	RenderingServer.global_shader_parameter_set("proj_droite", base.x)
	RenderingServer.global_shader_parameter_set("proj_haut", base.y)
	RenderingServer.global_shader_parameter_set("proj_avant", -base.z)
	RenderingServer.global_shader_parameter_set("proj_tan", tan(deg_to_rad(cam.fov) * 0.5))
	RenderingServer.global_shader_parameter_set("proj_aspect", float(tex.get_width()) / tex.get_height())
	RenderingServer.global_shader_parameter_set("proj_active", 1.0)
	_proj_origine = origine
	_proj_avant = -base.z
	_proj_force = 1.0
	# La peinture a déjà son grain et ses couleurs : le filtre pellicule devient neutre.
	var filtre: ShaderMaterial = ($Pellicule.get_child(0) as ColorRect).material
	filtre.set_shader_parameter("saturation", 1.0)
	filtre.set_shader_parameter("teinte", Vector3.ONE)
	filtre.set_shader_parameter("noirs_delaves", 0.0)
	filtre.set_shader_parameter("grain", 0.0)
	filtre.set_shader_parameter("vignette", 0.0)
	if args.has("verifier-projection"):
		await get_tree().create_timer(0.5).timeout
		print("Projection : origine calculée ", origine, " / caméra réelle ", cam.global_position,
			" ; avant ", -base.z, " / ", -cam.global_basis.z)


## Un essai peut avoir son propre fichier (outils/essai_<nom>.gd, qui reprend essais_jeu.gd).
func _script_essai(nom: String) -> String:
	var a_part := "res://outils/essai_%s.gd" % nom
	return a_part if ResourceLoader.exists(a_part) else "res://outils/essais_jeu.gd"
