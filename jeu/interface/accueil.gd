class_name Accueil
extends CanvasLayer
## L'écran titre : l'île en vrai derrière, la caméra qui respire, et « Continuer ».
##
## Le monde est déjà chargé. On fige seulement le joueur et la partie, et on regarde par une autre caméra posée tout près de lui :
## devant sa maison s'il en a une, ou face au plus beau côté du paysage.

const TITRE := preload("res://interface/titre.woff2")
const IMAGES := ["res://interface/fonds/fond_1.webp", "res://interface/fonds/fond_2.webp", "res://interface/fonds/fond_3.webp"]

static var voulu := false               # l'écran de chargement le demande ; les essais et « Nouvelle partie » non
static var ouvert := false
static var image := -1                  # le tableau montré pendant ce chargement
static var zoom := 0.0                  # de combien il a déjà avancé

var monde: Node3D

var _camera: Camera3D
var _lacet := 0.0
var _place := Vector3.ZERO
var _temps := 0.0
var _caches := []                       # [nœud, visible avant]
var _avant_arrete := false
var _rideau: Control                    # l'image de chargement, qui s'efface
var _noir: ColorRect
var _page: Control
var _menu: VBoxContainer
var _nouvelle: Button
var _part := false


func _ready() -> void:
	name = "Accueil"
	layer = 70
	ouvert = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	monde = get_parent()

	_camera = Camera3D.new()
	_camera.far = 6000.0
	_camera.fov = 62.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	monde.add_child.call_deferred(_camera)
	fige(true)
	dessine()
	_rideau = tableau()
	add_child(_rideau)
	_noir = ColorRect.new()
	_noir.color = Color(0, 0, 0, 0)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_noir)

	for i in 3:
		await get_tree().physics_frame
	cherche_la_vue()
	_camera.make_current()
	suis(0.0)
	# les mesures de la première fois, puis quelques images pour que tout soit posé
	var f := monde.get_node_or_null("Fluidite") as Fluidite
	while f and f.occupee:
		await get_tree().process_frame
	for c: Array in _caches:                  # ces mesures ont pu remontrer les jauges
		c[0].visible = false
	await get_tree().create_timer(0.7).timeout
	var t := create_tween()
	t.tween_property(_rideau, "modulate:a", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_rideau.queue_free)
	t.parallel().tween_property(_page, "modulate:a", 1.0, 0.9).set_delay(0.5)


func _process(delta: float) -> void:
	suis(delta)


func suis(delta: float) -> void:
	_temps += minf(delta, 0.05)
	if not _camera.is_inside_tree():
		return
	var l := _lacet + sin(_temps * 0.075) * 0.16
	var cote := Vector3(cos(_lacet), 0, -sin(_lacet))
	_camera.position = _place + cote * sin(_temps * 0.06) * 0.55 + Vector3.UP * sin(_temps * 0.11) * 0.10
	_camera.rotation = Vector3(deg_to_rad(1.5) + sin(_temps * 0.09) * 0.012, l, 0.0)


# ---------------------------------------------------------------- le monde derrière
func fige(oui: bool) -> void:
	var partie: Partie = monde.partie
	var joueur: Personnage = monde.personnage
	if oui:
		_avant_arrete = Journee.arrete
		Journee.arrete = true
		for n: Node in [partie, joueur]:
			n.process_mode = Node.PROCESS_MODE_DISABLED
		for n in monde.find_children("*", "CanvasLayer", true, false):
			if n != self and n.layer > 0 and not n is Pause:
				_caches.append([n, n.visible, n.process_mode])
				n.visible = false
				n.process_mode = Node.PROCESS_MODE_DISABLED
		var bras: Node3D = joueur.get_node("Vue/Camera/Bras")
		_caches.append([bras, bras.visible])
		bras.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Journee.arrete = _avant_arrete
		for n: Node in [partie, joueur]:
			n.process_mode = Node.PROCESS_MODE_INHERIT
		for c: Array in _caches:
			if is_instance_valid(c[0]):
				c[0].visible = c[1]
				if c.size() > 2:
					c[0].process_mode = c[2]
		_caches.clear()
		(joueur.get_node("Vue").camera as Camera3D).make_current()
		joueur.reset_physics_interpolation()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Le plus beau point de vue à quelques pas du joueur : dégagé devant, de l'eau ou sa maison au premier plan, des montagnes au fond.
func cherche_la_vue() -> void:
	var tete: Vector3 = monde.personnage.global_position + Vector3.UP * 1.7
	var mieux := -1e9
	_place = tete
	_lacet = monde.personnage.get_node("Vue").lacet
	var soleil: Vector3 = Journee.lumieres().astre
	var dedans: bool = monde.partie.batiments.a_l_abri(tete)      # il dort chez lui : on regarde sa maison de dehors
	for k in 25:
		if dedans and k == 0:
			continue
		var rayon := 0.0 if k == 0 else (7.0 if k < 13 else 13.0) + (6.0 if dedans else 0.0)
		var v := Vector2.from_angle(k * TAU / 12.0) * rayon
		for haut: float in [1.9, 4.2]:
			var p := Vector3(tete.x + v.x, 0, tete.z + v.y)
			p.y = maxf(Carte.hauteur(p.x, p.z), Carte.eau(p.x, p.z)) + haut
			if monde.partie.batiments.a_l_abri(p) or k > 0 and not dedans and not libre(tete, p) or not libre(p, p + Vector3.UP * 2.0):
				continue
			var notes: Array[float] = []
			for i in 24:
				notes.append(note(p, i * TAU / 24.0, soleil))
			for i in 24:
				var n := notes[i] * 1.2 + (notes[(i + 1) % 24] + notes[(i + 23) % 24]) * 0.9 - rayon * 0.01
				if n > mieux:
					mieux = n
					_place = p
					_lacet = i * TAU / 24.0


func libre(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.hit_from_inside = true
	return monde.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func note(p: Vector3, lacet: float, soleil: Vector3) -> float:
	var d := Vector3(-sin(lacet), 0, -cos(lacet))
	var q := PhysicsRayQueryParameters3D.create(p, p + d * 60.0 + Vector3.UP * 1.0, 1)
	var t: Dictionary = monde.get_world_3d().direct_space_state.intersect_ray(q)
	var loin: float = p.distance_to(t.position) if t else 60.0
	var n := minf(loin, 45.0) / 45.0 * 2.0
	if t and t.collider is Piece and loin > 6.0:          # sa maison
		n += 2.2
	for cote: float in [-0.34, -0.20, -0.09, 0.09, 0.20, 0.34]:      # pas de tronc en plein milieu de l'image
		var e := d.rotated(Vector3.UP, cote)
		if not libre(p, p + e * 5.5):
			n -= 0.55
	# l'horizon : une belle montagne monte entre 3 et 16 degrés
	var angle := -10.0
	for m: float in [60.0, 110.0, 190.0, 320.0, 520.0, 800.0]:
		var h := Carte.hauteur(p.x + d.x * m, p.z + d.z * m)
		angle = maxf(angle, rad_to_deg(atan2(h - p.y, m)))
	n += smoothstep(1.0, 6.0, angle) * (1.0 - smoothstep(14.0, 24.0, angle)) * 1.6 - smoothstep(18.0, 30.0, angle) * 2.0
	for m: float in [6.0, 14.0, 26.0]:
		if Carte.eau(p.x + d.x * m, p.z + d.z * m) > Carte.hauteur(p.x + d.x * m, p.z + d.z * m):
			n += 0.35
	# un peu de contre-jour, mais pas le soleil en plein dans l'objectif
	var s := Vector2(soleil.x, soleil.z).normalized().dot(Vector2(d.x, d.z))
	return n + smoothstep(-0.6, 0.55, s) * 0.5 - smoothstep(0.90, 1.0, s) * 0.4


# ---------------------------------------------------------------- ce qu'on lit
func dessine() -> void:
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.modulate.a = 0.0
	add_child(_page)

	var ombre := TextureRect.new()                 # la gauche est plus sombre, pour que le titre se détache
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.01, 0.012, 0.015, 0.66), Color(0.01, 0.012, 0.015, 0.0)])
	g.fill_to = Vector2(1, 0)
	ombre.texture = g
	ombre.set_anchors_preset(Control.PRESET_FULL_RECT)
	ombre.anchor_right = 0.62
	ombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(ombre)
	_page.add_child(braises())

	var colonne := VBoxContainer.new()
	colonne.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	colonne.grow_vertical = Control.GROW_DIRECTION_BOTH
	colonne.offset_left = 120
	colonne.add_theme_constant_override("separation", 4)
	_page.add_child(colonne)
	colonne.add_child(titre(104))
	var vide := Control.new()
	vide.custom_minimum_size.y = 46
	colonne.add_child(vide)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 6)
	colonne.add_child(_menu)
	var d := Partie.lis() if Partie.sauve else {}
	_menu.add_child(ligne("Jouer" if d.is_empty() else "Continuer", continue_))
	if not d.is_empty():
		var j: int = d.get("ciel", {}).get("jours", Journee.jours)
		var petit := Style.ombre(Style.texte("Jour %d   ·   Niveau %d" % [j, monde.partie.progres.niveau], 20, Color(1, 1, 1, 0.62)))
		var marge := MarginContainer.new()
		marge.add_theme_constant_override("margin_left", 24)
		marge.add_theme_constant_override("margin_bottom", 14)
		marge.add_child(petit)
		_menu.add_child(marge)
		_nouvelle = ligne("Nouvelle partie", recommence)
		_menu.add_child(_nouvelle)
	_menu.add_child(ligne("Réglages", regle))
	_menu.add_child(ligne("Quitter", func() -> void: get_tree().quit()))

	var version := Style.texte("Version %s" % ProjectSettings.get_setting("application/config/version"), 17, Color(1, 1, 1, 0.45))
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_page.add_child(version)


## Le nom du jeu, comme chauffé par en dessous.
static func titre(taille: int) -> Control:
	var l := Label.new()
	l.text = "DERNIER FEU"
	var f := FontVariation.new()
	f.base_font = TITRE
	f.spacing_glyph = int(taille * 0.055)
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.42))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 9)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://interface/titre.gdshader")
	m.set_shader_parameter("taille", float(taille))
	l.material = m
	return l


## Une ligne du menu : pas de boîte, juste le mot ; il s'allume et avance un peu quand la souris passe.
func ligne(mot: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = mot
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(420, 54)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 31)
	b.add_theme_color_override("font_color", Color(0.95, 0.95, 0.93, 0.88))
	b.add_theme_color_override("font_hover_color", Style.AMBRE)
	b.add_theme_color_override("font_pressed_color", Style.AMBRE)
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.add_theme_constant_override("shadow_offset_x", 0)
	b.add_theme_constant_override("shadow_outline_size", 8)
	for etat: String in ["normal", "hover", "pressed", "focus"]:
		var s := Style.boite(Color(1.0, 0.72, 0.36, 0.10 if etat in ["hover", "pressed"] else 0.0), 0)
		s.content_margin_left = 34 if etat in ["hover", "pressed"] else 24
		s.border_width_left = 4
		s.border_color = Style.AMBRE if etat in ["hover", "pressed"] else Color(0, 0, 0, 0)
		b.add_theme_stylebox_override(etat, s)
	b.pressed.connect(func() -> void:
		if not _part:
			action.call())
	return b


## Quelques braises qui montent du bas de l'écran.
func braises() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 46
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var ecran := get_viewport().get_visible_rect().size
	p.position = Vector2(ecran.x * 0.30, ecran.y + 20.0)
	p.emission_rect_extents = Vector2(ecran.x * 0.34, 10.0)
	p.direction = Vector2(0.25, -1)
	p.spread = 14.0
	p.gravity = Vector2(4, -9)
	p.initial_velocity_min = 46.0
	p.initial_velocity_max = 118.0
	p.tangential_accel_min = -9.0
	p.tangential_accel_max = 9.0
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.17
	var rond := GradientTexture2D.new()
	rond.width = 48
	rond.height = 48
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(0.5, 0.0)
	rond.gradient = Gradient.new()
	rond.gradient.offsets = PackedFloat32Array([0.0, 0.28, 1.0])
	rond.gradient.colors = PackedColorArray([Color(1, 0.93, 0.72, 1), Color(1, 0.50, 0.14, 0.75), Color(1, 0.25, 0.04, 0)])
	p.texture = rond
	var vie := Gradient.new()
	vie.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	vie.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.95), Color(1, 0.8, 0.7, 0.55), Color(1, 0.5, 0.4, 0)])
	p.color_ramp = vie
	var additif := CanvasItemMaterial.new()
	additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = additif
	return p


## Le tableau qu'on voit pendant le chargement : une vue de l'île, qui remplit l'écran.
static func tableau() -> Control:
	var noir := ColorRect.new()
	noir.color = Color(0.03, 0.035, 0.04)
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	noir.clip_contents = true
	if image < 0:
		image = randi() % IMAGES.size()
	if ResourceLoader.exists(IMAGES[image]):
		var i := TextureRect.new()
		i.name = "Image"
		i.texture = load(IMAGES[image])
		i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		i.set_anchors_preset(Control.PRESET_FULL_RECT)
		i.mouse_filter = Control.MOUSE_FILTER_IGNORE
		noir.add_child(i)
		avance(i)
		var g := GradientTexture2D.new()
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0.35, 1.0])
		g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.05), Color(0, 0, 0, 0.86)])
		g.fill_to = Vector2(0, 1)
		var bas := TextureRect.new()
		bas.texture = g
		bas.set_anchors_preset(Control.PRESET_FULL_RECT)
		bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		noir.add_child(bas)
	return noir


static func avance(i: Control) -> void:
	i.anchor_left = -zoom * 0.5
	i.anchor_right = 1.0 + zoom * 0.5
	i.anchor_top = -zoom * 0.45
	i.anchor_bottom = 1.0 + zoom * 0.55


# ---------------------------------------------------------------- les choix
func continue_() -> void:
	_part = true
	var t := create_tween()
	t.tween_property(_page, "modulate:a", 0.0, 0.35)
	t.parallel().tween_property(_noir, "color:a", 1.0, 0.55)
	await t.finished
	fige(false)
	ouvert = false
	for i in 6:
		await get_tree().process_frame
	set_process(false)
	_camera.queue_free()
	t = create_tween()
	t.tween_property(_noir, "color:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(queue_free)


func recommence() -> void:
	if _nouvelle.text == "Nouvelle partie":
		_nouvelle.text = "Tout effacer ?"
		return
	_part = true
	ouvert = false
	Journee.arrete = _avant_arrete
	monde.partie.nouvelle_partie()


func regle() -> void:
	_page.visible = false
	for n in monde.get_children():
		if n is Pause:
			n.reglages_seuls(func() -> void: _page.visible = true)


func _exit_tree() -> void:
	ouvert = false
