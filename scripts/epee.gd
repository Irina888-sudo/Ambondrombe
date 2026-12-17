extends Interactif
## Le Mpanjaka be ny tany : épée facultative posée sur la carte.
## Avec elle, les esprits du mini-jeu du zébu meurent en un seul coup.

const NOM_OBJET := "Mpanjaka be ny tany"

var bouton: BoutonAction


func _ready() -> void:
	# Déjà prise lors d'une visite précédente : elle n'est plus là.
	if GameState.a_objet(NOM_OBJET):
		queue_free()
		return
	var frames := Sprites.nouvelles_frames()
	Sprites.ajouter(frames, "epee", "epee", 6.0)
	# Pivot : la pointe plantée dans le sol.
	var sprite := Sprites.creer(frames, 0.28, 256.0, Vector2(128, 490))
	sprite.play("epee")
	add_child(sprite)
	bouton = BoutonAction.new()
	bouton.texte = "Prendre le " + NOM_OBJET
	bouton.position = Vector2(0, -180)
	bouton.clique.connect(interagir)
	add_child(bouton)


func interagir() -> void:
	if Dialogue.actif or Transition.occupe:
		return
	GameState.ajouter_objet(NOM_OBJET)
	# On cache l'épée tout de suite, mais on attend la fin du son pour la supprimer.
	hide()
	bouton.montrer(false)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	$Son.play(0.33)
	Dialogue.dire("", "Tu as pris l'épée Mpanjaka be ny tany. Les mauvais esprits tomberont en un seul coup.")
	await $Son.finished
	queue_free()


func set_proche(valeur: bool) -> void:
	super(valeur)
	bouton.montrer(valeur)


func _draw() -> void:
	pass
