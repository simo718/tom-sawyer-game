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
const Z_FACADE_N := 7.6
const Z_FACADE_S := 18.4

## id, nom, x du centre, côté, largeur le long de la rue, profondeur, étages, icône de la carte.
const LIEUX := [
	{id = "epicerie", nom = "St. Petersburg Grocery", x = -32.0, cote = "N", L = 9.0, P = 7.0, etages = 2, icone = "enseigne"},
	{id = "boulangerie", nom = "Lawrence Bakery", x = -42.5, cote = "N", L = 7.0, P = 6.5, etages = 2, icone = "pain"},
	{id = "boucherie", nom = "Harper Meat", x = -52.0, cote = "N", L = 6.5, P = 6.5, etages = 1, icone = "viande"},
	{id = "sherif", nom = "Sheriff Office", x = -62.5, cote = "N", L = 8.0, P = 7.0, etages = 1, icone = "etoile"},
	{id = "saloon", nom = "Saloon & Hotel", x = -35.0, cote = "S", L = 12.0, P = 8.0, etages = 2, icone = "chope"},
	{id = "rogers", nom = "Rogers General Store", x = -49.0, cote = "S", L = 8.0, P = 7.0, etages = 2, icone = "enseigne"},
	{id = "maison_jaune", nom = "Maison jaune", x = -60.0, cote = "S", L = 7.0, P = 7.0, etages = 2, icone = ""},
	# Lieux hors de la rue (cote "C" : x, z = centre ; construits par leur propre fichier).
	{id = "ecole", nom = "École", x = -4.0, z = 70.0, cote = "C", L = 12.0, P = 7.0, etages = 2, icone = "livre"},
	{id = "cabane", nom = "Cabane de Huck", x = 60.0, z = -19.0, cote = "C", L = 4.0, P = 4.0, etages = 1, icone = "arbre"},
	{id = "debarcadere", nom = "Débarcadère", x = 40.0, z = -33.0, cote = "C", L = 2.6, P = 15.0, etages = 0, icone = "ancre"},
	{id = "ile", nom = "Île Jackson", x = -58.0, z = -74.0, cote = "C", L = 0.0, P = 0.0, etages = 0, icone = "arbre", sans_plan = true},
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
	QuartierFleuve.construire(c)


# --------------------------------------------------------------------------
# Matériaux : une palette par bâtiment (partagée entre ses pièces pour que la fusion marche)
# --------------------------------------------------------------------------

static func _planches(couleur: Color, pas := 0.2) -> ShaderMaterial:
	return Materiaux.decor(couleur, {motif = 1, pas_motif = pas, force_motif = 0.38, seuil = -0.45, douceur = 0.15,
		teinte_ombre = Color(0.80, 0.77, 0.82)})


static func _unie(couleur: Color) -> ShaderMaterial:
	return Materiaux.decor(couleur, {force_pinceau = 0.1})


static func _palette(c) -> Dictionary:
	var toit_gris := Materiaux.decor(Color(0.48, 0.45, 0.52), {force_pinceau = 0.12, motif = 1, pas_motif = 0.2, force_motif = 0.3})
	var bois_poteau := _unie(Color(0.82, 0.74, 0.52))
	var store_bleu := Materiaux.decor(Color(0.55, 0.60, 0.74), {motif = 1, pas_motif = 0.16, force_motif = 0.4})
	var panneau := _unie(Color(0.94, 0.90, 0.78))
	return {
		epicerie = {mur = _planches(Color(0.58, 0.27, 0.22)), volet = _unie(Color(0.78, 0.76, 0.66)), poteau = bois_poteau,
			store = _unie(Color(0.24, 0.42, 0.32)), panneau = panneau, texte = Color(0.18, 0.40, 0.24), corniche = _unie(Color(0.88, 0.82, 0.58)),
			toit = toit_gris},
		boulangerie = {mur = _planches(Color(0.70, 0.70, 0.68)), volet = _unie(Color(0.38, 0.62, 0.38)),
			poteau = _unie(Color(0.38, 0.62, 0.38)), store = _unie(Color(0.38, 0.62, 0.38)), panneau = panneau,
			texte = Color(0.56, 0.30, 0.16), corniche = _unie(Color(0.38, 0.62, 0.38)), toit = toit_gris},
		boucherie = {mur = _planches(Color(0.80, 0.84, 0.90)), volet = _unie(Color(0.46, 0.56, 0.72)), poteau = bois_poteau,
			store = _unie(Color(0.34, 0.46, 0.64)), panneau = panneau, texte = Color(0.62, 0.16, 0.14),
			corniche = _unie(Color(0.94, 0.94, 0.92)), toit = toit_gris},
		sherif = {mur = _planches(Color(0.64, 0.50, 0.36)), volet = _unie(Color(0.34, 0.24, 0.18)), poteau = bois_poteau,
			store = Materiaux.decor(Color(0.56, 0.48, 0.40), {motif = 1, pas_motif = 0.16, force_motif = 0.4}), panneau = panneau,
			texte = Color(0.30, 0.20, 0.14), corniche = _unie(Color(0.80, 0.70, 0.52)), toit = toit_gris},
		saloon = {mur = _planches(Color(0.72, 0.36, 0.26)), volet = _unie(Color(0.30, 0.50, 0.32)), poteau = _unie(Color(0.34, 0.56, 0.36)),
			store = _unie(Color(0.34, 0.56, 0.36)), panneau = panneau, texte = Color(0.55, 0.14, 0.12),
			corniche = _unie(Color(0.34, 0.56, 0.36)), toit = toit_gris},
		rogers = {mur = _planches(Color(0.56, 0.62, 0.70)), volet = _unie(Color(0.86, 0.84, 0.76)), poteau = bois_poteau,
			store = store_bleu, panneau = panneau, texte = Color(0.22, 0.28, 0.46), corniche = _unie(Color(0.88, 0.84, 0.72)),
			toit = toit_gris},
		maison_jaune = {mur = _planches(Color(0.90, 0.80, 0.52)), volet = _unie(Color(0.64, 0.24, 0.20)), poteau = _unie(Color(0.96, 0.94, 0.88)),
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
static func _devanture_modele(c, lieu: Dictionary, p: Dictionary, chemin: String) -> void:
	var L: float = lieu.L
	var P: float = lieu.P
	var nord: bool = lieu.cote == "N"
	var H := 3.5 + (int(lieu.etages) - 1) * 2.9
	var g: StaticBody3D = c._groupe("Lieu_" + lieu.id, Vector3(lieu.x, 0, Z_FACADE_N if nord else Z_FACADE_S), 0.0 if nord else 180.0)
	_poser_modele(c, g, chemin, p)
	# Enseigne : le texte est posé sur le panneau du modèle (devanture.py : panneau à z = 0,2, épaisseur 0,08).
	# (Une maison sans icône, comme la maison jaune, n'a pas d'enseigne.)
	if lieu.icone != "":
		_texte(g, lieu.nom.to_upper(), Vector3(0, H + 0.6, 0.26), L * 0.8, p.texte)
	# Corps plein, poteaux : on ne traverse pas le bâtiment.
	c._collision(g, Vector3(L, H, P), Vector3(0, H * 0.5, -P * 0.5))
	if lieu.id == "maison_jaune":
		for px in POTEAUX_PORCHE:
			c._collision(g, Vector3(0.3, 3.0, 0.3), Vector3(px, 1.5, 1.8))
	else:
		var nb := int(L / 3.2) + 1
		for i in nb:
			var px := -L * 0.5 + 0.15 + i * (L - 0.3) / maxi(nb - 1, 1)
			c._collision(g, Vector3(0.3, 3.2, 0.3), Vector3(px, 1.6, 2.1))
	# Tonneau et caisse sur le trottoir.
	c._cylindre(g, 0.36, 0.34, 0.85, Vector3(-L * 0.5 + 0.7, 0.55, 1.1), c.m.tronc)
	c._boite(g, Vector3(0.7, 0.6, 0.7), Vector3(-L * 0.5 + 1.8, 0.45, 1.3), c.m.bois_brut, Vector3(0, 12, 0))
	c._collision(g, Vector3(0.8, 0.9, 0.8), Vector3(-L * 0.5 + 0.7, 0.5, 1.1))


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
		_poser_modele(c, g, chemin, {poteau = _unie(Color(0.80, 0.70, 0.48)), pave = c.m.fondation, bois = c.m.bois_brut,
			joint = _unie(Color(0.40, 0.38, 0.37)),
			planches = _unie(Color(0.72, 0.62, 0.42))})
		c._collision(g, Vector3(2.2, 1.0, 2.2), Vector3(0, 0.5, 0))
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
	# Barres d'attache devant le saloon et le bureau du shérif.
	for xr in [-35.0, -62.5]:
		var z := 16.0 if xr > -40.0 else 10.2
		for dx in [-1.6, 1.6]:
			c._boite(g, Vector3(0.14, 1.1, 0.14), Vector3(xr + dx, 0.55, z), c.m.tronc)
		c._boite(g, Vector3(3.5, 0.12, 0.12), Vector3(xr, 1.0, z), c.m.tronc)
		c._collision(g, Vector3(3.5, 1.0, 0.3), Vector3(xr, 0.5, z))
	# Lanternes sur poteau, le long de la rue.
	for xl in [-30.0, -46.0, -58.0, -70.0]:
		c._boite(g, Vector3(0.14, 3.2, 0.14), Vector3(xl, 1.6, Z_RUE), c.m.tronc)
		c._boite(g, Vector3(0.4, 0.5, 0.4), Vector3(xl, 3.4, Z_RUE), c.m.vitre, Vector3.ZERO, 0.0)
		c._boite(g, Vector3(0.55, 0.1, 0.55), Vector3(xl, 3.7, Z_RUE), c.m.toit)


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
		return
	_grange_boites(c, mur, toit)


static func _grange_boites(c, mur: ShaderMaterial, toit: ShaderMaterial) -> void:
	var b: StaticBody3D = c._maison("Grange", Vector3(GRANGE.x, 0, GRANGE.z), 0.0, GRANGE.W, GRANGE.D, GRANGE.H, mur, toit, c.m.boiserie)
	c._boite(b, Vector3(3.0, 3.2, 0.1), Vector3(0, 1.9, -5.04), c.m.boiserie)
	c._boite(b, Vector3(2.8, 3.0, 0.12), Vector3(0, 1.9, -5.06), mur)
	for d in [-1.0, 1.0]:
		c._boite(b, Vector3(0.1, 3.0, 0.14), Vector3(d * 0.7, 1.9, -5.12), c.m.boiserie, Vector3.ZERO, 0.0)
	c._boite(b, Vector3(2.9, 0.1, 0.14), Vector3(0, 1.9, -5.12), c.m.boiserie, Vector3(0, 0, 0), 0.0)
