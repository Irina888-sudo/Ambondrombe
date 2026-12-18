extends CanvasLayer
## Fenêtre de confirmation avant de quitter un mini-jeu.
signal choix(enregistrer: bool)

func _ready() -> void:
	layer = 50
	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 0.72)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)

	var panneau := PanelContainer.new()
	panneau.custom_minimum_size = Vector2(560, 250)
	panneau.set_anchors_preset(Control.PRESET_CENTER)
	panneau.position = Vector2(-280, -125)
	panneau.size = Vector2(560, 250)
	fond.add_child(panneau)

	var colonne := VBoxContainer.new()
	colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_theme_constant_override("separation", 24)
	panneau.add_child(colonne)

	var question := Label.new()
	question.text = "Te-hitahiry ny lalao ve ianao ?"
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question.add_theme_font_size_override("font_size", 30)
	colonne.add_child(question)

	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 35)
	colonne.add_child(rangee)

	var eny := Button.new()
	eny.text = "Eny"
	eny.custom_minimum_size = Vector2(150, 58)
	eny.add_theme_font_size_override("font_size", 26)
	eny.pressed.connect(_choisir_oui)
	rangee.add_child(eny)

	var tsia := Button.new()
	tsia.text = "Tsia"
	tsia.custom_minimum_size = Vector2(150, 58)
	tsia.add_theme_font_size_override("font_size", 26)
	tsia.pressed.connect(_choisir_non)
	rangee.add_child(tsia)

	eny.grab_focus()

func _choisir_oui() -> void:
	choix.emit(true)
	queue_free()

func _choisir_non() -> void:
	choix.emit(false)
	queue_free()
