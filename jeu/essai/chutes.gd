extends Node3D
## Fait tomber chaque espèce plusieurs fois, sans images, et note comment elle se couche.
##   gdl /jeu --fixed-fps 60 res://essai/chutes.tscn
func _ready() -> void:
	await get_tree().process_frame
	var sol := StaticBody3D.new(); var f := CollisionShape3D.new(); f.shape = WorldBoundaryShape3D.new(); sol.add_child(f); add_child(sol)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.7, 500)
	var suivis := []
	var i := 0
	for e: String in Decor.fichiers(Decor.ARBRES):
		for t in 3:
			Decor.pose(self, e, Vector3(i * 30, 0, t * 30), t * 77.0)
			var a: Arbre = get_child(get_child_count() - 1)
			var vers := Vector3.RIGHT.rotated(Vector3.UP, t * 1.3)
			for k in 10: a.recoit_un_coup(a.global_position + Vector3.UP * 1.55 - vers * 0.6, vers)
			var s := {"e": e, "a": a, "v": vers, "c": a.chute, "sol": -1.0, "repos": -1.0, "pied_max": 0.0}
			a.chute.au_sol.connect(func() -> void: s.sol = Engine.get_physics_frames() / float(Engine.physics_ticks_per_second))
			suivis.append(s)
		i += 1
	var debut := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
	for n in Engine.physics_ticks_per_second * 14:
		await get_tree().physics_frame
		for s in suivis:
			if not is_instance_valid(s.c): continue
			var c: Chute = s.c
			var pied := c.to_global(Vector3(c.center_of_mass.x, c.hauteur, c.center_of_mass.z))
			if c.etape == Chute.Etape.TOMBE: s.pied_max = maxf(s.pied_max, pied.y - c.hauteur)
			if c.etape == Chute.Etape.COUCHE and s.repos < 0.0:
				s.repos = Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
				var y: Vector3 = c.global_basis.y
				var plat := Vector3(y.x, 0, y.z).normalized()
				print("%-10s impact %.2f s  repos %.2f s  incliné %3d°  dévie %4d°  pied avance %.2f  côté %.2f  haut %.2f  rebond pied %.2f  roule %3d°" % [s.e, s.sol - debut, s.repos - debut,
					roundi(rad_to_deg(asin(y.y))), roundi(rad_to_deg(plat.signed_angle_to(s.v, Vector3.UP))), (pied - s.a.global_position).dot(s.v), (pied - s.a.global_position).dot(s.v.cross(Vector3.UP)), pied.y, s.pied_max,
					roundi(rad_to_deg((c.global_basis * Basis(c.axe, -PI / 2 + asin(y.y)) ).get_rotation_quaternion().get_angle()))])
	for s in suivis:
		if s.repos < 0: print(s.e, " jamais au repos, impact ", s.sol - debut)
	get_tree().quit()
