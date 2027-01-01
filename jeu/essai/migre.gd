extends SceneTree
## Une vraie partie d'une ancienne version (jeu/.essais/sa_partie.save) s'ouvre-t-elle bien ? Rien ne doit se perdre.
func _initialize() -> void:
	Fluidite.actif = false; Touches.essai = true; Vie.invincible = true
	DirAccess.copy_absolute("res://.essais/sa_partie.save", Partie.FICHIER)
	var vieux := Partie.lis()
	var monde = load("res://monde/monde.tscn").instantiate(); root.add_child(monde); await process_frame
	var partie: Partie = monde.partie; var g := partie.progres
	print("avant : version ", vieux.version, " niveau ", vieux.progres.niveau, " xp ", vieux.progres.xp, " temps ", vieux.temps, " fait ", vieux.fait)
	print("après : niveau ", g.niveau, " points ", g.points, " schémas ", g.savoir, " connus ", g.connus.keys())
	print("sac : ", partie.inventaire.sac.donnees(), "  objectif : ", partie.objectif())
	print("place ", monde.get_node("Personnage").global_position, " / ", vieux.place, "  pièces ", partie.batiments.toutes().map(func(p): return p.quoi), " / ", vieux.batiments)
	for i in 330: await process_frame
	print("guide : ", partie.betes.guide(), "  repères ", partie.reperes().size())
	print("annonce : ", partie.tableau._annonce.get_children().map(func(l): return l.text) if is_instance_valid(partie.tableau._annonce) else "aucune")
	partie.enregistre(true); var d := Partie.lis(); print("ré-enregistré : ", d.version, " ", d.progres.niveau, " ", d.progres.connus)
	Partie.sauve = false
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	quit()
