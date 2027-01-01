extends SceneTree
# L'écran titre, sans images : tout se fige, « Continuer » rend la main, les réglages s'ouvrent et se referment, « Nouvelle partie » entre directement.
# gdl /jeu --fixed-fps 60 -s res://essai/accueil.gd
var rates := 0
func _initialize() -> void: joue()

func dit(quoi: String, bon: bool, plus: Variant = "") -> void:
	printerr("  ", "bon  " if bon else "RATÉ ", quoi, " ", plus)
	if not bon: rates += 1

func attend(s: float) -> void:
	for i in int(s * 60.0): await process_frame

func joue() -> void:
	Fluidite.actif = false
	Partie.sauve = true
	var vraie: PackedByteArray = FileAccess.get_file_as_bytes(Partie.FICHIER) if FileAccess.file_exists(Partie.FICHIER) else PackedByteArray()
	for tour in 2:
		printerr("— ", "nouvelle partie" if tour == 0 else "partie sauvegardée")
		if tour == 0 and FileAccess.file_exists(Partie.FICHIER): DirAccess.remove_absolute(Partie.FICHIER)
		if tour == 0 and FileAccess.file_exists(Partie.FICHIER + ".avant"): DirAccess.remove_absolute(Partie.FICHIER + ".avant")
		Accueil.voulu = true
		var m: Node3D = load("res://monde/monde.tscn").instantiate()
		root.add_child(m)
		current_scene = m
		await process_frame
		var a: Accueil = m.get_node("Accueil")
		var j: Personnage = m.personnage
		await attend(0.5)
		if tour == 1: dit("le sac sauvegardé est là", m.partie.inventaire.combien_de("planche") == 30)
		await attend(3.0)
		var heure := Journee.heure
		var faim: float = j.vie.faim
		var place := j.global_position
		var ev := InputEventKey.new(); ev.physical_keycode = KEY_W; ev.pressed = true; Input.parse_input_event(ev)
		await attend(2.0)
		ev = InputEventKey.new(); ev.physical_keycode = KEY_W; ev.pressed = false; Input.parse_input_event(ev)
		dit("écran titre ouvert", Accueil.ouvert)
		dit("le joueur ne bouge pas", j.global_position.distance_to(place) < 0.01)
		dit("l'heure est arrêtée", is_equal_approx(heure, Journee.heure))
		dit("la faim aussi", is_equal_approx(faim, j.vie.faim))
		dit("sa caméra à lui", root.get_camera_3d() == a._camera, a._camera.global_position.snappedf(0.1))
		dit("les jauges sont cachées", not m.partie.tableau.visible)
		dit("la souris est libre", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, Input.mouse_mode)
		dit("la page se voit", a._page.modulate.a > 0.95, a._page.modulate.a)
		dit("le rideau est parti", not is_instance_valid(a._rideau))
		var mots := a._menu.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
		dit("les boutons", mots == (["Jouer", "Réglages", "Quitter"] if tour == 0 else ["Continuer", "Nouvelle partie", "Réglages", "Quitter"]), mots)
		var echap := func() -> void:
			var e := InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.pressed = true; Input.parse_input_event(e)
		echap.call(); await attend(0.2)
		dit("Échap ne met pas en pause", not paused)
		a.regle(); await attend(0.2)
		var p: Pause
		for n in m.get_children(): if n is Pause: p = n
		dit("les réglages s'ouvrent", p.fond.visible and p._reglages.visible and not a._page.visible)
		echap.call(); await attend(0.2)
		dit("Échap les referme", not p.fond.visible and a._page.visible and not paused)
		p._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT); await attend(0.1)
		dit("Alt+Tab ne met pas en pause", not paused and not p.fond.visible)
		a.continue_(); await attend(2.6)
		dit("l'écran titre est parti", not is_instance_valid(a) and not Accueil.ouvert)
		dit("la caméra du joueur", root.get_camera_3d() == j.get_node("Vue").camera)
		dit("les jauges reviennent", m.partie.tableau.visible)
		dit("les mains aussi", j.get_node("Vue/Camera/Bras").visible)
		dit("la souris est prise", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless", Input.mouse_mode)
		dit("pas d'écran de mort ni de sac ouvert", m.partie.vie.vivant and not m.partie.fenetre.ouverte)
		await attend(1.0)
		dit("l'heure repart", Journee.heure > heure)
		place = j.global_position
		ev = InputEventKey.new(); ev.physical_keycode = KEY_W; ev.pressed = true; Input.parse_input_event(ev)
		await attend(1.0)
		ev = InputEventKey.new(); ev.physical_keycode = KEY_W; ev.pressed = false; Input.parse_input_event(ev)
		dit("on marche", j.global_position.distance_to(place) > 1.0, j.global_position.distance_to(place))
		dit("la pause marche encore", true)
		echap.call(); await attend(0.2)
		dit("Échap met en pause", paused)
		p.reprend(); await attend(0.2)
		if tour == 0:
			m.partie.inventaire.sac.ajoute("planche", 30)
			m.partie.enregistre(true)
		m.queue_free(); await attend(0.5)
	if not vraie.is_empty():
		var f := FileAccess.open(Partie.FICHIER, FileAccess.WRITE); f.store_buffer(vraie); f.close()
	printerr("TOUT EST BON" if rates == 0 else "%d RATÉS" % rates)
	quit()
