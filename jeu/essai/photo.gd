extends SceneTree
# Joue une petite partie toute seule et prend des photos. godot --fixed-fps 60 -s res://essai/photo.gd -- "scénario"
# scénario : actions séparées par des espaces : +avance -avance s0.5 (attendre) v10,20 (souris) p_nom (photo) i (infos)
func _initialize() -> void:
	joue()

func joue() -> void:
	# Le ciel d'abord (il a besoin d'être vraiment dessiné), puis on le fige. CIEL=2048 pour la vraie finesse.
	var ciel := Nuages.installe(self, 1024 if OS.get_environment('SANS').contains('fin') else 2048)
	ciel.fige = true
	await ciel.pret
	ciel._en_cours = -1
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
	images_brutes(monde.get_node('Terrain'))
	var e: Environment = monde.get_node('Ciel').environment
	for x in OS.get_environment('SANS').split(','):
		match x:
			'ciel': e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .7, .9); e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			'ssao': e.ssao_enabled = false
			'ssil': e.ssil_enabled = false
			'glow': e.glow_enabled = false
			'ombre': monde.get_node('Soleil').shadow_enabled = false
			'herbe': monde.get_node('Herbe').visible = false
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
			"A":                                    # aller devant un modèle : Achene,3[,angle] (à 3 m, face à lui)
				var l := r.split(",")
				for o in monde.get_node("Terrain").get_children():
					if String(o.name).to_lower().begins_with(l[0]) and (not o is Arbre or o.coups_restants > 0):
						var d := Vector3(p.global_position.x - o.global_position.x, 0, p.global_position.z - o.global_position.z).normalized()
						if l.size() > 2: d = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(l[2])))
						p.global_position = o.global_position + d * float(l[1]) + Vector3.UP * .05
						p.velocity = Vector3.ZERO
						p.reset_physics_interpolation()
						vue.lacet = atan2(d.x, d.z)
						vue.tangage = 0
						printerr("devant ", l[0], " ", o.global_position.snappedf(.1))
						break
			"c", "C":                                # souris : c = appuie, C = relâche le bouton gauche
				var cl := InputEventMouseButton.new()
				cl.button_index = MOUSE_BUTTON_LEFT
				cl.pressed = a[0] == "c"
				Input.parse_input_event(cl)
			"B":                                    # va devant le bout du tronc couché de cette espèce
				for o in monde.get_node("Terrain").get_children():
					if o is Chute and o.espece == r:
						var h: Vector3 = o.to_global(Vector3(o._sommet.x, o._sommet.y, o._sommet.z))
						var y: Vector3 = o.global_basis.y
						y = Vector3(y.x, 0, y.z).normalized()
						p.global_position = Vector3(h.x, 0.05, h.z) + y * 1.0 + y.rotated(Vector3.UP, -PI / 2) * 1.35
						p.velocity = Vector3.ZERO; p.reset_physics_interpolation()
						var d: Vector3 = h - y * 0.7 - p.global_position
						vue.lacet = atan2(-d.x, -d.z); vue.tangage = -atan2(1.55, Vector2(d.x, d.z).length())
			"z": Engine.time_scale = float(r)       # ralenti : z0.1
			"G": vue.frappe.impose = int(r)         # impose le geste : 0 droit, 1 crochet, 2 plongeant
			"t": Chute.duree_tronc = float(r)       # combien de temps reste le tronc au sol
			"F":                                    # frappe un arbre à distance : Fchene,9 — il tombera vers la droite de l'image
				var l := r.split(",")
				for o in monde.get_node("Terrain").get_children():
					if o is Arbre and String(o.name).to_lower().begins_with(l[0]) and o.coups_restants > 0:
						var droite: Vector3 = vue.camera.global_basis.x
						var vise: Vector3 = o.global_position + Vector3.UP * 1.5 - droite * 0.6 + vue.camera.global_basis.z * 0.25
						for k in int(l[1]):
							o.recoit_un_coup(vise + Vector3.UP * randf_range(-0.05, 0.05), droite)
						break
			"I":                                    # inventaire et état des arbres
				var restent := []
				for o in monde.get_node("Terrain").get_children():
					if o is Arbre and o.coups_restants < Arbre.COUPS: restent.append([o.name, o.coups_restants, o.creux])
				printerr("inventaire ", p.get_node("Inventaire").contenu, " arbres ", restent)
			"D":                                    # distance au modèle : Dchene
				for o in monde.get_node("Terrain").get_children():
					if o.get_meta("espece", "") == r:
						printerr("distance à ", r, " ", snappedf(Vector2(p.global_position.x - o.global_position.x, p.global_position.z - o.global_position.z).length(), .01), " hauteur ", snappedf(p.global_position.y, .01), " au sol ", p.au_sol)
						break
			"P":                                    # se placer : Px,z
				var v := r.split_floats(",")
				p.global_position = Vector3(v[0], 0.05, v[1])
				p.reset_physics_interpolation()
			"r":
				var v := r.split_floats(",")
				vue.souris += Vector2(v[0], v[1])
			"p":
				RenderingServer.render_loop_enabled = true
				for i in 3: await process_frame
				printerr(r, ' ', Time.get_ticks_msec())
				root.get_texture().get_image().save_jpg("/jeu/.essais/%s.jpg" % r, 0.92)
				RenderingServer.render_loop_enabled = false
			"T":                                    # pose d'essai : Tmain;poignet;pointe;dos;plis[;ecart]  (main = d ou g)
				var l := r.split(";")
				var v := func(i): var f: PackedFloat64Array = l[i].split_floats(","); return Vector3(f[0], f[1], f[2])
				var att := Tenues.Attitude.new(v.call(1), v.call(2), v.call(3), Array(l[4].split_floats(",")), float(l[5]) if l.size() > 5 else 0.0)
				var br: Bras = vue.get_node("Camera/Bras")
				(br.tenue.droite if l[0] == "d" else br.tenue.gauche).repos = att
			"O":                                    # outil factice dans la main : Ohache, Ofusil, Orien
				essaie_un_outil(vue.get_node("Camera/Bras"), r)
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
			"i": printerr("pos ", p.global_position.snappedf(0.01), " v ", snappedf(p.vitesse_au_sol(), 0.01), " sol ", p.au_sol, " pause ", paused, " regard ", snappedf(rad_to_deg(vue.lacet), 0.1), ",", snappedf(rad_to_deg(vue.tangage), 0.1), " souris ", Input.mouse_mode, " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()

func images_brutes(n: Node) -> void:
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var m = n.mesh.surface_get_material(i)
			if m is ShaderMaterial and not m.has_meta('brut'):
				m.set_meta('brut', true)
				for u in m.shader.get_shader_uniform_list():
					var t = m.get_shader_parameter(u.name)
					if t is Texture2D: m.set_shader_parameter(u.name, brute2(t.resource_path))
	for c in n.get_children(): images_brutes(c)

var lues := {}
func brute2(c: String) -> Texture2D:
	if not lues.has(c):
		var im := Image.load_from_file('/jeu/' + c.trim_prefix('res://'))
		im.generate_mipmaps()
		lues[c] = ImageTexture.create_from_image(im)
	return lues[c]

func brute(n: String) -> ImageTexture:
	var im := Image.load_from_file('/jeu/%s.png' % n)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


# Des formes simples pour vérifier que les mains tiennent bien un outil. Ça n'existe pas dans le jeu.
func essaie_un_outil(b: Bras, quoi: String) -> void:
	var point: Node3D = b.cotes[1].prise.get_node("Point")
	for x in point.get_children(): x.free()
	if quoi == "rien":
		b.change_tenue(Tenues.mains_vides())
		return
	var t := Tenues.mains_vides()
	if quoi == "hache":
		t.droite.repos = Tenues.tient(Vector3(.205, -.205, -.410), Vector3(-.30, .84, -.46), Vector3(-.40, -.30, -.86))
		barre(point, .015, .50, Vector3(0, .13, 0), Color(.45, .30, .18))
		boite(point, Vector3(.03, .10, .16), Vector3(0, .35, -.05), Color(.35, .36, .38))
	else:
		t.droite.repos = Tenues.tient(Vector3(.165, -.205, -.300), Vector3(-.02, .97, .22), Vector3(-.10, .06, -1.0))
		t.gauche.repos = Tenues.tient(Vector3(-.055, -.225, -.560), Vector3(-.12, .10, -1.0), Vector3(-.60, .80, .0), .80)
		boite(point, Vector3(.034, .055, .30), Vector3(0, .075, -.10), Color(.16, .17, .18))
		boite(point, Vector3(.036, .09, .24), Vector3(0, .040, .17), Color(.36, .24, .15))
		boite(point, Vector3(.038, .042, .26), Vector3(0, .060, -.37), Color(.36, .24, .15))
		boite(point, Vector3(.018, .018, .50), Vector3(0, .090, -.48), Color(.12, .12, .13))
		boite(point, Vector3(.028, .10, .034), Vector3(0, .0, .0), Color(.36, .24, .15))
	b.change_tenue(t)

func boite(parent: Node3D, taille: Vector3, place: Vector3, c: Color) -> void:
	var m := BoxMesh.new(); m.size = taille; pose(parent, m, place, c)

func barre(parent: Node3D, r: float, l: float, place: Vector3, c: Color) -> void:
	var m := CylinderMesh.new(); m.top_radius = r; m.bottom_radius = r; m.height = l; pose(parent, m, place, c)

func pose(parent: Node3D, m: Mesh, place: Vector3, c: Color) -> void:
	var i := MeshInstance3D.new(); i.mesh = m; i.position = place; i.layers = 2; i.extra_cull_margin = 2
	var a := StandardMaterial3D.new(); a.albedo_color = c; a.roughness = .6; a.use_fov_override = true; a.fov_override = 55; i.material_override = a; parent.add_child(i)
