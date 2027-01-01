extends SceneTree
## Photographie des feux d'artifice, sans charger l'île.  gd /jeu --windowed --resolution 960x540 --fixed-fps 60 -s res://essai/artifices.gd
func _initialize() -> void:
	await process_frame
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.014, 0.035); e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.glow_enabled = true; e.glow_intensity = 0.5; e.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var c := Camera3D.new(); root.add_child(c); c.fov = 75; c.far = 900; c.position = Vector3(0, 2, 0); c.rotation_degrees = Vector3(28, 0, 0)
	var sol := MeshInstance3D.new(); sol.mesh = PlaneMesh.new(); sol.mesh.size = Vector2(300, 300); var g := StandardMaterial3D.new(); g.albedo_color = Color(0.25, 0.28, 0.18); sol.material_override = g; root.add_child(sol)
	var partie := Partie.new(); partie.monde = Node3D.new(); root.add_child(partie.monde)
	var l: Array[Image] = []
	for k in 6:
		printerr("k ", k)
		seed(k * 7 + 1)
		var a := Artifice.lance(partie, Vector3(0, 45, -75)); a._monte = 0.0; a._vitesse = Vector3.ZERO
		for i in [12, 50, 110][k % 3]: await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image(); im.resize(640, 360); l.append(im); printerr("photo"); a.queue_free()
		for i in 5: await process_frame
	var t := Image.create(1920, 720, false, l[0].get_format())
	for k in 6: t.blit_rect(l[k], Rect2i(0, 0, 640, 360), Vector2i(k % 3 * 640, k / 3 * 360))
	t.save_jpg("res://.essais/artifices.jpg", 0.9); quit()
