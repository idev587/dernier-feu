extends Node3D
## Le monde : un pré plat, un soleil, un ciel, et des arbres à abattre.

const COULEUR_BRUME := Color(0.60, 0.69, 0.78)
const ARRIVEE := deg_to_rad(170.0)      # vers où on regarde au début


var sol: MeshInstance3D
var herbe: Herbe

@onready var personnage: Personnage = $Personnage


func _ready() -> void:
	fait_le_soleil()
	fait_le_ciel()
	fait_le_sol()

	herbe = Herbe.new()
	herbe.name = "Herbe"
	add_child(herbe)

	# Le terrain est tourné pour arriver avec le soleil dans le dos.
	var terrain := EssaiArbres.new()
	terrain.name = "Terrain"
	terrain.rotation.y = ARRIVEE
	add_child(terrain)

	# La caméra est à sa place dès la toute première image.
	var vue: Vue = personnage.get_node("Vue")
	vue.lacet = ARRIVEE
	vue._process(0.0)

	_process(0.0)                          # l'herbe aussi est en place tout de suite

	# Ce qu'on gagne en frappant va dans l'inventaire, et un petit avis s'affiche.
	var inventaire := Inventaire.new()
	inventaire.name = "Inventaire"
	personnage.add_child(inventaire)
	var avis := Avis.new()
	avis.name = "Avis"
	add_child(avis)
	vue.frappe.gagne.connect(inventaire.ajoute)
	inventaire.change.connect(avis.montre)

	# Tout est prêt d'avance : pas de saccade au premier coup de poing.
	Sons.prepare()
	Effets.prepare(self, vue.camera.global_position - vue.camera.global_basis.z * 12.0 + Vector3.DOWN * 4.0)

	add_child(Pause.new())


func _process(_delta: float) -> void:
	# Le sol suit le joueur : on peut marcher aussi loin qu'on veut.
	var p := personnage.global_position
	sol.global_position = Vector3(snappedf(p.x, 50.0), 0, snappedf(p.z, 50.0))

	var yeux := personnage.get_viewport().get_camera_3d().global_position
	RenderingServer.global_shader_parameter_set("oeil", yeux)
	herbe.suis(yeux)


func fait_le_soleil() -> void:
	# Deux lumières au même endroit : une pour le monde, une pour les bras.
	# Les bras ont ainsi des ombres très fines, sans projeter deux bras qui flottent sur le sol.
	var soleil := une_lumiere("Soleil")
	soleil.light_cull_mask = 1
	soleil.shadow_caster_mask = 1
	soleil.light_energy = 2.75
	soleil.directional_shadow_max_distance = 85.0
	soleil.directional_shadow_blend_splits = true

	# Lumière renvoyée par l'herbe, et clarté du ciel du côté opposé au soleil :
	# douces, sans ombre, pour que les troncs et les rochers à l'ombre ne soient pas noirs. Les mains n'y ont pas droit.
	remplissage("RenvoiDeLHerbe", Vector3(62, -52, 0), Color(0.95, 1.0, 0.72), 0.42)
	remplissage("ClarteDuCiel", Vector3(-30, -52, 0), Color(0.84, 0.92, 1.0), 0.62)

	var pour_les_bras := une_lumiere("SoleilDesBras")
	pour_les_bras.light_cull_mask = 2
	pour_les_bras.shadow_caster_mask = 3
	pour_les_bras.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	pour_les_bras.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	pour_les_bras.directional_shadow_max_distance = 1.2
	pour_les_bras.directional_shadow_fade_start = 1.0


func remplissage(nom: String, angles: Vector3, couleur: Color, force: float) -> void:
	var l := DirectionalLight3D.new()
	l.name = nom
	l.rotation_degrees = angles
	l.light_color = couleur
	l.light_energy = force
	l.light_specular = 0.0
	l.light_cull_mask = 1
	l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(l)


func une_lumiere(nom: String) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.name = nom
	l.rotation_degrees = Nuages.SOLEIL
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
	matiere.shader = preload("res://monde/ciel/ciel.gdshader")
	var cartes := Nuages.installe(get_tree()).textures()
	for i in cartes.size():
		matiere.set_shader_parameter("carte_%d" % i, cartes[i])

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
