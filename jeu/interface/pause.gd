class_name Pause
extends CanvasLayer
## Échap : le jeu s'arrête et la souris revient. Reprendre, recommencer, quitter, et la liste des touches.

const FOND := Color(0.02, 0.025, 0.03, 0.62)

const TOUCHES := [["E", "cueillir, ramasser, boire, ouvrir"], ["Tab", "ton sac et la fabrication"], ["B", "construire"], ["F", "manger"], ["P", "voler (Espace monte, Ctrl descend, Maj va vite)"], ["1 à 9", "prendre un outil"], ["Molette", "changer d'outil"], ["Clic", "frapper"], ["X", "garder enfoncé pour démonter"]]

var fond: ColorRect
var partie: Partie

var _nouvelle: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	Touches.prepare()

	fond = ColorRect.new()
	fond.color = FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.visible = false
	add_child(fond)

	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.add_child(centre)

	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 14)
	centre.add_child(liste)
	liste.add_child(bouton("Reprendre", reprend))
	_nouvelle = bouton("Nouvelle partie", recommence)
	liste.add_child(_nouvelle)
	liste.add_child(bouton("Quitter", quitte))

	var aide := GridContainer.new()
	aide.columns = 2
	aide.add_theme_constant_override("h_separation", 16)
	aide.add_theme_constant_override("v_separation", 9)
	for t: Array in TOUCHES:
		var touche := Style.touche(t[0], 18)
		touche.size_flags_horizontal = Control.SIZE_SHRINK_END
		aide.add_child(touche)
		aide.add_child(Style.texte(t[1], 20, Style.GRIS))
	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_top", 26)
	marge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	marge.add_child(aide)
	liste.add_child(marge)

	var version := Label.new()
	version.text = "Version %s" % ProjectSettings.get_setting("application/config/version")
	version.modulate = Color(1, 1, 1, 0.55)
	version.add_theme_font_size_override("font_size", 20)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fond.add_child(version)


func bouton(texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(340, 72)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", Color(0.93, 0.94, 0.95))
	b.add_theme_stylebox_override("normal", boite(Color(1, 1, 1, 0.08)))
	b.add_theme_stylebox_override("hover", boite(Color(1, 1, 1, 0.20)))
	b.add_theme_stylebox_override("pressed", boite(Color(1, 1, 1, 0.30)))
	b.pressed.connect(action)
	return b


func boite(couleur: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(14)
	return s


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if fond.visible:
			reprend()
		elif partie and partie.fenetre.ouverte:         # Échap ferme d'abord ce qui est ouvert
			partie.fenetre.ferme()
		elif partie and partie.batir.ouvert:
			partie.batir.ouvre(false)
		else:
			arrete()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("plein_ecran"):
		var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _notification(quoi: int) -> void:
	# On sort du jeu (Alt+Tab, touche Windows) : pause automatique.
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT and fond != null and not fond.visible:
		arrete()


func arrete() -> void:
	fond.visible = true
	_nouvelle.text = "Nouvelle partie"
	if partie:
		partie.enregistre()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func reprend() -> void:
	fond.visible = false
	get_tree().paused = false
	if partie == null or partie.vie.vivant and not partie.fenetre.ouverte:      # une fenêtre ouverte garde la souris
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Deux clics pour tout effacer : on ne perd pas sa maison par erreur.
func recommence() -> void:
	if _nouvelle.text == "Nouvelle partie":
		_nouvelle.text = "Tout effacer ?"
	else:
		partie.nouvelle_partie()


func quitte() -> void:
	if partie:
		partie.enregistre()
	get_tree().quit()
