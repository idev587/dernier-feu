extends Control
## Premier écran : ouvre les gros fichiers (arbres, rochers, nature, carte), puis lance le monde.
## Les gros fichiers sont à part : une petite mise à jour ne les retélécharge pas.

const IMAGES := ["res://carte/carte.res", "res://carte/biomes.png", "res://carte/teintes.png", "res://carte/lumiere.png", "res://carte/lieux.png",
	"res://decor/loin_a/couleur.webp", "res://decor/loin_b/couleur.webp", "res://decor/loin_a/pentes.webp",
	"res://sols/sols_couleur.webp", "res://sols/sols_relief.webp"]

static var _images: Array[Resource] = []       # gardées, pour que le monde les retrouve déjà chargées

var barre: ProgressBar


func _ready() -> void:
	dessine()
	await get_tree().process_frame
	ouvre_les_gros_fichiers()
	Partie.lis_l_heure()                               # le ciel de l'heure où on s'était arrêté
	var nuages := Nuages.installe(get_tree())
	if nuages.fini:
		nuages.refais()
	# le ciel se dessine pendant que les arbres se chargent

	# Tout se charge en même temps, en arrière-plan ; la barre avance à chaque fichier prêt.
	var fichiers := {}
	for e: String in Decor.fichiers(Vegetation.ARBRES + Vegetation.rochers_presents()):
		fichiers[Decor.chemin(e)] = e
	for c: String in Scans.fichiers():
		fichiers[c] = ""
	for c: String in IMAGES:
		fichiers[c] = ""
	for c: String in Modeles.fichiers():
		fichiers[c] = ""
	for c: String in fichiers:
		ResourceLoader.load_threaded_request(c)
	var prets := 0
	for c: String in fichiers:
		while ResourceLoader.load_threaded_get_status(c) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		var r := ResourceLoader.load_threaded_get(c)
		if fichiers[c] == "":
			_images.append(r)
		else:
			Decor.garde(fichiers[c], r)
		prets += 1
		barre.value = 100.0 * prets / fichiers.size()

	while not nuages.fini:
		await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://monde/monde.tscn")


## Le lanceur range les fichiers à côté du jeu et note leur nom dans installe.json.
func ouvre_les_gros_fichiers() -> void:
	var dossier := OS.get_executable_path().get_base_dir()
	for a in OS.get_cmdline_user_args():      # pour les essais
		if a.begins_with("dossier="):
			dossier = a.trim_prefix("dossier=")
	var liste := dossier.path_join("installe.json")
	if not FileAccess.file_exists(liste):
		return
	var installe = JSON.parse_string(FileAccess.get_file_as_string(liste))
	if not installe is Dictionary:
		return
	for nom: String in installe.get("fichiers", {}):
		if nom == "jeu.pck":
			continue
		var empreinte := str(installe.fichiers[nom].sha256).left(10)
		var chemin := dossier.path_join("%s_%s.%s" % [nom.get_basename(), empreinte, nom.get_extension()])
		if not ProjectSettings.load_resource_pack(chemin, false):
			push_error("fichier illisible : " + chemin)


func dessine() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color(0.03, 0.035, 0.04)
	fond.set_anchors_preset(PRESET_FULL_RECT)
	add_child(fond)

	barre = ProgressBar.new()
	barre.show_percentage = false
	barre.custom_minimum_size = Vector2(360, 5)
	barre.set_anchors_and_offsets_preset(PRESET_CENTER)
	barre.add_theme_stylebox_override("background", trait_fin(Color(1, 1, 1, 0.10)))
	barre.add_theme_stylebox_override("fill", trait_fin(Color(0.98, 0.52, 0.16)))
	add_child(barre)


func trait_fin(couleur: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(3)
	return s
