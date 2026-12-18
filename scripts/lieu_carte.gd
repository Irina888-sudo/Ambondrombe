class_name LieuCarte
extends Interactif
## Lieu posé sur la carte. Quand le joueur est tout près, le bouton animé
## apparaît : touche E (ou clic sur le bouton) pour entrer.
##
## dossier_images  : dossier d'images animées dans assets/ (ex. « lieu_zebu »)
## destination     : scène à ouvrir
## point_retour    : Marker2D où réapparaît le joueur en revenant sur la carte
## minijeu_nom     : nom du résultat enregistré (pour les scènes de type Minijeu)
## drapeau_requis  : drapeau à posséder pour entrer (vide = toujours ouvert)

@export var dossier_images := ""
@export var largeur_dessin := 800.0
@export var echelle := 0.42
@export var pivot := Vector2(400, 300)
@export_file("*.tscn") var destination := ""
@export var point_retour := "Fiaingana"
@export var minijeu_nom := ""
@export var drapeau_requis := ""
@export var message_bloque := "Tapaka aloha ito lalana ito, mandehana aloha"
@export var hauteur_bouton := 155.0

var bouton: BoutonAction
var son := AudioStreamPlayer.new()


func _ready() -> void:
	var frames := Sprites.nouvelles_frames()
	Sprites.ajouter(frames, "lieu", dossier_images, 5.0)
	var sprite := Sprites.creer(frames, echelle, largeur_dessin, pivot)
	sprite.play("lieu")
	add_child(sprite)
	if not est_ouvert():
		sprite.modulate = Color(0.55, 0.45, 0.6)   # assombri tant qu'il est fermé
	bouton = BoutonAction.new()
	bouton.texte = libelle
	bouton.position = Vector2(0, -hauteur_bouton)
	bouton.clique.connect(interagir)
	add_child(bouton)
	add_child(son)


func est_ouvert() -> bool:
	return drapeau_requis == "" or GameState.a_drapeau(drapeau_requis)


func interagir() -> void:
	if Dialogue.actif or Transition.occupe:
		return
	if not est_ouvert():
		# Une lourde pierre bloque le passage.
		son.stream = preload("res://assets/sons/carte/lieu_verrouille.wav")
		son.play()
		Dialogue.dire("", message_bloque)
		return
	GameState.minijeu_en_cours = minijeu_nom
	GameState.lieu_retour = "res://scenes/carte.tscn"
	GameState.point_arrivee = point_retour
	# La pierre roule pour ouvrir le passage. On saute le silence du début,
	# puis on laisse le son jouer un moment avant de changer de scène.
	son.stream = preload("res://assets/sons/carte/entree_lieu.wav")
	son.play(0.54)
	bouton.montrer(false)
	await get_tree().create_timer(0.8).timeout
	Transition.aller_vers(destination)


func set_proche(valeur: bool) -> void:
	super(valeur)
	bouton.montrer(valeur)


func _draw() -> void:
	pass   # le dessin vient des images
