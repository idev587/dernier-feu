extends SceneTree
## Laisse passer 30 secondes de ciel et compare des images voisines : un saut ou un trou se verrait tout de suite.
##   gd /jeu -s res://essai/ciel_bouge.gd --fixed-fps 10 --resolution 480x270
func _initialize() -> void:
	joue()

func joue() -> void:
	var n := Nuages.installe(self, 1024)
	await n.pret
	var m := Node3D.new(); root.add_child(m)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-46, 128, 0); m.add_child(l)
	var mat := ShaderMaterial.new(); mat.shader = load("res://monde/ciel/ciel.gdshader")
	for i in 3: mat.set_shader_parameter("carte_%d" % i, n.textures()[i])
	var c := Sky.new(); c.sky_material = mat; c.radiance_size = Sky.RADIANCE_SIZE_32
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = c; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 0.8; e.tonemap_white = 7.0
	var w := WorldEnvironment.new(); w.environment = e; m.add_child(w)
	var cam := Camera3D.new(); cam.fov = 70; cam.rotation_degrees = Vector3(28, 150, 0); m.add_child(cam)
	var avant: Image = null
	var plus := 0.0
	var ligne := ""
	var k := 0
	while n.temps < 30.0:
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_L8)
		if avant:
			var a := im.get_data(); var b := avant.get_data(); var s := 0; var pire := 0
			for i in range(0, a.size(), 7):
				var x := absi(a[i] - b[i]); s += x; pire = maxi(pire, x)
			ligne += "%.2f " % (s * 7.0 / a.size())
			if k % 20 == 0: print("t %.1f  écarts moyens : %s | pire pixel %d | heures %s en cours %d" % [n.temps, ligne, pire, n._heures, n._en_cours]); ligne = ""
		avant = im
		if k % 60 == 0: root.get_texture().get_image().save_jpg("/jeu/.essais/bouge_%d.jpg" % (k / 60), 0.9)
		k += 1
	quit()
