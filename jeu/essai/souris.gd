extends SceneTree
## La caméra doit suivre la souris dans TOUTES les situations de jeu. Une vraie fenêtre de 1920 × 1080, la souris au milieu, comme chez Ilyass.
##   gdl /jeu --fixed-fps 60 -s res://essai/souris.gd
var monde: Node
var p: Personnage
var vue: Vue
var partie: Partie
var rates := 0
var _clic := false

func _initialize() -> void:
	Fluidite.actif = false; Partie.sauve = false; Vie.invincible = true
	Touches.essai = true
	root.size = Vector2i(1920, 1080)
	monde = load("res://monde/monde.tscn").instantiate(); root.add_child(monde)
	await process_frame
	p = monde.get_node("Personnage"); vue = p.get_node("Vue"); partie = monde.partie
	vue.frappe.clic.connect(func(): _clic = true)
	await attends(0.3)
	print("     écran ", root.get_visible_rect().size)
	await essaie("au départ, mains vides")
	partie.inventaire.sac.ajoute("planche", 400); partie.inventaire.sac.ajoute("fibre", 100); partie.inventaire.sac.ajoute("pierre", 50)
	for o in ["hache", "pioche", "faucille", "seau"]: partie.inventaire.ajoute(o, 1)
	await essaie("pendant que les gains s'affichent")
	for i in 4:
		partie.utilise(i); await attends(0.1)
		await essaie("avec : " + vue.frappe.outil)
	partie.inventaire.choisit(partie.inventaire.choisi)
	var place: Vector3 = partie.ble.places[5]
	partie.va(place + Vector3(1.0, 0.1, 0.0)); await attends(0.2)
	regarde(place + Vector3.UP * 0.5); await attends(0.2)
	print("     invite : ", partie.recolte.cible.get("texte", "rien"))
	await essaie("devant du blé (E affiché)")
	partie.tableau.dit("Un message"); await essaie("pendant un message")
	for q in Pieces.ORDRE.size():
		partie.batir.ouvre(true); partie.batir.choisit(q); await attends(0.05)
		if q in [0, 2, 11, 15]: await essaie("en construisant : " + partie.batir.quoi())
	partie.batir.ouvre(false)
	partie.batir.ouvre(true, "arbre_chene"); await attends(0.05); await essaie("en plantant un arbre"); partie.batir.ouvre(false)
	Input.action_press("demonter"); await attends(0.1); await essaie("en démontant"); Input.action_release("demonter")
	partie.fenetre.ouvre(); await attends(0.1)
	await essaie("sac ouvert : la caméra ne bouge pas", false)
	partie.fenetre.ferme(); await attends(0.05); await essaie("après avoir fermé le sac")
	partie.vie.sante = 5.0; await attends(0.1); await essaie("presque mort")
	Vie.invincible = false; partie.vie.perd(500.0, "chute"); await attends(0.2)
	await essaie("mort : la caméra ne bouge pas", false)
	partie.ecran_de_mort.revient(); await attends(0.1); await essaie("juste après être revenu")
	print("=== ", "TOUT EST BON" if rates == 0 else "%d PROBLÈMES" % rates)
	quit()

func attends(s: float) -> void:
	for i in int(s * 60.0): await process_frame

func regarde(ou: Vector3) -> void:
	var d := ou - (p.global_position + Vector3.UP * Vue.YEUX)
	vue.lacet = atan2(-d.x, -d.z); vue.tangage = atan2(d.y, Vector2(d.x, d.z).length())

## La caméra tourne-t-elle, et le clic arrive-t-il jusqu'au jeu, partout où la souris peut se trouver ?
func essaie(quand: String, attendu := true) -> void:
	var bloques := []
	var ecran := root.get_visible_rect().size
	for part: Vector2 in [Vector2(0.5, 0.5), Vector2(0.5, 0.56), Vector2(0.5, 0.94), Vector2(0.1, 0.9), Vector2(0.9, 0.9), Vector2(0.1, 0.05), Vector2(0.5, 0.15), Vector2(0.5, 0.82)]:
		var ou := part * ecran
		var avant := vue.lacet
		var e := InputEventMouseMotion.new(); e.relative = Vector2(20, 0); e.position = ou; e.global_position = ou
		root.push_input(e, true)
		var bouge := absf(vue.lacet - avant) > 0.001
		vue.lacet = avant
		if bouge != attendu: bloques.append(ou)
		# le clic aussi doit traverser
		vue.frappe._demande = 0.0; vue.frappe._tenu = false; _clic = false
		var c := InputEventMouseButton.new(); c.button_index = MOUSE_BUTTON_LEFT; c.pressed = true; c.position = ou; c.global_position = ou; c.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(c, true)
		var arrive: bool = vue.frappe._tenu or _clic
		c = c.duplicate(); c.pressed = false; c.button_mask = 0; root.push_input(c, true)
		vue.frappe._demande = 0.0; vue.frappe._tenu = false
		if arrive != attendu: bloques.append("clic " + str(ou))
	if not bloques.is_empty(): rates += 1
	print("  ", "ok    " if bloques.is_empty() else "RATÉ  ", quand, "  ", "" if bloques.is_empty() else "bloqué en " + str(bloques))
	await process_frame
