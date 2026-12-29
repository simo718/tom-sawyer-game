class_name Sauvegarde
extends RefCounted
## La partie du joueur, rangée dans un petit fichier texte (JSON) de son dossier personnel :
##   Windows : %APPDATA%\Godot\app_userdata\<nom du jeu>\partie.json
## Lue au lancement, écrite à chaque progrès, toutes les 20 secondes et en quittant (jeu.gd).
##
## Les options de test IGNORENT la sauvegarde (sinon les captures ne seraient plus comparables et les tests
## écraseraient la vraie partie). --partie=nom utilise un fichier de test à part.

const VERSION := 1

static func chemin() -> String:
	# (--leger et --echelle-auto sont des réglages du joueur, pas des options de test.)
	var args := Array(OS.get_cmdline_user_args()).filter(func(a): return a != "--leger" and a != "--echelle-auto")
	for a: String in args:
		if a.begins_with("--partie="):
			return "user://%s.json" % a.trim_prefix("--partie=").validate_filename()
	return "" if not args.is_empty() else "user://partie.json"


## {} s'il n'y a pas de partie, ou si le fichier est abîmé ou trop récent.
static func lire() -> Dictionary:
	var f := chemin()
	if f == "" or not FileAccess.file_exists(f):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(f))
	if not d is Dictionary or int(d.get("version", 0)) != VERSION:
		push_warning("Sauvegarde illisible : nouvelle partie. (Le fichier est gardé sous le nom .ancien)")
		DirAccess.rename_absolute(f, f + ".ancien")
		return {}
	return d


## Écrit d'abord à côté puis remplace : une coupure de courant n'abîme pas la partie.
static func ecrire(d: Dictionary) -> bool:
	var f := chemin()
	if f == "":
		return false
	d.version = VERSION
	var fichier := FileAccess.open(f + ".tmp", FileAccess.WRITE)
	if fichier == null:
		push_warning("Sauvegarde impossible : erreur %d" % FileAccess.get_open_error())
		return false
	fichier.store_string(JSON.stringify(d, "\t"))
	fichier.close()
	return DirAccess.rename_absolute(f + ".tmp", f) == OK


static func effacer() -> void:
	var f := chemin()
	if f != "" and FileAccess.file_exists(f):
		DirAccess.remove_absolute(f)
