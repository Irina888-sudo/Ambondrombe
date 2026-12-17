extends Node2D
## Rakoto (human) et le zébu (bull), animés avec les images de assets/.

@export_enum("human", "bull") var actor_kind: String = "human"
var visual_jump_height := 0.0
# 1.0 = regarde devant (droite), -1.0 = regarde derrière (gauche).
var facing := 1.0
# Vrai quand il court (réglé par main.gd).
var moving := false

# Taille à l'écran : multiplie la taille du dessin d'origine.
const ECHELLE_RAKOTO := 0.107   # ~110 px de haut
const ECHELLE_ZEBU := 0.132     # ~120 px de haut
const ECHELLE_ATTAQUE := 0.17

# Point posé au sol dans chaque dessin (en pixels du dessin d'origine).
const PIVOTS := {
	"idle": Vector2(475, 1203), "run": Vector2(560, 1245), "jump": Vector2(540, 1203),
	"omby": Vector2(600, 940), "omby_run": Vector2(640, 945),
}

var sprite: AnimatedSprite2D
var effet: AnimatedSprite2D
var _hauteur_avant := 0.0
var _atterrissage := 0.0


func _ready() -> void:
	var frames := Sprites.nouvelles_frames()
	if actor_kind == "human":
		Sprites.ajouter(frames, "idle", "iddle", 10.0, true)
		Sprites.ajouter(frames, "run", "run", 14.0, true)
		Sprites.ajouter(frames, "jump", "jump", 10.0, false)
		sprite = Sprites.creer(frames, ECHELLE_RAKOTO, 1024.0, PIVOTS["idle"])
		# Attaque : Rakoto se change en cette animation, puis réapparaît.
		var attaque := Sprites.nouvelles_frames()
		Sprites.ajouter(attaque, "attack", "attack", 34.0, false)
		effet = Sprites.creer(attaque, ECHELLE_ATTAQUE, 1280.0, Vector2(230, 490))
		effet.visible = false
		effet.animation_finished.connect(_fin_attaque)
	else:
		Sprites.ajouter(frames, "omby", "omby", 7.0, true)
		Sprites.ajouter(frames, "omby_run", "omby_run", 12.0, true)
		sprite = Sprites.creer(frames, ECHELLE_ZEBU, 1280.0, PIVOTS["omby"])
	add_child(sprite)
	if effet:
		add_child(effet)


func _process(delta: float) -> void:
	if actor_kind == "bull":
		# À l'arrêt le dessin regarde à gauche (vers Rakoto), en course à droite.
		_jouer("omby_run" if moving else "omby")
		return
	if visual_jump_height > 0.0:
		# Le saut suit la hauteur : impulsion, sommet, descente.
		var monte := visual_jump_height >= _hauteur_avant
		var image := 2 if monte else 4
		if visual_jump_height > 105.0:
			image = 3
		_jouer("jump", image)
		_atterrissage = 0.09
	elif _atterrissage > 0.0 and not moving:
		_atterrissage -= delta
		_jouer("jump", 5)
	else:
		_jouer("run" if moving else "idle")
	_hauteur_avant = visual_jump_height
	sprite.scale.x = absf(sprite.scale.x) * facing


func attaquer() -> void:
	effet.position = Vector2(0, -58.0)
	sprite.visible = false
	effet.scale.x = absf(effet.scale.x) * facing
	effet.visible = true
	effet.stop()
	effet.play("attack")


func _fin_attaque() -> void:
	effet.visible = false
	sprite.visible = true


func _jouer(anim: String, image := -1) -> void:
	sprite.offset = -PIVOTS[anim] * float(sprite.get_meta("reduction"))
	if image >= 0:
		sprite.stop()
		sprite.animation = anim
		sprite.frame = image
	elif sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)
