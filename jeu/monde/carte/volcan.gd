class_name Volcan
extends Node3D
## Le cœur du volcan : le lac de lave, sa lueur, et la fumée qu'on voit de toute l'île.

const FUMEE_HAUTE := 60.0               # secondes de vie d'une bouffée

var centre: Vector3                     # au milieu du lac de lave
var rayon := 20.0
var _sur := Vector3.ZERO                # dernier endroit sûr
var _brule := false


func _ready() -> void:
	name = "Volcan"
	var c: Dictionary = Carte.infos.cratere
	centre = Vector3(c.centre[0], c.niveau, c.centre[1])
	rayon = c.rayon
	fait_la_lave()
	fait_la_lueur()
	add_child(fumee(c.bord))


## Le joueur est-il tombé dans la lave ?
func brule(pieds: Vector3) -> bool:
	return pieds.y < centre.y + 0.25 and Vector2(pieds.x - centre.x, pieds.z - centre.z).length() < rayon + 2.0


## Tomber dans la lave : l'écran rougit, puis on se retrouve au dernier endroit sûr, au bord du cratère.
func surveille(personnage: Personnage) -> void:
	var p := personnage.global_position
	if Vector2(p.x - centre.x, p.z - centre.z).length() > 300.0:
		return
	if brule(p) and not _brule and personnage.vie.vivant:
		_brule = true
		personnage.vie.perd(55.0, "lave")          # une fois, on s'en sort de justesse ; deux fois de suite, non
		var voile := CanvasLayer.new()
		voile.layer = 40
		var rouge := ColorRect.new()
		rouge.set_anchors_preset(Control.PRESET_FULL_RECT)
		rouge.color = Color(1.0, 0.25, 0.02, 0.0)
		voile.add_child(rouge)
		add_child(voile)
		var t := create_tween()
		t.tween_property(rouge, "color", Color(0.9, 0.18, 0.0, 0.85), 0.25)
		t.tween_property(rouge, "color", Color(0, 0, 0, 1), 0.35)
		t.tween_callback(func() -> void:
			if not personnage.vie.vivant:
				return
			personnage.global_position = _sur
			personnage.velocity = Vector3.ZERO
			personnage.reset_physics_interpolation())
		t.tween_interval(0.35)
		t.tween_property(rouge, "color", Color(0, 0, 0, 0), 0.9)
		t.tween_callback(func() -> void:
			voile.queue_free()
			_brule = false)
	elif personnage.is_on_floor() and Vector2(p.x - centre.x, p.z - centre.z).length() > float(Carte.infos.cratere.tete) + 1.0:
		_sur = p + Vector3.UP * 0.2


func fait_la_lave() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/lave.gdshader")
	var forme := CylinderMesh.new()
	forme.top_radius = rayon + 4.0
	forme.bottom_radius = rayon + 4.0
	forme.height = 0.02
	forme.radial_segments = 48
	forme.rings = 1
	var n := MeshInstance3D.new()
	n.name = "Lave"
	n.mesh = forme
	n.material_override = m
	n.position = centre
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func fait_la_lueur() -> void:
	var l := OmniLight3D.new()
	l.name = "Lueur"
	l.light_color = Color(1.0, 0.36, 0.10)
	l.light_energy = 7.0
	l.omni_range = rayon * 3.4
	l.omni_attenuation = 0.9
	l.position = centre + Vector3.UP * 9.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 380.0
	l.distance_fade_length = 120.0
	add_child(l)


func fumee(bord: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.name = "Fumee"
	g.amount = 80
	g.lifetime = FUMEE_HAUTE
	g.preprocess = FUMEE_HAUTE
	g.fixed_fps = 20
	g.visibility_aabb = AABB(Vector3(-600, -80, -600), Vector3(1200, 900, 1200))
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = rayon * 0.55
	p.direction = Vector3(0.25, 1.0, 0.1)
	p.spread = 9.0
	p.initial_velocity_min = 4.2
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0.055, -0.035, 0.03)          # le vent la couche peu à peu
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -2.0
	p.angular_velocity_max = 2.0
	p.scale_min = 46.0
	p.scale_max = 66.0
	var grandit := Curve.new()
	grandit.add_point(Vector2(0, 0.55))
	grandit.add_point(Vector2(0.3, 1.5))
	grandit.add_point(Vector2(1, 4.2))
	grandit.max_value = 5.0
	var courbe := CurveTexture.new()
	courbe.curve = grandit
	p.scale_curve = courbe
	var couleurs := Gradient.new()
	couleurs.set_color(0, Color(0.42, 0.34, 0.31, 0.0))
	couleurs.set_color(1, Color(0.80, 0.80, 0.82, 0.0))
	couleurs.add_point(0.05, Color(0.40, 0.34, 0.32, 0.85))
	couleurs.add_point(0.30, Color(0.58, 0.55, 0.54, 0.72))
	couleurs.add_point(0.70, Color(0.74, 0.73, 0.74, 0.34))
	var t := GradientTexture1D.new()
	t.gradient = couleurs
	p.color_ramp = t
	g.process_material = p
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://monde/effets/fumee.png")
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 14.0
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 6.0
	m.distance_fade_max_distance = 45.0
	m.render_priority = 6
	Journee.suit(m)
	var q := QuadMesh.new()
	q.material = m
	g.draw_pass_1 = q
	g.position = Vector3(centre.x, bord - 34.0, centre.z)
	return g
