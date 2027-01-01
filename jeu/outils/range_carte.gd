extends SceneTree
## Range la carte (atelier/outils/carte.py) dans jeu/carte/carte.res : hauteurs, niveaux d'eau, plan des arbres et des rochers.
##   gdl /jeu -s res://outils/range_carte.gd
func _initialize() -> void:
	var d := "/atelier/carte/"
	var r := Resource.new()
	for nom: String in ["hauteurs", "niveaux", "plan"]:
		r.set_meta(nom, FileAccess.get_file_as_bytes(d + nom + ".f32"))
	r.set_meta("obstacles", FileAccess.get_file_as_bytes(d + "obstacles.bin"))      # un bit par demi-mètre : rocher ou tronc
	r.set_meta("infos", JSON.parse_string(FileAccess.get_file_as_string(d + "carte.json")))
	print(ResourceSaver.save(r, "res://carte/carte.res", ResourceSaver.FLAG_COMPRESS), " ", FileAccess.get_file_as_bytes("res://carte/carte.res").size() / 1024, " Ko")
	quit()
