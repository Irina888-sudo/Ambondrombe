class_name Minijeu
extends Node2D
## Classe de base de tous les minijeux.
##
## Contrat : un minijeu est une scène autonome qui hérite de cette classe et
## appelle terminer(reussi, score) quand la partie est finie.
## Le reste (enregistrement du résultat, écran de fin, retour au lieu) est géré ici.
##
## Pour tester un minijeu seul : ouvrez sa scène et lancez-la avec F6.

signal fini(reussi: bool, score: int)

## Nom utilisé si aucun lieu n'a fixé GameState.minijeu_en_cours (test seul).
@export var nom_minijeu := "minijeu"

var _termine := false
var _sortie_en_cours := false
var _bouton_sortie = null


## Bouton « Quitter » en bas à gauche, présent dans tous les minijeux.
## Clic, Espace, E ou Entrée : retour direct au lieu / à la carte.
func _enter_tree() -> void:
	_creer_bouton_sortie.call_deferred()


func terminer(reussi: bool, score: int) -> void:
	if _termine:
		return
	_termine = true
	if _bouton_sortie != null:
		_bouton_sortie.montrer(false)
	var nom := GameState.minijeu_en_cours
	if nom == "":
		nom = nom_minijeu
	GameState.enregistrer_minijeu(nom, reussi, score)
	fini.emit(reussi, score)
	_afficher_resultat(reussi, score)
	await get_tree().create_timer(1.6).timeout
	retour()


func _creer_bouton_sortie() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 15
	add_child(couche)
	_bouton_sortie = preload("res://scripts/bouton_action.gd").new()
	_bouton_sortie.texte = "Quitter"
	_bouton_sortie.touches = [KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]
	_bouton_sortie.position = Vector2(66, 650)
	_bouton_sortie.clique.connect(_quitter)
	couche.add_child(_bouton_sortie)
	_bouton_sortie.montrer(true)


func _quitter() -> void:
	if _termine or _sortie_en_cours or Transition.occupe:
		return
	_sortie_en_cours = true
	retour()


func retour() -> void:
	GameState.minijeu_en_cours = ""
	if GameState.lieu_retour != "":
		Transition.aller_vers(GameState.lieu_retour)
	else:
		get_tree().reload_current_scene()


func _afficher_resultat(reussi: bool, score: int) -> void:
	var couche := CanvasLayer.new()
	couche.layer = 20
	add_child(couche)
	var fond := ColorRect.new()
	if reussi:
		fond.color = Color(0.13, 0.18, 0.46, 0.88)
	else:
		fond.color = Color(0.45, 0.12, 0.12, 0.88)
	couche.add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var texte := Label.new()
	if reussi:
		texte.text = "Vita ny sedra !"
	else:
		texte.text = "Aza kivy…"
	texte.text += "\nScore : " + str(score)
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texte.add_theme_font_size_override("font_size", 56)
	texte.add_theme_color_override("font_color", Color.WHITE)
	couche.add_child(texte)
	texte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
