extends Minijeu
## Dahalo Géant : le monstre veut attraper le bœuf avec ses mains.
## - FLÈCHES gauche / droite : le bœuf esquive.
## - CLIC SOURIS sur la main : tu frappes. 3 coups = victoire.
## - Main qui attrape le bœuf = -1 vie. 0 vie = on recommence.
##
## Images (dans assets/minijeu_monstre/) : head.png, main-gauche.png, main-droite.png
## Si une image manque, un rectangle de couleur la remplace.

const COUPS_VICTOIRE := 3
const VIES_DEPART := 3
const VITESSE_BOEUF := 520.0
const RAYON_ATTRAPE := 100.0   # distance où la main attrape le bœuf
const SOL_Y := 610.0           # hauteur du bœuf
const CIBLE_Y := 570.0         # hauteur où la main atterrit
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
var head: Sprite2D
var mains: Array[Sprite2D] = []
var bras: Array[Line2D] = []
var repos: Array[Vector2] = [Vector2(280, 340), Vector2(1000, 340)]
var epaules: Array[Vector2] = [Vector2(500, 300), Vector2(780, 300)]
var depart := Vector2.ZERO
var cible := Vector2.ZERO
var marque: Polygon2D
var anneau: Line2D
var hud: Label
var instruction: Label
var message: Label


func _ready() -> void:
	# Ce mini-jeu est lancé directement depuis la carte (Dahalo Géant).
	GameState.minijeu_en_cours = "monstre_riviere"
	GameState.lieu_retour = "res://scenes/carte.tscn"
	GameState.point_arrivee = "DepuisRiviere"
	RenderingServer.set_default_clear_color(Color("171326"))
	_creer_decor()
	_creer_monstre()
	_creer_boeuf()
	_creer_interface()
	_maj_hud()


func _process(delta: float) -> void:
	if termine_partie:
		return
	_bouger_boeuf(delta)
	match etat:
		Etat.REPOS:
			head.scale = Vector2.ONE * _echelle_tete * (1.0 + 0.025 * sin(Time.get_ticks_msec() / 260.0))
			attente -= delta
			if attente <= 0.0:
				_commencer_attaque()
		Etat.VISE:
			_etat_vise(delta)
		Etat.ETIRE:
			_etat_etire(delta)
		Etat.RETRAIT:
			_etat_retrait(delta)
	_maj_bras()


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
				message.text = "Clique DANS le cercle jaune !"
				_couleur_message(Color("ffd166"))


# ---------------------------------------------------------------- Bœuf

func _bouger_boeuf(delta: float) -> void:
	var axe := Input.get_axis("gauche", "droite")
	boeuf.position.x = clampf(boeuf.position.x + axe * VITESSE_BOEUF * delta, 130.0, 1150.0)


# ---------------------------------------------------------------- Attaque

func _commencer_attaque() -> void:
	cote = 1 - cote    # une main après l'autre
	etat = Etat.VISE
	t_etat = 0.0
	message.text = "ATTENTION ! LA MAIN VISE…"
	_couleur_message(Color("ff7777"))


func _etat_vise(delta: float) -> void:
	t_etat += delta
	var main := mains[cote]
	# La main tremble pendant qu'elle vise.
	main.position = repos[cote] + Vector2(randf_range(-4, 4), randf_range(-4, 4))
	if t_etat >= DUREE_VISE[coups]:
		# La cible est fixée ici : c'est le moment d'esquiver !
		cible = Vector2(boeuf.position.x, CIBLE_Y)
		depart = main.position
		marque.position = Vector2(cible.x, SOL_Y + 55.0)
		marque.visible = true
		etat = Etat.ETIRE
		t_etat = 0.0
		message.text = "ESQUIVE !\nou CLIQUE dans le cercle jaune"
		_couleur_message(Color("ffd166"))


func _etat_etire(delta: float) -> void:
	t_etat += delta
	var duree: float = DUREE_ETIRE[coups]
	var p := clampf(t_etat / duree, 0.0, 1.0)
	var main := mains[cote]
	main.position = depart.lerp(cible, p * p)    # accélère vers la fin
	if p >= 1.0:
		marque.visible = false
		if absf(boeuf.position.x - cible.x) < RAYON_ATTRAPE:
			_perdre_vie()
		else:
			message.text = "ESQUIVÉ !"
			_couleur_message(Color("83e6a2"))
		_commencer_retrait(0.45)


func _etat_retrait(delta: float) -> void:
	t_etat += delta
	var p := clampf(t_etat / duree_retrait, 0.0, 1.0)
	mains[cote].position = depart.lerp(repos[cote], p)
	if p >= 1.0:
		etat = Etat.REPOS
		attente = randf_range(0.7, 1.3)


func _commencer_retrait(duree: float) -> void:
	etat = Etat.RETRAIT
	t_etat = 0.0
	duree_retrait = duree
	depart = mains[cote].position


# ---------------------------------------------------------------- Coups et vies

func _frapper() -> void:
	marque.visible = false
	coups += 1
	message.text = "COUP ! %d / %d" % [coups, COUPS_VICTOIRE]
	_couleur_message(Color("83e6a2"))
	_clignoter(head, Color(1, 0.35, 0.35))
	_maj_hud()
	if coups >= COUPS_VICTOIRE:
		_gagner()
		return
	_commencer_retrait(0.3)


func _perdre_vie() -> void:
	vies -= 1
	message.text = "AÏE ! LE BŒUF EST ATTRAPÉ !"
	_couleur_message(Color("ff5555"))
	_clignoter(boeuf, Color(1, 0.3, 0.3))
	_maj_hud()
	if vies <= 0:
		_echouer()


func _gagner() -> void:
	termine_partie = true
	marque.visible = false
	message.text = "LE MONSTRE EST VAINCU !"
	_couleur_message(Color("83e6a2"))
	terminer(true, vies * 100)    # enregistre la victoire et retourne au lieu


func _echouer() -> void:
	termine_partie = true
	marque.visible = false
	message.text = "Le monstre a pris le bœuf… on recommence !"
	_couleur_message(Color("ff5555"))
	await get_tree().create_timer(1.8).timeout
	get_tree().reload_current_scene()


func _main_touchee(main: Sprite2D, point: Vector2) -> bool:
	var taille := main.texture.get_size() * main.scale
	var zone := Rect2(main.position - taille / 2.0, taille).grow(30.0)
	# Rectangle de l'image OU cercle jaune : les deux comptent.
	return zone.has_point(point) or main.position.distance_to(point) < RAYON_CLIC


func _clignoter(noeud: CanvasItem, couleur: Color) -> void:
	noeud.modulate = couleur
	var tween := create_tween()
	tween.tween_property(noeud, "modulate", Color.WHITE, 0.4)


# ---------------------------------------------------------------- Visuels

var _echelle_tete := 1.0


func _creer_decor() -> void:
	var fond := ColorRect.new()
	fond.color = Color("24203b")
	fond.size = Vector2(1280, 720)
	fond.z_index = -10
	add_child(fond)
	var lumiere := Polygon2D.new()
	lumiere.color = Color("51416f")
	lumiere.polygon = PackedVector2Array([Vector2(350, 0), Vector2(930, 0), Vector2(1080, 720), Vector2(200, 720)])
	lumiere.z_index = -9
	add_child(lumiere)
	var sol := ColorRect.new()
	sol.color = Color("120f20")
	sol.position = Vector2(0, SOL_Y + 55.0)
	sol.size = Vector2(1280, 720.0 - SOL_Y - 55.0)
	sol.z_index = -5
	add_child(sol)
	# Marque rouge au sol : là où la main va tomber.
	marque = Polygon2D.new()
	marque.color = Color(1, 0.25, 0.25, 0.55)
	marque.polygon = _cercle(RAYON_ATTRAPE, 24)
	marque.scale = Vector2(1.0, 0.18)
	marque.z_index = -4
	marque.visible = false
	add_child(marque)


func _creer_monstre() -> void:
	head = _sprite("head.png", Vector2(640, 230), 380.0, Color("6b3fa0"), 2)
	_echelle_tete = head.scale.x
	for i in 2:
		var ligne := Line2D.new()
		ligne.width = 46.0
		ligne.default_color = Color("3a2a5c")
		ligne.z_index = 1
		add_child(ligne)
		bras.append(ligne)
	var noms := ["main-gauche.png", "main-droite.png"]
	for i in 2:
		mains.append(_sprite(noms[i], repos[i], 230.0, Color("8a5cc7"), 3))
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
	_maj_bras()


## Crée un sprite à partir d'un PNG, mis à la bonne hauteur (hauteur_voulue).
## Si le PNG n'existe pas, un rectangle de couleur le remplace.
func _sprite(nom: String, pos: Vector2, hauteur_voulue: float, couleur: Color, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.position = pos
	sprite.z_index = z
	var chemin := "res://assets/minijeu_monstre/" + nom
	if ResourceLoader.exists(chemin):
		sprite.texture = load(chemin)
	else:
		var image := Image.create_empty(200, 200, false, Image.FORMAT_RGBA8)
		image.fill(couleur)
		sprite.texture = ImageTexture.create_from_image(image)
	var facteur := hauteur_voulue / float(sprite.texture.get_height())
	sprite.scale = Vector2(facteur, facteur)
	add_child(sprite)
	return sprite


func _maj_bras() -> void:
	for i in 2:
		bras[i].points = PackedVector2Array([epaules[i], mains[i].position])
	# Le cercle jaune suit la main qui attaque.
	anneau.visible = (etat == Etat.VISE or etat == Etat.ETIRE) and not termine_partie
	anneau.position = mains[cote].position
	anneau.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() / 90.0)


func _creer_boeuf() -> void:
	boeuf = Node2D.new()
	boeuf.position = Vector2(640, SOL_Y)
	boeuf.z_index = 4
	add_child(boeuf)
	# Pattes
	for x in [-60.0, -30.0, 30.0, 60.0]:
		boeuf.add_child(_poly(_rect(x - 7, 10, 14, 45), Color("5a3a22")))
	# Corps, tête et cornes
	boeuf.add_child(_poly(_rect(-80, -40, 160, 60), Color("8a5a35")))
	boeuf.add_child(_poly(_rect(70, -50, 50, 45), Color("9b6a40")))
	boeuf.add_child(_poly(PackedVector2Array([Vector2(105, -50), Vector2(125, -80), Vector2(115, -48)]), Color("f1e6c8")))
	boeuf.add_child(_poly(_rect(-78, -62, 50, 24), Color("6e4526")))   # bosse du zébu
	# Personnage assis sur le bœuf
	boeuf.add_child(_poly(_rect(-15, -95, 30, 50), Color("2f8fd0")))
	var tete := _poly(_cercle(16, 16), Color("e0b080"))
	tete.position = Vector2(0, -112)
	boeuf.add_child(tete)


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
	instruction.text = "← → : esquiver   •   CLIC sur la main : frapper (3 coups pour gagner)"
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
