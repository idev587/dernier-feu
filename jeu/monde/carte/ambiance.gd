class_name Ambiance
extends Node3D
## La vie de l'air : du pollen qui brille dans les rayons de soleil, et de temps en temps une feuille qui tombe des arbres.

var _pollen: GPUParticles3D
var _vertes: GPUParticles3D
var _dorees: GPUParticles3D
var _foret := 0.0
var _dore := 0.0


func _ready() -> void:
	name = "Ambiance"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pollen = pollen()
	add_child(_pollen)
	_vertes = feuilles("jungle", 30)
	_dorees = feuilles("dore", 60)


func pollen() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 420
	g.lifetime = 11.0
	g.preprocess = 8.0
	g.local_coords = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-16, -8, -16), Vector3(32, 16, 32))
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 3.6, 11)
	p.direction = Vector3(0.86, 0.1, 0.51)
	p.spread = 60.0
	p.initial_velocity_min = 0.04
	p.initial_velocity_max = 0.22
	p.gravity = Vector3.ZERO
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.25
	p.turbulence_noise_scale = 2.2
	p.turbulence_influence_min = 0.02
	p.turbulence_influence_max = 0.07
	p.scale_min = 0.5
	p.scale_max = 1.4
	var rampe := Gradient.new()
	rampe.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	rampe.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t := GradientTexture1D.new()
	t.gradient = rampe
	p.color_ramp = t
	g.process_material = p
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/pollen.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.016
	q.material = m
	g.draw_pass_1 = q
	return g


func feuilles(espece: String, combien: int) -> GPUParticles3D:
	var g := Effets.grains(self, Vector3.ZERO, combien, 13.0, Effets.une_feuille(espece))
	g.finished.disconnect(g.queue_free)
	g.one_shot = false
	g.explosiveness = 0.0
	g.randomness = 0.6
	g.emitting = false
	g.visibility_aabb = AABB(Vector3(-22, -22, -22), Vector3(44, 30, 44))
	var r := Effets.reglages_feuilles(Vector3(15, 2.5, 15), 0.2)
	r.gravite = 1.25
	Effets.regle(g, r)
	return g


func suis(yeux: Vector3, delta: float) -> void:
	var k := 1.0 if delta <= 0.0 else 1.0 - exp(-0.7 * delta)
	var froid := Carte.neige(yeux.x, yeux.z)
	var arbres := (Carte.sous_les_arbres(yeux.x + 6, yeux.z) + Carte.sous_les_arbres(yeux.x - 6, yeux.z) + Carte.sous_les_arbres(yeux.x, yeux.z + 6) + Carte.sous_les_arbres(yeux.x, yeux.z - 6)) / 4.0
	var roux := Carte.dore(yeux.x, yeux.z)
	_foret = lerpf(_foret, arbres * (1.0 - roux) * (1.0 - froid), k)
	_dore = lerpf(_dore, roux * smoothstep(0.05, 0.4, arbres), k)
	_pollen.global_position = yeux + Vector3(0, 0.6, 0)
	_pollen.amount_ratio = clampf(1.0 - froid, 0.02, 1.0)
	_pollen.emitting = froid < 0.8
	tombe(_vertes, _foret, yeux)
	tombe(_dorees, _dore, yeux)


func tombe(g: GPUParticles3D, envie: float, yeux: Vector3) -> void:
	g.global_position = yeux + Vector3(0, 8.5, 0)
	g.emitting = envie > 0.12
	g.amount_ratio = clampf(envie, 0.1, 1.0)
