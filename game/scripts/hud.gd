class_name Hud
extends Control
## L'interface à l'écran, d'après l'image de gameplay imaginée pour le jeu
## (references/concept/gameplay-imagine.jpg) :
##   - en haut à gauche : portrait de Tom dans un cadre de bois, vie (vert), endurance (bleu), niveau ;
##   - en haut à droite : les quêtes actives ;
##   - en bas à gauche : la carte de St. Petersburg sur un parchemin (elle suit Tom) ;
##   - en bas à droite : les outils (lance-pierre, canne à pêche) ;
##   - au-dessus d'un personnage proche : « ✕ Parler » ;
##   - en bas au centre : la boîte de dialogue.
## Les images (portrait, parchemin, icônes) sont découpées dans l'image de gameplay
## par outils/decouper_hud.gd. Tout le reste est dessiné ici.

const PORTRAIT := preload("res://ui/portrait_tom.png")
const PARCHEMIN := preload("res://ui/parchemin_carte.png")
const ICONES := [preload("res://ui/outil_lance_pierre.png"), preload("res://ui/outil_canne.png")]
const NOMS_OUTILS := ["Lance-pierre", "Canne à pêche"]

const OR := Color(0.97, 0.78, 0.36)
const CREME := Color(1.0, 0.98, 0.92)
const ENCRE := Color(0.16, 0.10, 0.06)
const BOIS := Color(0.47, 0.29, 0.15)
const BOIS_CLAIR := Color(0.66, 0.44, 0.24)
const BOIS_FONCE := Color(0.24, 0.14, 0.07)

# --- Ce que le jeu fournit ---
var tom: Node3D
var monde: Node3D  # la cour (pour les arbres, constantes du chemin...)
var niveau := 6
var quetes: Array = []  # [{texte, optionnel, fini}]
## Lieu de l'étape en cours (x, z du monde), montré par une étoile sur la carte ; null = aucun.
var objectif = null
var outil := 0
## Invite au-dessus d'un personnage ou d'un objet : {texte, position (Vector3)} ou vide.
var invite := {}
## Dialogue en cours : {nom, texte} ou vide.
var dialogue := {}
## Afficher les boutons de manette (✕, R2) plutôt que les touches du clavier.
var manette := false
## Dans la maison de Tom : ni carte ni outils.
var dedans := false
## Autres personnages à montrer sur la carte (points).
var pnjs: Array = []

var _police: Font
var _police_titre: Font
var _message := ""
var _message_temps := 0.0

## Optimisation : l'interface est découpée en couches. Chacune n'est redessinée que si
## ce qu'elle montre a changé (sinon la carte graphique réutilise le dessin précédent).
## Tout redessiner à chaque image coûtait ~17 images par seconde sur le Mac du projet.
class Couche extends Control:
	var fonction: Callable
	var signature: Variant = null
	func _draw() -> void:
		fonction.call(self)

var _couches := {}
## Le CanvasItem sur lequel on dessine en ce moment (la couche en cours).
var _ci: CanvasItem


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_police = _systeme(600)
	_police_titre = _systeme(800)
	for nom in ["portrait", "quetes", "carte", "outils", "invite", "dialogue", "message"]:
		var c := Couche.new()
		c.name = nom
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.fonction = Callable(self, "_couche_" + nom)
		add_child(c)
		_couches[nom] = c


func _systeme(graisse: int) -> Font:
	var f := SystemFont.new()
	# Polices étroites et grasses, comme sur l'image : Bahnschrift est fournie avec Windows 10 et 11, Avenir avec macOS.
	f.font_names = PackedStringArray(["Bahnschrift", "Avenir Next Condensed", "Arial Narrow", "Helvetica Neue", "Arial"])
	f.font_weight = graisse
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	if not "Bahnschrift" in OS.get_system_fonts():
		return f
	# Bahnschrift contient toutes les largeurs et graisses : on demande la version étroite et grasse.
	var v := FontVariation.new()
	v.base_font = f
	v.variation_opentype = {"wght": mini(graisse, 700), "wdth": 80}
	return v


## Petit message temporaire en haut au centre (« Palissade repeinte ! »...).
func annoncer(texte: String, duree := 3.0) -> void:
	_message = texte
	_message_temps = duree


func _process(delta: float) -> void:
	_message_temps = maxf(_message_temps - delta, 0.0)
	var ecran := get_viewport_rect().size
	var vie: float = tom.vie if tom else 1.0
	var endu: float = tom.endurance if tom else 1.0
	_maj("portrait", [ecran, snappedf(vie, 0.004), snappedf(endu, 0.004)])
	_maj("quetes", [ecran, str(quetes), dedans])
	var sig_carte := [ecran]
	if tom:
		var d: Vector3 = tom.direction_regard()
		sig_carte.append((tom.global_position * Vector3(1, 0, 1)).snapped(Vector3.ONE * 0.05))
		sig_carte.append(snappedf(atan2(d.x, d.z), 0.02))
	for n in pnjs:
		if is_instance_valid(n):
			sig_carte.append((n.global_position * Vector3(1, 0, 1)).snapped(Vector3.ONE * 0.3))
	sig_carte.append(objectif)
	_maj("carte", sig_carte)
	# Pendant un dialogue, la carte et les outils laissent la place aux personnages.
	for nom in ["carte", "outils"]:
		_couches[nom].visible = dialogue.is_empty() and not dedans
	_maj("outils", [ecran, outil, manette])
	# L'invite suit le personnage à l'écran : redessinée tant qu'elle est affichée.
	_maj("invite", [ecran, invite, Time.get_ticks_msec()] if not invite.is_empty() else [ecran, dialogue.is_empty()])
	_maj("dialogue", [ecran, dialogue, manette])
	_maj("message", [ecran, _message, snappedf(_message_temps, 0.05) if _message_temps < 0.5 else 1.0])


func _maj(nom: String, signature: Variant) -> void:
	var c: Couche = _couches[nom]
	if c.signature != signature:
		c.signature = signature
		c.queue_redraw()


func _couche_portrait(ci: CanvasItem) -> void:
	_ci = ci
	_dessiner_portrait()


func _couche_quetes(ci: CanvasItem) -> void:
	_ci = ci
	_dessiner_quetes(get_viewport_rect().size)


func _couche_carte(ci: CanvasItem) -> void:
	_ci = ci
	_dessiner_carte(get_viewport_rect().size)


func _couche_outils(ci: CanvasItem) -> void:
	_ci = ci
	_dessiner_outils(get_viewport_rect().size)


func _couche_invite(ci: CanvasItem) -> void:
	_ci = ci
	_dessiner_invite()


func _couche_dialogue(ci: CanvasItem) -> void:
	_ci = ci
	_dessiner_dialogue(get_viewport_rect().size)


func _couche_message(ci: CanvasItem) -> void:
	_ci = ci
	if _message_temps > 0.0:
		var ecran := get_viewport_rect().size
		var a := clampf(_message_temps / 0.4, 0.0, 1.0)
		var lignes := _message.split("\n")
		# Bande sombre derrière : lisible sur les nuages comme sur les feuilles.
		var large := 0.0
		for i in lignes.size():
			large = maxf(large, _police_titre.get_string_size(lignes[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26 if i == 0 else 22).x)
		_rect_arrondi(Rect2(ecran.x * 0.5 - large * 0.5 - 24, 116, large + 48, 14 + 34 * lignes.size()), Color(BOIS_FONCE, 0.62 * a), 16)
		for i in lignes.size():
			_texte(lignes[i], Vector2(ecran.x * 0.5, 150 + 34 * i), 26 if i == 0 else 22, Color(CREME if i == 0 else OR, a), HORIZONTAL_ALIGNMENT_CENTER, _police_titre, 7)


# --------------------------------------------------------------------------
# Portrait, barres, niveau
# --------------------------------------------------------------------------

func _dessiner_portrait() -> void:
	var vie: float = tom.vie if tom else 1.0
	var endu: float = tom.endurance if tom else 1.0
	# Les barres passent derrière le cadre rond.
	_barre(Rect2(128, 33, 218, 36), vie, Color(0.62, 0.90, 0.30), Color(0.33, 0.68, 0.15))
	_barre(Rect2(140, 72, 170, 23), endu, Color(0.45, 0.80, 0.92), Color(0.20, 0.55, 0.78))
	_ci.draw_texture_rect(PORTRAIT, Rect2(94 - 61, 84 - 61, 122, 122), false)
	_texte("Niveau %d" % niveau, Vector2(94, 166), 22, CREME, HORIZONTAL_ALIGNMENT_CENTER, _police_titre, 6)


## Une barre dans un cadre de bois : fond sombre, remplissage dégradé, reflet.
func _barre(r: Rect2, valeur: float, clair: Color, fonce: Color) -> void:
	_rect_arrondi(r.grow(3), BOIS_FONCE, r.size.y * 0.5 + 3)
	_rect_arrondi(r, BOIS, r.size.y * 0.5)
	var interieur := r.grow(-5)
	_rect_arrondi(interieur, Color(0.17, 0.10, 0.06), interieur.size.y * 0.5)
	if valeur > 0.01:
		var plein := Rect2(interieur.position, Vector2(maxf(interieur.size.x * valeur, interieur.size.y), interieur.size.y))
		_rect_arrondi(plein, fonce, plein.size.y * 0.5)
		var haut := Rect2(plein.position, Vector2(plein.size.x, plein.size.y * 0.62))
		_rect_arrondi(haut, clair, haut.size.y * 0.5)
		_ci.draw_line(plein.position + Vector2(plein.size.y * 0.4, 3), plein.position + Vector2(plein.size.x - plein.size.y * 0.4, 3),
			Color(1, 1, 1, 0.35), 2.0)


# --------------------------------------------------------------------------
# Quêtes
# --------------------------------------------------------------------------

## Dans la maison : une seule ligne (la première quête pas finie), pour laisser voir la pièce.
func _dessiner_quete_courte(ecran: Vector2) -> void:
	for q in quetes:
		if q.get("fini", false):
			continue
		var texte: String = ("Optionnel : " if q.get("optionnel", false) else "") + " ".join(q.texte.split("\n"))
		var l := _police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var x := ecran.x - l - 30
		_rect_arrondi(Rect2(x - 14, 18, l + 28, 36), Color(BOIS_FONCE, 0.34), 12)
		_texte(texte, Vector2(x, 43), 20, CREME, HORIZONTAL_ALIGNMENT_LEFT, _police, 5)
		return


func _dessiner_quetes(ecran: Vector2) -> void:
	if dedans:
		_dessiner_quete_courte(ecran)
		return
	var x := ecran.x - 290
	var y := 52.0
	# Voile sombre léger : le texte blanc reste lisible sur les nuages.
	var nb := 0
	for q in quetes:
		nb += q.texte.split("\n").size()
	_rect_arrondi(Rect2(x - 18, y - 30, 296, 52 + nb * 25 + quetes.size() * 2), Color(BOIS_FONCE, 0.34), 14)
	_texte("QUÊTES ACTIVES :", Vector2(x, y), 25, OR, HORIZONTAL_ALIGNMENT_LEFT, _police_titre, 6)
	_ci.draw_line(Vector2(x - 6, y + 9), Vector2(ecran.x - 18, y + 9), Color(OR, 0.7), 1.5)
	y += 33
	for q in quetes:
		var couleur := Color(0.70, 0.95, 0.55) if q.get("fini", false) else CREME
		var lignes: Array = q.texte.split("\n")
		for i in lignes.size():
			var debut := "- " if i == 0 else "  "
			if i == 0 and q.get("optionnel", false):
				# « Optionnel » en doré, le reste en blanc, comme sur l'image.
				_texte(debut + "Optionnel", Vector2(x, y), 20, OR, HORIZONTAL_ALIGNMENT_LEFT, _police, 5)
				var l := _police.get_string_size(debut + "Optionnel", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
				_texte(" : " + lignes[i], Vector2(x + l, y), 20, couleur, HORIZONTAL_ALIGNMENT_LEFT, _police, 5)
			else:
				_texte(debut + lignes[i], Vector2(x, y), 20, couleur, HORIZONTAL_ALIGNMENT_LEFT, _police, 5)
			y += 25
		y += 2


# --------------------------------------------------------------------------
# Carte (parchemin) : centrée sur Tom, le nord en haut
# --------------------------------------------------------------------------

const ECHELLE_CARTE := 1.15  # pixels par mètre (vue large, comme la carte de l'image)
## Le fond de la carte (herbe, fleuve, rues, maisons, arbres) ne bouge pas : on le dessine
## UNE SEULE FOIS dans une image, puis on montre seulement le morceau autour de Tom.
## (Le redessiner à chaque pas coûtait ~23 ms par image sur le PC : 30 images/s au lieu de 100.)
const CARTE_MONDE := Rect2(-135, -116, 275, 216)  # zone du monde couverte (x, z), en mètres
const CARTE_FINESSE := 2.5  # pixels de l'image par pixel affiché
var _fond_carte: SubViewport


func _preparer_fond_carte() -> void:
	_fond_carte = SubViewport.new()
	_fond_carte.size = Vector2i(CARTE_MONDE.size * ECHELLE_CARTE * CARTE_FINESSE)
	_fond_carte.disable_3d = true
	_fond_carte.transparent_bg = false
	_fond_carte.render_target_update_mode = SubViewport.UPDATE_ONCE
	var dessin := Couche.new()
	dessin.fonction = _dessiner_fond_carte
	dessin.size = Vector2(_fond_carte.size)
	_fond_carte.add_child(dessin)
	add_child(_fond_carte)


## Dessine tout le fond de la carte, du monde vers l'image.
## Dessine tout le fond de la carte, du monde vers l'image, façon carte illustrée
## (image de gameplay) : parchemin, prés tachetés, bosquets cernés, fleuve au rivage ondulé,
## routes crème bordées de brun, petites maisons et bateau dessinés.
func _dessiner_fond_carte(ci: CanvasItem) -> void:
	var e := ECHELLE_CARTE * CARTE_FINESSE
	var f := CARTE_FINESSE
	var vers := func(x: float, z: float) -> Vector2:
		return (Vector2(x, z) - CARTE_MONDE.position) * e
	var rng := RandomNumberGenerator.new()
	rng.seed = 1876
	var taille := CARTE_MONDE.size * e
	var encre := Color(0.36, 0.24, 0.14)
	# Fond : pré vert tendre, tacheté comme à l'aquarelle.
	ci.draw_rect(Rect2(Vector2.ZERO, taille), Color(0.76, 0.80, 0.55))
	for i in 260:
		var c := Vector2(rng.randf() * taille.x, rng.randf() * taille.y)
		var teinte := Color(0.70, 0.77, 0.47) if rng.randf() < 0.5 else Color(0.82, 0.84, 0.62)
		ci.draw_circle(c, rng.randf_range(6, 22) * f, Color(teinte, 0.55))
	# Le fleuve : rivage ondulé, plage claire, eau bleue avec un liseré.
	var zr: float = monde.Z_RIVE if monde else -34.0
	var rive := PackedVector2Array()
	var plage := PackedVector2Array()
	var x := CARTE_MONDE.position.x - 5.0
	while x <= CARTE_MONDE.end.x + 5.0:
		var onde := sin(x * 0.11) * 1.8 + sin(x * 0.037 + 1.0) * 3.0
		var anse: float = monde.rive(x) - zr if monde else 0.0
		rive.append(vers.call(x, zr - 1.0 + onde + anse))
		plage.append(vers.call(x, zr + 2.5 + onde + anse))
		x += 2.0
	var eau := rive.duplicate()
	eau.append(vers.call(CARTE_MONDE.end.x + 5.0, CARTE_MONDE.position.y - 5.0))
	eau.append(vers.call(CARTE_MONDE.position.x - 5.0, CARTE_MONDE.position.y - 5.0))
	var sable := plage.duplicate()
	var rive_inv := rive.duplicate()
	rive_inv.reverse()
	sable.append_array(rive_inv)
	ci.draw_colored_polygon(sable, Color(0.93, 0.86, 0.64))
	ci.draw_colored_polygon(eau, Color(0.52, 0.74, 0.86))
	ci.draw_polyline(rive, Color(0.30, 0.50, 0.68), 2.0 * f, true)
	var reflet := PackedVector2Array()
	for p in rive:
		reflet.append(p + Vector2(0, -5.0 * f))
	ci.draw_polyline(reflet, Color(0.75, 0.88, 0.95), 1.5 * f, true)
	for i in 40:  # vaguelettes
		var p: Vector2 = vers.call(rng.randf_range(CARTE_MONDE.position.x, CARTE_MONDE.end.x), rng.randf_range(CARTE_MONDE.position.y, zr - 8.0))
		ci.draw_line(p, p + Vector2(10, 0) * f, Color(0.78, 0.90, 0.96), 1.2 * f)
	# L'île Jackson, au milieu du fleuve.
	var ile := PackedVector2Array()
	for k in 40:
		var ang := TAU * k / 40.0
		ile.append(vers.call(QuartierFleuve.ILE.x + cos(ang) * QuartierFleuve.ILE_RAYON.x, QuartierFleuve.ILE.y + sin(ang) * QuartierFleuve.ILE_RAYON.y))
	ci.draw_colored_polygon(ile, Color(0.48, 0.64, 0.36))
	ile.append(ile[0])
	ci.draw_polyline(ile, Color(0.45, 0.34, 0.22), 2.0 * f, true)
	# Grandes zones de forêt : taches vert soutenu au bord irrégulier, cernées d'encre.
	for foret in [Vector3(-55, -35, 14), Vector3(64, 6, 24), Vector3(-60, 35, 16), Vector3(30, 50, 13), Vector3(-25, -25, 9)]:
		var bord := PackedVector2Array()
		for k in 28:
			var ang := TAU * k / 28.0
			var r: float = foret.z * (0.8 + 0.25 * sin(ang * 3.0 + foret.x) + 0.12 * sin(ang * 7.0))
			bord.append(vers.call(foret.x + cos(ang) * r, foret.y + sin(ang) * r))
		ci.draw_colored_polygon(bord, Color(0.48, 0.64, 0.36))
		var ferme := bord.duplicate()
		ferme.append(bord[0])
		ci.draw_polyline(ferme, Color(0.30, 0.44, 0.24), 1.6 * f, true)
		for k in 10:
			var c: Vector2 = vers.call(foret.x + rng.randf_range(-0.6, 0.6) * foret.z, foret.y + rng.randf_range(-0.6, 0.6) * foret.z)
			ci.draw_circle(c, rng.randf_range(3, 6) * f, Color(0.40, 0.56, 0.30, 0.7))
	# Les collines : taches plus claires, cernées d'une ligne.
	for col in Relief.COLLINES:
		var contour := PackedVector2Array()
		for k in 36:
			var ang := TAU * k / 36.0
			contour.append(vers.call(col.centre.x + cos(ang) * col.rayon.x * 0.9, col.centre.y + sin(ang) * col.rayon.y * 0.9))
		ci.draw_colored_polygon(contour, Color(0.82, 0.86, 0.60))
		contour.append(contour[0])
		ci.draw_polyline(contour, Color(0.58, 0.64, 0.38), 1.4 * f, true)
	# Le cimetière.
	var cim: Rect2 = QuartierEglise.CIMETIERE
	var r_cim := Rect2(vers.call(cim.position.x, cim.position.y), cim.size * e)
	ci.draw_rect(r_cim, Color(0.72, 0.78, 0.52))
	ci.draw_rect(r_cim, Color(0.96, 0.95, 0.90), false, 1.6 * f)
	for k in 14:
		var pt: Vector2 = r_cim.position + Vector2(rng.randf_range(0.1, 0.9) * r_cim.size.x, rng.randf_range(0.1, 0.9) * r_cim.size.y)
		ci.draw_rect(Rect2(pt, Vector2(2.0, 3.0) * f), Color(0.62, 0.62, 0.72))
	# Routes : liseré brun puis crème.
	var route := func(points: PackedVector2Array, largeur: float) -> void:
		ci.draw_polyline(points, encre, (largeur + 2.4) * f, true)
		ci.draw_polyline(points, Color(0.96, 0.90, 0.72), largeur * f, true)
	var rue := PackedVector2Array()
	x = CARTE_MONDE.position.x
	while x <= CARTE_MONDE.end.x:
		rue.append(vers.call(x, 13.0 + sin(x * 0.05) * 1.2))
		x += 4.0
	route.call(rue, 9.0)
	if monde:
		var xc: float = monde.X_CHEMIN
		var chemin := PackedVector2Array()
		var z := 13.0
		while z >= zr:
			chemin.append(vers.call(xc + sin(z * 0.08) * 0.6, z))
			z -= 2.0
		route.call(chemin, 6.0)
		# Chemins : vers l'église sur sa colline, et le long du fleuve vers l'est.
		var vers_eglise := PackedVector2Array()
		for q in QuartierEglise.CHEMIN:
			vers_eglise.append(vers.call(q.x, q.y))
		var t := 0.0
		route.call(vers_eglise, 4.5)
		var berge := PackedVector2Array()
		t = 0.0
		while t <= 1.0:
			berge.append(vers.call(lerpf(xc, 80.0, t), zr + 5.0 + sin(t * 9.0) * 2.0 + t * 6.0))
			t += 0.05
		route.call(berge, 4.0)
		route.call(PackedVector2Array([vers.call(monde.pied_perron().x, monde.pied_perron().z),
			vers.call(monde.X_PALISSADE_EST, monde.Z_PORTILLON)]), 3.0)
	# Potager : petits sillons discrets.
	for i in (6 if monde and "POTAGER" in monde else 0):
		var px: float = monde.POTAGER.position.x + 0.5 + i * 0.84
		ci.draw_line(vers.call(px, monde.POTAGER.position.y), vers.call(px, monde.POTAGER.end.y), Color(0.60, 0.62, 0.38, 0.8), 0.8 * f)
	# Bosquets : grappes de ronds verts cernés d'encre (comme dessinés à la plume).
	if monde and "positions_arbres" in monde:
		for a in monde.positions_arbres:
			var c: Vector2 = vers.call(a.x, a.z)
			for k in 4:
				var o := Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)) * f
				var r := rng.randf_range(3.5, 5.5) * f
				ci.draw_circle(c + o, r + 1.0 * f, Color(0.22, 0.36, 0.18))
				ci.draw_circle(c + o, r, Color(0.38, 0.58, 0.30))
				ci.draw_circle(c + o + Vector2(-1, -1.2) * f, r * 0.45, Color(0.56, 0.72, 0.40))
	# Maisons : petites icônes (mur clair, toit brun-rouge, contour encre).
	var maisons := [Vector2(4.2, -15.0), Vector2(13.0, 23.5), Vector2(-14.0, 23.5), Vector2(-20.0, -1.0)]
	# (La carte est affichée tournée d'un quart de tour : on dessine les icônes tournées
	# d'un quart de tour dans l'autre sens pour qu'elles apparaissent droites.)
	for i in maisons.size():
		ci.draw_set_transform(vers.call(maisons[i].x, maisons[i].y), -PI / 2.0, Vector2.ONE)
		var c := Vector2.ZERO
		var l := (9.0 if i == 0 else 7.0) * f
		var mur := Rect2(c + Vector2(-l, -l * 0.2), Vector2(l * 2.0, l * 1.3))
		var toit := PackedVector2Array([c + Vector2(-l * 1.25, -l * 0.15), c + Vector2(0, -l * 1.2), c + Vector2(l * 1.25, -l * 0.15)])
		ci.draw_rect(mur, Color(0.93, 0.88, 0.74))
		ci.draw_rect(mur, encre, false, 1.2 * f)
		ci.draw_colored_polygon(toit, Color(0.62, 0.30, 0.20))
		var t2 := toit.duplicate()
		t2.append(toit[0])
		ci.draw_polyline(t2, encre, 1.2 * f, true)
		ci.draw_rect(Rect2(c + Vector2(-l * 0.2, l * 0.45), Vector2(l * 0.4, l * 0.65)), Color(0.45, 0.28, 0.16))
	# L'église : un clocher pointu.
	ci.draw_set_transform(vers.call(QuartierEglise.EGLISE.x, QuartierEglise.EGLISE.y), -PI / 2.0, Vector2.ONE)
	var eg := Vector2(0, -12.0 * f)
	ci.draw_colored_polygon(PackedVector2Array([eg + Vector2(-3, 0) * f, eg + Vector2(0, -9) * f, eg + Vector2(3, 0) * f]), encre)
	# Le bateau à vapeur sur le fleuve.
	ci.draw_set_transform(vers.call(40.0, zr - 22.0), -PI / 2.0, Vector2.ONE)
	var b := Vector2.ZERO
	ci.draw_rect(Rect2(b + Vector2(-12, -3) * f, Vector2(24, 6) * f), Color(0.97, 0.96, 0.92))
	ci.draw_rect(Rect2(b + Vector2(-12, -3) * f, Vector2(24, 6) * f), encre, false, 1.2 * f)
	ci.draw_rect(Rect2(b + Vector2(-8, -8) * f, Vector2(14, 5) * f), Color(0.97, 0.96, 0.92))
	ci.draw_rect(Rect2(b + Vector2(-8, -8) * f, Vector2(14, 5) * f), encre, false, 1.0 * f)
	for dx in [2.0, 5.0]:
		ci.draw_rect(Rect2(b + Vector2(dx, -15) * f, Vector2(2, 7) * f), Color(0.15, 0.12, 0.12))
	ci.draw_circle(b + Vector2(-13, 0) * f, 3.0 * f, Color(0.70, 0.22, 0.16))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Icônes de lieux (comme la carte de l'image de gameplay), dessinées droites.
	var icone := func(x: float, z: float) -> void:
		ci.draw_set_transform(vers.call(x, z), -PI / 2.0, Vector2.ONE)
		ci.draw_circle(Vector2.ZERO, 9.0 * f, Color(0.93, 0.86, 0.66))
		ci.draw_arc(Vector2.ZERO, 9.0 * f, 0, TAU, 24, encre, 1.2 * f)
	# Lieux du village (table Village.LIEUX) : plan au sol + icône.
	for lieu in Village.LIEUX:
		var ce: Vector2 = Village.centre(lieu)
		var coin_a: Vector2 = vers.call(ce.x - lieu.L * 0.5, ce.y - lieu.P * 0.5)
		var coin_b: Vector2 = vers.call(ce.x + lieu.L * 0.5, ce.y + lieu.P * 0.5)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var plan := Rect2(coin_a, coin_b - coin_a).abs()
		if not lieu.get("sans_plan", false):
			ci.draw_rect(plan, Color(0.80, 0.68, 0.48) if lieu.id == "debarcadere" else Color(0.93, 0.88, 0.74))
			ci.draw_rect(plan, encre, false, 1.2 * f)
		if lieu.icone == "":
			continue
		var pi_: Vector2 = vers.call(ce.x, ce.y + (-9.0 if lieu.cote != "S" else 9.0))
		ci.draw_set_transform(pi_, -PI / 2.0, Vector2.ONE)
		ci.draw_circle(Vector2.ZERO, 7.0 * f, Color(0.93, 0.86, 0.66))
		ci.draw_arc(Vector2.ZERO, 7.0 * f, 0, TAU, 24, encre, 1.2 * f)
		match lieu.icone:
			"chope":
				ci.draw_rect(Rect2(Vector2(-3, -3) * f, Vector2(6, 7) * f), Color(0.92, 0.72, 0.30))
				ci.draw_rect(Rect2(Vector2(-3, -5) * f, Vector2(6, 2.5) * f), Color(0.98, 0.97, 0.92))
				ci.draw_rect(Rect2(Vector2(-3, -5) * f, Vector2(6, 9) * f), encre, false, 1.0 * f)
			"enseigne":
				ci.draw_rect(Rect2(Vector2(-5, -2.5) * f, Vector2(10, 5) * f), Color(0.66, 0.38, 0.20))
				ci.draw_rect(Rect2(Vector2(-5, -2.5) * f, Vector2(10, 5) * f), encre, false, 1.0 * f)
			"pain":
				ci.draw_circle(Vector2.ZERO, 3.5 * f, Color(0.88, 0.66, 0.34))
				ci.draw_arc(Vector2.ZERO, 3.5 * f, 0, TAU, 14, encre, 1.0 * f)
			"viande":
				ci.draw_circle(Vector2.ZERO, 3.2 * f, Color(0.80, 0.30, 0.28))
				ci.draw_arc(Vector2.ZERO, 3.2 * f, 0, TAU, 14, encre, 1.0 * f)
			"livre":
				ci.draw_rect(Rect2(Vector2(-5, -3) * f, Vector2(5, 6) * f), Color(0.97, 0.94, 0.84))
				ci.draw_rect(Rect2(Vector2(0, -3) * f, Vector2(5, 6) * f), Color(0.97, 0.94, 0.84))
				ci.draw_rect(Rect2(Vector2(-5, -3) * f, Vector2(10, 6) * f), encre, false, 1.0 * f)
				ci.draw_line(Vector2(0, -3) * f, Vector2(0, 3) * f, encre, 1.0 * f)
			"ancre":
				ci.draw_line(Vector2(0, -4) * f, Vector2(0, 4) * f, encre, 1.6 * f)
				ci.draw_line(Vector2(-2.5, -2) * f, Vector2(2.5, -2) * f, encre, 1.6 * f)
				ci.draw_arc(Vector2(0, 1) * f, 3.4 * f, 0.2, PI - 0.2, 10, encre, 1.6 * f)
			"arbre":
				ci.draw_circle(Vector2(0, -1) * f, 3.6 * f, Color(0.42, 0.62, 0.32))
				ci.draw_arc(Vector2(0, -1) * f, 3.6 * f, 0, TAU, 14, encre, 1.0 * f)
				ci.draw_rect(Rect2(Vector2(-0.8, 1.5) * f, Vector2(1.6, 3) * f), Color(0.50, 0.36, 0.24))
			"etoile":
				var etoile := PackedVector2Array()
				for k in 10:
					etoile.append(Vector2.from_angle(TAU * k / 10.0 - PI / 2.0) * (4.5 if k % 2 == 0 else 1.9) * f)
				ci.draw_colored_polygon(etoile, Color(0.95, 0.78, 0.25))
				ci.draw_polyline(etoile + PackedVector2Array([etoile[0]]), encre, 1.0 * f)
	# Le puits de la place.
	ci.draw_set_transform(vers.call(Village.PUITS.x, Village.PUITS.y), -PI / 2.0, Vector2.ONE)
	ci.draw_circle(Vector2.ZERO, 6.0 * f, Color(0.93, 0.86, 0.66))
	ci.draw_arc(Vector2.ZERO, 6.0 * f, 0, TAU, 20, encre, 1.2 * f)
	ci.draw_circle(Vector2.ZERO, 2.8 * f, Color(0.45, 0.68, 0.82))
	ci.draw_arc(Vector2.ZERO, 2.8 * f, 0, TAU, 12, encre, 1.0 * f)
	# Moulin au bord du fleuve : une roue à aubes.
	icone.call(-35.0, zr + 4.0)
	ci.draw_arc(Vector2.ZERO, 5.5 * f, 0, TAU, 20, Color(0.55, 0.36, 0.20), 2.0 * f)
	for k in 6:
		var ang := TAU * k / 6.0
		ci.draw_line(Vector2.ZERO, Vector2.from_angle(ang) * 5.5 * f, Color(0.55, 0.36, 0.20), 1.4 * f)
	# Lanterne du quai.
	icone.call(55.0, zr + 3.0)
	ci.draw_rect(Rect2(Vector2(-3, -4) * f, Vector2(6, 8) * f), Color(0.80, 0.86, 0.92))
	ci.draw_rect(Rect2(Vector2(-3, -4) * f, Vector2(6, 8) * f), encre, false, 1.0 * f)
	ci.draw_circle(Vector2.ZERO, 1.6 * f, Color(0.98, 0.80, 0.30))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Grain du parchemin par-dessus tout.
	for i in 500:
		var p := Vector2(rng.randf() * taille.x, rng.randf() * taille.y)
		ci.draw_circle(p, rng.randf_range(0.6, 1.4) * f, Color(0.45, 0.35, 0.2, 0.08))


func _dessiner_carte(ecran: Vector2) -> void:
	var taille := Vector2(PARCHEMIN.get_width(), PARCHEMIN.get_height()) * 0.64
	var coin := Vector2(30, ecran.y - taille.y - 22)
	_ci.draw_texture_rect(PARCHEMIN, Rect2(coin, taille), false)
	var c := coin + Vector2(187, 204) * 0.64
	var r := 80.0
	if tom == null:
		return
	if _fond_carte == null:
		_preparer_fond_carte()
	var t := Vector2(tom.global_position.x, tom.global_position.z)
	# Un disque qui montre le morceau de l'image autour de Tom.
	var cercle := _polygone_cercle(c, r, 48)
	var uvs := PackedVector2Array()
	for p in cercle:
		var w := t + _ecran_vers_monde(p - c) / ECHELLE_CARTE  # point du monde sous ce point de l'écran
		uvs.append((w - CARTE_MONDE.position) / CARTE_MONDE.size)
	_ci.draw_polygon(cercle, PackedColorArray([Color.WHITE]), uvs, _fond_carte.get_texture())
	# Les autres personnages (points jaunes).
	for n in pnjs:
		if is_instance_valid(n):
			var p := c + _monde_vers_ecran(Vector2(n.global_position.x, n.global_position.z) - t) * ECHELLE_CARTE
			if p.distance_to(c) < r - 4:
				_ci.draw_circle(p, 3.0, Color(0.98, 0.85, 0.35))
				_ci.draw_arc(p, 3.0, 0, TAU, 10, ENCRE, 1.0)
	# L'objectif : une étoile dorée, retenue au bord du cercle quand le lieu est plus loin que la carte.
	if objectif is Vector2:
		var po := _monde_vers_ecran(objectif - t) * ECHELLE_CARTE
		po = c + po.limit_length(r - 9.0)
		var etoile := PackedVector2Array()
		for k in 10:
			etoile.append(po + Vector2.from_angle(TAU * k / 10.0 - PI * 0.5) * (10.0 if k % 2 == 0 else 4.4))
		_ci.draw_colored_polygon(etoile, Color(1.0, 0.80, 0.22))
		etoile.append(etoile[0])
		_ci.draw_polyline(etoile, Color(0.45, 0.20, 0.05), 1.6, true)
	# Tom : flèche orange au centre, tournée dans sa direction.
	var d: Vector3 = tom.direction_regard()
	var avant := _monde_vers_ecran(Vector2(d.x, d.z)).normalized()
	var cote := Vector2(-avant.y, avant.x)
	var fleche := PackedVector2Array([c + avant * 10, c - avant * 6 + cote * 7, c - avant * 3, c - avant * 6 - cote * 7])
	_ci.draw_colored_polygon(fleche, Color(0.98, 0.45, 0.14))
	fleche.append(fleche[0])
	_ci.draw_polyline(fleche, Color(0.45, 0.16, 0.05), 1.5, true)
	# Bord du cercle et le « N » du nord.
	_ci.draw_arc(c, r, 0, TAU, 64, Color(0.36, 0.24, 0.14), 2.5, true)
	_texte("N", c + Vector2(r - 11, 5), 13, Color(0.36, 0.24, 0.14), HORIZONTAL_ALIGNMENT_CENTER, _police_titre, 0)


## La carte est tournée d'un quart de tour, comme sur l'image de gameplay : le nord
## (le fleuve) est à droite. Écran (x vers la droite, y vers le bas) <-> monde (x, z).
func _monde_vers_ecran(v: Vector2) -> Vector2:
	return Vector2(-v.y, v.x)


func _ecran_vers_monde(v: Vector2) -> Vector2:
	return Vector2(v.y, -v.x)


func _polygone_cercle(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(c + Vector2.from_angle(TAU * i / n) * r)
	return p


# --------------------------------------------------------------------------
# Outils (en bas à droite)
# --------------------------------------------------------------------------

func _dessiner_outils(ecran: Vector2) -> void:
	var centres := [Vector2(ecran.x - 178, ecran.y - 98), Vector2(ecran.x - 78, ecran.y - 98)]
	var r := 41.0
	# Nom de l'outil choisi + bouton pour l'utiliser.
	var nom: String = NOMS_OUTILS[outil]
	var y_nom := ecran.y - 170
	var touche := "R2" if manette else "Clic D"
	var largeur_touche := _police_titre.get_string_size(touche, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12
	_texte(nom, Vector2(ecran.x - 30 - largeur_touche, y_nom), 22, CREME, HORIZONTAL_ALIGNMENT_RIGHT, _police, 5)
	_badge_carre(Rect2(ecran.x - 22 - largeur_touche, y_nom - 18, largeur_touche, 24), touche)
	for i in 2:
		var ci: Vector2 = centres[i]
		if i == outil:
			_ci.draw_circle(ci, r + 5, Color(1.0, 0.86, 0.45, 0.55))
		var tex: Texture2D = ICONES[i]
		_ci.draw_texture_rect(tex, Rect2(ci - Vector2(r, r), Vector2(r, r) * 2), false,
			Color.WHITE if i == outil else Color(0.85, 0.85, 0.85))
		# Raccourci pour choisir l'outil : croix directionnelle (manette) ou 1 / 2 (clavier).
		if manette:
			_croix_directionnelle(ci + Vector2(0, r + 20), 0 if i == 0 else 1)
		else:
			_badge_rond(ci + Vector2(0, r + 18), str(i + 1), 11)
	# Sur l'outil choisi : le bouton pour s'en servir.
	var co: Vector2 = centres[outil]
	_badge_carre(Rect2(co + Vector2(r * 0.45, r * 0.5), Vector2(largeur_touche, 22)), touche)
	if outil == 0 and manette:
		_badge_bouton(centres[0] + Vector2(-r * 0.72, -r * 0.72))


## Petite croix directionnelle ; « bras » = 0 gauche, 1 droite (celui qui est allumé).
func _croix_directionnelle(c: Vector2, bras: int) -> void:
	var l := 7.0
	var e := 6.0
	for v in [Rect2(c.x - e * 0.5, c.y - l - e * 0.5, e, l * 2 + e), Rect2(c.x - l - e * 0.5, c.y - e * 0.5, l * 2 + e, e)]:
		_rect_arrondi(v.grow(1.5), ENCRE, 2)
		_rect_arrondi(v, Color(0.93, 0.92, 0.88), 1.5)
	var x := c.x - l if bras == 0 else c.x + l
	_ci.draw_rect(Rect2(x - e * 0.5 + 1, c.y - e * 0.5 + 1, e - 2, e - 2), Color(0.25, 0.25, 0.25))


# --------------------------------------------------------------------------
# Invite « ✕ Parler » au-dessus de la cible
# --------------------------------------------------------------------------

func _dessiner_invite() -> void:
	if invite.is_empty() or not dialogue.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(invite.position):
		return
	var p := cam.unproject_position(invite.position)
	_badge_bouton(p + Vector2(-34, 0))
	_texte(invite.texte, p + Vector2(-16, 8), 24, CREME, HORIZONTAL_ALIGNMENT_LEFT, _police_titre, 6)


## Le bouton « interagir » : ✕ bleu de manette, ou la touche E du clavier.
func _badge_bouton(c: Vector2) -> void:
	_ci.draw_circle(c, 15, Color(0.92, 0.92, 0.95))
	_ci.draw_circle(c, 13.5, Color(0.16, 0.17, 0.22))
	if manette:
		var b := Color(0.47, 0.66, 0.98)
		_ci.draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), b, 3.0, true)
		_ci.draw_line(c + Vector2(6, -6), c + Vector2(-6, 6), b, 3.0, true)
	else:
		_texte("E", c + Vector2(0, 6), 17, CREME, HORIZONTAL_ALIGNMENT_CENTER, _police_titre, 0)


func _badge_rond(c: Vector2, texte: String, r: float) -> void:
	_ci.draw_circle(c, r + 1.5, Color(0.92, 0.92, 0.95))
	_ci.draw_circle(c, r, Color(0.16, 0.17, 0.22))
	_texte(texte, c + Vector2(0, 5), 14, CREME, HORIZONTAL_ALIGNMENT_CENTER, _police_titre, 0)


func _badge_carre(r: Rect2, texte: String) -> void:
	_rect_arrondi(r.grow(1.5), Color(0.92, 0.92, 0.95), 6)
	_rect_arrondi(r, Color(0.16, 0.17, 0.22), 5)
	_texte(texte, Vector2(r.get_center().x, r.position.y + r.size.y * 0.5 + 5.5), 15, CREME,
		HORIZONTAL_ALIGNMENT_CENTER, _police_titre, 0)


# --------------------------------------------------------------------------
# Boîte de dialogue
# --------------------------------------------------------------------------

func _dessiner_dialogue(ecran: Vector2) -> void:
	if dialogue.is_empty():
		return
	var l := minf(760.0, ecran.x - 620)
	l = maxf(l, 520.0)
	var reponses: Array = dialogue.get("reponses", [])
	var h := 128.0 if reponses.is_empty() else 74.0 + 38.0 * reponses.size()
	var r := Rect2((ecran.x - l) * 0.5, ecran.y - 40 - h, l, h)
	_rect_arrondi(r.grow(4), BOIS_FONCE, 18)
	_rect_arrondi(r, Color(0.95, 0.90, 0.76), 15)
	_rect_arrondi(r.grow(-6), Color(0.98, 0.95, 0.85), 12)
	# Nom dans un cartouche de bois.
	var nom: String = dialogue.nom
	var ln := _police_titre.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 28
	var cartouche := Rect2(r.position + Vector2(24, -18), Vector2(ln, 34))
	_rect_arrondi(cartouche.grow(2), BOIS_FONCE, 9)
	_rect_arrondi(cartouche, BOIS_CLAIR, 8)
	_texte(nom, cartouche.position + Vector2(14, 25), 22, CREME, HORIZONTAL_ALIGNMENT_LEFT, _police_titre, 4)
	_ci.draw_multiline_string(_police, r.position + Vector2(26, 50), dialogue.texte, HORIZONTAL_ALIGNMENT_LEFT,
		r.size.x - 52, 21, 3, Color(0.22, 0.14, 0.09))
	# Une question : les réponses en dessous, celle qu'on va choisir surlignée.
	for i in reponses.size():
		var ligne := Rect2(r.position + Vector2(22, 64 + 38 * i), Vector2(r.size.x - 44, 33))
		var choisie: bool = i == int(dialogue.get("choisie", 0))
		if choisie:
			_rect_arrondi(ligne, BOIS_CLAIR, 9)
		_texte(reponses[i], ligne.position + Vector2(18, 23), 20, CREME if choisie else Color(0.36, 0.24, 0.15),
			HORIZONTAL_ALIGNMENT_LEFT, _police, 4 if choisie else 0)
		if choisie:
			_badge_bouton(ligne.position + Vector2(ligne.size.x - 20, 16.5))
	if not reponses.is_empty():
		return
	_badge_bouton(r.end - Vector2(26, 24))


# --------------------------------------------------------------------------
# Outils de dessin
# --------------------------------------------------------------------------

## Texte avec un contour sombre (lisible sur n'importe quel fond, comme sur l'image).
func _texte(t: String, pos: Vector2, taille: int, couleur: Color, align := HORIZONTAL_ALIGNMENT_LEFT,
		police: Font = null, contour := 5) -> void:
	if police == null:
		police = _police
	var p := pos
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		p.x -= police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	if contour > 0:
		_ci.draw_string_outline(police, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, contour, Color(ENCRE, couleur.a))
	_ci.draw_string(police, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


func _rect_arrondi(r: Rect2, couleur: Color, rayon: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = couleur
	sb.set_corner_radius_all(int(minf(rayon, minf(r.size.x, r.size.y) * 0.5)))
	sb.anti_aliasing = true
	_ci.draw_style_box(sb, r)
