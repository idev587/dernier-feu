extends SceneTree
## Photographie des raptors.  gd /jeu -s res://essai/raptor.gd -- "race:geste:instant:selle,…" lacet recul hauteur visée [fichier] [écart]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.50, 0.56, 0.60); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.66, 0.76, 0.92); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.15; e.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = Color(1.0, 0.92, 0.80); s.light_energy = 2.3; s.shadow_enabled = true; s.rotation_degrees = Vector3(-42, 38, 0); root.add_child(s)
	var sol := MeshInstance3D.new(); sol.mesh = PlaneMesh.new(); sol.mesh.size = Vector2(60, 60); var g := StandardMaterial3D.new(); g.albedo_color = Color(0.17, 0.16, 0.12); sol.material_override = g; root.add_child(sol)
	var c := Camera3D.new(); c.fov = 32; c.near = 0.02; root.add_child(c)
	var noms := a[0].split(","); var ecart := float(a[6]) if a.size() > 6 else 2.6
	for i in noms.size():
		var q := noms[i].split(":"); var n := Animal.new(); n.espece = "raptor"; n.sexe = "m"
		var h := RandomNumberGenerator.new(); h.seed = 5 + i; n.genes = Especes.genes("raptor", h, q[0]); n.genes.taille = 1.0
		var m := Peaux.modele("raptor"); root.add_child(m); m.position = Vector3((i - (noms.size() - 1) * 0.5) * ecart, 0, 0); Peaux.colore(m, n)
		for k: GeometryInstance3D in m.find_children("*", "GeometryInstance3D", true, false): k.visibility_range_end = 0.0
		var an := AnimationPlayer.new(); var pa: Node = m.find_children("*", "Skeleton3D", true, false)[0].get_parent(); pa.add_child(an); an.root_node = an.get_path_to(pa); an.add_animation_library("", Peaux.gestes("raptor")); an.play(q[1] if q.size() > 1 else "repos"); an.seek(float(q[2]) if q.size() > 2 else 0.2, true); an.pause()
		if q.size() > 3:
			var sq: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]; var at := BoneAttachment3D.new(); at.bone_name = "tronc"; sq.add_child(at); var p := Modeles.pose(at, q[3]); p.position = -sq.get_bone_global_rest(sq.find_bone("tronc")).origin
	var l := deg_to_rad(float(a[1])); var d := float(a[2]); var hh := float(a[3]); var v := float(a[4])
	c.look_at_from_position(Vector3(sin(l) * d, hh, -cos(l) * d), Vector3(0, v, 0))
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.essais/raptor%s.jpg" % (a[5] if a.size() > 5 else ""), 0.93)
	quit()
