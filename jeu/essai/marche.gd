extends SceneTree
## Se promène sans images : courir sur l'île, nager, abattre un arbre en pente. Mesure aussi le temps de calcul par image.
##   gdl /jeu --fixed-fps 60 -s res://essai/marche.gd
var monde: Node
var p: Personnage
var vue: Vue

func _initialize() -> void:
	Fluidite.actif = false
	Vie.invincible = true
	Partie.sauve = false
	monde = load("res://monde/monde.tscn").instantiate()
	var t := Time.get_ticks_msec()
	root.add_child(monde)
	await process_frame
	print("le monde s'ouvre en ", Time.get_ticks_msec() - t, " ms, ", monde.vegetation.plants.size(), " arbres, ", monde.vegetation.scans._instances.size(), " scans")
	p = monde.get_node("Personnage")
	vue = p.get_node("Vue")
	await attends(1.0)
	print("départ ", p.global_position.snappedf(0.1), " au sol ", p.au_sol, " écart avec le terrain ", snappedf(p.global_position.y - Carte.hauteur(p.global_position.x, p.global_position.z), 0.01))
	for cap: float in [158.0, 90.0, 20.0, 230.0, 300.0]:
		await cours(cap, 25.0)
	# dans le lac, puis jusqu'à la rive
	var l: Dictionary = Carte.infos.lac
	await va(l.centre[0], l.centre[1])
	await attends(3.0)
	print("dans le lac : nage ", p.nage, " profondeur ", snappedf(p.profondeur, 0.01), " yeux au-dessus de l'eau ", snappedf(vue.camera.global_position.y - l.niveau, 0.01))
	await cours(158.0, 40.0)
	# un arbre en pente, de chaque espèce
	for espece: String in Vegetation.ARBRES:
		if espece != "geant":                 # celui-là ne tombe pas
			await abats(espece)
	quit()


func attends(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame


func va(x: float, z: float) -> void:
	p.global_position = Vector3(x, maxf(Carte.hauteur(x, z), Carte.eau(x, z) - 1.2) + 0.3, z)
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	vue._process(0.0)
	monde.terrain.pose_les_solides(p.global_position)
	monde.vegetation.cherche(p.global_position)
	while not monde.vegetation._a_planter.is_empty(): monde.vegetation.plante(monde.vegetation._a_planter.pop_back())
	for i in 6: await process_frame
	monde.vegetation.cherche(p.global_position)
	while not monde.vegetation._a_planter.is_empty(): monde.vegetation.plante(monde.vegetation._a_planter.pop_back())


func cours(cap: float, duree: float) -> void:
	vue.lacet = deg_to_rad(cap)
	Input.action_press("avance")
	Input.action_press("courir")
	var debut := p.global_position
	var pire := 0.0
	var pires: Array[float] = []
	var sous := 0.0
	var en_l_air := 0
	var n := int(duree * 60.0)
	for i in n:
		var t := Time.get_ticks_usec()
		monde._process(0.0)
		pires.append((Time.get_ticks_usec() - t) / 1000.0)
		await process_frame
		sous = minf(sous, p.global_position.y - Carte.hauteur(p.global_position.x, p.global_position.z))
		if not p.au_sol and not p.nage: en_l_air += 1
		if i % 40 == 0 and p.vitesse_au_sol() < 1.0: Input.action_press("sauter")
		elif i % 40 == 3: Input.action_release("sauter")
	Input.action_release("avance")
	Input.action_release("courir")
	pires.sort()
	print("cap %3d : %4d m parcourus, arrivé %s, sous le sol %.2f m, en l'air %d %%, calcul par image : milieu %.2f ms, 99 %% %.1f ms, pire %.1f ms" % [cap, debut.distance_to(p.global_position), p.global_position.snappedf(0.1), sous, 100 * en_l_air / n, pires[n / 2], pires[int(n * 0.99)], pires[-1]])


func abats(espece: String) -> void:
	# le plus en pente parmi les 400 premiers de l'espèce
	var o := Carte.objets(espece)
	var choix := 0
	var pire := 0.0
	for i in range(0, mini(o.size(), 2000), 5):
		var pente := 1.0 - Carte.normale(o[i], o[i + 2]).y
		if pente > pire and pente < 0.12:
			pire = pente
			choix = i
	await va(o[choix] + 1.2, o[choix + 2])
	var a: Arbre = null
	for x in monde.vegetation.get_children():
		if x is Arbre and not x.has_meta("incassable") and x.coups_restants > 0 and (a == null or x.global_position.distance_to(p.global_position) < a.global_position.distance_to(p.global_position)): a = x
	var taille := a.global_basis.get_scale().x
	while a.coups_restants > 0:
		a.recoit_un_coup(a.global_position + Vector3(a.centre(1.2).w, 1.2, 0) * taille, Vector3.LEFT)
	var c := a.chute
	Chute.duree_tronc = 3.0
	var t := 0.0
	var bouge := 0.0
	var pos := Vector3.ZERO
	while is_instance_valid(c) and c.etape < Chute.Etape.TRONC and t < 25.0:
		await process_frame
		t += 1.0 / 60.0
	var ok := is_instance_valid(c)
	var bas := 0.0
	var haut := 0.0
	if ok:
		var g := c.to_global(Vector3(c._sommet.x, c._sommet.y, c._sommet.z) * c.taille)
		var pied := c.to_global(Vector3(0, c.hauteur, 0) * c.taille)
		bas = pied.y - Carte.hauteur(pied.x, pied.z)
		haut = g.y - Carte.hauteur(g.x, g.z)
		pos = g
	await attends(8.0)
	print("%-10s pente %2d°, taille %.2f : couché en %4.1f s, pied à %.2f m du sol, tête à %.2f m, à %.1f m de la souche, disparu ensuite : %s" % [espece, rad_to_deg(acos(1.0 - pire)), taille, t, bas, haut, pos.distance_to(Vector3(o[choix], o[choix + 1], o[choix + 2])), not is_instance_valid(c)])
