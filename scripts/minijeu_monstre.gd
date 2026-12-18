extends Minijeu
## Dahalo Géant : le monstre veut attraper le bœuf avec ses mains.
## - Le bœuf reste AU CENTRE. Pas d'esquive.
## - CLIC SOURIS dans le cercle jaune : tu frappes la main. 3 coups = victoire.
## - Pas de clic à temps : la main attrape le bœuf = -1 vie. 0 vie = on recommence.
##
## Images (dans assets/) : fond_skull.png, skull/, iddle_left/, iddle_right/, perso_zebu/
## Les animations prennent toutes les images du dossier, dans l'ordre.

const COUPS_VICTOIRE := 3
const VIES_DEPART := 3
const RAYON_MARQUE := 120.0    # taille de la marque rouge au sol
const SOL_Y := 655.0           # pieds du zébu
const CIBLE_Y := 500.0         # hauteur où la main atterrit (sur Rakoto)
const RAYON_CLIC := 110.0      # taille du cercle jaune : clique dedans pour frapper

# Durée de visée et d'étirement : de plus en plus rapide après chaque coup.
const DUREE_VISE := [0.9, 0.75, 0.6]
const DUREE_ETIRE := [1.1, 0.95, 0.8]   # plus grand = main plus lente

enum Etat { REPOS, VISE, ETIRE, RETRAIT }

var vies := VIES_DEPART
var coups := 0
var etat := Etat.REPOS
var t_etat := 0.0
var duree_retrait := 0.45
var attente := 1.5
var cote := 0                  # 0 = main gauche, 1 = main droite
var termine_partie := false

var boeuf: Node2D
var head: AnimatedSprite2D
var mains: Array[AnimatedSprite2D] = []
var repos: Array[Vector2] = [Vector2(250, 330), Vector2(1030, 330)]
var depart := Vector2.ZERO
var cible := Vector2.ZERO
var marque: Polygon2D
var anneau: Line2D
var hud: Label
var instruction: Label
var message: Label


func _ready() -> void:
	# Lancé depuis la carte, le lieu « Dahalo géant » a déjà tout réglé.
	# Lancé seul (F6, pour tester), on revient quand même sur la carte.
	if GameState.lieu_retour == "":
		GameState.minijeu_en_cours = "dahalo"
		GameState.lieu_retour = "res://scenes/carte.tscn"
		GameState.point_arrivee = "DepuisDahalo"
	RenderingServer.set_default_clear_color(Color("171326"))
	_creer_decor()
	_creer_monstre()
	_creer_boeuf()
	_creer_interface()
	_maj_hud()
	call_deferred("restaurer_sauvegarde_si_necessaire")


func _process(delta: float) -> void:
	if termine_partie:
		return
	match etat:
		Etat.REPOS:
			head.scale = Vector2.ONE * _echelle_tete * (1.0 + 0.02 * sin(Time.get_ticks_msec() / 260.0))
			attente -= delta
			if attente <= 0.0:
				_commencer_attaque()
		Etat.VISE:
			_etat_vise(delta)
		Etat.ETIRE:
			_etat_etire(delta)
		Etat.RETRAIT:
			_etat_retrait(delta)
	_maj_visuels()


func _unhandled_input(event: InputEvent) -> void:
	if termine_partie:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var main := mains[cote]
		# On peut frapper la main quand elle vise ou s'étire.
		if etat == Etat.VISE or etat == Etat.ETIRE:
			if _main_touchee(main, get_global_mouse_position()):
				_frapper()
			else:
				message.text = "Tsindrio ny boribory mavomavo!"
				_couleur_message(Color("ffd166"))


# ---------------------------------------------------------------- Attaque

func _commencer_attaque() -> void:
	cote = 1 - cote    # une main après l'autre
	etat = Etat.VISE
	t_etat = 0.0
	head.play("colere")
	message.text = "Mila mailo, sao vaokapoka"
	_couleur_message(Color("ff7777"))


func _etat_vise(delta: float) -> void:
	t_etat += delta
	var main := mains[cote]
	# La main tremble pendant qu'elle vise.
	main.position = repos[cote] + Vector2(randf_range(-4, 4), randf_range(-4, 4))
	if t_etat >= DUREE_VISE[coups]:
		# La main part vers le bœuf (au centre). Il faut cliquer dessus !
		cible = Vector2(boeuf.position.x, CIBLE_Y)
		depart = main.position
		marque.position = Vector2(cible.x, SOL_Y)
		marque.visible = true
		etat = Etat.ETIRE
		$SonElan.play()
		t_etat = 0.0
		message.text = "Tsindrio ny boribory MAVO, avereno intelo amin'izay izy LAVO!"
		_couleur_message(Color("ffd166"))


func _etat_etire(delta: float) -> void:
	t_etat += delta
	var duree: float = DUREE_ETIRE[coups]
	var p := clampf(t_etat / duree, 0.0, 1.0)
	var main := mains[cote]
	main.position = depart.lerp(cible, p * p)    # accélère vers la fin
	if p >= 1.0:
		marque.visible = false
		# Arrivée ici = pas de clic à temps : le bœuf est attrapé.
		_perdre_vie()
		if not termine_partie:
			_commencer_retrait(0.45)


func _etat_retrait(delta: float) -> void:
	t_etat += delta
	var p := clampf(t_etat / duree_retrait, 0.0, 1.0)
	mains[cote].position = depart.lerp(repos[cote], p)
	if p >= 1.0:
		etat = Etat.REPOS
		head.play("repos")
		attente = randf_range(0.7, 1.3)


func _commencer_retrait(duree: float) -> void:
	etat = Etat.RETRAIT
	t_etat = 0.0
	duree_retrait = duree
	depart = mains[cote].position


# ---------------------------------------------------------------- Coups et vies

func _frapper() -> void:
	marque.visible = false
	$SonElan.stop()
	$SonCoup.play()
	coups += 1
	message.text = "KAPOKA ! %d / %d" % [coups, COUPS_VICTOIRE]
	_couleur_message(Color("83e6a2"))
	_clignoter(head, Color(1, 0.35, 0.35))
	_maj_hud()
	if coups >= COUPS_VICTOIRE:
		_gagner()
		return
	_commencer_retrait(0.3)


func _perdre_vie() -> void:
	vies -= 1
	$SonAttrape.play()
	message.text = "KAYYY !!! Mararyyy !"
	_couleur_message(Color("ff5555"))
	_clignoter(boeuf, Color(1, 0.3, 0.3))
	_maj_hud()
	if vies <= 0:
		_echouer()


func _gagner() -> void:
	termine_partie = true
	marque.visible = false
	message.text = "Resy MENABILA !!!"
	_couleur_message(Color("83e6a2"))
	$SonVictoire.play()
	# On laisse le bœuf meugler avant de revenir sur la carte.
	await get_tree().create_timer(1.5).timeout
	terminer(true, vies * 100)


func _echouer() -> void:
	termine_partie = true
	marque.visible = false
	$SonDefaite.play()
	message.text = "Voasambitra ny omby lasan'i Menabila, mila memrina fa aza mitanila"
	_couleur_message(Color("ff5555"))
	await get_tree().create_timer(1.8).timeout
	get_tree().reload_current_scene()


func _main_touchee(main: AnimatedSprite2D, point: Vector2) -> bool:
	# Le cercle jaune, un peu agrandi pour rester facile à cliquer.
	return main.position.distance_to(point) < RAYON_CLIC + 30.0


func _clignoter(noeud: CanvasItem, couleur: Color) -> void:
	noeud.modulate = couleur
	var tween := create_tween()
	tween.tween_property(noeud, "modulate", Color.WHITE, 0.4)


# ---------------------------------------------------------------- Visuels

var _echelle_tete := 1.0

# Taille à l'écran (multiplie la taille du dessin d'origine).
const FOND := "res://assets/fond_skull.png"
const ECHELLE_TETE := 0.42      # crâne ~375 px de haut
const ECHELLE_MAIN := 0.40      # main ~260 px de haut
const ECHELLE_ZEBU := 0.26      # Rakoto sur le zébu ~250 px de haut


func _creer_decor() -> void:
	var fond := Sprite2D.new()
	fond.texture = load(FOND) if ResourceLoader.exists(FOND) else null
	if fond.texture == null:
		# Sans fond, le reste du combat doit quand même marcher.
		push_error("Fond introuvable : " + FOND + " (fermer Godot et supprimer le dossier .godot)")
		fond.texture = _fond_secours()
	fond.centered = false
	fond.scale = Vector2(1280, 720) / fond.texture.get_size()
	fond.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fond.z_index = -10
	add_child(fond)
	# Marque rouge au sol : là où la main va tomber.
	marque = Polygon2D.new()
	marque.color = Color(1, 0.25, 0.25, 0.55)
	marque.polygon = _cercle(RAYON_MARQUE, 24)
	marque.scale = Vector2(1.0, 0.18)
	marque.z_index = -4
	marque.visible = false
	add_child(marque)


func _fond_secours() -> Texture2D:
	var image := Image.create(16, 9, false, Image.FORMAT_RGB8)
	image.fill(Color("2a0c26"))
	return ImageTexture.create_from_image(image)


func _creer_monstre() -> void:
	# Crâne : images 1 à 7 au repos, 7 à 9 quand une main attaque.
	var frames := Sprites.nouvelles_frames()
	_ajouter_images(frames, "repos", "skull", 1, 7, 7.0, true)
	_ajouter_images(frames, "colere", "skull", 7, 9, 8.0, false)
	head = Sprites.creer(frames, ECHELLE_TETE, 1024.0, Vector2(512, 512))
	head.position = Vector2(640, 215)
	head.z_index = 2
	head.play("repos")
	add_child(head)
	_echelle_tete = head.scale.x
	# Mains volantes, sans bras : une animation par côté.
	var dossiers := ["iddle_left", "iddle_right"]
	for i in 2:
		var frames_main := Sprites.nouvelles_frames()
		Sprites.ajouter(frames_main, "vol", dossiers[i], 9.0)
		var main := Sprites.creer(frames_main, ECHELLE_MAIN, 800.0, Vector2(400, 400))
		main.position = repos[i]
		main.z_index = 3
		main.play("vol")
		# Les deux mains ne battent pas en même temps.
		main.frame = i * 4
		add_child(main)
		mains.append(main)
	# Cercle jaune : montre où cliquer sur la main.
	anneau = Line2D.new()
	anneau.width = 7.0
	anneau.default_color = Color("ffd166")
	var cercle := _cercle(RAYON_CLIC, 40)
	cercle.append(cercle[0])
	anneau.points = cercle
	anneau.z_index = 6
	anneau.visible = false
	add_child(anneau)
	_maj_visuels()


## Ajoute les images premiere à derniere d'un dossier (ex. skull0007.png).
func _ajouter_images(frames: SpriteFrames, anim: String, dossier: String, premiere: int, derniere: int, ips: float, boucle: bool) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, ips)
	frames.set_animation_loop(anim, boucle)
	for i in range(premiere, derniere + 1):
		frames.add_frame(anim, load("res://assets/%s/%s%04d.png" % [dossier, dossier, i]))


func _maj_visuels() -> void:
	# La main qui attaque bat plus vite des doigts.
	for i in 2:
		var attaque := i == cote and (etat == Etat.VISE or etat == Etat.ETIRE)
		mains[i].speed_scale = 2.2 if attaque else 1.0
	# Le cercle jaune suit la main qui attaque.
	anneau.visible = (etat == Etat.VISE or etat == Etat.ETIRE) and not termine_partie
	anneau.position = mains[cote].position
	anneau.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() / 90.0)


func _creer_boeuf() -> void:
	boeuf = Node2D.new()
	boeuf.position = Vector2(640, SOL_Y)
	boeuf.z_index = 4
	add_child(boeuf)
	# Ombre douce au sol, sous le zébu.
	var degrade := Gradient.new()
	degrade.set_color(0, Color(0.02, 0.0, 0.02, 0.8))
	degrade.set_color(1, Color(0.05, 0.0, 0.05, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = degrade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var ombre := Sprite2D.new()
	ombre.texture = texture
	ombre.scale = Vector2(300, 56) / 64.0   # largeur et hauteur de l'ombre
	ombre.position = Vector2(-5, -6)
	ombre.z_index = -1
	boeuf.add_child(ombre)
	# Rakoto sur le zébu, vu de dos.
	var frames := Sprites.nouvelles_frames()
	Sprites.ajouter(frames, "attente", "perso_zebu", 9.0)
	var sprite := Sprites.creer(frames, ECHELLE_ZEBU, 1280.0, Vector2(935, 978))
	sprite.play("attente")
	boeuf.add_child(sprite)


func _poly(points: PackedVector2Array, couleur: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = points
	p.color = couleur
	return p


func _rect(x: float, y: float, l: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + l, y), Vector2(x + l, y + h), Vector2(x, y + h)])


func _cercle(rayon: float, nombre: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in nombre:
		var angle := TAU * float(i) / float(nombre)
		points.append(Vector2(cos(angle), sin(angle)) * rayon)
	return points


# ---------------------------------------------------------------- Interface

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
	instruction.text = "Tsindrio ny boribory MAVO, ataovy intelo amin'izay izy LAVO!"
	instruction.position = Vector2(0, 675)
	instruction.size = Vector2(1280, 40)
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 22)
	instruction.add_theme_color_override("font_color", Color("f5e9ff"))
	couche.add_child(instruction)
	message = Label.new()
	message.position = Vector2(28, 75)
	message.size = Vector2(420, 140)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	message.add_theme_font_size_override("font_size", 26)
	message.add_theme_color_override("font_color", Color("ffd166"))
	couche.add_child(message)


func _couleur_message(couleur: Color) -> void:
	message.add_theme_color_override("font_color", couleur)


func _maj_hud() -> void:
	hud.text = "Vies : %s     Coups : %d / %d" % ["♥".repeat(vies), coups, COUPS_VICTOIRE]


func capturer_etat() -> Dictionary:
	var positions_mains: Array = []
	var frames_mains: Array = []
	for main in mains:
		positions_mains.append(main.position)
		frames_mains.append(main.frame)
	return {
		"vies": vies,
		"coups": coups,
		"etat": int(etat),
		"t_etat": t_etat,
		"duree_retrait": duree_retrait,
		"attente": attente,
		"cote": cote,
		"depart": depart,
		"cible": cible,
		"positions_mains": positions_mains,
		"frames_mains": frames_mains,
		"position_boeuf": boeuf.position,
		"position_tete": head.position,
		"frame_tete": head.frame,
		"animation_tete": head.animation,
		"termine_partie": termine_partie,
		"message": message.text
	}

func restaurer_etat(s: Dictionary) -> void:
	vies = int(s.get("vies", VIES_DEPART))
	coups = int(s.get("coups", 0))
	etat = int(s.get("etat", Etat.REPOS))
	t_etat = float(s.get("t_etat", 0.0))
	duree_retrait = float(s.get("duree_retrait", 0.45))
	attente = float(s.get("attente", 1.5))
	cote = int(s.get("cote", 0))
	depart = s.get("depart", Vector2.ZERO)
	cible = s.get("cible", Vector2.ZERO)
	boeuf.position = s.get("position_boeuf", boeuf.position)
	head.position = s.get("position_tete", head.position)
	var animation_tete := str(s.get("animation_tete", "repos"))
	if head.sprite_frames.has_animation(animation_tete):
		head.play(animation_tete)
	head.frame = int(s.get("frame_tete", 0))
	for i in range(min(mains.size(), s.get("positions_mains", []).size())):
		mains[i].position = s.positions_mains[i]
		mains[i].frame = int(s.get("frames_mains", [])[i]) if i < s.get("frames_mains", []).size() else mains[i].frame
	termine_partie = bool(s.get("termine_partie", false))
	message.text = str(s.get("message", ""))
	marque.position = Vector2(cible.x, SOL_Y)
	marque.visible = etat == Etat.ETIRE
	$SonElan.stop()
	_maj_hud()
	_maj_visuels()
