class_name Reglages
extends RefCounted
## Les réglages du joueur, rangés à côté de la partie mais dans un autre fichier : « Nouvelle partie » ne les efface pas.
##   Windows : %APPDATA%\Godot\app_userdata\<nom du jeu>\reglages.cfg
## Comme la sauvegarde, il est ignoré avec les options de test (et --partie=nom en utilise un à part).

static func chemin() -> String:
	var partie := Sauvegarde.chemin()
	if partie == "":
		return ""
	return "user://reglages.cfg" if partie == "user://partie.json" else partie.get_basename() + "-reglages.cfg"


## --leger sur la ligne de commande : le mode Vitesse, quel que soit le choix du menu.
static func vitesse_imposee() -> bool:
	return OS.get_cmdline_user_args().has("--leger")


## Le choix fait dans le menu (Qualité par défaut).
static func vitesse_choisie() -> bool:
	var c := ConfigFile.new()
	return chemin() != "" and c.load(chemin()) == OK and bool(c.get_value("affichage", "vitesse", false))


static func vitesse() -> bool:
	return vitesse_imposee() or vitesse_choisie()


static func choisir_vitesse(oui: bool) -> void:
	if chemin() == "":
		return
	var c := ConfigFile.new()
	c.load(chemin())
	c.set_value("affichage", "vitesse", oui)
	if c.save(chemin()) != OK:
		push_warning("Réglage impossible à enregistrer.")
