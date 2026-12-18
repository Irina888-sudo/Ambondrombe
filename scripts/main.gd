extends Node2D

# Dialogue cinematographique, puis poursuite horizontale.
# Palette : violet et magenta (décor), jaune (important), rouge (danger), blanc (interface).

const DIALOGUE_LINES: Array[String] = [
	"Era : Tena tsy vitako irery
			Matahotra aho sy very",
	"Omby : Mooooon Mooon !",
	"Era : Henjehana ilay omby dia taingenana
		    Tsy vita tongotra ity sao vebenana"
]

const CAMERA_DIALOGUE_ZOOM := Vector2(3.4, 3.4)
const EPINES_NOMBRE := 7
const SPIKE_HEIGHT := 135.0
# Texture du sol : taille d'une répétition à l'écran, et hauteur du bord peint.
const SOL_TAILLE := Vector2(640, 320)
const SOL_BORD := 30.0
const SOL_COULEUR := Color("290c22")
const COULEUR_TEXTE := Color("2a0c26")
const COEUR_PLEIN := preload("res://assets/coeur_plein.png")
const COEUR_VIDE := preload("res://assets/coeur_vide.png")
const EPEE := "Mpanjaka be ny tany"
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
var _camera_tween: Tween
var _restauration_camera := false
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
var bouton_sortie = null
var victoire := false   # vrai après avoir attrapé le boeuf : on ignore les touches
var human_jump_height := 0.0
var human_jump_velocity := 0.0
var bull_jump_height := 0.0
var bull_jump_velocity := 0.0
var human_hole_index := 0
var bull_hole_index := 0
var hint_game_over := ""
var lives := START_LIVES
var lives_label: HBoxContainer   # les coeurs
var textures_sol: Array[Texture2D] = []
var textures_epines: Array[Texture2D] = []
var calque_sol: Node2D
var calque_epines: Node2D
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
const ESPRIT_ECHELLE := 0.072   # ~85 px de haut
var frames_esprit: SpriteFrames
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
	_build_bouton_sortie()
	lives_label.visible = false
	timer_label.visible = false
	_show_line(0)
	call_deferred("_restaurer_sauvegarde_si_necessaire")

## Bouton « Quitter » en bas à gauche : clic ou touche E, retour direct à la carte.
## (Espace et Entrée servent déjà au jeu : attaquer, continuer, recommencer.)
func _build_bouton_sortie() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 15
	add_child(couche)
	bouton_sortie = preload("res://scripts/bouton_action.gd").new()
	bouton_sortie.texte = "Hiala"
	bouton_sortie.afficher_touche = false
	bouton_sortie.touches = [KEY_E]
	bouton_sortie.position = Vector2(66, 650)
	bouton_sortie.clique.connect(_quitter)
	couche.add_child(bouton_sortie)
	bouton_sortie.montrer(true)

func _quitter() -> void:
	if victoire or Transition.occupe or has_node("PopupSauvegarde"):
		return
	var popup := preload("res://scripts/popup_sauvegarde.gd").new()
	popup.name = "PopupSauvegarde"
	add_child(popup)
	popup.choix.connect(_confirmer_quitter)

func _confirmer_quitter(enregistrer: bool) -> void:
	if Transition.occupe:
		return
	if enregistrer:
		var scene := get_tree().current_scene
		var chemin := scene.scene_file_path if scene != null else "res://scenes/main.tscn"
		if not GameState.sauvegarder(chemin, _capturer_etat()):
			push_error("La sauvegarde n'a pas pu être créée.")
			return
	else:
		GameState.supprimer_sauvegarde()
	Transition.aller_vers("res://scenes/Prologue.tscn")

func _capturer_etat() -> Dictionary:
	var obstacles_sauves: Array = []
	for obstacle in obstacles:
		if not is_instance_valid(obstacle):
			continue
		var sprite: AnimatedSprite2D = obstacle.get_node_or_null("Sprite")
		var metas := {}
		for cle in ["mode", "gap", "attack", "back_speed", "timer", "leap_from", "leap_to", "leap_t", "lift", "coups"]:
			if obstacle.has_meta(cle):
				metas[cle] = obstacle.get_meta(cle)
		obstacles_sauves.append({
			"position": obstacle.position,
			"scale": obstacle.scale,
			"modulate": obstacle.modulate,
			"metas": metas,
			"animation": str(sprite.animation) if sprite != null else "ghost",
			"frame": sprite.frame if sprite != null else 0,
			"speed_scale": sprite.speed_scale if sprite != null else 1.0
		})
	return {
		"line_index": line_index, "typing": typing, "type_timer": type_timer,
		"visible_characters": visible_characters, "full_text": full_text,
		"chasing": chasing, "game_over": game_over, "victoire": victoire,
		"human_position": human.position, "bull_position": bull.position,
		"human_jump_height": human_jump_height, "human_jump_velocity": human_jump_velocity,
		"bull_jump_height": bull_jump_height, "bull_jump_velocity": bull_jump_velocity,
		"human_hole_index": human_hole_index, "bull_hole_index": bull_hole_index,
		"hint_game_over": hint_game_over, "lives": lives,
		"obstacle_spawn_timer": obstacle_spawn_timer, "next_obstacle_page": next_obstacle_page,
		"facing_direction": facing_direction, "attack_timer": attack_timer,
		"bull_70_triggered": bull_70_triggered, "bull_70_timer": bull_70_timer,
		"bull_second_run": bull_second_run, "finish_reached": finish_reached,
		"chase_elapsed": chase_elapsed, "spike_stun": spike_stun,
		"bull_catchable": bull_catchable,
		"camera_position": camera.global_position, "camera_zoom": camera.zoom,
		"dialogue_visible": dialogue_panel.visible,
		"dialogue_label_text": dialogue_label.text,
		"hint_label_text": hint_label.text,
		"obstacles": obstacles_sauves
	}

func _restaurer_sauvegarde_si_necessaire() -> void:
	if GameState.etat_scene_a_restaurer.is_empty():
		return
	# Empêche le tween du dialogue initial de modifier la caméra restaurée.
	_restauration_camera = true
	_arreter_tween_camera()
	var s: Dictionary = GameState.consommer_etat_scene()
	line_index = int(s.get("line_index", 0))
	typing = bool(s.get("typing", false))
	type_timer = float(s.get("type_timer", 0.0))
	visible_characters = int(s.get("visible_characters", 0))
	full_text = str(s.get("full_text", ""))
	chasing = bool(s.get("chasing", false))
	game_over = bool(s.get("game_over", false))
	victoire = bool(s.get("victoire", false))
	human.position = s.get("human_position", human.position)
	bull.position = s.get("bull_position", bull.position)
	human_jump_height = float(s.get("human_jump_height", 0.0))
	human_jump_velocity = float(s.get("human_jump_velocity", 0.0))
	bull_jump_height = float(s.get("bull_jump_height", 0.0))
	bull_jump_velocity = float(s.get("bull_jump_velocity", 0.0))
	human_hole_index = int(s.get("human_hole_index", 0))
	bull_hole_index = int(s.get("bull_hole_index", 0))
	hint_game_over = str(s.get("hint_game_over", ""))
	lives = int(s.get("lives", START_LIVES))
	obstacle_spawn_timer = float(s.get("obstacle_spawn_timer", 4.0))
	next_obstacle_page = int(s.get("next_obstacle_page", 0))
	facing_direction = float(s.get("facing_direction", 1.0))
	attack_timer = float(s.get("attack_timer", 0.0))
	bull_70_triggered = bool(s.get("bull_70_triggered", false))
	bull_70_timer = float(s.get("bull_70_timer", 0.0))
	bull_second_run = bool(s.get("bull_second_run", false))
	finish_reached = bool(s.get("finish_reached", false))
	chase_elapsed = float(s.get("chase_elapsed", 0.0))
	spike_stun = float(s.get("spike_stun", 0.0))
	bull_catchable = bool(s.get("bull_catchable", false))
	camera.global_position = s.get("camera_position", camera.global_position)
	camera.zoom = s.get("camera_zoom", camera.zoom)
	if not chasing and not game_over:
		_show_line(clampi(line_index, 0, DIALOGUE_LINES.size() - 1))
		typing = bool(s.get("typing", false))
		type_timer = float(s.get("type_timer", 0.0))
		visible_characters = int(s.get("visible_characters", full_text.length()))
		full_text = str(s.get("full_text", full_text))
		dialogue_label.text = full_text
		dialogue_label.visible_characters = visible_characters
		dialogue_panel.visible = bool(s.get("dialogue_visible", true))
	else:
		dialogue_panel.visible = bool(s.get("dialogue_visible", not chasing))
		speech_tail.visible = false if chasing else speech_tail.visible
		speech_tail_outline.visible = false if chasing else speech_tail_outline.visible
		dialogue_label.text = str(s.get("dialogue_label_text", full_text))
		dialogue_label.visible_characters = -1
	hint_label.text = str(s.get("hint_label_text", "ESPACE / ENTRÉE : continuer"))
	lives_label.visible = chasing
	timer_label.visible = chasing
	_refresh_lives_ui()
	timer_label.text = "TEMPS : %d" % max(0, int(CHASE_DURATION - chase_elapsed))
	human.set("visual_jump_height", human_jump_height)
	bull.set("visual_jump_height", bull_jump_height)
	human.set("facing", facing_direction)
	human.set("moving", false)
	for obstacle in obstacles:
		if is_instance_valid(obstacle):
			obstacle.queue_free()
	obstacles.clear()
	for data in s.get("obstacles", []):
		_spawn_obstacle(data.get("position", Vector2.ZERO).x)
		var obstacle: Node2D = obstacles.back()
		obstacle.position = data.get("position", obstacle.position)
		obstacle.scale = data.get("scale", Vector2.ONE)
		obstacle.modulate = data.get("modulate", Color.WHITE)
		for cle in data.get("metas", {}):
			obstacle.set_meta(cle, data.metas[cle])
		var sprite: AnimatedSprite2D = obstacle.get_node("Sprite")
		var anim := str(data.get("animation", "ghost"))
		if sprite.sprite_frames.has_animation(anim):
			sprite.play(anim)
		sprite.frame = int(data.get("frame", 0))
		sprite.speed_scale = float(data.get("speed_scale", 1.0))
	# Réapplique la caméra après toute reconstruction de l’interface/dialogue.
	camera.global_position = s.get("camera_position", camera.global_position)
	camera.zoom = s.get("camera_zoom", camera.zoom)
	_restauration_camera = false
	$SonEspritApparition.stop()
	$SonCourse.stop()

func _process(delta: float) -> void:
	calque_sol.queue_redraw()
	calque_epines.queue_redraw()
	if typing:
		type_timer += delta
		if type_timer >= 0.035:
			type_timer = 0.0
			visible_characters += 1
			dialogue_label.visible_characters = visible_characters
			if visible_characters >= full_text.length():
				typing = false
				hint_label.text = "ESPACE / ENTRÉE : hanohy"

	if chasing and not game_over:
		_update_chase(delta)
		if is_instance_valid(human):
			var target := human.global_position + Vector2(300, -95)
			camera.global_position = camera.global_position.lerp(target, min(delta * 5.0, 1.0))

func _unhandled_input(event: InputEvent) -> void:
	if victoire:
		return   # on attend le retour automatique à la carte
	if dialogue_panel.visible and not game_over and event.is_action_pressed("ui_accept"):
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
	elif game_over and not finish_reached and event.is_action_pressed("ui_accept"):
		get_tree().reload_current_scene()

func _build_world() -> void:
	for i in [1, 2]:
		textures_sol.append(load("res://assets/sol/sol%04d.png" % i))
	for i in range(1, EPINES_NOMBRE + 1):
		textures_epines.append(load("res://assets/epines/epines%04d.png" % i))
	calque_sol = Node2D.new()
	calque_sol.name = "CalqueSol"
	calque_sol.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	add_child(calque_sol)
	calque_sol.draw.connect(_dessiner_sol)

	# Ligne d'arrivée animée.
	var arrivee_frames := Sprites.nouvelles_frames()
	Sprites.ajouter(arrivee_frames, "arrivee", "finish_line", 8.0)
	var arrivee := Sprites.creer(arrivee_frames, 0.36, 600.0, Vector2(300, 975))
	arrivee.position = Vector2(FINISH_X, _ground_y_at(FINISH_X) + 6.0)
	arrivee.play("arrivee")
	add_child(arrivee)

	human = Node2D.new()
	human.name = "PersonnageHumain"
	human.position = Vector2(470, GROUND_Y)
	human.set_script(_actor_script())
	human.set("actor_kind", "human")
	add_child(human)

	bull = Node2D.new()
	bull.name = "Boeuf"
	bull.position = Vector2(790, _ground_y_at(790.0))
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
	calque_epines = Node2D.new()
	calque_epines.name = "CalqueEpines"
	calque_epines.z_index = -1   # derrière le bord peint du sol
	add_child(calque_epines)
	calque_epines.draw.connect(_dessiner_epines)

func _build_parallax() -> void:
	# Fond clair par défaut (si une image manque, la couche reste vide).
	RenderingServer.set_default_clear_color(Color("b98aa8"))
	# Couches : [type, fichier PNG dans assets/, vitesse, z, graine, taille].
	# 7e valeur facultative : brume (0 = couleur du PNG, 1 = couleur du ciel), pour éloigner une couche.
	# vitesse : 0 = fixe, petit = loin et lent, 1 = comme le sol, > 1 = devant (plus vite).
	var layers := [
		["sky", "ciel.png", 0.0, -20, 1, 1.0],
		["clouds", "nuage.png", 0.06, -19, 2, 1.1],
		["mountains", "montagne.png", 0.15, -18, 3, 1.35, 0.55],
		["mountains", "montagne.png", 0.30, -17, 4, 0.9, 0.2],
		["firs", "groupe_sapin.png", 0.55, -16, 5, 0.9, 0.35],
		["firs", "groupe_sapin.png", 0.80, -15, 6, 1.2],
		["foreground", "herbe_premier_plan.png", 1.55, 8, 7, 1.3]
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
		if data[0] != "sky":
			var brume := ShaderMaterial.new()
			brume.shader = preload("res://scripts/brume.gdshader")
			brume.set_shader_parameter("force", data[6] if data.size() > 6 else 0.0)
			layer.material = brume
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
	speech_tail_outline.modulate.a = 0.0   # la boîte peinte n'a pas de contour
	dialogue_layer.add_child(speech_tail_outline)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.position = Vector2(250, 55)
	dialogue_panel.size = Vector2(780, 132)
	dialogue_panel.custom_minimum_size = Vector2(780, 132)
	dialogue_panel.z_index = 2
	dialogue_layer.add_child(dialogue_panel)

	var style := StyleBoxTexture.new()
	style.texture = load("res://assets/boite_dialogue.png")
	style.content_margin_left = 48
	style.content_margin_right = 48
	style.content_margin_top = 24
	style.content_margin_bottom = 26
	dialogue_panel.add_theme_stylebox_override("panel", style)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	dialogue_panel.add_child(column)

	dialogue_label = Label.new()
	dialogue_label.add_theme_font_override("font", preload("res://font/WaitingfortheSunrise.ttf"))
	dialogue_label.add_theme_color_override("font_color", COULEUR_TEXTE)
	dialogue_label.add_theme_font_size_override("font_size", 35)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(dialogue_label)

	hint_label = Label.new()
	hint_label.text = "ESPACE / ENTRÉE : continuer"
	hint_label.add_theme_color_override("font_color", Color("8a3a74"))
	hint_label.add_theme_font_size_override("font_size", 16)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(hint_label)

func _build_lives_ui() -> void:
	lives_label = HBoxContainer.new()
	lives_label.position = Vector2(26, 18)
	for i in START_LIVES:
		lives_label.add_child(_icone(COEUR_PLEIN, Vector2(46, 46)))
	if GameState.a_objet(EPEE):
		# L'épée est dans l'inventaire : un seul coup suffit.
		var epee := _icone(load("res://assets/epee/epee0001.png"), Vector2(60, 46))
		lives_label.add_child(epee)
	dialogue_layer.add_child(lives_label)

	timer_label = Label.new()
	timer_label.position = Vector2(1020, 22)
	timer_label.size = Vector2(230, 45)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_texte_blanc(timer_label)
	timer_label.add_theme_font_size_override("font_size", 30)
	timer_label.text = "FOTOANA : %d" % int(CHASE_DURATION)
	dialogue_layer.add_child(timer_label)

	warning_label = Label.new()
	warning_label.position = Vector2(28, 80)
	_texte_blanc(warning_label)
	warning_label.add_theme_font_size_override("font_size", 24)
	warning_label.text = "Miverina ny fanahy ratsy ! 
						  Mila mailo hamono izy atsy ho atsy !
						"
	warning_label.visible = false
	dialogue_layer.add_child(warning_label)

	catch_label = Label.new()
	catch_label.position = Vector2(380, 640)
	catch_label.size = Vector2(520, 45)
	catch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texte_blanc(catch_label)
	catch_label.add_theme_font_size_override("font_size", 30)
	catch_label.text = "ESPACE : Henjeho ilay omby !"
	catch_label.visible = false
	dialogue_layer.add_child(catch_label)

func _refresh_lives_ui() -> void:
	for i in START_LIVES:
		var coeur: TextureRect = lives_label.get_child(i)
		coeur.texture = COEUR_PLEIN if i < lives else COEUR_VIDE


func _icone(texture: Texture2D, taille: Vector2) -> TextureRect:
	var icone := TextureRect.new()
	icone.texture = texture
	icone.custom_minimum_size = taille
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icone


func _texte_blanc(label: Label) -> void:
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", COULEUR_TEXTE)
	label.add_theme_constant_override("outline_size", 8)


func _show_line(index: int) -> void:
	full_text = DIALOGUE_LINES[index]
	visible_characters = 0
	type_timer = 0.0
	typing = true
	dialogue_label.text = full_text
	dialogue_label.visible_characters = 0
	hint_label.text = "ESPACE / ENTRÉE : aseho ny soratra"
	var human_speaking := full_text.begins_with("Era")
	_focus_camera_on(human if human_speaking else bull)
	_update_speech_tail(human_speaking)
	if not human_speaking:
		# C'est le bœuf qui parle : il meugle.
		$MeuhDialogue.play()

func _arreter_tween_camera() -> void:
	if _camera_tween != null and _camera_tween.is_running():
		_camera_tween.kill()
	_camera_tween = null

func _focus_camera_on(speaker: Node2D) -> void:
	if _restauration_camera:
		return
	_arreter_tween_camera()
	_camera_tween = create_tween()
	_camera_tween.set_parallel(true)
	_camera_tween.tween_property(camera, "global_position", speaker.global_position + Vector2(0, -92), ZOOM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(camera, "zoom", CAMERA_DIALOGUE_ZOOM, ZOOM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _update_speech_tail(human_speaking: bool) -> void:
	pass
	
func _end_dialogue_and_start_chase() -> void:
	dialogue_panel.visible = false
	speech_tail.visible = false
	speech_tail_outline.visible = false
	chasing = true
	chase_elapsed = 0.0
	timer_label.visible = true
	timer_label.text = "FOTOANA : %d" % int(CHASE_DURATION)
	bull.position = Vector2(790.0, _ground_y_at(790.0))
	bull.visible = true
	bull_70_triggered = false
	bull_70_timer = 0.0
	bull_second_run = false
	lives_label.visible = true
	_refresh_lives_ui()
	_arreter_tween_camera()
	_camera_tween = create_tween()
	_camera_tween.tween_property(camera, "zoom", CAMERA_NORMAL_ZOOM, ZOOM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.parallel().tween_property(camera, "global_position", human.global_position + Vector2(300, -95), ZOOM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _update_chase(delta: float) -> void:
	# Pause après les épines : le joueur clignote, tout est figé.
	if spike_stun > 0.0:
		spike_stun -= delta
		human.set("moving", false)
		$SonCourse.stop()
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
	human.set("moving", move_direction != 0.0)
		# Bruit de course : il joue tant que le joueur avance, sauf en l'air.
	var court := move_direction != 0.0 and human_jump_height <= 0.0
	if court and not $SonCourse.playing:
		$SonCourse.play()
	elif not court and $SonCourse.playing:
		$SonCourse.stop()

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
			$MeuhLoin.play()
	elif bull_second_run:
		bull.position.x = move_toward(bull.position.x, bull_finish_position, BULL_FINAL_SPEED * delta)
	bull.set("moving", not bull_70_triggered or absf(bull.position.x - bull_finish_position) > 2.0)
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
	timer_label.text = "FOTOANA : %02d" % remaining_seconds

	human.position.y = _ground_y_at(human.position.x) - human_jump_height
	human.set("visual_jump_height", human_jump_height)
	human.queue_redraw()
	_update_obstacles(delta)
	if game_over:
		return

	if chase_elapsed >= CHASE_DURATION:
		_end_game("Lany ny fotoana!")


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
			$SonEspritMoquerie.play()
			obstacles.erase(obstacle)
			obstacle.queue_free()
			if lives <= 0:
				_end_game("Lany ny ainao !")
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
	# Furieux : plus grand et plus agité.
	var sprite: AnimatedSprite2D = obstacle.get_node("Sprite")
	sprite.scale *= 1.2
	sprite.speed_scale = 2.0


func _blink_obstacle(obstacle: Node2D, time_left: float, reset := false) -> void:
	# Clignote noir / rouge (signal avant l'attaque).
	var sprite: AnimatedSprite2D = obstacle.get_node("Sprite")
	var rouge := not reset and int(time_left * 10.0) % 2 == 0
	var anim := "ghost_hit" if rouge else "ghost"
	if sprite.animation != anim:
		sprite.play(anim)


func _catch_bull() -> void:
	victoire = true
	$MeuhAttrape.play()
	finish_reached = true
	chasing = false
	bull.visible = true
	_end_game("Azonao ilay omby !")
	dialogue_label.text = "Arabaina, mandehana aza maka aina"
	# Enregistre la victoire : ça ouvre le défilé du dahalo.
	GameState.enregistrer_minijeu("boeuf", true, lives * 100)
	# Attend 2 secondes, puis retour sur la carte, à côté du zébu.
	await get_tree().create_timer(2.0).timeout
	GameState.point_arrivee = "DepuisZebu"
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
	var esprit := Node2D.new()
	esprit.name = "Fanahy ratsy"
	esprit.position = Vector2(spawn_x, _ground_y_at(spawn_x) - 25.0)
	add_child(esprit)

	var sprite := Sprites.creer(_frames_esprit(), ESPRIT_ECHELLE, 1024.0, Vector2(500, 1200))
	sprite.name = "Sprite"
	sprite.position.y = 18.0   # l'esprit flotte juste au-dessus du sol
	sprite.play("ghost")
	# Après un coup, il reprend son animation normale.
	sprite.animation_finished.connect(func(): sprite.play("ghost"))
	esprit.add_child(sprite)
	esprit.set_meta("chase", false)
	esprit.set_meta("mode", "approach")
	obstacles.append(esprit)
	$SonEspritApparition.play(0.1)


func _frames_esprit() -> SpriteFrames:
	if frames_esprit == null:
		frames_esprit = Sprites.nouvelles_frames()
		Sprites.ajouter(frames_esprit, "ghost", "ghost", 9.0, true)
		Sprites.ajouter(frames_esprit, "ghost_hit", "ghost_hit", 14.0, false)
	return frames_esprit


func _tuer_esprit(esprit: Node2D) -> void:
	# Il devient rouge, gonfle et disparaît.
	obstacles.erase(esprit)
	$SonEspritDetruit.play()
	var sprite: AnimatedSprite2D = esprit.get_node("Sprite")
	sprite.play("ghost_hit")
	var tween := create_tween().set_parallel(true)
	tween.tween_property(esprit, "modulate:a", 0.0, 0.35)
	tween.tween_property(esprit, "scale", esprit.scale * 1.4, 0.35)
	tween.chain().tween_callback(esprit.queue_free)


func _attack_obstacle() -> void:
	# L'espace déclenche une attaque devant le personnage.
	attack_timer = 0.25
	human.call("attaquer")
	# Avec le Mpanjaka be ny tany pris sur la carte : 1 coup suffit. Sinon : 2.
	var coups_necessaires := 1 if GameState.a_objet(EPEE) else 2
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
				_tuer_esprit(obstacle)
			else:
				# Touché mais pas mort : il rougit, pâlit et recule un peu.
				obstacle.get_node("Sprite").play("ghost_hit")
				obstacle.modulate.a = 0.65
				obstacle.position.x += 60.0 * facing_direction
				$SonEspritTouche.play()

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
	human.set("moving", false)
	$SonCourse.stop()
	if not victoire:
		# Défaite : la musique de poursuite s'arrête, les corbeaux arrivent.
		$boeuf.stop()
		$SonDefaite.play()
	dialogue_panel.visible = true
	speech_tail.visible = false
	speech_tail_outline.visible = false
	dialogue_label.text = message + "\nTsindrio \"ESPACE\" mba hamerenana."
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

## Sol peint (sol0001, sol0002) qui suit le relief, bande par bande.
func _dessiner_sol() -> void:
	var texture := textures_sol[int(Time.get_ticks_msec() / 250.0) % textures_sol.size()]
	var demi_ecran := 700.0 / camera.zoom.x
	var pas := 20.0
	var x := floorf((camera.global_position.x - demi_ecran) / pas) * pas
	var fin := camera.global_position.x + demi_ecran
	var blanc := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	while x < fin:
		var y1 := _ground_y_at(x) - SOL_BORD
		var y2 := _ground_y_at(x + pas) - SOL_BORD
		var u1 := x / SOL_TAILLE.x
		var u2 := (x + pas) / SOL_TAILLE.x
		var bas := Vector2(0, SOL_TAILLE.y - 2.0)
		calque_sol.draw_rect(Rect2(x, minf(y1, y2) + bas.y - 8.0, pas, 700.0), SOL_COULEUR)
		calque_sol.draw_polygon(
			PackedVector2Array([Vector2(x, y1), Vector2(x + pas, y2), Vector2(x + pas, y2) + bas, Vector2(x, y1) + bas]),
			blanc,
			PackedVector2Array([Vector2(u1, 0), Vector2(u2, 0), Vector2(u2, 0.99), Vector2(u1, 0.99)]),
			texture)
		x += pas


func _dessiner_epines() -> void:
	var image := int(Time.get_ticks_msec() / 110.0)
	for i in HOLES.size():
		var gap := HOLES[i]
		var gauche := Vector2(gap.x - 14.0, _ground_y_at(gap.x - 14.0))
		var droite := Vector2(gap.y + 14.0, _ground_y_at(gap.y + 14.0))
		var points := PackedVector2Array([
			gauche + Vector2(0, 14.0 - SPIKE_HEIGHT), droite + Vector2(0, 14.0 - SPIKE_HEIGHT),
			droite + Vector2(0, 14), gauche + Vector2(0, 14)
		])
		var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		calque_epines.draw_colored_polygon(points, Color.WHITE, uvs, textures_epines[(image + i * 2) % textures_epines.size()])


func _toucher_epines() -> void:
	lives -= 1
	_refresh_lives_ui()
	$SonEpines.play()
	if lives <= 0:
		_end_game("Lany ny ainao !")
		return
	# On recule juste avant les épines pour ne pas reperdre une vie.
	for gap in HOLES:
		if human.position.x >= gap.x and human.position.x <= gap.y:
			human.position.x = gap.x - 40.0 if facing_direction > 0.0 else gap.y + 40.0
	human.position.y = _ground_y_at(human.position.x)
	human_jump_height = 0.0
	human_jump_velocity = 0.0
	spike_stun = 1.5
