extends Area2D
## Objet facultatif : le Mpanjaka be ny tany.
## Si le joueur le prend, il tue les mauvais esprits en un seul coup.

const NOM_OBJET := "mpanjaka_be_ny_tany"

var joueur_dessus := false

@onready var message: Label = $Message


func _ready() -> void:
	# Déjà prise lors d'une visite précédente : la croix n'est plus là.
	if GameState.a_objet(NOM_OBJET):
		queue_free()
		return
	body_entered.connect(_on_entree)
	body_exited.connect(_on_sortie)


func _on_entree(corps: Node2D) -> void:
	if corps.name == "Joueur":
		joueur_dessus = true
		message.visible = true


func _on_sortie(corps: Node2D) -> void:
	if corps.name == "Joueur":
		joueur_dessus = false
		message.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if joueur_dessus and event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		joueur_dessus = false
		GameState.ajouter_objet(NOM_OBJET)
		# On cache la croix tout de suite, mais on attend la fin du son pour la supprimer.
		hide()
		set_deferred("monitoring", false)
		$Son.play()
		print("Son croix : ", $Son.stream, " joue = ", $Son.playing)
		Dialogue.dire("", "Tu as pris le Mpanjaka be ny tany. Les mauvais esprits tomberont en un seul coup.")
		await $Son.finished
		queue_free()
