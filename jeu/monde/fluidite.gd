class_name Fluidite
extends Node
## Garde le jeu fluide : si l'image descend sous 52 par seconde pendant quelques secondes, on allège un peu le rendu.
## Quand tout va bien pendant une minute, on remonte d'un cran ; un niveau qui a raté deux fois n'est plus essayé.
##
## L'image est calculée plus petite, puis agrandie et lissée par FSR 2 avec les images d'avant : c'est plus net et plus stable
## que l'image entière sans ça, et bien plus léger. Les feuillages comptent dessus : sans FSR 2, leurs bords seraient en escalier.
##
## Deux fichiers racontent comment le jeu tourne vraiment sur ce PC :
##   user://fluidite.txt  une ligne toutes les 30 secondes de jeu
##   user://banc.txt      ce que coûte chaque effet, mesuré une seule fois par version pendant le chargement

const DUREE := 2.5                      # une mesure toutes les 2,5 secondes
const TROP_LENT := 52.0
const ECHELLES := [0.80, 0.72, 0.64, 0.56]
const A_L_AISE := 78.0                  # au-dessus, on peut essayer plus beau

static var actif := true                # les essais sans carte graphique le coupent

var niveau := 0
var _images := 0
var _debut := 0
var _lentes := 0
var _aisees := 0
var occupee := true                      # les mesures du début (l'écran titre attend derrière son image)
var _rates := [0, 0, 0, 0]               # combien de fois chaque niveau s'est montré trop lourd

# Pour la ligne des 30 secondes
var _temps: PackedFloat32Array = []     # durée de chaque image, en millisecondes
var _scripts := 0.0
var _physique := 0.0
var _depuis_ligne := 0.0
var _lignes := 0
var _avant := 0


func _ready() -> void:
	name = "Fluidite"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load("user://fluidite.cfg") == OK and c.get_value("jeu", "version", "") == version():
		niveau = c.get_value("jeu", "niveau", 0)
	if Options.qualite >= 0:
		niveau = Options.qualite
	applique()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	RenderingServer.frame_pre_draw.connect(func() -> void: _dessin_debut = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _dessin = (Time.get_ticks_usec() - _dessin_debut) / 1000.0)
	if not actif:
		occupee = false
		return
	await mesure_les_effets()
	occupee = false
	# les premières secondes ne comptent pas : tout s'installe
	await get_tree().create_timer(5.0).timeout
	_debut = Time.get_ticks_usec()
	_avant = _debut
	_images = 0


func _process(_delta: float) -> void:
	if not actif or _debut == 0:
		return
	var maintenant := Time.get_ticks_usec()
	if get_tree().paused or not get_window().has_focus():
		_debut = maintenant
		_avant = maintenant
		_images = 0
		return
	_images += 1
	_temps.append((maintenant - _avant) / 1000.0)
	if _temps[-1] > 45.0:
		raconte(_temps[-1], maintenant)
	_depuis_ligne += (maintenant - _avant) / 1e6
	_avant = maintenant
	_scripts = maxf(_scripts, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_physique = maxf(_physique, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if _depuis_ligne > 30.0:
		note()

	var t := (maintenant - _debut) / 1e6
	if t < DUREE:
		return
	var par_seconde := _images / t
	_debut = maintenant
	_images = 0
	if get_parent().personnage.vol:                       # vu du ciel, c'est plus lourd : ça ne compte pas pour la partie à pied
		_lentes = 0
		return
	if Options.qualite >= 0:                                 # le joueur a choisi lui-même
		return
	_lentes = _lentes + 1 if par_seconde < TROP_LENT else 0
	_aisees = _aisees + 1 if par_seconde > A_L_AISE else 0
	if _lentes >= 2 and niveau < 3:
		_rates[niveau] += 1
		change_de_niveau(niveau + 1)
	elif _aisees >= 24 and niveau > 0 and _rates[niveau - 1] < 2:
		change_de_niveau(niveau - 1)


func change_de_niveau(n: int) -> void:
	_lentes = 0
	_aisees = 0
	niveau = n
	applique()
	var c := ConfigFile.new()
	c.set_value("jeu", "version", version())
	c.set_value("jeu", "niveau", niveau)
	c.save("user://fluidite.cfg")


func applique() -> void:
	var ecran := get_viewport()
	ecran.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	ecran.scaling_3d_scale = ECHELLES[niveau]
	ecran.mesh_lod_threshold = [1.5, 2.1, 2.8, 3.6][niveau]      # de loin, des formes un peu plus simples : c'est surtout l'ombre des arbres qui coûte
	if niveau >= 2:
		var air := ciel()
		if air:
			air.volumetric_fog_enabled = false        # plus de rayons de soleil dans la forêt
	elif ciel():
		ciel().volumetric_fog_enabled = true
	if "terrain" in get_parent():
		(get_parent().terrain.grille.material_override as ShaderMaterial).set_shader_parameter("profondeur", 1.0 if niveau <= 1 else 0.0)
		get_parent().litiere.visible = niveau <= 2
	var soleil := get_parent().get_node_or_null("Soleil") as DirectionalLight3D
	if soleil:
		soleil.directional_shadow_max_distance = [85.0, 78.0, 65.0, 56.0][niveau]


func ciel() -> Environment:
	var n := get_parent().get_node_or_null("Ciel") as WorldEnvironment
	return n.environment if n else null


func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


## Une ligne toutes les 30 secondes, au plus 200 par partie : la moyenne, les pires images, et ce qui prend du temps.
static var _travaux := {}                # ce qui a pris du temps : nom → le pire, en millisecondes

# Une saccade : à quel moment, combien a duré le dessin, et ce qui venait de se passer.
var _dessin_debut := 0
var _dessin := 0.0
var _saccades := PackedStringArray()
var _prepares := 0
static var _faits := {}                  # « nuages », « reflets », « sauvegarde »… → quand, en microsecondes

static func fait(nom: String) -> void:
	_faits[nom] = Time.get_ticks_usec()


func raconte(ms: float, maintenant: int) -> void:
	if _saccades.size() >= 4:
		return
	var l := PackedStringArray()
	for nom: String in _faits:
		if maintenant - _faits[nom] < (ms + 60.0) * 1000.0:
			l.append(nom)
	# des programmes de la carte graphique préparés en pleine partie ? (un objet dessiné pour la première fois)
	var prepares := 0
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		prepares += int(Performance.get_monitor(m))
	if prepares > _prepares:
		l.append("%d programmes préparés depuis la dernière saccade" % (prepares - _prepares))
	_prepares = prepares
	_saccades.append("%.0f ms à %.1f s, dessin %.0f, scripts %.0f, physique %.0f%s" % [ms, maintenant / 1e6, _dessin, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 - _dessin, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, " (" + ", ".join(l) + ")" if not l.is_empty() else ""])


## Une fonction lourde dit combien de temps elle a pris : ça permet de retrouver ce qui fait une saccade chez le joueur.
static func mesure(nom: String, microsecondes: int) -> void:
	_travaux[nom] = maxf(_travaux.get(nom, 0.0), microsecondes / 1000.0)


## La ligne est écrite sur un autre fil : ouvrir un fichier peut prendre 50 ms sur un PC avec un antivirus.
func note() -> void:
	var l := _temps
	_temps = PackedFloat32Array()
	_depuis_ligne = 0.0
	_lignes += 1
	if _lignes > 200 or l.is_empty():
		return
	l.sort()
	var total := 0.0
	for ms in l:
		total += ms
	var nouveau := not FileAccess.file_exists("user://fluidite.txt") or _lignes == 1
	var texte := ""
	if nouveau:
		texte = "version %s, %s, écran %s\n" % [version(), RenderingServer.get_video_adapter_name(), get_window().size]
	var ecran := get_viewport().get_viewport_rid()
	var ici := get_viewport().get_camera_3d().global_position
	var lourds := _travaux.keys().filter(func(n: String) -> bool: return _travaux[n] > 2.0)
	lourds.sort_custom(func(a: String, b: String) -> bool: return _travaux[a] > _travaux[b])
	texte += "%s  %d images par seconde, 1 %% des pires %.0f ms, la pire %.0f ms, niveau %d, mémoire vidéo %.1f Go, carte graphique %.1f ms, dessin %.1f ms, scripts au pire %.1f ms, physique au pire %.1f ms, %d dessins, %.1f M triangles, place %d %d%s%s\n" % [
		Time.get_time_string_from_system(), roundi(1000.0 * l.size() / total), l[int(l.size() * 0.99)], l[-1], niveau, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1073741824.0,
		RenderingServer.viewport_get_measured_render_time_gpu(ecran), RenderingServer.viewport_get_measured_render_time_cpu(ecran) + RenderingServer.get_frame_setup_time_cpu(),
		_scripts, _physique, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, ici.x, ici.z, ", en vol" if get_parent().personnage.vol else "",
		", lourd : " + ", ".join(lourds.slice(0, 5).map(func(n: String) -> String: return "%s %.0f" % [n, _travaux[n]])) if not lourds.is_empty() else ""]
	if not _saccades.is_empty():
		texte += "    saccades : " + "  |  ".join(_saccades) + "\n"
		_saccades.clear()
	fait("note")
	_travaux.clear()
	if _fil != null:
		_fil.wait_to_finish()
	_fil = Thread.new()
	_fil.start(ajoute_au_fichier.bind(texte, nouveau), Thread.PRIORITY_LOW)
	_scripts = 0.0
	_physique = 0.0


var _fil: Thread = null

func _exit_tree() -> void:
	if _fil != null:
		_fil.wait_to_finish()
		_fil = null


static func ajoute_au_fichier(texte: String, nouveau: bool) -> void:
	var f := FileAccess.open("user://fluidite.txt", FileAccess.WRITE if nouveau else FileAccess.READ_WRITE)
	if f:
		f.seek_end()
		f.store_string(texte)


# ---------------------------------------------------------------- le banc d'essai
## Coupe chaque effet un court instant et mesure ce que la carte graphique y gagne. Deux secondes, cachées derrière un écran noir,
## une seule fois par version : c'est ce qui permet d'alléger au bon endroit, sans deviner.
func mesure_les_effets() -> void:
	if FileAccess.file_exists("user://banc.txt") and FileAccess.get_file_as_string("user://banc.txt").begins_with("version %s," % version()):
		return
	var monde := get_parent()
	var air := ciel()
	var soleil := monde.get_node_or_null("Soleil") as DirectionalLight3D
	if air == null or soleil == null or not "vegetation" in monde:
		return
	var voile := CanvasLayer.new()
	voile.layer = 60
	voile.add_child(Accueil.tableau())
	add_child(voile)
	# quoi qu'il arrive pendant les mesures, l'écran noir ne reste pas
	var secours := Timer.new()
	secours.one_shot = true
	voile.add_child(secours)
	secours.timeout.connect(voile.queue_free)
	secours.start(8.0)

	var v: Vegetation = monde.vegetation
	var arbres := func(oui: bool) -> void:
		for n in v.get_children():
			if n is Arbre:
				n.visible = oui
	var essais := [
		["tout", func(_oui: bool) -> void: pass],
		["ombres du soleil", func(oui: bool) -> void: soleil.shadow_enabled = oui],
		["ombres loin (85 m contre 50)", func(oui: bool) -> void: soleil.directional_shadow_max_distance = 85.0 if oui else 50.0],
		["ombres des creux (SSAO)", func(oui: bool) -> void: air.ssao_enabled = oui],
		["rayons de soleil", func(oui: bool) -> void: air.volumetric_fog_enabled = oui],
		["halo", func(oui: bool) -> void: air.glow_enabled = oui],
		["herbe", func(oui: bool) -> void: monde.herbe.visible = oui],
		["feuilles mortes", func(oui: bool) -> void: monde.litiere.visible = oui],
		["petites plantes", func(oui: bool) -> void: v.flore.visible = oui],
		["arbres proches", arbres],
		["arbres lointains", func(oui: bool) -> void: v.get_node("Lointains").visible = oui],
		["eau", func(oui: bool) -> void: monde.eau.visible = oui],
		["sol", func(oui: bool) -> void: monde.terrain.visible = oui],
		["blé sauvage", func(oui: bool) -> void: monde.partie.ble.visible = oui],
		["interface", func(oui: bool) -> void: monde.partie.tableau.visible = oui],
		["image à 60 %", func(oui: bool) -> void: get_viewport().scaling_3d_scale = ECHELLES[niveau] if oui else 0.6],
	]
	var ecran := get_viewport().get_viewport_rid()
	for i in 30:
		await get_tree().process_frame
	var lignes := PackedStringArray()
	var tout := 0.0
	for e: Array in essais:
		e[1].call(false)
		for i in 5:
			await get_tree().process_frame
		var total := 0.0
		for i in 5:
			await get_tree().process_frame
			total += RenderingServer.viewport_get_measured_render_time_gpu(ecran)
		e[1].call(true)
		if e[0] == "tout":
			tout = total / 5.0
			lignes.append("tout : %.1f ms" % tout)
		else:
			lignes.append("%s : %.1f ms" % [e[0], tout - total / 5.0])
	applique()
	var f := FileAccess.open("user://banc.txt", FileAccess.WRITE)
	if f:
		f.store_line("version %s, %s, écran %s, niveau %d" % [version(), RenderingServer.get_video_adapter_name(), get_window().size, niveau])
		for l in lignes:
			f.store_line(l)
	if is_instance_valid(voile):
		voile.queue_free()
