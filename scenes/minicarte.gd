extends Control

## La mini-carte est 10 fois plus petite que la vraie carte.
const ECHELLE := 0.1

## Les lieux à afficher (noms des nœuds dans carte.tscn).
var lieux := ["SortieZebu", "SortieDahalo"]

## Interface -> Carte
@onready var carte := get_node("../..")


func _process(_delta: float) -> void:
	queue_redraw()  # redessine à chaque image, le joueur bouge


func _draw() -> void:
	# 1. Le cadre sombre
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.5))

	# 2. L'île en petit
	var ile: Polygon2D = carte.get_node("Ile")
	var points := PackedVector2Array()
	for p in ile.polygon:
		points.append(p * ECHELLE)
	draw_colored_polygon(points, ile.color)

	# 3. Les lieux : petits carrés rouges
	for nom in lieux:
		var lieu: Node2D = carte.get_node(nom)
		var centre: Vector2 = lieu.position * ECHELLE
		draw_rect(Rect2(centre - Vector2(5, 5), Vector2(10, 10)), Color("c0392b"))

	# 4. Le joueur : point blanc
	var joueur: Node2D = carte.get_node("Joueur")
	draw_circle(joueur.position * ECHELLE, 5, Color.WHITE)
