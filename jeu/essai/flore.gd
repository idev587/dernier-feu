extends SceneTree
## Vérifie la flore sans images : combien de plantes par biome, et le temps de calcul.   gdl /jeu -s res://essai/flore.gd
func _initialize() -> void:
	Carte.charge()
	var f := Flore.new()
	root.add_child(f)
	await process_frame
	for lieu: Array in [["départ", 416, -81], ["forêt", -740, 60], ["automne", 700, -520], ["savane", -700, -560], ["fleurs", 650, 190], ["neige", 600, 680], ["plaine", -160, -200], ["étang", 530, -200], ["plage", 0, -1010]]:
		var p := Vector3(lieu[1], Carte.hauteur(lieu[1], lieu[2]) + 1.6, lieu[2])
		var t := Time.get_ticks_msec()
		f.finis(p)
		var pres := {}
		var total := 0
		for v in f._pres.size():
			if f._pres[v].visible:
				var e: String = Flore._noms[v].left(Flore._noms[v].rfind("_"))
				pres[e] = pres.get(e, 0) + f._pres[v].multimesh.instance_count
		for c in f._carreaux.values():
			if c.noeud: total += c.noeud.multimesh.instance_count
		print("%-8s %5d ms  %3d carreaux  %5d photos  mémoire %d Mo  de près : %s" % [lieu[0], Time.get_ticks_msec() - t, f._carreaux.size(), total, OS.get_static_memory_usage() / 1048576, pres])
		await process_frame
		await process_frame
	f.free()
	quit()
