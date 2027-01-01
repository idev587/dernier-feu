extends SceneTree
## Cherche ce qui fait une saccade quand on ne fait rien : ouvre une sauvegarde et chronomètre chaque image.   gdl /jeu --fixed-fps 60 -s res://essai/pics.gd -- sa_partie14 100
var monde: Node
func _initialize() -> void:
	Touches.essai = true; Fluidite.actif = false
	var a := OS.get_cmdline_user_args()
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://.essais/%s.save" % a[0]), ProjectSettings.globalize_path(Partie.FICHIER))
	monde = load("res://monde/monde.tscn").instantiate(); root.add_child(monde)
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for i in 200: await process_frame
	print("place ", monde.personnage.global_position, "  colis dans ", monde.partie.largage.reste, "  prochaine étoile ", monde.partie.meteores.prochaine)
	var l := []; var t0 := Time.get_ticks_usec(); var n := int(a[1]) * 60
	for i in n:
		await process_frame
		var t := Time.get_ticks_usec(); var ms := (t - t0) / 1000.0; t0 = t
		l.append(ms)
		if ms > 12.0: print("%6.1f s  %5.1f ms   colis %.1f   %s" % [i / 60.0, ms, monde.partie.largage.reste, Fluidite._travaux.keys().filter(func(k): return Fluidite._travaux[k] > 3.0)]); Fluidite._travaux.clear()
	l.sort(); print("médiane %.2f ms, 99 %% %.2f, pire %.2f" % [l[n / 2], l[int(n * .99)], l[-1]])
	Partie.sauve = false; DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	quit()
