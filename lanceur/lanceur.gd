extends Control
## La petite fenêtre qui s'ouvre avant le jeu.
##
## 1. Elle demande à GitHub s'il y a une nouvelle version.
## 2. S'il y en a une, elle télécharge seulement les fichiers qui ont changé.
## 3. Elle lance le jeu.
##
## Pas d'internet, ou GitHub en panne ? Elle lance la version déjà installée.

const DEPOT := "idev587/dernier-feu"
const BRANCHE := "jeu"
const ATTENTE := 5.0            # secondes avant de laisser tomber et de lancer le jeu

var dossier: String
var installe := {}
var texte: Label
var detail: Label
var barre: ProgressBar


func _ready() -> void:
	dossier = option("dossier", OS.get_executable_path().get_base_dir())
	dessine()
	installe = lis_json(dossier.path_join("installe.json"))
	await get_tree().process_frame
	# Un double-clic de trop : un lanceur travaille déjà, ou le jeu est déjà ouvert.
	var unique := Unique.new()
	add_child(unique)
	if not await unique.prend(Unique.LANCEUR):
		get_tree().quit()
		return
	if await unique.repond(Unique.JEU):
		dis("Le jeu est déjà ouvert.", "Regarde dans la barre des tâches, en bas de l'écran.")
		await get_tree().create_timer(3.5).timeout
		get_tree().quit()
		return
	var erreur := await met_a_jour()
	if erreur != "":
		print("mise à jour : ", erreur)
	await lance_le_jeu()


func met_a_jour() -> String:
	dis("Recherche d'une mise à jour…")
	var base := option("adresse", "")
	if base == "":
		# Le numéro exact de la dernière version : on est sûr de ne pas recevoir une vieille copie.
		var r := await demande("https://api.github.com/repos/%s/commits/%s" % [DEPOT, BRANCHE], ["Accept: application/vnd.github.sha"])
		var numero := r.get_string_from_utf8().strip_edges()
		if numero.length() != 40:
			numero = BRANCHE
		base = "https://raw.githubusercontent.com/%s/%s" % [DEPOT, numero]

	var recu := await demande(base + "/version.json", [])
	var nouveau = JSON.parse_string(recu.get_string_from_utf8()) if recu.size() > 0 else null
	if not nouveau is Dictionary or not nouveau.has("fichiers"):
		return "pas de réponse"

	var a_prendre := []
	for nom: String in nouveau.fichiers:
		if not deja_la(nom, nouveau.fichiers[nom]):
			a_prendre.append(nom)
	if a_prendre.is_empty():
		return ""

	dis("Mise à jour vers la version %s" % nouveau.version, nouveau.get("nouveautes", ""))
	for nom: String in a_prendre:
		var recu_ := false
		for essai in 3:                          # une coupure d'internet : on réessaie avant de garder l'ancienne version
			recu_ = await telecharge(base, nom, nouveau.fichiers[nom])
			if recu_:
				break
			dis("Mise à jour vers la version %s" % nouveau.version, "Le téléchargement a coupé, nouvel essai…")
			await get_tree().create_timer(1.5).timeout
		if not recu_:
			dis("La mise à jour n'a pas pu se télécharger.", "Le jeu s'ouvre dans l'ancienne version (%s). Relance-le plus tard." % installe.get("version", "?"))
			await get_tree().create_timer(4.0).timeout
			return "téléchargement raté : " + nom

	# Tout est arrivé en bon état : maintenant seulement, on passe à la nouvelle version.
	var ancien := installe
	installe = nouveau
	var f := FileAccess.open(dossier.path_join("installe.json"), FileAccess.WRITE)
	if f == null:
		installe = ancien
		return "dossier protégé"
	f.store_string(JSON.stringify(nouveau, "\t"))
	f.close()
	menage(ancien)
	return ""


## Sur le disque, le nom contient l'empreinte du fichier : deux versions ne se marchent jamais dessus.
func chemin(nom: String, infos: Dictionary) -> String:
	return dossier.path_join("%s_%s.%s" % [nom.get_basename(), str(infos.sha256).left(10), nom.get_extension()])


func deja_la(nom: String, infos: Dictionary) -> bool:
	var c := chemin(nom, infos)
	if not FileAccess.file_exists(c):
		return false
	var f := FileAccess.open(c, FileAccess.READ)
	return f != null and f.get_length() == int(infos.taille)


func telecharge(base: String, nom: String, infos: Dictionary) -> bool:
	var fin := chemin(nom, infos)
	var temporaire := "%s.%d.tmp" % [fin, OS.get_process_id()]
	var h := HTTPRequest.new()
	h.use_threads = true
	h.download_file = temporaire
	h.download_chunk_size = 262144
	add_child(h)
	barre.visible = true
	barre.value = 0
	var fini := [false, 0]
	h.request_completed.connect(func(resultat, code, _e, _c): fini[0] = true; fini[1] = code if resultat == HTTPRequest.RESULT_SUCCESS else 0)
	if h.request(base + "/" + nom.uri_encode()) != OK:
		h.queue_free()
		return false
	while not fini[0]:
		barre.value = 100.0 * h.get_downloaded_bytes() / float(infos.taille)
		await get_tree().process_frame
	h.queue_free()
	await get_tree().process_frame
	barre.value = 100.0
	if fini[1] != 200 or FileAccess.get_sha256(temporaire) != infos.sha256:
		DirAccess.remove_absolute(temporaire)
		return false
	DirAccess.remove_absolute(fin)
	return DirAccess.rename_absolute(temporaire, fin) == OK


func menage(ancien: Dictionary) -> void:
	for nom: String in ancien.get("fichiers", {}):
		var c := chemin(nom, ancien.fichiers[nom])
		if not installe.fichiers.has(nom) or c != chemin(nom, installe.fichiers[nom]):
			DirAccess.remove_absolute(c)


func lance_le_jeu() -> void:
	var fichiers: Dictionary = installe.get("fichiers", {})
	if not fichiers.has("jeu.pck") or not deja_la("jeu.pck", fichiers["jeu.pck"]):
		dis("Le jeu n'est pas encore téléchargé.", "Vérifie ta connexion, puis rouvre le jeu.")
		barre.visible = false
		await get_tree().create_timer(6.0).timeout
		get_tree().quit(1)
		return
	dis("C'est parti !", "Version %s" % installe.get("version", ""))
	OS.create_process(OS.get_executable_path(), ["--main-pack", chemin("jeu.pck", fichiers["jeu.pck"])])
	await get_tree().create_timer(0.6).timeout
	get_tree().quit()


func demande(adresse: String, entetes: Array) -> PackedByteArray:
	var h := HTTPRequest.new()
	h.timeout = ATTENTE
	add_child(h)
	if h.request(adresse, PackedStringArray(entetes)) != OK:
		h.queue_free()
		return PackedByteArray()
	var r: Array = await h.request_completed
	h.queue_free()
	return r[3] if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else PackedByteArray()


func lis_json(c: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(c)) if FileAccess.file_exists(c) else null
	return d if d is Dictionary else {}


## Options d'essai, après « -- » : adresse=http://… dossier=/…
func option(nom: String, sinon: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nom + "="):
			return a.trim_prefix(nom + "=")
	return sinon


func dessine() -> void:
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.055, 0.065)
	fond.set_anchors_preset(PRESET_FULL_RECT)
	add_child(fond)

	var image := TextureRect.new()
	image.texture = preload("res://icone.png")
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.position = Vector2(36, 44)
	image.size = Vector2(84, 84)
	add_child(image)

	var titre := etiquette("Dernier Feu", 34, Color(0.96, 0.96, 0.95), Vector2(142, 44))
	add_child(titre)
	texte = etiquette("", 18, Color(0.80, 0.82, 0.85), Vector2(143, 96))
	add_child(texte)
	detail = etiquette("", 15, Color(0.56, 0.59, 0.64), Vector2(36, 146))
	detail.size = Vector2(488, 44)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(detail)

	barre = ProgressBar.new()
	barre.position = Vector2(36, 208)
	barre.size = Vector2(488, 8)
	barre.custom_minimum_size = Vector2(488, 8)
	barre.show_percentage = false
	barre.visible = false
	barre.add_theme_stylebox_override("background", boite(Color(1, 1, 1, 0.10)))
	barre.add_theme_stylebox_override("fill", boite(Color(0.98, 0.52, 0.16)))
	add_child(barre)


func etiquette(t: String, taille: int, couleur: Color, place: Vector2) -> Label:
	var l := Label.new()
	l.text = t
	l.position = place
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


func boite(couleur: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(4)
	return s


func dis(message: String, plus := "") -> void:
	texte.text = message
	detail.text = plus
