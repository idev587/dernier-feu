extends Node3D
## Le monde : une île, un soleil, un ciel. La carte elle-même est dans monde/carte/.

const COULEUR_BRUME := Color(0.50, 0.66, 0.86)
const ARRIVEE := deg_to_rad(168.0)      # vers où on regarde au début : la rivière et la montagne


var terrain: Terrain
var eau: Eau
var herbe: Herbe
var vegetation: Vegetation
var flocons: Flocons

@onready var personnage: Personnage = $Personnage


func _ready() -> void:
	fait_le_soleil()
	fait_le_ciel()
	Carte.charge()

	terrain = Terrain.new()
	terrain.name = "Terrain"
	add_child(terrain)
	eau = Eau.new()
	eau.name = "Eau"
	add_child(eau)
	herbe = Herbe.new()
	herbe.name = "Herbe"
	add_child(herbe)
	vegetation = Vegetation.new()
	vegetation.name = "Vegetation"
	add_child(vegetation)
	flocons = Flocons.new()
	flocons.name = "Flocons"
	add_child(flocons)
	personnage.global_position = Carte.arrivee + Vector3.UP * 0.1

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
	add_child(Fluidite.new())


func _process(delta: float) -> void:
	# Tout suit le joueur : le sol, la mer, l'herbe et les arbres proches.
	var yeux := personnage.get_viewport().get_camera_3d().global_position
	RenderingServer.global_shader_parameter_set("oeil", yeux)
	terrain.suis(yeux)
	eau.suis(yeux)
	herbe.suis(yeux)
	vegetation.suis(yeux)
	flocons.suis(yeux, delta)
	air_du_biome(yeux, delta)


## L'air est clair dans la plaine, et chargé d'humidité dans la jungle et sous les séquoias.
func air_du_biome(yeux: Vector3, delta: float) -> void:
	var voulu := lerpf(0.0009, 0.0068, Carte.sous_bois(yeux.x, yeux.z))
	var reglages: Environment = $Ciel.environment
	var k := 1.0 if delta <= 0.0 else 1.0 - exp(-0.6 * delta)
	reglages.volumetric_fog_density = lerpf(reglages.volumetric_fog_density, voulu, k)


func fait_le_soleil() -> void:
	# Deux lumières au même endroit : une pour le monde, une pour les bras.
	# Les bras ont ainsi des ombres très fines, sans projeter deux bras qui flottent sur le sol.
	var soleil := une_lumiere("Soleil")
	soleil.light_cull_mask = 1
	soleil.shadow_caster_mask = 1
	soleil.light_energy = 3.45
	soleil.light_volumetric_fog_energy = 1.6
	soleil.directional_shadow_max_distance = 85.0
	soleil.directional_shadow_blend_splits = true

	# Lumière renvoyée par l'herbe, et clarté du ciel du côté opposé au soleil :
	# douces, sans ombre, pour que les troncs et les rochers à l'ombre ne soient pas noirs. Les mains n'y ont pas droit.
	remplissage("RenvoiDeLHerbe", Vector3(62, -52, 0), Color(1.0, 0.96, 0.72), 0.30)
	remplissage("ClarteDuCiel", Vector3(-30, -52, 0), Color(0.72, 0.86, 1.0), 0.46)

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
	reglages.ambient_light_energy = 0.55
	reglages.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	reglages.tonemap_mode = Environment.TONE_MAPPER_ACES
	reglages.tonemap_exposure = 0.78
	reglages.tonemap_white = 7.0
	reglages.adjustment_enabled = true
	reglages.adjustment_contrast = 1.09
	reglages.adjustment_saturation = 1.0

	reglages.ssao_enabled = true
	reglages.ssao_radius = 0.35
	reglages.ssao_intensity = 2.2
	reglages.ssil_enabled = true
	reglages.ssil_radius = 1.2
	reglages.ssil_intensity = 0.9

	reglages.glow_enabled = true
	reglages.glow_intensity = 0.62
	reglages.glow_bloom = 0.09
	reglages.glow_hdr_threshold = 1.1

	# L'air bleuit ce qui est loin : la montagne et l'horizon semblent vraiment lointains.
	reglages.fog_enabled = true
	reglages.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	reglages.fog_light_color = COULEUR_BRUME
	reglages.fog_light_energy = 0.9
	reglages.fog_density = 0.00062
	reglages.fog_aerial_perspective = 0.35
	reglages.fog_sky_affect = 0.0

	# Un air un peu chargé tout près : dans la forêt, on voit les rayons du soleil passer entre les arbres.
	reglages.volumetric_fog_enabled = true
	reglages.volumetric_fog_density = 0.0009            # plus dense sous les arbres, voir air_du_biome()
	reglages.volumetric_fog_albedo = Color(0.86, 0.93, 1.0)
	reglages.volumetric_fog_anisotropy = 0.62
	reglages.volumetric_fog_length = 96.0
	reglages.volumetric_fog_detail_spread = 1.6
	reglages.volumetric_fog_ambient_inject = 0.25
	reglages.volumetric_fog_sky_affect = 0.0

	var environnement := WorldEnvironment.new()
	environnement.name = "Ciel"
	environnement.environment = reglages
	add_child(environnement)
