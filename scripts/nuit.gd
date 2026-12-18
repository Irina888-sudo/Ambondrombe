extends CanvasModulate
## La carte devient sombre une fois le dahalo vaincu.

func _ready() -> void:
	visible = GameState.a_drapeau("minijeu_dahalo_reussi")
