extends Control
## Premier écran : ouvre les gros fichiers (arbres, rochers, nature, carte), puis lance le monde.
## Les gros fichiers sont à part : une petite mise à jour ne les retélécharge pas.

const IMAGES := ["res://carte/carte.res", "res://carte/biomes.png", "res://carte/teintes.png", "res://carte/lumiere.png", "res://carte/lieux.png",
	"res://decor/loin_a/couleur.webp", "res://decor/loin_b/couleur.webp", "res://decor/loin_a/pentes.webp",
	"res://sols/sols_couleur.webp", "res://sols/sols_relief.webp"]

static var _images: Array[Resource] = []       # gardées, pour que le monde les retrouve déjà chargées

var barre: ProgressBar
var _image: Control

const ASTUCES := ["Vise le point qui brille : les bons coups s'enchaînent et rapportent bien plus.", "Un lit et une maison bien meublée : tu te réveilles reposé, et tu travailles mieux.",
	"Les coffres à moins de 14 mètres servent tout seuls quand tu fabriques ou que tu construis.", "Plonge avec C. Il y a des coffres au fond de l'eau.", "La nuit, regarde le ciel : certaines étoiles tombent vraiment.",
	"Un toit au-dessus du feu, et la pluie ne l'éteint plus.", "Au bord de l'eau douce, les cultures s'arrosent toutes seules.", "Dans une serre, les cultures grandissent bien plus vite.", "Chaque arbre abattu donne des graines : replante, rien ne repousse tout seul.",
	"M ouvre la carte. Clique dessus pour poser un repère.", "P pour voler, si tu veux voir l'île d'en haut.", "Accroupis-toi en pleine course pour glisser."]


func _ready() -> void:
	dessine()
	await get_tree().process_frame
	if not await seul():
		return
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
	for c: String in Modeles.fichiers() + Peaux.fichiers():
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
	Accueil.voulu = not Partie.nouvelle and not Touches.essai
	Partie.nouvelle = false
	get_tree().change_scene_to_file("res://monde/monde.tscn")


## Deux jeux ouverts en même temps se gênent (et l'un des deux est souvent une vieille version) : le deuxième se ferme.
static var _unique: Unique

func seul() -> bool:
	if _unique != null or Touches.essai:
		return true
	_unique = Unique.new()
	_unique.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(_unique)
	await get_tree().process_frame
	if await _unique.prend(Unique.JEU):
		var t := get_tree().create_timer(12.0)
		t.timeout.connect(refais_le_lanceur)
		return true
	barre.visible = false
	var l := Label.new()
	l.text = "Le jeu est déjà ouvert dans une autre fenêtre."
	l.add_theme_font_size_override("font_size", 30)
	l.set_anchors_and_offsets_preset(PRESET_CENTER)
	l.grow_horizontal = GROW_DIRECTION_BOTH
	add_child(l)
	await get_tree().create_timer(3.5).timeout
	get_tree().quit()
	return false


## Le lanceur ne peut pas se remplacer lui-même : c'est le jeu qui s'en charge, une fois que le lanceur est fermé.
static func refais_le_lanceur() -> void:
	var ici := OS.get_executable_path().get_base_dir().path_join("lanceur.pck")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dossier="):
			ici = a.trim_prefix("dossier=").path_join("lanceur.pck")
	if not FileAccess.file_exists(ici) or not FileAccess.file_exists("res://interface/lanceur.bin"):
		return
	var neuf := FileAccess.get_file_as_bytes("res://interface/lanceur.bin")
	if neuf.size() < 1000 or neuf == FileAccess.get_file_as_bytes(ici):
		return
	var f := FileAccess.open(ici + ".neuf", FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(neuf)
	f.close()
	if FileAccess.get_file_as_bytes(ici + ".neuf") != neuf:            # disque plein ou coupure : on ne touche à rien
		DirAccess.remove_absolute(ici + ".neuf")
		return
	DirAccess.remove_absolute(ici + ".avant")
	if DirAccess.rename_absolute(ici, ici + ".avant") != OK:           # le lanceur est encore ouvert : la prochaine fois
		DirAccess.remove_absolute(ici + ".neuf")
		return
	if DirAccess.rename_absolute(ici + ".neuf", ici) != OK:
		DirAccess.rename_absolute(ici + ".avant", ici)
	print("lanceur mis à jour")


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
	Accueil.image = -1
	Accueil.zoom = 0.0
	var fond := Accueil.tableau()
	_image = fond.get_node_or_null("Image")
	add_child(fond)

	var bas := VBoxContainer.new()
	bas.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	bas.grow_vertical = GROW_DIRECTION_BEGIN
	bas.offset_left = 120
	bas.offset_bottom = -74
	bas.add_theme_constant_override("separation", 12)
	add_child(bas)
	bas.add_child(Accueil.titre(76))
	bas.add_child(Style.ombre(Style.texte(ASTUCES.pick_random(), 21, Color(1, 1, 1, 0.78))))

	barre = ProgressBar.new()
	barre.show_percentage = false
	barre.custom_minimum_size = Vector2(0, 4)
	barre.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	barre.grow_vertical = GROW_DIRECTION_BEGIN
	barre.offset_left = 120
	barre.offset_right = -120
	barre.offset_top = -48
	barre.offset_bottom = -44
	barre.add_theme_stylebox_override("background", trait_fin(Color(1, 1, 1, 0.10)))
	barre.add_theme_stylebox_override("fill", trait_fin(Color(0.98, 0.52, 0.16)))
	add_child(barre)

	var version := Label.new()
	version.text = "Version %s" % ProjectSettings.get_setting("application/config/version")
	version.modulate = Color(1, 1, 1, 0.35)
	version.add_theme_font_size_override("font_size", 18)
	version.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 28)
	version.grow_horizontal = GROW_DIRECTION_BEGIN
	add_child(version)


## L'image avance très doucement pendant que ça charge.
func _process(delta: float) -> void:
	if _image:
		Accueil.zoom += minf(delta, 0.05) * 0.0045
		Accueil.avance(_image)


func trait_fin(couleur: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(3)
	return s
