class_name Tableau
extends CanvasLayer
## Ce qu'on voit en jouant : les jauges avec leurs chiffres, la barre d'objets, « E  Ouvrir », l'objectif du moment, la barre de construction.

# [signe, nom dans Vie, couleur] ; le maximum s'appelle nom_max. L'oxygène et la torpeur ne se montrent que quand ils servent.
const JAUGES := [["coeur", "sante", Color(0.80, 0.24, 0.21)], ["souffle", "endurance", Color(0.83, 0.64, 0.18)], ["faim", "faim", Color(0.82, 0.45, 0.17)], ["soif", "soif", Color(0.24, 0.52, 0.82)],
	["oxygene", "oxygene", Color(0.20, 0.68, 0.76)], ["torpeur", "torpeur", Color(0.52, 0.30, 0.78)], ["poids", "poids", Color(0.46, 0.48, 0.52)]]
const LONG := 196.0
const HAUT := 11.0

var partie: Partie

var _jauges := []
var _cases: Array[Case] = []
var _barre: PanelContainer
var _invite: HBoxContainer
var _invite_texte: Label
var _invite_ligne: Label
var _point: Panel
var _objectif: PanelContainer
var _objectif_texte: Label
var _message: Label
var _depuis_message := 99.0
var _voile: ColorRect
var _mal := 0.0
var _chantier: Control
var _pieces: Array[Panel] = []
var _piece_nom: Label
var _piece_aide: Label
var _piece_cout: HBoxContainer
var _demonte: ProgressBar
var _nom_outil: Label
var _depuis_outil := 99.0
var _fabrique: Label
var _solidite: ProgressBar              # ce qui reste à un arbre ou à un rocher qu'on frappe
var _depuis_coup := 99.0
var _compteur: Label
var _annonce: Control
var _niveau: Label
var _xp: ProgressBar
var _effets: VBoxContainer
var _familles: Array[Button] = []
var _rangee: HBoxContainer              # les pièces de la famille ouverte
var _famille := -1
var _epingle: PanelContainer            # ce qu'on veut fabriquer, avec ce qui manque
var _epingle_montre := ""
var _plus_xp: Label
var _xp_gagnee := 0.0
var _depuis_xp := 9.0
var _bilan: Control
var _a_apprendre := false


func _ready() -> void:
	layer = 4
	dessine_le_voile()
	dessine_la_lunette()
	dessine_les_jauges()
	dessine_les_effets()
	dessine_la_barre()
	dessine_l_invite()
	dessine_l_objectif()
	dessine_l_epingle()
	dessine_le_chantier()
	var boussole := Boussole.new()
	boussole.partie = partie
	add_child(boussole)

	_compteur = Style.ombre(Style.texte("", 20, Color(1, 1, 1, 0.75)))
	_compteur.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_compteur.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_compteur.offset_right = -24
	_compteur.offset_top = 18
	add_child(_compteur)

	partie.inventaire.sac.change.connect(montre_la_barre)
	partie.progres.change.connect(func() -> void: _a_apprendre = partie.progres.a_apprendre())
	partie.progres.gagne_xp.connect(func(n: float) -> void:
		_xp_gagnee = n if _depuis_xp > 1.6 else _xp_gagnee + n
		_depuis_xp = 0.0)
	partie.inventaire.en_main.connect(func(quoi: String) -> void:
		_nom_outil.text = Objets.nom(quoi) if quoi != "" else ""
		_depuis_outil = 0.0)
	partie.vie.blesse.connect(func(combien: float, cause: String) -> void: _mal = maxf(_mal, clampf(combien / 25.0, 0.25, 1.0) if cause == "chute" or combien > 1.0 else 0.22))
	partie.batir.change.connect(montre_le_chantier)
	montre_la_barre()
	montre_le_chantier()
	Touches.laisse_passer(self)


# ---------------------------------------------------------------- dessin
func dessine_le_voile() -> void:
	_voile = ColorRect.new()
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item;\nuniform float force = 0.0;\nvoid fragment() { vec2 p = (UV - 0.5) * 2.0; float d = smoothstep(0.55, 1.55, length(p)); COLOR = vec4(0.45, 0.015, 0.01, d * force); }"
	_voile.material = m
	add_child(_voile)


var _lunette: ColorRect

## Ce qu'on voit dans la longue-vue : un grand rond, et du noir autour.
func dessine_la_lunette() -> void:
	_lunette = ColorRect.new()
	_lunette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lunette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lunette.visible = false
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item;\nuniform float force = 0.0;\nuniform float rapport = 1.78;\nvoid fragment() { vec2 p = (UV - 0.5) * vec2(rapport, 1.0); float d = length(p); float a = smoothstep(0.43, 0.455, d); float bord = smoothstep(0.30, 0.44, d) * 0.55; vec3 c = mix(vec3(0.0), vec3(0.34, 0.22, 0.07), smoothstep(0.452, 0.458, d) * smoothstep(0.475, 0.468, d)); COLOR = vec4(c, max(a, bord) * force); }"
	_lunette.material = m
	add_child(_lunette)


func dessine_les_jauges() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 7)
	colonne.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	colonne.grow_vertical = Control.GROW_DIRECTION_BEGIN
	colonne.offset_left = 38
	colonne.offset_bottom = -30
	add_child(colonne)
	_colonne = colonne
	for j: Array in JAUGES:
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 11)
		colonne.add_child(rangee)
		var signe := Style.image(load("res://interface/signes/%s.svg" % j[0]), 22)
		signe.modulate = Color(1, 1, 1, 0.92)
		rangee.add_child(signe)
		var fond := Panel.new()
		fond.custom_minimum_size = Vector2(LONG, HAUT)
		fond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fond.add_theme_stylebox_override("panel", Style.boite(Color(0.02, 0.025, 0.03, 0.58), 3))
		rangee.add_child(fond)
		var plein := Panel.new()
		plein.position = Vector2(2, 2)
		plein.size = Vector2(LONG - 4, HAUT - 4)
		plein.add_theme_stylebox_override("panel", Style.boite(j[2], 2))
		plein.clip_contents = true
		fond.add_child(plein)
		var reflet := ColorRect.new()                  # le haut de la jauge prend un peu la lumière
		reflet.color = Color(1, 1, 1, 0.16)
		reflet.size = Vector2(LONG, (HAUT - 4) * 0.45)
		plein.add_child(reflet)
		var chiffre := Style.ombre(Style.texte("", 16, Color(1, 1, 1, 0.90)))
		chiffre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chiffre.add_theme_constant_override("line_spacing", 0)
		rangee.add_child(chiffre)
		_jauges.append({"nom": j[1], "plein": plein, "signe": signe, "montre": 1.0, "couleur": j[2], "chiffre": chiffre, "rangee": rangee, "style": plein.get_theme_stylebox("panel")})


var _colonne: VBoxContainer

## Les bienfaits du dernier repas, avec le temps qui reste, au-dessus des jauges.
func dessine_les_effets() -> void:
	_effets = VBoxContainer.new()
	_effets.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_effets.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_effets.offset_left = 38
	add_child(_effets)


func montre_les_effets() -> void:
	_effets.offset_bottom = -44.0 - _colonne.size.y
	_effets.offset_top = _effets.offset_bottom
	var e := partie.vie.effets
	while _effets.get_child_count() < e.size():
		var l := Style.ombre(Style.texte("", 19, Style.VERT))
		_effets.add_child(l)
	var noms := e.keys()
	for i in _effets.get_child_count():
		var l: Label = _effets.get_child(i)
		l.visible = i < noms.size()
		if l.visible:
			l.text = "%s   %d:%02d" % [Objets.EFFETS.get(noms[i], noms[i]), int(e[noms[i]] / 60.0), int(e[noms[i]]) % 60]


func dessine_la_barre() -> void:
	_barre = PanelContainer.new()
	_barre.add_theme_stylebox_override("panel", Style.boite(Color(0.03, 0.035, 0.04, 0.58), 14, 6))
	_barre.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_barre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_barre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_barre.offset_bottom = -30
	_barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_barre)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 6)
	_barre.add_child(rangee)
	for i in Inventaire.BARRE:
		var c := Case.new(partie.inventaire.sac, i, 68.0, str(i + 1))
		c.fixe = true
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cases.append(c)
		rangee.add_child(c)

	# l'expérience : un trait fin juste au-dessus de la barre, et le niveau à gauche
	_xp = petite_barre(Style.AMBRE, 660, 5)
	_xp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_xp.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_xp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_xp.offset_top = -124
	_xp.offset_bottom = -119
	_xp.visible = true
	_niveau = Style.ombre(Style.texte("", 19, Style.AMBRE))
	_niveau.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_niveau.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_niveau.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_niveau.offset_right = -342
	_niveau.offset_left = -342
	_niveau.offset_bottom = -108
	add_child(_niveau)

	_plus_xp = Style.ombre(Style.texte("", 19, Style.AMBRE))
	_plus_xp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_plus_xp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plus_xp.offset_left = 342
	_plus_xp.offset_bottom = -108
	add_child(_plus_xp)

	_nom_outil = Style.ombre(Style.texte("", 22))
	en_bas_au_milieu(_nom_outil, -134)
	_fabrique = Style.ombre(Style.texte("", 20, Style.AMBRE))
	en_bas_au_milieu(_fabrique, -162)


func en_bas_au_milieu(l: Label, haut: float) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_bottom = haut
	add_child(l)


func dessine_l_invite() -> void:
	_point = Panel.new()
	_point.add_theme_stylebox_override("panel", Style.bordee(Color(1, 1, 1, 0.85), Color(0, 0, 0, 0.35), 5, 1))
	_point.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_point.offset_left = -3.5
	_point.offset_top = -3.5
	_point.offset_right = 3.5
	_point.offset_bottom = 3.5
	add_child(_point)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 3)
	colonne.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	colonne.grow_horizontal = Control.GROW_DIRECTION_BOTH
	colonne.offset_top = 64
	add_child(colonne)
	_invite = HBoxContainer.new()
	_invite.add_theme_constant_override("separation", 12)
	_invite.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_child(_invite)
	_invite.add_child(Style.touche("E"))
	_invite_texte = Style.ombre(Style.texte("", 24))
	_invite.add_child(_invite_texte)
	_invite_ligne = Style.ombre(Style.texte("", 18, Color(1, 1, 1, 0.78)))
	_invite_ligne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(_invite_ligne)

	_message = Style.texte("", 24)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fond := Style.boite(Color(0.03, 0.035, 0.04, 0.62), 14)
	fond.content_margin_left = 24
	fond.content_margin_right = 24
	fond.content_margin_top = 9
	fond.content_margin_bottom = 11
	_message.add_theme_stylebox_override("normal", fond)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.offset_top = 150
	add_child(_message)

	_demonte = petite_barre(Style.ROUGE, 150, 8)
	_solidite = petite_barre(Color(0.96, 0.96, 0.94, 0.90), 110, 6)


## Une petite barre sous le milieu de l'écran.
func petite_barre(couleur: Color, large: float, haut: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.0
	b.custom_minimum_size = Vector2(large, haut)
	b.add_theme_stylebox_override("background", Style.boite(Color(0, 0, 0, 0.5), 4))
	b.add_theme_stylebox_override("fill", Style.boite(couleur, 4))
	b.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	b.grow_horizontal = Control.GROW_DIRECTION_BOTH
	b.offset_top = 40
	b.offset_bottom = 40 + haut
	b.visible = false
	add_child(b)
	return b


## Près du viseur, avec un arc ou une arbalète : la flèche encochée, et combien il en reste.
var _fleches: HBoxContainer
var _fleches_montre := ""
var _fleches_fond: PanelContainer

func montre_les_fleches(libre: bool) -> void:
	var tir := (partie.joueur.get_node("Vue") as Vue).frappe.tir
	var oui := libre and Armes.tire(partie.inventaire.outil()) and partie.joueur.monture == null and not partie.joueur.plane and not partie.batir.ouvert
	if _fleches == null:
		_fleches = HBoxContainer.new()
		_fleches_fond = PanelContainer.new()
		var s := Style.boite(Color(0.03, 0.035, 0.04, 0.58), 9, 3)
		s.content_margin_left = 8
		s.content_margin_right = 11
		_fleches_fond.add_theme_stylebox_override("panel", s)
		_fleches.add_theme_constant_override("separation", 7)
		_fleches_fond.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_fleches_fond.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_fleches_fond.offset_left = 350
		_fleches_fond.offset_top = -98
		_fleches_fond.offset_bottom = -44
		_fleches_fond.add_child(_fleches)
		add_child(_fleches_fond)
	_fleches_fond.visible = oui
	if not oui:
		return
	var quoi := tir.encochee()
	var etat := "%s%d%d" % [quoi, tir.combien(quoi) if quoi != "" else 0, tir.munitions().size()]
	if etat == _fleches_montre:
		return
	_fleches_montre = etat
	for n in _fleches.get_children():
		n.free()
	if quoi == "":
		_fleches.add_child(Style.ombre(Style.texte("Plus de flèches", 20, Color(1.0, 0.62, 0.54))))
	else:
		var image := Style.image(Objets.image(quoi), 46)
		image.modulate = Color(1.9, 1.8, 1.7)
		_fleches.add_child(image)
		_fleches.add_child(Style.ombre(Style.texte("%d" % tir.combien(quoi), 25)))
		if tir.munitions().size() > 1:
			_fleches.add_child(Style.ombre(Style.texte("R", 17, Style.AMBRE)))
	_fleches_fond.reset_size()
	Touches.laisse_passer(_fleches_fond)


func dessine_l_objectif() -> void:
	_objectif = PanelContainer.new()
	var s := Style.boite(Color(0.03, 0.035, 0.04, 0.46), 12)
	s.content_margin_left = 18
	s.content_margin_right = 20
	s.content_margin_top = 10
	s.content_margin_bottom = 11
	s.border_width_left = 4
	s.border_color = Style.AMBRE
	_objectif.add_theme_stylebox_override("panel", s)
	_objectif.position = Vector2(36, 34)
	_objectif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_objectif)
	_objectif_texte = Style.texte("", 21)
	_objectif.add_child(_objectif_texte)


## Sous l'objectif : ce qu'on a épinglé, avec ce qu'on a déjà et ce qui manque.
func dessine_l_epingle() -> void:
	_epingle = PanelContainer.new()
	var s := Style.boite(Color(0.03, 0.035, 0.04, 0.46), 12, 10)
	s.border_width_left = 4
	s.border_color = Color(0.55, 0.80, 1.0)
	_epingle.add_theme_stylebox_override("panel", s)
	_epingle.position = Vector2(36, 92)
	_epingle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_epingle.visible = false
	add_child(_epingle)


func montre_l_epingle(libre: bool) -> void:
	var q := partie.inventaire.epingle
	_epingle.visible = q != "" and libre and not partie.batir.ouvert
	if not _epingle.visible:
		return
	var cout: Dictionary = Pieces.FICHES[q].cout if Pieces.FICHES.has(q) else Recettes.pour(q).get("cout", {})
	var etat := q
	for m: String in cout:
		etat += "%d," % partie.inventaire.combien_en_tout(m)
	if etat == _epingle_montre:
		return
	_epingle_montre = etat
	for n in _epingle.get_children():
		n.free()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_epingle.add_child(h)
	h.add_child(Style.image(Pieces.image(q) if Pieces.FICHES.has(q) else Objets.image(q), 46))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var pret := partie.inventaire.a_tout(cout)
	v.add_child(Style.texte((Pieces.nom(q) if Pieces.FICHES.has(q) else Objets.nom(q)) + ("  ·  prêt !" if pret else ""), 20, Style.VERT if pret else Style.BLANC))
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation", 5)
	v.add_child(c)
	montre_un_cout(c, cout, partie.inventaire, 24, 18)
	Touches.laisse_passer(_epingle)
	_epingle.reset_size()


## Le gros lot : « Arbre abattu  +42 », le nombre grimpe tout seul.
func bilan(titre: String, n: int, quoi := "planche") -> void:
	if is_instance_valid(_bilan):
		_bilan.queue_free()
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	h.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	h.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h.offset_top = 170
	add_child(h)
	_bilan = h
	h.add_child(Style.ombre(Style.texte(titre, 27)))
	h.add_child(Style.image(Objets.image(quoi), 58))
	var l := Style.ombre(Style.texte("+0", 48, Style.AMBRE))
	h.add_child(l)
	Touches.laisse_passer(h)
	h.modulate.a = 0.0
	var t := h.create_tween()
	t.tween_property(h, "modulate:a", 1.0, 0.12)
	t.parallel().tween_method(func(v: float) -> void: l.text = "+%d" % roundi(v), 0.0, float(n), 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void: l.pivot_offset = l.size / 2.0)
	t.tween_property(l, "scale", Vector2.ONE * 1.22, 0.07)
	t.tween_property(l, "scale", Vector2.ONE, 0.16)
	t.tween_interval(1.5)
	t.tween_property(h, "modulate:a", 0.0, 0.5)
	t.tween_callback(h.queue_free)


func dessine_le_chantier() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	colonne.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	colonne.grow_horizontal = Control.GROW_DIRECTION_BOTH
	colonne.grow_vertical = Control.GROW_DIRECTION_BEGIN
	colonne.offset_bottom = -30
	add_child(colonne)
	_chantier = colonne

	var etiquette := PanelContainer.new()
	var s := Style.boite(Color(0.03, 0.035, 0.04, 0.62), 14)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 8
	s.content_margin_bottom = 10
	etiquette.add_theme_stylebox_override("panel", s)
	etiquette.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	colonne.add_child(etiquette)
	var lignes := VBoxContainer.new()
	lignes.add_theme_constant_override("separation", 0)
	etiquette.add_child(lignes)

	var tete := HBoxContainer.new()
	tete.alignment = BoxContainer.ALIGNMENT_CENTER
	tete.add_theme_constant_override("separation", 22)
	lignes.add_child(tete)
	_piece_nom = Style.ombre(Style.texte("", 28))
	tete.add_child(_piece_nom)
	_piece_cout = HBoxContainer.new()
	_piece_cout.add_theme_constant_override("separation", 6)
	tete.add_child(_piece_cout)
	_piece_aide = Style.ombre(Style.texte("", 19, Color(1, 1, 1, 0.80)))
	_piece_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lignes.add_child(_piece_aide)

	var onglets := HBoxContainer.new()
	onglets.alignment = BoxContainer.ALIGNMENT_CENTER
	onglets.add_theme_constant_override("separation", 4)
	var bande := PanelContainer.new()           # un fond sombre : on lit les rayons même devant un mur clair
	bande.add_theme_stylebox_override("panel", Style.boite(Color(0.03, 0.035, 0.04, 0.55), 14, 4))
	bande.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bande.add_child(onglets)
	colonne.add_child(bande)
	for i in Pieces.FAMILLES.size():
		var b := Style.bouton("%d   %s" % [(i + 1) % 10, Pieces.FAMILLES[i][0]], func() -> void: pass, 18)
		onglets.add_child(b)
		_familles.append(b)

	var fond := PanelContainer.new()
	fond.add_theme_stylebox_override("panel", Style.boite(Color(0.03, 0.035, 0.04, 0.55), 14, 7))
	fond.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	colonne.add_child(fond)
	_rangee = HBoxContainer.new()
	_rangee.add_theme_constant_override("separation", 5)
	fond.add_child(_rangee)

	var touches := HBoxContainer.new()
	touches.alignment = BoxContainer.ALIGNMENT_CENTER
	touches.add_theme_constant_override("separation", 10)
	colonne.add_child(touches)
	for t: Array in [["Molette", "choisir"], ["0 à 9", "rayon"], ["Clic", "poser"], ["R", "tourner"], ["X", "démonter"], ["G", "finir"]]:
		touches.add_child(Style.touche(t[0], 16))
		touches.add_child(Style.ombre(Style.texte(t[1] + "    ", 17, Color(1, 1, 1, 0.80))))


# ---------------------------------------------------------------- mise à jour
func dit(message: String) -> void:
	_message.text = message
	_message.offset_left = 0.0              # reste centré, quelle que soit la longueur du texte
	_message.offset_right = 0.0
	_depuis_message = 0.0


## Un grand titre au milieu du haut : un lieu découvert, un nouveau jour, un niveau gagné.
func annonce(titre: String, ligne: String, bref := false) -> void:
	if _annonce and is_instance_valid(_annonce):
		_annonce.queue_free()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.offset_top = 120 if bref else 210
	v.add_theme_constant_override("separation", 0)
	add_child(v)
	_annonce = v
	for l: Label in [Style.ombre(Style.texte(titre, 40 if bref else 54)), Style.ombre(Style.texte(ligne, 20 if bref else 23, Style.AMBRE))]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	Touches.laisse_passer(v)
	v.modulate.a = 0.0
	var t := v.create_tween()
	t.tween_property(v, "modulate:a", 1.0, 0.25 if bref else 0.7)
	t.tween_interval(2.2 if bref else 3.0)
	t.tween_property(v, "modulate:a", 0.0, 0.6 if bref else 1.0)
	t.tween_callback(v.queue_free)


## Après un coup sur un arbre ou un rocher : ce qui lui reste, de 1 à 0.
func montre_la_solidite(part: float) -> void:
	_depuis_coup = 0.0
	create_tween().tween_property(_solidite, "value", clampf(part, 0.0, 1.0), 0.12)


func montre_la_barre() -> void:
	for i in _cases.size():
		_cases[i].montre(partie.inventaire.choisi == i)


func montre_le_chantier() -> void:
	var b := partie.batir
	var plante := b.graine != ""
	_chantier.visible = b.ouvert
	_barre.visible = not b.ouvert
	partie.avis.remonte(b.ouvert)
	if not b.ouvert:
		return
	var fiche: Dictionary = Pieces.FICHES[b.quoi()]
	_piece_nom.text = Objets.nom(b.graine) if plante else fiche.nom
	_rangee.get_parent().visible = not plante
	_familles[0].get_parent().get_parent().visible = not plante
	if not plante:
		montre_la_famille(Pieces.famille(b.quoi()), b.quoi())
	for n in _piece_cout.get_children():
		n.queue_free()
	if not plante:
		montre_un_cout(_piece_cout, fiche.cout, partie.inventaire, 34, 21)


## Les pièces de cette famille ; celles qu'on ne peut pas encore construire sont grisées, jusqu'à ce qu'on apprenne leur schéma.
func montre_la_famille(f: int, choisie: String) -> void:
	var l: Array = Pieces.FAMILLES[f][1]
	if f != _famille:
		_famille = f
		_pieces.clear()
		for n in _rangee.get_children():
			n.queue_free()
		var cote := 74.0 if l.size() <= 14 else 60.0           # un long rayon ne doit pas passer sur les jauges
		for q: String in l:
			var p := Panel.new()
			p.custom_minimum_size = Vector2.ONE * cote
			var i := Style.image(Pieces.image(q), cote - 12)
			i.position = Vector2(6, 6)
			i.size = Vector2.ONE * (cote - 12)
			p.add_child(i)
			var v := Style.ombre(Style.texte("", 17 if cote > 70.0 else 14))
			v.position = Vector2(7, cote - 25)
			p.add_child(v)
			_rangee.add_child(p)
			_pieces.append(p)
		Touches.laisse_passer(_rangee)
	for k in _familles.size():
		_familles[k].modulate = Color.WHITE if k == f else Color(1, 1, 1, 0.55)
	for k in l.size():
		var ici: bool = l[k] == choisie
		var ferme := not partie.progres.connait(l[k])
		_pieces[k].add_theme_stylebox_override("panel", Style.bordee(Style.CASE_VIVE if ici else Style.CASE, Style.AMBRE if ici else Color(1, 1, 1, 0), 10, 2))
		(_pieces[k].get_child(0) as CanvasItem).modulate = Color(0.35, 0.36, 0.40, 0.75) if ferme else Color.WHITE
		var mot := _pieces[k].get_child(1) as Label
		var s := Schemas.fiche(Schemas.pour(l[k]))
		var pret: bool = ferme and partie.progres.refus(s.cle) == ""
		mot.text = "" if not ferme else "%d pts" % s.points if pret else "niv. %d" % s.niveau if partie.progres.niveau < s.niveau else "fermé"
		mot.add_theme_color_override("font_color", Style.AMBRE if pret else Style.BLANC)
		if pret:
			(_pieces[k].get_child(0) as CanvasItem).modulate = Color(0.72, 0.73, 0.78, 0.9)


## « 12/16 » avec l'image de chaque matériau ; en rouge ce qui manque.
static func montre_un_cout(ou: Container, cout: Dictionary, inventaire: Inventaire, cote: float, taille: int) -> void:
	for quoi: String in cout:
		ou.add_child(Style.image(Objets.image("baie_rouge" if quoi == "baies" else quoi), cote))
		var a := inventaire.combien_en_tout(quoi)
		ou.add_child(Style.ombre(Style.texte("%d/%d  " % [a, cout[quoi]], taille, Style.BLANC if a >= cout[quoi] else Style.ROUGE)))


## Les jauges glissent vers leur valeur ; celles qui sont basses clignotent.
func montre_les_jauges(delta: float) -> void:
	var vie := partie.vie
	for j: Dictionary in _jauges:
		var v: float
		var maxi_: float
		match j.nom:
			"poids":
				v = partie.inventaire.poids
				maxi_ = partie.inventaire.poids_max
			"torpeur":
				v = vie.torpeur
				maxi_ = 100.0
				j.rangee.visible = v > 1.0
			"oxygene":
				v = vie.oxygene
				maxi_ = vie.oxygene_max
				j.rangee.visible = vie.sous_l_eau or v < maxi_ - 1.0
			_:
				v = vie.get(j.nom)
				maxi_ = vie.get(j.nom + "_max")
		var part := clampf(v / maxi_, 0.0, 1.0)
		j.montre = lerpf(j.montre, part, 1.0 - exp(-10.0 * delta))
		j.plein.size.x = maxf((LONG - 4) * j.montre, 0.0)
		j.plein.visible = j.montre > 0.012
		var t := "%s / %d%s" % [str(ceili(v)) if j.nom != "poids" else String.num(v, 1).trim_suffix(".0"), roundi(maxi_), " kg" if j.nom == "poids" else ""]
		if j.chiffre.text != t:
			j.chiffre.text = t
		var alerte: bool = part < 0.20 and j.nom in ["sante", "faim", "soif", "oxygene"] or j.nom == "poids" and v > maxi_ or j.nom == "torpeur" and part > 0.7
		if j.nom == "poids":
			(j.style as StyleBoxFlat).bg_color = Color(0.72, 0.24, 0.18) if v > maxi_ else Color(0.72, 0.50, 0.20) if part > 0.85 else j.couleur
		j.signe.modulate = Color(1.0, 0.45, 0.38, 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.007)) if alerte else Color(1, 1, 1, 0.92)


func _process(delta: float) -> void:
	var libre := not partie.joueur.fige
	visible = partie.vie.vivant
	_compteur.visible = Options.compteur
	if Options.compteur:
		_compteur.text = "%d images par seconde" % Engine.get_frames_per_second()

	montre_les_jauges(delta)
	montre_l_epingle(libre)
	montre_les_fleches(libre)
	_depuis_xp += delta
	_plus_xp.visible = _xp.visible and _depuis_xp < 2.0 and _xp_gagnee >= 0.5
	_plus_xp.text = "+%d xp" % roundi(_xp_gagnee)
	_plus_xp.modulate.a = 1.0 - smoothstep(1.4, 2.0, _depuis_xp)

	montre_les_effets()
	_xp.visible = not partie.batir.ouvert and libre
	_barre.visible = _xp.visible
	_niveau.visible = _xp.visible
	var g := partie.progres
	_xp.value = lerpf(_xp.value, g.xp / Progres.palier(g.niveau), 1.0 - exp(-6.0 * delta))
	_niveau.text = "Niv. %d%s" % [g.niveau, "   ·   B : %d point%s" % [g.points, "s" if g.points > 1 else ""] if g.points > 0 else "   ·   B : %d points de schéma à dépenser" % g.savoir if _a_apprendre else ""]

	var lunette := (partie.joueur.get_node("Vue") as Vue).longue_vue
	_lunette.visible = lunette > 0.02
	if _lunette.visible:
		_lunette.material.set_shader_parameter("force", smoothstep(0.35, 0.95, lunette))
		_lunette.material.set_shader_parameter("rapport", _lunette.size.x / maxf(_lunette.size.y, 1.0))

	_mal = maxf(_mal - delta * 1.1, 0.0)
	var bas := smoothstep(0.30, 0.05, partie.vie.sante / partie.vie.sante_max) * (0.55 + 0.15 * sin(Time.get_ticks_msec() * 0.005))
	_voile.material.set_shader_parameter("force", maxf(_mal * 0.8, bas))

	var c := partie.recolte.cible
	var montre: bool = libre and not c.is_empty() and c.texte != "" and not partie.batir.ouvert
	_invite.visible = montre
	_invite_ligne.visible = false
	if montre:
		_invite_texte.text = c.texte
		if c.quoi == "piece" and is_instance_valid(c.piece):
			_invite_ligne.text = c.piece.deuxieme_ligne()
			_invite_ligne.visible = _invite_ligne.text != ""
			_invite.get_child(0).visible = c.piece.quoi != "jeune"
		else:
			_invite.get_child(0).visible = not c.quoi in ["gisement", "sol"]
			if c.get("ligne", "") != "":
				_invite_ligne.text = c.ligne
				_invite_ligne.visible = true
	_point.visible = libre and (montre or partie.inventaire.outil() != "" or partie.batir.ouvert)

	if partie.batir.ouvert:
		var refus: String = partie.batir.choix.refus if partie.batir.choix else ""
		_piece_aide.text = refus if refus != "" else Objets.aide(partie.batir.graine) if partie.batir.graine != "" else Pieces.FICHES[partie.batir.quoi()].aide
		_piece_aide.add_theme_color_override("font_color", Style.AMBRE if refus.begins_with("E : ") else Color(1.0, 0.62, 0.54) if refus != "" else Color(1, 1, 1, 0.80))

	_demonte.visible = partie.batir.demonte > 0.02
	_demonte.value = partie.batir.demonte

	_depuis_coup += delta
	_solidite.visible = _depuis_coup < 2.2 and not _demonte.visible
	_solidite.modulate.a = 1.0 - smoothstep(1.6, 2.2, _depuis_coup)

	_depuis_message += delta
	_message.modulate.a = 1.0 - smoothstep(2.6, 3.2, _depuis_message)
	_depuis_outil += delta
	_nom_outil.modulate.a = (1.0 - smoothstep(1.4, 2.0, _depuis_outil)) * float(not partie.batir.ouvert)

	var file := partie.inventaire.file
	_fabrique.text = "" if file.is_empty() or partie.batir.ouvert else "Fabrication : %s%s" % [Objets.nom(file[0].recette.quoi), "  (encore %d)" % (file.size() - 1) if file.size() > 1 else ""]

	var o := partie.objectif()
	_objectif.visible = o != "" and libre
	if _objectif_texte.text != o:
		_objectif_texte.text = o
		_objectif.reset_size()
