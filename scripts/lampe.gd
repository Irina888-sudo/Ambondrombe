extends PointLight2D
## Cercle de lumière autour du joueur, seulement la nuit.

@export var rayon := 260.0   # taille du cercle éclairé, en pixels

func _ready() -> void:
	enabled = GameState.a_drapeau("minijeu_dahalo_reussi")
	# Texture ronde fabriquée en code : blanche au centre, transparente au bord.
	var degrade := Gradient.new()
	degrade.set_color(0, Color(1, 1, 1, 1))
	degrade.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = degrade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = int(rayon * 2)
	tex.height = int(rayon * 2)
	texture = tex
	color = Color(1.0, 0.9, 0.7)   # lumière chaude, comme une lampe
	energy = 1.2
