extends SceneTree
## Découpe les éléments de l'interface (portrait, parchemin de la carte, icônes d'outils)
## dans l'image de gameplay imaginée par l'auteur du projet :
##   references/concept/gameplay-imagine.jpg  (2000 x 1116 pixels)
##
## À lancer une seule fois (Claude le fait) :
##   Godot --headless --path game --script res://outils/decouper_hud.gd
## Résultat : les images PNG dans game/ui/.

const SOURCE := "res://../references/concept/gameplay-imagine.jpg"


func _init() -> void:
	var chemin := ProjectSettings.globalize_path("res://").path_join("../references/concept/gameplay-imagine.jpg")
	var img := Image.load_from_file(chemin)
	if img == null or img.is_empty():
		push_error("Image introuvable : " + chemin)
		quit(1)
		return
	img.convert(Image.FORMAT_RGBA8)
	# Portrait de Tom dans son cadre de bois rond.
	_rond(img, Vector2(147, 131), 94.0, "res://ui/portrait_tom.png")
	# Les deux emplacements d'outils (lance-pierre, canne à pêche).
	_rond(img, Vector2(1722, 972), 64.0, "res://ui/outil_lance_pierre.png")
	_rond(img, Vector2(1878, 972), 64.0, "res://ui/outil_canne.png")
	# Le parchemin de la carte (avec sa banderole « St. Petersburg »).
	_rect(img, Rect2i(46, 708, 374, 384), "res://ui/parchemin_carte.png")
	print("Découpe terminée.")
	quit()


## Découpe un disque (le reste devient transparent, bord adouci sur 1,5 pixel).
func _rond(img: Image, centre: Vector2, rayon: float, sortie: String) -> void:
	var cote := int(ceil(rayon * 2.0)) + 2
	var origine := Vector2i(int(centre.x - cote * 0.5), int(centre.y - cote * 0.5))
	var res := img.get_region(Rect2i(origine, Vector2i(cote, cote)))
	var c := Vector2(cote, cote) * 0.5
	for y in cote:
		for x in cote:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var a := clampf((rayon - d) / 1.5, 0.0, 1.0)
			var px := res.get_pixel(x, y)
			px.a *= a
			res.set_pixel(x, y, px)
	res.save_png(ProjectSettings.globalize_path(sortie))


## Découpe un rectangle ; les pixels de « fond » (feuillage, herbe, mur) autour du
## parchemin deviennent transparents : on ne garde que ce qui ressemble au papier
## ou à son encre, en partant des bords.
func _rect(img: Image, r: Rect2i, sortie: String) -> void:
	var res := img.get_region(r)
	var w := res.get_width()
	var h := res.get_height()
	# Remplissage depuis les bords : tout pixel « non parchemin » relié au bord est effacé.
	var vu := PackedByteArray()
	vu.resize(w * h)
	var pile: Array[Vector2i] = []
	for x in w:
		pile.append(Vector2i(x, 0))
		pile.append(Vector2i(x, h - 1))
	for y in h:
		pile.append(Vector2i(0, y))
		pile.append(Vector2i(w - 1, y))
	while not pile.is_empty():
		var p: Vector2i = pile.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var i := p.y * w + p.x
		if vu[i]:
			continue
		vu[i] = 1
		var px := res.get_pixel(p.x, p.y)
		if _est_parchemin(px):
			continue
		res.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
		pile.append(p + Vector2i.RIGHT)
		pile.append(p + Vector2i.LEFT)
		pile.append(p + Vector2i.UP)
		pile.append(p + Vector2i.DOWN)
	res.save_png(ProjectSettings.globalize_path(sortie))


## Papier beige clair ou brun du bord brûlé (chaud, peu de vert/bleu).
func _est_parchemin(c: Color) -> bool:
	var chaud := c.r > c.b + 0.08 and c.r >= c.g - 0.02
	return chaud and c.v > 0.32 and c.s < 0.75
