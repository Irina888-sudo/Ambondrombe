extends Minijeu
## Défi du monstre : survivre aux attaques en esquivant avec ESPACE.
## Images facultatives à ajouter dans assets/minijeu_monstre/ :
## head.png, main-gauche.png et main-droite.png.

const DUREE_PARTIE := 30.0
const DELAI_ATTAQUE_MIN := 2.0
const DELAI_ATTAQUE_MAX := 3.5
const FENETRE_ESQUIVE := 0.75
const VIES_DEPART := 3

var temps_restant := DUREE_PARTIE
var vies := VIES_DEPART
var score := 0
var attente_attaque := 1.8
var attaque_en_cours := false
var temps_attaque := 0.0
var esquive_faite := false
var invulnerable := 0.0
var termine_partie := false
var head: Sprite2D
var main_gauche: Sprite2D
var main_droite: Sprite2D
var hud: Label
var instruction: Label
var message: Label

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("171326"))
	_creer_visuels()
	_creer_interface()
	_maj_hud()

func _process(delta: float) -> void:
	if termine_partie:
		return
	temps_restant = maxf(0.0, temps_restant - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	if attaque_en_cours:
		temps_attaque += delta
		_animer_attaque()
		if not esquive_faite and temps_attaque >= FENETRE_ESQUIVE:
			_subir_attaque()
		if temps_attaque >= 1.25:
			_fin_attaque()
	else:
		attente_attaque -= delta
		if attente_attaque <= 0.0:
			_commencer_attaque()
		if head:
			head.scale = Vector2(1.0, 1.0 + 0.025 * sin(Time.get_ticks_msec() / 260.0))
	if temps_restant <= 0.0:
		_fin_partie(vies > 0)
	_maj_hud()

func _unhandled_input(event: InputEvent) -> void:
	if termine_partie or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_SPACE:
		if attaque_en_cours and not esquive_faite and temps_attaque <= FENETRE_ESQUIVE:
			esquive_faite = true
			score += 1
			message.text = "ESQUIVE RÉUSSIE !"
			message.add_theme_color_override("font_color", Color("83e6a2"))
			main_gauche.position.x = 125
			main_droite.position.x = 1155
		elif not attaque_en_cours:
			message.text = "Attends le bon moment !"
			message.add_theme_color_override("font_color", Color("ffd166"))
		get_viewport().set_input_as_handled()

func _creer_visuels() -> void:
	# Fond et décor simples, même si les trois PNG ne sont pas encore fournis.
	var fond := ColorRect.new()
	fond.color = Color("24203b")
	fond.position = Vector2(0, 0)
	fond.size = Vector2(1280, 720)
	fond.z_index = -10
	add_child(fond)
	var halo := Polygon2D.new()
	halo.color = Color("51416f")
	halo.polygon = PackedVector2Array([Vector2(350, 0), Vector2(930, 0), Vector2(1080, 720), Vector2(200, 720)])
	halo.z_index = -9
	add_child(halo)
	head = _sprite("head.png", Vector2(640, 280), Vector2(1.0, 1.0), 2)
	main_gauche = _sprite("main-gauche.png", Vector2(250, 470), Vector2(0.8, 0.8), 3)
	main_droite = _sprite("main-droite.png", Vector2(1030, 470), Vector2(0.8, 0.8), 3)

func _sprite(nom: String, pos: Vector2, taille: Vector2, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.position = pos
	sprite.scale = taille
	sprite.z_index = z
	var chemin := "res://assets/minijeu_monstre/" + nom
	if ResourceLoader.exists(chemin):
		sprite.texture = load(chemin)
	add_child(sprite)
	return sprite

func _creer_interface() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 5
	add_child(couche)
	hud = Label.new()
	hud.position = Vector2(28, 22)
	hud.add_theme_font_size_override("font_size", 28)
	hud.add_theme_color_override("font_color", Color.WHITE)
	couche.add_child(hud)
	instruction = Label.new()
	instruction.text = "SURVIS 30 SECONDES  •  ESPACE pour esquiver au dernier moment"
	instruction.position = Vector2(0, 625)
	instruction.size = Vector2(1280, 50)
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 23)
	instruction.add_theme_color_override("font_color", Color("f5e9ff"))
	couche.add_child(instruction)
	message = Label.new()
	message.position = Vector2(0, 545)
	message.size = Vector2(1280, 55)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 34)
	message.add_theme_color_override("font_color", Color("ffd166"))
	couche.add_child(message)

func _commencer_attaque() -> void:
	attaque_en_cours = true
	temps_attaque = 0.0
	esquive_faite = false
	message.text = "IL VA MORDRE… PRÉPARE-TOI !"
	message.add_theme_color_override("font_color", Color("ff7777"))

func _animer_attaque() -> void:
	var progression := clampf(temps_attaque / 1.25, 0.0, 1.0)
	var rapprochement := sin(progression * PI)
	main_gauche.position.x = lerpf(250.0, 455.0, rapprochement)
	main_droite.position.x = lerpf(1030.0, 825.0, rapprochement)
	if head:
		head.scale = Vector2(1.0 + 0.06 * rapprochement, 1.0 - 0.08 * rapprochement)

func _subir_attaque() -> void:
	if invulnerable > 0.0:
		return
	vies -= 1
	invulnerable = 0.8
	message.text = "AÏE ! TU T'ES FAIT ATTRAPER !"
	message.add_theme_color_override("font_color", Color("ff5555"))
	if vies <= 0:
		_fin_partie(false)

func _fin_attaque() -> void:
	attaque_en_cours = false
	attente_attaque = randf_range(DELAI_ATTAQUE_MIN, DELAI_ATTAQUE_MAX)
	main_gauche.position.x = 250
	main_droite.position.x = 1030
	if head:
		head.scale = Vector2.ONE
	if esquive_faite:
		message.text = "BIEN JOUÉ !"
	elif vies > 0:
		message.text = "Reste concentré…"

func _maj_hud() -> void:
	if is_instance_valid(hud):
		hud.text = "Temps : %02d s     Vies : %s     Esquives : %d" % [ceili(temps_restant), "♥".repeat(vies), score]

func _fin_partie(reussi: bool) -> void:
	if termine_partie:
		return
	termine_partie = true
	terminer(reussi, score)
