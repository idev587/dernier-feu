extends SceneTree
## Le vrai démarrage, avec la surveillance de la fluidité et son banc d'essai (coupés dans les autres essais) :
##   gdl /jeu --fixed-fps 60 -s res://essai/banc.gd   (sans images : vérifie que tout s'enchaîne ; avec gd, très long)
## Prend aussi deux photos : en vol, et le menu de pause.

func _initialize() -> void:
	Partie.sauve = false
	Touches.essai = true
	DirAccess.remove_absolute("user://banc.txt")
	DirAccess.remove_absolute("user://fluidite.txt")
	var monde: Node = load("res://monde/monde.tscn").instantiate()
	root.add_child(monde)
	while not FileAccess.file_exists("user://banc.txt"):
		await process_frame
	print(FileAccess.get_file_as_string("user://banc.txt"))
	var p: Personnage = monde.get_node("Personnage")
	p.vole(true)
	p.global_position.y += 45.0
	p.get_node("Vue").tangage = -0.25
	for i in 6:
		await process_frame
	photo("vol")
	monde.get_node("Fluidite").note()
	monde.get_node("Fluidite")._temps.append(16.0)
	monde.get_node("Fluidite").note()
	print(FileAccess.get_file_as_string("user://fluidite.txt") if FileAccess.file_exists("user://fluidite.txt") else "pas de fluidite.txt")
	for n in monde.get_children():
		if n is Pause:
			n.arrete()
			for k in 3:
				await process_frame
			photo("pause")
			n.reprend()
	await create_timer(9.0).timeout
	print("écrans noirs restants : ", monde.get_node("Fluidite").get_child_count())
	print("FIN")
	quit()


func photo(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_jpg("/jeu/.essais/%s.jpg" % nom, 0.92)
