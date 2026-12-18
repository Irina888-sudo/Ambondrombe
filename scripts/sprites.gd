class_name Sprites
## Charge une animation depuis un dossier d'images numérotées :
## assets/run/run0001.png, run0002.png, etc.

## Toutes les images du dossier sont prises, dans l'ordre : pour allonger une
## ani	mation, il suffit d'ajouter l'image suivante (0009, 0010...).
static func ajouter(frames: SpriteFrames, anim: String, dossier: String, ips: float, boucle := true) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, ips)
	frames.set_animation_loop(anim, boucle)
	var i := 1
	while ResourceLoader.exists(_chemin(dossier, i)):
		frames.add_frame(anim, load(_chemin(dossier, i)))
		i += 1
	if i == 1:
		push_warning("Aucune image dans assets/" + dossier)


static func _chemin(dossier: String, i: int) -> String:
	return "res://assets/%s/%s%04d.png" % [dossier, dossier, i]


## Crée le sprite. « echelle » s'applique à la taille d'origine du dessin.
static func creer(frames: SpriteFrames, echelle: float, largeur_dessin: float, pivot: Vector2) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var reduction := 1.0
	var anim := frames.get_animation_names()[0]
	if frames.get_frame_count(anim) > 0:
		# Godot réduit les images à l'import : on compense ici.
		reduction = frames.get_frame_texture(anim, 0).get_width() / largeur_dessin
	sprite.set_meta("reduction", reduction)
	sprite.scale = Vector2.ONE * echelle / reduction
	sprite.offset = -pivot * reduction
	return sprite


static func nouvelles_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	return frames
