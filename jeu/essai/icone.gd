extends SceneTree
## Fabrique l'image d'un objet de l'inventaire à partir de son vrai modèle.  gd /jeu -s res://essai/icone.gd
func _init() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(512, 512); v.transparent_bg = true; v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_8X
	root.add_child(v)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.83, 1.0); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = e; v.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = Color(1.0, 0.93, 0.82); s.light_energy = 1.7; s.shadow_enabled = true
	s.rotation_degrees = Vector3(-48, 150, 0); s.directional_shadow_max_distance = 4.0; v.add_child(s)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 0.235; v.add_child(c)
	c.look_at_from_position(Vector3(0.55, 0.62, 0.80), Vector3(0, 0.020, 0))
	for i in 5:
		var m := MeshInstance3D.new(); m.mesh = PlancheVolante.forme(); v.add_child(m)
		var et := i / 2
		m.position = Vector3([0.004, -0.006, 0.0, 0.008, 0.002][i], 0.007 + et * 0.0148, [-0.028, 0.028, -0.026, 0.027, 0.001][i])
		m.rotation_degrees.y = [2, -3, -4, 3, 13][i]
		if i % 2: m.rotate_object_local(Vector3.RIGHT, PI)
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var image := v.get_texture().get_image()
	image.fix_alpha_edges()
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://interface/objets/planche.png")
	quit()
