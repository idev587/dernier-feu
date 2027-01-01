class_name Plan
extends CanvasLayer
## La carte de l'île (touche M). Molette : zoom. Glisser : se déplacer. Clic : poser ou enlever son repère.

const COTE := 960.0

var partie: Partie
var ouvert := false

var _fond: ColorRect
var _ile: TextureRect
var _dessus: Control
var _infos: VBoxContainer
var _heure: Label
var _zoom := 1.0
var _centre := Vector2(0.5, 0.5)        # ce qui est au milieu du cadre, de 0 à 1
var _glisse := false
var _bouge := 0.0
var _signes := {}


func _ready() -> void:
	layer = 6
	_fond = ColorRect.new()
	_fond.color = Color(0.01, 0.015, 0.02, 0.72)
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.visible = false
	add_child(_fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fond.add_child(centre)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 22)
	centre.add_child(rangee)

	_ile = TextureRect.new()
	_ile.texture = load("res://interface/carte/ile.webp")
	_ile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ile.custom_minimum_size = Vector2.ONE * COTE
	var m := ShaderMaterial.new()
	m.shader = preload("res://interface/plan.gdshader")
	_ile.material = m
	_ile.gui_input.connect(_souris)
	rangee.add_child(_ile)
	_dessus = Control.new()
	_dessus.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dessus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dessus.clip_contents = true
	_dessus.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_dessus.draw.connect(_dessine)
	_ile.add_child(_dessus)

	var panneau := PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", Style.boite(Style.FENETRE, 20, 26))
	panneau.custom_minimum_size.x = 380
	panneau.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	rangee.add_child(panneau)
	_infos = VBoxContainer.new()
	_infos.add_theme_constant_override("separation", 12)
	panneau.add_child(_infos)
	for nom: String in ["maison", "sac", "repere", "moi"]:
		_signes[nom] = load("res://interface/signes/%s.svg" % nom)


func ouvre() -> void:
	ouvert = true
	_fond.visible = true
	partie.joueur.fige = true
	partie.batir.ouvre(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sons.joue_ici(self, "carte_ouvre")
	partie.exploration.montre()
	(_ile.material as ShaderMaterial).set_shader_parameter("vu", partie.exploration.texture)
	var p := partie.joueur.global_position
	if _zoom > 1.0:
		_centre = Vector2(p.x, p.z) / (2.0 * Carte.MOITIE) + Vector2(0.5, 0.5)
	remplis()
	regle()


func ferme() -> void:
	if not ouvert:
		return
	ouvert = false
	_fond.visible = false
	partie.joueur.fige = false
	partie.recolte._repete = 0.4
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sons.joue_ici(self, "carte_ferme")


func _input(e: InputEvent) -> void:
	if partie == null or not partie.vie.vivant or get_tree().paused:
		return
	if ouvert and (e.is_action_pressed("carte") or e.is_action_pressed("interagir") or e.is_action_pressed("inventaire")):
		ferme()
		get_viewport().set_input_as_handled()
	elif not ouvert and e.is_action_pressed("carte") and Touches.en_jeu() and not partie.joueur.fige:
		ouvre()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if ouvert:
		_dessus.queue_redraw()
		_heure.text = "Jour %d  ·  %s" % [Journee.jours, Journee.l_heure()]


func remplis() -> void:
	for n in _infos.get_children():
		n.queue_free()
	_infos.add_child(Style.texte("L'île", 30))
	_heure = Style.texte(" ", 21, Style.AMBRE)
	_infos.add_child(_heure)
	var x := partie.exploration
	_infos.add_child(Style.texte("Explorée à %d %%" % roundi(x.part() * 100.0), 20, Style.GRIS))
	_infos.add_child(Style.texte("Lieux : %d sur %d" % [x.vus.size(), Exploration.lieux().size()], 20, Style.GRIS))
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 4)
	_infos.add_child(liste)
	for nom: String in Exploration.lieux():
		if x.vus.has(nom):
			liste.add_child(Style.texte(Exploration.lieux()[nom][0], 19))
	var reste := Exploration.lieux().size() - x.vus.size()
	if reste > 0:
		liste.add_child(Style.texte("%d à découvrir" % reste, 19, Color(1, 1, 1, 0.35)))
	var aide := Style.texte("Molette : zoom.  Glisser : se déplacer.\nClic : poser ou enlever ton repère.", 17, Style.GRIS)
	_infos.add_child(aide)


# ---------------------------------------------------------------- la souris
func _souris(e: InputEvent) -> void:
	if Touches.molette(e) != 0.0:
		var ici: Vector2 = (e.position / COTE - Vector2(0.5, 0.5)) / _zoom + _centre
		_zoom = clampf(_zoom * pow(1.22, -Touches.molette(e)), 1.0, 6.0)
		_centre = ici - (e.position / COTE - Vector2(0.5, 0.5)) / _zoom
		regle()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_glisse = true
			_bouge = 0.0
		else:
			_glisse = false
			if _bouge < 6.0:
				marque(e.position)
	elif e is InputEventMouseMotion and _glisse:
		_bouge += e.relative.length()
		_centre -= e.relative / COTE / _zoom
		regle()


func marque(ou: Vector2) -> void:
	var u := (ou / COTE - Vector2(0.5, 0.5)) / _zoom + _centre
	var x := (u.x - 0.5) * 2.0 * Carte.MOITIE
	var z := (u.y - 0.5) * 2.0 * Carte.MOITIE
	var e := partie.exploration
	if e.repere != Vector3.INF and sur_le_cadre(e.repere).distance_to(ou) < 22.0:
		e.repere = Vector3.INF
	else:
		e.repere = Vector3(x, maxf(Carte.hauteur(x, z), 0.0), z)
	Sons.joue_ici(self, "clic")


func regle() -> void:
	var bord := 0.5 / _zoom
	_centre = _centre.clamp(Vector2.ONE * bord, Vector2.ONE * (1.0 - bord))
	var m: ShaderMaterial = _ile.material
	m.set_shader_parameter("zoom", _zoom)
	m.set_shader_parameter("centre", _centre)


# ---------------------------------------------------------------- les signes par-dessus
func sur_le_cadre(p: Vector3) -> Vector2:
	var u := Vector2(p.x, p.z) / (2.0 * Carte.MOITIE) + Vector2(0.5, 0.5)
	return ((u - _centre) * _zoom + Vector2(0.5, 0.5)) * COTE


func _dessine() -> void:
	var police := _dessus.get_theme_default_font()
	for nom: String in Exploration.lieux():
		if not partie.exploration.vus.has(nom) or nom == "depart":
			continue
		var l: Array = Exploration.lieux()[nom]
		var ou: Vector2 = sur_le_cadre(Vector3(l[1], 0, l[2]))
		var large := police.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		ou += Vector2(-large / 2.0, 6 if nom != "cratere" else 30)
		_dessus.draw_string_outline(police, ou, l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, Color(0.05, 0.07, 0.07, 0.75))
		_dessus.draw_string(police, ou, l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 0.98, 0.92))
	for r: Array in partie.betes.signes():
		signe(r[0], sur_le_cadre(r[1]), r[2], 26.0)
	for r: Array in partie.reperes():
		signe(r[0], sur_le_cadre(r[1]), r[2], 30.0)
	# nous : une flèche qui montre où on regarde
	var ici: Vector2 = sur_le_cadre(partie.joueur.global_position)
	_dessus.draw_set_transform(ici, -partie.joueur.orientation, Vector2.ONE)
	_dessus.draw_texture_rect(_signes.moi, Rect2(-19, -19, 38, 38), false, Color(0, 0, 0, 0.6))
	_dessus.draw_texture_rect(_signes.moi, Rect2(-16, -16, 32, 32), false, Color(1.0, 0.93, 0.62))
	_dessus.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func signe(nom: String, ou: Vector2, couleur: Color, cote: float) -> void:
	ou = ou.clamp(Vector2.ONE * 18.0, Vector2.ONE * (COTE - 18.0))
	if not _signes.has(nom):
		_signes[nom] = load("res://interface/signes/%s.svg" % nom)
	_dessus.draw_texture_rect(_signes[nom], Rect2(ou - Vector2.ONE * (cote / 2.0 + 2.0), Vector2.ONE * (cote + 4.0)), false, Color(0, 0, 0, 0.7))
	_dessus.draw_texture_rect(_signes[nom], Rect2(ou - Vector2.ONE * cote / 2.0, Vector2.ONE * cote), false, couleur)
