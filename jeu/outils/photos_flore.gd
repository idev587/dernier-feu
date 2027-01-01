extends SceneTree
## Photographie chaque plante de face et de côté, pour l'afficher à moyenne distance (monde/carte/cartes.gdshader).
##   gd /jeu -s res://outils/photos_flore.gd     → .essais/flore/<numéro>_<vue>.png, puis atelier/outils/photos_flore.py
const PIXELS := 256
const FIN := 4

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://.essais/flore")
	root.size = Vector2i(64, 64)
	travaille()

func travaille() -> void:
	var blanc := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	blanc.set_pixel(0, 0, Color(1, 1, 0, 0))
	Carte.donne("carte_lumiere", ImageTexture.create_from_image(blanc))
	RenderingServer.global_shader_parameter_set("oeil", Vector3.ZERO)
	var vue := SubViewport.new()
	vue.size = Vector2i.ONE * PIXELS * FIN
	vue.transparent_bg = true
	vue.own_world_3d = true
	root.add_child(vue)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	vue.add_child(camera)
	var noms := Flore.variantes()
	var cadres := []
	for tour in 2:                                 # le premier tour sort mal cadré : on ne garde que le second
		cadres.clear()
		for v in Flore._plantes:
			var n := MeshInstance3D.new()
			n.mesh = Flore.forme(v)
			n.lod_bias = 100.0
			var vraie: ShaderMaterial = n.mesh.surface_get_material(0)
			var m := ShaderMaterial.new()
			m.shader = Shader.new()
			var code: String = vraie.shader.code.replace("TIME", "0.0").replace("_anisotropic", "").replace("depth_draw_opaque", "depth_draw_opaque, unshaded").replace("\tALPHA_ANTIALIASING_EDGE = 0.30;\n", "").replace("\tALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(couleur, 0));\n", "").replace("ALBEDO = vert * ao;", "ALBEDO = vert;")
			m.shader.code = code
			for u in vraie.shader.get_shader_uniform_list():
				var p = vraie.get_shader_parameter(u.name)
				if p is CompressedTexture2D:
					var im := Image.load_from_file(ProjectSettings.globalize_path(p.resource_path))
					im.generate_mipmaps()
					p = ImageTexture.create_from_image(im)
				m.set_shader_parameter(u.name, p)
			m.set_shader_parameter("fin", Vector2(90000, 90001))
			m.set_shader_parameter("souple", 0.0)
			n.material_override = m
			vue.add_child(n)
			var b := n.mesh.get_aabb()
			var large := 0.0
			for p: Vector3 in n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				large = maxf(large, maxf(absf(p.x), absf(p.z)))
			large *= 2.04
			var haut := b.end.y * 1.03
			cadres.append([snappedf(large, 0.001), snappedf(haut, 0.001), 0.0])
			camera.size = haut
			camera.keep_aspect = Camera3D.KEEP_HEIGHT
			vue.size = Vector2i(PIXELS * FIN, PIXELS * FIN)
			# image étirée : la largeur et la hauteur remplissent chacune toute la photo
			n.scale = Vector3(haut / large, 1, haut / large)
			for k in 2:
				var d := Vector3(0, 0, 1) if k == 0 else Vector3(1, 0, 0)
				camera.global_transform = Transform3D(Lointains.repere(d), Vector3(0, haut / 2.0, 0) + d * 20.0)
				RenderingServer.camera_set_transform(camera.get_camera_rid(), camera.global_transform)
				await process_frame
				vue.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				await process_frame
				vue.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				var im := vue.get_texture().get_image()
				im.convert(Image.FORMAT_RGBA8)
				im.shrink_x2()
				im.shrink_x2()
				im.save_png("res://.essais/flore/%02d_%d.png" % [v, k])
			n.free()
	var f := FileAccess.open("res://monde/carte/cadres.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(cadres))
	f.close()
	print("photos : ", cadres.size(), " plantes, ", Time.get_ticks_msec() / 1000, " s")
	quit()
