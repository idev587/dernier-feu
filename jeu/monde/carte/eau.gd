class_name Eau
extends Node3D
## La mer, le lac, les étangs, le marais, la rivière et sa cascade.

var mer: MeshInstance3D
var matieres: Array[ShaderMaterial] = []


func _ready() -> void:
	mer = pose("Mer", grande_nappe(), 0)
	mer.custom_aabb = AABB(Vector3(-5000, -2, -5000), Vector3(10000, 4, 10000))
	mer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pose("Lac", nappe(Carte.infos.lac), 1)
	for e: Dictionary in Carte.infos.etangs:
		pose("Etang", nappe(e), 1)
	pose("Marais", nappe(Carte.infos.marais), 3)
	var i := 0
	for brin: Array in Carte.infos.riviere:
		pose("Riviere%d" % i, ruban(brin, i == 1, 8.5 if i == 2 else 2.4), 2)
		i += 1
	fait_la_cascade(Carte.infos.cascade)


func suis(yeux: Vector3) -> void:
	mer.global_position = Vector3(snappedf(yeux.x, 4.0), 0, snappedf(yeux.z, 4.0))


func pose(nom: String, forme: Mesh, genre: int) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/eau.gdshader")
	m.set_shader_parameter("genre", genre)
	m.set_shader_parameter("vagues", preload("res://monde/carte/vagues.png"))
	m.set_shader_parameter("ecume", preload("res://monde/carte/ecume.png"))
	m.set_shader_parameter("soleil", Nuages.vers_le_soleil())
	var cartes := Nuages.installe(get_tree()).textures()
	for i in 3:
		m.set_shader_parameter("carte_%d" % i, cartes[i])
	m.render_priority = genre
	matieres.append(m)
	var n := MeshInstance3D.new()
	n.name = nom
	n.mesh = forme
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Des cercles de plus en plus larges : fins près du joueur (la houle), immenses à l'horizon.
func grande_nappe() -> ArrayMesh:
	const TOURS := 96
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rayons := [0.0]
	var pas := 1.2
	while rayons[-1] < 4600.0:
		rayons.append(rayons[-1] + pas)
		pas *= 1.075
	for r: float in rayons:
		for k in TOURS:
			s.add_vertex(Vector3(cos(TAU * k / TOURS), 0, sin(TAU * k / TOURS)) * r)
	for a in rayons.size() - 1:
		for k in TOURS:
			var i := a * TOURS + k
			var j := a * TOURS + (k + 1) % TOURS
			for x in [i, i + TOURS, j, j, i + TOURS, j + TOURS]:
				s.add_index(x)
	return s.commit()


## Un lac ou un étang : son centre, son niveau et le tour de sa rive.
func nappe(lac: Dictionary) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_normal(Vector3.UP)
	s.add_vertex(Vector3(lac.centre[0], lac.niveau, lac.centre[1]))
	for p: Array in lac.rive:
		s.set_normal(Vector3.UP)
		s.add_vertex(Vector3(p[0], lac.niveau, p[1]))
	var n: int = lac.rive.size()
	for i in n:
		for x in [0, 1 + i, 1 + (i + 1) % n]:
			s.add_index(x)
	return s.commit()


## La rivière : un ruban qui suit le lit. Chaque point : x, z, niveau, largeur.
## apres_la_chute : l'eau est toute blanche au pied de la cascade.
## marge : de combien l'eau passe sous les berges (la rive zigzague, il en faut plus dans la plaine).
func ruban(points: Array, apres_la_chute: bool, marge: float) -> ArrayMesh:
	const TRAVERS := 7
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parcouru := 0.0
	var n := points.size()
	for i in n:
		var a: Array = points[maxi(i - 1, 0)]
		var b: Array = points[mini(i + 1, n - 1)]
		var sens := Vector2(b[0] - a[0], b[1] - a[1])
		var pente: float = (a[2] - b[2]) / maxf(sens.length(), 0.1)
		sens = sens.normalized()
		var cote := Vector2(-sens.y, sens.x)
		var p: Array = points[i]
		if i > 0:
			parcouru += Vector3(p[0] - points[i - 1][0], p[2] - points[i - 1][2], p[1] - points[i - 1][1]).length()
		var demi: float = p[3] / 2.0 + marge
		if marge < 5.0 and not apres_la_chute:      # au bord de la falaise, l'eau ne déborde pas dans le vide
			demi = p[3] / 2.0 + lerpf(-0.4, marge, clampf((n - 1 - i) / 12.0, 0.0, 1.0))
		for k in TRAVERS:
			var u := lerpf(-demi, demi, float(k) / (TRAVERS - 1))
			s.set_normal(Vector3(sens.x, 0, sens.y))
			s.set_uv(Vector2(u, parcouru))
			var brasse := smoothstep(0.035, 0.16, pente)
			if apres_la_chute:
				brasse = maxf(brasse, 1.0 - smoothstep(0.5, 4.5, float(i)))
			s.set_color(Color(brasse, 0, 0))
			s.add_vertex(Vector3(p[0] + cote.x * u, p[2] - 0.012, p[1] + cote.y * u))
	for i in n - 1:
		for k in TRAVERS - 1:
			var q := i * TRAVERS + k
			for x in [q, q + 1, q + TRAVERS, q + 1, q + TRAVERS + 1, q + TRAVERS]:
				s.add_index(x)
	return s.commit()


# ---------------------------------------------------------------- la cascade
func fait_la_cascade(c: Dictionary) -> void:
	var ici := Vector3(c.place[0], c.haut, c.place[1])
	var sens := Vector3(c.sens[0], 0, c.sens[1])
	var chute: float = c.haut - c.bas
	for couche in 2:                            # deux voiles d'eau, l'un devant l'autre : ça donne de l'épaisseur
		var m := ShaderMaterial.new()
		m.shader = preload("res://monde/carte/cascade.gdshader")
		m.set_shader_parameter("ecume", preload("res://monde/carte/ecume.png"))
		m.set_shader_parameter("vagues", preload("res://monde/carte/vagues.png"))
		m.set_shader_parameter("hauteur_chute", chute)
		m.set_shader_parameter("decale", couche * 0.43)
		m.render_priority = 3 + couche
		matieres.append(m)
		var n := MeshInstance3D.new()
		n.name = "Cascade%d" % couche
		n.mesh = voile(ici, sens, chute, c.largeur * (1.0 if couche == 0 else 0.72), 3.0 + couche * 0.7)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	add_child(embruns(ici + sens * 5.0 + Vector3.DOWN * (chute - 0.6), c.largeur))


## L'eau quitte le bord à une certaine vitesse, puis tombe comme n'importe quel objet.
func voile(ici: Vector3, sens: Vector3, chute: float, largeur: float, vitesse: float) -> ArrayMesh:
	const RANGS := 26
	const TRAVERS := 9
	var cote := Vector3(-sens.z, 0, sens.x)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var avant := Vector3.ZERO
	var parcouru := 0.0
	for i in RANGS:
		var f := float(i) / (RANGS - 1)
		var d: float
		var y: float
		if i < 4:
			d = lerpf(-4.5, -1.2, i / 4.0)      # l'eau glisse sur le bord de la falaise
			y = -0.10 * (i / 4.0) ** 2
		else:
			var t := (i - 4.0) / (RANGS - 5.0) * sqrt(2.0 * chute / 9.8)
			d = -1.2 + vitesse * t
			y = -0.10 - 4.9 * t * t
		var p := ici + sens * d + Vector3.UP * maxf(y, -chute - 0.4)
		if i > 0:
			parcouru += p.distance_to(avant)
		avant = p
		var large := largeur * lerpf(1.0, 1.35, f * f) * 0.5
		for k in TRAVERS:
			var u := float(k) / (TRAVERS - 1)
			s.set_uv(Vector2(u, parcouru))
			s.set_normal((sens + Vector3.UP * 0.25).normalized())
			s.add_vertex(p + cote * lerpf(-large, large, u) + sens * sin(u * PI) * 0.35 * f)
	for i in RANGS - 1:
		for k in TRAVERS - 1:
			var q := i * TRAVERS + k
			for x in [q, q + 1, q + TRAVERS, q + 1, q + TRAVERS + 1, q + TRAVERS]:
				s.add_index(x)
	return s.commit()


## La brume qui flotte au pied de la chute.
func embruns(place: Vector3, largeur: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.name = "Embruns"
	g.amount = 90
	g.lifetime = 3.4
	g.preprocess = 3.0
	g.visibility_aabb = AABB(Vector3(-14, -3, -14), Vector3(28, 18, 28))
	g.visibility_range_end = 700.0
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(largeur * 0.7, 0.3, largeur * 0.5)
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0.3, -0.25, 0.2)
	p.damping_min = 0.3
	p.damping_max = 0.7
	p.scale_min = 2.4
	p.scale_max = 6.5
	var courbe := Gradient.new()
	courbe.set_color(0, Color(1, 1, 1, 0))
	courbe.set_color(1, Color(1, 1, 1, 0))
	courbe.add_point(0.25, Color(1, 1, 1, 0.13))
	var t := GradientTexture1D.new()
	t.gradient = courbe
	p.color_ramp = t
	g.process_material = p
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://monde/effets/fumee.png")
	m.albedo_color = Color(0.74, 0.80, 0.84)
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.6
	m.render_priority = 5
	var q := QuadMesh.new()
	q.material = m
	g.draw_pass_1 = q
	g.position = place
	return g
