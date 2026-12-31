extends SceneTree
## Photographie des modèles côte à côte, vite fait.  gd /jeu -s res://essai/etal.gd -- nom,nom,… hauteur recul [fichier]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.62, 0.70); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.80, 0.95); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = Color(1.0, 0.93, 0.82); s.light_energy = 2.2; s.shadow_enabled = true
	s.rotation_degrees = Vector3(-42, 38, 0); s.directional_shadow_max_distance = 30.0; root.add_child(s)
	var sol := MeshInstance3D.new(); sol.mesh = PlaneMesh.new(); sol.mesh.size = Vector2(80, 80); var g := StandardMaterial3D.new(); g.albedo_color = Color(0.30, 0.29, 0.25); sol.material_override = g; root.add_child(sol)
	var c := Camera3D.new(); c.fov = 32; root.add_child(c)
	var x := 0.0
	var long := 0.0
	var l := []
	for n in a[0].split(","):
		var m := MeshInstance3D.new(); m.mesh = Modeles.forme(n); var b := m.mesh.get_aabb(); root.add_child(m)
		long = maxf(long, b.size.y); l.append([m, b]); x += b.size.x * 1.12 + 0.02
	var p := -x / 2.0
	for q in l:
		q[0].position = Vector3(p - q[1].position.x, -minf(q[1].position.y, 0.0) if a.size() < 5 else 0.0, 0); p += q[1].size.x * 1.12 + 0.02
	var h := float(a[1]); var d := float(a[2])
	c.look_at_from_position(Vector3(d * 0.35, h + d * 0.42, d), Vector3(0, h, 0))
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.essais/etal%s.jpg" % (a[3] if a.size() > 3 else ""), 0.92)
	quit()
