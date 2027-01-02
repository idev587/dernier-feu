extends SceneTree
func _init() -> void:
	for q: String in Objets.FICHES:
		if Objets.genre(q) == Objets.Genre.OUTIL or q.begins_with("fleche"):
			var n := Modeles.en_main(q)
			if n.mesh == null: print("RATÉ ", q)
			n.free()
		if not ResourceLoader.exists(Modeles.chemin(Objets.FICHES[q].get("modele", q))): print("sans modèle ", q)
	for q: String in Pieces.FICHES:
		if not ResourceLoader.exists(Modeles.chemin(q)) and Pieces.FICHES[q].get("modele", "") == "": print("pièce sans modèle ", q)
	print("fini"); quit()
