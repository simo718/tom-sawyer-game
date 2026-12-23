@tool
class_name ModelePersonnage
extends RefCounted
## Fabrique un personnage (Tom, Huck, les villageois) à partir d'une « tenue ».
##
## C'est le même principe que l'ancien Tom : des formes simples, en aplats de couleur
## avec un trait d'encre, en attendant de vrais modèles 3D. Un seul fabricant pour
## tout le monde, et une seule animation de marche partagée.
##
## Tenue (toutes les clés sont facultatives) :
##   peau, cheveux, haut, bas            : couleurs
##   style_cheveux : "boucles" (Tom), "meches" (Huck), "court", "chignon", "tresses"
##   type_bas      : "pantalon", "salopette", "jupe" (longue), "robe" (mi-mollet)
##   pantalon_long : true = jusqu'aux chevilles (adultes)
##   bretelles     : "", "une", "croisees" (en X dans le dos)
##   manches       : "longues", "retroussees"
##   chapeau       : "" ou "paille", "cabosse", "feutre", "capeline"
##   couleur_chapeau, ruban (couleur du ruban, facultatif)
##   tablier       : couleur (ou absent)
##   chaussures    : couleur (ou absent = pieds nus)
##   echelle       : taille globale (1 = Tom)   tete : taille de la tête (adultes ~0.85)
##   barbe         : couleur (ou absent)

const NOIR := Color(0.08, 0.05, 0.05)
const BLANC_OEIL := Color(0.99, 0.98, 0.96)
const BOUCHE := Color(0.50, 0.17, 0.13)
const JOUES := Color(0.94, 0.50, 0.46)


## Construit le modèle sous « parent ». Renvoie les pièces mobiles pour l'animation.
static func construire(parent: Node3D, t: Dictionary) -> Dictionary:
	var peau_c: Color = t.get("peau", Color(0.98, 0.79, 0.63))
	var cheveux_c: Color = t.get("cheveux", Color(0.47, 0.21, 0.13))
	var haut_c: Color = t.get("haut", Color(0.87, 0.71, 0.46))
	var bas_c: Color = t.get("bas", Color(0.15, 0.24, 0.64))
	var type_bas: String = t.get("type_bas", "pantalon")
	var jupe := type_bas == "jupe" or type_bas == "robe"

	var peau := Materiaux.personnage(peau_c)
	var cheveux := Materiaux.personnage(cheveux_c)
	var haut := Materiaux.personnage(haut_c)
	var bas := Materiaux.personnage(bas_c)

	var modele := Node3D.new()
	modele.name = "Modele"
	var ech: float = t.get("echelle", 1.0)
	modele.scale = Vector3(ech * float(t.get("largeur", 1.0)), ech, ech)  # « largeur » : garçon rond, homme costaud
	parent.add_child(modele)

	# --- Jambes (pivot à la hanche) ---
	var jambe_g := _pivot(modele, Vector3(-0.075, 0.64, 0.0))
	var jambe_d := _pivot(modele, Vector3(0.075, 0.64, 0.0))
	var long: bool = t.get("pantalon_long", false)
	var chaussure: Material = Materiaux.personnage(t["chaussures"]) if t.has("chaussures") else peau
	var revers := Materiaux.personnage(bas_c.darkened(0.12))
	for j in [jambe_g, jambe_d]:
		if jupe:
			# Sous la jupe : juste les mollets et les pieds.
			_forme(j, _cylindre(0.04, 0.036, 0.36), peau, Vector3(0, -0.44, 0))
		elif long:
			_forme(j, _sphere(0.074), bas, Vector3.ZERO)
			_forme(j, _cylindre(0.07, 0.066, 0.6), bas, Vector3(0, -0.3, 0))
		else:
			_forme(j, _sphere(0.074), bas, Vector3.ZERO)
			_forme(j, _cylindre(0.073, 0.08, 0.44), bas, Vector3(0, -0.21, 0))
			_forme(j, _cylindre(0.084, 0.084, 0.035), revers, Vector3(0, -0.43, 0))
			_forme(j, _cylindre(0.041, 0.035, 0.19), peau, Vector3(0, -0.53, 0))
		_forme(j, _capsule(0.043, 0.2), chaussure, Vector3(0, -0.6, -0.045), Vector3(90, 0, 0), Vector3(1.1, 1, 0.75))

	# --- Bassin, jupe, buste ---
	if jupe:
		var bas_jupe := 0.04 if type_bas == "jupe" else 0.3
		var h := 0.8 - bas_jupe
		_forme(modele, _cylindre(0.14, 0.3 if type_bas == "jupe" else 0.25, h), bas, Vector3(0, bas_jupe + h * 0.5, 0), Vector3.ZERO, Vector3(1, 1, 0.9))
	else:
		_forme(modele, _sphere(0.15), bas, Vector3(0, 0.66, 0), Vector3.ZERO, Vector3(1, 0.6, 0.82))
		_forme(modele, _cylindre(0.135, 0.15, 0.16), bas, Vector3(0, 0.72, 0), Vector3.ZERO, Vector3(1, 1, 0.82))
	_forme(modele, _cylindre(0.15, 0.142, 0.06), haut, Vector3(0, 0.8, 0), Vector3.ZERO, Vector3(1, 1, 0.82))
	_forme(modele, _cylindre(0.145, 0.132, 0.26), haut, Vector3(0, 0.92, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	_forme(modele, _capsule(0.075, 0.36), haut, Vector3(0, 1.03, 0), Vector3(0, 0, 90), Vector3(1, 1, 0.85))

	if t.has("gilet"):
		# Gilet par-dessus la chemise (shérif, adjoint, Joe Harper) ; « etoile » = insigne doré sur le côté gauche.
		var mat_gilet := Materiaux.personnage(t["gilet"])
		_forme(modele, _cylindre(0.157, 0.148, 0.27), mat_gilet, Vector3(0, 0.915, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
		if t.has("etoile"):
			var mat_etoile := Materiaux.personnage(t["etoile"], 0.0)
			_forme(modele, _sphere(0.032), mat_etoile, Vector3(0.075, 0.98, -0.128), Vector3.ZERO, Vector3(1, 1, 0.22))
			_forme(modele, _boite(Vector3(0.012, 0.075, 0.012)), mat_etoile, Vector3(0.075, 0.98, -0.134), Vector3(0, 0, 0))
			_forme(modele, _boite(Vector3(0.075, 0.012, 0.012)), mat_etoile, Vector3(0.075, 0.98, -0.134), Vector3(0, 0, 0))

	if type_bas == "salopette":
		# Bavette devant et dans le dos, deux bretelles droites (Huck).
		_forme(modele, _boite(Vector3(0.19, 0.2, 0.02)), bas, Vector3(0, 0.88, -0.122))
		_forme(modele, _boite(Vector3(0.19, 0.12, 0.02)), bas, Vector3(0, 0.84, 0.122))
		for s in [-1.0, 1.0]:
			_forme(modele, _boite(Vector3(0.04, 0.24, 0.014)), bas, Vector3(s * 0.07, 1.0, -0.12))
			_forme(modele, _boite(Vector3(0.04, 0.24, 0.014)), bas, Vector3(s * 0.07, 0.96, 0.12))
			_forme(modele, _boite(Vector3(0.04, 0.02, 0.24)), bas, Vector3(s * 0.07, 1.11, 0.0))
	match t.get("bretelles", ""):
		"une":
			var b1 := Materiaux.personnage(bas_c, 0.012)
			_forme(modele, _boite(Vector3(0.042, 0.32, 0.014)), b1, Vector3(0.062, 0.92, -0.118))
			_forme(modele, _boite(Vector3(0.042, 0.32, 0.014)), b1, Vector3(0.062, 0.92, 0.118))
			_forme(modele, _boite(Vector3(0.042, 0.02, 0.17)), b1, Vector3(0.062, 1.1, 0.0))
		"croisees":
			var b2 := Materiaux.personnage(bas_c, 0.012)
			for s in [-1.0, 1.0]:
				# Devant : droites. Dans le dos : en X.
				_forme(modele, _boite(Vector3(0.042, 0.32, 0.014)), b2, Vector3(s * 0.07, 0.92, -0.118))
				_forme(modele, _boite(Vector3(0.042, 0.36, 0.014)), b2, Vector3(0, 0.93, 0.12), Vector3(0, 0, s * 24.0))
				_forme(modele, _boite(Vector3(0.042, 0.02, 0.2)), b2, Vector3(s * 0.075, 1.1, 0.0))

	if t.has("tablier"):
		var tab := Materiaux.personnage(t["tablier"])
		_forme(modele, _boite(Vector3(0.26, 0.42, 0.02)), tab, Vector3(0, 0.55, -0.2), Vector3(-14, 0, 0))
		_forme(modele, _boite(Vector3(0.18, 0.2, 0.02)), tab, Vector3(0, 0.9, -0.125))

	# --- Bras (pivot à l'épaule) ---
	var bras_g := _pivot(modele, Vector3(-0.18, 1.02, 0.0))
	var bras_d := _pivot(modele, Vector3(0.18, 1.02, 0.0))
	bras_g.rotation.z = -0.12
	bras_d.rotation.z = 0.12
	var retroussees: bool = t.get("manches", "longues") == "retroussees"
	for b in [bras_g, bras_d]:
		_forme(b, _sphere(0.058), haut, Vector3(0, -0.01, 0))
		if retroussees:
			_forme(b, _cylindre(0.056, 0.064, 0.2), haut, Vector3(0, -0.11, 0))
			_forme(b, _cylindre(0.068, 0.068, 0.05), haut, Vector3(0, -0.22, 0))
			_forme(b, _cylindre(0.038, 0.044, 0.18), peau, Vector3(0, -0.31, 0))
		else:
			_forme(b, _cylindre(0.052, 0.066, 0.34), haut, Vector3(0, -0.18, 0))
			_forme(b, _cylindre(0.044, 0.05, 0.04), haut, Vector3(0, -0.37, 0))
		_forme(b, _sphere(0.045), peau, Vector3(0, -0.43, -0.005), Vector3.ZERO, Vector3(0.8, 1.25, 0.95))

	# Cou et col.
	_forme(modele, _cylindre(0.045, 0.045, 0.1), peau, Vector3(0, 1.12, 0))
	_forme(modele, _cylindre(0.066, 0.08, 0.07), haut, Vector3(0, 1.1, 0))

	# --- Tête ---
	var tete := _pivot(modele, Vector3(0, 1.27, 0))
	tete.scale = Vector3.ONE * float(t.get("tete", 1.0))
	_forme(tete, _sphere(0.17), peau, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.03, 0.95))
	for s in [-1.0, 1.0]:
		_forme(tete, _sphere(0.04), peau, Vector3(s * 0.165, -0.01, 0.01), Vector3.ZERO, Vector3(0.6, 1, 1))
	_cheveux(tete, t.get("style_cheveux", "boucles"), cheveux, cheveux_c)
	_visage(tete, peau_c, cheveux_c, t)
	_chapeau(tete, t)

	var pieces := {modele = modele, jambe_g = jambe_g, jambe_d = jambe_d,
		bras_g = bras_g, bras_d = bras_d, tete = tete, phase = 0.0, temps = randf() * 10.0}
	# Optimisation : chaque partie mobile est fusionnée par matériau.
	for p in [modele, jambe_g, jambe_d, bras_g, bras_d, tete]:
		Fusion.fusionner_personnage(p, false)
	return pieces


static func _cheveux(tete: Node3D, style: String, mat: Material, couleur: Color) -> void:
	# Calotte commune.
	_forme(tete, _sphere(0.18), mat, Vector3(0, 0.075, 0.035))
	match style:
		"boucles":
			var meches := [
				[Vector3(0, 0.19, -0.05), 0.085], [Vector3(-0.09, 0.16, -0.1), 0.075], [Vector3(0.09, 0.16, -0.1), 0.075],
				[Vector3(-0.03, 0.17, -0.12), 0.07], [Vector3(-0.16, 0.1, -0.02), 0.08], [Vector3(0.16, 0.1, -0.02), 0.08],
				[Vector3(-0.19, 0.05, 0.05), 0.07], [Vector3(0.19, 0.05, 0.05), 0.07], [Vector3(-0.14, 0.0, 0.1), 0.075],
				[Vector3(0.14, 0.0, 0.1), 0.075], [Vector3(0, 0.06, 0.17), 0.085], [Vector3(-0.09, 0.15, 0.12), 0.08],
				[Vector3(0.09, 0.15, 0.12), 0.08], [Vector3(0, 0.23, 0.05), 0.08], [Vector3(-0.11, 0.22, 0.0), 0.065],
				[Vector3(0.11, 0.22, 0.0), 0.065], [Vector3(0, -0.04, 0.14), 0.075], [Vector3(-0.09, -0.05, 0.12), 0.07],
				[Vector3(0.09, -0.05, 0.12), 0.07],
			]
			for m in meches:
				_forme(tete, _sphere(m[1]), mat, m[0])
		"meches":
			# Cheveux noirs mi-longs en mèches pointues (Huck) : frange + mèches qui tombent.
			for i in 9:
				var a := lerpf(-PI * 0.55, PI * 0.55, i / 8.0)
				var p := Vector3(sin(a) * 0.17, -0.06, cos(a) * 0.15 + 0.02)
				_forme(tete, _capsule(0.04, 0.2), mat, p, Vector3(cos(a) * -12.0, 0, sin(a) * 14.0))
			for x in [-0.08, 0.0, 0.08]:
				_forme(tete, _capsule(0.035, 0.12), mat, Vector3(x, 0.08, -0.14), Vector3(-25, 0, x * 120.0))
		"chignon":
			_forme(tete, _sphere(0.085), mat, Vector3(0, 0.1, 0.17))
		"tresses":
			for s in [-1.0, 1.0]:
				_forme(tete, _capsule(0.035, 0.26), mat, Vector3(s * 0.15, -0.16, 0.06), Vector3(0, 0, s * 8.0))
				_forme(tete, _sphere(0.03), Materiaux.personnage(couleur.lightened(0.5), 0.0), Vector3(s * 0.16, -0.29, 0.06))
		_:
			pass


static func _visage(tete: Node3D, peau_c: Color, cheveux_c: Color, t: Dictionary) -> void:
	var blanc := Materiaux.personnage(BLANC_OEIL, 0.0)
	var noir := Materiaux.personnage(NOIR, 0.0)
	var sourcil := Materiaux.personnage(cheveux_c.darkened(0.3), 0.0)
	var joue := Materiaux.personnage(JOUES, 0.0)
	for s in [-1.0, 1.0]:
		_forme(tete, _sphere(0.03), blanc, Vector3(s * 0.06, -0.03, -0.149), Vector3(0, -s * 20.0, 0), Vector3(0.85, 1.55, 0.4))
		_forme(tete, _sphere(0.021), noir, Vector3(s * 0.055, -0.04, -0.158), Vector3(0, -s * 20.0, 0), Vector3(0.95, 1.4, 0.45))
		_forme(tete, _boite(Vector3(0.06, 0.016, 0.02)), sourcil, Vector3(s * 0.066, 0.04, -0.148), Vector3(0, -s * 20.0, -s * 8.0))
		_forme(tete, _sphere(0.036), joue, Vector3(s * 0.1, -0.07, -0.108), Vector3(0, -s * 42.0, 0), Vector3(1, 0.65, 0.3))
	_forme(tete, _sphere(0.024), Materiaux.personnage(peau_c, 0.006), Vector3(0, -0.075, -0.165))
	_forme(tete, _boite(Vector3(0.05, 0.01, 0.012)), Materiaux.personnage(BOUCHE, 0.0), Vector3(0, -0.115, -0.12))
	if t.has("moustache"):
		var mat_m := Materiaux.personnage(t["moustache"], 0.0)
		for s in [-1.0, 1.0]:
			_forme(tete, _capsule(0.016, 0.085), mat_m, Vector3(s * 0.036, -0.098, -0.158), Vector3(0, 0, 90 - s * 14.0), Vector3(1, 1, 0.8))
	if t.has("barbe"):
		_forme(tete, _sphere(0.12), Materiaux.personnage(t["barbe"]), Vector3(0, -0.12, -0.06), Vector3.ZERO, Vector3(1.1, 0.8, 0.8))


static func _chapeau(tete: Node3D, t: Dictionary) -> void:
	var forme: String = t.get("chapeau", "")
	if forme == "":
		return
	var mat := Materiaux.personnage(t.get("couleur_chapeau", Color(0.95, 0.78, 0.30)))
	var ruban: Material = Materiaux.personnage(t["ruban"], 0.008) if t.has("ruban") else null
	match forme:
		"paille":
			# Grand chapeau de paille jaune, bord large, ruban brun (Tom).
			_forme(tete, _cylindre(0.33, 0.33, 0.022), mat, Vector3(0, 0.15, 0.02), Vector3(-5, 0, 0))
			_forme(tete, _cylindre(0.14, 0.165, 0.15), mat, Vector3(0, 0.23, 0.03), Vector3(-5, 0, 0))
			_forme(tete, _sphere(0.14), mat, Vector3(0, 0.3, 0.03), Vector3.ZERO, Vector3(1, 0.3, 1))
			if ruban:
				_forme(tete, _cylindre(0.168, 0.17, 0.045), ruban, Vector3(0, 0.185, 0.026), Vector3(-5, 0, 0))
		"cabosse":
			# Vieux chapeau mou, bord tombant et calotte cabossée (Huck).
			_forme(tete, _cylindre(0.3, 0.3, 0.02), mat, Vector3(0, 0.15, 0.0), Vector3(-10, 0, 7))
			_forme(tete, _cylindre(0.13, 0.17, 0.15), mat, Vector3(0.01, 0.23, 0.01), Vector3(-6, 0, -6))
			_forme(tete, _sphere(0.13), mat, Vector3(0.02, 0.3, 0.0), Vector3(0, 0, 12), Vector3(1, 0.4, 1))
			if ruban:
				_forme(tete, _cylindre(0.172, 0.174, 0.035), ruban, Vector3(0.0, 0.175, 0.01), Vector3(-6, 0, -6))
		"feutre":
			_forme(tete, _cylindre(0.24, 0.24, 0.02), mat, Vector3(0, 0.16, 0.01))
			_forme(tete, _cylindre(0.13, 0.15, 0.17), mat, Vector3(0, 0.25, 0.01))
			if ruban:
				_forme(tete, _cylindre(0.152, 0.152, 0.035), ruban, Vector3(0, 0.185, 0.01))
		"casquette":
			# Casquette à visière (Joe Harper, Ben Rogers) ; « ruban » = bandeau.
			_forme(tete, _sphere(0.2), mat, Vector3(0, 0.13, 0.03), Vector3.ZERO, Vector3(1, 0.85, 1))
			_forme(tete, _boite(Vector3(0.21, 0.018, 0.12)), mat, Vector3(0, 0.1, -0.195), Vector3(-12, 0, 0))
			if ruban:
				_forme(tete, _cylindre(0.19, 0.19, 0.03), ruban, Vector3(0, 0.1, 0.03))
		"capeline":
			# Capeline de paille portée en arrière (petite fille).
			_forme(tete, _cylindre(0.27, 0.27, 0.02), mat, Vector3(0, 0.16, 0.04), Vector3(-22, 0, 0))
			_forme(tete, _sphere(0.15), mat, Vector3(0, 0.17, 0.05), Vector3(-22, 0, 0), Vector3(1, 0.55, 1))
			if ruban:
				_forme(tete, _cylindre(0.155, 0.155, 0.03), ruban, Vector3(0, 0.18, 0.05), Vector3(-22, 0, 0))


# --------------------------------------------------------------------------
# Modèle fabriqué par Blender (outils/blender/*.py -> modeles/*.glb)
# --------------------------------------------------------------------------

## Épaisseur du trait selon le nom du matériau donné dans Blender.
const TRAITS := {"trait": 0.03, "trait_fin": 0.016, "sans_trait": 0.0}


## Charge un modèle .glb fait avec Blender. Il contient les parties « corps »,
## « jambe_g », « jambe_d », « bras_g », « bras_d », « tete », chacune posée à son pivot :
## l'animation de marche reste exactement la même qu'avec les formes simples.
## Le chapeau (noeud « chapeau_tom ») peut être caché.
const PARTIES_PERSONNAGE := ["corps", "jambe_g", "jambe_d", "bras_g", "bras_d", "tete"]


static func charger(parent: Node3D, chemin: String, avec_chapeau := true,
		noms: Array = PARTIES_PERSONNAGE) -> Dictionary:
	var scene: Node3D = load(chemin).instantiate()
	var modele := Node3D.new()
	modele.name = "Modele"
	parent.add_child(modele)
	var pieces := {modele = modele, phase = 0.0, temps = randf() * 10.0}
	for nom in noms:
		var n: Node3D = scene.find_child(nom, true, false)
		var t := n.transform
		n.get_parent().remove_child(n)
		n.owner = null
		modele.add_child(n)
		n.transform = t
		pieces[nom] = n
	# Articulations (si le modèle en a) : l'avant-bras suit le bras, le mollet suit la cuisse.
	var articulations := {}
	for cote in ["g", "d"]:
		for paire in [["avant_bras_", "bras_"], ["mollet_", "jambe_"]]:
			var n: Node3D = scene.find_child(paire[0] + cote, true, false)
			var haut: Node3D = pieces.get(paire[1] + cote)
			if n == null or haut == null:
				continue
			var t := haut.transform.affine_inverse() * n.transform
			n.get_parent().remove_child(n)
			n.owner = null
			haut.add_child(n)
			n.transform = t
			pieces[paire[0] + cote] = n
			articulations[paire[0] + cote] = n
	scene.free()
	var chapeau: Node3D = pieces.tete.find_child("chapeau_*", true, false)
	var a_part: Array = [chapeau] + articulations.values()
	for nom in noms + articulations.keys():
		Fusion.fusionner_glb(pieces[nom], a_part)
	if chapeau:
		Fusion.fusionner_glb(chapeau, null)
		chapeau.visible = avec_chapeau
	return pieces


# --------------------------------------------------------------------------
# Personnage fait par IA, avec squelette et animations Mixamo
# (outils/blender/assembler_mixamo.py -> modeles/*_ia.glb)
# --------------------------------------------------------------------------

## Animations qui tournent en boucle (les autres se jouent une fois).
const SHADER_OMBRE_PROJETEE := preload("res://shaders/ombre_projetee.gdshader")
const ANIMS_EN_BOUCLE := ["attendre", "marcher", "courir", "parler", "pecher_attendre", "peindre", "trotter"]


## Charge un personnage animé, agrandi de « echelle », et tourné pour regarder vers -Z
## comme les autres. Renvoie {modele, anim, maillage}.
static func charger_anime(parent: Node3D, chemin: String, echelle: float, ligne := 0.024) -> Dictionary:
	var modele := Node3D.new()
	modele.name = "Modele"
	parent.add_child(modele)
	var scene: Node3D = load(chemin).instantiate()
	scene.rotation.y = PI   # exporté de Blender, il regarde vers +Z
	modele.add_child(scene)
	var maillage: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	# Même rendu que les autres personnages : aplats, ombre douce et trait d'encre.
	var tex: Texture2D = null
	var origine := maillage.mesh.surface_get_material(0)
	if origine is BaseMaterial3D:
		tex = (origine as BaseMaterial3D).albedo_texture
	if tex:
		maillage.material_override = Materiaux.personnage_texture(tex, ligne)
	scene.scale = Vector3.ONE * echelle
	var anim: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	for nom in anim.get_animation_list():
		anim.get_animation(nom).loop_mode = Animation.LOOP_LINEAR if nom in ANIMS_EN_BOUCLE else Animation.LOOP_NONE
	anim.play("attendre")
	_ajouter_ombre_portee(parent, maillage)
	return {modele = modele, anim = anim, maillage = maillage}


## Ombre en forme du corps : le maillage animé, aplati sur le sol (ombre_projetee.gdshader).
## Dessinée comme passe de plus du matériau du personnage : une copie du maillage animé
## coûtait ~4 ms par personnage sur le PC (le squelette était recalculé deux fois).
## placer_ombre() la recale sur le sol et cache alors la tache ronde.
static func _ajouter_ombre_portee(parent: Node3D, maillage: MeshInstance3D) -> void:
	if ombres_reelles():
		return  # le soleil de Godot dessine déjà l'ombre du corps
	var dernier := maillage.material_override
	if dernier == null:
		return  # pas de matériau propre (modèle sans texture) : on garde la tache ronde
	while dernier.next_pass:
		dernier = dernier.next_pass
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_OMBRE_PROJETEE
	mat.render_priority = -1
	dernier.next_pass = mat
	maillage.extra_cull_margin = 6.0  # l'ombre dépasse la boîte du personnage
	parent.set_meta("ombre_portee", mat)


# --------------------------------------------------------------------------
# Animation partagée (balancement des bras et des jambes)
# --------------------------------------------------------------------------

static func animer(p: Dictionary, delta: float, vitesse: float, au_sol: bool,
		v_marche := 2.4, v_course := 5.2) -> void:
	p.temps += delta
	var lisse := 1.0 - exp(-12.0 * delta)
	var amplitude := clampf(vitesse / v_marche, 0.0, 1.0) * 0.5 \
		+ clampf((vitesse - v_marche) / (v_course - v_marche), 0.0, 1.0) * 0.35
	var jambe := 0.0
	var bras := 0.0
	var bras_cote := 0.0
	var rebond := 0.0
	# Coudes (positif = l'avant-bras remonte vers l'avant) et genoux (négatif = le mollet part en arrière).
	var coude_g := 0.35  # au repos, les bras ne pendent pas tout droits
	var coude_d := 0.35
	var genou_g := 0.0
	var genou_d := 0.0
	var tete_x := 0.0
	var tete_z := 0.0
	if not au_sol:
		jambe = 0.5
		bras_cote = 0.8
		coude_g = 0.9
		coude_d = 0.9
		genou_g = -1.0
		genou_d = -0.5
	elif vitesse > 0.15:
		p.phase += delta * (4.0 + vitesse * 1.7)
		var s := sin(p.phase)
		var c := cos(p.phase)
		jambe = s * amplitude
		bras = -s * amplitude * 0.9
		# Le genou plie pendant que la jambe revient vers l'avant (pied levé),
		# et reste un peu souple quand elle porte le poids.
		genou_g = -(maxf(c, 0.0) * 1.5 + 0.12) * amplitude * 1.4
		genou_d = -(maxf(-c, 0.0) * 1.5 + 0.12) * amplitude * 1.4
		# Le coude plie davantage quand le bras passe devant (et encore plus en courant).
		var course := clampf((vitesse - v_marche) / (v_course - v_marche), 0.0, 1.0)
		coude_g = 0.3 + maxf(s, 0.0) * 0.6 * amplitude + course * 0.9
		coude_d = 0.3 + maxf(-s, 0.0) * 0.6 * amplitude + course * 0.9
		# Deux rebonds par cycle (un par pas), le corps au plus haut quand la jambe est verticale.
		rebond = absf(c) * 0.035 * amplitude
		# La tête dodeline un peu avec les pas.
		tete_x = -0.05 * course + absf(s) * 0.03 * amplitude
		tete_z = s * 0.04 * amplitude
	else:
		p.phase = 0.0
		rebond = sin(p.temps * 2.2) * 0.004  # respiration
		# Posture de repos détendue (image de gameplay) : une jambe un peu en avant,
		# l'autre en appui, genou légèrement fléchi.
		jambe = 0.14
		genou_g = -0.12
		genou_d = -0.03
		tete_z = sin(p.temps * 0.7) * 0.03   # petit mouvement de tête au repos
		coude_g += sin(p.temps * 2.2) * 0.02
		coude_d += sin(p.temps * 2.2 + 0.5) * 0.02
	p.jambe_g.rotation.x = lerpf(p.jambe_g.rotation.x, jambe, lisse)
	var jambe_d := -jambe if (au_sol and vitesse > 0.15) else (-0.05 if au_sol else jambe * 0.4)
	p.jambe_d.rotation.x = lerpf(p.jambe_d.rotation.x, jambe_d, lisse)
	p.bras_g.rotation.x = lerpf(p.bras_g.rotation.x, -bras, lisse)
	p.bras_d.rotation.x = lerpf(p.bras_d.rotation.x, bras, lisse)
	p.bras_g.rotation.z = lerpf(p.bras_g.rotation.z, -0.17 - bras_cote, lisse)
	p.bras_d.rotation.z = lerpf(p.bras_d.rotation.z, 0.17 + bras_cote, lisse)
	p.modele.position.y = lerpf(p.modele.position.y, rebond, lisse)
	if p.has("avant_bras_g"):
		p.avant_bras_g.rotation.x = lerpf(p.avant_bras_g.rotation.x, coude_g, lisse)
		p.avant_bras_d.rotation.x = lerpf(p.avant_bras_d.rotation.x, coude_d, lisse)
	if p.has("mollet_g"):
		p.mollet_g.rotation.x = lerpf(p.mollet_g.rotation.x, genou_g, lisse)
		p.mollet_d.rotation.x = lerpf(p.mollet_d.rotation.x, genou_d, lisse)
	if p.has("tete"):
		p.tete.rotation.x = lerpf(p.tete.rotation.x, tete_x, lisse)
		p.tete.rotation.z = lerpf(p.tete.rotation.z, tete_z, lisse)


## Les habitants sculptés sans squelette (Collins, Muff, Joe, Ben, Amy) : la marche commune, plus une façon d'être à eux.
## allure : "fier" (shérif, mains sur les hanches), "ivre" (Muff titube), "boude", "timide", "vif". Au repos, ils regardent
## autour d'eux et changent de pose ; en dialogue, ils parlent avec les mains.
static func animer_habitant(p: Dictionary, delta: float, vitesse: float, au_sol: bool, parle: bool, allure: String) -> void:
	animer(p, delta, vitesse, au_sol)
	var t: float = p.temps
	if p.has("d_un_bloc"):
		# Les enfants du chemin (un seul bloc, pour la vitesse) : ils se dandinent et sautillent par moments.
		var saut := maxf(0.0, sin(t * 0.7) - 0.75) * 4.0
		p.modele.rotation.z = sin(t * 1.7) * 0.035
		p.modele.position.y = absf(sin(t * 6.0)) * 0.10 * saut
		return
	if not p.has("avant_bras_g") or not au_sol:
		return
	var lisse := 1.0 - exp(-5.0 * delta)
	var arret := vitesse <= 0.15
	# Tout le corps : léger balancement au repos (d'une jambe sur l'autre), franc pour Muff.
	var penche := sin(t * 0.55) * 0.012
	var avance := 0.0
	if allure == "ivre":
		penche = sin(t * 1.3) * 0.055 + sin(t * 2.1) * 0.025
		avance = 0.05 + sin(t * 0.9) * 0.045
	elif allure == "peintre" and arret:
		avance = 0.13 + sin(t * 4.6) * -0.04
	elif allure == "vif" and arret:
		penche = sin(t * 2.4) * 0.02
	p.modele.rotation.z = lerpf(p.modele.rotation.z, penche, lisse)
	p.modele.rotation.x = lerpf(p.modele.rotation.x, -avance, lisse)
	if not arret:
		p.tete.rotation.y = lerpf(p.tete.rotation.y, 0.0, lisse)
		p.avant_bras_g.rotation.z = lerpf(p.avant_bras_g.rotation.z, 0.0, lisse)
		p.avant_bras_d.rotation.z = lerpf(p.avant_bras_d.rotation.z, 0.0, lisse)
		return
	# Regard : quelques secondes d'un côté, puis de l'autre (arrondi par une tangente hyperbolique, pas un métronome).
	var regard := tanh(sin(t * 0.42) * 2.5) * 0.34 + sin(t * 1.1) * 0.03
	var hoche := sin(t * 1.5) * 0.015
	# Bras : x = vers l'avant, z = écart ; coude = pli ; rentre = avant-bras vers le ventre.
	var bg := Vector2(0.0, 0.17)
	var bd := Vector2(0.0, 0.17)
	var cg := 0.35 + sin(t * 1.3) * 0.03
	var cd := 0.35 + sin(t * 1.3 + 0.6) * 0.03
	var rg := 0.0
	var rd := 0.0
	match allure:
		"fier":
			bg = Vector2(-0.25, 0.62)
			cg = 1.25
			rg = 0.95
			if not parle:
				bd = bg
				cd = cg
				rd = rg
		"calme":  # bras le long de la robe
			bg = Vector2(0.10, 0.07)
			bd = bg
			cg = 0.22
			cd = 0.22
		"boude", "timide":
			bg = Vector2(0.28, 0.16)
			bd = bg
			cg = 1.05
			cd = 1.05
			rg = 0.45
			rd = 0.45
			regard *= 0.6
			hoche -= 0.06
		"peintre":  # de grands coups de brosse de haut en bas, l'autre main sur la hanche
			bd = Vector2(0.86 + sin(t * 4.6) * 0.34, 0.06)
			cd = 0.42 - sin(t * 4.6) * 0.30
			bg = Vector2(-0.25, 0.55)
			cg = 1.2
			rg = 0.9
			regard = 0.0
			hoche = 0.04 + sin(t * 4.6 - 0.4) * 0.08
			lisse = 1.0 - exp(-14.0 * delta)
	if parle:
		regard = sin(t * 0.9) * 0.10
		hoche = sin(t * 4.2) * 0.05 - 0.02
		var g1 := smoothstep(-0.2, 0.5, sin(t * 1.15))    # main droite, puis main gauche
		var g2 := smoothstep(-0.2, 0.5, -sin(t * 1.15)) * (0.0 if allure == "fier" else 1.0)
		var bat := sin(t * 5.5) * 0.12
		bd = bd.lerp(Vector2(0.50, 0.30), g1)
		cd = lerpf(cd, 1.30 + bat, g1)
		rd = lerpf(rd, -0.15, g1)
		bg = bg.lerp(Vector2(0.45, 0.28), g2)
		cg = lerpf(cg, 1.20 + bat, g2)
		rg = lerpf(rg, -0.15, g2)
	p.tete.rotation.y = lerpf(p.tete.rotation.y, regard, lisse)
	p.tete.rotation.x = lerpf(p.tete.rotation.x, hoche, lisse)
	# animer() ramène déjà les bras vers le repos à chaque image : on repart de notre propre valeur, gardée à part.
	var but := [bg.x, bg.y, cg, rg, bd.x, bd.y, cd, rd]
	var pose: Array = p.get_or_add("pose_bras", but.duplicate())
	for i in 8:
		pose[i] = lerpf(pose[i], but[i], lisse)
	p.bras_g.rotation.x = pose[0]
	p.bras_g.rotation.z = -pose[1]
	p.avant_bras_g.rotation.x = pose[2]
	p.avant_bras_g.rotation.z = pose[3]
	p.bras_d.rotation.x = pose[4]
	p.bras_d.rotation.z = pose[5]
	p.avant_bras_d.rotation.x = pose[6]
	p.avant_bras_d.rotation.z = -pose[7]


# --------------------------------------------------------------------------
# Ombre en tache sous les pieds
# --------------------------------------------------------------------------

## Direction du soleil (vers le soleil), lue une fois dans les réglages du projet.
static var _soleil: Vector3 = (ProjectSettings.get_setting("shader_globals/direction_soleil")["value"] as Vector3).normalized()


static func creer_ombre(parent: Node3D, taille := 0.75) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.name = "Ombre"
	var plan := PlaneMesh.new()
	plan.size = Vector2(taille, taille)
	o.mesh = plan
	o.material_override = Materiaux.ombre(0.32)
	o.position = Vector3(0, 0.03, 0)
	parent.add_child(o)
	o.top_level = not Engine.is_editor_hint()
	return o


## Vraies ombres de Godot (rendu Forward+) : le soleil fait l'ombre de tout, personnages compris.
## Sinon (rendu de compatibilité, ou « --ombres-peintes ») : carte d'ombres peinte + ombres maison des personnages.
static func ombres_reelles() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility" 		and not "--ombres-peintes" in OS.get_cmdline_user_args()


static func placer_ombre(corps: CollisionObject3D, ombre: MeshInstance3D) -> void:
	if ombres_reelles():
		ombre.visible = false
		return
	var depart := corps.global_position + Vector3.UP * 0.3
	var requete := PhysicsRayQueryParameters3D.create(depart, depart + Vector3.DOWN * 30.0, 1)
	requete.exclude = [corps.get_rid()]
	var r := corps.get_world_3d().direct_space_state.intersect_ray(requete)
	var portee: ShaderMaterial = corps.get_meta("ombre_portee") if corps.has_meta("ombre_portee") else null
	if r.is_empty():
		ombre.visible = false
		if portee:
			portee.set_shader_parameter("opacite", 0.0)
		return
	if portee:
		ombre.visible = false
		portee.set_shader_parameter("opacite", 0.38)
		portee.set_shader_parameter("sol_y", r.position.y)
		return
	ombre.visible = true
	var hauteur: float = depart.y - 0.3 - r.position.y
	var s := clampf(1.0 - hauteur * 0.3, 0.45, 1.0)
	# Ombre allongée à l'opposé du soleil (image de gameplay), qui part des pieds.
	var sol := Vector3(-_soleil.x, 0.0, -_soleil.z)
	var longueur := clampf(sol.length() / maxf(_soleil.y, 0.2), 0.3, 2.5) * 1.6  # ~ hauteur du perso / tan(élévation)
	var dir := sol.normalized() if sol.length() > 0.01 else Vector3.FORWARD
	var etire := 1.0 + longueur * 0.9
	ombre.global_basis = Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis.from_scale(Vector3(s, 1.0, s * etire))
	ombre.global_position = r.position + Vector3.UP * 0.03 + dir * (etire - 1.0) * ombre.mesh.size.y * 0.5 * s


# --------------------------------------------------------------------------
# Petites formes
# --------------------------------------------------------------------------

static func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


static func _forme(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3,
		rot_deg := Vector3.ZERO, echelle := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = echelle
	parent.add_child(mi)
	return mi


static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 20
	m.rings = 10
	return m


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	m.radial_segments = 16
	m.rings = 6
	return m


static func _cylindre(r_haut: float, r_bas: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r_haut
	m.bottom_radius = r_bas
	m.height = h
	m.radial_segments = 20
	m.rings = 1
	return m


static func _boite(taille: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = taille
	return m
