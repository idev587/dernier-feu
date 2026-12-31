extends SceneTree
## Les déplacements : passer un petit obstacle, grimper sur un rebord, glisser, s'accroupir sous une poutre, plonger.
##   gdl /jeu --fixed-fps 60 -s res://essai/bouge.gd
var p: Personnage
var mauvais := 0

func _initialize() -> void:
	Touches.essai = true; Vie.invincible = true
	bloc(Vector3(0, -0.5, 0), Vector3(200, 1, 200))
	bloc(Vector3(0, 0.2, -6), Vector3(3, 0.4, 3))            # une marche de 40 cm
	bloc(Vector3(10, 0.75, -6), Vector3(3, 1.5, 3))          # un rocher de 1,5 m
	bloc(Vector3(20, 1.5, -6), Vector3(3, 3.0, 3))           # un mur de 3 m
	bloc(Vector3(30, 1.95, -9), Vector3(4, 1.2, 4))          # une poutre à 1,35 m du sol
	bloc(Vector3(50, 1.0, -6), Vector3(3, 2.0, 3))           # un rebord de 2 m
	p = load("res://personnage/personnage.tscn").instantiate(); root.add_child(p)
	await attends(0.4)
	Input.action_press("avance")
	print("marche atteinte en %.2f s" % await temps_pour(func() -> bool: return p.vitesse_au_sol() > 4.6))
	await va(Vector3(0, 0.05, -2)); Input.action_press("avance"); await attends(1.1)
	verifie("passe une marche de 40 cm", p.global_position.z < -5.5, p.global_position)
	await va(Vector3(10, 0.05, -2.5)); Input.action_press("avance"); await attends(0.5)
	verifie("un rocher de 1,5 m l'arrête", p.global_position.z > -4.6 and p.global_position.y < 0.2, p.global_position)
	Input.action_press("sauter"); await attends(0.8); Input.action_release("sauter")
	verifie("et Espace le fait grimper dessus", p.global_position.y > 1.4, p.global_position)
	await va(Vector3(50, 0.05, -2.5)); Input.action_press("avance"); await attends(0.4); Input.action_press("sauter"); await attends(1.0); Input.action_release("sauter")
	verifie("rebord de 2 m", p.global_position.y > 1.9, p.global_position)
	await va(Vector3(20, 0.05, -2.5)); Input.action_press("avance"); await attends(0.4); Input.action_press("sauter"); await attends(1.4); Input.action_release("sauter")
	verifie("un mur de 3 m ne se grimpe pas", p.global_position.y < 1.2, p.global_position)
	await va(Vector3(30, 0.05, -1)); Input.action_press("avance"); Input.action_press("courir"); await attends(0.75); Input.action_press("descendre"); await attends(0.10)
	verifie("glissade", p.en_glissade, p.vitesse_au_sol())
	await attends(0.55)
	verifie("il passe sous la poutre", p.global_position.z < -7.0, p.global_position)
	Input.action_release("descendre"); Input.action_release("courir"); await attends(0.1)
	verifie("il reste baissé dessous", p.baisse or p.global_position.z < -11.4, p.global_position)
	await attends(2.5)
	verifie("et se relève après", not p.baisse and p.global_position.z < -11.0, p.global_position)
	await va(Vector3(40, 0.05, 0)); await attends(0.3); Input.action_press("descendre"); await attends(0.3)
	var vue: Vue = p.get_node("Vue")
	verifie("accroupi", p.baisse and vue.camera.position.y < 1.1, vue.camera.position.y)
	Input.action_release("descendre"); await attends(0.5)
	verifie("debout", not p.baisse and vue.camera.position.y > 1.6, vue.camera.position.y)
	print("=== TOUT EST BON" if mauvais == 0 else "=== %d PROBLÈMES" % mauvais)
	quit()

func temps_pour(vrai: Callable) -> float:
	var t := 0.0
	while not vrai.call() and t < 3.0:
		await physics_frame
		t += 1.0 / 120.0
	return t

func verifie(quoi: String, bon: bool, detail: Variant) -> void:
	if not bon: mauvais += 1
	print("%s  %s   (%s)" % ["ok " if bon else "NON", quoi, detail])

func attends(s: float) -> void:
	for i in int(s * 120.0): await physics_frame

func va(ou: Vector3) -> void:
	for a in ["avance", "courir", "sauter", "descendre"]: Input.action_release(a)
	p.global_position = ou; p.velocity = Vector3.ZERO
	await attends(0.3)

func bloc(ou: Vector3, taille: Vector3) -> void:
	var b := StaticBody3D.new(); var f := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = taille; f.shape = s; b.add_child(f); b.position = ou; root.add_child(b)
