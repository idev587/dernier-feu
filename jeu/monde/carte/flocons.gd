class_name Flocons
extends GPUParticles3D
## Quand on entre dans la zone froide, quelques flocons tombent autour du joueur.

const ZONE := Vector3(16, 9, 16)

var _envie := 0.0


func _ready() -> void:
	amount = 1400
	lifetime = 9.0
	preprocess = 6.0
	local_coords = false
	fixed_fps = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(-ZONE * 1.5, ZONE * 3.0)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	emitting = false

	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = ZONE
	p.direction = Vector3(0.86, -1.6, 0.51)
	p.spread = 14.0
	p.initial_velocity_min = 0.75
	p.initial_velocity_max = 1.45
	p.gravity = Vector3.ZERO
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.35
	p.turbulence_noise_scale = 3.0
	p.turbulence_influence_min = 0.03
	p.turbulence_influence_max = 0.09
	p.scale_min = 0.5
	p.scale_max = 1.3
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0))
	courbe.add_point(Vector2(0.12, 1))
	courbe.add_point(Vector2(0.88, 1))
	courbe.add_point(Vector2(1, 0))
	var t := CurveTexture.new()
	t.curve = courbe
	p.scale_curve = t
	process_material = p

	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://monde/effets/poussiere.png")
	m.albedo_color = Color(0.93, 0.96, 1.0, 0.95)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	Journee.suit(m)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.034
	q.material = m
	draw_pass_1 = q


func suis(yeux: Vector3, delta: float) -> void:
	global_position = yeux + Vector3(0, 4.0, 0)
	_envie = lerpf(_envie, Carte.neige(yeux.x, yeux.z), 1.0 - exp(-0.8 * delta))
	emitting = _envie > 0.15
	amount_ratio = clampf(_envie, 0.05, 1.0)
