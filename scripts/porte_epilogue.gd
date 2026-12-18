extends Interactif
## Porte d'Ambondrombe, sur la carte. Elle n'apparaît qu'après les deux
## épreuves (zébu et dahalo géant) et mène à l'épilogue.

const SCENE_EPILOGUE := "res://scenes/epilogue.tscn"
const DRAPEAUX_REQUIS := ["minijeu_boeuf_reussi", "minijeu_dahalo_reussi"]

var bouton: BoutonAction
const DISTANCE_LUEUR := 350.0   # à partir d'où la porte commence à briller
var lueur := PointLight2D.new()
@onready var joueur: Node2D = get_parent().get_node("Joueur")


func _ready() -> void:
	for drapeau in DRAPEAUX_REQUIS:
		if not GameState.a_drapeau(drapeau):
			queue_free()   # pas encore méritée : la porte n'existe pas
			return
	# Porte blanche animée (assets/porte/), posée par le bas sur la position du noeud.
	var frames := Sprites.nouvelles_frames()
	Sprites.ajouter(frames, "lumiere", "porte", 6.0)
	var sprite := Sprites.creer(frames, 0.38, 700.0, Vector2(340, 760))
	sprite.play("lumiere")
	add_child(sprite)
	bouton = BoutonAction.new()
	bouton.texte = libelle
	bouton.position = Vector2(0, -215)
	bouton.clique.connect(interagir)
	add_child(bouton)
	# Elle apparaît doucement.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.2)
		# Lueur blanche propre à la porte, éteinte au départ.
	var degrade := Gradient.new()
	degrade.set_color(0, Color(1, 1, 1, 1))
	degrade.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = degrade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 400
	tex.height = 400
	lueur.texture = tex
	lueur.color = Color(0.85, 0.9, 1.0)   # blanc bleuté : surnaturel
	lueur.energy = 0.0
	lueur.position = Vector2(0, -120)      # au milieu de la porte
	add_child(lueur)
	
func _process(_delta: float) -> void:
	var d := global_position.distance_to(joueur.global_position)
	# 0 quand on est loin, 1.5 quand on est collé à la porte.
	lueur.energy = clamp(1.0 - d / DISTANCE_LUEUR, 0.0, 1.0) * 1.5


func interagir() -> void:
	if Dialogue.actif or Transition.occupe:
		return
	Transition.aller_vers(SCENE_EPILOGUE)


func set_proche(valeur: bool) -> void:
	super(valeur)
	bouton.montrer(valeur)


func _draw() -> void:
	pass   # le dessin vient de assets/porte/
