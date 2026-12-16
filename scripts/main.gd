extends Node2D

# Dialogue cinematographique, puis poursuite horizontale.
# Palette : blanc, noir et nuances de gris uniquement.

const DIALOGUE_LINES: Array[String] = [
	"Humain : Hé ! Attends un peu...",
	"Boeuf : Moooooh !",
	"Humain : Reviens ici !"
]

const CAMERA_DIALOGUE_ZOOM := Vector2(3.4, 3.4)
const EPINES_TEXTURE := preload("res://assets/parallax/epines.png")
const SPIKE_HEIGHT := 60.0
const CAMERA_NORMAL_ZOOM := Vector2.ONE
const ZOOM_DURATION := 1.3
const GROUND_Y := 540.0
# Profil du sol : alternance de plateformes, pentes et descentes.
const GROUND_PROFILE: Array[Vector2] = [
	Vector2(0, 540), Vector2(520, 540), Vector2(700, 455),
	Vector2(900, 455), Vector2(980, 455), Vector2(1135, 520),
	Vector2(1320, 520), Vector2(1500, 430), Vector2(1580, 430),
	Vector2(1745, 500), Vector2(1950, 500), Vector2(2110, 390),
	Vector2(2220, 390), Vector2(2395, 500), Vector2(2600, 500),
	Vector2(2780, 440), Vector2(2920, 440), Vector2(3100, 545),
	Vector2(3340, 545), Vector2(3500, 410), Vector2(3650, 410),
	Vector2(3825, 520), Vector2(4070, 520), Vector2(4250, 445),
	Vector2(4380, 445), Vector2(4560, 545), Vector2(4800, 545),
	Vector2(4950, 420), Vector2(5100, 420), Vector2(5290, 520),
	Vector2(5550, 520), Vector2(5700, 445), Vector2(5850, 445),
	Vector2(6060, 535), Vector2(7600, 535), Vector2(11200, 535)
]
const HUMAN_SPEED := 235.0
const HUMAN_SPEED_FINAL := 310.0
const BULL_SPEED := 340.0
# Le boeuf court devant nous a cette vitesse (bien plus lent que le joueur : on le rattrape vite).
const BULL_FINAL_SPEED := 200.0
# Distance maximale pour attraper le boeuf avec ESPACE à l'arrivée.
const BULL_CATCH_DISTANCE := 150.0
const OBSTACLE_SPEED := 110.0             # avant : 150
const OBSTACLE_FINAL_SPEED := 160.0       # avant : 215
const OBSTACLE_CHASE_SPEED := 180.0       # avant : 250
const OBSTACLE_CHASE_FINAL_SPEED := 220.0 # avant : 300
# Durée de la poursuite : 2 minutes.
const START_LIVES := 5
const CHASE_DURATION := 120.0
# Longueur du parcours (avant : environ 14100, maintenant plus court).
const TRACK_LENGTH := 7000.0
const FINISH_X := 470.0 + TRACK_LENGTH
const PAGE_WIDTH := 1280.0
const GRAVITY := 1400.0
const JUMP_FORCE := 640.0
const HOLES: Array[Vector2] = [
	Vector2(1012, 1102),
	Vector2(1617, 1707),
	Vector2(2262, 2352),
	Vector2(2965, 3055),
	Vector2(3692, 3782),
	Vector2(4425, 4515),
	Vector2(5150, 5240),
	Vector2(5910, 6000)
]

var human: Node2D
var bull: Node2D
var camera: Camera2D
var dialogue_panel: PanelContainer
var dialogue_label: Label
var hint_label: Label
var speech_tail: Polygon2D
var speech_tail_outline: Line2D
var dialogue_layer: CanvasLayer

var line_index := 0
var typing := false
var type_timer := 0.0
var visible_characters := 0
var full_text := ""
var chasing := false
var game_over := false
var human_jump_height := 0.0
var human_jump_velocity := 0.0
var bull_jump_height := 0.0
var bull_jump_velocity := 0.0
var human_hole_index := 0
var bull_hole_index := 0
var hint_game_over := ""
var lives := START_LIVES
var lives_label: Label
var timer_label: Label
var warning_label: Label
var catch_label: Label
var bull_catchable := false
var obstacles: Array[Node2D] = []
var obstacle_spawn_timer := 4.0
var next_obstacle_page := 0
var facing_direction := 1.0
var attack_timer := 0.0
var bull_70_triggered := false
var bull_70_timer := 0.0
var bull_second_run := false
var finish_reached := false
var chase_elapsed := 0.0
var spike_stun := 0.0
# Deux obstacles par écran, espacés d'environ 300 unités (≈ 8 cm à l'écran).
const OBSTACLE_COLLISION_DISTANCE := 38.0
# Apres un saut du joueur : l'obstacle prend de la distance, puis revient.
const OBSTACLE_RETURN_GAP := 900.0        # distance moyenne avant le retour
const OBSTACLE_GAP_RANDOM := 100.0        # +/- au hasard
const OBSTACLE_ATTACK_CHANCE := 0.35      # chance de faire un saut d'attaque
const OBSTACLE_TELEGRAPH_TIME := 1.3      # temps de clignotement avant l'attaque
const OBSTACLE_LEAP_TIME := 1.1           # duree du saut d'attaque
const OBSTACLE_LEAP_HEIGHT := 150.0       # hauteur de l'arc du saut

func _ready() -> void:
	_build_world()
	_build_dialogue_ui()
	_build_lives_ui()
	lives_label.visible = false
	_show_line(0)

func _process(delta: float) -> void:
	if typing:
		type_timer += delta
		if type_timer >= 0.035:
			type_timer = 0.0
			visible_characters += 1
			dialogue_label.visible_characters = visible_characters
			if visible_characters >= full_text.length():
				typing = false
				hint_label.text = "ESPACE / ENTRÉE : continuer"

	if chasing and not game_over:
		_update_chase(delta)
		queue_redraw()
		if is_instance_valid(human):
			var target := human.global_position + Vector2(300, -95)
			camera.global_position = camera.global_position.lerp(target, min(delta * 5.0, 1.0))

func _unhandled_input(event: InputEvent) -> void:
	if dialogue_panel.visible and event.is_action_pressed("ui_accept"):
		if typing:
			typing = false
			visible_characters = full_text.length()
			dialogue_label.visible_characters = visible_characters
			hint_label.text = "ESPACE / ENTRÉE : continuer"
		else:
			line_index += 1
			if line_index < DIALOGUE_LINES.size():
				_show_line(line_index)
			else:
				_end_dialogue_and_start_chase()
		get_viewport().set_input_as_handled()
		return

	if chasing and not game_over:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
			if bull_catchable:
				_catch_bull()
			else:
				_attack_obstacle()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_up") and human_jump_height <= 1.0:
			human_jump_velocity = JUMP_FORCE
			get_viewport().set_input_as_handled()
	elif game_over and event.is_action_pressed("ui_accept"):
		get_tree().reload_current_scene()

func _build_world() -> void:
	queue_redraw()

	human = Node2D.new()
	human.name = "PersonnageHumain"
	human.position = Vector2(470, GROUND_Y)
	human.set_script(_actor_script())
	human.set("actor_kind", "human")
	add_child(human)

	bull = Node2D.new()
	bull.name = "Boeuf"
	bull.position = Vector2(790, GROUND_Y)
	bull.set_script(_actor_script())
	bull.set("actor_kind", "bull")
	add_child(bull)

	camera = Camera2D.new()
	camera.name = "Camera2D"
	camera.global_position = human.global_position
	camera.zoom = CAMERA_DIALOGUE_ZOOM
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	_build_parallax()
	var calque_epines := Node2D.new()
	calque_epines.name = "CalqueEpines"
	calque_epines.z_index = 9
	add_child(calque_epines)
	calque_epines.draw.connect(_dessiner_epines.bind(calque_epines))

func _build_parallax() -> void:
	# Fond clair par défaut (si une image manque, la couche reste vide).
	RenderingServer.set_default_clear_color(Color(0.94, 0.94, 0.94))
	# Couches : [type, fichier PNG dans assets/parallax/, vitesse, z, graine, taille].
	# vitesse : 0 = fixe, petit = loin et lent, 1 = comme le sol, > 1 = devant (plus vite).
	var layers := [
		["sky", "sky.png", 0.0, -20, 1, 1.0],
		["clouds", "clouds.png", 0.06, -19, 2, 1.0],
		["mountains", "mountains.png", 0.15, -18, 3, 1.0],
		["mountains", "mountains.png", 0.30, -17, 4, 0.7],
		["firs", "firs.png", 0.55, -16, 5, 0.7],
		["firs", "firs.png", 0.80, -15, 6, 1.2],
		["foreground", "foreground.png", 1.55, 8, 7, 1.0]
	]
	for data in layers:
		var layer := Node2D.new()
		layer.name = "Parallaxe_" + String(data[0])
		layer.set_script(preload("res://scripts/parallax.gd"))
		layer.set("camera", camera)
		layer.set("kind", data[0])
		layer.set("file_name", data[1])
		layer.set("factor_x", data[2])
		layer.set("factor_y", 0.0 if data[0] == "sky" else 1.0)
		layer.set("seed_value", data[4])
		layer.set("size", data[5])
		layer.set("x_min", -1000.0)
		layer.set("x_max", FINISH_X * float(data[2]) + 1600.0)
		layer.z_index = data[3]
		add_child(layer)

func _actor_script() -> Script:
	return preload("res://scripts/actor.gd")

func _build_dialogue_ui() -> void:
	dialogue_layer = CanvasLayer.new()
	dialogue_layer.name = "InterfaceDialogue"
	add_child(dialogue_layer)

	speech_tail = Polygon2D.new()
	speech_tail.color = Color.WHITE
	speech_tail.z_index = 0
	dialogue_layer.add_child(speech_tail)

	speech_tail_outline = Line2D.new()
	speech_tail_outline.width = 4.0
	speech_tail_outline.default_color = Color.BLACK
	speech_tail_outline.closed = true
	speech_tail_outline.z_index = 1
	dialogue_layer.add_child(speech_tail_outline)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.position = Vector2(250, 55)
	dialogue_panel.size = Vector2(780, 132)
	dialogue_panel.custom_minimum_size = Vector2(780, 132)
	dialogue_panel.z_index = 2
	dialogue_layer.add_child(dialogue_panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.border_color = Color.BLACK
	style.set_border_width_all(4)
	style.set_corner_radius_all(8)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 18
	style.content_margin_bottom = 12
	dialogue_panel.add_theme_stylebox_override("panel", style)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	dialogue_panel.add_child(column)

	dialogue_label = Label.new()
	dialogue_label.add_theme_color_override("font_color", Color.BLACK)
	dialogue_label.add_theme_font_size_override("font_size", 25)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(dialogue_label)

	hint_label = Label.new()
	hint_label.text = "ESPACE / ENTRÉE : continuer"
	hint_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3))
	hint_label.add_theme_font_size_override("font_size", 16)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(hint_label)

func _build_lives_ui() -> void:
	lives_label = Label.new()
	lives_label.position = Vector2(28, 22)
	lives_label.add_theme_color_override("font_color", Color.BLACK)
	lives_label.add_theme_font_size_override("font_size", 30)
	lives_label.text = "VIES : ♥ ♥ ♥ ♥ ♥"
	dialogue_layer.add_child(lives_label)

	timer_label = Label.new()
	timer_label.position = Vector2(1020, 22)
	timer_label.size = Vector2(230, 45)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_label.add_theme_color_override("font_color", Color.BLACK)
	timer_label.add_theme_font_size_override("font_size", 30)
	timer_label.text = "TEMPS : %d" % int(CHASE_DURATION)
	dialogue_layer.add_child(timer_label)

	warning_label = Label.new()
	warning_label.position = Vector2(28, 80)
	warning_label.add_theme_color_override("font_color", Color.BLACK)
	warning_label.add_theme_font_size_override("font_size", 24)
	warning_label.text = "◄ OBSTACLE DERRIÈRE !  Touche GAUCHE puis ESPACE"
	warning_label.visible = false
	dialogue_layer.add_child(warning_label)

	catch_label = Label.new()
	catch_label.position = Vector2(380, 640)
	catch_label.size = Vector2(520, 45)
	catch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	catch_label.add_theme_color_override("font_color", Color.BLACK)
	catch_label.add_theme_font_size_override("font_size", 30)
	catch_label.text = "ESPACE : attraper le boeuf !"
	catch_label.visible = false
	dialogue_layer.add_child(catch_label)

func _refresh_lives_ui() -> void:
	if is_instance_valid(lives_label):
		var hearts := ""
		for i in range(lives):
			hearts += "♥ "
		lives_label.text = "VIES : " + hearts

func _show_line(index: int) -> void:
	full_text = DIALOGUE_LINES[index]
	visible_characters = 0
	type_timer = 0.0
	typing = true
	dialogue_label.text = full_text
	dialogue_label.visible_characters = 0
	hint_label.text = "ESPACE / ENTRÉE : afficher le texte"
	var human_speaking := full_text.begins_with("Humain")
	_focus_camera_on(human if human_speaking else bull)
	_update_speech_tail(human_speaking)

func _focus_camera_on(speaker: Node2D) -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(camera, "global_position", speaker.global_position + Vector2(0, -8), ZOOM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "zoom", CAMERA_DIALOGUE_ZOOM, ZOOM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _update_speech_tail(human_speaking: bool) -> void:
	var tail_x := 330.0 if human_speaking else 650.0
	var points := PackedVector2Array([
		Vector2(tail_x, 0),
		Vector2(tail_x + 42, 0),
		Vector2(tail_x + 19, 48)
	])
	speech_tail.position = Vector2(250, 182)
	speech_tail.polygon = points
	speech_tail_outline.position = speech_tail.position
	speech_tail_outline.points = PackedVector2Array([points[0], points[1], points[2], points[0]])

func _end_dialogue_and_start_chase() -> void:
	dialogue_panel.visible = false
	speech_tail.visible = false
	speech_tail_outline.visible = false
	chasing = true
	chase_elapsed = 0.0
	timer_label.visible = true
	timer_label.text = "TEMPS : %d" % int(CHASE_DURATION)
	bull.position = Vector2(790.0, _ground_y_at(790.0))
	bull.visible = true
	bull_70_triggered = false
	bull_70_timer = 0.0
	bull_second_run = false
	lives_label.visible = true
	_refresh_lives_ui()
	var tween := create_tween()
	tween.tween_property(camera, "zoom", CAMERA_NORMAL_ZOOM, ZOOM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(camera, "global_position", human.global_position + Vector2(300, -95), ZOOM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _update_chase(delta: float) -> void:
	# Pause après les épines : le joueur clignote, tout est figé.
	if spike_stun > 0.0:
		spike_stun -= delta
		human.visible = int(spike_stun * 10.0) % 2 == 0
		if spike_stun <= 0.0:
			human.visible = true
		return
	chase_elapsed += delta

	# Déplacement manuel : gauche et droite. Le joueur doit maintenir une touche.
	var move_direction := 0.0
	if Input.is_action_pressed("ui_right"):
		move_direction += 1.0
	if Input.is_action_pressed("ui_left"):
		move_direction -= 1.0
	if move_direction != 0.0:
		facing_direction = signf(move_direction)
		var progress_before_speedup := (human.position.x - 470.0) / (FINISH_X - 470.0)
		var current_human_speed := HUMAN_SPEED_FINAL if progress_before_speedup >= 0.70 else HUMAN_SPEED
		human.position.x += move_direction * current_human_speed * delta
	human.position.x = clampf(human.position.x, 470.0, FINISH_X)
	# La tête se tourne : gauche = vers l'arrière, droite = vers l'avant.
	human.set("facing", facing_direction)

	# Phase 1 : le boeuf s'enfuit vite vers la droite, plus vite que le personnage.
	var second_bull_x := 470.0 + (FINISH_X - 470.0) * 0.70
	var bull_finish_position := FINISH_X - 60.0
	if not bull_70_triggered:
		bull.position.x += BULL_SPEED * delta
		# Phase 2 : à 70 % du trajet, il réapparaît à droite et court vers l'arrivée.
		if human.position.x >= second_bull_x:
			bull_70_triggered = true
			bull_second_run = true
			bull.position.x = camera.global_position.x + 680.0
	elif bull_second_run:
		bull.position.x = move_toward(bull.position.x, bull_finish_position, BULL_FINAL_SPEED * delta)
	_place_bull_on_ground()
	bull.visible = bull.position.x <= camera.global_position.x + 700.0

	# À la ligne d'arrivée, le boeuf attend : ESPACE près de lui pour l'attraper.
	bull_catchable = bull_second_run and absf(bull.position.x - bull_finish_position) < 2.0 and absf(bull.position.x - human.position.x) <= BULL_CATCH_DISTANCE
	if is_instance_valid(catch_label):
		catch_label.visible = bull_catchable

	# Saut : on retombe toujours sur le sol (il n'y a plus de trous).
	human_jump_height = maxf(human_jump_height + human_jump_velocity * delta, 0.0)
	if human_jump_height > 0.0:
		human_jump_velocity -= GRAVITY * delta
	else:
		human_jump_velocity = 0.0

	# Épines : si on est au sol dessus, on perd une vie.
	if human_jump_height <= 0.0 and _is_over_hole(human.position.x):
		_toucher_epines()
		return

	# La main d'attaque disparaît après un quart de seconde.
	if attack_timer > 0.0:
		attack_timer = maxf(0.0, attack_timer - delta)

	# Le minuteur dure 2 minutes.
	var remaining_seconds := maxi(0, int(ceil(CHASE_DURATION - chase_elapsed)))
	timer_label.text = "TEMPS : %02d" % remaining_seconds

	human.position.y = _ground_y_at(human.position.x) - human_jump_height
	human.set("visual_jump_height", human_jump_height)
	human.queue_redraw()
	_update_obstacles(delta)

	if chase_elapsed >= CHASE_DURATION:
		_end_game("Temps écoulé ! Réessaie.")


func _reset_after_fall() -> void:
	# Retour au départ de la poursuite avec toutes les vies restaurées.
	for obstacle in obstacles:
		if is_instance_valid(obstacle):
			obstacle.queue_free()
	obstacles.clear()

	human.position = Vector2(470.0, GROUND_Y)
	bull.position = Vector2(790.0, _ground_y_at(790.0))
	human.visible = true
	bull.visible = true

	human_jump_height = 0.0
	human_jump_velocity = 0.0
	bull_jump_height = 0.0
	bull_jump_velocity = 0.0
	human_hole_index = 0
	bull_hole_index = 0
	next_obstacle_page = 0
	obstacle_spawn_timer = 4.0
	facing_direction = 1.0
	attack_timer = 0.0
	bull_70_triggered = false
	bull_70_timer = 0.0
	bull_second_run = false
	chase_elapsed = 0.0
	lives = START_LIVES
	finish_reached = false
	_refresh_lives_ui()

	camera.global_position = human.global_position + Vector2(300.0, -95.0)
	human.set("visual_jump_height", 0.0)
	bull.set("visual_jump_height", 0.0)
	human.queue_redraw()
	bull.queue_redraw()

func _update_obstacles(delta: float) -> void:
	# Les obstacles apparaissent hors écran à droite et avancent vers la gauche.
	# S'ils dépassent le personnage (il les a sautés), ils font demi-tour
	# et le poursuivent par l'arrière jusqu'à ce qu'il les tue.
	obstacle_spawn_timer -= delta
	if obstacle_spawn_timer <= 0.0:
		var spawn_x := camera.global_position.x + 760.0
		spawn_x = _move_obstacle_out_of_hole(spawn_x)
		_spawn_obstacle(spawn_x)
		var progress_for_obstacles := (human.position.x - 470.0) / (FINISH_X - 470.0)
		obstacle_spawn_timer = 4.5 if progress_for_obstacles >= 0.70 else 6.0

	var progress_now := (human.position.x - 470.0) / (FINISH_X - 470.0)
	var fast_part := progress_now >= 0.70
	var current_obstacle_speed := OBSTACLE_FINAL_SPEED if fast_part else OBSTACLE_SPEED
	var current_chase_speed := OBSTACLE_CHASE_FINAL_SPEED if fast_part else OBSTACLE_CHASE_SPEED
	var screen_left := camera.global_position.x - 650.0
	var screen_right := camera.global_position.x + 650.0
	var danger_behind := false

	for obstacle in obstacles.duplicate():
		if not is_instance_valid(obstacle):
			obstacles.erase(obstacle)
			continue

		var mode: String = obstacle.get_meta("mode", "approach")

		# Le personnage l'a saute : l'obstacle ne revient pas tout de suite.
		if mode == "approach" and obstacle.position.x < human.position.x - 30.0:
			_make_obstacle_chase(obstacle)
			mode = "retreat"

		var gap_x: float = human.position.x - obstacle.position.x
		match mode:
			"approach":
				if obstacle.position.x <= screen_right and obstacle.position.x >= screen_left:
					obstacle.position.x -= current_obstacle_speed * delta
			"retreat":
				# Il s'eloigne derriere le joueur jusqu'a la distance voulue.
				obstacle.position.x -= float(obstacle.get_meta("back_speed", 185.0)) * delta
				obstacle.scale.x = 1.0
				if gap_x >= float(obstacle.get_meta("gap", OBSTACLE_RETURN_GAP)):
					if obstacle.get_meta("attack", false):
						obstacle.set_meta("mode", "telegraph")
						obstacle.set_meta("timer", OBSTACLE_TELEGRAPH_TIME)
					else:
						obstacle.set_meta("mode", "return")
			"telegraph":
				# Il s'arrete et clignote : signal avant le saut.
				obstacle.scale.x = -1.0
				var t_left: float = float(obstacle.get_meta("timer", 0.0)) - delta
				obstacle.set_meta("timer", t_left)
				_blink_obstacle(obstacle, t_left)
				if t_left <= 0.0:
					_blink_obstacle(obstacle, 0.0, true)
					var lead := 80.0 if Input.is_action_pressed("ui_right") else 0.0
					obstacle.set_meta("leap_from", obstacle.position.x)
					obstacle.set_meta("leap_to", human.position.x + lead)
					obstacle.set_meta("leap_t", 0.0)
					obstacle.set_meta("mode", "leap")
			"leap":
				# Saut en arc vers la position du joueur. Il peut esquiver ou taper.
				var lt: float = minf(float(obstacle.get_meta("leap_t", 0.0)) + delta / OBSTACLE_LEAP_TIME, 1.0)
				obstacle.set_meta("leap_t", lt)
				obstacle.position.x = lerpf(float(obstacle.get_meta("leap_from")), float(obstacle.get_meta("leap_to")), lt)
				obstacle.set_meta("lift", 4.0 * OBSTACLE_LEAP_HEIGHT * lt * (1.0 - lt))
				if lt >= 1.0:
					obstacle.set_meta("lift", 0.0)
					obstacle.set_meta("mode", "return")
			"return":
				var direction := signf(gap_x)
				if absf(gap_x) > 4.0:
					obstacle.position.x += direction * current_chase_speed * delta
				obstacle.scale.x = -1.0 if direction > 0.0 else 1.0

		var is_chasing: bool = mode != "approach"
		if is_chasing and gap_x > 0.0 and gap_x < 1400.0:
			danger_behind = true

		# Il suit le relief et saute par-dessus les trous.
		var ground_pos := _ground_y_at(obstacle.position.x) - 25.0
		var mode_now: String = obstacle.get_meta("mode", "approach")
		if mode_now == "leap":
			ground_pos -= float(obstacle.get_meta("lift", 0.0))
		elif _is_over_hole(obstacle.position.x):
			ground_pos -= 45.0
		obstacle.position.y = ground_pos

		if absf(obstacle.position.x - human.position.x) < OBSTACLE_COLLISION_DISTANCE and absf(obstacle.position.y - (human.position.y - 25.0)) < 65.0:
			lives -= 1
			_refresh_lives_ui()
			obstacles.erase(obstacle)
			obstacle.queue_free()
			if lives <= 0:
				_end_game("Tu n'as plus de vie !")
				return
			continue

		if not is_chasing and obstacle.position.x < screen_left - 100.0:
			obstacles.erase(obstacle)
			obstacle.queue_free()

	if is_instance_valid(warning_label):
		warning_label.visible = danger_behind


func _make_obstacle_chase(obstacle: Node2D) -> void:
	# Mode furieux : noir. Il prend d'abord de la distance (retreat),
	# puis revient en courant ou saute sur le joueur (attaque, au hasard).
	obstacle.set_meta("chase", true)
	obstacle.set_meta("mode", "retreat")
	obstacle.set_meta("gap", OBSTACLE_RETURN_GAP + randf_range(-OBSTACLE_GAP_RANDOM, OBSTACLE_GAP_RANDOM))
	obstacle.set_meta("attack", randf() < OBSTACLE_ATTACK_CHANCE)
	# Au hasard : recule vite, ou continue tout droit a vitesse normale.
	obstacle.set_meta("back_speed", OBSTACLE_CHASE_SPEED * 0.9 if randf() < 0.5 else OBSTACLE_SPEED)
	var shape := obstacle.get_node_or_null("Shape") as Polygon2D
	if shape:
		shape.color = Color(0.0, 0.0, 0.0)
	var outline := obstacle.get_node_or_null("Outline") as Line2D
	if outline:
		outline.default_color = Color(0.65, 0.65, 0.65)
		outline.width = 4.0


func _blink_obstacle(obstacle: Node2D, time_left: float, reset := false) -> void:
	# Clignote noir / blanc (signal avant l'attaque).
	var shape := obstacle.get_node_or_null("Shape") as Polygon2D
	if shape == null:
		return
	if reset:
		shape.color = Color(0.0, 0.0, 0.0)
		return
	shape.color = Color.WHITE if int(time_left * 10.0) % 2 == 0 else Color.BLACK


func _catch_bull() -> void:
	finish_reached = true
	chasing = false
	bull.visible = true
	_end_game("Bravo ! Tu as attrapé le boeuf !")
	dialogue_label.text = "Bravo ! Tu as attrapé le boeuf !"
	# Enregistre la victoire : ça ouvre le défilé du dahalo.
	GameState.enregistrer_minijeu("boeuf", true, lives * 100)
	# Attend 2 secondes, puis retour sur la carte, à côté du zébu.
	await get_tree().create_timer(2.0).timeout
	GameState.point_arrivee = "DepuisMarche"
	Transition.aller_vers("res://scenes/carte.tscn")


func _place_bull_on_ground() -> void:
	# Le boeuf suit le relief et saute par-dessus les trous.
	var bull_y := _ground_y_at(bull.position.x)
	if _is_over_hole(bull.position.x):
		bull_y -= 60.0
	bull.position.y = bull_y


func _is_over_hole(x: float) -> bool:
	for gap in HOLES:
		if x >= gap.x and x <= gap.y:
			return true
	return false


func _move_obstacle_out_of_hole(x: float) -> float:
	var safe_x := x
	for gap in HOLES:
		if safe_x >= gap.x - 100.0 and safe_x <= gap.y + 100.0:
			safe_x = gap.y + 150.0
	return safe_x


func _spawn_obstacle(spawn_x: float) -> void:
	var triangle := Node2D.new()
	triangle.name = "ObstacleTriangle"
	triangle.position = Vector2(spawn_x, _ground_y_at(spawn_x) - 25.0)
	add_child(triangle)

	var shape := Polygon2D.new()
	shape.polygon = PackedVector2Array([
		Vector2(-28, 0), Vector2(20, -20), Vector2(20, 20)
	])
	shape.name = "Shape"
	shape.color = Color(0.18, 0.18, 0.18)
	triangle.add_child(shape)

	var outline := Line2D.new()
	outline.points = PackedVector2Array([
		Vector2(-28, 0), Vector2(20, -20),
		Vector2(20, 20), Vector2(-28, 0)
	])
	outline.name = "Outline"
	outline.width = 3.0
	outline.default_color = Color.BLACK
	triangle.add_child(outline)
	triangle.set_meta("chase", false)
	triangle.set_meta("mode", "approach")
	obstacles.append(triangle)


func _attack_obstacle() -> void:
	# L'espace déclenche une attaque devant le personnage.
	attack_timer = 0.25
	# Avec le Mpanjaka be ny tany pris sur la carte : 1 coup suffit. Sinon : 2.
	var coups_necessaires := 1 if GameState.a_objet("mpanjaka_be_ny_tany") else 2
	for obstacle in obstacles.duplicate():
		if not is_instance_valid(obstacle):
			obstacles.erase(obstacle)
			continue
		var distance_x: float = (obstacle.position.x - human.position.x) * float(facing_direction)
		var distance_y: float = absf(obstacle.position.y - (human.position.y - 25.0))
		if distance_x >= -10.0 and distance_x <= 125.0 and distance_y <= 75.0:
			var coups: int = obstacle.get_meta("coups", 0) + 1
			obstacle.set_meta("coups", coups)
			if coups >= coups_necessaires:
				obstacles.erase(obstacle)
				obstacle.queue_free()
			else:
				# Touché mais pas mort : il devient gris clair et recule un peu.
				var shape := obstacle.get_node_or_null("Shape") as Polygon2D
				if shape:
					shape.color = Color(0.7, 0.7, 0.7)
				obstacle.position.x += 60.0 * facing_direction

func _human_body_has_ground_support() -> bool:
	# Le personnage fait 26 unités de large : ses pieds peuvent toucher
	# le bord de la plateforme même si son centre dépasse légèrement.
	var body_left := human.position.x - 13.0
	var body_right := human.position.x + 13.0
	for gap in HOLES:
		if human.position.x >= gap.x and human.position.x <= gap.y:
			return body_left <= gap.x or body_right >= gap.y
	return true


func _update_jump(height: float, velocity: float, delta: float) -> float:
	if height <= 0.0 and velocity <= 0.0:
		return 0.0
	var next_height := height + velocity * delta
	if next_height <= 0.0:
		return 0.0
	return next_height

func _end_game(message: String) -> void:
	game_over = true
	if is_instance_valid(warning_label):
		warning_label.visible = false
	if is_instance_valid(catch_label):
		catch_label.visible = false
	chasing = false
	dialogue_panel.visible = true
	speech_tail.visible = false
	speech_tail_outline.visible = false
	dialogue_label.text = message + "\nAppuie sur ESPACE pour recommencer."
	dialogue_label.visible_characters = -1
	hint_label.text = ""

func _ground_y_at(x: float) -> float:
	if x <= GROUND_PROFILE[0].x:
		return GROUND_PROFILE[0].y
	for i in range(GROUND_PROFILE.size() - 1):
		var a: Vector2 = GROUND_PROFILE[i]
		var b: Vector2 = GROUND_PROFILE[i + 1]
		if x <= b.x:
			var t := (x - a.x) / maxf(b.x - a.x, 1.0)
			return lerpf(a.y, b.y, clampf(t, 0.0, 1.0))
	return GROUND_PROFILE[GROUND_PROFILE.size() - 1].y

func _draw() -> void:
	# Le fond (ciel, montagnes, sapins) est dessiné par les couches de parallaxe.

	# Plateformes en relief : pentes, bosses et descentes. Les trous restent vides.
	_draw_platform(0.0, FINISH_X)
	# Ligne d'arrivée dessinée au premier plan.
	draw_line(Vector2(FINISH_X, 120), Vector2(FINISH_X, 650), Color.BLACK, 8.0)
	draw_string(ThemeDB.fallback_font, Vector2(FINISH_X - 65, 105), "ARRIVEE", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.BLACK)
	if attack_timer > 0.0 and is_instance_valid(human):
		var attack_start := human.position + Vector2(16.0 * facing_direction, -35.0)
		var attack_end := attack_start + Vector2(75.0 * facing_direction, 0.0)
		draw_line(attack_start, attack_end, Color.BLACK, 6.0)
		draw_arc(attack_end, 18.0, -1.2, 1.2, 12, Color.BLACK, 3.0)

func _draw_platform(from_x: float, to_x: float) -> void:
	if to_x <= from_x:
		return
	var surface := PackedVector2Array()
	var x := from_x
	while x < to_x:
		surface.append(Vector2(x, _ground_y_at(x)))
		x += 35.0
	surface.append(Vector2(to_x, _ground_y_at(to_x)))
	var polygon := surface.duplicate()
	polygon.append(Vector2(to_x, 850))
	polygon.append(Vector2(from_x, 850))
	draw_colored_polygon(polygon, Color(0.25, 0.25, 0.25))
	draw_polyline(surface, Color.BLACK, 5.0, true)
	
func _dessiner_epines(calque: Node2D) -> void:
	for gap in HOLES:
		var gauche := Vector2(gap.x, _ground_y_at(gap.x))
		var droite := Vector2(gap.y, _ground_y_at(gap.y))
		var points := PackedVector2Array([
			gauche + Vector2(0, -SPIKE_HEIGHT), droite + Vector2(0, -SPIKE_HEIGHT),
			droite + Vector2(0, 8), gauche + Vector2(0, 8)
		])
		var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		calque.draw_colored_polygon(points, Color.WHITE, uvs, EPINES_TEXTURE)
		
func _toucher_epines() -> void:
	lives -= 1
	_refresh_lives_ui()
	if lives <= 0:
		_end_game("Tu n'as plus de vie !")
		return
	# On recule juste avant les épines pour ne pas reperdre une vie.
	for gap in HOLES:
		if human.position.x >= gap.x and human.position.x <= gap.y:
			human.position.x = gap.x - 40.0 if facing_direction > 0.0 else gap.y + 40.0
	human.position.y = _ground_y_at(human.position.x)
	human_jump_height = 0.0
	human_jump_velocity = 0.0
	spike_stun = 1.5
