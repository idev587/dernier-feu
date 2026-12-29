class_name Touches
## Les touches du jeu. On utilise leur place sur le clavier : ça marche en QWERTY comme en AZERTY.


static func prepare() -> void:
	ajoute("avance", [KEY_W, KEY_UP])
	ajoute("recule", [KEY_S, KEY_DOWN])
	ajoute("gauche", [KEY_A, KEY_LEFT])
	ajoute("droite", [KEY_D, KEY_RIGHT])
	ajoute("courir", [KEY_SHIFT])
	ajoute("sauter", [KEY_SPACE])
	ajoute("pause", [KEY_ESCAPE])
	ajoute("plein_ecran", [KEY_F11])
	ajoute_souris("frapper", MOUSE_BUTTON_LEFT)


static func ajoute(nom: String, liste: Array) -> void:
	if InputMap.has_action(nom):
		return
	InputMap.add_action(nom)
	for touche in liste:
		var e := InputEventKey.new()
		e.physical_keycode = touche
		InputMap.action_add_event(nom, e)


static func ajoute_souris(nom: String, bouton: MouseButton) -> void:
	if InputMap.has_action(nom):
		return
	InputMap.add_action(nom)
	var e := InputEventMouseButton.new()
	e.button_index = bouton
	InputMap.action_add_event(nom, e)
