class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur (vue de dessus).
## Déplacement : flèches ou ZQSD. Interaction : E, Espace ou Entrée.
## Apparence : assets/balladeur_carte/.

@export var vitesse := 240.0

const ECHELLE := 0.11
# Centre de l'ombre au sol, dans le dessin.
const PIVOT := Vector2(515, 830)

var sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("joueur")
	var frames := Sprites.nouvelles_frames()
	Sprites.ajouter(frames, "balade", "balladeur_carte", 8.0)
	sprite = Sprites.creer(frames, ECHELLE, 1000.0, PIVOT)
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = preload("res://scripts/contour.gdshader")
	sprite.play("balade")
	add_child(sprite)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)


func _physics_process(_delta: float) -> void:
	if Dialogue.actif or Transition.occupe:
		velocity = Vector2.ZERO
	else:
		velocity = Input.get_vector("gauche", "droite", "haut", "bas") * vitesse
	move_and_slide()
	sprite.speed_scale = 1.6 if velocity != Vector2.ZERO else 1.0
		# Bruit de pas : il joue tant que le joueur bouge.
	# Bruit de pas : il joue tant que le joueur bouge.
	var pas: AudioStreamPlayer = $Pas
	if velocity != Vector2.ZERO:
		if not pas.playing:
			pas.volume_db = -6.0
			pas.pitch_scale = randf_range(1.3, 1.5)
			pas.play(0.65)
	elif pas.playing:
		# Le son baisse doucement au lieu de se couper net.
		pas.volume_db -= 2.0
		if pas.volume_db <= -40.0:
			pas.stop()


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe:
		return
	if event.is_action_pressed("interagir"):
		var zone: Area2D = $ZoneInteraction
		for cible in zone.get_overlapping_areas():
			if cible.has_method("interagir"):
				get_viewport().set_input_as_handled()
				cible.interagir()
				return


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)
