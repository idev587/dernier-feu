extends SceneTree
## Suit chaque sentier à pied, du début à la fin : on doit pouvoir monter en haut des montagnes sans sauter partout.
##   gdl /jeu --fixed-fps 60 -s res://essai/sentiers.gd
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
	var i := 0
	for s: Array in Carte.infos.sentiers:
		await suis(i, s)
		i += 1
	# tomber dans la lave : on doit revenir au bord
	var c: Vector3 = monde.volcan.centre
	p.global_position = c + Vector3(0, 6, 0)
	p.velocity = Vector3.ZERO
	for k in 240: await process_frame
	print("après la lave : ", p.global_position.snappedf(0.1), " à ", snappedf(Vector2(p.global_position.x - c.x, p.global_position.z - c.z).length(), 0.1), " m du centre")
	quit()


func suis(numero: int, s: Array) -> void:
	p.global_position = Vector3(s[0][0], maxf(Carte.hauteur(s[0][0], s[0][1]), Carte.eau(s[0][0], s[0][1]) - 1.2) + 0.3, s[0][1])
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	monde.terrain.pose_les_solides(p.global_position)
	for i in 4: await process_frame
	Input.action_press("avance")
	if numero >= 4: Input.action_press("courir")
	var sauts := 0
	var rates := 0
	var temps := 0.0
	for k in range(1, s.size()):
		var but := Vector2(s[k][0], s[k][1])
		var t := 0.0
		while Vector2(p.global_position.x, p.global_position.z).distance_to(but) > (1.3 if numero < 4 else 2.2):      # dans les lacets, on suit le chemin de près
			var d := but - Vector2(p.global_position.x, p.global_position.z)
			vue.lacet = atan2(-d.x, -d.y)
			t += 1.0 / 60.0
			if t > 3.0 and int(t * 60.0) % 60 == 0:
				Input.action_press("sauter")
				sauts += 1
				await process_frame
				Input.action_release("sauter")
			if t > 9.0:
				rates += 1
				print("   bloqué vers ", but, " à ", p.global_position.snappedf(0.1), " terrain ", snappedf(Carte.hauteur(p.global_position.x, p.global_position.z), 0.1))
				p.global_position = Vector3(but.x, Carte.hauteur(but.x, but.y) + 0.4, but.y)
				p.reset_physics_interpolation()
				break
			await process_frame
		temps += t
	Input.action_release("avance")
	Input.action_release("courir")
	print("sentier ", numero, " : ", s.size() * 8, " m en ", roundi(temps), " s, arrivé à ", snappedf(p.global_position.y, 1), " m de haut, sauts ", sauts, ", blocages ", rates)
