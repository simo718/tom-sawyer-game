@tool
class_name Village
extends RefCounted
## Le village de Saint-Petersburg : la rue principale à l'ouest de la maison de Polly.
##
## D'après la série (references/lieux/rue-principale, boulangerie-lawrence, boucherie-harper, saloon,
## bureau-sherif, magasin-rogers) : devantures en planches à étage, trottoirs de bois sous auvents,
## poteaux, enseignes, cheminées de brique, tonneaux, puits sous une tonnelle sur la place.
##
## `LIEUX` est la table des lieux : le monde (ce fichier) et la mini-carte (hud.gd) la lisent tous les deux.
## Repère : la rue est l'axe x à z = 13. Côté « N » (z plus petit) les façades regardent +z, côté « S » elles regardent -z.

const Z_RUE := 13.0
## Ligne des façades, de chaque côté de la rue (le trottoir va jusqu'au bord de la rue).
const Z_LANTERNES := 9.6
const Z_FACADE_N := 7.6
const Z_FACADE_S := 18.4

## id, nom, x du centre, côté, largeur le long de la rue, profondeur, étages, icône de la carte.
const LIEUX := [
	{id = "epicerie", nom = "St. Petersburg Grocery", x = -71.6, cote = "N", L = 9.0, P = 7.0, etages = 2, icone = "enseigne"},
	{id = "boulangerie", nom = "Lawrence Bakery", x = -42.5, cote = "N", L = 7.0, P = 6.5, etages = 2, icone = "pain"},
	{id = "boucherie", nom = "Harper Meat", x = -52.0, cote = "N", L = 6.5, P = 6.5, etages = 1, icone = "viande"},
	{id = "sherif", nom = "Sheriff Office", x = -62.5, cote = "N", L = 8.0, P = 7.0, etages = 1, icone = "etoile"},
	{id = "docteur", nom = "Dr. Mitchell", x = -31.0, cote = "N", L = 5.6, P = 6.0, etages = 1, icone = "enseigne"},
	{id = "banque", nom = "Bank", x = -23.5, cote = "S", L = 7.5, P = 9.0, etages = 2, icone = "enseigne"},
	{id = "saloon", nom = "Saloon & Hotel", x = -35.0, cote = "S", L = 12.0, P = 8.0, etages = 2, icone = "chope"},
	{id = "rogers", nom = "Rogers General Store", x = -49.0, cote = "S", L = 8.0, P = 7.0, etages = 2, icone = "enseigne"},
	{id = "maison_jaune", nom = "Maison jaune", x = -60.0, cote = "S", L = 7.0, P = 7.0, etages = 2, icone = ""},
	# Lieux hors de la rue (cote "C" : x, z = centre ; construits par leur propre fichier).
	{id = "ecole", nom = "École", x = -4.0, z = 70.0, cote = "C", L = 12.0, P = 7.0, etages = 2, icone = "livre"},
	{id = "cabane", nom = "Cabane de Huck", x = 85.0, z = -18.0, cote = "C", L = 4.0, P = 4.0, etages = 1, icone = "arbre"},
	{id = "debarcadere", nom = "Débarcadère", x = 40.0, z = -33.0, cote = "C", L = 2.6, P = 15.0, etages = 0, icone = "ancre"},
	{id = "ile", nom = "Île Jackson", x = -58.0, z = -92.0, cote = "C", L = 0.0, P = 0.0, etages = 0, icone = "arbre", sans_plan = true},
	# Maisons du village (quartier_maisons.gd) : `modele` = .glb, `rot` = degrés (0 = façade vers +z), `teinte` = palette.
	{id = "maison_a", nom = "Maison des Harper", x = 13.0, z = 26.5, cote = "C", L = 9.0, P = 6.0, etages = 2, icone = "", modele = "maison_etage", rot = 180.0, teinte = 0},
	{id = "maison_b", nom = "Maison de Mme Watson", x = -13.6, z = 25.5, cote = "C", L = 6.0, P = 7.5, etages = 1, icone = "", modele = "maison_l", rot = 180.0, teinte = 1},
	{id = "maison_c", nom = "Maison des Rogers", x = -20.0, z = -1.0, cote = "C", L = 7.5, P = 6.0, etages = 1, icone = "", modele = "maison_l", rot = 90.0, teinte = 2},
	{id = "maison_d", nom = "Maison des Lawrence", x = 29.0, z = 25.5, cote = "C", L = 6.0, P = 7.5, etages = 1, icone = "", modele = "maison_l", rot = 180.0, teinte = 3},
	{id = "maison_e", nom = "Maison à étage", x = -22.0, z = 44.5, cote = "C", L = 6.0, P = 9.0, etages = 2, icone = "", modele = "maison_etage", rot = 90.0, teinte = 4},
	{id = "maison_f", nom = "Maison du chemin", x = 9.5, z = 41.0, cote = "C", L = 7.5, P = 6.0, etages = 1, icone = "", modele = "maison_l", rot = -90.0, teinte = 5},
	{id = "douglas", nom = "Manoir Douglas", x = 42.0, z = 58.0, cote = "C", L = 16.0, P = 10.0, etages = 2, icone = ""},
	{id = "thatcher", nom = "Maison de Becky", x = -76.5, z = 62.0, cote = "C", L = 8.0, P = 15.5, etages = 2, icone = ""},
]
## Le puits de la place (centre), sous sa pergola.
const PUITS := Vector2(-78.0, 13.0)
## La grange rouge au bout de la rue : centre (x, z), largeur, profondeur, hauteur des murs (lus aussi par devanture.py).
const GRANGE := {x = -72.0, z = 25.0, W = 9.0, D = 10.0, H = 4.2}
## Poteaux du porche de la maison jaune (x), à z = 1,8 devant la façade.
const POTEAUX_PORCHE := [-3.2, 0.3]

## Centre (x, z) du plan au sol d'un lieu, pour la carte.
static func centre(lieu: Dictionary) -> Vector2:
	if lieu.cote == "C":
		return Vector2(lieu.x, lieu.z)
	if lieu.cote == "N":
		return Vector2(lieu.x, Z_FACADE_N - lieu.P * 0.5)
	return Vector2(lieu.x, Z_FACADE_S + lieu.P * 0.5)


static func construire(c) -> void:
	var pal := _palette(c)
	for lieu in LIEUX:
		if lieu.cote != "C":
			_devanture(c, lieu, pal[lieu.id])
	_puits(c)
	_mobilier_rue(c)
	_grange(c)
	QuartierEglise.construire(c)
	QuartierEcole.construire(c)
	QuartierBois.construire(c)
	QuartierNature.construire(c)
	QuartierFleuve.construire(c)
	Abords.au_soleil(c, true)
	QuartierThatcher.construire(c)
	QuartierMaisons.construire(c)
	QuartierDouglas.construire(c)
	Abords.au_soleil(c, false)
	_bords_de_rue(c)
	_lisieres(c)


# --------------------------------------------------------------------------
# Matériaux : une palette par bâtiment (partagée entre ses pièces pour que la fusion marche)
# --------------------------------------------------------------------------

static func _planches(couleur: Color, pas := 0.2) -> ShaderMaterial:
	return Materiaux.decor(couleur, {motif = 1, pas_motif = pas, force_motif = 0.45, seuil = -0.45, douceur = 0.15, usure = 0.9,
		phase_motif = 0.5, teinte_ombre = Color(0.78, 0.71, 0.71)})


## Pas exact des planches du modèle (devanture.py : parement de 0,5 m à H, environ 0,22 m), selon le nombre d'étages.
static func _bardage(couleur: Color, etages: int) -> ShaderMaterial:
	return _planches(couleur, 0.21429 if etages == 1 else 0.21852)


static func _unie(couleur: Color) -> ShaderMaterial:
	return Materiaux.decor(couleur, {force_pinceau = 0.1, teinte_ombre = Color(0.79, 0.74, 0.76)})


## Bois peint (poteaux, balustres, volets) : passé, brossé, avec des coulures plus sombres.
static func _bois_peint(couleur: Color) -> ShaderMaterial:
	return Materiaux.decor(couleur, {force_pinceau = 0.16, taille_pinceau = 0.45, force_taches = 0.14, teinte_ombre = Color(0.76, 0.71, 0.73), assombrir_pied = 0.28, hauteur_pied = 0.7})


static func _poteau(couleur: Color) -> ShaderMaterial:
	var m := _bois_peint(couleur)
	m.set_shader_parameter("fil_vertical", true)
	return Materiaux.effacable(m)


## Matériaux des petits objets (outils/blender/accessoires.py), partagés par toute la rue.
static var _mats_acc := {}

static func mats_accessoires() -> Dictionary:
	if _mats_acc.is_empty():
		var chaud := Color(0.74, 0.67, 0.68)
		var bois := func(col: Color) -> ShaderMaterial:
			return Materiaux.decor(col, {force_pinceau = 0.20, taille_pinceau = 0.3, force_taches = 0.12, teinte_ombre = chaud, assombrir_pied = 0.15, hauteur_pied = 0.5, ligne = 0.014})
		_mats_acc = {
			douve = bois.call(Color(0.66, 0.46, 0.28)), fond = bois.call(Color(0.45, 0.31, 0.20)), planche = bois.call(Color(0.74, 0.56, 0.36)),
			traverse = bois.call(Color(0.63, 0.46, 0.29)), bois_roue = bois.call(Color(0.58, 0.40, 0.25)), poteau = _poteau(Color(0.50, 0.36, 0.24)),
			cercle = Materiaux.decor(Color(0.34, 0.31, 0.31), {ligne = 0.0, force_pinceau = 0.1}), fer = Materiaux.decor(Color(0.22, 0.20, 0.21), {ligne = 0.0}),
			toile = Materiaux.decor(Color(0.80, 0.69, 0.50), {force_pinceau = 0.14, taille_pinceau = 0.4, teinte_ombre = Color(0.72, 0.64, 0.62), ligne = 0.014}),
			ficelle = Materiaux.decor(Color(0.55, 0.40, 0.24), {ligne = 0.0}), eau = Materiaux.decor(Color(0.36, 0.47, 0.48), {ligne = 0.0, force_pinceau = 0.2}),
			tomate = Materiaux.decor(Color(0.84, 0.27, 0.17), {ligne = 0.008}), chou = Materiaux.decor(Color(0.50, 0.68, 0.32), {ligne = 0.008, force_taches = 0.2}),
			courge = Materiaux.decor(Color(0.90, 0.58, 0.20), {ligne = 0.008}), verre = Materiaux.decor(Color(0.93, 0.90, 0.72), {ligne = 0.0}),
			pain = Materiaux.decor(Color(0.86, 0.60, 0.32), {ligne = 0.0, force_pinceau = 0.2}), viande = Materiaux.decor(Color(0.66, 0.27, 0.23), {ligne = 0.0, force_pinceau = 0.2}),
			feuille = Materiaux.decor(Color(0.47, 0.62, 0.27), {ligne = 0.0, force_pinceau = 0.3, taille_pinceau = 0.2, force_taches = 0.3}), porte = Materiaux.decor(Color(0.46, 0.31, 0.20), {ligne = 0.014, force_pinceau = 0.2, taille_pinceau = 0.4, fil_vertical = true, force_taches = 0.12, teinte_ombre = chaud}),
			pierre = Materiaux.decor(Color(0.66, 0.61, 0.52), {force_pinceau = 0.18, taille_pinceau = 0.6, force_taches = 0.14, teinte_ombre = Color(0.76, 0.72, 0.74), assombrir_pied = 0.25, hauteur_pied = 0.4}),
			salle = Materiaux.decor(Color(0.20, 0.14, 0.12), {ligne = 0.0}), boiserie = _bois_peint(Color(0.90, 0.87, 0.78)), bordure = _trottoir(),
			voile = Materiaux.decor(Color(0.93, 0.85, 0.67), {force_pinceau = 0.12, taille_pinceau = 0.4, seuil = -0.5, teinte_ombre = Color(0.78, 0.72, 0.68), ligne = 0.014}), fonte = Materiaux.decor(Color(0.40, 0.35, 0.31), {ligne = 0.012, force_pinceau = 0.16, taille_pinceau = 0.3}), zinc = Materiaux.decor(Color(0.62, 0.66, 0.66), {ligne = 0.01, force_pinceau = 0.16, taille_pinceau = 0.3}),
			linge_a = Materiaux.decor(Color(0.94, 0.90, 0.80), {ligne = 0.01, seuil = -0.7, force_pinceau = 0.05, assombrir_pied = 0.0}), linge_b = Materiaux.decor(Color(0.62, 0.72, 0.82), {ligne = 0.01, seuil = -0.7, force_pinceau = 0.06}),
			linge_c = Materiaux.decor(Color(0.32, 0.38, 0.52), {ligne = 0.01, seuil = -0.7, force_pinceau = 0.08}), linge_d = Materiaux.decor(Color(0.84, 0.66, 0.54), {ligne = 0.01, seuil = -0.7, force_pinceau = 0.06}),
			terre_cuite = Materiaux.decor(Color(0.76, 0.43, 0.28), {ligne = 0.012, force_pinceau = 0.12}), bois_gris = bois.call(Color(0.66, 0.58, 0.47)), petale = Materiaux.decor(Color(0.97, 0.76, 0.18), {ligne = 0.0, seuil = -0.8}),
			bardeau = Materiaux.decor(Color(0.58, 0.47, 0.38), {ligne = 0.012, force_pinceau = 0.2, taille_pinceau = 0.3, teinte_ombre = chaud}), bardeau2 = Materiaux.decor(Color(0.52, 0.42, 0.34), {ligne = 0.012, force_pinceau = 0.2, taille_pinceau = 0.3, teinte_ombre = chaud}),
			filet = Materiaux.decor(Color(0.86, 0.94, 0.97), {ligne = 0.0, seuil = -0.9}), plume_rousse = Materiaux.decor(Color(0.72, 0.38, 0.20), {ligne = 0.006, force_taches = 0.2, taille_pinceau = 0.1}), plume_brune = Materiaux.decor(Color(0.36, 0.22, 0.17), {ligne = 0.0}),
			plume_blanche = Materiaux.decor(Color(0.95, 0.92, 0.85), {ligne = 0.006}), plume_grise = Materiaux.decor(Color(0.76, 0.72, 0.66), {ligne = 0.0}), bec = Materiaux.decor(Color(0.90, 0.66, 0.28), {ligne = 0.0}),
			crete = Materiaux.decor(Color(0.82, 0.18, 0.15), {ligne = 0.0}), oeil = Materiaux.decor(Color(0.10, 0.08, 0.08), {ligne = 0.0}),
			flamme = Materiaux.decor(Color(1.0, 0.78, 0.35), {ligne = 0.0}),
			stele = Materiaux.decor(Color(0.84, 0.82, 0.74), {force_pinceau = 0.2, taille_pinceau = 0.35, force_taches = 0.2, teinte_ombre = Color(0.80, 0.78, 0.80), assombrir_pied = 0.0, ligne = 0.013}),
			grave = Materiaux.decor(Color(0.55, 0.54, 0.49), {ligne = 0.0}), mousse = Materiaux.decor(Color(0.47, 0.55, 0.28), {ligne = 0.0, force_taches = 0.3, taille_pinceau = 0.2}),
		}
	return _mats_acc


## Pose un petit objet (repère du groupe g). `corps` = taille de la boîte qui arrête Tom (zéro : aucune).
static func accessoire(c, g: Node3D, nom: String, pos: Vector3, rot := 0.0, corps := Vector3.ZERO, taille := 1.0) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot
	n.scale = Vector3.ONE * taille
	g.add_child(n)
	_poser_modele(c, n, "res://modeles/accessoires/%s.glb" % nom, mats_accessoires())
	if corps != Vector3.ZERO:
		c._collision(g, corps, pos + Vector3(0, corps.y * 0.5, 0), Vector3(0, rot, 0))


## Palette d'une maison modelée comme celle de Polly : on ne change que murs, toit et boiseries.
static func palette_maison(c, mur: Color, toit: Color, cadre: Color) -> Dictionary:
	var p: Dictionary = c._palette_polly()
	var chaud := Color(0.80, 0.74, 0.73)
	p.mur = Materiaux.decor(mur, {motif = 1, pas_motif = 0.25, force_motif = 0.8, seuil = -0.45, douceur = 0.15, teinte_ombre = chaud,
		force_pinceau = 0.12, force_taches = 0.12, usure = 0.28, ligne = 0.016})
	p.rideau = Materiaux.decor(Color(0.83, 0.81, 0.73), {seuil = -0.8, ligne = 0.0, force_pinceau = 0.08, taille_pinceau = 0.25, teinte_ombre = Color(0.84, 0.82, 0.84)})
	p.lueur = Materiaux.decor(Color(0.98, 0.84, 0.52), {seuil = -0.9, ligne = 0.0})
	p.toit = Materiaux.decor(toit, {motif = 7, pas_motif = 0.21, force_motif = 0.45, teinte_ombre = chaud, force_pinceau = 0.14, taille_pinceau = 0.8, ligne = 0.016})
	p.toit_clair = Materiaux.decor(toit.lightened(0.07), {motif = 7, pas_motif = 0.21, force_motif = 0.45, teinte_ombre = chaud, force_pinceau = 0.14, taille_pinceau = 0.8, ligne = 0.016})
	p.cadre = Materiaux.decor(cadre, {seuil = -0.05, teinte_ombre = Color(0.78, 0.74, 0.76), force_pinceau = 0.05, ligne = 0.018})
	p.moulure = Materiaux.decor(Color(0.34, 0.26, 0.21), {ligne = 0.0})
	p.vitre = Materiaux.decor(Color(0.36, 0.43, 0.48), {seuil = -0.6, teinte_ombre = Color(0.82, 0.84, 0.88), ligne = 0.0, force_pinceau = 0.3, taille_pinceau = 0.5})
	p.fin = Materiaux.decor(cadre.darkened(0.1), {seuil = -0.05, teinte_ombre = Color(0.78, 0.74, 0.76), force_pinceau = 0.0, ligne = 0.0})
	return p


## Bords de la rue fondus dans l'herbe (le ruban couvre les bords droits du plan de cour_polly.gd). Le croisement du
## chemin de Polly reste tel quel.
static func _bords_de_rue(c) -> void:
	var g: Node3D = c._groupe("BordsDeRue", Vector3.ZERO, 0.0)
	Relief.route(c, g, [Vector2(-122, Z_RUE), Vector2(-60, Z_RUE), Vector2(-20, Z_RUE), Vector2(20, Z_RUE), Vector2(70, Z_RUE), Vector2(126, Z_RUE)], 6.6, false, 0.035)
	# Le chemin du fleuve sort de la rue : sans ce raccord, le bord herbeux de la rue le couperait.
	Relief.route(c, g, [Vector2(c.X_CHEMIN, 11.4), Vector2(c.X_CHEMIN, 9.8), Vector2(c.X_CHEMIN, 7.6)], c.LARGEUR_CHEMIN, true, 0.05)


## Le fond : une lisière de forêt ferme l'horizon au sud et à l'ouest (il n'y avait qu'une pelouse vide).
const TROUEE := Rect2(-150, 5, 45, 17)

static func _lisieres(c) -> void:
	Abords.lisiere(c, [Vector2(-128, 14), Vector2(-122, 60), Vector2(-104, 90), Vector2(-60, 104), Vector2(-10, 104), Vector2(30, 100), Vector2(66, 80), Vector2(98, 44)], 12.0, 301, 5.0, TROUEE, Rect2(84, 18, 60, 68))
	# Au bout de la rue, on voit au loin : prairie puis collines boisées bleutées.
	var g := Node3D.new()
	g.name = "CollinesOuest"
	c.add_child(g)
	for q in [[-185.0, 8.0, 62.0, 0.30, Color(0.27, 0.43, 0.25)], [-172.0, 48.0, 48.0, 0.26, Color(0.27, 0.43, 0.24)], [-170.0, -30.0, 46.0, 0.24, Color(0.27, 0.43, 0.25)]]:
		c._mesh(g, c._sphere(q[2], 28, 10), Materiaux.decor(q[4], {ligne = 0.0, relief = 2.2, frequence_relief = 0.16, force_pinceau = 0.2, taille_pinceau = 6.0, douceur = 0.3, force_brume = 0.45, brume_debut = 60.0, brume_fin = 260.0, teinte_ombre = Color(0.70, 0.80, 0.84)}), Vector3(q[0], -3.0, q[1]), Vector3.ZERO, Vector3(1.0, q[3], 1.0))
		# La forêt qui couvre la colline : de grosses touffes sur la pente tournée vers le village (nue, elle faisait un dôme lisse).
		var rng := RandomNumberGenerator.new()
		rng.seed = int(q[2])
		var cimes: Array = []
		for k in 1500:
			var az := rng.randf_range(-1.75, 1.75)
			var el := asin(rng.randf_range(0.10, 0.99))
			var d := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
			var p := Vector3(q[0], -3.0, q[1]) + d * Vector3(q[2], q[2] * q[3], q[2])
			cimes.append([p + Vector3(0, rng.randf_range(0.1, 1.0), 0), (d * Vector3(1.0, 0.7, 1.0) + Vector3(0, rng.randf_range(0.1, 0.8), 0)).normalized(), rng.randf_range(0.75, 1.35), rng.randf(), rng.randf()])
		c._cartes(g, cimes, c.m.feuilles)
	# Les deux bouts de la plage : la forêt s'arrête avant l'eau, on pouvait sortir du monde en longeant le fleuve.
	var bouts := StaticBody3D.new()
	bouts.name = "BoutsDePlage"
	bouts.collision_layer = 8
	bouts.collision_mask = 0
	c.add_child(bouts)
	c._collision(bouts, Vector3(1.0, 30.0, 16.0), Vector3(-117.0, 5.0, -28.0))
	c._collision(bouts, Vector3(1.0, 30.0, 14.0), Vector3(92.0, 5.0, -26.0))
	# Le trou entre la lisière de l'église et celle du sud (le robot d'essai sortait du monde par là).
	c._collision(bouts, Vector3(16.0, 30.0, 1.0), Vector3(-122.0, 5.0, 17.0), Vector3(0, -26.0, 0))
	for bx: Array in [[-116.0, 41], [93.0, 42]]:
		for k in 4:
			c._buisson(bouts, Vector3(bx[0] + (k % 2) * 0.9, 0, -22.5 - k * 1.7), 1.25)


static var _mat_trottoir: ShaderMaterial

static func _trottoir() -> ShaderMaterial:
	if _mat_trottoir == null:
		_mat_trottoir = Materiaux.decor(Color(0.70, 0.56, 0.42), {force_pinceau = 0.18, taille_pinceau = 0.35, force_taches = 0.12, teinte_ombre = Color(0.72, 0.65, 0.66), ligne = 0.016})
	return _mat_trottoir


static func _palette(c) -> Dictionary:
	var toit_gris := Materiaux.decor(Color(0.34, 0.26, 0.26), {force_pinceau = 0.12, motif = 1, pas_motif = 0.2, force_motif = 0.3,
		motif_partout = true, teinte_ombre = Color(0.80, 0.74, 0.74)})
	var bois_poteau := _poteau(Color(0.86, 0.81, 0.69))
	var store_bleu := Materiaux.decor(Color(0.50, 0.61, 0.70), {motif = 1, pas_motif = 0.16, force_motif = 0.4})
	var panneau := _unie(Color(0.94, 0.90, 0.78))
	var pal_banque := palette_maison(c, Color(0.85, 0.72, 0.43), Color(0.32, 0.25, 0.25), Color(0.93, 0.90, 0.78))
	pal_banque.panneau = _unie(Color(0.80, 0.86, 0.82))
	pal_banque.texte = Color(0.12, 0.28, 0.28)
	return {
		banque = pal_banque,
		docteur = {mur = _bardage(Color(0.84, 0.81, 0.68), 1), volet = _unie(Color(0.35, 0.47, 0.42)), poteau = bois_poteau, store = _unie(Color(0.45, 0.55, 0.50)),
			panneau = panneau, texte = Color(0.20, 0.32, 0.30), corniche = _unie(Color(0.90, 0.88, 0.80)), toit = toit_gris},
		epicerie = {mur = _bardage(Color(0.64, 0.27, 0.21), 2), volet = _bois_peint(Color(0.85, 0.66, 0.26)), porte = _bois_peint(Color(0.88, 0.68, 0.24)), poteau = bois_poteau,
			store = Materiaux.decor(Color(0.52, 0.52, 0.47), {motif = 1, pas_motif = 0.05, force_motif = 0.4, motif_partout = true, force_pinceau = 0.16, teinte_ombre = Color(0.76, 0.72, 0.74)}), panneau = panneau, texte = Color(0.18, 0.40, 0.24), corniche = _unie(Color(0.88, 0.82, 0.58)),
			toit = toit_gris},
		boulangerie = {mur = _bardage(Color(0.83, 0.77, 0.61), 2), volet = _bois_peint(Color(0.42, 0.61, 0.42)),
			poteau = _poteau(Color(0.42, 0.61, 0.42)), store = _bois_peint(Color(0.42, 0.61, 0.42)), panneau = panneau,
			texte = Color(0.56, 0.30, 0.16), corniche = _bois_peint(Color(0.42, 0.61, 0.42)), toit = toit_gris},
		boucherie = {mur = _bardage(Color(0.88, 0.85, 0.76), 1), volet = _unie(Color(0.46, 0.56, 0.72)), poteau = bois_poteau,
			store = _unie(Color(0.34, 0.46, 0.64)), panneau = panneau, texte = Color(0.62, 0.16, 0.14),
			corniche = _unie(Color(0.94, 0.94, 0.92)), toit = toit_gris},
		sherif = {mur = _bardage(Color(0.72, 0.58, 0.42), 1), volet = _unie(Color(0.34, 0.24, 0.18)), poteau = bois_poteau,
			store = Materiaux.decor(Color(0.56, 0.48, 0.40), {motif = 1, pas_motif = 0.16, force_motif = 0.4}), panneau = panneau,
			texte = Color(0.30, 0.20, 0.14), corniche = _unie(Color(0.80, 0.70, 0.52)), toit = toit_gris},
		saloon = {mur = _bardage(Color(0.50, 0.19, 0.17), 2), volet = _bois_peint(Color(0.47, 0.68, 0.35)), porte = _bois_peint(Color(0.45, 0.66, 0.34)), poteau = _poteau(Color(0.50, 0.70, 0.36)),
			store = _bois_peint(Color(0.45, 0.64, 0.36)), panneau = _unie(Color(0.94, 0.82, 0.45)), texte = Color(0.66, 0.10, 0.14),
			corniche = _bois_peint(Color(0.50, 0.70, 0.36)), toit = toit_gris},
		rogers = {mur = _bardage(Color(0.60, 0.68, 0.68), 2), volet = _unie(Color(0.86, 0.84, 0.76)), poteau = bois_poteau,
			store = store_bleu, panneau = panneau, texte = Color(0.22, 0.28, 0.46), corniche = _unie(Color(0.88, 0.84, 0.72)),
			toit = toit_gris},
		maison_jaune = {mur = _bardage(Color(0.90, 0.78, 0.50), 2), volet = _unie(Color(0.64, 0.24, 0.20)), poteau = _unie(Color(0.96, 0.94, 0.88)),
			store = store_bleu, panneau = panneau, texte = Color(0.3, 0.2, 0.1), corniche = _unie(Color(0.96, 0.94, 0.88)),
			toit = toit_gris},
	}


# --------------------------------------------------------------------------
# Une devanture (faux-front à étage, trottoir de planches, auvent sur poteaux)
# --------------------------------------------------------------------------

## Bâtiments modelés dans Blender (outils/blender/devanture.py) : un .glb par lieu, un objet par matériau.
const DOSSIER_MODELES := "res://modeles/rue/"
## Matériaux pris dans la palette du bâtiment ; les autres sont les matériaux communs du monde (`c.m`).

static func _devanture(c, lieu: Dictionary, p: Dictionary) -> void:
	var chemin: String = DOSSIER_MODELES + String(lieu.id) + ".glb"
	if ResourceLoader.exists(chemin):
		_devanture_modele(c, lieu, p, chemin)
	else:
		_devanture_boites(c, lieu, p)


## Repère local du bâtiment : l'origine est au milieu de la façade, +Z va vers la rue, le corps est en z < 0.
## Le modèle Blender donne toute la forme ; collisions, texte de l'enseigne et tonneau restent faits ici.
## La galerie verte du saloon (ép. 10 21:28) : garde-corps à balustres tournés, soubassement, passage au milieu.
static func _galerie_saloon(c, g: StaticBody3D, L: float, p: Dictionary) -> void:
	var vert: Material = p.poteau
	for s: float in [-1.0, 1.0]:
		var x0 := s * 1.15
		var x1 := s * (L * 0.5 - 0.1)
		var milieu := (x0 + x1) * 0.5
		var long := absf(x1 - x0)
		c._boite(g, Vector3(long, 0.09, 0.12), Vector3(milieu, 1.02, 2.2), vert)
		c._boite(g, Vector3(long, 0.07, 0.09), Vector3(milieu, 0.30, 2.2), vert)
		c._boite(g, Vector3(long, 0.16, 0.05), Vector3(milieu, 0.14, 2.22), p.volet, Vector3.ZERO, 0.0)
		for k in int(long / 0.3):
			var x := minf(x0, x1) + 0.2 + k * 0.3
			c._cylindre(g, 0.035, 0.065, 0.3, Vector3(x, 0.48, 2.2), vert)
			c._cylindre(g, 0.065, 0.028, 0.36, Vector3(x, 0.80, 2.2), vert)
		for x: float in [x0, x1]:
			c._boite(g, Vector3(0.16, 1.15, 0.16), Vector3(x, 0.66, 2.2), vert)
			c._cylindre(g, 0.02, 0.12, 0.1, Vector3(x, 1.29, 2.2), vert)
		c._collision(g, Vector3(long, 1.1, 0.14), Vector3(milieu, 0.55, 2.2))


static func _devanture_modele(c, lieu: Dictionary, p: Dictionary, chemin: String) -> void:
	var L: float = lieu.L
	var P: float = lieu.P
	var nord: bool = lieu.cote == "N"
	var H := 3.5 + (int(lieu.etages) - 1) * 2.9
	var banque: bool = lieu.id == "banque"
	var g: StaticBody3D = c._groupe("Lieu_" + lieu.id, Vector3(lieu.x, 0, Z_FACADE_N if nord else Z_FACADE_S), 0.0 if nord else 180.0)
	if not p.has("plancher"):
		p.plancher = _trottoir()
	var acc := mats_accessoires()
	p.merge({bois = acc.traverse, toile = acc.toile, tomate = acc.tomate, chou = acc.chou, courge = acc.courge, pain = acc.pain, viande = acc.viande,
		salle = acc.salle, boiserie = acc.boiserie, planches = acc.bordure, porte = acc.porte, fondation = acc.pierre})
	_poser_modele(c, g, chemin, p)
	if lieu.id == "saloon":
		_galerie_saloon(c, g, L, p)
	# Enseigne : le texte est posé sur le panneau du modèle (devanture.py : panneau à z = 0,2, épaisseur 0,08).
	# (Une maison sans icône, comme la maison jaune, n'a pas d'enseigne.)
	if banque:
		_texte(g, "BANK", Vector3(0, 7.42, 0.09), 3.4, p.texte)
		for s in [-1.0, 1.0]:
			var cote := Node3D.new()
			cote.position = Vector3(s * (L * 0.5 + 0.09), 7.42, -P * 0.5)
			cote.rotation_degrees.y = 90.0 * s
			g.add_child(cote)
			_texte(cote, "TRUST & LTD", Vector3.ZERO, 6.5, p.texte)
	if lieu.id == "saloon":
		_texte(g, "SALOON", Vector3(0, 4.02, 2.45), 3.6, p.texte)
	if not banque and lieu.icone != "":
		_texte(g, lieu.nom.to_upper(), Vector3(0, H + 0.6, 0.26), L * 0.8, p.texte)
	# Corps plein, poteaux : on ne traverse pas le bâtiment.
	c._collision(g, Vector3(L, H, P), Vector3(0, H * 0.5, -P * 0.5))
	if banque:
		return
	if lieu.id == "maison_jaune":
		for px in POTEAUX_PORCHE:
			c._collision(g, Vector3(0.3, 3.0, 0.3), Vector3(px, 1.5, 1.8))
	else:
		var nb := int(L / 3.2) + 1
		for i in nb:
			var px := -L * 0.5 + 0.15 + i * (L - 0.3) / maxi(nb - 1, 1)
			c._collision(g, Vector3(0.3, 3.2, 0.3), Vector3(px, 1.6, 2.1))
	_devant(c, g, lieu)
	# Touffes d'herbe irrégulières au pied du trottoir.
	var zt := Z_FACADE_N + 2.42 if nord else Z_FACADE_S - 2.42
	Abords.herbe_au_pied(c, "HerbeTrottoir_" + lieu.id, [Vector2(lieu.x - L * 0.5 - 0.6, zt), Vector2(lieu.x + L * 0.5 + 0.6, zt)], 0.16, int(L * 10.0) + int(absf(lieu.x)),
		func(q: Vector2) -> bool: return sin(q.x * 1.7) + sin(q.x * 0.61 + 2.0) > 0.35, 13.0)
	if lieu.id == "epicerie":
		# Panneau suspendu au bord de l'auvent, perpendiculaire à la rue : on le lit en marchant.
		accessoire(c, g, "enseigne", Vector3(1.4, 3.42, 2.45))
		for s in [-1.0, 1.0]:
			var cote := Node3D.new()
			cote.position = Vector3(1.4 + s * 0.055, 4.02, 2.45)
			cote.rotation_degrees.y = 90.0 * s
			g.add_child(cote)
			_texte(cote, "GROCERY", Vector3(0, 0.15, 0), 1.05, Color(0.28, 0.18, 0.10))
			_texte(cote, "GENERAL STORE", Vector3(0, -0.15, 0), 1.25, Color(0.28, 0.18, 0.10))


## Ce que chaque commerce pose devant sa façade, contre le mur : [objet, x, z, rotation, boîte de collision]. Trottoir à 0,14 m.
const DEVANT := {
	epicerie = [["etal", -1.6, 0.42, 0.0, Vector3(3.6, 0.9, 0.7)], ["tonneau", 1.25, 0.45, 0.0, Vector3(0.75, 1, 0.75)], ["caisse", -4.0, 0.5, 6.0, Vector3(0.7, 0.6, 0.6)]],
	boulangerie = [["banc", -1.8, 0.45, 0.0, Vector3(1.7, 0.8, 0.5)], ["sacs", 0.3, 0.42, 0.0, Vector3(1.0, 0.7, 0.6)]],
	boucherie = [["tonneau", -2.8, 0.45, 0.0, Vector3(0.75, 1, 0.75)], ["caisse", 2.75, 0.5, -8.0, Vector3(0.7, 0.6, 0.6)]],
	sherif = [["banc", -2.2, 0.45, 0.0, Vector3(1.7, 0.8, 0.5)], ["tonneau", 3.4, 0.5, 0.0, Vector3(0.75, 1, 0.75)]],
	docteur = [["banc", -1.5, 0.45, 0.0, Vector3(1.7, 0.8, 0.5)]],
	saloon = [["tas", 4.6, 0.45, 0.0, Vector3(2.0, 0.9, 0.7)], ["tonneau", -5.3, 0.5, 0.0, Vector3(0.75, 1, 0.75)], ["caisse", -4.5, 0.45, 4.0, Vector3(0.7, 0.6, 0.6)]],
	rogers = [["tas", -2.4, 0.45, 0.0, Vector3(2.0, 0.9, 0.7)], ["sacs", 0.2, 0.42, 0.0, Vector3(1.0, 0.7, 0.6)]],
}

static func _devant(c, g: StaticBody3D, lieu: Dictionary) -> void:
	for o in DEVANT.get(lieu.id, []):
		accessoire(c, g, o[0], Vector3(o[1], 0.14, o[2]), o[3], o[4])
	if lieu.icone != "":
		accessoire(c, g, "lampe", Vector3(0.0, 3.05, 1.55))   # sous l'auvent


## Pose les pièces d'un modèle Blender : un objet par matériau, nommé comme le matériau. `pal` donne les matériaux
## propres au lieu (palette) ; les autres noms viennent des matériaux communs du monde (`c.m`).
static func _poser_modele(c, parent: Node3D, chemin: String, pal: Dictionary) -> void:
	var modele: Node3D = (load(chemin) as PackedScene).instantiate()
	for n in modele.find_children("*", "MeshInstance3D", true, false):
		var cle := String(n.name).get_slice(".", 0)
		var mat: Material = pal[cle] if pal.has(cle) else c.m.get(cle)
		if mat == null:
			push_warning("Modèle %s : matériau inconnu « %s »" % [chemin, cle])
			continue
		if cle in ["fin", "barreau", "volet_fin", "ferrure", "ecaille", "rideau", "lueur", "linge_a", "linge_b", "linge_c", "linge_d", "petale", "terre_cuite", "zinc", "fonte", "filet", "ficelle", "flamme"]:
			mat.set_meta("piece_fine", true)  # invisible de loin : voir CourPolly._limiter_vegetation()
		if cle in ["vitre", "porte", "fondation", "socle", "panneau", "volet", "embleme"] or (cle == "plancher" and pal.has(cle)):
			mat.set_meta("sans_ombre", true)  # plaqué contre un mur ou au ras du sol : son ombre ne se voit pas
		c._mesh(parent, n.mesh, mat, Vector3.ZERO)
	modele.free()


## Ancienne version tout en boîtes (repli si les modèles Blender manquent).
static func _devanture_boites(c, lieu: Dictionary, p: Dictionary) -> void:
	var L: float = lieu.L
	var P: float = lieu.P
	var nord: bool = lieu.cote == "N"
	var etages: int = lieu.etages
	var H := 3.5 + (etages - 1) * 2.9
	var g: StaticBody3D = c._groupe("Lieu_" + lieu.id, Vector3(lieu.x, 0, Z_FACADE_N if nord else Z_FACADE_S), 0.0 if nord else 180.0)
	# Fondation, corps, planches d'angle.
	c._boite(g, Vector3(L + 0.2, 0.5, P + 0.2), Vector3(0, 0.25, -P * 0.5), c.m.fondation)
	c._boite(g, Vector3(L, H - 0.5, P), Vector3(0, 0.5 + (H - 0.5) * 0.5, -P * 0.5), p.mur)
	for sx in [-1.0, 1.0]:
		c._boite(g, Vector3(0.18, H - 0.5, 0.18), Vector3(sx * L * 0.5, 0.5 + (H - 0.5) * 0.5, 0.0), p.corniche)
	# Faux-front : la façade monte plus haut que le toit, avec corniche.
	c._boite(g, Vector3(L + 0.1, 1.1, 0.3), Vector3(0, H + 0.55, -0.1), p.mur)
	c._boite(g, Vector3(L + 0.5, 0.24, 0.6), Vector3(0, H + 0.02, 0.1), p.corniche)
	c._boite(g, Vector3(L + 0.4, 0.2, 0.5), Vector3(0, H + 1.18, -0.05), p.corniche)
	# Toit presque plat, caché derrière le faux-front, et cheminée de brique.
	c._boite(g, Vector3(L + 0.3, 0.2, P + 0.3), Vector3(0, H + 0.1, -P * 0.5), p.toit, Vector3(-4.0, 0, 0))
	c._boite(g, Vector3(0.9, 2.2, 0.9), Vector3(L * 0.28, H + 1.2, -P * 0.65), c.m.brique)
	c._boite(g, Vector3(1.1, 0.18, 1.1), Vector3(L * 0.28, H + 2.35, -P * 0.65), c.m.fondation)
	# Rez-de-chaussée : grande vitrine et porte. Étages : fenêtres à volets.
	var porte_x := L * 0.5 - 1.6
	c._porte(g, Vector3(porte_x, 0.1, 0.0))
	c._fenetre(g, Vector3(porte_x - 2.9, 1.9, 0.0), 0.0, 1.9, 1.6, null)
	if L > 7.5:
		c._fenetre(g, Vector3(-L * 0.5 + 1.8, 1.9, 0.0), 0.0, 1.9, 1.6, null)
	for e in range(1, etages):
		var n := int(L / 2.8)
		for i in n:
			var fx := -L * 0.5 + (i + 0.5) * L / n
			c._fenetre(g, Vector3(fx, 0.5 + e * 3.0 + 0.2, 0.0), 0.0, 0.9, 1.4, p.volet)
	# Flancs : fenêtres (sinon de grands murs nus, visibles depuis la rue).
	for sx in [-1.0, 1.0]:
		for e in range(0, etages):
			for fz in [-P * 0.3, -P * 0.7]:
				c._fenetre(g, Vector3(sx * L * 0.5, 1.9 + e * 3.0, fz), 90.0 * sx, 0.9, 1.4, p.volet)
	# Trottoir de planches le long de la façade, avec un bord et une marche vers la rue.
	var prof := 2.2
	c._boite(g, Vector3(L + 0.6, 0.14, prof), Vector3(0, 0.07, prof * 0.5), c.m.plancher)
	c._boite(g, Vector3(L + 0.6, 0.2, 0.14), Vector3(0, 0.09, prof + 0.05), c.m.planches)
	# Poteaux de l'auvent et auvent incliné vers la rue.
	var balcon: bool = lieu.id == "saloon"
	var nb := int(L / 3.2) + 1
	var haut_auvent := 3.2
	for i in nb:
		var px := -L * 0.5 + 0.15 + i * (L - 0.3) / maxi(nb - 1, 1)
		c._boite(g, Vector3(0.2, haut_auvent, 0.2), Vector3(px, haut_auvent * 0.5, prof - 0.1), p.poteau)
		c._boite(g, Vector3(0.14, 0.7, 0.14), Vector3(px, haut_auvent - 0.3, prof - 0.6), p.poteau, Vector3(-45, 0, 0), 0.0)
		c._collision(g, Vector3(0.3, haut_auvent, 0.3), Vector3(px, haut_auvent * 0.5, prof - 0.1))
	c._boite(g, Vector3(L + 0.5, 0.22, 0.22), Vector3(0, haut_auvent + 0.05, prof - 0.1), p.poteau)
	if balcon:
		# Le saloon : un balcon d'étage à balustres sur le trottoir.
		c._boite(g, Vector3(L + 0.4, 0.16, prof + 0.1), Vector3(0, haut_auvent + 0.28, prof * 0.5), c.m.plancher)
		c._rambarde(g, Vector3(-L * 0.5 - 0.2, haut_auvent + 0.36, prof), Vector3(L * 0.5 + 0.2, haut_auvent + 0.36, prof))
		c._boite(g, Vector3(L + 0.6, 0.22, 0.3), Vector3(0, haut_auvent + 3.4, prof - 0.3), p.corniche, Vector3(0, 0, 0))
		c._boite(g, Vector3(L + 0.6, 0.16, prof + 0.3), Vector3(0, haut_auvent + 3.5, prof * 0.5 + 0.1), p.toit, Vector3(14, 0, 0))
	else:
		var a := atan2(0.9, prof)
		c._boite(g, Vector3(L + 0.5, 0.1, prof / cos(a) + 0.35), Vector3(0, 3.55, prof * 0.5 - 0.05), p.store, Vector3(rad_to_deg(a), 0, 0))
	# L'enseigne, sur le faux-front, avec son texte.
	c._boite(g, Vector3(L * 0.86, 0.8, 0.08), Vector3(0, H + 0.6, 0.2), p.panneau)
	_texte(g, lieu.nom.to_upper(), Vector3(0, H + 0.6, 0.26), L * 0.8, p.texte)
	# Corps plein : on ne traverse pas le bâtiment.
	c._collision(g, Vector3(L, H, P), Vector3(0, H * 0.5, -P * 0.5))
	# Tonneau et caisse sur le trottoir.
	c._cylindre(g, 0.36, 0.34, 0.85, Vector3(-L * 0.5 + 0.7, 0.55, 1.1), c.m.tronc)
	c._boite(g, Vector3(0.7, 0.6, 0.7), Vector3(-L * 0.5 + 1.8, 0.45, 1.3), c.m.bois_brut, Vector3(0, 12, 0))
	c._collision(g, Vector3(0.8, 0.9, 0.8), Vector3(-L * 0.5 + 0.7, 0.5, 1.1))


static func _texte(parent: Node3D, texte: String, pos: Vector3, largeur: float, couleur: Color) -> void:
	var t := Label3D.new()
	t.text = texte
	t.position = pos
	t.font_size = 64
	t.pixel_size = clampf(largeur / (maxf(texte.length(), 4.0) * 0.6 * t.font_size), 0.002, 0.012)
	t.modulate = couleur
	t.outline_size = 0
	t.shaded = false
	t.double_sided = false
	t.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	parent.add_child(t)


# --------------------------------------------------------------------------
# La place : puits sous tonnelle, barres d'attache, lanternes
# --------------------------------------------------------------------------

static func _puits(c) -> void:
	var g: StaticBody3D = c._groupe("Puits", Vector3(PUITS.x, 0, PUITS.y), 0.0)
	var chemin := DOSSIER_MODELES + "puits.glb"
	if ResourceLoader.exists(chemin):
		# Modèle Blender (outils/blender/devanture.py) : margelle de briques, pergola, treuil, pavage.
		_poser_modele(c, g, chemin, {feuille = mats_accessoires().feuille, poteau = _poteau(Color(0.66, 0.50, 0.33)), pave = Materiaux.decor(Color(0.60, 0.60, 0.62), {force_pinceau = 0.25, taille_pinceau = 0.4, force_taches = 0.2, ligne = 0.012}), bois = c.m.bois_brut,
			joint = _unie(Color(0.40, 0.38, 0.37)),
			planches = _unie(Color(0.72, 0.62, 0.42))})
		c._collision(g, Vector3(2.2, 1.0, 2.2), Vector3(0, 0.5, 0))
		for sx: float in [-2.9, 0.0, 2.9]:
			for sz: float in [-1.9, 1.9]:
				c._collision(g, Vector3(0.16, 2.9, 0.16), Vector3(sx, 1.45, sz))
		# Le grand arbre de la place, contre la treille (ép. 33 09:31, 40 02:21).
		var ga: StaticBody3D = c._groupe("ArbreDuPuits", Vector3.ZERO, 0.0)
		c._arbre(ga, Vector3(PUITS.x - 4.4, 0, PUITS.y - 2.9), 1.7, 633)
		return
	c._cylindre(g, 0.95, 1.05, 0.85, Vector3(0, 0.42, 0), c.m.fondation)
	c._cylindre(g, 0.7, 0.7, 0.05, Vector3(0, 0.84, 0), c.m.terre_potager)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			c._boite(g, Vector3(0.2, 3.0, 0.2), Vector3(sx * 1.25, 1.5, sz * 1.25), c.m.tronc)
	c._boite(g, Vector3(0.18, 0.18, 2.7), Vector3(0, 2.7, 0), c.m.tronc)
	c._boite(g, Vector3(0.12, 0.7, 0.12), Vector3(0, 2.3, 0.2), c.m.tuteur)
	c._cylindre(g, 0.2, 0.17, 0.3, Vector3(0, 1.65, 0.2), c.m.bois_brut)
	c._toit(g, 3.0, 3.0, 3.0, 30.0, c.m.planches, c.m.toit, 0.35, c.m.boiserie)
	c._collision(g, Vector3(2.2, 1.0, 2.2), Vector3(0, 0.5, 0))


static func _mobilier_rue(c) -> void:
	var g: StaticBody3D = c._groupe("MobilierRue", Vector3.ZERO, 0.0)
	# Barres d'attache et abreuvoir devant le saloon et le bureau du shérif.
	for r: Vector2 in [Vector2(-32.6, 15.75), Vector2(-59.9, 10.3)]:
		accessoire(c, g, "attache", Vector3(r.x, 0, r.y), 0.0, Vector3(2.7, 1.1, 0.3))
	accessoire(c, g, "abreuvoir", Vector3(-28.6, 0, 16.6), 0.0, Vector3(1.8, 0.6, 0.7))
	# Lanternes à huile, au bord du trottoir nord, entre deux bâtiments : la potence vers la rue.
	for xl in [-26.5, -37.3, -47.4, -57.0, -67.6]:
		accessoire(c, g, "lanterne", Vector3(xl, 0, Z_LANTERNES), 0.0, Vector3(0.25, 3.0, 0.25))
	# La charrette du marchand, arrêtée devant le magasin Rogers, et ce qu'on vient d'en décharger.
	accessoire(c, g, "charrette", Vector3(-55.2, 0, 15.6), 96.0, Vector3(1.6, 1.5, 3.2))
	accessoire(c, g, "caisse", Vector3(-53.0, 0, 16.5), 20.0, Vector3(0.7, 0.6, 0.6))
	accessoire(c, g, "tonneau", Vector3(-26.6, 0, 8.4), 0.0, Vector3(0.75, 1, 0.75))
	# De grands arbres entre et derrière les commerces : leur ombre tachetée tombe sur la rue.
	var i := 0
	c.m.feuilles_arbre = c.m.feuilles_soleil
	for q in [[-43.0, 21.6, 1.35], [-54.9, 22.4, 1.45], [-28.0, 24.5, 1.3], [-37.7, 3.2, 1.35], [-56.9, 4.4, 1.4], [-47.6, -2.5, 1.5], [-24.0, 4.5, 1.3], [-66.4, 1.5, 1.3]]:
		c._arbre(g, Vector3(q[0], 0, q[1]), q[2], 640 + i)
		i += 1
	c.m.erase("feuilles_arbre")


## La grange rouge au bout de la rue (épisode 1) : modèle Blender (devanture.py), sinon boîtes.
static func _grange(c) -> void:
	var mur := _planches(Color(0.60, 0.20, 0.16), 0.24)
	var toit := Materiaux.decor(Color(0.42, 0.36, 0.38), {force_pinceau = 0.12})
	var chemin := DOSSIER_MODELES + "grange.glb"
	if ResourceLoader.exists(chemin):
		# Le modèle a sa façade en +Z : on tourne le groupe de 180° pour qu'elle regarde la rue (z plus petit).
		var g: StaticBody3D = c._groupe("Grange", Vector3(GRANGE.x, 0, GRANGE.z), 180.0)
		_poser_modele(c, g, chemin, {mur = mur, toit = toit, corniche = _unie(Color(0.90, 0.86, 0.76)), boiserie = c.m.boiserie,
			volet = _unie(Color(0.86, 0.84, 0.76)), embleme = _unie(Color(0.20, 0.30, 0.52)), poteau = c.m.tronc})
		var montee: float = GRANGE.W * 0.5 * tan(deg_to_rad(38.0))
		c._collision(g, Vector3(GRANGE.W, GRANGE.H + montee * 0.7, GRANGE.D), Vector3(0, (GRANGE.H + montee * 0.7) * 0.5, 0))
		# Annexe en appentis (côté +x du modèle) : 3,4 m de large, 6 m de profondeur, reculée de 0,8 m.
		c._collision(g, Vector3(3.4, 3.0, 6.0), Vector3(GRANGE.W * 0.5 + 1.7, 1.5, GRANGE.D * 0.5 - 3.8))
		c._collision(g, Vector3(3.5, 1.1, 0.25), Vector3(0, 0.55, GRANGE.D * 0.5 + 2.8))  # la barre d'attache
		return
	_grange_boites(c, mur, toit)


static func _grange_boites(c, mur: ShaderMaterial, toit: ShaderMaterial) -> void:
	var b: StaticBody3D = c._maison("Grange", Vector3(GRANGE.x, 0, GRANGE.z), 0.0, GRANGE.W, GRANGE.D, GRANGE.H, mur, toit, c.m.boiserie)
	c._boite(b, Vector3(3.0, 3.2, 0.1), Vector3(0, 1.9, -5.04), c.m.boiserie)
	c._boite(b, Vector3(2.8, 3.0, 0.12), Vector3(0, 1.9, -5.06), mur)
	for d in [-1.0, 1.0]:
		c._boite(b, Vector3(0.1, 3.0, 0.14), Vector3(d * 0.7, 1.9, -5.12), c.m.boiserie, Vector3.ZERO, 0.0)
	c._boite(b, Vector3(2.9, 0.1, 0.14), Vector3(0, 1.9, -5.12), c.m.boiserie, Vector3(0, 0, 0), 0.0)
