extends Interactif
## Porte d'Ambondrombe, sur la carte. Elle n'apparaît qu'après les deux
## épreuves (zébu et dahalo géant) et mène à l'épilogue.

const SCENE_EPILOGUE := "res://scenes/epilogue.tscn"
const DRAPEAUX_REQUIS := ["minijeu_boeuf_reussi", "minijeu_dahalo_reussi"]

var bouton: BoutonAction


func _ready() -> void:
	for drapeau in DRAPEAUX_REQUIS:
		if not GameState.a_drapeau(drapeau):
			queue_free()   # pas encore méritée : la porte n'existe pas
			return
	# Porte blanche animée (assets/porte/), posée par le bas sur la position du noeud.
	var frames := Sprites.nouvelles_frames()
	Sprites.ajouter(frames, "lumiere", "porte", 6.0)
	var sprite := Sprites.creer(frames, 0.38, 700.0, Vector2(340, 760))
	sprite.play("lumiere")
	add_child(sprite)
	bouton = BoutonAction.new()
	bouton.texte = libelle
	bouton.position = Vector2(0, -215)
	bouton.clique.connect(interagir)
	add_child(bouton)
	# Elle apparaît doucement.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.2)


func interagir() -> void:
	if Dialogue.actif or Transition.occupe:
		return
	Transition.aller_vers(SCENE_EPILOGUE)


func set_proche(valeur: bool) -> void:
	super(valeur)
	bouton.montrer(valeur)


func _draw() -> void:
	pass   # le dessin vient de assets/porte/
