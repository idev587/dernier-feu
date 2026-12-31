extends SceneTree
## Combien coûte chaque action, en millisecondes de calcul sur le moment (une saccade se voit au-delà de 5 ms).
##   gdl /jeu --fixed-fps 60 -s res://essai/cout.gd
func _initialize() -> void:
	Fluidite.actif = false; Partie.sauve = false; Vie.invincible = true; Touches.essai = true
	var monde: Node = load("res://monde/monde.tscn").instantiate(); root.add_child(monde)
	await process_frame
	var pa: Partie = monde.partie; var vue: Vue = pa.joueur.get_node("Vue"); var fl: Flore = pa.vegetation.flore
	for i in 90: await process_frame
	pa.inventaire.sac.ajoute("planche", 3000); pa.inventaire.sac.ajoute("fibre", 1200); pa.inventaire.sac.ajoute("pierre", 400)
	var yeux := vue.camera.global_position
	var mesure := func(nom: String, f: Callable) -> void:
		var pire := 0.0; var total := 0.0
		for i in 6:
			var t := Time.get_ticks_usec(); f.call(i); monde._process(0.016); var ms := (Time.get_ticks_usec() - t) / 1000.0
			pire = maxf(pire, ms); total += ms
		print("%-34s moyenne %6.2f ms, pire %6.2f ms" % [nom, total / 6, pire])
	mesure.call("rien", func(_i): pass)
	mesure.call("cueillir une plante", func(i): var l := fl.autour(yeux + Vector3(i * 3, 0, 4), 6.0); if not l.is_empty(): fl.cueille([l[0].place]))
	mesure.call("faucher un cercle", func(i): var l := fl.autour(yeux + Vector3(i * 5 - 12, 0, 9), 1.6).map(func(q): return q.place); fl.cueille(l))
	mesure.call("cueillir un buisson", func(i): var l := pa.vegetation.buissons_autour(yeux + Vector3(i * 4 - 10, 0, 0), 30.0); if not l.is_empty(): pa.vegetation.cueille_un_buisson(l[0].cle, 9999.0))
	mesure.call("recevoir des planches", func(_i): pa.inventaire.ajoute("planche", 2))
	mesure.call("ouvrir le sac", func(_i): pa.fenetre.ouvre(); pa.fenetre._process(0.0); pa.fenetre.ferme())
	mesure.call("construction : une image", func(_i): pa.batir.ouvre(true); pa.batir.choisit(0); pa.batir._process(0.016))
	pa.batir.ouvre(false)
	for q in ["fondation", "parcelle", "feu", "coffre", "mur"]:
		mesure.call("poser : " + q, func(i):
			var c := Batiments.Choix.new(); c.place = Transform3D(Basis.IDENTITY, yeux + Vector3(i * 4 - 12, -1.5, 14 + ["fondation", "parcelle", "feu", "coffre", "mur"].find(q) * 5)); c.cle = ["sol", 0, 0, 0, 0]
			pa.batiments.pose(q, c))
	mesure.call("enregistrer la partie", func(_i): Partie.sauve = true; pa.enregistre(); Partie.sauve = false)
	mesure.call("montrer une culture", func(_i): var c: Culture = pa.batiments.libres.filter(func(x): return x.quoi == "parcelle")[0].culture; c.graine = "graine_ble"; c.age += 0.1; c.montre())
	quit()
