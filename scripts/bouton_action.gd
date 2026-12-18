class_name BoutonAction
extends Node2D
## Bouton animé (assets/bouton/) avec la touche E et un texte au-dessus.

signal clique

const TAILLE := Vector2(112, 80)

var texte := ""
## Affiche la lettre de raccourci au centre du bouton.
var afficher_touche := true
## Touches du clavier qui déclenchent aussi le bouton (vide = clic seulement).
var touches: Array = []


func _ready() -> void:
	z_index = 20
	visible = false
	var frames := Sprites.nouvelles_frames()
	Sprites.ajouter(frames, "bouton", "bouton", 6.0)
	var sprite := Sprites.creer(frames, TAILLE.x / 800.0, 800.0, Vector2(400, 300))
	sprite.play("bouton")
	add_child(sprite)
	if afficher_touche:
		_ajouter_label("E", 40, Vector2(0, 0), Color("2a0c26"), 0)
	_ajouter_label(texte, 28, Vector2(0, -62), Color.WHITE, 10)


func montrer(valeur: bool) -> void:
	visible = valeur
	if valeur:
		scale = Vector2.ONE * 0.6
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or Dialogue.actif:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in touches:
		get_viewport().set_input_as_handled()
		clique.emit()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Rect2(-TAILLE / 2.0, TAILLE).has_point(get_local_mouse_position()):
			get_viewport().set_input_as_handled()
			clique.emit()


func _ajouter_label(contenu: String, taille: int, centre: Vector2, couleur: Color, contour: int) -> void:
	var label := Label.new()
	label.text = contenu
	label.size = Vector2(500, 60)
	label.position = centre - label.size / 2.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", taille)
	label.add_theme_color_override("font_color", couleur)
	label.add_theme_color_override("font_outline_color", Color("14050f"))
	label.add_theme_constant_override("outline_size", contour)
	add_child(label)
