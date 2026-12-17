extends Node2D

# Une couche de parallaxe faite avec TES images PNG (dossier assets/).
# Un PNG = UN objet (un nuage, une montagne, un sapin, une touffe d'herbe).
# Le code le répète au hasard (taille, écart, miroir) tout le long du niveau.
# Image absente = couche vide (pas de plantage).
#
# factor_x : 0 = collée à l'écran (ciel), 0.5 = loin et lent, 1 = comme le sol, 1.5 = devant (rapide).

const FOLDER := "res://assets/"

var camera: Camera2D
var kind := "mountains"        # sky, clouds, mountains, firs, foreground
var file_name := "mountains.png"
var factor_x := 0.5
var factor_y := 1.0
var size := 1.0                # échelle des objets
var seed_value := 1
var x_min := -1000.0
var x_max := 9000.0
var base_y := 580.0            # pied des montagnes et des sapins (caché derrière le sol)
var texture: Texture2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var path := FOLDER + file_name
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	queue_redraw()

func _process(_delta: float) -> void:
	if camera == null:
		return
	# Écran = local - factor * caméra : la couche bouge à factor fois la vitesse du sol.
	position.x = camera.global_position.x * (1.0 - factor_x)
	position.y = camera.global_position.y * (1.0 - factor_y)

func _draw() -> void:
	if texture == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	match kind:
		"sky":
			# Image pleine, collée à l'écran (format 16:9 conseillé).
			draw_texture_rect(texture, Rect2(Vector2(-720.0, -410.0), Vector2(1440.0, 820.0)), false)
		"clouds":
			_scatter(rng, 60.0, 110.0, 130.0, 300.0, 300.0, 700.0, true)
		"mountains":
			_scatter(rng, 170.0, 310.0, base_y, base_y, -0.55, -0.30, false)
		"firs":
			_scatter(rng, 110.0, 210.0, base_y, base_y, -0.5, 0.1, false)
		"foreground":
			_scatter(rng, 70.0, 150.0, 840.0, 840.0, -0.35, 0.4, false)

# Répète l'image de x_min à x_max.
# h_min/h_max : hauteur à l'écran. y_min/y_max : bas de l'objet.
# gap : espace entre deux objets. En pixels si absolute_gap, sinon en fraction de la largeur
# (négatif = les objets se recouvrent, ex. -0.5 = moitié recouverte).
func _scatter(rng: RandomNumberGenerator, h_min: float, h_max: float, y_min: float, y_max: float, gap_min: float, gap_max: float, absolute_gap: bool) -> void:
	var x := x_min
	while x < x_max:
		var h := rng.randf_range(h_min, h_max) * size
		var bottom := rng.randf_range(y_min, y_max)
		var w := _sprite(x, bottom, h, rng.randf() < 0.5)
		var gap := rng.randf_range(gap_min, gap_max)
		x += w + (gap if absolute_gap else gap * w)

# Dessine l'image centrée sur center_x, posée sur bottom_y, hauteur voulue. Retourne la largeur.
func _sprite(center_x: float, bottom_y: float, height: float, flip: bool) -> float:
	var tex_size := texture.get_size()
	var w := tex_size.x * height / tex_size.y
	if flip:
		draw_set_transform(Vector2(center_x, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(texture, Rect2(Vector2(-w * 0.5, bottom_y - height), Vector2(w, height)), false)
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_texture_rect(texture, Rect2(Vector2(center_x - w * 0.5, bottom_y - height), Vector2(w, height)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return w
