class_name Sons
extends Node
## Tous les sons du jeu : ambiances (fleuve, vent, oiseaux, bateau) et bruitages (pas, pinceau, lance-pierre...).
##
## Les fichiers `game/sons/*.wav` sont fabriqués par `outils/fabriquer_sons.py` (rien n'est téléchargé).
## Ce noeud est ajouté par jeu.gd ; le reste du jeu l'appelle avec `jouer("nom")` ou `jouer("nom", position)`.
## `--sans-son` ne l'ajoute pas. `--tester-son` vérifie que les sons se chargent et se jouent.

const DOSSIER := "res://sons/"
const BUS_AMBIANCE := "Ambiance"
const BUS_EFFETS := "Effets"

## Distance parcourue par Tom entre deux pas (m).
const FOULEE_MARCHE := 0.85
const FOULEE_COURSE := 1.7

var tom: CharacterBody3D
var cour: Node3D
## Nombre de pas joués depuis le début (pour le test).
var pas_joues := 0
## Dans la maison de Tom : pas sur du bois, les bruits du dehors étouffés.
var dedans := false

var _flux := {}
var _fleuve: AudioStreamPlayer3D
var _vent: AudioStreamPlayer
var _machine: AudioStreamPlayer3D
var _sifflet: AudioStreamPlayer3D
var _oiseaux: Array[AudioStreamPlayer3D] = []
var _effets: AudioStreamPlayer
## Lecteur à voix multiples : chaque bruitage a son volume et sa hauteur, sans couper les autres.
var _voix: AudioStreamPlaybackPolyphonic
var _distance := 0.0
var _au_sol := true
var _temps_en_l_air := 0.0
var _prochain_oiseau := 3.0
var _prochain_sifflet := 25.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("sons")
	_rng.randomize()
	_preparer_bus()
	_charger()
	_effets = AudioStreamPlayer.new()
	_effets.bus = BUS_EFFETS
	var poly := AudioStreamPolyphonic.new()
	poly.polyphony = 16
	_effets.stream = poly
	add_child(_effets)
	_effets.play()
	_voix = _effets.get_stream_playback()
	# Le fleuve : une source qui suit Tom le long de la rive (plus il s'approche de l'eau, plus on l'entend).
	_fleuve = _lecteur_3d("fleuve", BUS_AMBIANCE, 14.0, 180.0, 0.0)
	_vent = AudioStreamPlayer.new()
	_vent.stream = _flux["vent"]
	_vent.bus = BUS_AMBIANCE
	_vent.volume_db = -16.0
	add_child(_vent)
	_vent.play()
	# Le bateau : sa machine et son sifflet voyagent avec lui.
	var bateau: Node = cour.get_node_or_null("Bateau") if cour else null
	var hote: Node = bateau if bateau else self
	_machine = _lecteur_3d("machine_bateau", BUS_AMBIANCE, 45.0, 400.0, -4.0, hote)
	_sifflet = _lecteur_3d("sifflet", BUS_EFFETS, 70.0, 600.0, -2.0, hote, false)
	if bateau:
		_machine.position = Vector3(0, 4.0, 0)
		_sifflet.position = Vector3(2.0, 8.0, 0)
	for i in 3:
		_oiseaux.append(_lecteur_3d("oiseau_1", BUS_AMBIANCE, 9.0, 90.0, -3.0, self, false))


## Entre dans la maison (vrai) ou en ressort : le fleuve, le vent, les oiseaux et le bateau s'entendent à peine.
func interieur(oui: bool) -> void:
	dedans = oui
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_AMBIANCE), -19.0 if oui else -3.0)


func _preparer_bus() -> void:
	for nom in [BUS_AMBIANCE, BUS_EFFETS]:
		if AudioServer.get_bus_index(nom) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nom)
			AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_AMBIANCE), -3.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_EFFETS), 0.0)


## Charge tous les fichiers ; les boucles sont réglées ici (un .wav importé ne boucle pas tout seul).
func _charger() -> void:
	for nom in ["fleuve", "vent", "machine_bateau"]:
		var s: AudioStreamWAV = load(DOSSIER + nom + ".wav")
		if s == null:
			push_warning("Son manquant : " + nom)
			continue
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = roundi(s.get_length() * s.mix_rate)   # en échantillons (le .wav est importé compressé : data.size() ne convient pas)
		_flux[nom] = s
	for nom in ["oiseau_1", "oiseau_2", "oiseau_3", "oiseau_4", "saut", "atterrissage", "pinceau", "elastique",
			"impact", "plouf", "blip", "sifflet"]:
		_flux[nom] = load(DOSSIER + nom + ".wav")
	for sol in ["terre", "herbe"]:
		for i in range(1, 4):
			_flux["pas_%s_%d" % [sol, i]] = load("%spas_%s_%d.wav" % [DOSSIER, sol, i])


func _lecteur_3d(nom: String, bus: String, unite: float, portee: float, volume: float,
		parent: Node = self, jouer_tout_de_suite := true) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _flux.get(nom)
	p.bus = bus
	p.unit_size = unite
	p.max_distance = portee
	p.volume_db = volume
	p.max_db = 0.0   # pas de bonus de volume tout près de la source
	parent.add_child(p)
	if jouer_tout_de_suite and p.stream:
		p.play()
	return p


# --------------------------------------------------------------------------
# À chaque image : fleuve qui suit Tom, pas, saut, oiseaux, sifflet
# --------------------------------------------------------------------------

func _process(delta: float) -> void:
	if tom == null:
		return
	if cour:
		var z_rive: float = cour.rive(tom.global_position.x)
		_fleuve.global_position = Vector3(tom.global_position.x, 0.5, z_rive)
	_pas_et_sauts(delta)
	_prochain_oiseau -= delta
	if _prochain_oiseau <= 0.0:
		_prochain_oiseau = _rng.randf_range(3.0, 9.0)
		_chanter()
	_prochain_sifflet -= delta
	if _prochain_sifflet <= 0.0:
		_prochain_sifflet = _rng.randf_range(45.0, 90.0)
		jouer_sifflet()


func _pas_et_sauts(delta: float) -> void:
	var sol := tom.is_on_floor()
	var vitesse := Vector2(tom.velocity.x, tom.velocity.z).length()
	if sol and vitesse > 0.3:
		_distance += vitesse * delta
		var foulee := FOULEE_COURSE if vitesse > (tom.vitesse_marche + tom.vitesse_course) * 0.5 else FOULEE_MARCHE
		if _distance >= foulee:
			_distance = 0.0
			_un_pas(foulee == FOULEE_COURSE)
	else:
		_distance = FOULEE_MARCHE * 0.5   # le premier pas part vite
	if sol and not _au_sol and _temps_en_l_air > 0.15:
		jouer("atterrissage", null, -4.0)
	if not sol and _au_sol and tom.velocity.y > 1.0:
		jouer("saut", null, -6.0)
	_temps_en_l_air = 0.0 if sol else _temps_en_l_air + delta
	_au_sol = sol


func _un_pas(course: bool) -> void:
	var s := _sol()
	var nom := "pas_%s_%d" % [s, _rng.randi_range(1, 3)]
	var vol := (-5.0 if course else -9.0) + (-4.0 if s == "herbe" else 0.0) + _rng.randf_range(-1.5, 1.5)
	jouer(nom, null, vol, _rng.randf_range(0.92, 1.08) * (0.82 if dedans else 1.0))
	pas_joues += 1


## Sous les pieds de Tom : « terre » sur le chemin et la plage, « herbe » ailleurs.
func _sol() -> String:
	if dedans:
		return "terre"  # le plancher : un pas mat (baissé d'un ton), jamais l'herbe
	if cour == null:
		return "herbe"
	var p := tom.global_position
	var x_chemin: float = cour.X_CHEMIN
	var largeur: float = cour.LARGEUR_CHEMIN
	var z_rive: float = cour.rive(tom.global_position.x)
	if absf(p.x - x_chemin) < largeur * 0.5 + 0.9 or (p.z < z_rive + 7.0 and absf(p.x - x_chemin) < 7.0):
		return "terre"
	return "herbe"


func _chanter() -> void:
	for p in _oiseaux:
		if p.playing:
			continue
		p.stream = _flux["oiseau_%d" % _rng.randi_range(1, 4)]
		var angle := _rng.randf() * TAU
		var dist := _rng.randf_range(12.0, 32.0)
		p.global_position = tom.global_position + Vector3(cos(angle) * dist, _rng.randf_range(5.0, 9.0), sin(angle) * dist)
		p.pitch_scale = _rng.randf_range(0.9, 1.12)
		p.play()
		return


# --------------------------------------------------------------------------
# Ce que le jeu peut demander
# --------------------------------------------------------------------------

## Joue un bruitage. « position » (Vector3) : le son vient de là ; sinon il est « dans la tête ».
func jouer(nom: String, position = null, volume := 0.0, hauteur := 1.0) -> void:
	var s: AudioStream = _flux.get(nom)
	if s == null:
		return
	if position is Vector3:
		var p := AudioStreamPlayer3D.new()
		p.stream = s
		p.bus = BUS_EFFETS
		p.unit_size = 10.0
		p.max_db = 0.0
		p.volume_db = volume
		p.pitch_scale = hauteur
		add_child(p)
		p.global_position = position
		p.finished.connect(p.queue_free)
		p.play()
		return
	_voix.play_stream(s, 0.0, volume, hauteur)


func jouer_sifflet() -> void:
	if _sifflet and _sifflet.stream and not _sifflet.playing:
		_sifflet.play()


## La « voix » d'un personnage : des petits bips, un par quelques lettres, de hauteurs variées.
func parler(texte: String) -> void:
	var n := clampi(texte.length() / 4, 3, 14)
	var base := _rng.randf_range(0.85, 1.25)
	for i in n:
		jouer("blip", null, -10.0, base * _rng.randf_range(0.88, 1.15))
		await get_tree().create_timer(0.065).timeout
		if not is_inside_tree():
			return


# --------------------------------------------------------------------------
# Test automatique : godot --path . -- --marcher --tester-son
# --------------------------------------------------------------------------

func tester() -> void:
	await get_tree().create_timer(1.0).timeout
	var bus := AudioServer.get_bus_index("Master")
	var crete := -200.0
	var temps := 0.0
	var evenements := false
	while temps < 4.0:
		await get_tree().process_frame
		temps += get_process_delta_time()
		if temps > 1.5 and not evenements:
			evenements = true
			jouer_sifflet()
			jouer("pinceau")
			jouer("impact", tom.global_position + Vector3(0, 0, -3))
			parler("Bonjour Tom, ca va ?")
		crete = maxf(crete, maxf(AudioServer.get_bus_peak_volume_left_db(bus, 0), AudioServer.get_bus_peak_volume_right_db(bus, 0)))
	var manquants: Array = []
	for nom in ["fleuve", "vent", "machine_bateau", "sifflet", "blip", "pas_terre_1", "pas_herbe_1"]:
		if _flux.get(nom) == null:
			manquants.append(nom)
	var attendu := roundi(_flux["fleuve"].get_length() * _flux["fleuve"].mix_rate)
	var boucles_ok: bool = _flux["fleuve"].loop_mode == AudioStreamWAV.LOOP_FORWARD and _flux["fleuve"].loop_end == attendu and attendu > 200000
	print("SON — sons manquants : %s" % [manquants if manquants else "aucun"])
	print("SON — boucle du fleuve réglée : %s (fin = %d échantillons)" % [boucles_ok, _flux["fleuve"].loop_end])
	print("SON — fleuve joue : %s, vent joue : %s, machine joue : %s, sifflet joue : %s" %
		[_fleuve.playing, _vent.playing, _machine.playing, _sifflet.playing])
	print("SON — pas joués en 4 s : %d, sol : %s" % [pas_joues, _sol()])
	print("SON — pilote audio : %s, sortie : %s, crête mesurée : %.1f dB" %
		[ProjectSettings.get_setting("audio/driver/driver", "?"), AudioServer.get_output_device(), crete])
	var bien := manquants.is_empty() and boucles_ok and _fleuve.playing and _vent.playing and _machine.playing
	print("SON — RÉSULTAT : %s" % ("OK" if bien else "ÉCHEC"))
	get_tree().quit()
