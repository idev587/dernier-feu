extends SceneTree
## Photographie les mains et les outils, vite (sans charger l'île).
##   gd /jeu --fixed-fps 60 -s res://essai/mains.gd -- hache "0,0.12,0.24,0.3,0.37,0.45,0.6" [geste]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.viewport_set_anisotropic_filtering_level(root.get_viewport_rid(), RenderingServer.VIEWPORT_ANISOTROPY_DISABLED)
	for n in ["peau", "tissu"]:                 # sans carte graphique, les images compressées sont très lentes à lire
		var ma: StandardMaterial3D = load("res://personnage/%s.tres" % n)
		ma.albedo_texture = brute("res://personnage/%s_couleur.png" % n); ma.normal_texture = brute("res://personnage/%s_relief.png" % n)
		if ma.roughness_texture: ma.roughness_texture = brute("res://personnage/peau_orm.png"); ma.ao_texture = ma.roughness_texture
	for f in DirAccess.get_files_at("res://survie"):
		if f.ends_with(".gdshader"):
			var sh: Shader = load("res://survie/" + f); sh.code = sh.code.replace("_anisotropic", ""); _garde.append(sh)
	RenderingServer.render_loop_enabled = false
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.50, 0.60, 0.70); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.80, 0.95); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = e; root.add_child(we)
	for couche in 2:
		var s := DirectionalLight3D.new(); s.light_color = Color(1.0, 0.93, 0.82); s.light_energy = 1.8; s.shadow_enabled = true; s.rotation_degrees = Vector3(-38, 40, 0)
		s.light_cull_mask = 1 + couche; s.directional_shadow_max_distance = 30.0 if couche == 0 else 1.2; root.add_child(s)
	var sol := StaticBody3D.new(); var f := CollisionShape3D.new(); f.shape = WorldBoundaryShape3D.new(); sol.add_child(f); root.add_child(sol)
	var m := MeshInstance3D.new(); m.mesh = PlaneMesh.new(); m.mesh.size = Vector2(80, 80); var g := StandardMaterial3D.new(); g.albedo_color = Color(0.30, 0.32, 0.22); m.material_override = g; root.add_child(m)
	var tronc := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = 0.25; c.shape.height = 5; tronc.add_child(c)
	var mt := MeshInstance3D.new(); mt.mesh = CylinderMesh.new(); mt.mesh.top_radius = 0.25; mt.mesh.bottom_radius = 0.25; mt.mesh.height = 5; var gt := StandardMaterial3D.new(); gt.albedo_color = Color(0.36, 0.27, 0.19); mt.material_override = gt
	tronc.add_child(mt); tronc.position = Vector3(0, 2.5, -1.28 if OS.get_environment("SANS") != "vide" else -50.0); root.add_child(tronc)
	printerr("a")
	var p: Personnage = load("res://personnage/personnage.tscn").instantiate(); root.add_child(p)
	var vue: Vue = p.get_node("Vue"); var bras: Bras = vue.get_node("Camera/Bras")
	await process_frame
	printerr("b")
	vue.frappe.outil = a[0].trim_prefix("rien"); bras.prend(vue.frappe.outil)
	for n in bras.modeles.values().map(func(q): return q.get_child(0)):
		for i in n.get_surface_override_material_count():
			var ma: ShaderMaterial = n.get_surface_override_material(i)
			for u in ["couleur", "relief"]:
				if ma.get_shader_parameter(u): ma.set_shader_parameter(u, brute(ma.get_shader_parameter(u).resource_path))
	for i in 60: await process_frame
	printerr("c")
	var l: Array[Image] = []
	var debut := -1.0
	for t in a[1].split_floats(","):
		if t < 0.0: Input.action_press("avance"); Input.action_press("courir"); tronc.position.z = -90; for i in int(-t * 60): await process_frame
		else:
			if debut < 0.0:
				debut = 0.0
				if a.size() > 2 and a[2] == "sors": bras.maniement.outil = ""; bras.prend(a[0])
				elif a.size() > 2: vue.frappe.geste(a[2])
				else: vue.frappe.commence()
			while (vue.frappe._depuis[-1.0] if a.size() > 2 and a[2] in ["cueille", "mange"] else bras.maniement._t / bras.maniement._vite) < t: await process_frame
		printerr("t ", t)
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		var zoom := OS.get_environment("ZOOM").split_floats(",")          # ZOOM=x,y : un morceau de 640 × 360 en grand
		if zoom.size() == 2: im = im.get_region(Rect2i(int(zoom[0]), int(zoom[1]), 640, 360))
		else: im.resize(640, 360, Image.INTERPOLATE_BILINEAR)
		l.append(im)
		RenderingServer.render_loop_enabled = false
	var planche := Image.create_empty(640 * 3, 360 * ceili(l.size() / 3.0), false, l[0].get_format())
	for i in l.size(): planche.blit_rect(l[i], Rect2i(0, 0, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
	planche.save_jpg("res://.essais/mains.jpg", 0.9)
	quit()

var _garde := []

func brute(c: String) -> Texture2D:
	var im := Image.load_from_file(ProjectSettings.globalize_path(c))
	while im.get_width() > 1024: im.shrink_x2()
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
