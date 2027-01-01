extends SceneTree
## Photographie chaque arbre sous 64 angles, pour l'afficher de loin avec un simple carré (voir monde/carte/lointain.gdshader).
##   gd /jeu -s res://outils/lointains.gd [-- une_espece]     → .essais/loin/<nom>_<passe>.png, puis atelier/outils/lointains.py
## Passes : 0 couleur, 1 vers où pointe la surface, 2 creux.

const COTE := 8                         # 8 × 8 angles, répartis sur la moitié haute de la sphère
const PIXELS := 256
const FIN := 4                          # on dessine 4 fois trop grand, puis on réduit : bords propres

var vue: SubViewport
var camera: Camera3D
var matieres := {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://.essais/loin")
	root.size = Vector2i(64, 64)
	vue = SubViewport.new()
	vue.size = Vector2i.ONE * PIXELS * FIN
	vue.transparent_bg = true
	vue.own_world_3d = true
	vue.msaa_3d = Viewport.MSAA_DISABLED
	vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vue)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 100.0
	vue.add_child(camera)
	RenderingServer.global_shader_parameter_set("oeil", Vector3.ZERO)
	var plein_soleil := Image.create(1, 1, false, Image.FORMAT_RGBA8)       # pas de neige, pas d'ombre
	plein_soleil.set_pixel(0, 0, Color(1, 1, 0, 0))
	Carte.donne("carte_lumiere", ImageTexture.create_from_image(plein_soleil))
	travaille()


func travaille() -> void:
	await process_frame
	var formats := {}
	if FileAccess.file_exists("res://.essais/loin/formats.json"):
		formats = JSON.parse_string(FileAccess.get_file_as_string("res://.essais/loin/formats.json"))
	var seulement := OS.get_cmdline_user_args()
	var liste := Lointains.ESPECES if seulement.is_empty() else Array(seulement)
	for nom: String in [liste[0]] + liste:             # la toute première série sort mal cadrée : on la refait
		var modele := Node3D.new()
		vue.add_child(modele)
		remplis(modele, nom)
		var boite := AABB()
		var premier := true
		for n: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
			var b := n.global_transform * n.get_aabb()
			boite = b if premier else boite.merge(b)
			premier = false
		var c := boite.get_center()
		# la plus petite boule qui contient l'arbre, mesurée sur les vrais points
		var r := 0.0
		for n: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
			for s in n.mesh.get_surface_count():
				for p: Vector3 in n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					r = maxf(r, (n.global_transform * p).distance_to(c))
		r *= 1.02
		formats[nom] = [c.x, c.y, c.z, r]
		camera.size = r * 2.0
		vue.render_target_update_mode = SubViewport.UPDATE_ONCE      # une image pour rien : la première est vide
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		for passe in 3:
			for m: ShaderMaterial in matieres.values():
				m.set_shader_parameter("passe", passe)
			var planche := Image.create(COTE * PIXELS, COTE * PIXELS, false, Image.FORMAT_RGBA8)
			for j in COTE:
				for i in COTE:
					var d := Lointains.direction(i, j, COTE)
					camera.global_transform = Transform3D(Lointains.repere(d), c + d * 50.0)
					RenderingServer.camera_set_transform(camera.get_camera_rid(), camera.global_transform)      # tout de suite, pas à l'image suivante
					vue.render_target_update_mode = SubViewport.UPDATE_ONCE
					await RenderingServer.frame_post_draw
					var im := vue.get_texture().get_image()
					im.convert(Image.FORMAT_RGBA8)
					im.shrink_x2()
					im.shrink_x2()
					planche.blit_rect(im, Rect2i(0, 0, PIXELS, PIXELS), Vector2i(i, j) * PIXELS)
			planche.save_png("res://.essais/loin/%s_%d.png" % [nom, passe])
		print(nom, " ", formats[nom], " ", Time.get_ticks_msec() / 1000, " s")
		modele.free()
		matieres.clear()
		var f := FileAccess.open("res://.essais/loin/formats.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(formats))
		f.close()
	quit()


func remplis(modele: Node3D, nom: String) -> void:
	if nom in Lointains.PETITS:
		var n := MeshInstance3D.new()
		n.mesh = load("res://decor/%s/%s_1.res" % ["nature" if nom in ["buisson", "roseaux", "hibiscus"] else "prehisto", nom])
		modele.add_child(n)
		habille(n)
		return
	for morceau: String in Decor.fichiers([nom]):
		var a := Decor.cree(morceau)
		if nom == "bouleau":
			a.position = Decor.TOUFFE_DE_BOULEAUX[morceau]
		for n in a.get_children():
			if n is MeshInstance3D and (n.name.ends_with("1")):
				n.visibility_range_begin = 0
				n.visibility_range_end = 0
				habille(n)
			else:
				a.remove_child(n)
				n.queue_free()
		a.set_script(null)
		modele.add_child(a)


## Remplace la matière par la même, sans lumière : elle donne la couleur, la pente ou les creux.
func habille(n: MeshInstance3D) -> void:
	n.extra_cull_margin = 0.0
	n.lod_bias = 100.0
	for s in n.mesh.get_surface_count():
		var vraie := n.get_active_material(s)
		if not matieres.has(vraie):
			matieres[vraie] = version_plate(vraie)
		n.set_surface_override_material(s, matieres[vraie])


func version_plate(vraie: Material) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	var fin := "\n\tvec3 nn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;\n\tvec3 sortie = passe == 1 ? nn * 0.5 + 0.5 : vec3(%s);\n\tif (passe > 0) ALBEDO = mix(sortie / 12.92, pow((sortie + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), sortie));\n}\n"
	if vraie is ShaderMaterial:
		var code: String = vraie.shader.code
		code = code.replace("TIME", "0.0").replace("_anisotropic", "").replace("depth_draw_opaque", "depth_draw_opaque, unshaded").replace("\tALPHA_ANTIALIASING_EDGE = 0.30;\n", "").replace("\tALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(couleur, 0));\n", "")
		if not "unshaded" in code:
			code = code.replace("shader_type spatial;\n", "shader_type spatial;\nrender_mode unshaded;\n")
		code = code.replace("shader_type spatial;", "shader_type spatial;\nuniform int passe = 0;")
		code = code.strip_edges().trim_suffix("}") + fin % "COLOR.r"
		m.shader.code = code
		for u in vraie.shader.get_shader_uniform_list():
			var v = vraie.get_shader_parameter(u.name)
			m.set_shader_parameter(u.name, originale(v) if v is CompressedTexture2D else v)
		m.set_shader_parameter("distances", Vector4(-2, -1, 90000, 90001))
	else:
		m.shader.code = "shader_type spatial;\nrender_mode unshaded;\nuniform int passe = 0;\nuniform vec3 c : source_color;\nvoid fragment() {\n\tALBEDO = c;" + fin % "1.0"
		m.set_shader_parameter("c", (vraie as StandardMaterial3D).albedo_color)
	return m


## L'image d'origine, non compressée : beaucoup plus rapide à lire sans carte graphique.
var _images := {}
func originale(t: Texture2D) -> Texture2D:
	if not _images.has(t):
		var im := Image.load_from_file(ProjectSettings.globalize_path(t.resource_path))
		im.generate_mipmaps()
		_images[t] = ImageTexture.create_from_image(im)
	return _images[t]
