extends Node3D
## Le monde : une île, un soleil, un ciel. La carte elle-même est dans monde/carte/.

const COULEUR_BRUME := Color(0.47, 0.58, 0.76)
const EXPOSITION := 0.72               # réglage de l'appareil photo, en plein soleil
const CLARTE := 1.15                   # lumière du ciel dans les ombres
const ARRIVEE := deg_to_rad(163.0)      # vers où on regarde au début : la rivière et le volcan


var terrain: Terrain
var eau: Eau
var herbe: Herbe
var litiere: Litiere
var vegetation: Vegetation
var flocons: Flocons
var ambiance: Ambiance
var volcan: Volcan
var partie: Partie
var journee: Journee
var meteo: Meteo
var oreilles: Oreilles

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
	litiere = Litiere.new()
	add_child(litiere)
	vegetation = Vegetation.new()
	vegetation.name = "Vegetation"
	add_child(vegetation)
	flocons = Flocons.new()
	flocons.name = "Flocons"
	add_child(flocons)
	ambiance = Ambiance.new()
	add_child(ambiance)
	volcan = Volcan.new()
	add_child(volcan)
	personnage.global_position = Carte.arrivee + Vector3.UP * 0.1

	# La caméra est à sa place dès la toute première image.
	var vue: Vue = personnage.get_node("Vue")
	vue.lacet = ARRIVEE
	vue._process(0.0)

	_process(0.0)                          # l'herbe aussi est en place tout de suite

	# La survie : le sac, la faim, les constructions, la sauvegarde.
	partie = Partie.new()
	add_child(partie)
	partie.installe(self)

	# Tout est prêt d'avance : pas de saccade au premier coup de poing.
	Sons.prepare()
	Effets.prepare(self, vue.camera.global_position - vue.camera.global_basis.z * 12.0 + Vector3.DOWN * 4.0)

	journee = Journee.new()
	add_child(journee)
	journee.installe(self)
	meteo = Meteo.new()
	meteo.journee = journee
	meteo.partie = partie
	add_child(meteo)
	oreilles = Oreilles.new()
	add_child(oreilles)
	oreilles.installe(self)
	air_du_biome(vue.camera.global_position, 0.0)

	_teintes = Teintes.new()
	add_child(_teintes)
	var pause := Pause.new()
	pause.partie = partie
	add_child(pause)
	add_child(Aide.new())
	add_child(Fluidite.new())
	if Accueil.voulu:
		Accueil.voulu = false
		add_child(Accueil.new())


func _process(delta: float) -> void:
	# Tout suit le joueur : le sol, la mer, l'herbe et les arbres proches.
	var yeux := personnage.get_viewport().get_camera_3d().global_position
	RenderingServer.global_shader_parameter_set("oeil", yeux)
	chrono("terrain", terrain.suis, yeux)
	eau.suis(yeux)
	chrono("herbe", herbe.suis, yeux)
	litiere.suis(yeux)
	chrono("plantes", vegetation.suis, yeux)
	flocons.suis(yeux, delta)
	ambiance.suis(yeux, delta)
	volcan.surveille(personnage)
	if journee:
		air_du_biome(yeux, delta)
		sous_la_surface(yeux, delta)


var _teintes: Teintes
var _sous := false
var _souffle := 0.0

## La tête sous l'eau : on ne voit plus loin, tout devient bleu-vert, les sons s'étouffent et des bulles montent.
func sous_la_surface(yeux: Vector3, delta: float) -> void:
	var surface := Carte.eau(yeux.x, yeux.z)
	var dedans := yeux.y < surface - 0.04
	var reglages: Environment = $Ciel.environment
	if dedans != _sous:
		_sous = dedans
		var m: ShaderMaterial = (_teintes.get_child(0) as ColorRect).material
		m.set_shader_parameter("sous_l_eau", 1.0 if dedans else 0.0)
		Sons.etouffe(dedans)
		reglages.fog_sky_affect = 1.0 if dedans else 0.0
		reglages.fog_aerial_perspective = 0.0 if dedans else 0.22
		if dedans:
			_souffle = 0.6
			partie.fonds.bulles(yeux - personnage.get_node("Vue").camera.global_basis.z * 0.5 + Vector3.DOWN * 0.2, 40)
		else:
			journee.regle()
	if dedans:
		var fond := clampf((surface - yeux.y) / 14.0, 0.0, 1.0)
		var jour: float = maxf(Journee.lumieres().jour, 0.10)
		reglages.fog_density = lerpf(0.062, 0.100, fond) * (0.42 if partie.inventaire.habit("vue") > 0.0 else 1.0)      # avec un masque, on voit loin
		reglages.fog_light_color = Color(0.105, 0.40, 0.43).lerp(Color(0.035, 0.175, 0.235), fond) * jour
		_souffle -= delta
		if _souffle <= 0.0:
			_souffle = randf_range(2.6, 4.2)
			var camera: Camera3D = personnage.get_node("Vue").camera
			partie.fonds.bulles(camera.global_transform * Vector3(randf_range(-0.08, 0.08), -0.20, -0.42), 12)
			Sons.joue_ici(self, "bulles")


## Fait le travail, et note le temps qu'il a pris (voir Fluidite).
func chrono(nom: String, travail: Callable, yeux: Vector3) -> void:
	var debut := Time.get_ticks_usec()
	travail.call(yeux)
	Fluidite.mesure(nom, Time.get_ticks_usec() - debut)


## L'air est clair dans la plaine, et chargé d'humidité dans la jungle, sous les séquoias et dans le marais.
func air_du_biome(yeux: Vector3, delta: float) -> void:
	var voulu := lerpf(0.0004, 0.0044, Carte.sous_bois(yeux.x, yeux.z))
	_couvert = lerpf(_couvert, sous_les_arbres(yeux), 1.0 if delta <= 0.0 else 1.0 - exp(-0.8 * delta))
	voulu = maxf(voulu, lerpf(0.0004, 0.0036, _couvert))                  # dans n'importe quel bois, le soleil dessine des rayons
	voulu += 0.0016 * Journee.brume_du_matin() * (1.0 - Journee.gris)
	voulu = lerpf(voulu, 0.0105, Carte.lieu(yeux.x, yeux.z, 0))          # le marais fume
	voulu += 0.0022 * Journee.pluie
	var reglages: Environment = $Ciel.environment
	var k := 1.0 if delta <= 0.0 else 1.0 - exp(-0.6 * delta)
	reglages.volumetric_fog_density = lerpf(reglages.volumetric_fog_density, voulu, k)

	# À l'ombre des arbres ou d'une montagne, l'œil s'habitue : on y voit clair, et les trouées de ciel éblouissent.
	var ombre := 0.0
	for p: Vector2 in [Vector2.ZERO, Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9)]:
		ombre += maxf(Carte.sous_les_arbres(yeux.x + p.x, yeux.z + p.y), 1.0 - Carte.soleil(yeux.x + p.x, yeux.z + p.y)) / 5.0
	_regarde_l_ombre -= delta
	if _regarde_l_ombre <= 0.0 and journee:
		_regarde_l_ombre = 0.3
		_ombre = ombre_des_arbres(yeux)
	ombre = maxf(ombre, _ombre * 0.80)
	var touffu := Carte.sous_bois(yeux.x, yeux.z)           # en pleine jungle, encore plus
	k = 1.0 if delta <= 0.0 else 1.0 - exp(-0.9 * delta)
	var ouverture := lerpf(1.0, lerpf(1.46, 1.50, touffu), smoothstep(0.22, 0.86, ombre))
	var clarte := lerpf(1.0, lerpf(2.7, 3.2, touffu), smoothstep(0.10, 0.80, ombre))      # à la lisière aussi, l'ombre reste lisible
	if partie and partie.batiments.a_l_abri(yeux):          # dans une maison, l'œil s'ouvre encore plus
		ouverture = 1.92                                   # pas trop : il doit y faire plus sombre que dehors
		clarte = lerpf(2.6, 2.9, journee._dernier.jour)
	if Journee.nuit():                                     # la nuit, l'ombre des arbres ne compte plus
		ouverture = lerpf(ouverture, 1.0, 0.6)
		if partie and partie.vie.effets.has("nuit"):       # potion du chat
			ouverture *= 2.1
			clarte *= 3.2
	ouverture *= journee.exposition
	clarte *= journee.ambiante
	if delta > 0.0 and EXPOSITION * ouverture < reglages.tonemap_exposure:      # en sortant au soleil, l'œil se referme vite
		k = 1.0 - exp(-2.4 * delta)
	reglages.tonemap_exposure = lerpf(reglages.tonemap_exposure, EXPOSITION * ouverture, k)
	reglages.ambient_light_energy = lerpf(reglages.ambient_light_energy, CLARTE * clarte, k)


var _couvert := 0.0

## Combien d'arbres il y a dans les 20 m autour : 0 en plaine, 1 en pleine forêt.
func sous_les_arbres(yeux: Vector3) -> float:
	var s := 0.0
	for i in 8:
		var v := Vector2.from_angle(i * TAU / 8.0) * (9.0 if i % 2 == 0 else 19.0)
		s += Carte.sous_les_arbres(yeux.x + v.x, yeux.z + v.y)
	return smoothstep(0.12, 0.60, s / 8.0)


var _ombre := 0.0
var _regarde_l_ombre := 0.0
var _houppiers := {}                    # modèle d'arbre → [centre du feuillage, rayon]

## La carte connaît l'ombre des forêts, pas celle d'un arbre seul. On regarde donc si un feuillage est entre le soleil
## et l'endroit qu'on a devant les pieds : 0 en plein soleil, 1 tout à l'ombre.
func ombre_des_arbres(yeux: Vector3) -> float:
	var debut := Time.get_ticks_usec()
	var soleil: Vector3 = journee._dernier.astre
	if soleil.y < 0.08 or Journee.nuit():
		return 0.0
	var avant: Vector3 = -personnage.get_node("Vue").camera.global_basis.z
	avant = Vector3(avant.x, 0, avant.z).normalized()
	var points: Array[Vector3] = [yeux, yeux + avant * 2.5 + Vector3.DOWN * 1.4, yeux + avant * 6.0 + Vector3.DOWN * 1.2]
	var ombres: Array[float] = [0.0, 0.0, 0.0]
	for p: Vegetation.Plant in vegetation._presents:
		for a: Variant in p.noeuds:
			if not is_instance_valid(a) or a.coups_restants <= 0:
				continue
			var nom: String = a.get_meta("fichier", "")
			if not _houppiers.has(nom):
				var f := a.get_node_or_null("Feuilles0") as MeshInstance3D
				var b := f.mesh.get_aabb() if f else AABB()
				_houppiers[nom] = [b.get_center(), (b.size.x + b.size.z) * 0.21]
			var h: Array = _houppiers[nom]
			var rayon: float = h[1] * p.taille
			var centre: Vector3 = a.global_transform * (h[0] as Vector3)
			for i in 3:
				var d := centre - points[i]
				var t := d.dot(soleil)
				if t > 0.0:
					ombres[i] += maxf(1.25 - (d - soleil * t).length() / maxf(rayon, 0.1), 0.0) * 1.6
	Fluidite.mesure("ombre", Time.get_ticks_usec() - debut)
	return (minf(ombres[0], 1.0) + minf(ombres[1], 1.0) + minf(ombres[2], 1.0)) / 3.0


func fait_le_soleil() -> void:
	# Deux lumières au même endroit : une pour le monde, une pour les bras.
	# Les bras ont ainsi des ombres très fines, sans projeter deux bras qui flottent sur le sol.
	var soleil := une_lumiere("Soleil")
	soleil.light_cull_mask = 1
	soleil.shadow_caster_mask = 1 | Silhouette.CALQUE
	soleil.light_energy = 3.2
	soleil.light_volumetric_fog_energy = 0.7
	soleil.directional_shadow_max_distance = 85.0
	soleil.directional_shadow_blend_splits = true

	# Lumière renvoyée par l'herbe, et clarté du ciel du côté opposé au soleil :
	# douces, sans ombre, pour que les troncs et les rochers à l'ombre ne soient pas noirs. Les mains n'y ont pas droit.
	remplissage("RenvoiDeLHerbe", Vector3(62, 124, 0), Color(1.0, 0.92, 0.70), 0.12)
	remplissage("ClarteDuCiel", Vector3(-28, 108, 0), Color(0.66, 0.78, 1.0), 0.34)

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
	l.light_color = Color(1.0, 0.915, 0.79)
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
	reglages.ambient_light_energy = CLARTE
	reglages.ambient_light_color = Color(0.60, 0.62, 0.50)          # la lumière renvoyée par la terre et les feuilles
	reglages.ambient_light_sky_contribution = 0.45
	reglages.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	reglages.tonemap_mode = Environment.TONE_MAPPER_ACES
	reglages.tonemap_exposure = EXPOSITION
	reglages.tonemap_white = 7.0
	reglages.adjustment_enabled = true
	reglages.adjustment_color_correction = Teintes.table()

	reglages.ssao_enabled = true
	reglages.ssao_radius = 0.9
	reglages.ssao_intensity = 3.2

	reglages.glow_enabled = true
	reglages.glow_intensity = 0.62
	reglages.glow_bloom = 0.05
	reglages.glow_hdr_threshold = 1.15

	# L'air bleuit ce qui est loin : la montagne et l'horizon semblent vraiment lointains.
	reglages.fog_enabled = true
	reglages.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	reglages.fog_light_color = COULEUR_BRUME
	reglages.fog_light_energy = 0.90
	reglages.fog_density = 0.00050
	reglages.fog_aerial_perspective = 0.22
	reglages.fog_sky_affect = 0.0

	# Un air un peu chargé tout près : dans la forêt, on voit les rayons du soleil passer entre les arbres.
	reglages.volumetric_fog_enabled = true
	reglages.volumetric_fog_density = 0.0004            # plus dense sous les arbres, voir air_du_biome()
	reglages.volumetric_fog_albedo = Color(0.66, 0.79, 1.0)
	reglages.volumetric_fog_anisotropy = 0.62
	reglages.volumetric_fog_length = 96.0
	reglages.volumetric_fog_detail_spread = 1.6
	reglages.volumetric_fog_ambient_inject = 0.25
	reglages.volumetric_fog_sky_affect = 0.0

	var environnement := WorldEnvironment.new()
	environnement.name = "Ciel"
	environnement.environment = reglages
	environnement.compositor = Compositor.new()
	environnement.compositor.compositor_effects = [Nettoie.new()]
	add_child(environnement)
