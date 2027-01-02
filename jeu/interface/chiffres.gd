class_name Chiffres
extends CanvasLayer
## Les « +12 » qui sautent à l'endroit du coup, la série en cours, et l'annonce d'une trouvaille.

const VIE := 0.95

var partie: Partie
var _liste := []                        # {"noeud", "place", "depuis", "pousse", "fort"}
var _serie: VBoxContainer
var _serie_texte: Label
var _serie_barre: ProgressBar
var _bond := 0.0
var _avant := 0
var _trouvaille: Control


func _ready() -> void:
	name = "Chiffres"
	layer = 3
	_serie = VBoxContainer.new()
	_serie.add_theme_constant_override("separation", 1)
	_serie.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_serie.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_serie.offset_top = 62
	add_child(_serie)
	_serie_texte = Style.ombre(Style.texte("", 34, Style.AMBRE))
	_serie_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_serie.add_child(_serie_texte)
	_serie_barre = ProgressBar.new()
	_serie_barre.show_percentage = false
	_serie_barre.max_value = 1.0
	_serie_barre.step = 0.0
	_serie_barre.custom_minimum_size = Vector2(62, 4)
	_serie_barre.add_theme_stylebox_override("background", Style.boite(Color(0, 0, 0, 0.4), 2))
	_serie_barre.add_theme_stylebox_override("fill", Style.boite(Style.AMBRE, 2))
	_serie.add_child(_serie_barre)
	Touches.laisse_passer(self)


## Un gain à l'endroit du coup. fort : un point faible, le chiffre est plus gros et doré.
func saute(quoi: String, combien: int, place: Vector3, fort := false) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.add_child(Style.image(Objets.image(quoi), 40 if fort else 28))
	h.add_child(Style.ombre(Style.texte("+%d" % combien, 40 if fort else 26, Style.AMBRE if fort else Style.BLANC)))
	Touches.laisse_passer(h)
	h.modulate.a = 0.0
	add_child(h)
	var meme := 0                       # plusieurs gains du même coup : l'un sous l'autre
	for l: Dictionary in _liste:
		if l.depuis < 0.10:
			meme += 1
	_liste.append({"noeud": h, "place": place, "depuis": 0.0, "pousse": Vector2(randf_range(34, 58), meme * 40.0 - 20.0), "fort": fort})


## Le mal qu'on vient de faire à une bête. fort : en pleine tête.
func degats(mal: float, place: Vector3, fort: bool) -> void:
	var t := Style.ombre(Style.texte("%d" % maxi(roundi(mal), 1), 38 if fort else 25, Style.AMBRE if fort else Color(1.0, 0.86, 0.80)))
	Touches.laisse_passer(t)
	t.modulate.a = 0.0
	add_child(t)
	_liste.append({"noeud": t, "place": place, "depuis": 0.0, "pousse": Vector2(randf_range(-46, 46), -30.0), "fort": fort})


## Un mot qui saute à l'endroit du coup (« torpeur 60 % »).
func mot(texte: String, place: Vector3, couleur: Color) -> void:
	var t := Style.ombre(Style.texte(texte, 21, couleur))
	Touches.laisse_passer(t)
	t.modulate.a = 0.0
	add_child(t)
	_liste.append({"noeud": t, "place": place, "depuis": 0.0, "pousse": Vector2(40.0, 14.0), "fort": false})


## « Trouvaille ! » avec l'image, en haut de l'écran.
func trouvaille(quoi: String, titre := "Trouvaille !", couleur := Style.AMBRE) -> void:
	if is_instance_valid(_trouvaille):
		_trouvaille.queue_free()
	var p := PanelContainer.new()
	var s := Style.bordee(Color(0.06, 0.055, 0.045, 0.86), couleur, 14, 2)
	s.set_content_margin_all(12)
	s.content_margin_left = 20
	s.content_margin_right = 26
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 306
	add_child(p)
	_trouvaille = p
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	h.add_child(Style.image(Objets.image(quoi), 58))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Style.texte(titre, 19, couleur))
	v.add_child(Style.texte(Objets.nom(quoi), 27))
	Touches.laisse_passer(p)
	p.modulate.a = 0.0
	p.scale = Vector2.ONE * 0.8
	var t := p.create_tween()
	t.tween_callback(func() -> void: p.pivot_offset = p.size / 2.0)
	t.tween_property(p, "modulate:a", 1.0, 0.12)
	t.parallel().tween_property(p, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.9)
	t.tween_property(p, "modulate:a", 0.0, 0.5)
	t.tween_callback(p.queue_free)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	for l: Dictionary in _liste.duplicate():
		l.depuis += delta
		var f: float = l.depuis / VIE
		if f >= 1.0 or camera == null:
			l.noeud.queue_free()
			_liste.erase(l)
			continue
		var n: Control = l.noeud
		var derriere := camera.is_position_behind(l.place)
		n.visible = not derriere
		if derriere:
			continue
		var monte := Vector2(l.pousse.x * (1.0 - pow(1.0 - f, 3.0)), l.pousse.y - 74.0 * (1.0 - pow(1.0 - f, 2.5)))
		n.position = camera.unproject_position(l.place) + monte - Vector2(0, n.size.y / 2.0)
		n.pivot_offset = Vector2(0, n.size.y / 2.0)
		var gros: float = 1.0 + (0.75 if l.fort else 0.35) * exp(-l.depuis * 14.0)
		n.scale = Vector2.ONE * gros
		n.modulate.a = smoothstep(0.0, 0.05, l.depuis) * (1.0 - smoothstep(0.62, 1.0, f))

	var s: Serie = partie.serie
	if s.combien != _avant:
		if s.combien > _avant:
			_bond = 1.0
		_avant = s.combien
	_bond = maxf(_bond - delta * 4.5, 0.0)
	_serie.visible = s.combien >= 2 and not partie.joueur.fige
	if _serie.visible:
		_serie_texte.text = "×%d" % s.combien
		_serie_barre.value = s.reste / Serie.DUREE
		_serie.pivot_offset = _serie.size / 2.0
		_serie.scale = Vector2.ONE * (1.0 + 0.45 * _bond * _bond)
