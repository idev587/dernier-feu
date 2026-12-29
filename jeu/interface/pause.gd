class_name Pause
extends CanvasLayer
## Échap : le jeu s'arrête et la souris revient. Deux boutons, c'est tout.

const FOND := Color(0.02, 0.025, 0.03, 0.62)

var fond: ColorRect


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
	liste.add_child(bouton("Quitter", quitte))

	var version := Label.new()
	version.text = "Version %s" % ProjectSettings.get_setting("application/config/version")
	version.modulate = Color(1, 1, 1, 0.55)
	version.add_theme_font_size_override("font_size", 20)
	version.position = Vector2(28, 22)
	fond.add_child(version)


func bouton(texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(340, 72)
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
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func reprend() -> void:
	fond.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func quitte() -> void:
	get_tree().quit()
