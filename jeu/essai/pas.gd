extends SceneTree
## Mesure les déplacements, sans images : départ, arrêt, pentes, et si les yeux tressautent sur les bosses.
##   gdl /jeu --fixed-fps 60 -s res://essai/pas.gd
var monde: Node
var p: Personnage
var vue: Vue


func _initialize() -> void:
	Fluidite.actif = false
	Vie.invincible = true
	Partie.sauve = false
	monde = load("res://monde/monde.tscn").instantiate()
	root.add_child(monde)
	await process_frame
	p = monde.get_node("Personnage")
	vue = p.get_node("Vue")
	await attends(1.0)
	await depart("marche", false)
	await depart("sprint", true)
	await demi_tour()
	# des lignes droites sur plusieurs terrains : plaine, collines, montée de la montagne
	for l in [["plaine", -170.0, -210.0, 158.0], ["collines", 774.0, 197.0, 90.0], ["descente", 774.0, 197.0, 270.0], ["pré", 416.0, -81.0, 158.0]]:
		await ligne(l[0], l[1], l[2], l[3], false)
		await ligne(l[0], l[1], l[2], l[3], true)
	quit()


func attends(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame


func touche(nom: String, oui: bool) -> void:
	if oui: Input.action_press(nom)
	else: Input.action_release(nom)


func depart(nom: String, vite: bool) -> void:
	vue.lacet = deg_to_rad(158.0)
	touche("courir", vite)
	touche("avance", true)
	var max_v := Personnage.COURSE if vite else Personnage.MARCHE
	var t50 := -1.0
	var t95 := -1.0
	for i in 150:
		await process_frame
		var v := p.vitesse_au_sol()
		if t50 < 0.0 and v > max_v * 0.5: t50 = i / 60.0
		if t95 < 0.0 and v > max_v * 0.95: t95 = i / 60.0
	var debut := p.global_position
	touche("avance", false)
	touche("courir", false)
	var t := 0.0
	while p.vitesse_au_sol() > 0.05 and t < 3.0:
		await process_frame
		t += 1.0 / 60.0
	print("%-8s moitié de la vitesse en %.2f s, pleine vitesse en %.2f s ; arrêt en %.2f s et %.2f m" % [nom, t50, t95, t, debut.distance_to(p.global_position)])
	await attends(0.5)


func demi_tour() -> void:
	touche("droite", true)
	await attends(1.5)
	touche("droite", false)
	touche("gauche", true)
	var t := 0.0
	while p.velocity.dot(vue.global_basis.x) > -Personnage.MARCHE * 0.9 and t < 3.0:
		await process_frame
		t += 1.0 / 60.0
	touche("gauche", false)
	print("changer de côté : %.2f s" % t)
	await attends(0.6)


func ligne(nom: String, x: float, z: float, cap: float, vite: bool) -> void:
	p.global_position = Vector3(x, Carte.hauteur(x, z) + 0.2, z)
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	monde.terrain.pose_les_solides(p.global_position)
	await attends(0.6)
	vue.lacet = deg_to_rad(cap)
	touche("courir", vite)
	touche("avance", true)
	await attends(1.0)
	var ys: Array[float] = []
	var corps: Array[float] = []
	var vs := 0.0
	var air := 0
	var debut := p.global_position
	for i in 480:
		await process_frame
		ys.append(vue.camera.global_position.y)
		corps.append(p.get_global_transform_interpolated().origin.y)
		vs += p.vitesse_au_sol()
		if not p.au_sol: air += 1
	touche("avance", false)
	touche("courir", false)
	print("%-9s %-7s vitesse %.2f m/s, dénivelé %+.1f m, en l'air %d %%, tressaut du corps %.2f, des yeux %.2f (m/s², moyenne) pire %.0f" % [nom, "sprint" if vite else "marche", vs / 480.0, p.global_position.y - debut.y, 100 * air / 480, rugosite(corps), rugosite(ys), pire(ys)])
	await attends(0.5)


## accélération verticale moyenne : plus c'est grand, plus l'image tremble
func rugosite(y: Array[float]) -> float:
	var s := 0.0
	for i in range(1, y.size() - 1): s += absf(y[i + 1] - 2.0 * y[i] + y[i - 1]) * 3600.0
	return s / (y.size() - 2)


func pire(y: Array[float]) -> float:
	var s := 0.0
	for i in range(1, y.size() - 1): s = maxf(s, absf(y[i + 1] - 2.0 * y[i] + y[i - 1]) * 3600.0)
	return s
