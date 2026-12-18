extends Control

## La mini-carte est 10 fois plus petite que la vraie carte.
const ECHELLE := 0.1
const FOND := preload("res://assets/plateforme/plateforme0001.png")

## Les lieux à afficher (noms des nœuds dans carte.tscn) et leur couleur.
var lieux := {"LieuZebu": Color("fccf4a"), "LieuDahalo": Color("ff2020"), "Epee": Color.WHITE}

## Interface -> Carte
@onready var carte := get_node("../..")
var nuit := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	nuit = GameState.a_drapeau("minijeu_dahalo_reussi")


func _process(_delta: float) -> void:
	visible = not Dialogue.actif
	queue_redraw()  # redessine à chaque image, le joueur bouge


func _draw() -> void:
	# 1. La plateforme en petit, dans un cadre blanc
	var cadre := Rect2(Vector2.ZERO, size)
	draw_texture_rect(FOND, cadre, false)
	if nuit:
		draw_rect(cadre, Color(0.06, 0.04, 0.1, 0.85))   # voile de nuit
	draw_rect(cadre, Color(1, 1, 1, 0.8), false, 3.0)

	# 2. Les lieux (l'épée disparaît une fois prise)
	if not nuit:
		for nom in lieux:
			var lieu: Node2D = carte.get_node_or_null(nom)
			if lieu:
				draw_rect(Rect2(lieu.position * ECHELLE - Vector2(5, 5), Vector2(10, 10)), lieux[nom])

	# 3. Le joueur : point blanc cerclé de noir
	var joueur: Node2D = carte.get_node("Joueur")
	draw_circle(joueur.position * ECHELLE, 7, Color.BLACK)
	draw_circle(joueur.position * ECHELLE, 5, Color.WHITE)
