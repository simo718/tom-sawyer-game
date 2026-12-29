class_name HabitantsRue
extends RefCounted
## Les habitants de la rue principale de Saint-Petersburg (15/12/2026), d'après la série et la bible
## (docs/01-bible-serie.md, references/personnages/) : le shérif Collins et son adjoint Pat, Joe Harper devant
## la boucherie de ses parents, Amy Lawrence et le boulanger, John et Ben Rogers, Muff Potter près du saloon,
## et deux passants qui se promènent (modèles IA du voisin et de la promeneuse, réutilisés).
##
## Chaque entrée : {nom, tenue, pos, regard (degrés : 180 = face à +z, c'est-à-dire vers la rue pour le côté nord,
## 0 = face à -z pour le côté sud), lignes, ronde (points du monde, facultatif)}.
## Les façades nord sont à z = 7,6 (trottoir jusqu'à 9,8, poteaux à 9,7) et les sud à z = 18,4 (trottoir dès 16,2) :
## les habitants qui restent sur place se tiennent juste devant le trottoir (z = 10,4 ou 15,6).

## Modèles sculptés dans Blender (game/outils/blender/habitants.py) ; sans eux, formes simples.
const DOSSIER := "res://modeles/habitants/"
const Z_N := 10.4
const Z_S := 15.6


## Les gens du port : sur le quai ou l'estacade (même hauteur), avec une petite ronde au besoin.
static func _port(nom: String, fiche: String, q: Vector2, regard: float, lignes: Array, echelle: float, allure: String, ronde: Array = []) -> Dictionary:
	var au := func(p: Vector2) -> Vector3:
		return Vector3(p.x, (QuartierFleuve.HAUT_QUAI if p.y <= QuartierFleuve.Z_CRETE else Relief.hauteur(p.x, p.y)) + 0.1, p.y)
	var h := {nom = nom, pos = au.call(q), regard = regard, lignes = lignes,
		tenue = {glb = DOSSIER + fiche + ".glb", allure = allure, echelle = echelle, tete = 0.82,
			peau = Color(0.93, 0.74, 0.60), haut = Color(0.55, 0.40, 0.32), bas = Color(0.32, 0.28, 0.28)}}
	if not ronde.is_empty():
		h.ronde = ronde.map(au)
		h.vitesse = 0.8
	return h


static func liste() -> Array:
	var ia_voisin := {ia = "res://modeles/voisin_ia.glb", hauteur = 2.1, hauteur_ia = 1.093, marche = 0.561,
		peau = Color(0.95, 0.76, 0.62), cheveux = Color(0.30, 0.20, 0.15), style_cheveux = "court",
		haut = Color(0.86, 0.83, 0.74), bas = Color(0.36, 0.31, 0.30), pantalon_long = true,
		echelle = 1.28, tete = 0.82}
	var ia_dame := {ia = "res://modeles/promeneuse_ia.glb", hauteur = 1.95, hauteur_ia = 1.108, marche = 0.451,
		peau = Color(0.97, 0.80, 0.68), cheveux = Color(0.42, 0.24, 0.15), style_cheveux = "chignon",
		haut = Color(0.92, 0.88, 0.80), bas = Color(0.46, 0.27, 0.22), type_bas = "jupe",
		echelle = 1.25, tete = 0.82}
	return [
		# --- Côté nord : bureau du shérif, boucherie, boulangerie, épicerie ---
		{nom = "Le shérif Collins", pos = Vector3(-62.0, 0, Z_N), regard = 180.0,
			tenue = {glb = DOSSIER + "collins.glb", allure = "fier", tete_glb = 1.12,
				peau = Color(0.93, 0.72, 0.58), cheveux = Color(0.45, 0.28, 0.18), style_cheveux = "court",
				moustache = Color(0.38, 0.24, 0.16), haut = Color(0.60, 0.80, 0.74),
				gilet = Color(0.09, 0.15, 0.29), etoile = Color(0.96, 0.80, 0.26),
				bas = Color(0.28, 0.25, 0.24), pantalon_long = true, chaussures = Color(0.20, 0.14, 0.11),
				chapeau = "feutre", couleur_chapeau = Color(0.42, 0.30, 0.22), echelle = 1.25, tete = 0.82},
			lignes = ["Bonjour, jeune Sawyer. Pas de bêtises dans mon village aujourd'hui, compris ?",
				"Le fleuve est calme, mais ça n'empêche pas certains de s'attirer des ennuis...",
				"Si tu vois quelque chose de louche, viens me le dire. Mon bureau est juste là."]},
		{nom = "Pat, l'adjoint", pos = Vector3(-60.0, 0, 11.3), regard = 90.0,
			ronde = [Vector3(-47.0, 0, 11.3), Vector3(-66.0, 0, 11.3)],
			tenue = {ia = "res://modeles/pat_ia.glb", hauteur = 2.1, hauteur_ia = 1.1, marche = 0.528,  # Hyper3D (Rodin) ; repli : glb
				glb = DOSSIER + "pat.glb", tete_glb = 1.1,
				peau = Color(0.95, 0.74, 0.60), cheveux = Color(0.55, 0.24, 0.14), style_cheveux = "court",
				haut = Color(0.62, 0.58, 0.22), gilet = Color(0.36, 0.22, 0.16),
				bas = Color(0.30, 0.25, 0.20), pantalon_long = true, chaussures = Color(0.20, 0.14, 0.11),
				echelle = 1.3, tete = 0.82},
			lignes = ["Je fais ma ronde pour le shérif Collins. Pour l'instant, tout est tranquille.",
				"Et toi, tu ne devrais pas être à l'école ? Enfin, je n'ai rien vu..."]},
		{nom = "Joe Harper", pos = Vector3(-50.0, 0, Z_N), regard = 180.0,
			tenue = {ia = "res://modeles/joe_h3d.glb", hauteur = 1.68, hauteur_ia = 1.1, marche = 1.149, course = 2.807,  # Hyper3D (25/12/2026) ; repli : glb
				glb = DOSSIER + "joe.glb", allure = "boude", tete_glb = 1.08,
				peau = Color(0.97, 0.78, 0.64), cheveux = Color(0.18, 0.12, 0.10), style_cheveux = "court",
				haut = Color(0.93, 0.93, 0.88), manches = "retroussees", gilet = Color(0.12, 0.12, 0.14),
				bas = Color(0.62, 0.14, 0.14), chapeau = "casquette", couleur_chapeau = Color(0.22, 0.36, 0.62),
				echelle = 1.0},
			lignes = ["Salut Tom ! Chez nous, c'est jambons et saucisses du matin au soir. Quelle odeur !",
				"Moi, j'aimerais mieux aller pêcher avec vous. Vous m'emmènerez, dis ?"]},
		{nom = "Le boulanger", pos = Vector3(-44.7, 0, Z_N), regard = 180.0,
			tenue = {ia = "res://modeles/boulanger_ia.glb", hauteur = 2.1, hauteur_ia = 1.1, marche = 0.409,  # Hyper3D ; repli : glb
				glb = DOSSIER + "boulanger.glb", tete_glb = 1.12,
				peau = Color(0.95, 0.76, 0.62), cheveux = Color(0.40, 0.30, 0.25), style_cheveux = "court",
				haut = Color(0.82, 0.76, 0.66), manches = "retroussees", tablier = Color(0.97, 0.96, 0.93),
				bas = Color(0.38, 0.32, 0.28), pantalon_long = true, chaussures = Color(0.22, 0.16, 0.12),
				echelle = 1.25, tete = 0.82, largeur = 1.15},
			lignes = ["Du pain tout chaud ! Des brioches du matin ! Approche, mon garçon.",
				"Reviens quand tu auras de quoi payer. Ta tante m'a déjà prévenu pour la confiture !"]},
		{nom = "Amy Lawrence", pos = Vector3(-40.3, 0, Z_N), regard = 180.0,
			tenue = {ia = "res://modeles/amy_h3d.glb", hauteur = 1.58, hauteur_ia = 1.1, marche = 0.531,  # Hyper3D (25/12/2026) ; repli : glb
				glb = DOSSIER + "amy.glb", allure = "timide", tete_glb = 1.1,
				peau = Color(0.98, 0.82, 0.70), cheveux = Color(0.08, 0.07, 0.09), style_cheveux = "tresses",
				haut = Color(0.93, 0.80, 0.30), bas = Color(0.93, 0.80, 0.30), type_bas = "robe",
				chaussures = Color(0.25, 0.17, 0.14), echelle = 0.95},
			lignes = ["Oh... c'est toi, Tom Sawyer.",
				"Maman vient de sortir les brioches. Tu en veux une ? Je ne dirai rien à Becky..."]},
		{nom = "L'épicier", pos = Vector3(-69.0, 0, Z_N), regard = 180.0,
			tenue = {ia = "res://modeles/epicier_ia.glb", hauteur = 2.1, hauteur_ia = 1.1, marche = 0.471,  # Hyper3D ; repli : glb
				glb = DOSSIER + "epicier.glb", tete_glb = 1.12,
				peau = Color(0.95, 0.76, 0.62), cheveux = Color(0.35, 0.28, 0.20), style_cheveux = "court",
				moustache = Color(0.30, 0.22, 0.16), haut = Color(0.88, 0.84, 0.74), manches = "retroussees",
				tablier = Color(0.30, 0.52, 0.36), bas = Color(0.32, 0.28, 0.30), pantalon_long = true,
				chaussures = Color(0.22, 0.16, 0.12), echelle = 1.25, tete = 0.82},
			lignes = ["Bienvenue chez nous ! Cordages, farine, clous, pétrole... on trouve de tout à St. Petersburg Grocery.",
				"Si tu cherches de quoi pêcher, ma boutique est la meilleure du village."]},
		# --- Côté sud : magasin Rogers, saloon ---
		{nom = "John Rogers", pos = Vector3(-47.0, 0, Z_S), regard = 0.0,
			tenue = {ia = "res://modeles/john_ia.glb", hauteur = 2.1, hauteur_ia = 1.1, marche = 0.400,  # Hyper3D ; repli : glb
				glb = DOSSIER + "john_rogers.glb", tete_glb = 1.1,
				peau = Color(0.95, 0.76, 0.62), cheveux = Color(0.50, 0.46, 0.42), style_cheveux = "court",
				haut = Color(0.40, 0.55, 0.38), manches = "retroussees", tablier = Color(0.86, 0.82, 0.72),
				bas = Color(0.30, 0.27, 0.30), pantalon_long = true, bretelles = "croisees",
				chaussures = Color(0.22, 0.16, 0.12), echelle = 1.25, tete = 0.82, largeur = 1.15},
			lignes = ["Rogers General Store, à ton service ! Mon fils Ben dit que tu connais le fleuve mieux que personne.",
				"Si tu trouves de l'or dans la rivière, c'est moi que tu viens voir en premier, hein ?"]},
		{nom = "Ben Rogers", pos = Vector3(-52.0, 0, Z_S), regard = 0.0,
			tenue = {ia = "res://modeles/ben_h3d.glb", hauteur = 1.5, hauteur_ia = 1.1, marche = 0.892, course = 2.353,  # Hyper3D (23/12/2026) ; repli : glb
				glb = DOSSIER + "ben.glb", allure = "vif", tete_glb = 1.05,
				peau = Color(0.98, 0.80, 0.66), cheveux = Color(0.40, 0.25, 0.15), style_cheveux = "court",
				haut = Color(0.40, 0.60, 0.36), manches = "retroussees", bas = Color(0.42, 0.32, 0.24),
				chapeau = "casquette", couleur_chapeau = Color(0.72, 0.20, 0.18), ruban = Color(0.22, 0.36, 0.62),
				echelle = 0.98, largeur = 1.2},
			lignes = ["Hé Tom ! Papa vient de recevoir des bonbons. Je peux t'en piquer un !",
				"Un jour, on prendra le vapeur tous ensemble, jusqu'à la grande ville."]},
		{nom = "Muff Potter", pos = Vector3(-36.0, 0, 15.4), regard = 90.0, vitesse = 0.6,
			ronde = [Vector3(-30.0, 0, 15.4), Vector3(-41.0, 0, 15.4)],
			tenue = {glb = DOSSIER + "muff.glb", allure = "ivre", tete_glb = 1.1,
				peau = Color(0.93, 0.72, 0.60), cheveux = Color(0.16, 0.16, 0.22), style_cheveux = "boucles",
				moustache = Color(0.14, 0.14, 0.20), haut = Color(0.72, 0.74, 0.26), manches = "retroussees",
				bas = Color(0.28, 0.24, 0.22), pantalon_long = true, bretelles = "une",
				chaussures = Color(0.20, 0.15, 0.12), chapeau = "cabosse", couleur_chapeau = Color(0.70, 0.62, 0.20),
				echelle = 1.25, tete = 0.82},
			lignes = ["Hé, p'tit ! Tu savais que mon grand-père était un pirate ? Un vrai !",
				"Il a caché un trésor quelque part par ici... Un jour, je le retrouverai.",
				"Tu n'aurais pas de quoi payer un petit verre à un vieux Muff ? Non ? Tant pis..."]},
		# --- Passants (modèles IA du voisin et de la promeneuse) ---
		{nom = "Un passant", pos = Vector3(-30.0, 0, 14.4), regard = 90.0, vitesse = 1.1,
			ronde = [Vector3(-72.0, 0, 14.4), Vector3(-30.0, 0, 14.4)], tenue = ia_voisin,
			lignes = ["Belle journée pour aller au marché, n'est-ce pas ?",
				"Prends garde aux chevaux dans la rue, mon garçon."]},
		{nom = "Une dame du village", pos = Vector3(-34.0, 0, 12.5), regard = 90.0, vitesse = 1.0,
			ronde = [Vector3(-58.0, 0, 12.5), Vector3(-34.0, 0, 12.5)], tenue = ia_dame,
			lignes = ["Bonjour Tom. Tu salueras ta tante Polly de ma part.",
				"Il paraît que le vapeur arrive ce soir. Quelle animation sur le quai !"]},
		# --- Au débarcadère : on charge et on embarque (ép. 3, 5, 7) ---
		_port("Un débardeur", "debardeur", Vector2(56.5, -23.5), 0.0, ["Attention, petit ! Ces balles de coton pèsent plus lourd que toi.",
			"Le vapeur repart pour La Nouvelle-Orléans. Faut tout charger avant ce soir."], 1.28, "fier", [Vector2(47.0, -23.6), Vector2(61.0, -23.4)]),
		_port("Un porteur", "debardeur", Vector2(48.2, -38.0), 180.0, ["Range-toi, mon garçon, c'est la passerelle !"], 1.2, "fier"),
		_port("Un voyageur", "monsieur", Vector2(48.0, -30.5), 20.0, ["J'attends qu'on m'appelle pour embarquer. Un bien beau bateau, n'est-ce pas ?"], 1.25, "calme"),
		_port("Une voyageuse", "voyageuse", Vector2(49.2, -31.0), -40.0, ["Ma malle est déjà à bord. Je vais voir ma soeur à Saint-Louis."], 1.2, "calme"),
		_port("Un marchand de passage", "monsieur", Vector2(36.8, -23.4), 120.0, ["Du sucre, du café, des outils... tout arrive par le fleuve."], 1.18, "fier"),
		# Ceux qui attendent le vapeur, serrés près de l'estacade et au bord du mur (ép. 26 10:03 et 10:24, 42 09:57).
		_port("Une dame", "dame_bleue", Vector2(47.0, -29.0), 0.0, ["Le vapeur est à l'heure, pour une fois !"], 1.18, "calme"),
		_port("Une dame", "dame_rose", Vector2(53.0, -29.4), 10.0, ["J'espère que ma commande de tissu est arrivée."], 1.17, "calme"),
		_port("Un fermier", "fermier", Vector2(45.0, -27.0), -30.0, ["Vingt sacs de maïs à embarquer. Mon dos s'en souviendra."], 1.24, "fier"),
		_port("Un passager", "monsieur", Vector2(52.6, -32.0), -15.0, ["Poussez pas, il y aura de la place pour tout le monde."], 1.2, "calme"),
		_port("Une passagère", "voyageuse", Vector2(47.4, -33.6), 25.0, ["Attention à mes bagages, mon garçon."], 1.14, "calme"),
		_port("Un passager", "fermier", Vector2(51.2, -40.2), 180.0, ["Quel bateau ! Regarde-moi ces cheminées."], 1.2, "fier"),
		_port("Une dame", "dame_rose", Vector2(49.4, -40.6), 170.0, ["Au revoir, au revoir !"], 1.15, "calme"),
		_port("Un porteur", "debardeur", Vector2(59.5, -27.2), 0.0, ["Encore une malle et je fais une pause."], 1.24, "fier"),
		_port("Une dame", "dame_bleue", Vector2(55.6, -26.6), -60.0, ["Mon frère doit descendre de ce bateau."], 1.16, "calme"),
		_port("Un voyageur", "monsieur", Vector2(56.8, -26.8), 60.0, ["On dit que les nouvelles de Saint-Louis sont à bord."], 1.22, "calme"),
		_port("Un gamin", "petit", Vector2(46.2, -28.6), 20.0, ["J'ai vu la grande roue tourner !"], 1.0, "vif"),
		_port("Une gamine", "petite", Vector2(54.4, -28.2), -20.0, ["Maman, on peut monter ?"], 1.0, "vif"),
		_port("Un fermier", "fermier", Vector2(42.6, -24.6), 90.0, ["Ma charrette attend, et le courrier n'est pas déchargé."], 1.2, "fier", [Vector2(34.5, -24.6), Vector2(44.0, -24.6)]),
		_port("Une dame", "voyageuse", Vector2(60.0, -23.0), -90.0, ["Quelle foule, les jours de vapeur."], 1.16, "calme", [Vector2(45.0, -22.6), Vector2(62.0, -23.0)]),
		# --- Becky, dans le jardin de la maison Thatcher (quartier_thatcher.gd) : elle se promène entre l'allée et la table du thé ---
		{nom = "Becky Thatcher", pos = Abords.sol(-67.0, 69.6, 0.1), regard = -90.0, vitesse = 0.85,
			ronde = [Abords.sol(-64.8, 69.2), Abords.sol(-70.8, 69.4)],
			tenue = {ia = "res://modeles/becky_h3d.glb", hauteur = 1.6, hauteur_ia = 1.1, marche = 0.594,  # Hyper3D (25/12/2026)
				peau = Color(1.0, 0.84, 0.75), cheveux = Color(0.93, 0.44, 0.17), style_cheveux = "tresses",
				haut = Color(0.33, 0.59, 0.85), bas = Color(0.33, 0.59, 0.85), type_bas = "robe", tablier = Color(0.98, 0.96, 0.89),
				chapeau = "capeline", couleur_chapeau = Color(0.98, 0.90, 0.70), ruban = Color(0.88, 0.44, 0.52),
				chaussures = Color(0.23, 0.21, 0.23), echelle = 0.95},
			lignes = ["Bonjour, Tom ! Je t'ai vu faire l'acrobate devant ma fenêtre, tu sais...",
				"Plus tard, je serai actrice à Saint-Louis. Je répète mes rôles ici, dans le jardin.",
				"Il paraît qu'on voit tout le fleuve du haut du grand arbre. Moi, j'ai le vertige : tu me raconteras !"]},
	]
