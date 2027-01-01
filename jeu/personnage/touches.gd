class_name Touches
## Les touches du jeu. On utilise leur place sur le clavier : ça marche en QWERTY comme en AZERTY.


static var essai := false               # les essais sans fenêtre n'ont pas de vraie souris


## La souris est-elle prise par le jeu ? (Sinon : pause, ou une fenêtre est ouverte.)
static func en_jeu() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or essai


## Tout ce qui est seulement affiché (jauges, invites, messages) laisse passer la souris.
static func laisse_passer(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in n.get_children():
		laisse_passer(e)


## De combien la molette a tourné (+ : vers le bas). Un vrai cran vaut 1, un pavé tactile envoie des bouts de cran.
static func molette(e: InputEvent) -> float:
	if not e is InputEventMouseButton or not e.pressed or not e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return 0.0
	return (e.factor if e.factor > 0.0 else 1.0) * (1.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)


static func prepare() -> void:
	ajoute("avance", [KEY_W, KEY_UP])
	ajoute("recule", [KEY_S, KEY_DOWN])
	ajoute("gauche", [KEY_A, KEY_LEFT])
	ajoute("droite", [KEY_D, KEY_RIGHT])
	ajoute("courir", [KEY_SHIFT])
	ajoute("sauter", [KEY_SPACE])
	ajoute("pause", [KEY_ESCAPE])
	ajoute("plein_ecran", [KEY_F11])
	ajoute("interagir", [KEY_E])
	# les mêmes que dans ARK ; B ouvre le sac (il l'a demandé), I et Tab aussi
	ajoute("inventaire", [KEY_B, KEY_I, KEY_TAB])
	ajoute("construire", [KEY_G])
	ajoute("suivre_une", [KEY_T])
	ajoute("suivre_toutes", [KEY_J])
	ajoute("rester_une", [KEY_Y])
	ajoute("rester_toutes", [KEY_U])
	ajoute("ranger", [KEY_Q])
	ajoute("infos", [KEY_H])
	ajoute("lacher", [KEY_O])
	ajoute("tourner", [KEY_R])
	ajoute("demonter", [KEY_X])
	ajoute("manger", [KEY_F])
	ajoute("voler", [KEY_P])
	ajoute("carte", [KEY_M])
	ajoute("descendre", [KEY_CTRL, KEY_C])
	for i in 9:
		ajoute("barre_%d" % (i + 1), [KEY_1 + i])
	ajoute_souris("frapper", MOUSE_BUTTON_LEFT)
	ajoute_souris("annuler", MOUSE_BUTTON_RIGHT)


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
