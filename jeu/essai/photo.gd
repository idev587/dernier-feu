extends SceneTree
# Joue une petite partie toute seule et prend des photos. godot --fixed-fps 60 -s res://essai/photo.gd -- "scénario"
# scénario : actions séparées par des espaces : +avance -avance s0.5 (attendre) v10,20 (souris) p_nom (photo) i (infos)
func _initialize() -> void:
	joue()

func joue() -> void:
	RenderingServer.render_loop_enabled = false
	var monde: Node = load("res://monde/monde.tscn").instantiate()
	root.add_child(monde)
	await process_frame
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	monde.get_node('Ciel').environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	# ma machine d'essai n'a pas de carte graphique : on remplace les images compressées par les originales, plus rapides à lire
	var ms: ShaderMaterial = monde.get_node('Sol').material_override
	for n in ['mousse_couleur', 'mousse_relief', 'terre_couleur', 'terre_relief']: ms.set_shader_parameter(n, brute('monde/' + n))
	for n in ['peau', 'tissu']:
		var m: StandardMaterial3D = load('res://personnage/%s.tres' % n)
		m.albedo_texture = brute('personnage/%s_couleur' % n)
		m.normal_texture = brute('personnage/%s_relief' % n)
		if m.roughness_texture:
			m.roughness_texture = brute('personnage/peau_orm')
			m.ao_texture = m.roughness_texture
	var e: Environment = monde.get_node('Ciel').environment
	for x in OS.get_environment('SANS').split(','):
		match x:
			'ciel': e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .7, .9); e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			'ssao': e.ssao_enabled = false
			'ssil': e.ssil_enabled = false
			'glow': e.glow_enabled = false
			'ombre': monde.get_node('Soleil').shadow_enabled = false
			'sol': monde.get_node('Sol').visible = false
			'bras': monde.get_node('Personnage/Vue/Camera/Bras').visible = false
	printerr('chargé ', Time.get_ticks_msec())
	await process_frame
	var p: CharacterBody3D = monde.get_node("Personnage")
	var vue: Node3D = p.get_node("Vue")
	for a in OS.get_cmdline_user_args()[0].split(" ", false):
		var r := a.substr(1)
		match a[0]:
			"+": Input.action_press(r)
			"-": Input.action_release(r)
			"s":
				for i in int(float(r) * 60.0): await process_frame
			"v":
				var v := r.split_floats(",")
				vue.lacet = deg_to_rad(v[0])
				vue.tangage = deg_to_rad(v[1])
			"r":
				var v := r.split_floats(",")
				vue.souris += Vector2(v[0], v[1])
			"p":
				RenderingServer.render_loop_enabled = true
				for i in 3: await process_frame
				printerr(r, ' ', Time.get_ticks_msec())
				root.get_texture().get_image().save_jpg("/jeu/.essais/%s.jpg" % r, 0.92)
				RenderingServer.render_loop_enabled = false
			"k", "l":                               # k = appuie sur une vraie touche, l = la relâche
				var t := InputEventKey.new()
				t.physical_keycode = OS.find_keycode_from_string(r)
				t.pressed = a[0] == "k"
				Input.parse_input_event(t)
			"m":
				var mo := InputEventMouseMotion.new()
				var d := r.split_floats(",")
				mo.relative = Vector2(d[0], d[1])
				Input.parse_input_event(mo)
			"h":                                    # hauteur maximale pendant r secondes
				var h := 0.0
				for i in int(float(r) * 60.0):
					await process_frame
					h = maxf(h, p.global_position.y)
				printerr("hauteur ", snappedf(h, 0.01))
			"i": printerr("pos ", p.global_position.snappedf(0.01), " v ", snappedf(p.vitesse_au_sol(), 0.01), " sol ", p.au_sol, " pause ", paused, " regard ", snappedf(rad_to_deg(vue.lacet), 0.1), ",", snappedf(rad_to_deg(vue.tangage), 0.1), " souris ", Input.mouse_mode, " fps ", Engine.get_frames_per_second())
	quit()

func brute(n: String) -> ImageTexture:
	var im := Image.load_from_file('/jeu/%s.png' % n)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
