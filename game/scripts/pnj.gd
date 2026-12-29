class_name Pnj
extends CharacterBody3D
## Un personnage non joueur : Huck (qui accompagne Tom) ou un habitant du village.
##
## - S'il a un « guide » (Tom), il marche à côté de lui.
## - Sinon il reste à sa place et se tourne vers Tom quand on lui parle.
## On peut lui parler (touche E ou bouton ✕ de la manette) : il dit ses répliques.

## Nom affiché dans la boîte de dialogue.
var nom := ""
## Ses répliques, dans l'ordre.
var repliques: Array[String] = []
## Le personnage qu'il accompagne (null = reste sur place).
var guide: Node3D
## Place à côté du guide : x = à gauche (-) / à droite (+), z = devant (-) / derrière (+).
var place := Vector3(-1.0, 0, 0.3)
## Hauteur au-dessus des pieds où afficher « Parler ».
var hauteur_tete := 1.6

## Animation imposée (photos de comparaison, option --pose-image) ; "" = normal.
var animation_forcee := ""
## Vrai pendant un dialogue avec Tom (il joue « parler » s'il a des animations).
var en_dialogue := false
## Vrai quand un trajet guidé le déplace (marches de la cabane, cabane_huck.gd).
var en_trajet := false

var _pieces := {}
var _tenue := {}
var _anim: AnimationPlayer   # modèle fait par IA avec animations Mixamo (sinon null)
var _regard_depart := 0.0
var _ombre: MeshInstance3D
var _regard_cible := NAN
var _gravite := 12.0

## Promenade : points du monde qu'il parcourt en boucle (vide = reste sur place). Il s'arrête quelques secondes à chaque point
## et s'immobilise (tourné vers Tom) pendant un dialogue.
var ronde: Array[Vector3] = []
var vitesse_ronde := 1.0
var _etape := 0
## Endroit où il doit aller une fois (NAN = nulle part), à la vitesse « vitesse_ronde » : voir aller_a().
var destination := Vector3(NAN, 0, 0)
## Vrai quand il peint la palissade (Ben).
var peint := false
var _attente := 0.0
## Secondes passées loin de son guide.
var _perdu := 0.0


static func creer(nom_pnj: String, tenue: Dictionary, pos: Vector3, regard_deg: float,
		lignes: Array[String] = []) -> Pnj:
	var p := Pnj.new()
	p.name = nom_pnj.replace(" ", "")
	p.nom = nom_pnj
	p.repliques = lignes
	p.position = pos
	# Modèle IA : « hauteur » est sa vraie taille, chapeau compris. L'invite « Parler » se place au-dessus.
	p.hauteur_tete = float(tenue.hauteur) if tenue.has("ia") and tenue.has("hauteur") else 1.55 * float(tenue.get("echelle", 1.0))
	p._tenue = tenue
	p._regard_depart = deg_to_rad(regard_deg)
	var forme := CapsuleShape3D.new()
	forme.radius = 0.22
	forme.height = 1.3 * float(tenue.get("echelle", 1.0))
	var cs := CollisionShape3D.new()
	cs.shape = forme
	cs.position.y = forme.height * 0.5
	p.add_child(cs)
	p.collision_layer = 4  # sa propre couche : Tom et la caméra ne butent pas dessus
	p.collision_mask = 1 | 8  # 8 : bords du quai
	return p


func _ready() -> void:
	floor_snap_length = 0.6  # colle au sol dans les descentes (collines)
	# Le modèle est fabriqué une fois dans le monde (la fusion des formes en a besoin).
	if _tenue.has("ia") and ResourceLoader.exists(_tenue.ia):
		# Modèle fait par IA (Hunyuan3D + Mixamo) : « hauteur » = taille voulue, « hauteur_ia » = celle du fichier.
		var echelle := float(_tenue.get("hauteur", 1.55)) / float(_tenue.get("hauteur_ia", 1.0))
		var p := ModelePersonnage.charger_anime(self, _tenue.ia, echelle)
		_anim = p.anim
		_anim.seek(randf() * _anim.current_animation_length)  # chacun à son rythme, sinon toute la rue respire ensemble
		_pieces = {modele = p.modele}
	elif _tenue.has("glb") and ResourceLoader.exists(_tenue.glb):
		_pieces = ModelePersonnage.charger(self, _tenue.glb)  # modèle sculpté avec Blender
		# Même taille que les formes simples : « echelle » (et « largeur » pour les costauds).
		var ech: float = _tenue.get("echelle", 1.0)
		_pieces.modele.scale = Vector3(ech * float(_tenue.get("largeur", 1.0)), ech, ech)
		_pieces.tete.scale = Vector3.ONE * float(_tenue.get("tete_glb", 1.0))  # têtes d'anime un peu plus grosses
	else:
		_pieces = ModelePersonnage.construire(self, _tenue)
	_pieces.modele.rotation.y = _regard_depart
	if guide == null:
		# Il reste sur place : bras et jambes immobiles, donc on fusionne tout le corps
		# en un seul bloc par couleur (beaucoup moins de travail pour la carte graphique).
		# (Pas pour un modèle IA à squelette : la fusion le casserait, il disparaissait.)
		if not _tenue.has("glb") and _anim == null and ronde.is_empty():
			Fusion.fusionner_personnage(_pieces.modele, true)
			_pieces.d_un_bloc = true
	_ombre = ModelePersonnage.creer_ombre(self, 0.75 * _pieces.modele.scale.x)


## Marche jusqu'à un point du monde puis y reste ; il oublie sa ronde.
func aller_a(point: Vector3) -> void:
	ronde.clear()
	destination = point


func en_route() -> bool:
	return not is_nan(destination.x)


func arreter() -> void:
	destination.x = NAN


## Se tourner vers un point (par exemple quand Tom lui parle).
func regarder(point: Vector3) -> void:
	if animation_forcee == "assis":
		return  # il tourne la tête, pas tout le corps
	var d := point - global_position
	_regard_cible = atan2(-d.x, -d.z)


func _physics_process(delta: float) -> void:
	if en_trajet:
		ModelePersonnage.placer_ombre(self, _ombre)
		return
	# Coincé (arbre, palissade) ou semé : il réapparaît derrière son guide plutôt que de rester bloqué au loin.
	if guide:
		var loin := global_position.distance_to(guide.global_position)
		_perdu = _perdu + delta if loin > 7.0 else 0.0
		if _perdu > 2.5 or loin > 25.0:
			_perdu = 0.0
			global_position = guide.global_position - guide.direction_regard() * 2.0 + Vector3.UP * 0.1
			velocity = Vector3.ZERO
	var vise := Vector3.ZERO
	if guide == null and not ronde.is_empty() and not en_dialogue:
		_attente -= delta
		if _attente <= 0.0:
			var vers := (ronde[_etape] - global_position).slide(Vector3.UP)
			if vers.length() < 0.3:
				_attente = randf_range(2.0, 5.0)
				_etape = (_etape + 1) % ronde.size()
			else:
				vise = vers.normalized() * vitesse_ronde
				_regard_cible = NAN
	if en_route() and not en_dialogue:
		var reste := (destination - global_position).slide(Vector3.UP)
		if reste.length() < 0.12:
			arreter()
		else:
			vise = reste.normalized() * minf(vitesse_ronde, reste.length() * 4.0 + 0.25)
			_regard_cible = NAN
	if guide:
		var avant: Vector3 = guide.direction_regard()
		var droite := avant.cross(Vector3.UP)
		var but: Vector3 = guide.global_position + droite * place.x - avant * place.z
		var d := (but - global_position).slide(Vector3.UP)
		var dist := d.length()
		if dist > 0.35:
			# Plus il est loin, plus il se dépêche (comme un vrai copain).
			var v := clampf(dist * 2.2, 0.0, 6.0)
			vise = d / dist * v
			_regard_cible = NAN
		elif guide.velocity.length() < 0.2 and is_nan(_regard_cible):
			# Comme sur l'image de gameplay : il se tourne à moitié vers nous en regardant Tom.
			var cam := get_viewport().get_camera_3d()
			var vise_regard: Vector3 = guide.global_position
			if cam:
				vise_regard = guide.global_position.lerp(cam.global_position, 1.0) + (cam.global_position - guide.global_position) * 0.5
			regarder(vise_regard)
	var horiz := Vector3(velocity.x, 0, velocity.z).move_toward(vise, 16.0 * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravite * delta
	move_and_slide()

	var modele: Node3D = _pieces.modele
	if horiz.length() > 0.2:
		modele.rotation.y = lerp_angle(modele.rotation.y, atan2(-horiz.x, -horiz.z), 1.0 - exp(-10.0 * delta))
	elif not is_nan(_regard_cible):
		var angle := _regard_cible
		var cam := get_viewport().get_camera_3d()
		if en_dialogue and cam and animation_forcee != "assis":
			# Comme au théâtre : il s'ouvre un peu vers la caméra, pour qu'on voie son visage.
			var c := cam.global_position - global_position
			angle += clampf(wrapf(atan2(-c.x, -c.z) - angle, -PI, PI), -0.6, 0.6)
		modele.rotation.y = lerp_angle(modele.rotation.y, angle, 1.0 - exp(-6.0 * delta))
	if _anim:
		_choisir_animation(horiz.length())
	else:
		ModelePersonnage.animer_habitant(_pieces, delta, horiz.length(), is_on_floor(), en_dialogue, "peintre" if peint else _tenue.get("allure", ""))
	ModelePersonnage.placer_ombre(self, _ombre)


## Mêmes réglages que Tom (tom.gd) : vitesses auxquelles les animations Mixamo ont été faites.
const FONDU := 0.2
const VITESSE_ANIM_MARCHE := 1.5
const VITESSE_ANIM_COURSE := 4.2


func _choisir_animation(vitesse: float) -> void:
	var nom := "attendre"
	var allure := 1.0
	if animation_forcee != "":
		if _anim.current_animation != animation_forcee:
			_anim.play(animation_forcee, FONDU)
			_anim.speed_scale = 1.0
		return
	# Huck : animations d'enfant faites par animer_enfant.py, avec leurs propres vitesses (en mètres du modèle).
	var v_marche := VITESSE_ANIM_MARCHE
	var v_course := VITESSE_ANIM_COURSE
	if _tenue.get("enfant", false):
		var taille := float(_tenue.get("hauteur", 1.55)) / float(_tenue.get("hauteur_ia", 1.0))
		v_marche = 1.149 * taille
		v_course = 2.807 * taille
	elif _tenue.has("marche"):  # adultes faits par animer_adulte.py : chacun a sa vitesse de marche (mètres du modèle)
		var taille := float(_tenue.get("hauteur", 1.55)) / float(_tenue.get("hauteur_ia", 1.0))
		v_marche = float(_tenue.marche) * taille
		if _tenue.has("course"):
			v_course = float(_tenue.course) * taille
	if _anim.has_animation("courir") and vitesse > (3.0 if _anim.current_animation == "courir" else 3.5):
		nom = "courir"
		allure = vitesse / v_course
	elif vitesse > 0.15:
		nom = "marcher"
		allure = vitesse / v_marche
	elif peint and _anim.has_animation("peindre"):
		nom = "peindre"
	elif en_dialogue and not _tenue.get("sans_parler", false):
		# sans_parler : pour un modèle dont « parler » abîmerait les vêtements (plus aucun depuis animer_adulte.py).
		nom = "parler"
	_anim.speed_scale = clampf(allure, 0.5, 1.8)
	if _anim.current_animation != nom:
		_anim.play(nom, FONDU)
