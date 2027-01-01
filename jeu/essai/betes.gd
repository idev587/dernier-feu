extends SceneTree
## Photographie des bêtes de près.  gd /jeu -s res://essai/betes.gd -- vache[:n° de robe],veau… lacet recul hauteur visée [fichier] [zoom x]
const ROBES := [[Color("1c1715"), Color("e9e2d6"), Vector4(.52, .9, .3, 0), .35], [Color("7a3d1c"), Color("ece3d2"), Vector4(.72, .8, .62, 0), 0.], [Color("a5683a"), Color("d8b48a"), Vector4(1.3, .25, .1, 0), 1.], [Color("191412"), Color("e9e2d6"), Vector4(1.6, .1, .1, 0), 1.], [Color("d9a441"), Color("fff1cf"), Vector4(.7, .7, .8, 1)]]
# volailles : robe, camail, queue, motif (barres, liseré, hasard, reflets), or
const PLUMES := [[Color("9c4a20"), Color("b8632c"), Color("5a2a16"), Vector4(0, 0, .2, 0), 0.], [Color("ece8df"), Color("f2eee6"), Color("e6e1d6"), Vector4(0, 0, .2, 0), 0.], [Color("1a1716"), Color("1c1817"), Color("171514"), Vector4(0, 0, .2, 1), 0.],
	[Color("8a8884"), Color("8a8884"), Color("77746f"), Vector4(1, 0, .2, 0), 0.], [Color("1d1917"), Color("d08a2e"), Color("141312"), Vector4(0, 0, .2, 1), 0.], [Color("7a2c14"), Color("d88a30"), Color("151413"), Vector4(0, 0, .2, 1), 0.], [Color("e3c178"), Color("ecd08e"), Color("dcb768"), Vector4(0, 0, .2, 0), 0.], [Color("d8b27a"), Color("dcbb86"), Color("3a2a1e"), Vector4(0, 1, .2, .6), 0.]]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var ciel := Sky.new(); var ps := PhysicalSkyMaterial.new(); ciel.sky_material = ps; e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.66, 0.76, 0.92); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.50, 0.56, 0.60)
	var we := WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = Color(1.0, 0.92, 0.80); s.light_energy = 2.3; s.shadow_enabled = true; s.rotation_degrees = Vector3(-44, 40, 0); s.directional_shadow_max_distance = 14.0; root.add_child(s)
	var sol := MeshInstance3D.new(); sol.mesh = PlaneMesh.new(); sol.mesh.size = Vector2(60, 60); var g := StandardMaterial3D.new(); g.albedo_color = Color(0.20, 0.23, 0.11); g.roughness = 1.0; sol.material_override = g; root.add_child(sol)
	var c := Camera3D.new(); c.fov = 30; c.near = 0.02; root.add_child(c)
	var noms := a[0].split(","); var x := 0.0; var ecart := float(OS.get_environment("ZOOM")) if OS.get_environment("ZOOM") != "" else 2.2
	for i in noms.size():
		var q := noms[i].split(":"); var m := Peaux.modele(q[0]); root.add_child(m); m.position = Vector3((i - (noms.size() - 1) * 0.5) * ecart, 0, 0)
		if q.size() > 1:
			var r: Array = ROBES[mini(int(q[1]), ROBES.size() - 1)]
			if q[0] in Peaux.VOLAILLES:
				r = PLUMES[int(q[1])]
				for k: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false): k.set_instance_shader_parameter("robe", r[0]); k.set_instance_shader_parameter("fond", r[1]); k.set_instance_shader_parameter("queue", r[2]); k.set_instance_shader_parameter("motif", r[3])
				continue
			for k: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				k.set_instance_shader_parameter("robe", r[0]); k.set_instance_shader_parameter("fond", r[1]); k.set_instance_shader_parameter("motif", r[2]); k.set_instance_shader_parameter("nu_", Color(.72, .52, .46, r[3] if r.size() > 3 else .5))
				if k.name == "Crins": k.set_instance_shader_parameter("fond", r[1] if r[2].y > .6 else r[0]); k.set_instance_shader_parameter("robe", r[1] if r[2].x < .6 else r[0])
	var l := deg_to_rad(float(a[1])); var d := float(a[2]); var h := float(a[3]); var v := float(a[4]); var bout := float(a[6]) if a.size() > 6 else 0.0
	var cible := Vector3(0, v, bout)
	c.look_at_from_position(cible + Vector3(sin(l) * d, h - v, -cos(l) * d), cible)
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.essais/betes%s.jpg" % (a[5] if a.size() > 5 else ""), 0.93)
	quit()
