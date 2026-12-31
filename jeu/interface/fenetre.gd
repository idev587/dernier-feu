class_name Fenetre
extends CanvasLayer
## La fenêtre du sac (Tab). À gauche : ce qu'on a. À droite : ce qu'on peut faire ici —
## fabriquer, cuisiner devant un feu, ranger dans un coffre, semer dans une parcelle.

const COLONNES := 9

var partie: Partie
var ouverte := false
var piece: Piece = null                 # le coffre, le feu... qu'on a ouvert (vide : juste son sac)

var _fond: ColorRect
var _corps: HBoxContainer
var _droite: VBoxContainer
var _cases: Array[Case] = []            # notre sac
var _autres: Array[Case] = []           # le coffre
var _aide_nom: Label
var _aide: Label
var _refaire := false
var _barre_feu: Label
var _atelier: Label                     # ce qui est en train d'être fabriqué
var _avance: ProgressBar


func _ready() -> void:
	layer = 6
	_fond = FondDeFenetre.new()
	_fond.fenetre = self
	_fond.color = Color(0, 0, 0, 0.38)
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.visible = false
	add_child(_fond)

	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fond.add_child(centre)
	_corps = HBoxContainer.new()
	_corps.add_theme_constant_override("separation", 18)
	centre.add_child(_corps)

	var gauche := panneau("")
	var tete := HBoxContainer.new()
	gauche.add_child(tete)
	var titre := Style.texte("Ton sac", 30)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(titre)
	tete.add_child(Style.bouton("Ranger", func() -> void: partie.inventaire.sac.trie(Inventaire.BARRE), 18))
	var grille := GridContainer.new()
	grille.columns = COLONNES
	grille.add_theme_constant_override("h_separation", 7)
	grille.add_theme_constant_override("v_separation", 7)
	gauche.add_child(grille)
	for i in range(Inventaire.BARRE, Inventaire.CASES):
		grille.add_child(nouvelle_case(partie.inventaire.sac, i, _cases))
	gauche.add_child(Style.texte("La barre du bas (touches 1 à 9)", 18, Style.GRIS))
	var barre := GridContainer.new()
	barre.columns = COLONNES
	barre.add_theme_constant_override("h_separation", 7)
	gauche.add_child(barre)
	for i in Inventaire.BARRE:
		barre.add_child(nouvelle_case(partie.inventaire.sac, i, _cases, str(i + 1)))

	_aide_nom = Style.texte(" ", 22, Style.AMBRE)
	gauche.add_child(_aide_nom)
	_aide = Style.texte(" ", 18, Style.GRIS)
	_aide.custom_minimum_size.x = 720
	_aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gauche.add_child(_aide)

	_droite = panneau("")
	_droite.custom_minimum_size.x = 540
	_atelier = Style.texte(" ", 18, Style.AMBRE)
	gauche.add_child(_atelier)
	_avance = ProgressBar.new()
	_avance.show_percentage = false
	_avance.max_value = 1.0
	_avance.step = 0.0
	_avance.custom_minimum_size.y = 6
	_avance.add_theme_stylebox_override("background", Style.boite(Color(1, 1, 1, 0.07), 3))
	_avance.add_theme_stylebox_override("fill", Style.boite(Style.AMBRE, 3))
	gauche.add_child(_avance)
	partie.inventaire.sac.change.connect(func() -> void: _refaire = true)
	partie.inventaire.change.connect(func(_a: String, _b: int, _c: int) -> void: _refaire = true)


func panneau(titre: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FENETRE, 20, 26))
	_corps.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	if titre != "":
		v.add_child(Style.texte(titre, 30))
	return v


func nouvelle_case(sac: Sac, i: int, liste: Array[Case], repere := "") -> Case:
	var c := Case.new(sac, i, 74.0, repere)
	c.utilise.connect(utilise)
	c.envoie.connect(envoie)
	c.survole.connect(explique)
	liste.append(c)
	return c


# ---------------------------------------------------------------- ouvrir et fermer
func ouvre(p: Piece = null) -> void:
	piece = p
	ouverte = true
	_fond.visible = true
	partie.joueur.fige = true
	partie.batir.ouvre(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sons.joue_ici(self, "ouvre", -16.0)
	if p and p.sac:
		p.sac.change.connect(_marque)
	_aide_nom.text = " "
	_aide.text = "Glisse un objet pour le déplacer (Ctrl : la moitié ; hors du sac : par terre).  Clic droit : utiliser.  Maj + clic : envoyer de l'autre côté."
	montre_la_droite()
	montre()


func ferme() -> void:
	if not ouverte:
		return
	if is_instance_valid(piece) and piece.sac and piece.sac.change.is_connected(_marque):
		piece.sac.change.disconnect(_marque)
	piece = null
	ouverte = false
	_fond.visible = false
	partie.joueur.fige = false
	partie.recolte._repete = 0.4            # la touche E qui vient de fermer ne cueille pas en même temps
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sons.joue_ici(self, "ouvre", -18.0, 0.85)


func _marque() -> void:
	_refaire = true


func regarde(p: Piece) -> bool:
	return ouverte and piece == p


func _input(e: InputEvent) -> void:
	if partie == null or not partie.vie.vivant or get_tree().paused:
		return
	if e is InputEventKey and (e.alt_pressed or e.meta_pressed):         # Alt + Tab change de fenêtre, il n'ouvre pas le sac
		return
	if ouverte and (e.is_action_pressed("inventaire") or e.is_action_pressed("interagir")):
		ferme()
		get_viewport().set_input_as_handled()
	elif not ouverte and e.is_action_pressed("inventaire") and Touches.en_jeu():
		ouvre()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not ouverte:
		return
	if piece != null and not is_instance_valid(piece) or piece != null and piece.global_position.distance_to(partie.joueur.global_position) > 7.0:
		ferme()
		return
	if _refaire:
		_refaire = false
		montre()
		montre_la_droite()
	var file := partie.inventaire.file
	_avance.visible = not file.is_empty()
	_atelier.text = " "
	if not file.is_empty():
		_avance.value = 1.0 - file[0].reste / file[0].recette.duree
		_atelier.text = "En cours : %s%s" % [Objets.nom(file[0].recette.quoi), "   (encore %d après)" % (file.size() - 1) if file.size() > 1 else ""]
	if _barre_feu and piece and piece.quoi == "feu":
		_barre_feu.text = "Le feu brûle encore %d s" % int(piece.foyer.bois) if piece.foyer.brule() else "Le feu est éteint : ajoute une planche."


func montre() -> void:
	for c in _cases:
		c.montre(c.numero == partie.inventaire.choisi and c.numero < Inventaire.BARRE)
	for c in _autres:
		c.montre()


# ---------------------------------------------------------------- le panneau de droite
func montre_la_droite() -> void:
	for n in _droite.get_children():
		n.queue_free()
	_autres.clear()
	_barre_feu = null
	var quoi := piece.quoi if piece else ""
	match quoi:
		"coffre", "sac":
			_droite.add_child(Style.texte(Pieces.nom(quoi), 30))
			var g := GridContainer.new()
			g.columns = 6
			g.add_theme_constant_override("h_separation", 7)
			g.add_theme_constant_override("v_separation", 7)
			_droite.add_child(g)
			for i in piece.sac.cases.size():
				if quoi == "coffre" or i < 45 and (piece.sac.cases[i] != null or i < 24):
					g.add_child(nouvelle_case(piece.sac, i, _autres))
			var boutons := HBoxContainer.new()
			boutons.add_theme_constant_override("separation", 10)
			_droite.add_child(boutons)
			boutons.add_child(Style.bouton("Tout prendre", tout_prendre))
			if quoi == "coffre":
				boutons.add_child(Style.bouton("Tout déposer", tout_deposer))
				boutons.add_child(Style.bouton("Ranger", func() -> void: piece.sac.trie()))
			montre()
		"feu":
			_droite.add_child(Style.texte("Feu de camp", 30))
			_barre_feu = Style.texte(" ", 20, Style.AMBRE)
			_droite.add_child(_barre_feu)
			var b := Style.bouton("Ajouter une planche  (+%d s)" % int(Foyer.PAR_PLANCHE), func() -> void:
				if partie.inventaire.retire("planche", 1):
					piece.foyer.bois += Foyer.PAR_PLANCHE)
			b.disabled = partie.inventaire.combien_de("planche") < 1
			_droite.add_child(b)
			liste_des_recettes("feu")
		"compost":
			_droite.add_child(Style.texte("Bac à compost", 30))
			liste_des_recettes("compost")
		"parcelle":
			liste_des_graines()
		_:
			_droite.add_child(Style.texte("Fabriquer", 30))
			liste_des_recettes("main")
			var note := Style.texte("Pour bâtir une maison, un feu de camp, un coffre, un lit ou des cultures : ferme le sac et appuie sur B.", 18, Style.GRIS)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.custom_minimum_size.x = 480
			_droite.add_child(note)


func liste_des_recettes(ou: String) -> void:
	for r: Dictionary in Recettes.de(ou):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Style.boite(Style.CASE, 12, 10))
		_droite.add_child(p)
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 14)
		p.add_child(rangee)
		rangee.add_child(Style.image(Objets.image(r.quoi), 64))
		var colonne := VBoxContainer.new()
		colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		colonne.alignment = BoxContainer.ALIGNMENT_CENTER
		colonne.add_theme_constant_override("separation", 2)
		rangee.add_child(colonne)
		colonne.add_child(Style.texte(Objets.nom(r.quoi), 23))
		var cout := HBoxContainer.new()
		cout.add_theme_constant_override("separation", 5)
		colonne.add_child(cout)
		Tableau.montre_un_cout(cout, r.cout, partie.inventaire.sac, 26, 18)
		p.mouse_entered.connect(func() -> void:
			_aide_nom.text = Objets.nom(r.quoi)
			_aide.text = Objets.aide(r.quoi))
		var b := Style.bouton("Cuire" if ou == "feu" else "Fabriquer", fabrique.bind(r))
		b.disabled = not partie.inventaire.sac.a_tout(r.cout)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rangee.add_child(b)


func fabrique(r: Dictionary) -> void:
	if r.ou == "feu" and not piece.foyer.brule():
		dis("Le feu est éteint.")
		return
	if partie.inventaire.fabrique(r):
		Sons.joue_ici(self, "fabrique", -13.0, randf_range(0.95, 1.05))
		partie.a_fait("fabriquer_" + r.quoi)


func liste_des_graines() -> void:
	var c := piece.culture
	_droite.add_child(Style.texte("Parcelle de culture", 30))
	_droite.add_child(Style.texte((Culture.PLANTES[c.graine].nom + "  ·  " if c.graine != "" else "") + c.etat(), 19, Style.GRIS))
	if c.pres_de_l_eau:
		_droite.add_child(Style.texte("Tout près de l'eau : elle s'arrose toute seule.", 19, Style.VERT))

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	_droite.add_child(ligne)
	var engrais := Style.bouton("Mettre du compost (%d)" % partie.inventaire.combien_de("compost"), func() -> void:
		if partie.inventaire.retire("compost", 1):
			c.compost += 12.0
			_refaire = true)
	engrais.disabled = partie.inventaire.combien_de("compost") < 1
	ligne.add_child(engrais)
	if c.graine != "":
		ligne.add_child(Style.bouton("Arracher", func() -> void:
			c.graine = ""
			c.montre()
			_refaire = true))
		return

	_droite.add_child(Style.texte("Que veux-tu semer ?", 23))
	var rien := true
	for g: String in Culture.PLANTES:
		var n := partie.inventaire.combien_de(g)
		if n < 1:
			continue
		rien = false
		var b := Style.bouton("%s   (%d)" % [Culture.PLANTES[g].nom, n], seme.bind(g), 22)
		b.icon = Objets.image(g)
		b.expand_icon = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(480, 58)
		_droite.add_child(b)
	if rien:
		var l := Style.texte("Tu n'as pas de graines. On en trouve en cueillant les herbes, les plantes, les buissons à baies et le blé sauvage des plaines.", 20, Style.GRIS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 480
		_droite.add_child(l)


func seme(graine: String) -> void:
	if partie.inventaire.retire(graine, 1):
		piece.culture.seme(graine)
		Sons.joue(self, "cueille_3", piece.global_position, -10.0, 0.75)
		partie.a_fait("semer")
		if piece.culture.eau <= 0.0:
			partie.tableau.dit("La terre est sèche : arrose-la avec un seau.")
		ferme()


# ---------------------------------------------------------------- les cases
func explique(c: Case) -> void:
	var o = c.contenu()
	if o == null:
		return
	_aide_nom.text = Objets.nom(o.quoi)
	_aide.text = Objets.aide(o.quoi)


func dis(t: String) -> void:
	_aide_nom.text = " "
	_aide.text = t


func utilise(c: Case) -> void:
	if c.sac == partie.inventaire.sac:
		partie.utilise(c.numero)
	else:
		envoie(c)


## Maj + clic : d'un sac à l'autre ; et sans coffre, de la barre du bas au sac et inversement.
func envoie(c: Case) -> void:
	Sons.joue_ici(self, "clic", -20.0)
	var notre := partie.inventaire.sac
	if c.sac != notre:
		c.sac.envoie(c.numero, notre)
	elif piece and piece.sac:
		c.sac.envoie(c.numero, piece.sac)
	else:
		var debut := Inventaire.BARRE if c.numero < Inventaire.BARRE else 0
		var fin := Inventaire.CASES if c.numero < Inventaire.BARRE else Inventaire.BARRE
		for i in range(debut, fin):
			if notre.cases[i] == null:
				notre.deplace(c.numero, notre, i)
				return


func tout_prendre() -> void:
	for i in piece.sac.cases.size():
		piece.sac.envoie(i, partie.inventaire.sac)


## Vide le sac dans le coffre, sauf la barre du bas (les outils) et la nourriture.
func tout_deposer() -> void:
	var notre := partie.inventaire.sac
	for i in range(Inventaire.BARRE, Inventaire.CASES):
		if notre.cases[i] != null and Objets.genre(notre.cases[i].quoi) != Objets.Genre.NOURRITURE:
			notre.envoie(i, piece.sac)


## Lâché en dehors de la fenêtre : posé par terre, dans un sac.
func jette(c: Case) -> void:
	var o = c.contenu()
	if o == null:
		return
	c.sac.cases[c.numero] = null
	c.sac.change.emit()
	partie.pose_un_sac([o])


## Le fond sombre de la fenêtre : on y lâche ce qu'on veut jeter.
class FondDeFenetre extends ColorRect:
	var fenetre: Fenetre

	func _can_drop_data(_ou: Vector2, d: Variant) -> bool:
		return d is Case

	func _drop_data(_ou: Vector2, d: Variant) -> void:
		fenetre.jette(d)
