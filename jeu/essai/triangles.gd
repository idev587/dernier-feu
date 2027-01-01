extends SceneTree
## Qui dessine le plus de triangles, à un endroit donné ?   gd /jeu --windowed --resolution 1920x1200 -s res://essai/triangles.gd -- -60,56
func _initialize() -> void:
	Fluidite.actif = false; Partie.sauve = false; Vie.invincible = true; Touches.essai = true
	var monde: Node = load("res://monde/monde.tscn").instantiate(); root.add_child(monde)
	await process_frame
	root.scaling_3d_scale = 0.25
	var a := OS.get_cmdline_user_args()[0].split(",")
	var pa: Partie = monde.partie; var vue: Vue = pa.joueur.get_node("Vue")
	pa.va(Vector3(float(a[0]), Carte.hauteur(float(a[0]), float(a[1])) + 0.1, float(a[1])))
	root.disable_3d = true
	for i in 60: await process_frame
	root.disable_3d = false
	var v: Vegetation = monde.vegetation; var soleil: DirectionalLight3D = monde.get_node("Soleil")
	var arbres := func(oui: bool) -> void: for n in v.get_children(): if n is Arbre: n.visible = oui
	var ombre := func(racine: Node, filtre: Callable) -> Callable: return func(o: bool) -> void:
		for n in racine.find_children("*", "GeometryInstance3D", true, false):
			if filtre.call(n):
				if not o: n.set_meta("o", n.cast_shadow); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				else: n.cast_shadow = n.get_meta("o")
	var l := {"tout": func(_o): pass, "ombres": func(o): soleil.shadow_enabled = o, "herbe": func(o): monde.herbe.visible = o, "petites plantes": func(o): v.flore.visible = o, "arbres": arbres, "lointains": func(o): v.get_node("Lointains").visible = o,
		"rochers et bois": func(o): v.scans.visible = o, "blé": func(o): pa.ble.visible = o, "sol": func(o): monde.terrain.visible = o, "buissons": func(o): for n in v.get_children(): if not n is Arbre and n.name.begins_with("Buissons"): n.visible = o,
		"ombre des arbres": ombre.call(v, func(n): return n.get_parent() is Arbre), "ombre des plantes": ombre.call(v.flore, func(_n): return true), "ombre du reste": ombre.call(v, func(n): return not n.get_parent() is Arbre and not v.flore.is_ancestor_of(n)), "ombre du blé": ombre.call(pa.ble, func(_n): return true)}
	for lacet in [0.0]:
		vue.lacet = lacet
		var tout := 0.0
		for nom: String in l:
			l[nom].call(false)
			for i in 3: await process_frame
			var n := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6; var d := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			l[nom].call(true)
			if nom == "tout": tout = n; print("vers %.1f : %.2f M triangles, %d dessins" % [lacet, n, d])
			else: print("   %-18s %.2f M" % [nom, tout - n])
	quit()
