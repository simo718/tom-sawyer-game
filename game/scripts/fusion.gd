@tool
class_name Fusion
extends RefCounted
## Regroupe les objets qui ont le même matériau en un seul gros objet.
##
## Pourquoi : le Mac du projet est surtout freiné par le NOMBRE d'objets à dessiner.
## 600 petites boîtes coûtent bien plus cher qu'une seule forme qui les contient toutes,
## même si l'image finale est identique.


## Fusionne les formes de « noeud » par matériau.
## recursif = false : seulement ses enfants directs (utile pour les membres de Tom).
static func fusionner(noeud: Node3D, recursif := true) -> void:
	var inverse := noeud.global_transform.affine_inverse()
	var par_materiau := {}
	var a_supprimer: Array[Node] = []
	for gi in _collecter(noeud, recursif):
		var mat: Material = gi.material_override
		if mat == null:
			continue
		var xf: Transform3D = inverse * gi.global_transform
		if not par_materiau.has(mat):
			var nouveau := SurfaceTool.new()
			nouveau.begin(Mesh.PRIMITIVE_TRIANGLES)
			par_materiau[mat] = nouveau
		var st: SurfaceTool = par_materiau[mat]
		if gi is MultiMeshInstance3D:
			var mm: MultiMesh = gi.multimesh
			for i in mm.instance_count:
				st.append_from(mm.mesh, 0, xf * mm.get_instance_transform(i))
		else:
			st.append_from(gi.mesh, 0, xf)
		a_supprimer.append(gi)
	for gi in a_supprimer:
		gi.get_parent().remove_child(gi)
		gi.free()
	for mat in par_materiau:
		var res := MeshInstance3D.new()
		res.name = "Fusion"
		res.mesh = par_materiau[mat].commit()
		res.material_override = mat
		# Végétation en cartes : chaque carte dépasse de son centre (agrandie par le shader).
		if mat is ShaderMaterial and mat.shader and mat.shader.resource_path.ends_with("feuillage.gdshader"):
			res.extra_cull_margin = 2.5
		noeud.add_child(res)


static func _collecter(noeud: Node, recursif: bool) -> Array[GeometryInstance3D]:
	var liste: Array[GeometryInstance3D] = []
	for c in noeud.get_children():
		if (c is MeshInstance3D and c.mesh) or (c is MultiMeshInstance3D and c.multimesh):
			liste.append(c)
		if recursif and c is Node3D:
			liste.append_array(_collecter(c, true))
	return liste


## Pour les personnages : regroupe TOUTES les couleurs en un seul objet par épaisseur
## de trait. La couleur de chaque forme est écrite sur ses sommets.
## Un personnage passe ainsi d'environ 60 objets à dessiner à une dizaine.
static func fusionner_personnage(noeud: Node3D, recursif := true) -> void:
	var inverse := noeud.global_transform.affine_inverse()
	var groupes := {}  # épaisseur -> {v, n, c, i}
	var a_supprimer: Array[Node] = []
	for gi in _collecter(noeud, recursif):
		var mat := gi.material_override as ShaderMaterial
		if mat == null or not gi is MeshInstance3D or mat.get_shader_parameter("couleur_sommets"):
			continue
		var couleur: Color = mat.get_shader_parameter("couleur")
		var ligne := 0.0
		if mat.next_pass:
			ligne = mat.next_pass.get_shader_parameter("epaisseur")
		var cle := snappedf(ligne, 0.001)
		if not groupes.has(cle):
			groupes[cle] = {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), i = PackedInt32Array()}
		var g: Dictionary = groupes[cle]
		var xf: Transform3D = inverse * gi.global_transform
		var base_normale := xf.basis.inverse().transposed()
		var tableaux: Array = gi.mesh.surface_get_arrays(0)
		var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = tableaux[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
		var depart: int = g.v.size()
		for k in sommets.size():
			g.v.append(xf * sommets[k])
			g.n.append((base_normale * normales[k]).normalized())
			# Le shader lit COLOR tel quel (en linéaire) alors que « couleur » est donnée en sRGB : sans cette conversion
			# les tons sombres des personnages fusionnés ressortaient délavés (pantalons gris clair, 15/12/2026).
			g.c.append(couleur.srgb_to_linear())
		if indices.is_empty():
			for k in sommets.size():
				g.i.append(depart + k)
		else:
			for k in indices:
				g.i.append(depart + k)
		a_supprimer.append(gi)
	for gi in a_supprimer:
		gi.get_parent().remove_child(gi)
		gi.free()
	for cle in groupes:
		var g: Dictionary = groupes[cle]
		var tableaux := []
		tableaux.resize(Mesh.ARRAY_MAX)
		tableaux[Mesh.ARRAY_VERTEX] = g.v
		tableaux[Mesh.ARRAY_NORMAL] = g.n
		tableaux[Mesh.ARRAY_COLOR] = g.c
		tableaux[Mesh.ARRAY_INDEX] = g.i
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
		var res := MeshInstance3D.new()
		res.name = "Fusion"
		res.mesh = am
		res.material_override = Materiaux.personnage_sommets(cle)
		noeud.add_child(res)


## Pour les modèles Blender (.glb) : regroupe les formes d'une partie par épaisseur de
## trait (nom du matériau Blender : trait, trait_fin, sans_trait). Les couleurs sont
## déjà sur les sommets. « sauf » : sous-noeud(s) à laisser à part (le chapeau, les avant-bras...),
## un noeud ou une liste de noeuds.
static func fusionner_glb(noeud: Node3D, sauf: Variant) -> void:
	var inverse := noeud.global_transform.affine_inverse() if noeud.is_inside_tree() else Transform3D.IDENTITY
	var groupes := {}
	var a_supprimer: Array[Node] = []
	for mi in _collecter_glb(noeud, sauf):
		var xf: Transform3D = _vers(noeud, mi)
		var base_normale := xf.basis.inverse().transposed()
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			var nom := mat.resource_name if mat else "trait"
			var ligne: float = ModelePersonnage.TRAITS.get(nom, 0.022)
			if not groupes.has(ligne):
				groupes[ligne] = {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), i = PackedInt32Array()}
			var g: Dictionary = groupes[ligne]
			var t: Array = mi.mesh.surface_get_arrays(s)
			var sommets: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
			var normales: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
			var couleurs: PackedColorArray = t[Mesh.ARRAY_COLOR] if t[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var indices: PackedInt32Array = t[Mesh.ARRAY_INDEX] if t[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var depart: int = g.v.size()
			for k in sommets.size():
				g.v.append(xf * sommets[k])
				g.n.append((base_normale * normales[k]).normalized())
				# glTF range les couleurs en linéaire, et le shader lit COLOR en linéaire (ALBEDO = 1) : on les garde telles
				# quelles. (Avec l'ancienne conversion en sRGB, les tons sombres ressortaient délavés, 15/12/2026.)
				g.c.append(couleurs[k] if k < couleurs.size() else Color.MAGENTA)
			if indices.is_empty():
				for k in sommets.size():
					g.i.append(depart + k)
			else:
				for k in indices:
					g.i.append(depart + k)
		a_supprimer.append(mi)
	for mi in a_supprimer:
		mi.get_parent().remove_child(mi)
		mi.free()
	for ligne in groupes:
		var g: Dictionary = groupes[ligne]
		var tableaux := []
		tableaux.resize(Mesh.ARRAY_MAX)
		tableaux[Mesh.ARRAY_VERTEX] = g.v
		tableaux[Mesh.ARRAY_NORMAL] = g.n
		tableaux[Mesh.ARRAY_COLOR] = g.c
		tableaux[Mesh.ARRAY_INDEX] = g.i
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
		var res := MeshInstance3D.new()
		res.name = "Fusion"
		res.mesh = am
		res.material_override = Materiaux.personnage_sommets(ligne)
		noeud.add_child(res)


static func _collecter_glb(noeud: Node, sauf: Variant) -> Array[MeshInstance3D]:
	var liste: Array[MeshInstance3D] = []
	for c in noeud.get_children():
		if (sauf is Array and c in sauf) or (sauf is Node and c == sauf):
			continue
		if c is MeshInstance3D and c.mesh:
			liste.append(c)
		liste.append_array(_collecter_glb(c, sauf))
	return liste


## Transformation d'un descendant dans le repère de « haut » (sans passer par l'arbre).
static func _vers(haut: Node3D, n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != haut and cur is Node3D:
		xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
