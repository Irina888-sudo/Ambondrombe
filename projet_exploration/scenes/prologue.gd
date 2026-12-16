extends Control

## Les textes de l'histoire, affichés un par un.
var textes := [
	"Rakoto, un homme betsileo, vient de quitter le monde des vivants.",
	"Selon la légende, son âme doit rejoindre les montagnes d'Ambondrombe.",
	"Mais le chemin est long, et des épreuves l'attendent...",
]

## -1 veut dire : on montre encore l'image seule.
var index := -1

@onready var fond_noir := $FondNoir
@onready var texte := $Texte


func _input(event: InputEvent) -> void:
	var clic: bool = event is InputEventMouseButton and event.pressed
	if event.is_action_pressed("interagir") or clic:
		suivant()


func suivant() -> void:
	if Transition.occupe:
		return
	index += 1
	if index < textes.size():
		fond_noir.visible = true
		texte.visible = true
		texte.text = textes[index]
	else:
		Transition.aller_vers("res://scenes/carte.tscn")
