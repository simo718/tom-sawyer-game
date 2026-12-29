class_name CaseJim
extends Node3D
## La case de Jim, au bout sud de la grange rouge, dans la cour de Tante Polly (29/12/2026).
## D'après l'animé : dehors ép. 23 02:00 et ép. 33 04:47, 10:23 ; dedans ép. 33 05:06 à 05:41 et ép. 34 02:10.
## Une seule pièce, dans le monde (pas de lieu à part) : la porte s'ouvre toute seule quand Tom approche, et dedans le toit et les
## murs placés entre la caméra et Tom s'effacent. Huck et le chien attendent dehors.
## construire() pose le décor (appelé par cour_polly.gd) ; le noeud, ajouté par jeu.gd, fait la porte et la vue.

const X_FOND := -13.5
const X_FACE := -9.5         # façade de la porte, vers la cour
const Z_NORD := -18.5        # contre la grange
const Z_SUD := -14.45        # le côté à la fenêtre, à 90° de la porte (ép. 10 22:04, ép. 33 10:23)
const H := 2.5               # hauteur des murs
const FAITE := 3.55          # un seul toit bas, faîte est-ouest, pignon au-dessus de la porte
const EP := 0.14
const SOCLE := 0.18          # ce qui reste d'un mur effacé
const Z_PORTE := -17.2
const LARGE_PORTE := 1.1
const HAUT_PORTE := 2.15
const X_FENETRE := -11.2
const LARGE_FENETRE := 0.68
const BAS_FENETRE := 1.05
const HAUT_FENETRE := 2.3
const POELE := Vector2(-12.4, -14.95)   # (x, z) du poêle ; son tuyau sort à gauche de la fenêtre
## La petite cour de terre côté fenêtre, à l'ouest du jardin (x0, z0, x1, z1), fermée de hautes planches brunes.
const COURETTE := Rect2(-13.5, -14.45, 4.0, 3.95)

## Les murs qui s'effacent : nom du groupe, côté extérieur, un point du mur.
const MURS := [
	["CaseJimFacade", Vector3.RIGHT, Vector3(X_FACE, 0, 0)],
	["CaseJimSud", Vector3.BACK, Vector3(0, 0, Z_SUD)],
	["CaseJimNord", Vector3.FORWARD, Vector3(0, 0, Z_NORD)],
	["CaseJimFond", Vector3.LEFT, Vector3(X_FOND, 0, 0)],
]

var tom: Node3D
var huck: Pnj
var chien: Node3D
var camera: Node3D
var cour: Node3D
var cabane: Node              # la cabane de Huck rappelle le chien à chaque image : mise en pause tant que Tom est ici
var dedans := false

var _porte: Node3D
var _porte_ouverte := false
var _murs: Array[Dictionary] = []
var _grange: Node3D
var _dehors := {}
var _chien_face_camera := false


# --------------------------------------------------------------------------
# Le décor
# --------------------------------------------------------------------------

static func construire(c: Node3D) -> void:
	var rouge := Materiaux.decor(Color8(146, 80, 56), {seuil = -0.45, teinte_ombre = Color(0.80, 0.76, 0.76), force_pinceau = 0.16, ligne = 0.012})
	var sombre := Materiaux.decor(Color8(108, 54, 42), {seuil = -0.45, teinte_ombre = Color(0.80, 0.76, 0.76), force_pinceau = 0.16, ligne = 0.014})
	var toit := Materiaux.decor(Color8(86, 58, 62), {motif = 7, pas_motif = 0.24, force_motif = 0.45, teinte_ombre = c.OMBRE_CHAUDE, force_pinceau = 0.14, ligne = 0.016})
	var bois := Materiaux.decor(Color8(128, 84, 56), {force_pinceau = 0.16, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.014})
	# Dedans : planches sombres, deux tons d'un rang à l'autre et un joint presque noir (ép. 34 02:10).
	var planches: Array = []
	for couleur in [Color8(92, 64, 56), Color8(80, 54, 50)]:
		planches.append(Materiaux.decor(couleur, {seuil = -0.6, force_pinceau = 0.2, teinte_ombre = Color(0.82, 0.78, 0.82), ligne = 0.0}))
	var joint := Materiaux.decor(Color8(38, 26, 28), {seuil = -0.9, ligne = 0.0})
	var plancher := Materiaux.decor(Color8(116, 88, 68), {force_pinceau = 0.2, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.006})
	var fer := Materiaux.decor(Color8(70, 68, 80), {force_pinceau = 0.08, ligne = 0.012})
	var drap := Materiaux.decor(Color8(160, 178, 148), {force_pinceau = 0.1, ligne = 0.012})
	var toile := Materiaux.decor(Color8(204, 196, 174), {force_pinceau = 0.1, ligne = 0.01})
	var email := Materiaux.decor(Color8(96, 130, 172), {force_pinceau = 0.05, ligne = 0.008})
	var paille := Materiaux.decor(Color8(214, 178, 108), {force_pinceau = 0.25, ligne = 0.01})

	var base: Node3D = c._groupe("CaseJim", Vector3.ZERO)
	var facade: Node3D = c._groupe("CaseJimFacade", Vector3.ZERO)
	var sud: Node3D = c._groupe("CaseJimSud", Vector3.ZERO)
	var nord: Node3D = c._groupe("CaseJimNord", Vector3.ZERO)
	var fond: Node3D = c._groupe("CaseJimFond", Vector3.ZERO)
	var toiture: Node3D = c._groupe("CaseJimToit", Vector3.ZERO)

	# Un mur de planches à clins (horizontales) : « axe_x » = le mur court le long de x. Le bas reste (socle), le haut peut s'effacer.
	# « interieur » : le signe du côté de la pièce, pour le doublage en planches sombres.
	var mur := func(haut: Node3D, axe_x: bool, ou: float, a: float, b: float, y0: float, y1: float, interieur: float) -> void:
		var vers := Vector3(0, 0, interieur) if axe_x else Vector3(interieur, 0, 0)
		var y := y0
		var rang := 0
		while y < y1 - 0.001:
			var h := minf(0.2, y1 - y)
			var g: Node3D = base if y + h <= SOCLE + 0.03 else haut
			var milieu := (a + b) * 0.5
			var p := Vector3(milieu, y + h * 0.5, ou) if axe_x else Vector3(ou, y + h * 0.5, milieu)
			var t := Vector3(b - a, h - 0.006, EP * 0.5) if axe_x else Vector3(EP * 0.5, h - 0.006, b - a)
			c._boite(g, t, p - vers * (EP * 0.25 + 0.006 * (rang % 2)), rouge)
			c._boite(g, t, p + vers * EP * 0.25, planches[(rang * 3 + rang / 2) % 2], Vector3.ZERO, 0.0)
			var long := Vector3(b - a, 0.016, 0.008) if axe_x else Vector3(0.008, 0.016, b - a)
			c._boite(g, long, p + vers * (EP * 0.5 + 0.004) + Vector3(0, h * 0.5 - 0.004, 0), joint, Vector3.ZERO, 0.0)
			y += h
			rang += 1
		var centre := Vector3((a + b) * 0.5, (y0 + y1) * 0.5, ou) if axe_x else Vector3(ou, (y0 + y1) * 0.5, (a + b) * 0.5)
		c._collision(base, Vector3(b - a, y1 - y0, EP) if axe_x else Vector3(EP, y1 - y0, b - a), centre)

	var xa := X_FACE - EP * 0.5
	var zs := Z_SUD - EP * 0.5
	var p0 := Z_PORTE - LARGE_PORTE * 0.5
	var p1 := Z_PORTE + LARGE_PORTE * 0.5
	var f0 := X_FENETRE - LARGE_FENETRE * 0.5
	var f1 := X_FENETRE + LARGE_FENETRE * 0.5
	# Façade de la porte.
	mur.call(facade, false, xa, Z_NORD, p0, 0.0, H, -1.0)
	mur.call(facade, false, xa, p1, Z_SUD, 0.0, H, -1.0)
	mur.call(facade, false, xa, p0, p1, HAUT_PORTE, H, -1.0)
	# Côté sud, autour de la fenêtre.
	mur.call(sud, true, zs, X_FOND, f0, 0.0, H, -1.0)
	mur.call(sud, true, zs, f1, X_FACE, 0.0, H, -1.0)
	mur.call(sud, true, zs, f0, f1, 0.0, BAS_FENETRE, -1.0)
	mur.call(sud, true, zs, f0, f1, HAUT_FENETRE, H, -1.0)
	# Nord et fond.
	mur.call(nord, true, Z_NORD + EP * 0.5, X_FOND, X_FACE, 0.0, H, 1.0)
	mur.call(fond, false, X_FOND + EP * 0.5, Z_NORD, Z_SUD, 0.0, H, 1.0)
	# Cornières dehors, poteaux d'angle dedans.
	for q: Array in [[facade, X_FACE, Z_SUD], [facade, X_FACE, Z_NORD], [fond, X_FOND, Z_SUD], [fond, X_FOND, Z_NORD]]:
		c._boite(q[0], Vector3(0.11, H - SOCLE, 0.11), Vector3(q[1] + (0.03 if q[1] == X_FOND else -0.03), (H + SOCLE) * 0.5, q[2]), sombre)
		c._boite(q[0], Vector3(0.1, H, 0.1), Vector3(q[1] + (EP + 0.04 if q[1] == X_FOND else -EP - 0.04), H * 0.5, q[2] + (EP + 0.04 if q[2] == Z_NORD else -EP - 0.04)), sombre)

	# Fenêtre à guillotine, haute et étroite : 2 carreaux de large sur 4 de haut (ép. 23 02:00, ép. 33 10:23).
	var zf := Z_SUD - 0.03
	var cadre := Materiaux.decor(Color8(176, 136, 94), {force_pinceau = 0.12, teinte_ombre = c.OMBRE_CHAUDE, ligne = 0.012})
	var vitre := Materiaux.decor(Color8(66, 96, 108), {seuil = -0.9, force_pinceau = 0.3, taille_pinceau = 0.4, ligne = 0.0})
	c._boite(sud, Vector3(LARGE_FENETRE, HAUT_FENETRE - BAS_FENETRE, 0.012), Vector3(X_FENETRE, (BAS_FENETRE + HAUT_FENETRE) * 0.5, zf - 0.05), vitre, Vector3.ZERO, 0.0)
	var yf := (BAS_FENETRE + HAUT_FENETRE) * 0.5
	var hf := HAUT_FENETRE - BAS_FENETRE
	for y: float in [BAS_FENETRE, HAUT_FENETRE]:
		c._boite(sud, Vector3(LARGE_FENETRE + 0.14, 0.09, 0.16), Vector3(X_FENETRE, y, zf), cadre)
	for x: float in [f0, f1]:
		c._boite(sud, Vector3(0.08, hf + 0.06, 0.16), Vector3(x, yf, zf), cadre)
	c._boite(sud, Vector3(LARGE_FENETRE, 0.07, 0.07), Vector3(X_FENETRE, yf, zf - 0.02), cadre)
	c._boite(sud, Vector3(0.035, hf, 0.04), Vector3(X_FENETRE, yf, zf - 0.03), cadre, Vector3.ZERO, 0.0)
	for y: float in [BAS_FENETRE + hf * 0.25, BAS_FENETRE + hf * 0.75]:
		c._boite(sud, Vector3(LARGE_FENETRE, 0.03, 0.04), Vector3(X_FENETRE, y, zf - 0.03), cadre, Vector3.ZERO, 0.0)
	for y: float in [BAS_FENETRE + hf * 0.25, BAS_FENETRE + hf * 0.75]:   # les mêmes petits bois, vus de dehors
		c._boite(sud, Vector3(LARGE_FENETRE, 0.03, 0.012), Vector3(X_FENETRE, y, zf - 0.035), cadre, Vector3.ZERO, 0.0)
	# Encadrement de la porte et petite rampe de planches devant le seuil.
	for z: float in [p0 - 0.04, p1 + 0.04]:
		c._boite(facade, Vector3(0.17, HAUT_PORTE, 0.09), Vector3(xa + 0.02, HAUT_PORTE * 0.5, z), bois)
	c._boite(facade, Vector3(0.17, 0.1, LARGE_PORTE + 0.18), Vector3(xa + 0.02, HAUT_PORTE + 0.04, Z_PORTE), bois)
	for i in 4:
		c._boite(base, Vector3(0.11, 0.05, 1.05), Vector3(X_FACE + 0.07 + i * 0.12, 0.085 - i * 0.015, Z_PORTE), bois)

	# Le toit : un seul, bas, faîte est-ouest ; les deux pignons en bandes de planches.
	var demi := (Z_SUD - Z_NORD) * 0.5
	var zm := (Z_SUD + Z_NORD) * 0.5
	var pente := atan2(FAITE - H, demi)
	var longueur := demi / cos(pente) + 0.22
	var x_long := X_FACE - X_FOND + 0.4
	var xm := (X_FACE + X_FOND) * 0.5
	for s: float in [-1.0, 1.0]:
		var milieu := Vector3(xm + 0.05, FAITE - longueur * 0.5 * sin(pente) + 0.05, zm + s * longueur * 0.5 * cos(pente))
		c._boite(toiture, Vector3(x_long, 0.09, longueur), milieu, toit, Vector3(rad_to_deg(pente) * s, 0, 0))
		c._boite(toiture, Vector3(0.08, 0.13, longueur), milieu + Vector3(x_long * 0.5 + 0.02, -0.06, 0), bois, Vector3(rad_to_deg(pente) * s, 0, 0), 0.0)
	c._boite(toiture, Vector3(x_long + 0.04, 0.11, 0.18), Vector3(xm + 0.05, FAITE + 0.1, zm), sombre)
	for q: Array in [[facade, xa], [fond, X_FOND + EP * 0.5]]:
		var n := 18
		for i in n:
			var z := Z_NORD + (i + 0.5) * demi * 2.0 / n
			var haut := (FAITE - H) * (1.0 - absf(z - zm) / demi)
			c._boite(q[0], Vector3(EP * 0.8 + 0.012 * (i % 2), haut, demi * 2.0 / n - 0.008), Vector3(q[1], H + haut * 0.5, z), rouge)
	# Poutres apparentes.
	for x: float in [-12.3, -10.8]:
		c._boite(toiture, Vector3(0.11, 0.11, Z_SUD - Z_NORD - EP), Vector3(x, H - 0.02, zm), bois)

	# Le tuyau de poêle : il sort à gauche de la fenêtre, fait un coude et monte au-dessus du toit (ép. 23 02:00).
	var zt := Z_SUD + 0.22
	c._tige(sud, Vector3(POELE.x, 1.95, Z_SUD - 0.05), Vector3(POELE.x, 1.95, zt), 0.085, 0.085, fer)
	c._tige(sud, Vector3(POELE.x, 1.9, zt), Vector3(POELE.x, 3.95, zt), 0.085, 0.085, fer)
	c._cylindre(sud, 0.02, 0.19, 0.12, Vector3(POELE.x, 4.06, zt), fer)
	c._boite(sud, Vector3(0.22, 0.22, 0.05), Vector3(POELE.x, 1.95, Z_SUD + 0.01), fer)
	for dx: float in [-0.5, 0.5]:
		c._tige(sud, Vector3(POELE.x, 3.3, zt), Vector3(POELE.x + dx, 2.6, Z_SUD - 0.05), 0.008, 0.008, fer)

	# Sous la fenêtre : les longs rondins entre deux piquets, les bûches sciées côté porte (ép. 33 10:23).
	for rang in 4:
		for i in 2:
			var z := Z_SUD + 0.17 + i * 0.2 + (rang % 2) * 0.03
			c._tige(base, Vector3(-12.55 - 0.04 * (rang % 2), 0.09 + rang * 0.17, z), Vector3(-10.55, 0.09 + rang * 0.17, z), 0.082, 0.088, c.m.tronc)
	for x: float in [-12.2, -10.9]:
		c._cylindre(base, 0.035, 0.04, 0.95, Vector3(x, 0.47, Z_SUD + 0.52), bois)
	for rang in 4:
		for i in 3 - (rang + 1) / 2:
			var p := Vector3(-10.42 + i * 0.18 + (rang % 2) * 0.09, 0.09 + rang * 0.155, Z_SUD + 0.27)
			c._cylindre(base, 0.088, 0.088, 0.42, p, c.m.tronc, Vector3(90, 0, 0))
			c._cylindre(base, 0.07, 0.07, 0.012, p + Vector3(0, 0, 0.212), c.m.tuteur_clair, Vector3(90, 0, 0))
	c._collision(base, Vector3(2.62, 0.8, 0.58), Vector3(-11.29, 0.4, Z_SUD + 0.29))

	# La courette : terre battue et hautes planches brunes à l'ouest et au sud (ép. 23 02:00, ép. 33 10:23).
	var brutes: Array = []
	for couleur in [Color8(150, 112, 78), Color8(136, 100, 70)]:
		brutes.append(Materiaux.decor(couleur, {teinte_ombre = c.OMBRE_CHAUDE, force_pinceau = 0.14}))
	var cloture: Node3D = c._groupe("CaseJimCloture", Vector3.ZERO)
	Abords.cloture_planches(c, cloture, [Vector2(X_FOND - 0.1, -25.5), Vector2(X_FOND - 0.1, COURETTE.end.y), Vector2(COURETTE.end.x, COURETTE.end.y)], 2.3, brutes, 33)

	# ---- Dedans (ép. 34 02:10) ----
	c._plan(base, Vector2(X_FACE - X_FOND - EP * 2.0, Z_SUD - Z_NORD - EP * 2.0), Vector3(xm, 0.062, zm), plancher)
	for i in 14:
		c._boite(base, Vector3(3.7, 0.004, 0.016), Vector3(xm, 0.065, Z_NORD + 0.3 + i * 0.27), joint, Vector3.ZERO, 0.0)
	# Le lit de planches, le long du mur nord.
	var lit := Vector3(-12.33, 0, -17.82)
	c._boite(base, Vector3(1.95, 0.26, 0.9), lit + Vector3(0, 0.25, 0), bois)
	for dx: float in [-0.93, 0.93]:
		for dz: float in [-0.41, 0.41]:
			c._boite(base, Vector3(0.09, 0.5, 0.09), lit + Vector3(dx, 0.25, dz), sombre)
	c._boite(base, Vector3(0.07, 0.42, 0.9), lit + Vector3(-0.95, 0.62, 0), bois)
	c._boite(base, Vector3(1.88, 0.14, 0.84), lit + Vector3(0, 0.45, 0), toile)
	c._boite(base, Vector3(1.25, 0.09, 0.82), lit + Vector3(0.33, 0.54, 0), drap)
	c._cylindre(base, 0.07, 0.07, 1.25, lit + Vector3(0.33, 0.55, 0.36), drap, Vector3(0, 0, 90))
	c._boite(base, Vector3(1.25, 0.2, 0.04), lit + Vector3(0.33, 0.42, 0.455), drap)
	c._boite(base, Vector3(0.07, 0.24, 0.9), lit + Vector3(0.95, 0.52, 0), bois)
	c._boite(base, Vector3(0.34, 0.11, 0.56), lit + Vector3(-0.68, 0.56, 0), toile)
	c._collision(base, Vector3(2.0, 0.55, 0.9), lit + Vector3(0, 0.27, 0))
	# La table sous la fenêtre ; la cafetière à bec et la tasse à anse en émail bleu (ép. 34 02:10), la lanterne (ép. 33 05:22).
	var table := Vector3(X_FENETRE, 0, -14.92)
	c._boite(base, Vector3(0.95, 0.06, 0.6), table + Vector3(0, 0.72, 0), bois)
	c._boite(base, Vector3(0.85, 0.14, 0.5), table + Vector3(0, 0.62, 0), sombre)
	for dx: float in [-0.4, 0.4]:
		for dz: float in [-0.23, 0.23]:
			c._boite(base, Vector3(0.07, 0.69, 0.07), table + Vector3(dx, 0.345, dz), sombre)
	c._collision(base, Vector3(0.95, 0.75, 0.6), table + Vector3(0, 0.375, 0))
	var cafe := table + Vector3(-0.2, 0.75, -0.05)
	c._cylindre(base, 0.07, 0.11, 0.34, cafe + Vector3(0, 0.17, 0), email)
	c._cylindre(base, 0.03, 0.075, 0.05, cafe + Vector3(0, 0.365, 0), email)
	c._cylindre(base, 0.022, 0.022, 0.035, cafe + Vector3(0, 0.405, 0), fer)
	c._tige(base, cafe + Vector3(0.08, 0.1, 0), cafe + Vector3(0.18, 0.24, 0), 0.028, 0.018, email)
	c._tige(base, cafe + Vector3(0.18, 0.24, 0), cafe + Vector3(0.2, 0.33, 0), 0.018, 0.012, email)
	for q: Array in [[Vector3(-0.08, 0.29, 0), Vector3(-0.17, 0.27, 0)], [Vector3(-0.17, 0.27, 0), Vector3(-0.18, 0.13, 0)], [Vector3(-0.18, 0.13, 0), Vector3(-0.09, 0.08, 0)]]:
		c._tige(base, cafe + q[0], cafe + q[1], 0.014, 0.014, email)
	var tasse := table + Vector3(0.1, 0.75, -0.12)
	c._cylindre(base, 0.065, 0.055, 0.11, tasse + Vector3(0, 0.055, 0), email)
	for q: Array in [[Vector3(0.05, 0.09, 0), Vector3(0.11, 0.08, 0)], [Vector3(0.11, 0.08, 0), Vector3(0.105, 0.035, 0)], [Vector3(0.105, 0.035, 0), Vector3(0.05, 0.025, 0)]]:
		c._tige(base, tasse + q[0], tasse + q[1], 0.011, 0.011, email)
	var lanterne := table + Vector3(0.32, 0.75, 0.08)
	c._cylindre(base, 0.085, 0.085, 0.025, lanterne + Vector3(0, 0.012, 0), fer)
	c._cylindre(base, 0.028, 0.028, 0.12, lanterne + Vector3(0, 0.085, 0), Materiaux.decor(Color8(246, 222, 150), {ligne = 0.006, seuil = -0.95}))
	for a in 4:
		var d := Vector3(0.065, 0, 0).rotated(Vector3.UP, a * PI * 0.5)
		c._tige(base, lanterne + d, lanterne + d + Vector3(0, 0.2, 0), 0.007, 0.007, fer)
	c._cylindre(base, 0.015, 0.085, 0.07, lanterne + Vector3(0, 0.235, 0), fer)
	c._tige(base, lanterne + Vector3(-0.03, 0.27, 0), lanterne + Vector3(0, 0.32, 0), 0.007, 0.007, fer)
	c._tige(base, lanterne + Vector3(0, 0.32, 0), lanterne + Vector3(0.03, 0.27, 0), 0.007, 0.007, fer)
	var tabouret := Vector3(-10.35, 0, -15.0)
	c._cylindre(base, 0.19, 0.19, 0.06, tabouret + Vector3(0, 0.43, 0), bois)
	for a in 3:
		var d := Vector3(0.12, 0, 0).rotated(Vector3.UP, a * TAU / 3.0)
		c._tige(base, tabouret + d * 1.3, tabouret + d * 0.6 + Vector3(0, 0.42, 0), 0.03, 0.025, sombre)
	c._collision(base, Vector3(0.38, 0.46, 0.38), tabouret + Vector3(0, 0.23, 0))
	# Le petit poêle de fonte et son tuyau.
	var poele := Vector3(POELE.x, 0, POELE.y)
	for dx: float in [-0.17, 0.17]:
		for dz: float in [-0.14, 0.14]:
			c._boite(base, Vector3(0.05, 0.16, 0.05), poele + Vector3(dx, 0.08, dz), fer)
	c._boite(base, Vector3(0.46, 0.42, 0.38), poele + Vector3(0, 0.37, 0), fer)
	c._boite(base, Vector3(0.52, 0.04, 0.44), poele + Vector3(0, 0.6, 0), fer)
	c._tige(base, poele + Vector3(0, 0.6, 0), poele + Vector3(0, 1.95, 0), 0.075, 0.075, fer)
	c._tige(base, poele + Vector3(0, 1.95, 0), Vector3(POELE.x, 1.95, Z_SUD - EP), 0.075, 0.075, fer)
	c._collision(base, Vector3(0.52, 1.0, 0.44), poele + Vector3(0, 0.5, 0))
	# Accrochés aux murs (ils partent avec eux) : une étagère et deux pots, le chapeau de paille de Jim, son linge.
	var xi := X_FOND + EP + 0.13
	c._boite(fond, Vector3(0.24, 0.05, 1.3), Vector3(xi, 1.55, -16.2), bois)
	for q: Array in [[-16.5, 0.1, email], [-15.95, 0.085, toile]]:
		c._cylindre(fond, q[1] * 0.85, q[1], 0.2, Vector3(xi, 1.68, q[0]), q[2])
	var chapeau := Vector3(-10.4, 1.65, Z_NORD + EP + 0.06)
	c._cylindre(nord, 0.3, 0.3, 0.03, chapeau, paille, Vector3(90, 0, 0))
	c._cylindre(nord, 0.13, 0.16, 0.14, chapeau + Vector3(0, 0, 0.07), paille, Vector3(90, 0, 0))


# --------------------------------------------------------------------------
# La porte, la vue, Huck et le chien
# --------------------------------------------------------------------------

func _ready() -> void:
	process_priority = 1   # après la caméra
	for d: Array in MURS + [["CaseJimToit", Vector3.UP, Vector3(0, H, 0)]]:
		var n: Node3D = cour.get_node_or_null(d[0])
		if n:
			var pieces: Array = []
			for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
				pieces.append([g, g.cast_shadow])
			_murs.append({normale = d[1], point = d[2], pieces = pieces, efface = false})
	_grange = cour.get_node_or_null("GrangeCour")
	_construire_porte()


## La porte de planches à traverses en Z (ép. 34 02:10) : elle pivote vers l'intérieur.
func _construire_porte() -> void:
	_porte = Node3D.new()
	_porte.name = "Porte"
	_porte.position = Vector3(X_FACE - EP - 0.03, 0, Z_PORTE - LARGE_PORTE * 0.5)
	add_child(_porte)
	var planches := Materiaux.decor(Color8(112, 62, 46), {force_pinceau = 0.18, teinte_ombre = Color(0.80, 0.76, 0.76), ligne = 0.012})
	var traverses := Materiaux.decor(Color8(140, 90, 60), {force_pinceau = 0.16, ligne = 0.012})
	var large := LARGE_PORTE / 5.0
	for i in 5:
		cour._boite(_porte, Vector3(0.05, HAUT_PORTE - 0.04, large - 0.008), Vector3(0.006 * (i % 2), HAUT_PORTE * 0.5, (i + 0.5) * large), planches)
	# Les traverses en Z sont côté pièce ; dehors, les planches sont nues (ép. 33 04:47).
	var x := -0.042
	for y: float in [0.3, 1.8]:
		cour._boite(_porte, Vector3(0.03, 0.12, LARGE_PORTE - 0.08), Vector3(x, y, LARGE_PORTE * 0.5), traverses)
	cour._boite(_porte, Vector3(0.026, 0.11, 1.76), Vector3(x, 1.05, LARGE_PORTE * 0.5), traverses, Vector3(-atan2(1.5, LARGE_PORTE - 0.1) * 180.0 / PI, 0, 0))
	var metal := Materiaux.decor(Color8(92, 92, 108), {ligne = 0.008})
	cour._boite(_porte, Vector3(0.03, 0.3, 0.03), Vector3(x - 0.045, 1.15, LARGE_PORTE - 0.14), metal)
	cour._boite(_porte, Vector3(0.03, 0.04, 0.12), Vector3(0.045, 1.1, LARGE_PORTE - 0.12), metal)


## Vrai si ce point du monde est dans la pièce (marge > 0 : franchement entré).
func dans_la_case(p: Vector3, marge := 0.0) -> bool:
	return p.y < 2.4 and p.x > X_FOND + EP - 0.02 and p.x < X_FACE - EP - marge and p.z > Z_NORD + EP - 0.02 and p.z < Z_SUD - EP + 0.02


func _process(delta: float) -> void:
	var p: Vector3 = tom.global_position
	var seuil := Vector3(X_FACE - 0.1, 0, Z_PORTE)
	var pres := Vector2(p.x - seuil.x, p.z - seuil.z).length() < (1.5 if dedans else (2.1 if _porte_ouverte else 1.8)) and p.y < 2.0
	_porte_ouverte = pres
	_porte.rotation.y = lerp_angle(_porte.rotation.y, deg_to_rad(-100.0) if _porte_ouverte else 0.0, 1.0 - exp(-6.0 * delta))

	var ici := dans_la_case(p, 0.0 if dedans else 0.15)
	if ici != dedans:
		_entrer(ici)
	var oeil := get_viewport().get_camera_3d()
	if oeil == null:
		return
	var c := oeil.global_position
	for m in _murs:
		var cache: bool = dedans and (m.normale == Vector3.UP or (c - m.point).dot(m.normale) > -0.3)
		if cache != m.efface:
			m.efface = cache
			for q in m.pieces:
				if q[1] == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					q[0].visible = not cache
				else:                                         # effacé pour l'oeil, mais la pièce reste à l'ombre
					q[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if cache else q[1]
	# La grange, contre le mur nord, bouche la vue quand la caméra passe de ce côté.
	if _grange:
		_grange.visible = not (dedans and c.z < Z_NORD + 0.3)


## La vue change en entrant (plongée, le bras ne bute plus sur les murs) et revient en sortant.
func _entrer(oui: bool) -> void:
	dedans = oui
	var bras: SpringArm3D = camera.get_node("Bras")
	if oui:
		_dehors = {distance = camera.distance, visee = camera.hauteur_visee, tangage = camera.tangage, masque = bras.collision_mask}
		camera.distance = 3.9
		camera.hauteur_visee = 1.1
		camera.tangage = -0.68
		bras.collision_mask = 0
		if chien.guide != null or chien.face_camera:
			_chien_face_camera = chien.face_camera
		huck.arreter()
		huck.guide = null
		chien.guide = null
		chien.face_camera = false
		# Ils attendent dans la cour, assez loin pour que « Parler » ne passe pas à travers le mur.
		huck.global_position = Vector3(-7.9, 0.05, -19.6)
		chien.global_position = Vector3(-8.2, 0.05, -20.4)
		huck.velocity = Vector3.ZERO
		chien.velocity = Vector3.ZERO
		huck.regarder(Vector3(X_FACE, 0, Z_PORTE))
	else:
		camera.distance = _dehors.distance
		camera.hauteur_visee = _dehors.visee
		camera.tangage = _dehors.tangage
		bras.collision_mask = _dehors.masque
		huck.guide = tom
		chien.guide = tom
		chien.face_camera = _chien_face_camera
	if cabane:
		cabane.process_mode = Node.PROCESS_MODE_DISABLED if oui else Node.PROCESS_MODE_INHERIT


## La sauvegarde garde l'inclinaison du dehors (sinon la partie reprend en plongée).
func completer_sauvegarde(d: Dictionary) -> void:
	if dedans:
		d.tangage = _dehors.tangage
