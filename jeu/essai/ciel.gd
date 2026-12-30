extends SceneTree
## Photographie le ciel tout seul, dans plusieurs directions.   gd /jeu -s res://essai/ciel.gd -- 1024 "170,14 80,14 -10,14 260,30"
func _initialize() -> void:
	joue()

func joue() -> void:
	var a := OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	var n := Nuages.installe(self, int(a[0]))
	n.fige = true
	await n.pret
	print("cartes prêtes ", Time.get_ticks_msec() - t0)
	n._en_cours = -1
	if a.size() > 2: n.temps = float(a[2])
	var m := Node3D.new(); root.add_child(m)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-46, 128, 0); m.add_child(l)
	var mat := ShaderMaterial.new(); mat.shader = load("res://monde/ciel/ciel.gdshader")
	for i in 3: mat.set_shader_parameter("carte_%d" % i, n.textures()[i])
	var c := Sky.new(); c.sky_material = mat; c.radiance_size = Sky.RADIANCE_SIZE_32
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = c
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 0.80; e.tonemap_white = 7.0
	e.adjustment_enabled = true; e.adjustment_contrast = 1.03; e.adjustment_saturation = 0.98
	e.glow_enabled = true; e.glow_intensity = 0.35; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var w := WorldEnvironment.new(); w.environment = e; m.add_child(w)
	var cam := Camera3D.new(); cam.fov = 70; m.add_child(cam)
	var i := 0
	for v in a[1].split(" "):
		var q := v.split_floats(",")
		cam.rotation_degrees = Vector3(q[1], q[0], 0)
		for k in 2: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("/jeu/.essais/ciel_%d.jpg" % i, 0.93); i += 1
	n.textures()[0].get_image().save_exr("/jeu/.essais/carte.exr")
	print("fini ", Time.get_ticks_msec() - t0)
	quit()
