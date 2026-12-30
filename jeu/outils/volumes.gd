extends SceneTree
## Range les volumes de bruit des nuages (sources/*.raw, faits par atelier/outils/nuages.py) dans monde/ciel/.
##   gdl /jeu -s res://outils/volumes.gd

func _initialize() -> void:
	for nom: String in ["formes", "details"]:
		var r := Resource.new()
		r.set_meta("cote", 128 if nom == "formes" else 64)
		r.set_meta("octets", FileAccess.get_file_as_bytes("res://sources/%s.raw" % nom))
		var chemin := "res://monde/ciel/%s.res" % nom
		var e := ResourceSaver.save(r, chemin, ResourceSaver.FLAG_COMPRESS)
		print(chemin, " ", e, " ", FileAccess.get_file_as_bytes(chemin).size() / 1024, " Ko")
	quit()
