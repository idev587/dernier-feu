extends "res://essai/ferme.gd"
## Le joueur saute d'un troupeau à l'autre, sans arrêt : chasse aux plantages rares (fils d'arrière-plan, corps créés et rendus, sauvegardes).
##   gdl /jeu --fixed-fps 60 -s res://essai/ronde.gd -- [tours] [sans : rien,sauve,flore,bruit]

func _initialize() -> void:
	Fluidite.actif = false; Touches.essai = true
	await ouvre()
	Partie.sauve = true; partie.vie.invincible = true; b = partie.betes
	var a := OS.get_cmdline_user_args(); var tours := int(a[0]) if a.size() > 0 else 3; var sans := a[1].split(",") if a.size() > 1 else PackedStringArray()
	for tour in tours:
		for t in b.troupeaux:
			partie.va(Vector3(t.centre.x + 14, Carte.hauteur(t.centre.x + 14, t.centre.z) + 0.2, t.centre.z))
			await attends(1.2)
			if not "sauve" in sans: partie.enregistre()
			await attends(1.3)
			if not "bruit" in sans:
				for q in b.animaux: if q.bete != null: q.bete.fuis(partie.joueur.global_position) if q.bete.has_method("fuis") else null
			await attends(1.0)
		print("tour ", tour)
	Partie.sauve = false; print("=== TOUT EST BON"); quit()
