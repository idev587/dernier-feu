extends SceneTree
## Vérifie que tous les scripts se compilent.  gdl /jeu -s res://essai/compile.gd
func _init() -> void:
	for d in ["survie", "interface", "personnage", "monde", "monde/carte", "monde/ciel", "essai"]:
		for f in DirAccess.get_files_at("res://" + d):
			if f.ends_with(".gd") and f != "compile.gd":
				var s: GDScript = load("res://%s/%s" % [d, f])
				if s == null or not s.can_instantiate() and not s.is_abstract(): print("RATÉ ", d, "/", f)
	print("fini"); quit()
