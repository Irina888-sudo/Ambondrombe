extends CanvasModulate
## La carte devient sombre une fois le dahalo vaincu.

func _ready() -> void:
	visible = GameState.a_drapeau("minijeu_dahalo_reussi")
	# Première nuit : Era réagit, une seule fois.
	if visible and not GameState.a_drapeau("vu_nuit"):
		GameState.poser_drapeau("vu_nuit")
		await get_tree().create_timer(0.8).timeout
		Dialogue.jouer("carte_nuit")
