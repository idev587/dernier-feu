extends SceneTree
## Enregistre ce que le joueur entend, dans plusieurs situations : jeu/.essais/son_<nom>.wav. À mesurer ensuite avec atelier/outils/ecoute.py.
##   gdl /jeu -s res://essai/ecoute.gd [-- foret,hache]        (pas de --fixed-fps : le son se joue en temps réel)
var monde: Node
var p: Personnage
var vue: Vue
var partie: Partie
var bande := AudioEffectRecord.new()

func _initialize() -> void:
	Fluidite.actif = false; Touches.essai = true; Partie.sauve = false; Vie.invincible = true
	Engine.max_fps = 60
	monde = load("res://monde/monde.tscn").instantiate(); root.add_child(monde)
	await process_frame
	p = monde.get_node("Personnage"); vue = p.get_node("Vue"); partie = monde.partie
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioServer.add_bus_effect(0, bande)
	for q: Dictionary in Schemas.LISTE: partie.progres.connus[q.cle] = true
	Journee.arrete = true; Journee.heure = 11.0
	await attends(1.0)
	var a := OS.get_cmdline_user_args()
	for nom: String in (a[0].split(",") if not a.is_empty() else PackedStringArray(["plaine", "foret", "course", "hache", "pioche", "cueille", "riviere", "cascade", "mer", "nuit", "montagne", "pluie", "sous_l_eau", "maison", "explosion"])):
		await call(nom)
	quit()

func attends(s: float) -> void: await create_timer(s).timeout

func garde(nom: String, duree: float, action := Callable()) -> void:
	bande.set_recording_active(true)
	if action.is_valid(): action.call()
	await attends(duree)
	bande.set_recording_active(false)
	var w := bande.get_recording()
	if w: w.save_to_wav("res://.essais/son_%s.wav" % nom)
	print(nom, "  sols : ", monde.oreilles.pas_entendus, "  nappes : ", monde.oreilles._forces.keys().filter(func(k): return monde.oreilles._forces[k] > 0.05).map(func(k): return "%s %.2f" % [k, monde.oreilles._forces[k]]), "  eau : ", monde.oreilles._sources.keys().filter(func(k): return monde.oreilles._sources[k].playing).map(func(k): return "%s à %d m" % [k, monde.oreilles._sources[k].global_position.distance_to(p.global_position)]))
	monde.oreilles.pas_entendus.clear()

func vas(x: float, z: float, lacet := 0.0) -> void:
	partie.va(Vector3(x, maxf(Carte.hauteur(x, z), Carte.eau(x, z)) + 0.1, z)); vue.lacet = lacet; vue.tangage = 0.0
	await attends(4.5)                       # le temps que les ambiances montent

func marche(oui: bool, vite := false) -> void:
	if oui: Input.action_press("avance")
	else: Input.action_release("avance")
	if vite: Input.action_press("courir")
	else: Input.action_release("courir")

func cherche(quoi: Callable) -> Vector2:
	for r in range(0, 1300, 20):
		for k in 24:
			var v := Vector2(cos(k * TAU / 24), sin(k * TAU / 24)) * r
			if quoi.call(v.x, v.y): return v
	return Vector2.ZERO

func plaine() -> void:
	var v := cherche(func(x, z): return Carte.sous_bois(x, z) < 0.1 and Carte.sous_les_arbres(x, z) < 0.1 and Carte.hauteur(x, z) > 20 and Carte.hauteur(x, z) < 60 and Carte.eau(x, z) < 0 and Carte.normale(x, z).y > 0.98)
	await vas(v.x, v.y); await garde("plaine", 8.0); marche(true); await garde("plaine_marche", 6.0); marche(false)
func foret() -> void:
	var v := cherche(func(x, z): return Carte.sous_bois(x, z) > 0.8 and Carte.hauteur(x, z) > 20 and Carte.eau(x, z) < 0 and Carte.normale(x, z).y > 0.97)
	await vas(v.x, v.y); await garde("foret", 8.0); marche(true); await garde("foret_marche", 6.0); marche(false)
func course() -> void: marche(true, true); await garde("course", 5.0); marche(false)
func hache() -> void: await arbre("hache")
func arbre(outil: String) -> void:
	partie.inventaire.sac.ajoute(outil, 1)
	for i in 45:
		if partie.inventaire.sac.cases[i] != null and partie.inventaire.sac.cases[i].quoi == outil and partie.inventaire.choisi != i: partie.utilise(i); break
	for q in partie.vegetation.plants:
		if q.espece == "chene" and Carte.normale(q.place.x, q.place.z).y > 0.97:
			await vas(q.place.x + 1.5, q.place.z); regarde(q.place + Vector3.UP * 1.4); break
	await garde(outil, 13.0, func() -> void: vue.frappe._tenu = true); vue.frappe._tenu = false
func regarde(ou: Vector3) -> void:
	var d := ou - (p.global_position + Vector3.UP * Vue.YEUX); vue.lacet = atan2(-d.x, -d.z); vue.tangage = atan2(d.y, Vector2(d.x, d.z).length())
func pioche() -> void:
	await garde("pioche", 5.0, func() -> void:
		for i in 5:
			Sons.joue(p, "pic", p.global_position + Vector3(0, 1, -1.6)); await attends(0.8)
		Sons.joue(p, "eboule", p.global_position + Vector3(0, 1, -1.6)))
func cueille() -> void:
	await garde("cueille", 7.0, func() -> void:
		for i in 4:
			Sons.joue(p, "cueille", p.global_position + Vector3(0, 0.3, -1.2)); await attends(0.35)
			for k in 3: Sons.joue_ici(p, "pop_doux", -2.5 * k); await attends(0.04)
			await attends(0.4)
		for s in ["planche", "pierre", "pop_bois", "pop_pierre", "pop_metal", "boire"]: Sons.joue_ici(p, s); await attends(0.5))
func riviere() -> void: await vas(219.0, 145.0); await garde("riviere", 6.0)
func cascade() -> void: await vas(30.0, 330.0); await garde("cascade", 6.0)
func mer() -> void:
	var v := cherche(func(x, z): return Carte.hauteur(x, z) < 1.5 and Carte.hauteur(x, z) > 0.6 and Carte.sable(x, z) > 0.6 and Vector2(x, z).length() > 700)
	await vas(v.x, v.y); await garde("mer", 6.0); marche(true); await garde("mer_marche", 4.0); marche(false)
func nuit() -> void:
	Journee.heure = 1.0; monde.journee.saute(); plaine_(); await attends(6.0); await garde("nuit", 8.0); Journee.heure = 11.0
func plaine_() -> void: partie.va(Carte.arrivee)
func montagne() -> void:
	var v := cherche(func(x, z): return Carte.neige(x, z) > 0.8 and Carte.normale(x, z).y > 0.93)
	await vas(v.x, v.y); await attends(3.0); await garde("montagne", 6.0); marche(true); await garde("montagne_marche", 5.0); marche(false)
func pluie() -> void:
	plaine_(); Journee.gris = 1.0; await attends(6.0); await garde("pluie", 8.0, func() -> void: await attends(1.0); Sons.joue_ici(p, "tonnerre")); Journee.gris = 0.0; await attends(1.0)
func sous_l_eau() -> void:
	var c: Array = Carte.infos.lac.centre; partie.va(Vector3(c[0], Carte.infos.lac.niveau - 4.0, c[1])); p.plonge = true; Input.action_press("descendre"); await attends(2.5); await garde("sous_l_eau", 6.0); Input.action_release("descendre")
func maison() -> void:
	plaine_(); await attends(3.0)
	await garde("maison", 13.0, func() -> void:
		for s in ["pose", "pose", "pose_pierre", "porte_ouvre", "porte_ferme", "coffre_ouvre", "fabrique_bois", "fabrique_pierre", "fabrique_tissu", "fabrique_metal", "pilon", "fabrique_cuisine", "ouvre", "clic", "ecrit", "page", "niveau"]: Sons.joue_ici(p, s); await attends(0.72))
func explosion() -> void: await garde("explosion", 6.0, func() -> void: Explosion.saute(partie, p.global_position + Vector3(0, 0, -9)))
