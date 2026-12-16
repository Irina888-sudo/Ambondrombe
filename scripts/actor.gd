extends Node2D

@export_enum("human", "bull") var actor_kind: String = "human"
var visual_jump_height := 0.0
var run_phase := 0.0
# 1.0 = regarde devant (droite), -1.0 = regarde derrière (gauche).
var facing := 1.0

func _process(delta: float) -> void:
	run_phase += delta * 12.0
	queue_redraw()

func _draw() -> void:
	var bob := sin(run_phase) * 2.0
	if actor_kind == "human":
		# Personnage : simple rectangle vertical.
		draw_rect(Rect2(Vector2(-13, -58 + bob), Vector2(26, 58)), Color(0.12, 0.12, 0.12))
		draw_rect(Rect2(Vector2(-13, -58 + bob), Vector2(26, 58)), Color.BLACK, false, 2.0)
		# Tête avec un oeil et un nez qui montrent où le personnage regarde.
		var head := Vector2(0, -71 + bob)
		draw_circle(head, 12.0, Color(0.92, 0.92, 0.92))
		draw_circle(head, 12.0, Color.BLACK, false, 2.0)
		draw_circle(head + Vector2(5.0 * facing, -2), 2.5, Color.BLACK)
		draw_line(head + Vector2(11.0 * facing, 2), head + Vector2(17.0 * facing, 4), Color.BLACK, 3.0)
	else:
		# Boeuf : cercle simple.
		var center := Vector2(0, -27 + bob)
		draw_circle(center, 27.0, Color(0.55, 0.55, 0.55))
		draw_circle(center, 27.0, Color.BLACK, false, 2.5)
