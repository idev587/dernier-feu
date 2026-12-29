extends SceneTree
# Regarde un modèle sous plusieurs angles : godot -s res://essai/vue.gd -- fichier.glb sortie.png [az,el,dist,cx,cy,cz]...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var racine := Node3D.new()
	root.add_child(racine)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(a[0], st)
	var sc := doc.generate_scene(st)
	racine.add_child(sc)
	habille(sc)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(.32, .34, .37)
	env.environment.ssao_enabled = true
	env.environment.ssil_enabled = true
	env.environment.ssao_radius = .1
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(.7, .8, 1)
	env.environment.ambient_light_energy = .5
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	racine.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_energy = 2.2
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 3
	sol.light_angular_distance = .8
	root.msaa_3d = Viewport.MSAA_4X
	racine.add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.near = .01
	racine.add_child(cam)
	cam.make_current()
	for i in range(2, a.size()):
		var v := a[i].split_floats(",")
		var c := Vector3(v[3], v[4], v[5])
		var az := deg_to_rad(v[0])
		var el := deg_to_rad(v[1])
		cam.position = c + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * v[2]
		cam.look_at_from_position(cam.position, c, Vector3.UP if abs(v[1]) < 80 else Vector3.FORWARD)
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[1].replace(".png", "%d.png" % (i - 2)))
	quit()

func tex(n: String, normale := false) -> ImageTexture:
	var im := Image.load_from_file(n)
	im.generate_mipmaps(normale)
	return ImageTexture.create_from_image(im)

func habille(sc: Node) -> void:
	var peau := StandardMaterial3D.new()
	peau.albedo_texture = tex("/jeu/personnage/peau_couleur.png")
	peau.normal_enabled = true
	peau.normal_texture = tex("/jeu/personnage/peau_relief.png", true)
	peau.roughness_texture = tex("/jeu/personnage/peau_orm.png")
	peau.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	peau.ao_enabled = true
	peau.ao_texture = peau.roughness_texture
	peau.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	peau.subsurf_scatter_enabled = true
	peau.subsurf_scatter_strength = .12
	peau.subsurf_scatter_skin_mode = true
	peau.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tissu := StandardMaterial3D.new()
	tissu.albedo_color = Color(.30, .32, .24)
	tissu.vertex_color_use_as_albedo = true
	tissu.roughness = .95
	for m in sc.find_children("*", "MeshInstance3D", true, false):
		m.material_override = tissu if m.name.begins_with("manche") else peau
