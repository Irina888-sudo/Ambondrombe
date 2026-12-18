
extends Interactif

const SCENE_EPILOGUE := "res://scenes/epilogue.tscn"

const DRAPEAUX_REQUIS := [
	"minijeu_boeuf_reussi",
	"minijeu_monstre_riviere_reussi",
]

var message_actif := false
var couche_message: CanvasLayer

func _ready() -> void:
	var ouverte := true
	for drapeau in DRAPEAUX_REQUIS:
		if not GameState.a_drapeau(drapeau):
			ouverte = false
	visible = ouverte
	monitoring = ouverte
	monitorable = ouverte

func interagir() -> void:
	if not visible:
		return
	if message_actif or Dialogue.actif or Transition.occupe:
		return

	message_actif = true
	Transition.occupe = true

	_afficher_message()


func _afficher_message() -> void:
	couche_message = CanvasLayer.new()
	couche_message.layer = 90
	get_tree().root.add_child(couche_message)

	# Fond noir
	var fond := ColorRect.new()
	fond.color = Color.BLACK
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche_message.add_child(fond)

	# Message principal
	var texte := Label.new()
	texte.text = "Félicitations !\nVous avez réussi,\nbienvenue à Ambondrombe."
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texte.add_theme_font_size_override("font_size", 42)
	texte.add_theme_color_override("font_color", Color.WHITE)
	couche_message.add_child(texte)

	# Instruction
	var instruction := Label.new()
	instruction.text = "APPUYEZ SUR ESPACE POUR CONTINUER"
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	instruction.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	instruction.offset_bottom = -45
	instruction.add_theme_font_size_override("font_size", 20)
	instruction.add_theme_color_override("font_color", Color.WHITE)
	couche_message.add_child(instruction)


func _input(event: InputEvent) -> void:
	if not message_actif:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_aller_a_epilogue()


func _aller_a_epilogue() -> void:
	message_actif = false
	couche_message.queue_free()

	Transition.occupe = false
	Transition.aller_vers(SCENE_EPILOGUE)


func _draw() -> void:
	if proche:
		draw_string(
			ThemeDB.fallback_font,
			Vector2(-75, -95),
			"ESPACE : entrer",
			HORIZONTAL_ALIGNMENT_CENTER,
			150,
			18,
			Color.WHITE
		)
