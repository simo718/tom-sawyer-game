extends "res://outils/essais_jeu.gd"
## La case de Jim (--essai=case_jim [--photos=dossier]) : Tom va à la porte, entre, fait le tour de la pièce, bute contre les murs et les
## meubles, ressort ; Huck et le chien attendent dehors puis le suivent ; la sauvegarde garde l'inclinaison du dehors.

# Avec des photos, on ne dessine que les images gardées : sans carte graphique, le jeu serait trop lent pour les trajets.
func _photo(nom: String) -> void:
	if photos != "":
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [photos, nom])
		RenderingServer.render_loop_enabled = false


func _vue(x: float, z: float, lacet: float, tangage: float, dist: float, haut: float, nom: String) -> void:
	jeu._tom.global_position = Vector3(x, 0.05, z)
	jeu._tom.velocity = Vector3.ZERO
	jeu._camera.lacet = deg_to_rad(lacet)
	jeu._camera.tangage = deg_to_rad(tangage)
	jeu._camera.distance = dist
	jeu._camera.hauteur_visee = haut
	jeu._camera.placer_immediatement()
	await _attendre(1.5)
	await _photo(nom)


## Pousse Tom vers un point pendant deux secondes et rend l'endroit où il s'arrête.
func _pousser(vers: Vector2) -> Vector3:
	await _aller(vers, 0.05, false)
	return jeu._tom.global_position


func _essai_case_jim() -> void:
	var tom: Node3D = jeu._tom
	var case_: CaseJim = jeu._case_jim
	var porte := Vector2(CaseJim.X_FACE, CaseJim.Z_PORTE)
	RenderingServer.render_loop_enabled = photos == ""
	tom.global_position = Vector3(-5.6, 0.05, -15.6)
	await _attendre(1.0)
	_verifier(not case_.dedans and jeu._huck.guide == tom, "dehors : Huck suit Tom")
	_verifier(await _aller(porte + Vector2(1.4, 0.0), 0.3), "Tom arrive devant la porte par la cour")
	await _attendre(0.8)
	_verifier(case_._porte.rotation.y < -1.2, "la porte s'ouvre")
	_verifier(await _aller(porte + Vector2(-1.3, 0.05), 0.25, false), "Tom entre par la porte")
	await _attendre(0.8)
	_verifier(case_.dedans and case_.dans_la_case(tom.global_position), "il est dans la pièce")
	_verifier(jeu._huck.guide == null and jeu.get_node("Chien").guide == null and not case_.dans_la_case(jeu._huck.global_position)
			and not case_.dans_la_case(jeu.get_node("Chien").global_position), "Huck et le chien attendent dehors")
	var d := {tangage = -0.68}
	case_.completer_sauvegarde(d)
	_verifier(d.tangage > -0.3, "la sauvegarde garde l'inclinaison du dehors")
	for but: Vector2 in [Vector2(-11.0, -16.3), Vector2(-12.6, -16.4), Vector2(-11.4, -16.0), Vector2(-10.4, -15.6)]:
		_verifier(await _aller(but, 0.3, false), "Tom traverse la pièce jusqu'à %s" % but)
	# Les murs : on pousse très loin dehors, il doit rester dedans (la porte est ailleurs).
	for q: Array in [[Vector2(-20.0, -16.3), "fond"], [Vector2(-11.9, -5.0), "sud"], [Vector2(-10.4, -30.0), "nord"], [Vector2(-3.0, -15.6), "façade"]]:
		tom.global_position = Vector3(-11.3, 0.05, -16.2)
		if q[1] == "sud":
			tom.global_position = Vector3(-11.9, 0.05, -16.2)
		if q[1] == "nord":
			tom.global_position = Vector3(-10.4, 0.05, -16.2)
		var p := await _pousser(q[0])
		_verifier(case_.dans_la_case(p) and p.y > -0.05 and p.y < 0.5, "le mur arrête Tom : %s (%s)" % [q[1], p])
	for q: Array in [[Vector2(-12.3, -18.3), "lit", Vector3(-12.3, 0.05, -16.4)], [Vector2(-11.2, -14.6), "table", Vector3(-11.2, 0.05, -16.2)], [Vector2(-12.4, -14.6), "poêle", Vector3(-12.3, 0.05, -16.2)]]:
		tom.global_position = q[2]
		var p := await _pousser(q[0])
		_verifier(Vector2(p.x, p.z).distance_to(q[0]) > 0.35 and p.y < 0.7, "on ne traverse pas : %s (%s)" % [q[1], p])
	tom.global_position = Vector3(-10.6, 0.05, CaseJim.Z_PORTE)
	_verifier(await _aller(porte + Vector2(2.0, 0.0), 0.3, false), "Tom ressort")
	await _attendre(1.0)
	_verifier(not case_.dedans and jeu._huck.guide == tom and jeu.get_node("Chien").guide == tom, "Huck et le chien le suivent de nouveau")
	_verifier(jeu._camera.get_node("Bras").collision_mask != 0 and jeu._camera.tangage > -0.3, "la caméra est revenue comme avant")
	# Les rondins sous la fenêtre : on bute dessus depuis la courette, où l'on entre par le jardin.
	tom.global_position = Vector3(-8.0, 0.05, -12.4)
	_verifier(await _aller(Vector2(-11.4, -12.4), 0.3), "Tom va dans la courette, côté fenêtre")
	var p := await _pousser(Vector2(-11.4, -16.0))
	_verifier(p.z > -13.8, "le tas de rondins arrête Tom (%s)" % p)
	if photos == "":
		return
	await _vue(-7.0, -17.4, 68, -8, 5.0, 1.7, "case-1-dehors")
	await _vue(-10.6, -12.2, 12, -8, 3.4, 1.7, "case-2-fenetre")
	await _vue(-7.4, -13.2, 48, -9, 5.0, 1.7, "case-3-angle")
	await _vue(-8.2, -17.2, 90, -5, 2.6, 1.6, "case-4-porte")
	await _vue(-10.6, -16.8, 90, -39, 4.3, 1.1, "case-5-dedans-vers-le-fond")
	await _vue(-11.6, -16.3, -90, -39, 3.9, 1.1, "case-6-dedans-vers-la-porte")
	await _vue(-11.5, -16.2, 0, -42, 3.9, 1.1, "case-7-dedans-vers-le-nord")
	await _vue(-11.3, -16.6, 180, -42, 3.9, 1.1, "case-8-dedans-vers-le-sud")
	await _vue(-4.0, -12.0, 62, -14, 6.5, 2.0, "case-9-la-cour")
