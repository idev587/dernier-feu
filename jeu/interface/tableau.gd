class_name Tableau
extends CanvasLayer
## Ce qu'on voit en jouant : les quatre jauges, la barre d'objets, « E  Ouvrir », l'objectif du moment, la barre de construction.

const JAUGES := [["coeur", "sante", Color(0.90, 0.30, 0.27)], ["souffle", "endurance", Color(0.95, 0.80, 0.34)], ["faim", "faim", Color(0.93, 0.58, 0.27)], ["soif", "soif", Color(0.36, 0.68, 0.95)]]
const LONG := 230.0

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


func _ready() -> void:
	layer = 4
	dessine_le_voile()
	dessine_les_jauges()
	dessine_les_effets()
	dessine_la_barre()
	dessine_l_invite()
	dessine_l_objectif()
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


func dessine_les_jauges() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 9)
	colonne.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	colonne.grow_vertical = Control.GROW_DIRECTION_BEGIN
	colonne.offset_left = 38
	colonne.offset_bottom = -36
	add_child(colonne)
	for j: Array in JAUGES:
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 11)
		colonne.add_child(rangee)
		var signe := Style.image(load("res://interface/signes/%s.svg" % j[0]), 24)
		signe.modulate = Color(1, 1, 1, 0.92)
		rangee.add_child(signe)
		var fond := Panel.new()
		fond.custom_minimum_size = Vector2(LONG, 13)
		fond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fond.add_theme_stylebox_override("panel", Style.boite(Color(0, 0, 0, 0.46), 6))
		rangee.add_child(fond)
		var plein := Panel.new()
		plein.position = Vector2(2, 2)
		plein.size = Vector2(LONG - 4, 9)
		plein.add_theme_stylebox_override("panel", Style.boite(j[2], 4))
		fond.add_child(plein)
		_jauges.append({"nom": j[1], "plein": plein, "signe": signe, "montre": 100.0, "couleur": j[2]})


## Les bienfaits du dernier repas, avec le temps qui reste, au-dessus des jauges.
func dessine_les_effets() -> void:
	_effets = VBoxContainer.new()
	_effets.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_effets.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_effets.offset_left = 38
	_effets.offset_bottom = -158
	add_child(_effets)


func montre_les_effets() -> void:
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
	onglets.add_theme_constant_override("separation", 8)
	colonne.add_child(onglets)
	for i in Pieces.FAMILLES.size():
		var b := Style.bouton("%d   %s" % [i + 1, Pieces.FAMILLES[i][0]], func() -> void: pass, 18)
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
	for t: Array in [["Molette", "choisir"], ["1 à 4", "famille"], ["Clic", "poser"], ["R", "tourner"], ["X", "démonter"], ["B", "finir"]]:
		touches.add_child(Style.touche(t[0], 16))
		touches.add_child(Style.ombre(Style.texte(t[1] + "    ", 17, Color(1, 1, 1, 0.80))))


# ---------------------------------------------------------------- mise à jour
func dit(message: String) -> void:
	_message.text = message
	_message.offset_left = 0.0              # reste centré, quelle que soit la longueur du texte
	_message.offset_right = 0.0
	_depuis_message = 0.0


## Un grand titre au milieu du haut : un lieu découvert, un nouveau jour, un niveau gagné.
func annonce(titre: String, ligne: String) -> void:
	if _annonce and is_instance_valid(_annonce):
		_annonce.queue_free()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.offset_top = 210
	v.add_theme_constant_override("separation", 0)
	add_child(v)
	_annonce = v
	for l: Label in [Style.ombre(Style.texte(titre, 54)), Style.ombre(Style.texte(ligne, 23, Style.AMBRE))]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	Touches.laisse_passer(v)
	v.modulate.a = 0.0
	var t := v.create_tween()
	t.tween_property(v, "modulate:a", 1.0, 0.7)
	t.tween_interval(3.0)
	t.tween_property(v, "modulate:a", 0.0, 1.0)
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
	_familles[0].get_parent().visible = not plante
	if not plante:
		montre_la_famille(Pieces.famille(b.quoi()), b.quoi())
	for n in _piece_cout.get_children():
		n.queue_free()
	if not plante:
		montre_un_cout(_piece_cout, fiche.cout, partie.inventaire.sac, 34, 21)


## Les pièces de cette famille ; celles qu'on ne peut pas encore construire sont grisées, avec leur niveau.
func montre_la_famille(f: int, choisie: String) -> void:
	var l: Array = Pieces.FAMILLES[f][1]
	if f != _famille:
		_famille = f
		_pieces.clear()
		for n in _rangee.get_children():
			n.queue_free()
		for q: String in l:
			var p := Panel.new()
			p.custom_minimum_size = Vector2(74, 74)
			var i := Style.image(Pieces.image(q), 62)
			i.position = Vector2(6, 6)
			i.size = Vector2(62, 62)
			p.add_child(i)
			var v := Style.ombre(Style.texte("", 17))
			v.position = Vector2(7, 49)
			p.add_child(v)
			_rangee.add_child(p)
			_pieces.append(p)
		Touches.laisse_passer(_rangee)
	for k in _familles.size():
		_familles[k].modulate = Color.WHITE if k == f else Color(1, 1, 1, 0.55)
	for k in l.size():
		var ici: bool = l[k] == choisie
		var n: int = Pieces.FICHES[l[k]].get("niveau", 1)
		var ferme := partie.progres.niveau < n
		_pieces[k].add_theme_stylebox_override("panel", Style.bordee(Style.CASE_VIVE if ici else Style.CASE, Style.AMBRE if ici else Color(1, 1, 1, 0), 10, 2))
		(_pieces[k].get_child(0) as CanvasItem).modulate = Color(0.35, 0.36, 0.40, 0.75) if ferme else Color.WHITE
		(_pieces[k].get_child(1) as Label).text = "niv. %d" % n if ferme else ""


## « 12/16 » avec l'image de chaque matériau ; en rouge ce qui manque.
static func montre_un_cout(ou: Container, cout: Dictionary, sac: Sac, cote: float, taille: int) -> void:
	for quoi: String in cout:
		ou.add_child(Style.image(Objets.image("baie_rouge" if quoi == "baies" else quoi), cote))
		var a := sac.combien_de(quoi)
		ou.add_child(Style.ombre(Style.texte("%d/%d  " % [a, cout[quoi]], taille, Style.BLANC if a >= cout[quoi] else Style.ROUGE)))


func _process(delta: float) -> void:
	var libre := not partie.joueur.fige
	visible = partie.vie.vivant
	_compteur.visible = Options.compteur
	if Options.compteur:
		_compteur.text = "%d images par seconde" % Engine.get_frames_per_second()

	# Les jauges glissent vers leur valeur ; celles qui sont basses clignotent.
	for j: Dictionary in _jauges:
		var v: float = partie.vie.get(j.nom)
		if j.nom in ["sante", "endurance"]:
			v *= 100.0 / partie.vie.get(j.nom + "_max")
		j.montre = lerpf(j.montre, v, 1.0 - exp(-10.0 * delta))
		j.plein.size.x = maxf((LONG - 4) * j.montre / 100.0, 0.0)
		j.plein.visible = j.montre > 0.6
		var alerte: bool = v < 20.0 and j.nom != "endurance"
		j.signe.modulate = Color(1.0, 0.45, 0.38, 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.007)) if alerte else Color(1, 1, 1, 0.92)

	montre_les_effets()
	_xp.visible = not partie.batir.ouvert and libre
	_barre.visible = _xp.visible
	_niveau.visible = _xp.visible
	var g := partie.progres
	_xp.value = lerpf(_xp.value, g.xp / Progres.palier(g.niveau), 1.0 - exp(-6.0 * delta))
	_niveau.text = "Niv. %d%s" % [g.niveau, "  +%d" % g.points if g.points > 0 else ""]

	_mal = maxf(_mal - delta * 1.1, 0.0)
	var bas := smoothstep(30.0, 5.0, partie.vie.sante) * (0.55 + 0.15 * sin(Time.get_ticks_msec() * 0.005))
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
			_invite.get_child(0).visible = c.quoi != "gisement"
			if c.get("ligne", "") != "":
				_invite_ligne.text = c.ligne
				_invite_ligne.visible = true
	_point.visible = libre and (montre or partie.inventaire.outil() != "" or partie.batir.ouvert)

	if partie.batir.ouvert:
		var refus: String = partie.batir.choix.refus if partie.batir.choix else ""
		_piece_aide.text = refus if refus != "" else Objets.aide(partie.batir.graine) if partie.batir.graine != "" else Pieces.FICHES[partie.batir.quoi()].aide
		_piece_aide.add_theme_color_override("font_color", Color(1.0, 0.62, 0.54) if refus != "" else Color(1, 1, 1, 0.80))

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
