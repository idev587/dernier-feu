extends SceneTree
## Combien de triangles à chaque version allégée d'un modèle.  gdl /jeu -s res://essai/lods.gd
func _init() -> void:
	for n in ["plant_ble", "plant_mais", "plant_carotte", "plant_patate", "plant_baies", "mur", "toit", "fondation", "mur_fenetre", "lit", "coffre", "feu", "barriere", "parcelle", "compost", "torche"]:
		var m := Modeles.forme(n); var l := []
		for s in m.get_surface_count():
			var d := RenderingServer.mesh_get_surface(m.get_rid(), s)
			var q := [d.index_count / 3]
			for x in d.get("lods", []): q.append([x.index_data.size() / (2 if d.vertex_count <= 65535 else 4) / 3, snappedf(x.edge_length, 0.001)])
			l.append(q)
		print(n, " ", l)
	quit()
