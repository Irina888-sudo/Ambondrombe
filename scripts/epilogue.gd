extends Control
## Épilogue : animation image par image (assets/epilogue/), puis le message
## de fin. Espace, Entrée ou clic : retour au début du jeu.

const IMAGES_PAR_SECONDE := 8.0
const IMAGE_PROF := "res://assets/Ralambo.jpg"
const TEXTES := [
	"Izao ilay izy vita, izao ilay izy tapitra.\nIzao ilay izy hita, ianao dia tena niharitra",
	"Izao ianao tonga, izao ianao hifaly.\nTongasoa ety, hiona amin'ny Zanahary"
]

var images: Array[Texture2D] = []
var temps := 0.0
var peut_rejouer := false
var index_texte := 0
var anime := false   # l'animation finale ne démarre qu'après le prof

@onready var image: TextureRect = $Image
@onready var message: Label = $Message
@onready var consigne: Label = $Consigne


func _ready() -> void:
	var i := 1
	while ResourceLoader.exists("res://assets/epilogue/epilogue%04d.jpg" % i):
		images.append(load("res://assets/epilogue/epilogue%04d.jpg" % i))
		i += 1
	message.text = TEXTES[index_texte]
	message.modulate.a = 0.0
	consigne.modulate.a = 0.0

	# 1. Le cameo : l'image du prof en plein écran, et son dialogue en bas.
	var prof := TextureRect.new()
	prof.texture = load(IMAGE_PROF)
	prof.set_anchors_preset(Control.PRESET_FULL_RECT)
	prof.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prof.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(prof)
	await get_tree().create_timer(0.6).timeout
	await Dialogue.jouer("cameo_prof")

	# 2. Le prof s'efface, puis l'image finale de l'épilogue apparaît.
	var fondu := create_tween()
	fondu.tween_property(prof, "modulate:a", 0.0, 1.0)
	await fondu.finished
	prof.queue_free()
	anime = true

	var tween := create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(message, "modulate:a", 1.0, 1.5)
	tween.tween_interval(1.5)
	tween.tween_property(consigne, "modulate:a", 1.0, 0.8)
	tween.tween_callback(func(): peut_rejouer = true)


func _process(delta: float) -> void:
	if images.is_empty() or not anime:
		return
	temps += delta
	image.texture = images[int(temps * IMAGES_PAR_SECONDE) % images.size()]


func _unhandled_input(event: InputEvent) -> void:
	if not peut_rejouer:
		return
	var touche: bool = event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]
	var clic: bool = event is InputEventMouseButton and event.pressed
	if touche or clic:
		if index_texte < TEXTES.size() - 1:
			index_texte += 1
			message.text = TEXTES[index_texte]
		else:
			peut_rejouer = false
			GameState.reinitialiser()
			Transition.aller_vers(ProjectSettings.get_setting("application/run/main_scene"))
