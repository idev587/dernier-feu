extends SceneTree
## Combien de temps pour calculer un carreau de plantes (le test tourne sur un petit processeur).
func _init():
	Carte.charge()
	Flore.variantes()
	var f := Flore.new()
	for q in [Vector2(-190,-10), Vector2(-740,60), Vector2(740,-600), Vector2(96,-352)]:
		var t := Time.get_ticks_usec(); var p := 0; var par := {}
		var photos := PackedFloat32Array()
		for j in 10:
			for i in 10:
				f.pousse(Vector2i(q / 8.0) + Vector2i(i, j), photos, par, false, Vector2(1e6, -1e6))
		var t2 := Time.get_ticks_usec(); var loin := PackedFloat32Array()
		for j in 10:
			for i in 10:
				f.pousse(Vector2i(q / 8.0) + Vector2i(i, j), loin, {}, true, Vector2(1e6, -1e6))
		print(q, "  ", (t2 - t) / 100, " µs par carreau, ", photos.size() / 16, " plantes ; loin ", (Time.get_ticks_usec() - t2) / 100, " µs, ", loin.size() / 16)
	f.free()
	quit()
