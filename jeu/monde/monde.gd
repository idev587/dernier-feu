extends Node3D
## Le monde de la version 1 : un terrain plat, un soleil et un ciel. Rien d'autre.

const COULEUR_BRUME := Color(0.60, 0.69, 0.78)


var sol: MeshInstance3D

@onready var personnage: Personnage = $Personnage


func _ready() -> void:
	fait_le_soleil()
	fait_le_ciel()
	fait_le_sol()
	add_child(Pause.new())
	add_child(EssaiMains.new())


func _process(_delta: float) -> void:
	# Le sol suit le joueur : on peut marcher aussi loin qu'on veut.
	var p := personnage.global_position
	sol.global_position = Vector3(snappedf(p.x, 50.0), 0, snappedf(p.z, 50.0))


func fait_le_soleil() -> void:
	# Deux lumières au même endroit : une pour le monde, une pour les bras.
	# Les bras ont ainsi des ombres très fines, sans projeter deux bras qui flottent sur le sol.
	var soleil := une_lumiere("Soleil")
	soleil.light_cull_mask = 1
	soleil.shadow_caster_mask = 1
	soleil.directional_shadow_max_distance = 60.0
	soleil.directional_shadow_blend_splits = true

	var pour_les_bras := une_lumiere("SoleilDesBras")
	pour_les_bras.light_cull_mask = 2
	pour_les_bras.shadow_caster_mask = 3
	pour_les_bras.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	pour_les_bras.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	pour_les_bras.directional_shadow_max_distance = 1.2
	pour_les_bras.directional_shadow_fade_start = 1.0


func une_lumiere(nom: String) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.name = nom
	l.rotation_degrees = Vector3(-46, 128, 0)
	l.light_color = Color(1.0, 0.945, 0.86)
	l.light_energy = 1.75
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.shadow_normal_bias = 1.2
	l.shadow_blur = 1.4
	add_child(l)
	return l


func fait_le_ciel() -> void:
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://monde/ciel.gdshader")
	matiere.set_shader_parameter("brume", COULEUR_BRUME)

	var ciel := Sky.new()
	ciel.sky_material = matiere
	ciel.radiance_size = Sky.RADIANCE_SIZE_256

	var reglages := Environment.new()
	reglages.background_mode = Environment.BG_SKY
	reglages.sky = ciel
	reglages.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	reglages.ambient_light_energy = 0.72
	reglages.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	reglages.tonemap_mode = Environment.TONE_MAPPER_ACES
	reglages.tonemap_exposure = 0.80
	reglages.tonemap_white = 7.0
	reglages.adjustment_enabled = true
	reglages.adjustment_contrast = 1.03
	reglages.adjustment_saturation = 0.98

	reglages.ssao_enabled = true
	reglages.ssao_radius = 0.35
	reglages.ssao_intensity = 2.2
	reglages.ssil_enabled = true
	reglages.ssil_radius = 1.2
	reglages.ssil_intensity = 0.9

	reglages.glow_enabled = true
	reglages.glow_intensity = 0.35
	reglages.glow_bloom = 0.04
	reglages.glow_hdr_threshold = 1.1

	reglages.fog_enabled = true
	reglages.fog_mode = Environment.FOG_MODE_DEPTH
	reglages.fog_light_color = COULEUR_BRUME
	reglages.fog_light_energy = 0.9
	reglages.fog_depth_begin = 12.0
	reglages.fog_depth_end = 480.0
	reglages.fog_depth_curve = 1.0
	reglages.fog_sky_affect = 0.0

	var environnement := WorldEnvironment.new()
	environnement.name = "Ciel"
	environnement.environment = reglages
	add_child(environnement)


func fait_le_sol() -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2(1600, 1600)

	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://monde/sol.gdshader")
	matiere.set_shader_parameter("mousse_couleur", preload("res://monde/mousse_couleur.png"))
	matiere.set_shader_parameter("mousse_relief", preload("res://monde/mousse_relief.png"))
	matiere.set_shader_parameter("terre_couleur", preload("res://monde/terre_couleur.png"))
	matiere.set_shader_parameter("terre_relief", preload("res://monde/terre_relief.png"))

	sol = MeshInstance3D.new()
	sol.name = "Sol"
	sol.mesh = plan
	sol.material_override = matiere
	add_child(sol)

	var forme := CollisionShape3D.new()
	forme.shape = WorldBoundaryShape3D.new()
	var solide := StaticBody3D.new()
	solide.name = "SolSolide"
	solide.add_child(forme)
	add_child(solide)
