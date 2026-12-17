extends Node2D
## Décor animé image par image : prend toutes les images de assets/<dossier>/.
## L'animation s'adapte si on ajoute des images.

@export var dossier_images := ""
@export var images_par_seconde := 5.0
@export var largeur_dessin := 800.0
@export var echelle := 1.0
## Point du dessin posé sur la position du noeud.
@export var pivot := Vector2.ZERO


func _ready() -> void:
	var frames := Sprites.nouvelles_frames()
	Sprites.ajouter(frames, "decor", dossier_images, images_par_seconde)
	var sprite := Sprites.creer(frames, echelle, largeur_dessin, pivot)
	sprite.play("decor")
	add_child(sprite)
