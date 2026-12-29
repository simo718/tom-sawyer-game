@tool
extends Node3D
## Construit la cour de tante Polly : maison, palissades, arbres, rue, voisins,
## collines au loin, ciel peint.
##
## Tout est fait de formes simples pour l'instant (on les remplacera par de vrais
## modèles 3D). Les couleurs et les proportions viennent des captures de l'épisode 1 :
## references/lieux/maison-tante-polly et references/lieux/rue-principale.
##
## Le script est en mode « outil » (@tool) : la cour est visible dans l'éditeur Godot.

const SHADER_CIEL := preload("res://shaders/ciel.gdshader")
const SHADER_FEUILLAGE := preload("res://shaders/feuillage.gdshader")
## Textures d'aquarelle (CC0, Jonas Voland / Voxel Core Lab) : seulement leurs variations de peinture.
const TEX_TERRE := preload("res://textures/aquarelle_terre.png")
const TEX_HERBE := preload("res://textures/aquarelle_herbe.png")
const TEX_PIERRE := preload("res://textures/aquarelle_pierre.png")
const TEX_PIERRES := preload("res://textures/pierres.png")  # pierres du quai et écorce : outils/dessiner_matieres.py
const TEX_FEUILLAGE := preload("res://textures/feuillage.png")
const TEX_ECORCE := preload("res://textures/ecorce.png")

## Paquets de feuilles dessinés par outils/dessiner_feuilles.py.
const TEX_FEUILLES_FORME := preload("res://textures/feuilles_forme.png")
const TEX_FEUILLES_ENCRE := preload("res://textures/feuilles_encre.png")

# --- Palette relevée sur les captures ---
const C_MUR_POLLY := Color(0.73, 0.68, 0.51)     # planches gris-olive (couleur mesurée sur l'image, 07/12/2026)
const C_VOLET_POLLY := Color(0.57, 0.54, 0.30)   # volets olive-brun (couleur mesurée sur l'image, 07/12/2026)
const C_TOIT_POLLY := Color(0.66, 0.52, 0.39)    # bardeaux brun clair (image de gameplay)
const C_BORDURE_POLLY := Color(0.64, 0.57, 0.42) # planches d'angle et rives : beige foncé, pas blanc
const C_BOISERIE := Color(0.95, 0.94, 0.88)      # colonnes, cadres, palissade blanche
const C_TOIT := Color(0.58, 0.45, 0.35)          # bardeaux bruns
const C_VITRE := Color(0.35, 0.43, 0.49)         # vitres gris-bleu sombre (mesuré sur l'image, 22/12/2026)
const C_PORTE := Color(0.56, 0.32, 0.22)
const C_BRIQUE := Color(0.66, 0.34, 0.26)
const C_FONDATION := Color(0.55, 0.42, 0.34)
const C_PLANCHER := Color(0.64, 0.57, 0.52)
const C_HERBE := Color(0.56, 0.66, 0.31)         # herbe d'été, vert-jaune (mesuré sur l'image, 22/12/2026)
const C_TERRE := Color(0.87, 0.72, 0.49)         # chemin de terre sableux (image de gameplay)
const C_TRONC := Color(0.46, 0.36, 0.26)         # troncs brun sombre (mesuré sur l'image, 22/12/2026)
const C_FEUILLAGE := Color(0.35, 0.57, 0.30)
const C_REFLET_FEUILLE := Color(0.74, 0.84, 0.44)
const OMBRE_CHAUDE := Color(0.79, 0.73, 0.73)    # ombre des bois : brun doux (celle du shader est lavande)
const C_PLANCHES := Color(0.74, 0.68, 0.60)      # haute palissade en planches

const SHADER_PEINTURE_FRAICHE := preload("res://shaders/peinture_fraiche.gdshader")
const SHADER_EAU := preload("res://shaders/eau.gdshader")

## Le chemin qui longe le jardin de Polly et descend jusqu'au fleuve (image de gameplay).
const X_CHEMIN := 14.8
const LARGEUR_CHEMIN := 3.9
## La rive du Mississippi (z) : au-delà, c'est l'eau.
const Z_RIVE := -29.0
## L'anse au bout du chemin (22/12/2026) : l'eau y avance de ANSE mètres vers nous, pour que le fleuve paraisse aussi
## large que sur l'image. Ailleurs (jardin, quai, cabane) la rive reste à Z_RIVE. Même formule dans eau.gdshader.
const ANSE := 14.5
const ANSE_X0 := 12.7
const ANSE_X1 := 29.0

## Où commence l'eau (z) à l'abscisse x.
static func rive(x: float) -> float:
	return Z_RIVE + ANSE * smoothstep(ANSE_X0, ANSE_X0 + 2.3, x) * (1.0 - smoothstep(21.5, ANSE_X1, x))


## Hauteur du grand mur de planches à repeindre (animé, ép. 2).
const HAUT_CLOTURE := 2.4

## La palissade est du jardin (le long du chemin).
const X_PALISSADE_EST := 12.5
## Coin avant de la palissade est (au bord de la rue) : plus à gauche que X_PALISSADE_EST.
const X_COIN_PALISSADE := 9.6


## Abscisse de la palissade est à la profondeur z (droite au fond, en biais devant le portillon).
func x_palissade(z: float) -> float:
	if z <= -1.6:
		return X_PALISSADE_EST
	return lerpf(X_PALISSADE_EST, X_COIN_PALISSADE, clampf((z + 1.6) / 9.8, 0.0, 1.0))

## Les 10 morceaux de palissade à repeindre (quête « Repeindre la clôture »).
## Chaque entrée : {centre: Vector3, noeuds: Array, peinte: bool}
var sections_a_peindre: Array[Dictionary] = []
## Où sont les arbres (pour la carte du parchemin).
var positions_arbres: Array[Vector3] = []

var m := {}  # matériaux
var _sans_contour := {}
## Groupes qu'on ne fusionne pas (ils changent pendant le jeu ou bougent).
const _NON_FUSIONNES := ["ClotureAPeindre", "Bateau", "Nuages"]


## Mode Vitesse (menu de pause, ou --leger) : l'ancien rendu (coupures à distance, ombres sur 32 m, lissage FXAA),
## pour une machine trop lente. Par défaut (Qualité), tout est poussé au maximum (29/12/2026, l'auteur : la beauté d'abord).
var leger := Reglages.vitesse()


func _ready() -> void:
	_construire()
	if not Engine.is_editor_hint():
		_qualite_max()


## Réglages d'image au maximum. Ils attendent deux images : jeu.gd règle d'abord les siens.
func _qualite_max() -> void:
	RenderingServer.global_shader_parameter_set("epaisseur_trait_ecran", 1.0)
	if leger:
		_qualite_normale()
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var vue := get_viewport()
	# Bords lissés : 4 échantillons par pixel, et une image calculée en 1,5 fois plus grand puis réduite.
	vue.msaa_3d = Viewport.MSAA_4X
	vue.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED  # le FXAA floutait l'image
	vue.use_debanding = true
	if not args.has("echelle-3d") and not args.has("echelle-auto"):
		vue.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vue.scaling_3d_scale = SURECHANTILLONNAGE
		# Le trait d'encre à l'écran garde la même épaisseur sur l'image finale.
		RenderingServer.global_shader_parameter_set("epaisseur_trait_ecran", SURECHANTILLONNAGE)
	# Les modèles gardent tous leurs triangles, même au loin.
	if not args.has("lod"):
		vue.mesh_lod_threshold = 0.0
	if not args.has("carte-ombre"):
		RenderingServer.directional_shadow_atlas_set_size(8192, true)
	if not args.has("filtre-ombre"):
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)


const SURECHANTILLONNAGE := 1.5


## Mode Vitesse : remet les réglages du projet. Utile quand on recharge le jeu depuis le mode Qualité,
## car ces réglages-là survivent au rechargement de la scène.
func _qualite_normale() -> void:
	var vue := get_viewport()
	vue.msaa_3d = Viewport.MSAA_DISABLED
	vue.use_debanding = false
	vue.scaling_3d_scale = 1.0
	RenderingServer.directional_shadow_atlas_set_size(
		ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))


func _construire() -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	positions_arbres.clear()
	sections_a_peindre.clear()
	_preparer_materiaux()
	_environnement()
	_sol()
	_maison_polly()
	_cour_de_polly()
	_grange_de_la_cour()
	_palissades()
	_potager()
	_vegetation()
	_touffes_herbe()
	_details_chemin()
	_voisinage()
	Village.construire(self)
	_fleuve()
	_lointain()
	# Optimisation : chaque groupe (maison, palissades, arbre...) est fusionné par matériau.
	for c in get_children():
		if c is Node3D and not c.name in _NON_FUSIONNES:
			Fusion.fusionner(c)
	if not Engine.is_editor_hint():
		if ModelePersonnage.ombres_reelles():
			RenderingServer.global_shader_parameter_set("ombre_active", 0.0)
			_sans_ombre_projetee()
			_limiter_vegetation()
			if leger:
				_separer_traits()
		else:
			_ombres_portees()


## Les herbes des lieux éloignés ne sont pas dessinées ; les lisières et les prairies ne projettent pas d'ombre.
## Trait d'encre gonflé des lieux éloignés du départ : dessiné par un objet à part, qui disparaît au loin (3 ms gagnées sur
## la carte graphique, 23/12/2026). De près rien ne change ; au-delà de 32 m le trait à l'écran suffit.
const PORTEE_TRAIT := 32.0

func _separer_traits() -> void:
	var sans_trait := {}
	for g: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if get_node_or_null("Bateau") != null and get_node("Bateau").is_ancestor_of(g):
			continue  # il se voit de loin et garde son trait
		var mat := g.material_override as ShaderMaterial
		if mat == null or mat.next_pass == null or not g.is_visible_in_tree() or g.get_child_count() > 0:
			continue
		var boite := g.global_transform * g.get_aabb()
		if boite.size.length() > 45.0 or Vector2(boite.get_center().x - 12.0, boite.get_center().z).length() < 24.0:
			continue
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or g.owner != null:
			continue
		if not sans_trait.has(mat):
			sans_trait[mat] = mat.duplicate()
			sans_trait[mat].next_pass = null
		var ligne := MeshInstance3D.new()
		ligne.mesh = g.mesh
		ligne.material_override = mat.next_pass
		ligne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ligne.visibility_range_end = minf(PORTEE_TRAIT + boite.size.length() * 0.3, g.visibility_range_end if g.visibility_range_end > 0.0 else 1000.0)
		g.material_override = sans_trait[mat]
		g.add_child(ligne)


func _limiter_vegetation() -> void:
	# Au maximum, plus rien ne disparaît au loin ; les petites pièces gardent leur ombre.
	if not leger:
		for c in get_children():
			if c.is_in_group("prairies") or c.is_in_group("lisieres"):
				for g: GeometryInstance3D in c.find_children("*", "GeometryInstance3D", true, false):
					g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
			if g.material_override != null and g.material_override.has_meta("sans_ombre"):
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	# Petits bois des fenêtres, balustres, lames de volets : moins d'un pixel à 50 m. Clôtures des jardins : 80 m.
	var petites := [m.feuilles_bas, m.fleur_rouge, m.fleur_jaune, m.fleur_rose, m.fleur_blanche, m.fleur_bleue, m.mousse_espagnole, m.terre_potager]
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if g.material_override != null and g.material_override.has_meta("piece_fine"):
			g.visibility_range_end = 50.0
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif g.material_override in petites:   # massifs, plantes grimpantes, pots, mousse des chênes
			g.visibility_range_end = 48.0
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif g.material_override != null and g.material_override.has_meta("sans_ombre"):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif String(g.get_parent().name).begins_with("Jardin_"):
			g.visibility_range_end = 80.0
	for c in get_children():
		if not (c.is_in_group("prairies") or c.is_in_group("lisieres")):
			continue
		for g: GeometryInstance3D in c.find_children("*", "GeometryInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if c.is_in_group("prairies"):
				g.visibility_range_end = 38.0


## Vraies ombres : le sol, le lointain, le ciel, l'eau, l'herbe et les petits détails ne projettent rien
## (ils cachaient le soleil ou coûtaient cher pour une ombre invisible).
const _SANS_OMBRE := ["Sol", "Lointain", "Nuages", "Fleuve", "Bateau", "Touffes", "DetailsChemin", "Colline", "CollineThatcher", "CollineEcole"]

func _sans_ombre_projetee() -> void:
	for c in get_children():
		if String(c.name) in _SANS_OMBRE:
			for g in c.find_children("*", "GeometryInstance3D", true, false):
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if c is GeometryInstance3D:
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Les paquets de feuilles (cartes tournées vers la caméra) faussaient la carte d'ombres du soleil
	# (tout le décor passait à l'ombre) : ils ne projettent rien. L'ombre des feuillages vient d'un nuage
	# de boules invisibles (m.ombre_feuillage), qui laisse passer des taches de soleil.
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var mat: Material = g.material_override
		if mat == m.ombre_feuillage:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if g.get_parent().position in ARBRES_SANS_OMBRE:
				g.visible = false
		elif mat == m.tronc and g.get_parent().position in ARBRES_SANS_OMBRE:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mat == m.coeur_arbre or mat == m.coeur_soleil or (mat is ShaderMaterial and mat.shader == SHADER_FEUILLAGE):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF



## Tout ce qui dépasse du sol projette une ombre (sauf le sol et le lointain).
func _ombres_portees() -> void:
	var sources: Array[MeshInstance3D] = []
	for c in get_children():
		# Les palissades sont trop fines : elles se feraient de l'ombre à elles-mêmes (et virent au violet).
		if String(c.name) in ["Sol", "Lointain", "Nuages", "Fleuve", "Bateau", "Palissades", "PalissadesVoisins", "ClotureAPeindre", "Touffes"] 				or not c is Node3D:
			continue
		for f in c.get_children():
			if f is MeshInstance3D:
				sources.append(f)
	var ombres := OmbresPeintes.new()
	ombres.name = "OmbresPeintes"
	ombres.centre = Vector3(4, 0, -2)  # couvre la cour, la rue et le chemin jusqu'au fleuve
	add_child(ombres)
	ombres.preparer(sources)


func _preparer_materiaux() -> void:
	# Planches gris-beige chaud ; les deux faces visibles restent éclairées (image de gameplay),
	# l'ombre est un brun-gris doux plutôt qu'un lavande froid.
	m.mur_polly = Materiaux.decor(C_MUR_POLLY, {motif = 1, pas_motif = 0.2, force_motif = 0.38, seuil = -0.45,
		douceur = 0.15, teinte_ombre = Color(0.80, 0.77, 0.80)})
	m.volet_polly = Materiaux.decor(C_VOLET_POLLY, {motif = 1, pas_motif = 0.08, force_motif = 0.35})
	m.toit_polly = Materiaux.decor(C_TOIT_POLLY, {force_pinceau = 0.12, taille_pinceau = 0.8, motif = 1, pas_motif = 0.18,
		force_motif = 0.35, motif_partout = true, teinte_ombre = Color(0.86, 0.80, 0.76)})
	m.bordure_polly = Materiaux.decor(C_BORDURE_POLLY, {force_pinceau = 0.08})
	m.boiserie = Materiaux.decor(C_BOISERIE, {force_pinceau = 0.05, force_ombre_portee = 0.45,
		teinte_ombre = Color(0.83, 0.81, 0.84)})
	m.toit = Materiaux.decor(C_TOIT, {force_pinceau = 0.12, taille_pinceau = 0.8, motif = 1, pas_motif = 0.22,
		force_motif = 0.4, motif_partout = true})
	m.cadre_polly = Materiaux.decor(Color(0.70, 0.66, 0.50), {force_pinceau = 0.05, teinte_ombre = Color(0.78, 0.76, 0.80)})
	m.vitre = Materiaux.decor(C_VITRE, {ligne = 0.0, force_pinceau = 0.15})
	m.porte = Materiaux.decor(C_PORTE, {motif = 2, pas_motif = 0.2, teinte_ombre = OMBRE_CHAUDE})
	m.brique = Materiaux.decor(C_BRIQUE, {motif = 1, pas_motif = 0.13, force_motif = 0.4, teinte_ombre = OMBRE_CHAUDE})
	m.fondation = Materiaux.decor(C_FONDATION, {force_pinceau = 0.15, teinte_ombre = OMBRE_CHAUDE})
	m.plancher = Materiaux.decor(C_PLANCHER, {motif = 2, pas_motif = 0.18, teinte_ombre = OMBRE_CHAUDE})
	m.herbe = Materiaux.decor(C_HERBE, {ligne = 0.0, force_pinceau = 0.08, taille_pinceau = 1.6,
		couleur_reflet = Color(0.68, 0.76, 0.40), force_reflet = 0.12, force_taches = 0.08,
		teinte_ombre = Color(0.52, 0.58, 0.60), pelouse = 1.0,
		peinture = TEX_HERBE, force_peinture = 0.8, echelle_peinture = 7.0})
	# Ombre chaude (brun doré) sur le sable, comme sur l'image de gameplay.
	m.terre = Materiaux.decor(C_TERRE, {ligne = 0.0, force_pinceau = 0.05, taille_pinceau = 0.6, force_taches = 0.06,
		teinte_ombre = Color(0.56, 0.56, 0.64), peinture = TEX_TERRE, force_peinture = 0.45, echelle_peinture = 3.5})
	# Écorce (image de gameplay) : brun-gris, longues stries sombres, lavis de peinture, ombre bleutée.
	m.tronc = Materiaux.decor(C_TRONC, {force_pinceau = 0.12, taille_pinceau = 0.35, motif = 3, matiere = TEX_ECORCE,
		force_motif = 0.62, peinture = TEX_PIERRE, force_peinture = 0.45, echelle_peinture = 1.2,
		couleur_reflet = Color(0.62, 0.48, 0.33), force_reflet = 0.08, douceur = 0.02,
		teinte_ombre = Color(0.62, 0.57, 0.60), assombrir_pied = 0.18, ligne = 0.032})
	# Bois, église, école : écorce plus chaude, avec de larges plaques de soleil.
	m.tronc_soleil = Materiaux.decor(Color(0.57, 0.45, 0.32), {force_pinceau = 0.14, taille_pinceau = 0.35, motif = 3, matiere = TEX_ECORCE,
		force_motif = 0.62, peinture = TEX_PIERRE, force_peinture = 0.45, echelle_peinture = 1.2, couleur_reflet = Color(0.80, 0.64, 0.42), force_reflet = 0.30, douceur = 0.02,
		teinte_ombre = Color(0.62, 0.57, 0.58), assombrir_pied = 0.15, ligne = 0.032})
	# Les bois de Huck : écorce gris-violet des planches de l'épisode 6.
	m.tronc_bois = Materiaux.decor(Color(0.61, 0.54, 0.48), {force_pinceau = 0.14, taille_pinceau = 0.35, motif = 3, matiere = TEX_ECORCE,
		force_motif = 0.62, peinture = TEX_PIERRE, force_peinture = 0.45, echelle_peinture = 1.2, couleur_reflet = Color(0.80, 0.72, 0.60), force_reflet = 0.30, douceur = 0.02,
		teinte_ombre = Color(0.68, 0.63, 0.69), assombrir_pied = 0.15, ligne = 0.032})
	# Le chemin du fleuve : même terre, mais l'herbe en grignote les bords.
	m.terre_chemin = Materiaux.decor(C_TERRE, {ligne = 0.0, force_pinceau = 0.05, taille_pinceau = 0.6, force_taches = 0.06,
		teinte_ombre = Color(0.56, 0.56, 0.64), peinture = TEX_TERRE, force_peinture = 0.45, echelle_peinture = 3.5,
		bord_demi_largeur = LARGEUR_CHEMIN * 0.5 + 0.35, bord_centre = X_CHEMIN, couleur_bord = C_HERBE})
	m.terre_ruban = Materiaux.decor(C_TERRE, {ligne = 0.0, force_pinceau = 0.05, taille_pinceau = 0.6, force_taches = 0.06,
		teinte_ombre = Color(0.56, 0.56, 0.64), peinture = TEX_TERRE, force_peinture = 0.45, echelle_peinture = 3.5,
		bord_demi_largeur = 1.0, bord_uv = true, couleur_bord = C_HERBE})
	m.feuillage = Materiaux.decor(C_FEUILLAGE, {relief = 0.6, frequence_relief = 1.4,
		ombre_irreguliere = 0.8, douceur = 0.05, couleur_reflet = C_REFLET_FEUILLE, force_reflet = 0.6,
		seuil = -0.25, teinte_ombre = Color(0.70, 0.80, 0.72), force_pinceau = 0.18, taille_pinceau = 0.5,
		force_taches = 0.22, ligne = 0.014})
	m.planches = Materiaux.decor(C_PLANCHES, {motif = 2, pas_motif = 0.3, force_motif = 0.4, teinte_ombre = OMBRE_CHAUDE})
	# Palissade pas encore repeinte : bois gris délavé.
	m.bois_brut = Materiaux.decor(Color(0.68, 0.57, 0.44), {motif = 2, pas_motif = 0.09, force_motif = 0.35, force_pinceau = 0.14})
	# La clôture à repeindre est toujours à l'ombre, côté rue : vieux bois gris-beige (série), pas lavande.
	m.bois_cloture = Materiaux.decor(Color8(196, 182, 140), {motif = 2, pas_motif = 0.25, phase_motif = 0.1, force_motif = 0.6, usure = 1.0, force_pinceau = 0.28, taille_pinceau = 0.5,
		seuil = -0.45, teinte_ombre = Color(0.84, 0.82, 0.80), ligne = 0.014})
	m.blanc_cloture = Materiaux.decor(Color8(214, 222, 220), {motif = 2, pas_motif = 0.25, phase_motif = 0.1, force_motif = 0.22, force_pinceau = 0.07, force_taches = 0.04, seuil = -0.45,
		teinte_ombre = Color(0.88, 0.90, 0.93), ligne = 0.014, assombrir_pied = 0.1})
	m.tige_verte = Materiaux.decor(Color(0.40, 0.55, 0.25), {ligne = 0.0})
	m.terre_potager = Materiaux.decor(Color(0.47, 0.34, 0.27), {ligne = 0.0, force_pinceau = 0.14, taille_pinceau = 0.4, force_taches = 0.2})
	m.plant = Materiaux.decor(Color(0.36, 0.60, 0.28), {relief = 0.4, frequence_relief = 4.0, couleur_reflet = C_REFLET_FEUILLE,
		force_reflet = 0.5, ombre_irreguliere = 0.5, ligne = 0.01})
	m.tomate = Materiaux.decor(Color(0.86, 0.24, 0.16), {ligne = 0.008})
	m.tuteur = Materiaux.decor(Color(0.55, 0.42, 0.30), {ligne = 0.0})
	m.tuteur_clair = Materiaux.decor(Color(0.78, 0.62, 0.38), {ligne = 0.012})
	m.pierres = Materiaux.decor(Color(0.67, 0.62, 0.53), {ligne = 0.0, force_pinceau = 0.08, motif = 5, matiere = TEX_PIERRES, pas_motif = 3.6, force_motif = 0.9,
		teinte_ombre = Color(0.64, 0.61, 0.66), assombrir_pied = 0.0})
	m.sable = Materiaux.decor(Color(0.90, 0.82, 0.62), {ligne = 0.0, force_pinceau = 0.1, taille_pinceau = 0.8, force_taches = 0.1})
	# Végétation dessinée (cartes tournées vers la caméra, voir shaders/feuillage.gdshader).
	m.feuilles = _mat_feuillage(0, {couleur_lumiere = Color(0.38, 0.57, 0.23), couleur_ombre = Color(0.12, 0.27, 0.14),
		couleur_reflet = Color(0.64, 0.75, 0.33)})
	# Ombre des feuillages (vraies ombres) : invisible, seulement projetée.
	m.ombre_feuillage = Materiaux.decor(Color.BLACK, {ligne = 0.0})
	# Bois, rue, quai : feuillage plus ensoleillé. La cour de Polly garde ses verts.
	m.feuilles_soleil = _mat_feuillage(0, {couleur_lumiere = Color(0.49, 0.64, 0.26), couleur_ombre = Color(0.20, 0.37, 0.17),
		couleur_reflet = Color(0.76, 0.79, 0.36)})
	m.feuilles_buisson = _mat_feuillage(0, {couleur_lumiere = Color(0.38, 0.56, 0.23),
		couleur_ombre = Color(0.17, 0.32, 0.16), couleur_reflet = Color(0.56, 0.69, 0.30), rangee_feuilles = 1})
	m.herbe_haute = _mat_feuillage(1, {couleur_lumiere = Color(0.52, 0.64, 0.28),
		couleur_ombre = Color(0.24, 0.35, 0.17), couleur_reflet = Color(0.74, 0.80, 0.42),
		couleur_trait = Color(0.28, 0.38, 0.17), elancement = 0.75})
	# Herbe des prés autour des lieux : plus claire, sinon les touffes faisaient des taches brunes sur la pelouse.
	m.herbe_pre = _mat_feuillage(1, {couleur_lumiere = Color(0.55, 0.68, 0.29), couleur_ombre = Color(0.40, 0.55, 0.25),
		couleur_reflet = Color(0.74, 0.82, 0.42), couleur_trait = Color(0.40, 0.54, 0.24), elancement = 0.7})
	m.fleur_jaune = _mat_feuillage(2, {couleur_lumiere = Color(0.99, 0.84, 0.22), couleur_coeur = Color(0.85, 0.50, 0.12),
		couleur_trait = Color(0.45, 0.30, 0.10)})
	m.fleur_blanche = _mat_feuillage(2, {couleur_lumiere = Color(0.98, 0.97, 0.93), couleur_trait = Color(0.40, 0.40, 0.45)})
	m.feuilles_bas = _mat_feuillage(0, {couleur_lumiere = Color(0.37, 0.54, 0.22), couleur_ombre = Color(0.13, 0.27, 0.15),
		couleur_reflet = Color(0.70, 0.84, 0.40), trait_fin_distance = 30.0, rangee_feuilles = 2})
	m.feuilles_potager = _mat_feuillage(0, {couleur_lumiere = Color(0.45, 0.70, 0.28), couleur_ombre = Color(0.20, 0.42, 0.25),
		trait_fin_distance = 25.0, rangee_feuilles = 2})
	m.fleur_rouge = _mat_feuillage(2, {couleur_lumiere = Color(0.86, 0.22, 0.20), couleur_coeur = Color(0.95, 0.75, 0.25),
		couleur_trait = Color(0.40, 0.10, 0.08)})
	m.fleur_bleue = _mat_feuillage(2, {couleur_lumiere = Color(0.50, 0.60, 0.90), couleur_coeur = Color(0.95, 0.88, 0.45), couleur_trait = Color(0.22, 0.26, 0.48)})
	m.terre_potager = Materiaux.decor(Color(0.45, 0.32, 0.22), {ligne = 0.0, force_pinceau = 0.25, taille_pinceau = 0.3, force_taches = 0.25, teinte_ombre = OMBRE_CHAUDE})
	m.feuilles_saule = _mat_feuillage(0, {couleur_lumiere = Color(0.55, 0.69, 0.30), couleur_ombre = Color(0.25, 0.42, 0.20), couleur_reflet = Color(0.79, 0.83, 0.42)})
	m.mousse_espagnole = Materiaux.decor(Color(0.60, 0.65, 0.52), {ligne = 0.0, force_pinceau = 0.3, taille_pinceau = 0.2, assombrir_pied = 0.0, seuil = -0.4})
	m.fleur_rose = _mat_feuillage(2, {couleur_lumiere = Color(0.93, 0.48, 0.50), couleur_trait = Color(0.45, 0.18, 0.20)})
	# Le coeur sombre des arbres : bouche les trous entre les paquets et porte l'ombre au sol.
	m.coeur_arbre = Materiaux.decor(Color(0.15, 0.30, 0.15), {ligne = 0.0, motif = 6, matiere = TEX_FEUILLAGE, pas_motif = 2.4, force_motif = 0.45, relief = 0.6, frequence_relief = 1.4,
		teinte_ombre = Color(0.70, 0.80, 0.74), force_pinceau = 0.12, taille_pinceau = 0.5})
	m.coeur_soleil = Materiaux.decor(Color(0.24, 0.41, 0.18), {ligne = 0.0, motif = 6, matiere = TEX_FEUILLAGE, pas_motif = 2.4, force_motif = 0.45, relief = 0.6, frequence_relief = 1.4,
		teinte_ombre = Color(0.76, 0.84, 0.74), force_pinceau = 0.12, taille_pinceau = 0.5})
	m.haie = Materiaux.decor(Color(0.28, 0.46, 0.25), {ligne = 0.012, seuil = -0.3, teinte_ombre = Color(0.74, 0.80, 0.76), force_pinceau = 0.28, taille_pinceau = 0.35, force_taches = 0.25})
	m.haie_dessus = Materiaux.decor(Color(0.55, 0.66, 0.29), {ligne = 0.0, seuil = -0.3, teinte_ombre = Color(0.70, 0.78, 0.72), force_pinceau = 0.25, taille_pinceau = 0.3, force_taches = 0.2})
	m.touffe = Materiaux.decor(Color(0.47, 0.70, 0.31), {ligne = 0.0, couleur_reflet = Color(0.70, 0.84, 0.42), force_reflet = 0.5, seuil = -0.9, force_pinceau = 0.1})


# --------------------------------------------------------------------------
# Ciel et lumière
# --------------------------------------------------------------------------

## Ciel peint par Gemini (02/12/2026). `--ciel-calcule` revient à l'ancien ciel + cartes de nuages.
const IMAGE_CIEL := "res://textures/ciel_boucle.jpg"

func ciel_peint() -> bool:
	return ResourceLoader.exists(IMAGE_CIEL) and not "--ciel-calcule" in OS.get_cmdline_user_args()


func _environnement() -> void:
	var ciel_mat := ShaderMaterial.new()
	ciel_mat.shader = SHADER_CIEL
	if ciel_peint():
		ciel_mat.set_shader_parameter("utiliser_image", true)
		ciel_mat.set_shader_parameter("image_ciel", load(IMAGE_CIEL))
	var ciel := Sky.new()
	ciel.sky_material = ciel_mat
	ciel.radiance_size = Sky.RADIANCE_SIZE_32
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ciel
	# Lumière ambiante noire : les shaders calculent eux-mêmes leurs couleurs (ombre_reelle.gdshaderinc).
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# (Saturation 1,08 retirée le 22/12/2026 : le jeu était plus criard que l'image, surtout le ciel et les verts.)
	var we := WorldEnvironment.new()
	we.name = "Environnement"
	we.environment = env
	add_child(we)
	# Le soleil : il ne colore rien lui-même, il dit seulement où tombent les ombres.
	var soleil := DirectionalLight3D.new()
	soleil.name = "Soleil"
	var dir: Vector3 = ProjectSettings.get_setting("shader_globals/direction_soleil")["value"]
	soleil.basis = Basis.looking_at(-dir.normalized(), Vector3.UP)
	soleil.shadow_enabled = ModelePersonnage.ombres_reelles() and not Engine.is_editor_hint()
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 32.0
	soleil.directional_shadow_split_1 = 0.2
	soleil.shadow_blur = 0.6
	if not leger:
		# Quatre tranches : très fines près de Tom, et des ombres jusqu'à 90 m.
		soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		soleil.directional_shadow_max_distance = 90.0
		soleil.directional_shadow_split_1 = 0.09
		soleil.directional_shadow_split_2 = 0.2
		soleil.directional_shadow_split_3 = 0.45
		soleil.directional_shadow_blend_splits = true
		soleil.shadow_blur = 1.2
	add_child(soleil)


# --------------------------------------------------------------------------
# Sol, rue, chemin
# --------------------------------------------------------------------------

func _sol() -> void:
	var sol := _groupe("Sol", Vector3.ZERO)
	_plan(sol, Vector2(260, 260), Vector3.ZERO, m.herbe)
	_collision(sol, Vector3(260, 1, 260), Vector3(0, -0.5, 0))
	# La rue en terre devant la maison.
	# (Plus étroite que le ruban peint de Village._bords_de_rue : sinon ses bords droits dépassent en triangles.)
	_plan(sol, Vector2(260, 5.6), Vector3(0, 0.02, 13), m.terre)
	# Le chemin de terre qui longe le jardin et descend jusqu'au fleuve.
	var long_chemin := 13.0 - Z_RIVE + 2.0
	_plan(sol, Vector2(LARGEUR_CHEMIN + 1.6, long_chemin), Vector3(X_CHEMIN, 0.018, 13.0 - long_chemin * 0.5), m.terre_chemin)


# --------------------------------------------------------------------------
# La maison de Tom et de tante Polly, d'après l'animé (29/12/2026, demande de l'auteur ; docs/11-index-episodes.md) :
# maison blanche à étage en T, volets brun-rouge, petit porche devant, et derrière : porche de cuisine, remise,
# annexe basse à terrasse et escalier extérieur qui monte au balcon.
# Repère local : façade vers +z sur le plan z = 0, corps en z < 0, x vers la droite vu de face.
# --------------------------------------------------------------------------

const MAISON_CENTRE := Vector3(4.2, 0, -9.0)
const MAISON_ROT := 0.0
## Milieu des marches du porche (x local).
const PERRON_X := 0.25
## Volumes pleins (repère local) : [coin bas, coin haut]. Ils arrêtent Tom et servent à dégager une ancienne partie.
const VOLUMES_MAISON := [
	[Vector3(-3.8, 0, -5.4), Vector3(3.8, 5.9, 0)],          # bloc avant
	[Vector3(-1.4, 0, -11.9), Vector3(3.65, 5.9, -5.4)],     # aile
	[Vector3(0.2, 0, -14.3), Vector3(3.65, 2.95, -11.9)],    # annexe : on marche dessus
	[Vector3(-3.5, 0, -8.0), Vector3(-1.4, 3.4, -5.4)],      # pièce fermée au bout du porche de cuisine
	[Vector3(-6.0, 0, -6.6), Vector3(-4.3, 2.2, -4.9)],      # remise
	[Vector3(-3.8, 5.9, -3.9), Vector3(3.8, 7.5, -1.5)],     # toits (pour la caméra)
	[Vector3(-0.1, 5.9, -11.9), Vector3(2.35, 7.4, 0)],
]
## Le portillon du jardin, sur la palissade le long du chemin (z du monde).
const Z_PORTILLON := -2.4


## Position (monde) du pied des marches du porche.
func pied_perron() -> Vector3:
	return MAISON_CENTRE + Basis(Vector3.UP, deg_to_rad(MAISON_ROT)) * Vector3(PERRON_X, 0, 3.0)


## Vrai si ce point du monde est dans un mur de la maison (partie enregistrée avant le 29/12/2026).
func dans_la_maison(p: Vector3) -> bool:
	var l := Basis(Vector3.UP, deg_to_rad(MAISON_ROT)).inverse() * (p - MAISON_CENTRE)
	for v: Array in VOLUMES_MAISON:
		var bas: Vector3 = v[0]
		var haut: Vector3 = v[1]
		if l.x > bas.x and l.x < haut.x and l.z > bas.z and l.z < haut.z and l.y > bas.y - 1.0 and l.y < haut.y - 0.1:
			return true
	return false


const MODELE_MAISON := "res://modeles/rue/maison_polly.glb"

## La maison modelée dans Blender (outils/blender/devanture.py, maison_polly) ; les collisions restent ici.
func _maison_polly() -> void:
	var g := _groupe("MaisonPolly", MAISON_CENTRE, MAISON_ROT)
	if ResourceLoader.exists(MODELE_MAISON):
		Village._poser_modele(self, g, MODELE_MAISON, _palette_maison_tom())
	else:
		push_warning("Modèle absent : " + MODELE_MAISON)
	for v: Array in VOLUMES_MAISON:
		_mur(g, v[0], v[1])
	# Porche de la façade : plancher et marches (pente invisible), poteaux, garde-corps.
	_mur(g, Vector3(-1.2, 0, 0), Vector3(3.7, 0.5, 1.8))
	Abords.perron(self, g, PERRON_X, 1.8, 1.8, 2.7, 1.6, 0.5)
	for x: float in [-1.1, 3.6]:
		_mur(g, Vector3(x - 0.1, 0.5, 1.6), Vector3(x + 0.1, 3.05, 1.8))
	_mur(g, Vector3(-1.2, 0.5, 1.64), Vector3(-0.55, 1.4, 1.76))
	_mur(g, Vector3(1.05, 0.5, 1.64), Vector3(3.7, 1.4, 1.76))
	_mur(g, Vector3(-1.2, 0.5, 0), Vector3(-1.08, 1.4, 1.7))
	_mur(g, Vector3(3.58, 0.5, 0), Vector3(3.7, 1.4, 1.7))
	# Porche de cuisine : plancher, rampe de planches, poteau.
	_mur(g, Vector3(-3.5, 0, -11.9), Vector3(-1.4, 0.3, -8.0))
	Abords.perron(self, g, -2.45, 11.9, 11.9, 12.8, 2.1, 0.3, 0.0, -1.0)
	# Le plancher est bas (30 cm) : une petite pente invisible laisse Tom y monter aussi par le côté.
	_coin(g, [Vector3(-3.5, 0.3, -8.0), Vector3(-3.5, 0.3, -11.9), Vector3(-3.5, 0, -8.0), Vector3(-3.5, 0, -12.8), Vector3(-4.1, 0, -8.0), Vector3(-4.1, 0, -11.9)])
	_mur(g, Vector3(-3.5, 0.3, -11.9), Vector3(-3.3, 3.15, -11.7))
	# Escalier extérieur : une pente invisible sous les marches, ses deux rampes, puis la balustrade de la terrasse.
	var bas := Vector3(-3.1, 0, -13.75)
	var haut := Vector3(0.2, 2.97, -13.75)
	var a := atan2(haut.y - bas.y, haut.x - bas.x)
	var nor := Vector3(-sin(a), cos(a), 0)
	var long := bas.distance_to(haut)
	# D'un seul tenant avec un petit palier qui dépasse la terrasse de 2 cm : au ras du bord, Tom restait accroché.
	var pente: Array[Vector3] = []
	for q: Vector2 in [Vector2(-3.1, 0), Vector2(0.2, 2.97), Vector2(0.6, 2.97), Vector2(0.6, 2.75), Vector2(-2.88, 0)]:
		pente.append_array([Vector3(q.x, q.y, -14.25), Vector3(q.x, q.y, -13.25)])
	_coin(g, pente)
	for z: float in [-0.54, 0.54]:
		_collision(g, Vector3(long, 0.8, 0.08), (bas + haut) * 0.5 + Vector3(0, 0, z) + nor * 0.4, Vector3(0, 0, rad_to_deg(a)))
	_mur(g, Vector3(0.2, 2.95, -14.33), Vector3(3.65, 3.85, -14.25))
	_mur(g, Vector3(3.57, 2.95, -14.3), Vector3(3.65, 3.85, -11.9))
	_mur(g, Vector3(0.2, 2.95, -13.25), Vector3(0.28, 3.85, -11.9))


## Boîte de collision donnée par ses deux coins.
func _mur(g: Node3D, a: Vector3, b: Vector3) -> void:
	_collision(g, b - a, (a + b) * 0.5)


## Forme de collision convexe donnée par ses sommets.
func _coin(g: Node3D, points: Array) -> void:
	var forme := ConvexPolygonShape3D.new()
	forme.points = PackedVector3Array(points)
	var c := CollisionShape3D.new()
	c.shape = forme
	g.add_child(c)


## Couleurs de la maison de Tom, mesurées par l'auditeur sur les images de jour de l'animé (docs/audits). La façade tourne
## le dos au soleil : « seuil » bas = elle reste claire. Ombre des murs gris-bleu, celle des bois brune.
func _palette_maison_tom() -> Dictionary:
	# (Mesurée à l'ombre : 172,180,205. Ici la façade est TOUJOURS à l'ombre : un peu plus claire, sinon la maison paraît lilas.)
	var blanc := Color(0.84, 0.865, 0.915)
	var chaud := Color(0.80, 0.77, 0.77)
	var brun := Color8(120, 66, 50)
	return {
		mur = Materiaux.decor(Color8(228, 233, 236), {motif = 1, pas_motif = 0.25, force_motif = 1.0, seuil = -0.45, douceur = 0.15,
			teinte_ombre = blanc, force_pinceau = 0.06, force_taches = 0.05, ligne = 0.016}),
		cadre = Materiaux.decor(Color(0.96, 0.97, 0.97), {seuil = -0.45, teinte_ombre = blanc, force_pinceau = 0.04, ligne = 0.018}),
		barreau = Materiaux.decor(Color(0.95, 0.96, 0.96), {seuil = -0.45, teinte_ombre = blanc, force_pinceau = 0.0, ligne = 0.0}),
		rideau = Materiaux.decor(Color(0.86, 0.84, 0.76), {seuil = -0.8, teinte_ombre = blanc, ligne = 0.0, force_pinceau = 0.08, taille_pinceau = 0.25}),
		fin = Materiaux.decor(Color(0.66, 0.50, 0.28), {seuil = -0.45, teinte_ombre = chaud, force_pinceau = 0.0, ligne = 0.0}),
		encadrement = Materiaux.decor(brun, {seuil = -0.45, teinte_ombre = chaud, force_pinceau = 0.08, ligne = 0.014}),
		volet = Materiaux.decor(brun, {seuil = -0.45, teinte_ombre = chaud, force_pinceau = 0.08, ligne = 0.014}),
		volet_fin = Materiaux.decor(brun.darkened(0.35), {seuil = -0.45, teinte_ombre = chaud, ligne = 0.0}),
		porte = Materiaux.decor(Color8(108, 52, 42), {seuil = -0.45, teinte_ombre = chaud, force_pinceau = 0.08, ligne = 0.014}),
		porte_jaune = Materiaux.decor(Color8(155, 64, 36), {seuil = -0.45, teinte_ombre = chaud, force_pinceau = 0.08, ligne = 0.014}),  # porte de la cuisine
		moulure = Materiaux.decor(Color(0.22, 0.12, 0.09), {seuil = -0.45, ligne = 0.0}),
		bois = Materiaux.decor(Color8(142, 78, 48), {seuil = -0.2, teinte_ombre = chaud, force_pinceau = 0.14, taille_pinceau = 0.4, ligne = 0.016}),
		vitre = Materiaux.decor(Color(0.24, 0.29, 0.36), {seuil = -0.6, teinte_ombre = Color(0.84, 0.87, 0.90), ligne = 0.0,
			force_pinceau = 0.2, taille_pinceau = 0.4, assombrir_pied = 0.0}),
		toit = Materiaux.decor(Color8(102, 62, 54), {motif = 7, pas_motif = 0.21, force_motif = 0.45, teinte_ombre = chaud,
			force_pinceau = 0.14, taille_pinceau = 0.8, ligne = 0.016}),
		toit_clair = Materiaux.decor(Color8(114, 72, 62), {motif = 7, pas_motif = 0.21, force_motif = 0.45, teinte_ombre = chaud,
			force_pinceau = 0.14, taille_pinceau = 0.8, ligne = 0.016}),
		socle = Materiaux.decor(Color(0.82, 0.85, 0.86), {seuil = -0.45, teinte_ombre = blanc, force_pinceau = 0.1}),
		plancher = Materiaux.decor(Color(0.60, 0.44, 0.30), {seuil = -0.2, teinte_ombre = chaud, force_pinceau = 0.12, ligne = 0.014}),
		brique = Materiaux.decor(Color8(158, 74, 54), {motif = 1, pas_motif = 0.11, force_motif = 0.3, teinte_ombre = chaud}),
		ferrure = Materiaux.decor(Color(0.24, 0.21, 0.20), {ligne = 0.0}),
	}


## Palette commune des maisons du village (Village.palette_maison part d'elle). Le pignon tourne le dos au soleil : « seuil » bas = il reste clair,
## et chaque matériau a sa teinte d'ombre (celle du shader est lavande : socle et vitres devenaient violets).
func _palette_polly() -> Dictionary:
	var gris := Color(0.70, 0.72, 0.80)
	return {
		mur = Materiaux.decor(Color(0.665, 0.64, 0.50), {motif = 1, pas_motif = 0.25, force_motif = 0.8, seuil = -0.45, douceur = 0.15, teinte_ombre = Color(0.80, 0.77, 0.80),
			force_pinceau = 0.10, force_taches = 0.08, ligne = 0.016}),
		cadre = Materiaux.decor(Color(0.82, 0.78, 0.69), {seuil = -0.05, teinte_ombre = gris, force_pinceau = 0.05, ligne = 0.018}),
		fin = Materiaux.decor(Color(0.56, 0.59, 0.66), {seuil = -0.05, teinte_ombre = gris, force_pinceau = 0.0, ligne = 0.0}),
		barreau = Materiaux.decor(Color(0.86, 0.83, 0.75), {seuil = -0.05, teinte_ombre = gris, force_pinceau = 0.0, ligne = 0.0}),
		volet = Materiaux.decor(Color(0.52, 0.49, 0.34), {seuil = -0.45, teinte_ombre = Color(0.78, 0.74, 0.74), ligne = 0.014}),
		volet_fin = Materiaux.decor(C_VOLET_POLLY.darkened(0.35), {seuil = -0.45, ligne = 0.0}),
		vitre = Materiaux.decor(Color(0.27, 0.34, 0.45), {seuil = -0.6, teinte_ombre = Color(0.86, 0.88, 0.92), ligne = 0.0,
			motif = 2, pas_motif = 0.055, force_motif = 0.25, force_pinceau = 0.2, taille_pinceau = 0.4, assombrir_pied = 0.0}),
		toit = Materiaux.decor(Color(0.655, 0.535, 0.43), {teinte_ombre = Color(0.80, 0.74, 0.74), force_pinceau = 0.12, taille_pinceau = 0.8,
			ligne = 0.016}),
		toit_clair = Materiaux.decor(Color(0.71, 0.60, 0.49), {teinte_ombre = Color(0.80, 0.74, 0.74), force_pinceau = 0.12,
			taille_pinceau = 0.8, ligne = 0.016}),
		socle = Materiaux.decor(Color(0.42, 0.31, 0.24), {seuil = -0.45, teinte_ombre = Color(0.78, 0.72, 0.72), force_pinceau = 0.12}),
		plancher = Materiaux.decor(Color(0.60, 0.42, 0.29), {teinte_ombre = Color(0.74, 0.66, 0.66), force_pinceau = 0.12, ligne = 0.014}),
		brique = Materiaux.decor(Color(0.64, 0.43, 0.36), {motif = 1, pas_motif = 0.11, force_motif = 0.3,
			teinte_ombre = Color(0.76, 0.68, 0.72)}),
		ferrure = Materiaux.decor(Color(0.24, 0.21, 0.20), {ligne = 0.0}),
	}


## Garde-corps : main courante, lisse basse et barreaux.
func _rambarde(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var n := _segment(parent, a, b)
	var l := a.distance_to(b)
	_boite(n, Vector3(l, 0.08, 0.1), Vector3(l * 0.5, 0.85, 0), m.boiserie)
	_boite(n, Vector3(l, 0.06, 0.08), Vector3(l * 0.5, 0.15, 0), m.boiserie)
	var nb := int(l / 0.2)
	for i in range(1, nb):
		_boite(n, Vector3(0.05, 0.7, 0.05), Vector3(i * l / nb, 0.5, 0), m.boiserie, Vector3.ZERO, 0.0)


# --------------------------------------------------------------------------
# Maisons (corps + toit à deux pans) — sert aussi pour les voisins
# --------------------------------------------------------------------------

func _maison(nom: String, pos: Vector3, rot_y: float, W: float, D: float, H: float,
		mur: Material, toit: Material, bordure: Material = null) -> StaticBody3D:
	if bordure == null:
		bordure = m.boiserie
	var g := _groupe(nom, pos, rot_y)
	_boite(g, Vector3(W + 0.2, 0.5, D + 0.2), Vector3(0, 0.25, 0), m.fondation)
	_boite(g, Vector3(W, H - 0.5, D), Vector3(0, 0.5 + (H - 0.5) * 0.5, 0), mur)
	# Planches d'angle blanches.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_boite(g, Vector3(0.16, H - 0.5, 0.16), Vector3(sx * W * 0.5, 0.5 + (H - 0.5) * 0.5, sz * D * 0.5), bordure)
	var montee := _toit(g, W, D, H, 38.0, mur, toit, 0.45, bordure)
	_collision(g, Vector3(W, H + montee * 0.7, D), Vector3(0, (H + montee * 0.7) * 0.5, 0))
	return g


## Toit à deux pans : pignon (triangle de mur) + deux pans + bordures blanches.
## Renvoie la hauteur du triangle.
func _toit(parent: Node3D, W: float, D: float, H: float, pente_deg: float,
		mur: Material, toit: Material, debord := 0.45, bordure: Material = null) -> float:
	if bordure == null:
		bordure = m.boiserie
	var a := deg_to_rad(pente_deg)
	var montee := W * 0.5 * tan(a)
	var pignon := PrismMesh.new()
	pignon.size = Vector3(W, montee, D)
	_mesh(parent, pignon, mur, Vector3(0, H + montee * 0.5, 0))
	var L := (W * 0.5 + debord) / cos(a)
	var ep := 0.16
	var faite := Vector3(0, H + montee + ep * 0.5 / cos(a), 0)
	for s in [-1.0, 1.0]:
		var dir := Vector3(s * cos(a), -sin(a), 0)
		var rot := Vector3(0, 0, rad_to_deg(-s * a))
		_boite(parent, Vector3(L, ep, D + 0.7), faite + dir * L * 0.5, toit, rot)
		for sz in [-1.0, 1.0]:
			_boite(parent, Vector3(L, 0.2, 0.07), faite + dir * L * 0.5 + Vector3(0, -0.1, sz * (D * 0.5 + 0.36)), bordure, rot)
	return montee


## Fenêtre posée sur un mur, tournée vers l'extérieur (rot_y : 0 = vers +Z).
## Volets de chaque côté si mat_volet n'est pas nul ; « lattes » = aération pleine.
func _fenetre(parent: Node3D, pos: Vector3, rot_y: float, l: float, h: float,
		mat_volet: Material, lattes: Material = null) -> void:
	var f := Node3D.new()
	f.position = pos
	f.rotation_degrees.y = rot_y
	parent.add_child(f)
	var cadre: Material = m.cadre_polly if mat_volet == m.volet_polly or parent.name == "MaisonPolly" else m.boiserie
	_boite(f, Vector3(l + 0.18, h + 0.2, 0.06), Vector3(0, 0, 0.03), cadre)
	if lattes:
		_boite(f, Vector3(l, h, 0.05), Vector3(0, 0, 0.06), lattes)
		return
	_boite(f, Vector3(l, h, 0.05), Vector3(0, 0, 0.06), m.vitre)
	# Croisillons : 2 colonnes x 3 rangées de carreaux.
	_boite(f, Vector3(0.045, h, 0.03), Vector3(0, 0, 0.09), cadre, Vector3.ZERO, 0.0)
	for y in [-h / 6.0, h / 6.0]:
		_boite(f, Vector3(l, 0.045, 0.03), Vector3(0, y, 0.09), cadre, Vector3.ZERO, 0.0)
	_boite(f, Vector3(l + 0.35, 0.07, 0.14), Vector3(0, -h * 0.5 - 0.13, 0.07), cadre)
	if mat_volet:
		var lv := l * 0.5 + 0.02
		for s in [-1.0, 1.0]:
			_boite(f, Vector3(lv, h + 0.12, 0.05), Vector3(s * (l * 0.5 + 0.1 + lv * 0.5), 0, 0.04), mat_volet)


func _porte(parent: Node3D, pos: Vector3, rot_y := 0.0) -> void:
	var f := Node3D.new()
	f.position = pos
	f.rotation_degrees.y = rot_y
	parent.add_child(f)
	_boite(f, Vector3(1.25, 2.4, 0.05), Vector3(0, 1.2, 0.025), m.boiserie)
	_boite(f, Vector3(1.0, 2.2, 0.06), Vector3(0, 1.1, 0.06), m.porte)


# --------------------------------------------------------------------------
# Palissades
# --------------------------------------------------------------------------

var _piquet_mesh: Mesh


## Bords de l'entrée du jardin (z), de part et d'autre de Z_PORTILLON.
const Z_OUVERTURE_FOND := -4.6
const Z_OUVERTURE_PRES := 0.6  # -0,6 jusqu'au 22/12/2026 : la palissade touchait Huck et cachait l'entrée

## Le potager de la cour arrière (x, z du monde).
const POTAGER := Rect2(-9.0, -24.8, 5.2, 7.4)
## Ligne (z) des petites barrières qui séparent le jardin de devant et la cour de derrière.
const Z_BARRIERE := -14.4
## La grange rouge qui ferme la cour à l'ouest (x, z du monde ; ép. 10 22:04, ép. 23 01:59). Sa façade est à x = -9,5.
const GRANGE_COUR := Rect2(-13.5, -23.8, 4.0, 8.3)


## La terre battue de la cour et de la ruelle, le séchoir à linge, la souche et les bûches (animé, ép. 25 à 27).
func _cour_de_polly() -> void:
	var g := _groupe("CourArriere", Vector3.ZERO)
	# De l'herbe jusqu'à la clôture du fond (le sable de la rive entrait dans la cour).
	_plan(g, Vector2(22.0, 3.0), Vector3(1.5, 0.02, -24.0), m.herbe)
	# L'allée, de l'entrée du jardin au pied des marches.
	var p := pied_perron()
	Relief.route(self, g, [Vector2(X_PALISSADE_EST + 1.0, Z_PORTILLON), Vector2(9.6, -3.2), Vector2(6.4, -4.6), Vector2(p.x, p.z - 0.4)], 1.2, true, 0.05)
	# Planches brunes devant le porche, sur les trois derniers mètres de l'allée (animé).
	var planche := Materiaux.decor(Color8(150, 104, 68), {motif = 2, pas_motif = 0.4, force_motif = 0.3, force_pinceau = 0.16, teinte_ombre = OMBRE_CHAUDE, ligne = 0.014})
	var trace := [Vector2(p.x, p.z - 0.3), Vector2(6.4, -4.6), Vector2(9.6, -3.2)]
	var reste := 3.0
	for k in trace.size() - 1:
		var seg: Vector2 = trace[k + 1] - trace[k]
		var pas := 0.0
		while pas < seg.length() and reste > 0.0:
			var q: Vector2 = trace[k] + seg.normalized() * (pas + 0.13)
			_boite(g, Vector3(1.3, 0.035, 0.24), Vector3(q.x, 0.065, q.y), planche, Vector3(0, rad_to_deg(atan2(seg.x, seg.y)), 0))
			pas += 0.28
			reste -= 0.28
	# La terre de la cour est plus grise que celle du chemin.
	var ruban: ShaderMaterial = m.terre_ruban
	m.terre_ruban = ruban.duplicate()
	m.terre_ruban.set_shader_parameter("couleur", Color8(202, 180, 138))
	Relief.route(self, g, [Vector2(-4.3, -11.6), Vector2(-4.2, -14.4), Vector2(-1.4, -17.6), Vector2(-0.6, -21.0), Vector2(-0.4, -25.0)], 4.4, false, 0.05,
		[1.2, 1.5, 4.0, 5.0, 4.6])
	# La ruelle : de la cour, derrière l'annexe, puis le long du flanc droit.
	Relief.route(self, g, [Vector2(-0.2, -24.1), Vector2(3.5, -24.4), Vector2(7.6, -24.2), Vector2(9.4, -22.0), Vector2(9.6, -17.0), Vector2(9.3, -12.0), Vector2(8.9, -7.0), Vector2(8.0, -4.6)],
		3.0, true, 0.065)
	m.terre_ruban = ruban
	# Séchoir : deux poteaux blancs en T à contrefiches (ép. 27, 09:15), trois cordes et du linge.
	var acc := Village.mats_accessoires()
	var xs := -2.3
	for z: float in [-24.6, -20.2]:
		_boite(g, Vector3(0.12, 2.2, 0.12), Vector3(xs, 1.1, z), m.boiserie)
		_boite(g, Vector3(1.3, 0.1, 0.12), Vector3(xs, 2.2, z), m.boiserie)
		for sx: float in [-1.0, 1.0]:
			_tige(g, Vector3(xs, 1.65, z), Vector3(xs + sx * 0.5, 2.17, z), 0.035, 0.035, m.boiserie)
			_tige(g, Vector3(xs, 0.55, z), Vector3(xs + sx * 0.35, 0.0, z), 0.04, 0.04, m.boiserie)
		_collision(g, Vector3(0.4, 2.2, 0.2), Vector3(xs, 1.1, z))
	for dx: float in [-0.55, 0.55]:
		_boite(g, Vector3(0.015, 0.015, 4.4), Vector3(xs + dx, 2.25, -22.4), acc.ficelle)
	for q: Array in [[-0.55, -23.7, 1.1, 1.25, "linge_a"], [-0.55, -22.3, 0.8, 0.8, "linge_b"], [-0.55, -21.2, 0.9, 1.15, "linge_a"], [0.55, -23.3, 0.7, 0.7, "linge_d"], [0.55, -21.8, 1.2, 1.2, "linge_a"]]:
		_boite(g, Vector3(0.025, q[3], q[2]), Vector3(xs + q[0], 2.24 - q[3] * 0.5, q[1]), acc[q[4]], Vector3(0, 0, 2.0))
	# Souche à deux pas de la remise, bûches dressées contre le côté de celle-ci.
	var souche := Vector3(-3.0, 0, -17.0)
	_cylindre(g, 0.30, 0.40, 0.36, souche + Vector3(0, 0.18, 0), m.tronc)
	_cylindre(g, 0.27, 0.27, 0.02, souche + Vector3(0, 0.37, 0), m.tuteur_clair)
	for i in 5:
		_tige(g, souche + Vector3(0.24, 0.16, 0).rotated(Vector3.UP, i * 1.26), souche + Vector3(0.62, 0.0, 0).rotated(Vector3.UP, i * 1.26 + 0.2), 0.12, 0.05, m.tronc)
	_collision(g, Vector3(0.7, 0.38, 0.7), souche + Vector3(0, 0.19, 0))
	for i in 6:
		var z := -15.5 + i * 0.17
		_tige(g, Vector3(-2.22 - 0.05 * (i % 2), 0.0, z), Vector3(-1.9, 0.95 + 0.13 * (i * 2 % 3), z + 0.04 * (i % 3 - 1)), 0.075, 0.065, m.tronc)
	_collision(g, Vector3(0.4, 0.9, 1.1), Vector3(-2.02, 0.45, -15.08))


## Grange rouge de la cour : à droite (vue de la cour) le corps à pignon avec sa porte de planches et la baie ouverte à lisse,
## à gauche l'appentis ouvert sur ses poteaux, avec son auge ; une pile de bûches contre le flanc.
func _grange_de_la_cour() -> void:
	var g := _groupe("GrangeCour", Vector3.ZERO)
	var rouge := Materiaux.decor(Color8(150, 70, 52), {motif = 2, pas_motif = 0.22, force_motif = 0.6, seuil = -0.45, teinte_ombre = Color(0.80, 0.76, 0.76), force_pinceau = 0.16, ligne = 0.016})
	var sombre := Materiaux.decor(Color8(116, 52, 42), {motif = 2, pas_motif = 0.16, force_motif = 0.55, seuil = -0.45, teinte_ombre = Color(0.80, 0.76, 0.76), ligne = 0.014})
	var noir := Materiaux.decor(Color8(52, 36, 34), {seuil = -0.9, teinte_ombre = Color(0.85, 0.83, 0.84), ligne = 0.0})
	var toit := Materiaux.decor(Color8(94, 62, 58), {motif = 7, pas_motif = 0.24, force_motif = 0.45, teinte_ombre = OMBRE_CHAUDE, force_pinceau = 0.14, ligne = 0.016})
	var bois := Materiaux.decor(Color8(128, 84, 56), {force_pinceau = 0.16, teinte_ombre = OMBRE_CHAUDE, ligne = 0.014})
	var x0 := GRANGE_COUR.position.x        # fond
	var x1 := GRANGE_COUR.end.x             # façade, vers la cour
	var z0 := -20.8                         # corps : de z0 à z1
	var z1 := GRANGE_COUR.end.y
	var xm := (x0 + x1) * 0.5
	var zm := (z0 + z1) * 0.5
	var h := 2.8
	var faite := 4.1
	# Fond, flancs, puis la façade en trois morceaux autour de la baie ouverte.
	_boite(g, Vector3(0.14, h, z1 - z0), Vector3(x0 + 0.07, h * 0.5, zm), rouge)
	for z: float in [z0 + 0.07, z1 - 0.07]:
		_boite(g, Vector3(x1 - x0, h, 0.14), Vector3(xm, h * 0.5, z), rouge)
	var baie := Vector2(-20.4, -18.7)
	for q: Array in [[z0, baie.x, 0.0, h], [baie.y, z1, 0.0, h], [baie.x, baie.y, 2.15, h]]:
		_boite(g, Vector3(0.14, q[3] - q[2], q[1] - q[0]), Vector3(x1 - 0.07, (q[2] + q[3]) * 0.5, (q[0] + q[1]) * 0.5), rouge)
	_boite(g, Vector3(0.05, 2.15, baie.y - baie.x), Vector3(x1 - 0.9, 1.07, (baie.x + baie.y) * 0.5), noir, Vector3.ZERO, 0.0)
	_boite(g, Vector3(0.08, 0.1, baie.y - baie.x), Vector3(x1 - 0.05, 1.0, (baie.x + baie.y) * 0.5), bois)
	# Porte de planches, ses deux traverses, son seuil.
	_boite(g, Vector3(0.06, 2.1, 1.25), Vector3(x1 + 0.01, 1.05, -17.2), sombre)
	for y: float in [0.45, 1.65]:
		_boite(g, Vector3(0.04, 0.12, 1.2), Vector3(x1 + 0.05, y, -17.2), bois)
	_boite(g, Vector3(0.35, 0.1, 1.4), Vector3(x1 + 0.2, 0.05, -17.2), bois)
	for z: float in [z0 + 0.06, baie.x, baie.y, -17.9, -16.5, z1 - 0.06]:
		_boite(g, Vector3(0.1, 2.2 if z > z0 + 0.1 and z < z1 - 0.1 else h, 0.1), Vector3(x1 + 0.02, 1.1 if z > z0 + 0.1 and z < z1 - 0.1 else h * 0.5, z), bois)
	# Pignons en triangle (bandes de planches de plus en plus courtes) et toit à deux pans, faîte d'est en ouest.
	var demi := (z1 - z0) * 0.5
	for i in 9:
		var y := h + (faite - h) * (i + 0.5) / 9.0
		var large := demi * 2.0 * (1.0 - (i + 0.5) / 9.0)
		for x: float in [x0 + 0.07, x1 - 0.07]:
			_boite(g, Vector3(0.12, (faite - h) / 9.0 + 0.01, large), Vector3(x, y, zm), rouge, Vector3.ZERO, 0.0)
	var pente := atan2(faite - h, demi)
	var long := demi / cos(pente) + 0.3
	for s: float in [-1.0, 1.0]:
		var c := Vector3(xm, (h + faite) * 0.5 + 0.02 - 0.15 * sin(pente) + 0.08, zm + s * (demi * 0.5 + 0.15 * cos(pente)))
		_boite(g, Vector3(x1 - x0 + 0.5, 0.1, long), c, toit, Vector3(rad_to_deg(pente) * s, 0, 0))
		# Rive claire du pignon, côté cour.
		_boite(g, Vector3(0.08, 0.14, long), c + Vector3((x1 - x0) * 0.5 + 0.27, -0.06, 0), bois, Vector3(rad_to_deg(pente) * s, 0, 0), 0.0)
	_boite(g, Vector3(x1 - x0 + 0.56, 0.12, 0.18), Vector3(xm, faite + 0.14, zm), sombre)
	_collision(g, Vector3(x1 - x0, 3.6, z1 - z0), Vector3(xm, 1.8, zm))
	# L'appentis : fond, flanc, poteaux, toit en pente douce, auge.
	var za := GRANGE_COUR.position.y
	_boite(g, Vector3(0.14, 2.2, z0 - za), Vector3(x0 + 0.07, 1.1, (za + z0) * 0.5), rouge)
	_boite(g, Vector3(x1 - x0, 2.2, 0.12), Vector3(xm, 1.1, za + 0.06), rouge)
	for z: float in [za + 0.1, (za + z0) * 0.5]:
		_boite(g, Vector3(0.14, 2.15, 0.14), Vector3(x1 - 0.07, 1.07, z), bois)
	_boite(g, Vector3(0.14, 0.14, z0 - za), Vector3(x1 - 0.07, 2.2, (za + z0) * 0.5), bois)
	_boite(g, Vector3(x1 - x0 + 0.45, 0.09, z0 - za + 0.3), Vector3(xm, 2.42, (za + z0) * 0.5 - 0.1), toit, Vector3(0, 0, -4.5))
	_boite(g, Vector3(0.7, 0.35, 1.5), Vector3(x1 - 1.3, 0.55, (za + z0) * 0.5), bois)
	for sz: float in [-0.6, 0.6]:
		_boite(g, Vector3(0.6, 0.4, 0.1), Vector3(x1 - 1.3, 0.2, (za + z0) * 0.5 + sz), sombre)
	_collision(g, Vector3(x1 - x0, 2.3, z0 - za), Vector3(xm, 1.15, (za + z0) * 0.5))
	# Bûches empilées contre le flanc du corps, côté barrière.
	for rang in 4:
		for i in 7 - rang:
			var p := Vector3(x1 - 1.45 + i * 0.2 + rang * 0.1, 0.1 + rang * 0.17, z1 + 0.32)
			_cylindre(g, 0.095, 0.095, 0.6, p, m.tronc, Vector3(90, 0, 0))
			_cylindre(g, 0.075, 0.075, 0.012, p + Vector3(0, 0, 0.305), m.tuteur_clair, Vector3(90, 0, 0))
	_collision(g, Vector3(1.5, 0.8, 0.65), Vector3(x1 - 0.85, 0.4, z1 + 0.32))


func _palissades() -> void:
	var g := _groupe("Palissades", Vector3.ZERO)
	# Devant, le long de la rue, avec une ouverture pour le chemin.
	_palissade(g, Vector3(-9.5, 0, 8.2), Vector3(-2.15, 0, 8.2))
	_palissade(g, Vector3(-0.45, 0, 8.2), Vector3(X_COIN_PALISSADE - 10.0, 0, 8.2))
	# Côtés. À l'est, la palissade blanche longe le chemin (avec un portillon).
	_palissade(g, Vector3(-9.5, 0, Z_BARRIERE), Vector3(-9.5, 0, 8.2))
	_palissade(g, Vector3(X_PALISSADE_EST, 0, Z_BARRIERE), Vector3(X_PALISSADE_EST, 0, Z_OUVERTURE_FOND), 1.3)
	# Image de gameplay : après le portillon, la palissade s'écarte du chemin en venant vers la caméra
	# (bande d'herbe qui s'élargit au premier plan, palissade qui barre le coin gauche de l'écran).
	_palissade(g, Vector3(x_palissade(Z_OUVERTURE_PRES), 0, Z_OUVERTURE_PRES), Vector3(X_COIN_PALISSADE, 0, 8.2), 1.35)
	# L'entrée du jardin : une vraie ouverture entre deux gros poteaux à chapeau (image de gameplay).
	for z in [Z_OUVERTURE_FOND, Z_OUVERTURE_PRES]:
		_boite(g, Vector3(0.24, 1.6, 0.24), Vector3(x_palissade(z), 0.8, z), m.boiserie)
		_boite(g, Vector3(0.32, 0.08, 0.32), Vector3(x_palissade(z), 1.64, z), m.boiserie)
	# Gros poteau au milieu du pan proche, à chapeau (image de gameplay).
	_boite(g, Vector3(0.22, 1.42, 0.22), Vector3(x_palissade(3.2), 0.71, 3.2), m.boiserie, Vector3(0, 16.5, 0))
	_boite(g, Vector3(0.28, 0.07, 0.28), Vector3(x_palissade(3.2), 1.45, 3.2), m.boiserie, Vector3(0, 16.5, 0))
	# Fond de la cour : palissade basse, le fleuve se voit par-dessus.
	_palissade(g, Vector3(-9.5, 0, -25.5), Vector3(X_PALISSADE_EST, 0, -25.5))
	# Hautes planches (animé) : blanches le long de la ruelle (ép. 47, 03:17), en bois brut du côté du potager.
	var blanches: Array = []
	for c in [Color8(214, 222, 220), Color8(206, 214, 212)]:
		blanches.append(Materiaux.decor(c, {seuil = -0.45, teinte_ombre = Color(0.84, 0.865, 0.915), force_pinceau = 0.08}))
	var brutes: Array = []
	for c in [Color8(196, 182, 140), Color8(182, 166, 124)]:
		brutes.append(Materiaux.decor(c, {teinte_ombre = OMBRE_CHAUDE, force_pinceau = 0.12}))
	Abords.cloture_planches(self, g, [Vector2(X_PALISSADE_EST, Z_BARRIERE), Vector2(X_PALISSADE_EST, -25.5)], 2.5, blanches, 47)
	Abords.cloture_planches(self, g, [Vector2(-9.5, -25.5), Vector2(-9.5, GRANGE_COUR.position.y)], 2.3, brutes, 25)
	Abords.cloture_planches(self, g, [Vector2(-9.5, GRANGE_COUR.end.y), Vector2(-9.5, Z_BARRIERE)], 2.3, brutes, 26)
	# Traverses et contreforts penchés, côté cour (ép. 25, 08:53).
	for q: Array in [[X_PALISSADE_EST, -1.0, blanches[1]]]:
		for y: float in [0.6, 1.8]:
			_boite(g, Vector3(0.05, 0.12, 11.0), Vector3(q[0] + q[1] * 0.08, y, -19.95), q[2], Vector3.ZERO, 0.0)
		for i in 4:
			_tige(g, Vector3(q[0] + q[1] * 0.55, 0, -16.0 - i * 2.7), Vector3(q[0] + q[1] * 0.08, 1.6, -16.0 - i * 2.7), 0.05, 0.05, q[2])
	# Barrières blanches entre le jardin et la cour, chacune avec un passage : la ruelle à droite, la remise à gauche.
	for q: Array in [[8.02, 8.4], [10.2, X_PALISSADE_EST], [-0.08, 0.38], [-3.4, -1.85], [-9.5, -5.2]]:
		_palissade(g, Vector3(q[0], 0, Z_BARRIERE), Vector3(q[1], 0, Z_BARRIERE), 1.15)
	for x: float in [8.4, 10.2, -3.4, -5.2]:
		_boite(g, Vector3(0.14, 1.35, 0.14), Vector3(x, 0.67, Z_BARRIERE), m.boiserie)
	# Les deux portillons, ouverts vers la cour.
	_palissade(g, Vector3(10.25, 0, Z_BARRIERE - 0.1), Vector3(10.4, 0, Z_BARRIERE - 1.6), 1.05)
	_palissade(g, Vector3(-5.2, 0, Z_BARRIERE - 0.1), Vector3(-5.4, 0, Z_BARRIERE - 1.6), 1.05)

	# Les 10 mètres à repeindre, le long de la rue : le grand mur de planches jointives de l'animé (ép. 2, 11:34 à 20:18).
	var a_peindre := _groupe("ClotureAPeindre", Vector3.ZERO)
	for i in 10:
		var x0 := X_COIN_PALISSADE - 10.0 + i
		var n := _pan_de_mur(a_peindre, x0, i)
		Fusion.fusionner(n)
		var noeuds: Array = []
		for c in n.get_children():
			if c is GeometryInstance3D:
				noeuds.append(c)
		sections_a_peindre.append({centre = Vector3(x0 + 0.5, 0, 8.2), noeuds = noeuds, peinte = false})
	# Poteaux du portillon ; plus hauts là où le grand mur commence et finit.
	_boite(g, Vector3(0.14, 1.45, 0.14), Vector3(-2.15, 0.72, 8.2), m.boiserie)
	for x: float in [X_COIN_PALISSADE - 10.04, X_COIN_PALISSADE + 0.04]:
		_boite(g, Vector3(0.14, HAUT_CLOTURE + 0.1, 0.14), Vector3(x, (HAUT_CLOTURE + 0.1) * 0.5, 8.2), m.bois_cloture)


## Un mètre du grand mur à peindre : quatre planches jointives (hauteurs un peu inégales) et deux traverses côté jardin.
func _pan_de_mur(parent: Node3D, x0: float, graine: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 310 + graine
	var n := _segment(parent, Vector3(x0, 0, 8.2), Vector3(x0 + 1.0, 0, 8.2))
	for k in 4:
		var h := HAUT_CLOTURE + rng.randf_range(-0.04, 0.04)
		_boite(n, Vector3(0.242, h, 0.045), Vector3(0.125 + k * 0.25, h * 0.5, 0.006 * (k % 2)), m.bois_cloture)
	for y: float in [0.45, 1.9]:
		_boite(n, Vector3(1.0, 0.11, 0.05), Vector3(0.5, y, -0.046), m.bois_cloture, Vector3.ZERO, 0.0)
	_collision(n, Vector3(1.0, HAUT_CLOTURE, 0.15), Vector3(0.5, HAUT_CLOTURE * 0.5, 0))
	return n


## Repeint un morceau de palissade en blanc. Renvoie vrai s'il ne l'était pas déjà.
## duree > 0 : les piquets blanchissent l'un après l'autre, puis les traverses.
func peindre_section(i: int, duree := 0.0) -> bool:
	var s := sections_a_peindre[i]
	if s.peinte:
		return false
	s.peinte = true
	for n in s.noeuds:
		if duree <= 0.0:
			n.material_override = m.blanc_cloture
		else:
			_peindre_peu_a_peu(n, duree)
	return true


const _BANDES := 4

## Découpe la forme fusionnée du morceau en bandes (un piquet par bande, plus les traverses) et les repeint une à une.
## À la fin la forme d'origine revient, en blanc : rien de plus à dessiner qu'avant.
func _peindre_peu_a_peu(n: MeshInstance3D, duree: float) -> void:
	var tableaux: Array = n.mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX] if tableaux[Mesh.ARRAY_INDEX] else PackedInt32Array(range(pts.size()))
	var paquets: Array[PackedInt32Array] = []
	paquets.resize(_BANDES + 1)
	var boite := n.mesh.get_aabb()
	for k in range(0, idx.size(), 3):
		var xs := [pts[idx[k]].x, pts[idx[k + 1]].x, pts[idx[k + 2]].x]
		var milieu: float = (xs.min() + xs.max()) * 0.5
		var b := _BANDES  # les longues traverses
		if xs.max() - xs.min() < 0.4:
			b = clampi(int((milieu - boite.position.x) / boite.size.x * _BANDES), 0, _BANDES - 1)
		for j in 3:
			paquets[b].append(idx[k + j])
	n.visible = false
	var bandes: Array[MeshInstance3D] = []
	for p in paquets:
		if p.is_empty():
			continue
		var t := tableaux.duplicate()
		t[Mesh.ARRAY_INDEX] = p
		var forme := ArrayMesh.new()
		forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		var mi := MeshInstance3D.new()
		mi.mesh = forme
		mi.material_override = m.bois_cloture
		n.get_parent().add_child(mi)
		mi.transform = n.transform
		bandes.append(mi)
	for b in bandes:
		# Le blanc descend du haut du piquet jusqu'en bas (peinture_fraiche.gdshader), puis le vrai matériau prend le relais.
		var calque := ShaderMaterial.new()
		calque.shader = SHADER_PEINTURE_FRAICHE
		calque.set_shader_parameter("blanc", Color8(214, 222, 220))
		calque.set_shader_parameter("blanc_ombre", Color8(196, 210, 218))
		b.material_overlay = calque
		var t := create_tween()
		t.tween_method(func(y: float): calque.set_shader_parameter("limite", y), HAUT_CLOTURE + 0.15, -0.1, duree / bandes.size())
		await t.finished
		if not is_instance_valid(b):
			return
		b.material_overlay = null
		b.material_override = m.blanc_cloture
	n.material_override = m.blanc_cloture
	n.visible = true
	for b in bandes:
		b.queue_free()


## Palissade blanche à piquets pointus (piquets dessinés en une seule fois : MultiMesh).
func _palissade(parent: Node3D, a: Vector3, b: Vector3, hauteur := 1.2, mat: Material = null) -> Node3D:
	if mat == null:
		mat = m.boiserie
	if _piquet_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var corps := BoxMesh.new()
		corps.size = Vector3(0.22, 0.9, 0.035)
		st.append_from(corps, 0, Transform3D(Basis(), Vector3(0, 0.45, 0)))
		var pointe := PrismMesh.new()
		pointe.size = Vector3(0.22, 0.15, 0.035)
		st.append_from(pointe, 0, Transform3D(Basis(), Vector3(0, 0.95, 0)))
		_piquet_mesh = st.commit()
	var n := _segment(parent, a, b)
	var l := a.distance_to(b)
	var nb := int(l / 0.31) + 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _piquet_mesh
	mm.instance_count = nb
	var s := hauteur
	for i in nb:
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(1, s, 1)), Vector3(i * l / maxf(nb - 1, 1), 0, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	n.add_child(mmi)
	_boite(n, Vector3(l, 0.08, 0.035), Vector3(l * 0.5, 0.3 * s, -0.03), mat, Vector3.ZERO, 0.0)
	_boite(n, Vector3(l, 0.08, 0.035), Vector3(l * 0.5, 0.72 * s, -0.03), mat, Vector3.ZERO, 0.0)
	_collision(n, Vector3(l, 1.2, 0.15), Vector3(l * 0.5, 0.6, 0))
	return n


func _palissade_haute(parent: Node3D, a: Vector3, b: Vector3, hauteur := 2.2) -> void:
	var n := _segment(parent, a, b)
	var l := a.distance_to(b)
	_boite(n, Vector3(l, hauteur, 0.08), Vector3(l * 0.5, hauteur * 0.5, 0), m.planches)
	_collision(n, Vector3(l, hauteur, 0.2), Vector3(l * 0.5, hauteur * 0.5, 0))


# --------------------------------------------------------------------------
# Arbres et buissons
# --------------------------------------------------------------------------

func _vegetation() -> void:
	var g := _groupe("Vegetation", Vector3.ZERO)
	var arbres := [
		[Vector3(-13.0, 0, 6.0), 1.0], [Vector3(-8.0, 0, -8.5), 1.1],
		[Vector3(-7.0, 0, -31.0), 0.9], [Vector3(0.5, 0, 22.0), 1.2], 
		[Vector3(24, 0, 6), 1.1], [Vector3(-20, 0, -16), 1.0],
		[Vector3(-30, 0, -8), 1.4], [Vector3(-13.5, 0, -1.0), 1.0], [Vector3(-16, 0, -9.0), 1.0], [Vector3(32, 0, 20), 1.2], [Vector3(-3.5, 0, -27.4), 0.8],
		# Les grands arbres à droite du chemin (image de gameplay, 22/12/2026) : trois troncs BIEN SÉPARÉS, à 70, 80 et 97 %
		# de la largeur de l'écran au départ, de plus en plus près de nous ; le ciel et le fleuve restent dégagés à gauche.
		[Vector3(22.6, 0, -11.5), 1.15], [Vector3(21.9, 0, -3.5), 1.5], [Vector3(22.2, 0, 1.2), 1.75],
		[Vector3(29.0, 0, -8.0), 1.5], [Vector3(36.0, 0, -19), 1.45], [Vector3(34.6, 0, -25), 1.1],
		[Vector3(30, 0, -16), 1.2], [Vector3(28.5, 0, 6), 1.5], [Vector3(28.5, 0, -23), 1.3], [Vector3(-22.0, 0, -30.0), 1.0],
		[Vector3(-11.4, 0, -27), 1.3],
		[Vector3(-3.4, 0, -9.0), 1.3],  # le grand arbre à gauche de la façade (ép. 32, 22:53)
	]
	for i in arbres.size():
		_arbre(g, arbres[i][0], arbres[i][1], i)
	for b in [Vector3(3.4, 0, 4.7), Vector3(-4.3, 0, 3.0), Vector3(-6.2, 0, -5.5), Vector3(8.6, 0, 7.2),
			Vector3(18.5, 0, 1.5), Vector3(11.6, 0, -9.8)]:  # rien au bout du chemin : le fleuve doit se voir
		_buisson(g, b)
	_buisson(g, Vector3(11.2, 0, -13.5), 0.75)  # le buisson rond devant la barrière de la ruelle (ép. 47, 03:17)
	# Buissons touffus le long du chemin (image de gameplay) : à droite au pied des arbres,
	# à gauche derrière la palissade du jardin.
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	# Premier plan à droite (image de gameplay) : buissons touffus au pied du gros tronc.
	for b2 in [[Vector3(20.6, 0, 3.4), 0.7], [Vector3(21.6, 0, 4.4), 0.95], [Vector3(19.7, 0, 5.2), 0.5],
			[Vector3(21.8, 0, 7.6), 0.9], [Vector3(20.0, 0, -5.0), 0.6]]:
		_buisson(g, b2[0], b2[1])
	# Sous-bois serré et sombre : sur l'image, tout le côté droit est une masse de feuillage.
	for i in 16:
		var z := -13.0 + i * 1.15
		if i % 4 == 2 or (z > -3.0 and z < 3.2):
			continue  # des trouées : on doit compter les buissons et voir le pied des troncs
		_buisson(g, Vector3(20.3 + rng.randf_range(0.0, 2.6) + maxf(z, 0.0) * 0.12, 0, z), rng.randf_range(0.65, 1.25))
	for i in 6:
		_buisson(g, Vector3(25.0 + rng.randf_range(-1.0, 1.5), 0, -14.0 + i * 3.4), rng.randf_range(1.5, 2.1))
	_ombre_au_dessus_du_chemin(g)
	for i in 3:
		var z := rng.randf_range(-29.0, -26.3)  # derrière la clôture : la ruelle reste libre
		_buisson(g, Vector3(X_PALISSADE_EST - rng.randf_range(0.6, 1.4), 0, z), rng.randf_range(0.7, 1.0))


## Troncs modelés dans Blender (outils/blender/arbre.py) : un seul maillage soudé, branches qui s'écartent.
## Les repères « lobe_N » du modèle disent où poser les paquets de feuilles.
const MODELES_ARBRES := ["res://modeles/arbres/arbre_0.glb", "res://modeles/arbres/arbre_1.glb",
	"res://modeles/arbres/arbre_2.glb", "res://modeles/arbres/arbre_3.glb"]

func _arbre(parent: Node3D, pos: Vector3, t: float, graine: int) -> void:
	var chemin: String = MODELES_ARBRES[graine % MODELES_ARBRES.size()]
	if not ResourceLoader.exists(chemin):
		_arbre_simple(parent, pos, t, graine)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = graine * 7919 + 13
	positions_arbres.append(pos)
	var a := _groupe("Arbre", pos, rng.randf_range(0, 360))
	var modele: Node3D = (load(chemin) as PackedScene).instantiate()
	var lobes: Array = []
	var centre := Vector3.ZERO
	for n in modele.find_children("*", "", true, false):
		if n is MeshInstance3D:
			_mesh(a, n.mesh, m.tronc, n.position * t, Vector3.ZERO, Vector3.ONE * t)
		elif n is Node3D and String(n.name).begins_with("lobe"):
			lobes.append([n.position * t, n.scale.x * t])
			centre += n.position * t
	modele.free()
	centre /= maxf(lobes.size(), 1)
	_collision_tronc(a, t)
	_feuillage_en_paquets(a, lobes, centre, 0.85 * t, m.get("feuilles_saule_ici", m.get("feuilles_arbre", m.feuilles)), rng)
	# Saule : des guirlandes de feuilles qui tombent des branches. Mousse espagnole : mèches grises sous les gros chênes.
	if m.has("feuilles_saule_ici"):
		var guirlandes: Array = []
		for lobe in lobes:
			for k in 11:
				var ang := rng.randf() * TAU
				var d := Vector3(cos(ang), 0, sin(ang))
				var p: Vector3 = lobe[0] + d * lobe[1] * rng.randf_range(0.75, 1.05)
				var long := rng.randf_range(1.2, 2.7) * t
				for j in int(long / (0.26 * t)):
					guirlandes.append([p + Vector3(0, -j * 0.26 * t, 0) + d * 0.05 * sin(j * 0.9), (d + Vector3(0, 0.2, 0)).normalized(), t * lerpf(0.42, 0.20, j * 0.26 * t / long), rng.randf(), rng.randf()])
		_cartes(a, guirlandes, m.feuilles_saule)
	elif m.has("mousse_ici"):
		for lobe in lobes:
			for k in 3:
				var o: Vector3 = lobe[0] + Vector3(rng.randf_range(-0.7, 0.7), -0.55, rng.randf_range(-0.7, 0.7)) * lobe[1]
				for j in 4:
					var h := rng.randf_range(0.5, 1.35) * t
					_cylindre(a, 0.07, 0.008, h, o + Vector3(rng.randf_range(-0.2, 0.2), -h * 0.5, rng.randf_range(-0.2, 0.2)), m.mousse_espagnole, Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)))


## Collision taillée dans le vrai tronc (penché, évasé) : trois tranches convexes jusqu'à 4 m. La petite boîte droite d'avant
## laissait Tom et la caméra traverser le bord des gros troncs (--essai=audit).
func _collision_tronc(a: Node3D, t: float) -> void:
	for bornes: Vector2 in [Vector2(0.2, 1.0), Vector2(1.0, 2.2), Vector2(2.2, 4.0)]:
		var points := PackedVector3Array()
		for mi in a.get_children():
			if mi is MeshInstance3D and mi.material_override == m.tronc:
				for s in mi.mesh.get_surface_count():
					for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
						var p: Vector3 = mi.transform * v
						if p.y >= bornes.x - 0.1 * t and p.y <= bornes.y + 0.1 * t:
							points.append(p)
		if points.size() < 4:
			continue
		var forme := ConvexPolygonShape3D.new()
		forme.points = points
		var cs := CollisionShape3D.new()
		cs.shape = forme
		a.add_child(cs)


## Les deux gros arbres du premier plan mettaient tout le chemin à l'ombre : on ne voyait plus celles de Tom et Huck.
## Le bord droit est ombré par _ombre_au_dessus_du_chemin().
const ARBRES_SANS_OMBRE := [Vector3(21.9, 0, -3.5), Vector3(22.2, 0, 1.2)]


## Ancien arbre en cylindres empilés (repli si les modèles Blender manquent).
func _arbre_simple(parent: Node3D, pos: Vector3, t: float, graine: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine * 7919 + 13
	positions_arbres.append(pos)
	var a := _groupe("Arbre", pos, rng.randf_range(0, 360))
	# Tronc : trois tronçons qui s'amincissent et penchent un peu (comme sur l'image de gameplay),
	# puis une fourche en deux grosses branches.
	var penche := Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.25, 0.55) * t
	# Courbe en S : le tronc part d'un côté puis se redresse (perpendiculaire à « penche »).
	var travers := Vector2(-penche.y, penche.x) * rng.randf_range(-0.6, 0.6)
	var p0 := Vector3(0, 0, 0)
	var p1 := Vector3(penche.x * 0.3 + travers.x * 0.5, 1.4 * t, penche.y * 0.3 + travers.y * 0.5)
	var p2 := Vector3(penche.x * 0.55 + travers.x, 2.8 * t, penche.y * 0.55 + travers.y)
	var p25 := Vector3(penche.x * 0.8 + travers.x * 0.6, 4.0 * t, penche.y * 0.8 + travers.y * 0.6)
	var p3 := Vector3(penche.x, 5.2 * t, penche.y)
	_tige(a, p0, p1, 0.52 * t, 0.29 * t, m.tronc)
	_tige(a, p1, p2, 0.29 * t, 0.24 * t, m.tronc)
	_tige(a, p2, p25, 0.24 * t, 0.19 * t, m.tronc)
	_tige(a, p25, p3, 0.19 * t, 0.14 * t, m.tronc)
	# Une branche basse, bien visible sous le feuillage (image de gameplay).
	var cote_b := Vector3(cos(rng.randf_range(0.0, TAU)), 0, sin(rng.randf_range(0.0, TAU))).normalized()
	_tige(a, p2, p2 + cote_b * 1.6 * t + Vector3(0, 1.4 * t, 0), 0.13 * t, 0.06 * t, m.tronc)
	# Racines qui plongent dans l'herbe.
	for k in 5:
		var ang := TAU * k / 5.0 + rng.randf_range(-0.3, 0.3)
		var racine := _cylindre(a, 0.17 * t, 0.03 * t, 0.85 * t, Vector3(cos(ang) * 0.5 * t, 0.06 * t, sin(ang) * 0.5 * t), m.tronc)
		racine.rotation = Vector3(0, -ang, 0)
		racine.rotate_object_local(Vector3.FORWARD, deg_to_rad(-80.0))
	# Deux grosses branches en fourche, dans deux directions différentes.
	var sens := rng.randf_range(0.0, TAU)
	for s_branche in [0.0, PI * 0.85]:
		var d := Vector3(cos(sens + s_branche), 0, sin(sens + s_branche))
		_tige(a, p2 + d * 0.05 * t, p3 + d * 1.3 * t + Vector3(0, 1.6 * t, 0), 0.19 * t, 0.09 * t, m.tronc)
	_collision(a, Vector3(0.6 * t, 5 * t, 0.6 * t), Vector3(0, 2.5 * t, 0))
	# Feuillage : plusieurs « grappes » (lobes) autour d'un centre...
	var centre := Vector3(penche.x, 6.3 * t, penche.y)
	var lobes: Array = [[centre, 2.0 * t], [centre + Vector3(0, 1.4 * t, 0), 1.5 * t]]
	for i in 7:
		var ang := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
		var r := rng.randf_range(1.3, 1.9) * t
		var p := centre + Vector3(cos(ang) * r, rng.randf_range(-0.9, 0.9) * t, sin(ang) * r)
		lobes.append([p, rng.randf_range(1.2, 1.6) * t])
	_feuillage_en_paquets(a, lobes, centre, 0.95 * t, m.feuilles, rng)


## Un feuillage fait de lobes [centre, rayon] : un coeur sombre (une boule par lobe)
## recouvert de paquets de feuilles dessinés. « taille » = demi-largeur d'un paquet.
func _feuillage_en_paquets(parent: Node3D, lobes: Array, centre: Vector3, taille: float,
		mat: Material, rng: RandomNumberGenerator) -> void:
	var cartes: Array = []
	for lobe in lobes:
		var c: Vector3 = lobe[0]
		var r: float = lobe[1]
		# (0,62 : à 0,82 on voyait de grosses boules lisses dépasser entre les paquets, surtout sur les buissons.)
		_mesh(parent, _sphere(r * ((0.62 if taille > 0.6 else 0.44) if not m.has("coeur") else 0.36), 12, 6), m.get("coeur", m.coeur_arbre), c)
		var nb := int(ceil(r * r / (taille * taille) * 5.0))
		for k in nb:
			# Direction au hasard, plutôt vers le haut et vers l'extérieur.
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1), rng.randf_range(-1, 1)).normalized()
			var p := c + d * r * rng.randf_range(0.75, 1.0)
			# Inutile de poser un paquet caché au fond d'un autre lobe.
			var cache := false
			for autre in lobes:
				if autre != lobe and p.distance_to(autre[0]) < autre[1] * 0.7:
					cache = true
					break
			if cache:
				continue
			var n := ((p - centre).normalized() + d).normalized()
			cartes.append([p, n, taille * rng.randf_range(0.8, 1.2), rng.randf(), rng.randf()])
	_cartes(parent, cartes, mat)
	if ModelePersonnage.ombres_reelles() and not Engine.is_editor_hint():
		_ombre_feuillage(parent, lobes, taille, rng.seed)


## Vraies ombres : des boules qui remplissent les lobes sans les boucher, pour des ombres tachetées
## (image de gameplay : chemin semé de taches de soleil). Fusionnées en un seul objet.
func _ombre_feuillage(parent: Node3D, lobes: Array, taille: float, graine: int, densite := DENSITE_OMBRE_FEUILLAGE) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine + 7777
	var grappe := _grappe_ombre()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lobe in lobes:
		var c: Vector3 = lobe[0]
		var r: float = lobe[1]
		var nb := int(ceil(r * r / (taille * taille) * densite))
		for k in nb:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6), rng.randf_range(-1, 1))
			var p := c + d * r * 0.85
			var rb := taille * rng.randf_range(0.10, 0.30)
			var tour := Basis(Vector3(d.z, d.x, d.y + 0.01).normalized(), d.x * 9.0 + d.y * 5.0)
			st.append_from(grappe, 0, Transform3D(tour.scaled(Vector3.ONE * rb * 2.0), p))
	_mesh(parent, st.commit(), m.ombre_feuillage, Vector3.ZERO)


## Quelques feuilles pointues qui partent d'un même point : leur ombre est découpée, celle des boules faisait des ronds sur les toits.
var _grappe_mesh: ArrayMesh

func _grappe_ombre() -> ArrayMesh:
	if _grappe_mesh:
		return _grappe_mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in 9:
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var t := d.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized() * 0.34
		var a := -d * 0.15
		var b := d * 0.95
		var m1 := d * 0.4 + t
		var m2 := d * 0.4 - t
		for p in [a, m1, b, a, b, m2, a, b, m1, a, m2, b]:  # deux faces
			st.add_vertex(p)
	st.index()
	_grappe_mesh = st.commit()
	return _grappe_mesh


## Les branches qui passent au-dessus du chemin (hors de l'image) : invisibles, elles mettent son bord droit à l'ombre,
## avec des bords découpés en petites feuilles, comme sur l'image de gameplay.
func _ombre_au_dessus_du_chemin(parent: Node3D) -> void:
	if not ModelePersonnage.ombres_reelles() or Engine.is_editor_hint():
		return
	var lobes: Array = []
	# Le soleil projette l'ombre de (-0,55 ; +0,37) mètre par mètre de hauteur.
	for l in [[17.4, 6.2, 1.3], [17.3, 3.2, 1.3], [17.5, 0.2, 1.3], [17.2, -4.0, 1.3], [17.9, 8.6, 1.6], [16.5, 7.0, 1.2], [16.9, 8.9, 1.3], [18.3, 5.6, 1.7], [16.6, 4.6, 1.2], [18.4, 2.4, 1.8], [16.8, 1.2, 1.1],
			[18.4, -1.0, 1.7], [16.6, -3.0, 1.2], [18.6, -5.2, 1.8], [16.4, -7.4, 1.2], [18.2, -10.0, 1.8], [16.0, -13.0, 1.6]]:
		lobes.append([Vector3(l[0] + 3.3, 6.0, l[1] - 2.2), l[2]])
	_ombre_feuillage(parent, lobes, 0.75, 4242, 26.0)


const DENSITE_OMBRE_FEUILLAGE := 5.5


## Fabrique un seul objet contenant toutes les cartes [position, normale, taille, graine, nuance].
## Endroits où la peinture (image de gameplay) montre de l'herbe dégagée avec des personnages :
## aucun buisson ni plante du décor 3D, sinon ils cacheraient les personnages (qui
## sembleraient alors disparaître dans la peinture). [centre, rayon] ; voir jeu.gd (fillettes).
const ZONES_LIBRES := [[Vector3(19.7, 0, -10.0), 1.7]]
## Là où se tiennent les deux fillettes (jeu.gd) : ni herbe ni fleur (une fleur traversait la robe de la grande soeur).
const PIEDS_FILLETTES := [Vector2(X_CHEMIN + 2.85, -3.6), Vector2(X_CHEMIN + 3.6, -4.0)]

func _libre(p: Vector3) -> bool:
	if p.y > 3.0:
		return true
	for zone in ZONES_LIBRES:
		if Vector2(p.x - zone[0].x, p.z - zone[0].z).length() < zone[1]:
			return false
	return true


func _cartes(parent: Node3D, cartes: Array, mat: Material) -> MeshInstance3D:
	cartes = cartes.filter(func(c): return _libre(c[0]))
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for c in cartes:
		var base := v.size()
		for coin in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(c[0])
			nrm.append(c[1])
			uv2.append(coin)
			col.append(Color(c[3], c[4], clampf(c[2] / 4.0, 0.0, 1.0), 1.0))
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v
	t[Mesh.ARRAY_NORMAL] = nrm
	t[Mesh.ARRAY_TEX_UV2] = uv2
	t[Mesh.ARRAY_COLOR] = col
	t[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	var mi := _mesh(parent, am, mat, Vector3.ZERO)
	mi.extra_cull_margin = 2.5  # les cartes dépassent de leur centre
	return mi


func _mat_feuillage(forme: int, options: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_FEUILLAGE
	mat.set_shader_parameter("forme", forme)
	if forme == 0:
		mat.set_shader_parameter("feuilles_forme", TEX_FEUILLES_FORME)
		mat.set_shader_parameter("feuilles_encre", TEX_FEUILLES_ENCRE)
	for cle in options:
		mat.set_shader_parameter(cle, options[cle])
	return mat

func _buisson(parent: Node3D, pos: Vector3, t := 1.0) -> void:
	if QuartierBois._sur_sentier(Vector2(pos.x, pos.z), 0.7 + 0.9 * t):
		return  # le départ du sentier de Huck doit rester ouvert
	for zone in ZONES_LIBRES:
		if Vector2(pos.x - zone[0].x, pos.z - zone[0].z).length() < zone[1] + 1.2 * t:
			return  # le buisson déborderait sur une zone libre
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pos)
	var lobes: Array = [[Vector3(0, 0.55, 0) * t, 0.75 * t], [Vector3(0.65, 0.42, 0.2) * t, 0.55 * t],
		[Vector3(-0.6, 0.4, -0.1) * t, 0.5 * t], [Vector3(0.1, 0.9, 0.1) * t, 0.45 * t]]
	_feuillage_en_paquets(b, lobes, Vector3(0, 0.4, 0) * t, 0.42 * t, m.get("feuilles_arbre", m.feuilles_buisson), rng)
	# Le coeur d'un gros buisson arrête Tom, Huck et le chien (couche 8), pas les cailloux ni la caméra : Tom y disparaissait.
	if t >= 0.8:
		var coeur := StaticBody3D.new()
		coeur.collision_layer = 8
		coeur.collision_mask = 0
		coeur.position = parent.to_global(pos) if parent.is_inside_tree() else pos
		var cs := CollisionShape3D.new()
		var rond := CylinderShape3D.new()
		rond.radius = 0.62 * t
		rond.height = 1.4
		cs.shape = rond
		cs.position.y = 0.7
		coeur.add_child(cs)
		add_child(coeur)


# --------------------------------------------------------------------------
# Voisins (de l'autre côté de la rue et à gauche) et église au loin
# --------------------------------------------------------------------------

func _voisinage() -> void:
	pass  # les maisons du village sont dans quartier_maisons.gd (table Village.LIEUX)


# --------------------------------------------------------------------------
# Lointain : rangées d'arbres et collines qui se fondent dans l'horizon
# --------------------------------------------------------------------------

func _lointain() -> void:
	var g := _groupe("Lointain", Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var colline_a := Materiaux.decor(Color(0.42, 0.60, 0.32), {ligne = 0.0, force_pinceau = 0.2, taille_pinceau = 6.0, douceur = 0.3})
	var colline_b := Materiaux.decor(Color(0.36, 0.54, 0.34), {ligne = 0.0, force_pinceau = 0.2, taille_pinceau = 6.0, douceur = 0.3})
	for i in 14:
		var ang := TAU * i / 14.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(105, 125)
		var rayon := rng.randf_range(30, 45)
		var centre_colline := Vector3(cos(ang) * r, 0, sin(ang) * r)
		if centre_colline.z < -30.0:
			continue  # pas de colline dans le fleuve
		if Relief.proche(Vector2(centre_colline.x, centre_colline.z), 61.0) or Vector2(centre_colline.x, centre_colline.z).distance_to(Vector2(42, 58)) < 66.0 or Vector2(centre_colline.x, centre_colline.z).distance_to(QuartierBois.CENTRE) < 60.0:
			continue  # la vraie colline de l'église est plus près (QuartierEglise)
		_mesh(g, _sphere(rayon, 24, 8), colline_a if i % 2 == 0 else colline_b,
			Vector3(cos(ang) * r, -3.0, sin(ang) * r), Vector3.ZERO, Vector3(1, rng.randf_range(0.2, 0.32), 1))
	var bosquet := Materiaux.decor(C_FEUILLAGE, {relief = 1.2, frequence_relief = 0.5, ombre_irreguliere = 0.6,
		couleur_reflet = C_REFLET_FEUILLE, force_reflet = 0.45, ligne = 0.0, taille_pinceau = 3.0})
	for i in 40:
		var ang := TAU * i / 40.0 + rng.randf_range(-0.05, 0.05)
		var r := rng.randf_range(62, 85)
		var p := Vector3(cos(ang) * r, 0, sin(ang) * r)
		var rayon := rng.randf_range(3.5, 6.0)
		if p.z < Z_RIVE + 8.0 or p.z > 0.0:  # au sud, la lisière (Abords) les remplace
			continue  # pas d'arbres dans l'eau
		if Relief.proche(Vector2(p.x, p.z), 21.0) or Vector2(p.x, p.z).distance_to(QuartierBois.CENTRE) < 42.0:
			continue
		_mesh(g, _sphere(rayon, 16, 8), bosquet, p + Vector3(0, rayon * 0.8, 0))
	# L'autre rive, très loin (image de gameplay : le fleuve est large comme un lac) :
	# une rangée d'arbres basse, puis des collines bleutées par la distance.
	var rive_loin := Materiaux.decor(Color(0.28, 0.48, 0.30), {relief = 3.0, frequence_relief = 0.12, ligne = 0.0,
		taille_pinceau = 8.0, force_brume = 0.3, brume_debut = 60.0, brume_fin = 320.0, douceur = 0.3})
	for i in 60:
		var x := -420.0 + i * 14.0 + rng.randf_range(-4, 4)
		var rayon := rng.randf_range(9.0, 15.0)
		if x > 25.0 and x < 118.0:
			continue  # derrière le bateau, le fleuve va jusqu'à l'horizon (image de gameplay)
		_mesh(g, _sphere(rayon, 14, 7), rive_loin, Vector3(x, 0.0, -255.0 - rng.randf_range(0, 15)),
			Vector3.ZERO, Vector3(1.3, 0.55, 1))
	if not ciel_peint():
		_nuages(rng)  # le ciel peint a déjà ses nuages
	var colline_loin := Materiaux.decor(Color(0.38, 0.60, 0.52), {teinte_ombre = Color(0.74, 0.86, 0.90), ligne = 0.0, taille_pinceau = 20.0, douceur = 0.4,
		force_brume = 0.5, brume_debut = 60.0, brume_fin = 360.0})
	for i in 14:
		var x := -380.0 + i * 61.0 + rng.randf_range(-15, 15)
		var rayon := rng.randf_range(48.0, 72.0)
		if x > -45.0 and x < 215.0:
			continue
		_mesh(g, _sphere(rayon, 24, 8), colline_loin, Vector3(x, -6.0, -340.0 - rng.randf_range(0, 30)),
			Vector3.ZERO, Vector3(1.2, rng.randf_range(0.18, 0.28), 0.6))


## Gros cumulus peints (image de gameplay) : des cartes immenses tournées vers la caméra.
func _nuages(rng: RandomNumberGenerator) -> void:
	var mat := _mat_feuillage(3, {couleur_lumiere = Color(1.0, 1.0, 0.99), couleur_ombre = Color(0.78, 0.84, 0.95),
		couleur_reflet = Color(1.0, 1.0, 1.0), force_brume = 0.0, echelle_taille = 40.0})
	var cartes: Array = []
	# Quelques grands nuages bien placés vers le fleuve (là où regarde la caméra au départ)...
	# Placés pour retrouver, depuis la caméra de départ, les nuages de l'image de gameplay :
	# un grand cumulus en haut un peu à gauche, un long nuage juste au-dessus de l'horizon
	# derrière le vapeur, un petit nuage entre les deux.
	for n in [[Vector3(-67, 78, -330), 85.0], [Vector3(14, 48, -450), 120.0], [Vector3(30, 88, -380), 22.0],
			[Vector3(-230, 70, -300), 40.0], [Vector3(230, 105, -290), 38.0]]:
		cartes.append([n[0], Vector3.UP, n[1] / 40.0, rng.randf(), 0.5])  # taille rangée / echelle_taille
	# ... et d'autres tout autour.
	for i in 12:
		var ang := TAU * i / 12.0 + rng.randf_range(-0.15, 0.15)
		var r := rng.randf_range(300, 420)
		if sin(ang) * r < -150.0:
			continue  # côté fleuve : le ciel reste dégagé (les grands nuages sont placés à la main)
		cartes.append([Vector3(cos(ang) * r, rng.randf_range(70, 170), sin(ang) * r), Vector3.UP,
			rng.randf_range(35, 70) / 40.0, rng.randf(), 0.5])
	var g := Node3D.new()
	g.name = "Nuages"
	add_child(g)
	var mi := _cartes(g, cartes, mat)
	mi.extra_cull_margin = 200.0


# --------------------------------------------------------------------------
# Le potager de tante Polly, entre la maison et le chemin
# --------------------------------------------------------------------------

func _potager() -> void:
	var g := _groupe("Potager", Vector3.ZERO)
	# Dans la cour de derrière, côté ouest (ép. 24 à 26) : rangs de tomates et de haricots sur tuteurs, choux entre eux.
	var milieu := POTAGER.get_center()
	_plan(g, POTAGER.size, Vector3(milieu.x, 0.025, milieu.y), m.terre_potager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var feuilles: Array = []
	var tomates: Array = []
	var nb_rangs := 7
	for r in nb_rangs:
		var z := POTAGER.position.y + 0.55 + r * (POTAGER.size.y - 1.1) / (nb_rangs - 1)
		_boite(g, Vector3(POTAGER.size.x - 0.4, 0.14, 0.5), Vector3(milieu.x, 0.05, z), m.terre_potager, Vector3.ZERO, 0.0)
		var x := POTAGER.position.x + 0.45
		while x < POTAGER.end.x - 0.3:
			var p := Vector3(x, 0.1, z + rng.randf_range(-0.06, 0.06))
			x += rng.randf_range(0.6, 0.75)
			if r % 3 == 1:  # choux et salades
				for k in 6:
					feuilles.append([p + Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.05, 0.22), rng.randf_range(-0.15, 0.15)),
						Vector3(rng.randf_range(-1, 1), 0.8, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.13, 0.19), rng.randf(), rng.randf()])
				continue
			var haut := rng.randf_range(1.1, 1.4)
			_cylindre(g, 0.02, 0.028, haut + 0.25, p + Vector3(0, haut * 0.5, 0), m.tuteur)
			for k in 10:
				var h := rng.randf_range(0.1, 1.0)
				var e := 0.34 * (1.15 - h)
				feuilles.append([p + Vector3(rng.randf_range(-e, e), h * haut, rng.randf_range(-e, e)),
					Vector3(rng.randf_range(-1, 1), 0.6, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.16, 0.23), rng.randf(), rng.randf()])
			if r % 3 == 0:
				for k in 4:
					tomates.append([p + Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(0.3, 0.85) * haut, rng.randf_range(-0.25, 0.25)),
						Vector3.UP, rng.randf_range(0.055, 0.08), rng.randf(), rng.randf()])
	# Un rang de tomates à tuteurs contre le mur arrière de l'annexe (le passage à z -24,3 reste libre).
	for i in 7:
		var p := Vector3(4.9 + i * 0.44, 0.05, -23.45)
		_cylindre(g, 0.018, 0.024, 1.2, p + Vector3(0, 0.55, 0), m.tuteur)
		for k in 9:
			var h := rng.randf_range(0.1, 1.0)
			feuilles.append([p + Vector3(rng.randf_range(-0.16, 0.16), h, rng.randf_range(-0.1, 0.1)),
				Vector3(rng.randf_range(-1, 1), 0.6, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.13, 0.18), rng.randf(), rng.randf()])
		for k in 4:
			tomates.append([p + Vector3(rng.randf_range(-0.16, 0.16), rng.randf_range(0.3, 0.9), rng.randf_range(-0.16, 0.05)),
				Vector3.UP, rng.randf_range(0.05, 0.075), rng.randf(), rng.randf()])
	_boite(g, Vector3(3.1, 0.12, 0.3), Vector3(6.2, 0.05, -23.45), m.terre_potager, Vector3.ZERO, 0.0)
	_cartes(g, feuilles, m.feuilles_potager)
	_cartes(g, tomates, m.fleur_rouge)
	# Petite clôture de branches côté cour ; on entre dans le potager par son bout, près de la remise.
	var xb := POTAGER.end.x + 0.12
	var z0 := POTAGER.position.y
	var z1 := POTAGER.end.y - 1.2
	for i in 9:
		_cylindre(g, 0.03, 0.04, 0.85, Vector3(xb, 0.42, lerpf(z0, z1, i / 8.0)), m.tuteur)
	for y: float in [0.35, 0.68]:
		_boite(g, Vector3(0.05, 0.05, z1 - z0), Vector3(xb, y, (z0 + z1) * 0.5), m.tuteur, Vector3.ZERO, 0.0)
	_collision(g, Vector3(0.12, 0.8, z1 - z0), Vector3(xb, 0.4, (z0 + z1) * 0.5))


# --------------------------------------------------------------------------
# Touffes d'herbe haute au bord du chemin
# --------------------------------------------------------------------------

func _touffes_herbe() -> void:
	var g := Node3D.new()
	g.name = "Touffes"
	add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var touffes: Array = []
	var fleurs := {m.fleur_jaune: [], m.fleur_blanche: [], m.fleur_rose: []}
	var couleurs_fleurs: Array = fleurs.keys()
	# 1) Bordure dense le long du chemin (plus d'herbe à droite, côté arbres).
	# Par bouquets, avec de l'herbe rase entre eux (en semis régulier, cela faisait un tapis).
	var bouquet := Vector3.ZERO
	var taille_bouquet := 0.4
	for i in 700:
		var cote := -1.0 if floori(i / 7.0) % 3 == 0 else 1.0
		if i % 7 != 0:
			var pb := bouquet + Vector3(rng.randfn(0.0, 0.32), 0, rng.randfn(0.0, 0.32))
			if absf(pb.x - X_CHEMIN) > LARGEUR_CHEMIN * 0.5 - 0.1:
				touffes.append([pb, Vector3.UP, taille_bouquet * rng.randf_range(0.6, 1.25), rng.randf(), rng.randf()])
			continue
		var ecart := rng.randf_range(0.1, 4.6 if cote > 0 else 0.5)
		ecart = ecart * ecart / (4.0 if cote > 0 else 0.5) if ecart > 0 else ecart  # plus serré au bord
		var x := X_CHEMIN + cote * (LARGEUR_CHEMIN * 0.5 + ecart)
		var z := rng.randf_range(Z_RIVE + 3.0, 10.0)
		if cote < 0 and z > -9.5:
			z = rng.randf_range(Z_RIVE + 3.0, -9.5)  # le long du jardin, la palissade suffit
		bouquet = Vector3(x, 0, z)
		taille_bouquet = rng.randf_range(0.28, 0.72)
	# Massifs hauts au pied des grands arbres, sur le bord droit du chemin (image de gameplay).
	for i in 16:
		var o := Vector2(X_CHEMIN + LARGEUR_CHEMIN * 0.5 + rng.randf_range(0.5, 2.6), rng.randf_range(-2.5, 6.5))
		var t := rng.randf_range(0.45, 0.95)
		for k in 9:
			touffes.append([Vector3(o.x + rng.randfn(0.0, 0.26), 0, o.y + rng.randfn(0.0, 0.26)), Vector3.UP, t * rng.randf_range(0.55, 1.1), rng.randf(), rng.randf()])
	# 2) Pied des palissades et touffes éparses dans les prés.
	for i in 500:
		var p := Vector3(rng.randf_range(-24, 32), 0, rng.randf_range(Z_RIVE + 3.0, 20.0))
		if absf(p.x - X_CHEMIN) < LARGEUR_CHEMIN * 0.5 + 0.2 or (absf(p.z - 13.0) < 3.8):
			continue  # pas sur le chemin ni sur la rue
		if p.x > -9.8 and p.x < 12.3 and p.z > -25.8 and p.z < 9.5:
			continue  # ni dans le jardin, ni dans la cour, ni dans la maison
		if GRANGE_COUR.grow(0.4).has_point(Vector2(p.x, p.z)):
			continue
		touffes.append([p, Vector3.UP, rng.randf_range(0.25, 0.55), rng.randf(), rng.randf()])
	# 3) Des fleurs parmi les herbes du bord du chemin.
	for i in 95:
		var cote := -1.0 if i % 4 == 0 else 1.0
		var x := X_CHEMIN + cote * (LARGEUR_CHEMIN * 0.5 + rng.randf_range(0.2, 3.5 if cote > 0 else 0.6))
		var z := rng.randf_range(Z_RIVE + 3.0, 10.0)
		if cote < 0 and z > -9.5:
			continue
		var mat: Material = couleurs_fleurs[0 if rng.randf() < 0.55 else (1 if rng.randf() < 0.6 else 2)]
		fleurs[mat].append([Vector3(x, rng.randf_range(0.12, 0.32), z), Vector3.UP, rng.randf_range(0.05, 0.08), rng.randf(), rng.randf()])
	# 4) Plate-bande le long de la palissade, côté jardin (image de gameplay) : herbes et fleurs rouges/roses.
	var fleurs_rouges: Array = []
	for i in 260:
		var z := rng.randf_range(-25.0, 7.8)
		if z > Z_OUVERTURE_FOND - 0.2 and z < Z_OUVERTURE_PRES + 0.2:
			continue
		var x := x_palissade(z) - rng.randf_range(0.15, 1.2)
		var touffe := [Vector3(x, 0, z), Vector3.UP, rng.randf_range(0.35, 0.8), rng.randf(), rng.randf()]
		if z < Z_BARRIERE:
			continue  # la ruelle est en terre battue d'un bord à l'autre
		touffes.append(touffe)
		if i % 3 == 0:
			fleurs_rouges.append([Vector3(x + rng.randf_range(-0.2, 0.2), rng.randf_range(0.3, 0.75), z), Vector3.UP,
				rng.randf_range(0.05, 0.08), rng.randf(), rng.randf()])
	_cartes(g, _au_sec(fleurs_rouges), m.fleur_rouge)
	# 5) Plantes feuillues basses (fougères, petits buissons) au bord droit du chemin (image de gameplay).
	var plantes: Array = []
	for i in 70:
		var x := X_CHEMIN + LARGEUR_CHEMIN * 0.5 + rng.randf_range(0.4, 6.0)
		var z := rng.randf_range(Z_RIVE + 4.0, 9.0)
		var t := rng.randf_range(0.6, 1.1)
		if z < -5.0 and x < 21.5:
			continue  # image de gameplay : herbe rase au bout du chemin, on voit le sable et l'eau
		for k in 6:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.0), rng.randf_range(-1, 1)).normalized()
			plantes.append([Vector3(x, 0.12 * t, z) + d * Vector3(0.28, 0.3, 0.28) * t, d, rng.randf_range(0.14, 0.2) * t,
				rng.randf(), rng.randf()])
	_cartes(g, _au_sec(plantes), m.feuilles_bas)
	_cartes(g, _au_sec(touffes, 0.8), m.herbe_haute)
	for mat in fleurs:
		_cartes(g, _au_sec(fleurs[mat]), mat)


## Retire les plantes qui tomberaient dans l'eau ou sur la plage ; « eclaircir » : part d'herbe haute retirée au bout du chemin.
func _au_sec(plantes: Array, eclaircir := 0.0) -> Array:
	return plantes.filter(func(c: Array) -> bool:
		var p: Vector3 = c[0]
		if p.z < rive(p.x) + 2.0 or QuartierBois._sur_sentier(Vector2(p.x, p.z), 0.8):
			return false
		for q: Vector2 in PIEDS_FILLETTES:
			if q.distance_to(Vector2(p.x, p.z)) < 0.55:
				return false
		return not (p.z < -5.0 and p.x > X_CHEMIN and p.x < 21.5 and c[3] < eclaircir))


## Fissures et petits cailloux sur le chemin de terre (image de gameplay : sol craquelé, cailloux gris).
func _details_chemin() -> void:
	var g := Node3D.new()
	g.name = "DetailsChemin"
	add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var caillou := Materiaux.decor(Color(0.80, 0.70, 0.57), {ligne = 0.008, force_pinceau = 0.1, teinte_ombre = Color(0.72, 0.66, 0.66)})
	var fissure := Materiaux.decor(Color(0.68, 0.53, 0.37), {ligne = 0.0, force_pinceau = 0.0, teinte_ombre = Color(0.7, 0.65, 0.65)})
	for i in 150:
		var x := X_CHEMIN + rng.randf_range(-LARGEUR_CHEMIN * 0.5, LARGEUR_CHEMIN * 0.5)
		var z := rng.randf_range(Z_RIVE + 4.0, 11.0)
		var r := rng.randf_range(0.022, 0.06)
		var mi := _mesh(g, _sphere(r, 8, 4), caillou, Vector3(x, r * 0.25, z), Vector3(0, rng.randf_range(0, 360), 0),
			Vector3(rng.randf_range(1.0, 1.5), 0.5, 1.0))
		mi.name = "Caillou"
	# Fissures : dessinées dans le sol depuis le 22/12/2026 (decor.gdshader) ; anciennes baguettes, gardées à 0.
	for i in 0:
		var p := Vector3(X_CHEMIN + rng.randf_range(-LARGEUR_CHEMIN * 0.45, LARGEUR_CHEMIN * 0.45), 0.024,
			rng.randf_range(Z_RIVE + 5.0, 10.0))
		var ang := rng.randf_range(0.0, PI)
		for k in 3:
			var l := rng.randf_range(0.15, 0.4)
			var d := Vector3(cos(ang), 0, sin(ang))
			_boite(g, Vector3(l, 0.01, 0.014), p + d * l * 0.5, fissure, Vector3(0, -rad_to_deg(ang), 0), 0.0)
			p += d * l
			ang += rng.randf_range(-0.6, 0.6)


## Une langue de terre boisée sur l'autre rive (image de gameplay : arbres et verdure au bord de l'eau).
func _rive_en_face(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var terre := Materiaux.decor(Color(0.52, 0.66, 0.34), {ligne = 0.0, force_pinceau = 0.15, taille_pinceau = 3.0,
		douceur = 0.3, force_brume = 0.35, brume_debut = 40.0, brume_fin = 300.0})
	var arbre := Materiaux.decor(Color(0.30, 0.50, 0.28), {relief = 1.4, frequence_relief = 0.4, ligne = 0.0,
		couleur_reflet = C_REFLET_FEUILLE, force_reflet = 0.4, taille_pinceau = 3.0, ombre_irreguliere = 0.6,
		force_brume = 0.35, brume_debut = 40.0, brume_fin = 300.0, teinte_ombre = Color(0.70, 0.80, 0.74)})
	# Deux langues de terre : une à droite derrière le bateau, une plus loin à gauche.
	for rive in [[Vector3(84, 0.0, -148), Vector3(40, 1.0, 14)], [Vector3(-70, 0.0, -150), Vector3(60, 1.0, 16)]]:
		var c: Vector3 = rive[0]
		var r: Vector3 = rive[1]
		_mesh(parent, _sphere(1.0, 20, 6), terre, c + Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(r.x, 1.1, r.z))
		for i in 14:
			var a := rng.randf_range(0.0, TAU)
			var d := sqrt(rng.randf_range(0.0, 1.0)) * 0.8
			var p := c + Vector3(cos(a) * r.x * d, 0.0, sin(a) * r.z * d)
			var rayon := rng.randf_range(3.5, 6.5)
			_mesh(parent, _sphere(rayon, 14, 7), arbre, p + Vector3(0, rayon * 0.75, 0), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))


# --------------------------------------------------------------------------
# Le Mississippi au bout du chemin : plage, eau, bateau à vapeur
# --------------------------------------------------------------------------

## L'eau, le sable et le mur invisible de l'anse, en suivant rive(x).
func _anse(g: Node3D, eau: Material) -> void:
	var st_eau := SurfaceTool.new()
	var st_sable := SurfaceTool.new()
	for st: SurfaceTool in [st_eau, st_sable]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
	var n := 90
	var large := func(x: float) -> float: return 2.3 + sin(x * 1.7) * 0.3 + sin(x * 3.9 + 1.0) * 0.18 + sin(x * 0.6) * 0.5  # bord de plage irrégulier
	for i in n:
		var x0 := lerpf(ANSE_X0, ANSE_X1, i / float(n))
		var x1 := lerpf(ANSE_X0, ANSE_X1, (i + 1) / float(n))
		_bande(st_eau, x0, x1, rive(x0), rive(x1), Z_RIVE, Z_RIVE, 0.05)
		_bande(st_sable, x0, x1, rive(x0) + large.call(x0), rive(x1) + large.call(x1), rive(x0) - 0.5, rive(x1) - 0.5, 0.022)
	# Indexés comme les plans de Godot : sinon Fusion les mélange mal et ils disparaissent.
	st_eau.index()
	st_sable.index()
	_mesh(g, st_eau.commit(), eau, Vector3.ZERO)
	_mesh(g, st_sable.commit(), m.sable, Vector3.ZERO)
	var pas := 12
	for i in pas:
		var a := lerpf(ANSE_X0, ANSE_X1, i / float(pas))
		var b := lerpf(ANSE_X0, ANSE_X1, (i + 1) / float(pas))
		var d := Vector2(b - a, rive(b) - rive(a))
		_collision(g, Vector3(d.length() + 0.4, 3, 0.6), Vector3((a + b) * 0.5, 1.5, (rive(a) + rive(b)) * 0.5 - 0.1),
			Vector3(0, -rad_to_deg(d.angle()), 0))


## Un morceau de ruban posé à plat, de x0 à x1 : bord proche (za0, za1), bord lointain (zb0, zb1).
func _bande(st: SurfaceTool, x0: float, x1: float, za0: float, za1: float, zb0: float, zb1: float, y: float) -> void:
	for p: Vector2 in [Vector2(x0, za0), Vector2(x0, zb0), Vector2(x1, zb1), Vector2(x0, za0), Vector2(x1, zb1), Vector2(x1, za1)]:
		st.add_vertex(Vector3(p.x, y, p.y))


func _fleuve() -> void:
	var g := _groupe("Fleuve", Vector3.ZERO)
	_plan(g, Vector2(260, 7.0), Vector3(0, 0.012, Z_RIVE + 2.0), m.sable)  # pas plus long que la pelouse : il dépassait au loin
	var eau := ShaderMaterial.new()
	eau.shader = SHADER_EAU
	eau.set_shader_parameter("z_rive", Z_RIVE)
	_plan(g, Vector2(700, 300), Vector3(0, 0.05, Z_RIVE - 150.0), eau)
	_rive_en_face(g)
	# Mur invisible : Tom ne peut pas entrer dans le fleuve (pour l'instant !).
	# (Le ponton du débarcadère laisse une ouverture dans le mur.)
	var ouv := QuartierFleuve.ouverture_mur()
	_collision(g, Vector3(160.0 + ANSE_X0, 3, 1), Vector3((ANSE_X0 - 160.0) * 0.5, 1.5, Z_RIVE - 0.2))
	_collision(g, Vector3(ouv.x - ANSE_X1, 3, 1), Vector3((ouv.x + ANSE_X1) * 0.5, 1.5, Z_RIVE - 0.2))
	_anse(g, eau)
	_collision(g, Vector3(160.0 - ouv.y, 3, 1), Vector3((ouv.y + 160.0) * 0.5, 1.5, Z_RIVE - 0.2))
	if not Engine.is_editor_hint():
		var bateau := BateauVapeur.new()
		bateau.name = "Bateau"
		bateau.position = Vector3(37.5, 0, Z_RIVE - 88.0)
		bateau.vitesse = 0.3
		add_child(bateau)


# --------------------------------------------------------------------------
# Petites fonctions de construction
# --------------------------------------------------------------------------

## Un groupe d'objets « solides » (on ne passe pas à travers).
func _groupe(nom: String, pos: Vector3, rot_y := 0.0) -> StaticBody3D:
	var g := StaticBody3D.new()
	g.name = nom
	g.position = pos
	g.rotation_degrees.y = rot_y
	add_child(g)
	return g


## Un repère dont l'axe X va de a vers b (pour les palissades et garde-corps).
func _segment(parent: Node3D, a: Vector3, b: Vector3) -> StaticBody3D:
	var n := StaticBody3D.new()
	n.position = a
	var d := b - a
	n.rotation.y = atan2(-d.z, d.x)
	parent.add_child(n)
	return n


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3,
		rot_deg := Vector3.ZERO, echelle := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = echelle
	parent.add_child(mi)
	return mi


## Boîte. « ligne » < 0 : garde le contour du matériau ; 0 : sans contour (petits détails).
func _boite(parent: Node3D, taille: Vector3, pos: Vector3, mat: Material,
		rot_deg := Vector3.ZERO, ligne := -1.0) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = taille
	var mat_final := mat
	if ligne == 0.0 and mat is ShaderMaterial and mat.next_pass:
		# Même matériau sans contour (gardé en mémoire pour pouvoir fusionner).
		if not _sans_contour.has(mat):
			var copie: ShaderMaterial = mat.duplicate()
			copie.next_pass = null
			_sans_contour[mat] = copie
		mat_final = _sans_contour[mat]
	return _mesh(parent, b, mat_final, pos, rot_deg)


func _cylindre(parent: Node3D, r_haut: float, r_bas: float, h: float, pos: Vector3,
		mat: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_haut
	c.bottom_radius = r_bas
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	return _mesh(parent, c, mat, pos, rot_deg)


## Un tronçon (cylindre qui s'amincit) qui va du point a au point b.
func _tige(parent: Node3D, a: Vector3, b: Vector3, r_a: float, r_b: float, mat: Material) -> MeshInstance3D:
	var d := b - a
	var mi := _cylindre(parent, r_b, r_a, d.length(), (a + b) * 0.5, mat)
	var axe := Vector3.UP.cross(d.normalized())
	if axe.length() > 0.001:
		mi.basis = Basis(axe.normalized(), Vector3.UP.angle_to(d.normalized()))
	return mi


func _plan(parent: Node3D, taille: Vector2, pos: Vector3, mat: Material) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.size = taille
	return _mesh(parent, p, mat, pos)


func _sphere(r: float, segments := 14, anneaux := 7) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segments
	s.rings = anneaux
	return s


func _collision(parent: Node3D, taille: Vector3, pos: Vector3, rot_deg := Vector3.ZERO) -> void:
	var forme := BoxShape3D.new()
	forme.size = taille
	var cs := CollisionShape3D.new()
	cs.shape = forme
	cs.position = pos
	cs.rotation_degrees = rot_deg
	# Godot ignore sans rien dire une forme qui n'est pas l'enfant DIRECT d'un corps : posée sur un simple repère (balles de coton,
	# caisses, tonneaux de Huck, troncs tombés), on passait au travers. On remonte jusqu'au corps en gardant la position.
	var corps: Node = parent
	while corps is Node3D and not corps is CollisionObject3D:
		cs.transform = corps.transform * cs.transform
		corps = corps.get_parent()
	if corps is CollisionObject3D:
		parent = corps
	parent.add_child(cs)
