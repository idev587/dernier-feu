class_name Nuages
extends Node
## Dessine les nuages, sans ralentir le jeu.
##
## Le ciel entier tient dans une carte carrée. La dessiner d'un coup serait lourd : on en fait un petit carreau par image.
## Il y a trois cartes. On en voit deux, qui se fondent l'une dans l'autre, pendant que la troisième se dessine.

const COTE := 2048                      # taille d'une carte, en pixels
const CARREAU := 256                    # en jeu : un carreau par image
const DUREE := 7.0                      # secondes entre deux cartes

static var _unique: Nuages

signal pret

var cote := COTE
var fige := false                       # pour les essais : le ciel ne bouge plus
var fini := false                       # les deux premières cartes sont prêtes
var temps := 0.0

var _cartes: Array[SubViewport] = []
var _peintres: Array[ColorRect] = []
var _heures := [0.0, DUREE, 0.0]
var _ici := 0                           # la carte qu'on quitte ; la suivante est celle vers laquelle on va
var _en_cours := 0                      # la carte qu'on dessine
var _morceau := 0
var _dessine := true


## Les nuages survivent au changement de scène : préparés pendant le chargement, ils sont là quand le monde s'ouvre.
static func installe(arbre: SceneTree, taille := COTE) -> Nuages:
	if not is_instance_valid(_unique):
		_unique = Nuages.new()
		_unique.name = "Nuages"
		_unique.cote = taille
		_unique.prepare()
		arbre.root.add_child.call_deferred(_unique)
	return _unique


func prepare() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shader := preload("res://monde/ciel/nuages.gdshader")
	var formes := volume(preload("res://monde/ciel/formes.res"))
	var details := volume(preload("res://monde/ciel/details.res"))
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("formes", formes)
		m.set_shader_parameter("details", details)
		m.set_shader_parameter("cote", float(cote))
		var peintre := ColorRect.new()
		peintre.material = m

		var v := SubViewport.new()
		v.name = "Carte%d" % i
		v.size = Vector2i(cote, cote)
		v.use_hdr_2d = true
		v.transparent_bg = true
		v.disable_3d = true
		v.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.add_child(peintre)
		add_child(v)
		_cartes.append(v)
		_peintres.append(peintre)
	RenderingServer.frame_post_draw.connect(_image_dessinee)
	annonce()


func textures() -> Array[Texture2D]:
	var l: Array[Texture2D] = []
	for v in _cartes:
		l.append(v.get_texture())
	return l


func volume(r: Resource) -> ImageTexture3D:
	var octets: PackedByteArray = r.get_meta("octets")
	var n: int = r.get_meta("cote")
	var images: Array[Image] = []
	var debut := 0
	var taille := n
	while taille >= 1:
		for z in taille:
			images.append(Image.create_from_data(taille, taille, false, Image.FORMAT_R8, octets.slice(debut, debut + taille * taille)))
			debut += taille * taille
		taille /= 2
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_R8, n, n, n, true, images)
	return t


func _process(delta: float) -> void:
	if fini and not fige and not get_tree().paused:
		temps += minf(delta, 0.1)
		var suivante := (_ici + 1) % 3
		if temps >= _heures[suivante] and _en_cours == -1:        # on est arrivé à la carte suivante : on en commence une autre
			var vieille := _ici
			_ici = suivante
			_heures[vieille] = _heures[(_ici + 1) % 3] + DUREE
			_en_cours = vieille
			_morceau = 0
	annonce()
	if _en_cours >= 0 and _dessine:
		peins()


## Demande un morceau de la carte en cours. Pendant le chargement, de grandes bandes ; en jeu, un petit carreau.
func peins() -> void:
	var p := _peintres[_en_cours]
	if _morceau == 0:
		Fluidite.fait("nuages")
	if _morceau == 0:                    # la lumière de l'heure qu'il est, la même pour toute la carte
		var d := Journee.lumieres()
		var m: ShaderMaterial = p.material
		m.set_shader_parameter("soleil", d.astre)
		m.set_shader_parameter("directe", d.nuage_direct)
		m.set_shader_parameter("fond", d.nuage_fond)
		m.set_shader_parameter("couverture", lerpf(0.50, 0.90, d.gris))
	if fini:
		var par_rang := cote / CARREAU
		p.position = Vector2(_morceau % par_rang, _morceau / par_rang) * CARREAU
		p.size = Vector2.ONE * CARREAU
	else:
		p.position = Vector2(0, _morceau * CARREAU)
		p.size = Vector2(cote, CARREAU)
	(p.material as ShaderMaterial).set_shader_parameter("temps", _heures[_en_cours])
	_cartes[_en_cours].render_target_update_mode = SubViewport.UPDATE_ONCE
	_dessine = false


## Le morceau demandé est vraiment à l'écran (si la fenêtre est réduite, rien n'est dessiné : on attend).
func _image_dessinee() -> void:
	if _dessine or _en_cours < 0:
		return
	_dessine = true
	_morceau += 1
	var combien := cote / CARREAU
	if _morceau >= (combien * combien if fini else combien):
		_morceau = 0
		if fini:
			_en_cours = -1
		elif _en_cours == 0:
			_en_cours = 1
		else:
			# les deux premières cartes sont là : le ciel peut s'ouvrir, et la troisième se prépare
			_heures[2] = _heures[1] + DUREE
			_en_cours = 2
			fini = true
			pret.emit()


## Tout redessiner tout de suite : on a dormi, ou commencé une autre partie.
func refais() -> void:
	fini = false
	_ici = 0
	_heures = [temps, temps + DUREE, 0.0]
	_en_cours = 0
	_morceau = 0
	_dessine = true


func annonce() -> void:
	var suivante := (_ici + 1) % 3
	var parts := Vector4.ZERO
	var f := clampf((temps - _heures[_ici]) / (_heures[suivante] - _heures[_ici]), 0.0, 1.0)
	f = smoothstep(0.0, 1.0, f)
	parts[_ici] = 1.0 - f
	parts[suivante] = f
	RenderingServer.global_shader_parameter_set("nuages_parts", parts)
	RenderingServer.global_shader_parameter_set("nuages_heures", Vector4(_heures[0], _heures[1], _heures[2], temps))
