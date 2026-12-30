extends Node3D
## Fait tomber chaque espèce plusieurs fois, sans images, et note comment le tronc nu se pose.
##   gdl /jeu --fixed-fps 60 res://essai/chutes.tscn
func _ready() -> void:
	await get_tree().process_frame
	Chute.duree_tronc = 2.0
	var sol := StaticBody3D.new(); var f := CollisionShape3D.new(); f.shape = WorldBoundaryShape3D.new(); sol.add_child(f); add_child(sol)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.7, 500)
	var suivis := []
	var i := 0
	var ips := float(Engine.physics_ticks_per_second)
	for e: String in Decor.fichiers(Decor.ARBRES):
		for t in 3:
			Decor.pose(self, e, Vector3(i * 30, 0, t * 30), t * 77.0)
			var a: Arbre = get_child(get_child_count() - 1)
			var vers := Vector3.RIGHT.rotated(Vector3.UP, t * 1.3)
			for k in Arbre.COUPS: a.recoit_un_coup(a.global_position + Vector3.UP * 1.55 - vers * 0.6, vers)
			var s := {"e": e, "a": a, "v": vers, "c": a.chute, "sol": -1.0, "couche": -1.0, "vite": 0.0, "fini": false, "tronc": -1.0}
			a.chute.au_sol.connect(func() -> void: s.sol = Engine.get_physics_frames() / ips)
			suivis.append(s)
		i += 1
	var debut := Engine.get_physics_frames() / ips
	for n in int(ips) * 24:
		await get_tree().physics_frame
		var t := Engine.get_physics_frames() / ips
		for s in suivis:
			if not is_instance_valid(s.c):
				if not s.fini:
					s.fini = true
					print("%-10s parti à %.1f s, souche partie : %s" % [s.e, t - debut, not is_instance_valid(s.a) or s.a.is_queued_for_deletion()])
				continue
			var c: Chute = s.c
			if c.etape == Chute.Etape.COUCHE and s.couche < 0: s.couche = t
			if c.etape == Chute.Etape.PERD_SES_BRANCHES: s.vite = maxf(s.vite, c.linear_velocity.length())
			if c.etape == Chute.Etape.TRONC and s.tronc < 0:
				s.tronc = t
				var pc: Vector4 = s.a.centre(c.hauteur)
				var p: Vector3 = c.to_global(Vector3(pc.x, pc.y, pc.z)); var h: Vector3 = c.to_global(Vector3(c._sommet.x, c._sommet.y, c._sommet.z))
				var y := (h - p).normalized()
				print("%-10s impact %.2f  couché %.2f  tronc posé %.2f | long %.2f  incliné %3d°  pied à %.2f (rayon %.2f)  bout à %.2f (rayon %.2f)  dévie %3d°  avance %.2f  vitesse max %.2f" % [s.e, s.sol - debut, s.couche - debut, t - debut, p.distance_to(h), roundi(rad_to_deg(asin(y.y))), p.y, pc.w, h.y, c._sommet.w, roundi(rad_to_deg(Vector3(y.x, 0, y.z).normalized().signed_angle_to(s.v, Vector3.UP))), (p - s.a.global_position).dot(s.v), s.vite])
	for s in suivis:
		if not s.fini: print(s.e, " JAMAIS parti, étape ", s.c.etape)
	get_tree().quit()
