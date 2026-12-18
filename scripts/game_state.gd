extends Node
## État global et sauvegarde persistante du jeu.

signal drapeau_pose(nom: String)
signal objet_ajoute(nom: String)

const FICHIER_SAUVEGARDE := "user://sauvegarde.json"

var drapeaux: Dictionary = {}
var inventaire: Array[String] = []
var minijeux: Dictionary = {}
var point_arrivee := ""
var lieu_retour := ""
var minijeu_en_cours := ""
## État de la scène à restaurer après le chargement depuis la carte.
var etat_scene_a_restaurer: Dictionary = {}
var scene_a_restaurer := ""

func _ready() -> void:
	_creer_actions()

func poser_drapeau(nom: String, valeur: bool = true) -> void:
	drapeaux[nom] = valeur
	drapeau_pose.emit(nom)

func a_drapeau(nom: String) -> bool:
	return drapeaux.get(nom, false)

func ajouter_objet(nom: String) -> void:
	if nom in inventaire:
		return
	inventaire.append(nom)
	objet_ajoute.emit(nom)

func a_objet(nom: String) -> bool:
	return nom in inventaire

func enregistrer_minijeu(nom: String, reussi: bool, score: int) -> void:
	var deja_reussi := minijeu_reussi(nom)
	minijeux[nom] = {"reussi": reussi or deja_reussi, "score": score}
	if reussi:
		poser_drapeau(drapeau_minijeu(nom))

func minijeu_tente(nom: String) -> bool:
	return minijeux.has(nom)

func minijeu_reussi(nom: String) -> bool:
	if not minijeux.has(nom):
		return false
	return minijeux[nom]["reussi"]

func drapeau_minijeu(nom: String) -> String:
	return "minijeu_" + nom + "_reussi"

func sauvegarde_disponible() -> bool:
	return FileAccess.file_exists(FICHIER_SAUVEGARDE)

func sauvegarder(scene_path: String, etat_scene: Dictionary) -> bool:
	var donnees := {
		"version": 1,
		"scene": scene_path,
		"etat_scene": _encoder(etat_scene),
		"drapeaux": drapeaux,
		"inventaire": inventaire,
		"minijeux": minijeux,
		"point_arrivee": point_arrivee,
		"lieu_retour": lieu_retour,
		"minijeu_en_cours": minijeu_en_cours
	}
	var fichier := FileAccess.open(FICHIER_SAUVEGARDE, FileAccess.WRITE)
	if fichier == null:
		push_error("Impossible d'écrire la sauvegarde : " + str(FileAccess.get_open_error()))
		return false
	fichier.store_string(JSON.stringify(donnees))
	fichier.close()
	return true

func charger_sauvegarde() -> bool:
	if not sauvegarde_disponible():
		return false
	var fichier := FileAccess.open(FICHIER_SAUVEGARDE, FileAccess.READ)
	if fichier == null:
		return false
	var resultat: Variant = JSON.parse_string(fichier.get_as_text())
	fichier.close()
	if not resultat is Dictionary or int(resultat.get("version", 0)) != 1:
		push_warning("Fichier de sauvegarde invalide ou version non prise en charge.")
		return false
	drapeaux = resultat.get("drapeaux", {})
	inventaire.clear()
	for objet in resultat.get("inventaire", []):
		inventaire.append(str(objet))
	minijeux = resultat.get("minijeux", {})
	point_arrivee = str(resultat.get("point_arrivee", ""))
	lieu_retour = str(resultat.get("lieu_retour", ""))
	minijeu_en_cours = str(resultat.get("minijeu_en_cours", ""))
	scene_a_restaurer = str(resultat.get("scene", ""))
	etat_scene_a_restaurer = _decoder(resultat.get("etat_scene", {}))
	return scene_a_restaurer != ""

func supprimer_sauvegarde() -> void:
	if sauvegarde_disponible():
		var erreur := DirAccess.remove_absolute(ProjectSettings.globalize_path(FICHIER_SAUVEGARDE))
		if erreur != OK:
			push_error("Impossible de supprimer la sauvegarde : " + str(erreur))
	scene_a_restaurer = ""
	etat_scene_a_restaurer.clear()

func consommer_etat_scene() -> Dictionary:
	var resultat := etat_scene_a_restaurer
	etat_scene_a_restaurer = {}
	scene_a_restaurer = ""
	return resultat

func reinitialiser() -> void:
	drapeaux.clear()
	inventaire.clear()
	minijeux.clear()
	point_arrivee = ""
	lieu_retour = ""
	minijeu_en_cours = ""
	etat_scene_a_restaurer.clear()
	scene_a_restaurer = ""

func _encoder(valeur: Variant) -> Variant:
	if valeur is Vector2:
		return {"__type": "Vector2", "x": valeur.x, "y": valeur.y}
	if valeur is Vector2i:
		return {"__type": "Vector2i", "x": valeur.x, "y": valeur.y}
	if valeur is Color:
		return {"__type": "Color", "r": valeur.r, "g": valeur.g, "b": valeur.b, "a": valeur.a}
	if valeur is Dictionary:
		var resultat := {}
		for cle in valeur:
			resultat[str(cle)] = _encoder(valeur[cle])
		return resultat
	if valeur is Array:
		var resultat: Array = []
		for element in valeur:
			resultat.append(_encoder(element))
		return resultat
	return valeur

func _decoder(valeur: Variant) -> Variant:
	if valeur is Dictionary:
		match str(valeur.get("__type", "")):
			"Vector2":
				return Vector2(float(valeur.x), float(valeur.y))
			"Vector2i":
				return Vector2i(int(valeur.x), int(valeur.y))
			"Color":
				return Color(float(valeur.r), float(valeur.g), float(valeur.b), float(valeur.a))
		var resultat := {}
		for cle in valeur:
			resultat[cle] = _decoder(valeur[cle])
		return resultat
	if valeur is Array:
		var resultat: Array = []
		for element in valeur:
			resultat.append(_decoder(element))
		return resultat
	return valeur

## Définit les touches par code : flèches, ZQSD/WASD et E / Espace / Entrée.
func _creer_actions() -> void:
	var touches := {
		"haut": [KEY_UP, KEY_W],
		"bas": [KEY_DOWN, KEY_S],
		"gauche": [KEY_LEFT, KEY_A],
		"droite": [KEY_RIGHT, KEY_D],
		"interagir": [KEY_E, KEY_SPACE, KEY_ENTER],
	}
	for action in touches:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in touches[action]:
			var evenement := InputEventKey.new()
			evenement.physical_keycode = code as Key
			InputMap.action_add_event(action, evenement)
