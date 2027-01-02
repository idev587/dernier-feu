class_name Fenetre
extends CanvasLayer
## La fenêtre du sac (B). À gauche : ce qu'on a. À droite : ce qu'on peut faire ici —
## fabriquer, apprendre des schémas, améliorer ses compétences, cuisiner devant un feu, écraser au mortier, ranger dans un coffre, semer dans une parcelle.

const COLONNES := 9

var partie: Partie
var ouverte := false
var piece: Piece = null                 # le coffre, le feu... qu'on a ouvert (vide : juste son sac)
var animal: Animal = null               # la bête dont on s'occupe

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
var _rayon := ""                        # le rayon ouvert dans « Fabriquer » ("" : ce qu'on fait à la main)
var _page := "fabriquer"                # fabriquer, schemas, toi ou defis, quand on ouvre juste son sac
var _schema := ""                       # le schéma dont on lit la fiche
var _fiche: VBoxContainer
var _tuiles := {}                       # schéma → sa tuile
var _poids: Label
var _defile: ScrollContainer
var _hauteur := 0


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
	tete.add_theme_constant_override("separation", 16)
	_poids = Style.texte("", 20, Style.GRIS)
	tete.add_child(_poids)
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
	_droite.custom_minimum_size.x = 590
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
	partie.progres.change.connect(func() -> void: _refaire = true)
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


func nouvelle_case(sac: Sac, i: int, liste: Array[Case], repere := "", cote := 74.0) -> Case:
	var c := Case.new(sac, i, cote, repere)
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
	Sons.joue_ici(self, "ouvre")
	if p and p.sac:
		p.sac.change.connect(_marque)
	_aide_nom.text = " "
	_aide.text = "Glisse un objet pour le déplacer (Ctrl : la moitié ; hors du sac : par terre).  Clic droit : utiliser.  Maj + clic : envoyer de l'autre côté."
	montre_la_droite()
	montre()


## La fiche d'une de nos bêtes, à droite du sac.
func ouvre_une_bete(a: Animal) -> void:
	animal = a
	_certain = false
	ouvre()


func ferme() -> void:
	if not ouverte:
		return
	animal = null
	if is_instance_valid(piece) and piece.sac and piece.sac.change.is_connected(_marque):
		piece.sac.change.disconnect(_marque)
	piece = null
	ouverte = false
	_fond.visible = false
	partie.joueur.fige = false
	partie.recolte._repete = 0.4            # la touche E qui vient de fermer ne cueille pas en même temps
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sons.joue_ici(self, "ferme")


func _marque() -> void:
	_refaire = true


func regarde(p: Piece) -> bool:
	return ouverte and piece == p


func _input(e: InputEvent) -> void:
	if partie == null or not partie.vie.vivant or get_tree().paused:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit and ouverte:       # on écrit un nom : les lettres ne ferment pas la fenêtre
		return
	if e is InputEventKey and (e.alt_pressed or e.meta_pressed):         # Alt + Tab change de fenêtre, il n'ouvre pas le sac
		return
	if ouverte and (e.is_action_pressed("inventaire") or e.is_action_pressed("interagir")):
		ferme()
		get_viewport().set_input_as_handled()
	elif ouverte and e.is_action_pressed("lacher"):
		var survole := get_viewport().gui_get_hovered_control()
		if survole is Case:
			jette(survole)
	elif not ouverte and e.is_action_pressed("inventaire") and Touches.en_jeu():
		ouvre()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not ouverte:
		return
	if piece != null and not is_instance_valid(piece) or piece != null and piece.global_position.distance_to(partie.joueur.global_position) > 7.0:
		ferme()
		return
	if animal != null:
		if animal.morte or animal.en_caisse or animal.place.distance_to(partie.joueur.global_position) > 8.0 and animal.bete != null:
			ferme()
			return
		if animal.bete != null:
			animal.bete.attend_un_peu()
		_rafraichis -= _delta
		if _rafraichis <= 0.0 and not get_viewport().gui_get_focus_owner() is LineEdit:
			_rafraichis = 0.5
			regle_la_fiche()
	if _refaire:
		_refaire = false
		montre()
		montre_la_droite()
	var file := partie.inventaire.file
	_avance.visible = not file.is_empty()
	_atelier.text = " "
	if not file.is_empty():
		_avance.value = 1.0 - file[0].reste * partie.inventaire.adresse / file[0].recette.duree
		_atelier.text = "En cours : %s%s" % [Objets.nom(file[0].recette.quoi), "   (encore %d après)" % (file.size() - 1) if file.size() > 1 else ""]
	if _barre_feu and piece and piece.foyer:
		_barre_feu.text = "Le feu brûle encore %d s" % int(piece.foyer.bois) if piece.foyer.brule() else "Il pleut dessus : il lui faut un toit." if piece.foyer.noye else "Le feu est éteint : ajoute une planche."


func montre() -> void:
	var i := partie.inventaire
	_poids.text = "%s / %d kg" % [String.num(i.poids, 1).trim_suffix(".0"), roundi(i.poids_max)]
	_poids.add_theme_color_override("font_color", Style.ROUGE if i.poids > i.poids_max else Style.AMBRE if i.poids > i.poids_max * 0.85 else Style.GRIS)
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
	if animal != null:
		page_d_une_bete()
		return
	if piece != null and piece.sac != null:
		page_d_un_coffre(quoi)
		return
	if piece != null and Recettes.atelier(quoi) != "":
		page_d_un_atelier(quoi)
		return
	match quoi:
		"parcelle":
			liste_des_graines()
		_:
			var onglets := HBoxContainer.new()
			onglets.add_theme_constant_override("separation", 8)
			_droite.add_child(onglets)
			for o: Array in [["fabriquer", "Fabriquer"], ["schemas", "Schémas" + ("  (%d)" % partie.progres.savoir if partie.progres.savoir > 0 else "")], ["toi", "Toi" + ("  (%d)" % partie.progres.points if partie.progres.points > 0 else "")], ["defis", "Défis"]]:
				var b := Style.bouton(o[1], ouvre_la_page.bind(o[0]), 21)
				b.modulate = Color.WHITE if _page == o[0] else Color(1, 1, 1, 0.50)
				onglets.add_child(b)
			match _page:
				"toi": page_toi()
				"schemas": page_schemas()
				"defis": page_defis()
				_:
					page_fabriquer()
					var note := Style.texte("Pour bâtir, meubler, allumer un feu ou cultiver : ferme le sac et appuie sur G.", 18, Style.GRIS)
					note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					note.custom_minimum_size.x = 540
					_droite.add_child(note)


## Un coffre ou un autre rangement. Les très grands ont des cases un peu plus petites.
func page_d_un_coffre(quoi: String) -> void:
	_droite.add_child(Style.texte(Pieces.nom(quoi) if quoi != "caisse" else Largage.RARETES[partie.largage.rarete][0], 30))
	var n := piece.sac.cases.size()
	var g := GridContainer.new()
	g.columns = 6 if n <= 36 or quoi == "sac" else 8
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	_droite.add_child(g)
	for i in n:
		if quoi != "sac" or i < 45 and (piece.sac.cases[i] != null or i < 24):
			g.add_child(nouvelle_case(piece.sac, i, _autres, "", 74.0 if g.columns == 6 else 66.0))
	var boutons := HBoxContainer.new()
	boutons.add_theme_constant_override("separation", 10)
	_droite.add_child(boutons)
	boutons.add_child(Style.bouton("Tout prendre", tout_prendre))
	if Pieces.CASES.has(quoi) and quoi != "caisse":
		boutons.add_child(Style.bouton("Tout déposer", tout_deposer))
		boutons.add_child(Style.bouton("Ranger", func() -> void: piece.sac.trie()))
	montre()


# ---------------------------------------------------------------- une bête
var _jauges := {}
var _mots: Label
var _rafraichis := 0.0
var _certain := false                   # « Abattre » demande deux clics

func page_d_une_bete() -> void:
	var a := animal
	var b := partie.betes
	_jauges.clear()
	var tete := HBoxContainer.new()
	tete.add_theme_constant_override("separation", 12)
	_droite.add_child(tete)
	tete.add_child(Style.image(load("res://interface/signes/%s.svg" % a.espece), 44))
	var nom := LineEdit.new()
	nom.text = a.nom
	nom.max_length = 18
	nom.add_theme_font_size_override("font_size", 30)
	nom.add_theme_stylebox_override("normal", Style.boite(Color(1, 1, 1, 0.05), 10, 8))
	nom.add_theme_stylebox_override("focus", Style.bordee(Color(1, 1, 1, 0.08), Style.AMBRE, 10, 2))
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.tooltip_text = "Clique pour changer son nom"
	nom.text_submitted.connect(func(_t: String) -> void: nom.release_focus())
	nom.focus_exited.connect(func() -> void:
		if nom.text.strip_edges() != "":
			a.nom = nom.text.strip_edges())
	tete.add_child(nom)
	_droite.add_child(Style.texte("%s  ·  %s%s" % [a.genre(), a.genes.race, "  ·  doré : produit moitié plus" if a.genes.or else ""], 20, Style.GRIS))

	var l := [["vie", "Santé", Style.ROUGE], ["faim", "Nourriture", Color(0.95, 0.62, 0.26)], ["soif", "Eau", Color(0.36, 0.66, 1.0)], ["joie", "Bonheur", Color(0.98, 0.48, 0.58)]]
	if a.petit():
		l += [["age", "Grandit", Style.VERT], ["attache", "Attaché à toi", Style.AMBRE]]
	elif a.sexe == "f" and a.espece != "raptor":
		l.append(["lait", "Lait", Color(0.95, 0.94, 0.88)] if a.espece == "vache" else ["oeuf", "Prochain œuf", Color(0.95, 0.80, 0.62)])
	for q: Array in l:
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 12)
		_droite.add_child(rangee)
		var t := Style.texte(q[1], 19)
		t.custom_minimum_size.x = 150
		rangee.add_child(t)
		var j := barre(0.0, 1.0, 12, q[2])
		j.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		j.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rangee.add_child(j)
		_jauges[q[0]] = j

	var dons := HBoxContainer.new()
	dons.add_theme_constant_override("separation", 20)
	_droite.add_child(dons)
	for d: Array in [["prod", "Lignée" if a.espece == "raptor" else "Lait" if a.espece == "vache" and a.sexe == "f" else "Ponte" if a.sexe == "f" else "Lignée"], ["force", "Morsure" if a.espece == "raptor" else "Vigueur"], ["vite", "Vitesse"]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		dons.add_child(v)
		v.add_child(Style.texte(d[1], 17, Style.GRIS))
		var etoiles := HBoxContainer.new()
		etoiles.add_theme_constant_override("separation", 1)
		v.add_child(etoiles)
		for i in 5:
			var e := Style.image(load("res://interface/signes/etoile.svg"), 20)
			e.modulate = Style.AMBRE if i < Especes.etoiles(a.genes[d[0]]) else Color(1, 1, 1, 0.16)
			etoiles.add_child(e)
	_mots = Style.texte(" ", 18, Style.GRIS)
	_mots.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mots.custom_minimum_size.x = 540
	_droite.add_child(_mots)

	var quoi := b.a_a_manger(a)
	var soins := HBoxContainer.new()
	soins.add_theme_constant_override("separation", 10)
	_droite.add_child(soins)
	var nourrir := Style.bouton("Donner : %s  (%d)" % [Objets.nom(quoi).to_lower(), partie.inventaire.combien_de(quoi)] if quoi != "" else "Rien à lui donner", func() -> void:
		b.nourris(a, quoi)
		_refaire = true, 20)
	nourrir.disabled = quoi == "" or a.faim > 97.0
	soins.add_child(nourrir)
	soins.add_child(Style.bouton("Caresser", func() -> void: b.caresse(a), 20))
	if a.espece == "raptor" and not a.petit():
		if a.selle != "":
			if a.bete != null and partie.joueur.monture == null:
				soins.add_child(Style.bouton("Monter", func() -> void: b.monte_sur(a.bete as Predateur), 20))
			if partie.joueur.monture == null:
				soins.add_child(Style.bouton("Enlever la selle", func() -> void:
					b.enleve_la_selle(a)
					_refaire = true, 20))
		for s: String in ["selle_acier", "selle"]:
			if a.selle != s and partie.inventaire.combien_de(s) > 0:
				soins.add_child(Style.bouton("Seller" if s == "selle" else "Selle d'acier", func() -> void:
					b.selle(a, s)
					_refaire = true, 20))

	_droite.add_child(Style.texte("Lui dire de", 19, Style.GRIS))
	var ordres := HBoxContainer.new()
	ordres.add_theme_constant_override("separation", 10)
	_droite.add_child(ordres)
	for o: Array in [["suis", "Me suivre"], ["reste", "Rester ici"], ["libre", "Se promener"]]:
		var bouton := Style.bouton(o[1], func() -> void:
			b.ordonne(a, o[0])
			Sons.joue_ici(self, "clic")
			if o[0] == "suis":
				ferme()
			else:
				_refaire = true, 20)
		bouton.modulate = Color(1.0, 0.86, 0.60) if a.ordre == o[0] else Color(1, 1, 1, 0.75)
		ordres.add_child(bouton)

	var reste := HBoxContainer.new()
	reste.add_theme_constant_override("separation", 10)
	_droite.add_child(reste)
	if not a.petit():
		reste.add_child(Style.bouton("Petits : %s" % ("oui" if a.peut_reproduire else "non"), func() -> void:
			a.peut_reproduire = not a.peut_reproduire
			_refaire = true, 19))
	var caisses := partie.inventaire.combien_de("caisse_vide")
	var caisse := Style.bouton("Mettre en caisse  (%d)" % caisses, func() -> void:
		if b.met_en_caisse(a):
			ferme(), 19)
	caisse.disabled = caisses < 1
	caisse.tooltip_text = "Il faut une caisse de transport (sac, Fabriquer)"
	reste.add_child(caisse)
	var abattre := Style.bouton("Sûr ?" if _certain else "Abattre", func() -> void:
		if not _certain:
			_certain = true
			_refaire = true
			return
		b.meurt(a)
		ferme(), 19)
	abattre.modulate = Color(1.0, 0.55, 0.48) if _certain else Color(1, 1, 1, 0.55)
	reste.add_child(abattre)
	regle_la_fiche()


func regle_la_fiche() -> void:
	var a := animal
	if a == null or _jauges.is_empty():
		return
	for q: String in _jauges:
		if is_instance_valid(_jauges[q]):
			_jauges[q].value = a.vie / a.vie_max() if q == "vie" else a.get(q) / 100.0 if q in ["faim", "soif"] else a.get(q)
	var l: Array[String] = [a.humeur() + ("  ·  " + a.plainte() if a.plainte() != "" else "")]
	if a.enclos != null:
		l.append("Enclos de %d m²  ·  %d bête%s%s" % [roundi(a.enclos.aire()), a.enclos.betes.size(), "s" if a.enclos.betes.size() > 1 else "", "  ·  trop serré : agrandis-le" if a.enclos.serre else ""])
	elif a.ordre != "suis":
		l.append("Pas d'enclos fermé autour : des barrières et un portillon en font un")
	var p := partie.betes.pourquoi_pas(a)
	if p != "":
		l.append(p)
	if a.petit():
		l.append("Caresse-%s toutes les 2 ou 3 minutes : plus tard, %s donnera 25 %% de plus" % ["la" if a.sexe == "f" else "le", "elle" if a.sexe == "f" else "il"])
	_mots.text = "\n".join(l)


## Un feu, un four, un établi, une forge...
func page_d_un_atelier(quoi: String) -> void:
	_droite.add_child(Style.texte(Pieces.nom(quoi), 30))
	if piece.foyer != null:
		_barre_feu = Style.texte(" ", 20, Style.AMBRE)
		_droite.add_child(_barre_feu)
		var b := Style.bouton("Ajouter une planche  (+%d s)" % int(Foyer.PAR_PLANCHE), func() -> void:
			if partie.inventaire.retire("planche", 1):
				piece.foyer.bois += Foyer.PAR_PLANCHE)
		b.disabled = partie.inventaire.combien_de("planche") < 1
		_droite.add_child(b)
	else:
		_droite.add_child(Style.texte(Pieces.FICHES[quoi].aide, 18, Style.GRIS))
	var liste := liste_des_recettes(Recettes.de(Recettes.atelier(quoi)), 480.0 if piece.foyer != null else 540.0)
	if quoi in ["etabli", "forge"]:
		reparations(liste)


## Les outils abîmés de notre sac : les remettre à neuf coûte bien moins cher que d'en refaire.
func reparations(liste: VBoxContainer) -> void:
	var place := 0
	for c in partie.inventaire.sac.cases:
		if c == null or not Objets.fiche(c.quoi).has("usure") or Recettes.pour(c.quoi).is_empty() or c.quoi == "flambeau":
			continue
		var plein := int(Objets.fiche(c.quoi).usure * Objets.QUALITES[c.get("q", 0)][1])
		var part := clampf(float(c.etat) / plein, 0.0, 1.0)
		if part > 0.97:
			continue
		var cout := {}
		for m: String in Recettes.pour(c.quoi).cout:
			cout[m] = maxi(roundi(Recettes.pour(c.quoi).cout[m] * (1.0 - part) * 0.5), 1)
		var rangee := ligne_de(liste, c.quoi, "Réparer : %s   %d %%" % [Objets.nom(c.quoi), roundi(part * 100.0)], cout)
		liste.move_child(rangee.get_parent(), place)
		place += 1
		var b := Style.bouton("Réparer", func() -> void:
			if partie.inventaire.paie(cout):
				c.etat = plein
				partie.inventaire.sac.change.emit()
				Sons.joue_ici(self, "fabrique_metal" if Objets.matiere(c.quoi) == "metal" else "fabrique_bois")
				_refaire = true, 20)
		b.disabled = not partie.inventaire.a_tout(cout)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rangee.add_child(b)


## Tout ce qui se fabrique, rayon par rayon. Ce qui se fait ailleurs est là aussi, avec l'atelier qu'il faut.
func page_fabriquer() -> void:
	var rayons := HFlowContainer.new()
	rayons.add_theme_constant_override("h_separation", 4)
	rayons.add_theme_constant_override("v_separation", 6)
	rayons.custom_minimum_size.x = 590
	_droite.add_child(rayons)
	for f: Array in Recettes.RAYONS:
		var b := Style.bouton(f[0], func() -> void:
			_rayon = f[1]
			_defile = null
			_hauteur = 0
			_refaire = true
			Sons.joue_ici(self, "clic"), 15)
		b.modulate = Color.WHITE if _rayon == f[1] else Color(1, 1, 1, 0.50)
		rayons.add_child(b)
	liste_des_recettes(Recettes.de("main") if _rayon == "" else Recettes.LISTE.filter(func(r: Dictionary) -> bool: return Recettes.rayon(r.quoi) == _rayon), 560.0)


func ouvre_la_page(nom: String) -> void:
	_page = nom
	_defile = null
	_hauteur = 0
	_refaire = true
	Sons.joue_ici(self, "clic")


## Une liste qu'on fait défiler ; elle garde sa place quand la page est refaite.
func defile(haut := 600.0) -> VBoxContainer:
	if is_instance_valid(_defile):
		_hauteur = _defile.scroll_vertical
	_defile = ScrollContainer.new()
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defile.custom_minimum_size = Vector2(590, haut)
	_droite.add_child(_defile)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defile.add_child(v)
	remets_la_hauteur(_defile, _hauteur)
	return v


func remets_la_hauteur(d: ScrollContainer, ou: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(d):
		d.scroll_vertical = ou


func page_toi() -> void:
	var g := partie.progres
	var tete := HBoxContainer.new()
	_droite.add_child(tete)
	var n := Style.texte("Niveau %d" % g.niveau, 30, Style.AMBRE)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(n)
	tete.add_child(Style.texte("%d point%s à dépenser" % [g.points, "s" if g.points > 1 else ""] if g.points > 0 else "Un point à chaque niveau", 21, Style.VERT if g.points > 0 else Style.GRIS))
	_droite.add_child(barre(g.xp, Progres.palier(g.niveau), 9, Style.AMBRE))
	_droite.add_child(Style.texte("%d sur %d d'expérience" % [int(g.xp), int(Progres.palier(g.niveau))], 18, Style.GRIS))
	ce_qu_on_porte()
	var liste := defile(494.0)
	liste.add_theme_constant_override("separation", 5)
	for d: String in Progres.DONS:
		var fiche: Array = Progres.DONS[d]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Style.boite(Style.CASE, 12, 3))
		liste.add_child(p)
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 14)
		p.add_child(rangee)
		var signe := Style.image(load("res://interface/signes/%s.svg" % fiche[3]), 34)
		signe.modulate = Style.AMBRE if g.dons[d] > 0 else Style.GRIS
		rangee.add_child(signe)
		var colonne := VBoxContainer.new()
		colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		colonne.add_theme_constant_override("separation", -4)
		rangee.add_child(colonne)
		colonne.add_child(Style.texte(fiche[0], 21))
		colonne.add_child(Style.texte(fiche[1], 16, Style.GRIS))
		var v := Style.texte(g.valeur(d), 25, Style.BLANC if g.dons[d] == 0 else Style.VERT)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rangee.add_child(v)
		var b := Style.bouton(" + ", ameliore.bind(d), 24)
		b.disabled = g.points <= 0 or g.dons[d] >= fiche[2]
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rangee.add_child(b)


## Les six endroits où mettre un habit. Un clic l'enlève.
func ce_qu_on_porte() -> void:
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 8)
	_droite.add_child(rangee)
	var i := partie.inventaire
	for ou: String in Objets.ENDROITS:
		var quoi: String = i.habits.get(ou, "")
		var b := Style.bouton(Objets.ENDROITS[ou] if quoi == "" else "", i.enleve.bind(ou), 16)
		b.custom_minimum_size = Vector2(93, 80)
		b.disabled = quoi == ""
		if quoi != "":
			b.icon = Objets.image(quoi)
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.mouse_entered.connect(func() -> void:
			_aide_nom.text = Objets.nom(quoi) if quoi != "" else Objets.ENDROITS[ou]
			_aide.text = Objets.HABITS[quoi][2] + "  Clic : enlever." if quoi != "" else "Rien ici. Les habits et le cuir se cousent au rouet, les armures se forgent ; clic droit dessus dans ton sac pour les mettre.")
		rangee.add_child(b)


# ---------------------------------------------------------------- les schémas
## Une rangée de tuiles par niveau. On clique sur une tuile pour lire sa fiche, en bas, et l'apprendre.
func page_schemas() -> void:
	var g := partie.progres
	_droite.add_child(Style.texte("%d point%s de schéma" % [g.savoir, "s" if g.savoir > 1 else ""], 23, Style.VERT if g.savoir > 0 else Style.GRIS))
	var liste := defile(498.0)
	liste.add_theme_constant_override("separation", 6)
	_tuiles.clear()
	var par_niveau := {}
	for s: Dictionary in Schemas.LISTE:
		if not par_niveau.has(s.niveau):
			par_niveau[s.niveau] = []
		par_niveau[s.niveau].append(s)
	for n: int in par_niveau:
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 7)
		liste.add_child(rangee)
		var repere := Style.texte("Niv. %d" % n, 18, Style.AMBRE if g.niveau >= n else Style.GRIS)
		repere.custom_minimum_size.x = 58
		rangee.add_child(repere)
		var tuiles := HFlowContainer.new()
		tuiles.add_theme_constant_override("h_separation", 7)
		tuiles.add_theme_constant_override("v_separation", 7)
		tuiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rangee.add_child(tuiles)
		for s: Dictionary in par_niveau[n]:
			var t := TuileDeSchema.new()
			t.fenetre = self
			t.cle = s.cle
			_tuiles[s.cle] = t
			tuiles.add_child(t)
	_fiche = VBoxContainer.new()
	_fiche.add_theme_constant_override("separation", 4)
	_fiche.custom_minimum_size.y = 128
	_droite.add_child(_fiche)
	if _schema == "":
		for s: Dictionary in Schemas.LISTE:
			if g.refus(s.cle) == "":
				_schema = s.cle
				break
		if _schema != "":
			montre_la_tuile(_schema)
	montre_la_fiche()


## Fait défiler la liste jusqu'à ce schéma.
func montre_la_tuile(cle: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_defile) and _tuiles.has(cle) and is_instance_valid(_tuiles[cle]):
		_tuiles[cle].montre()
		_defile.ensure_control_visible(_tuiles[cle])


func choisit_le_schema(cle: String) -> void:
	var avant := _schema
	_schema = cle
	for c: String in [avant, cle]:
		if _tuiles.has(c):
			_tuiles[c].montre()
	Sons.joue_ici(self, "clic")
	montre_la_fiche()


func montre_la_fiche() -> void:
	for n in _fiche.get_children():
		n.queue_free()
	if _schema == "":
		_fiche.add_child(Style.texte("Clique sur un schéma pour voir ce qu'il débloque.", 18, Style.GRIS))
		return
	var g := partie.progres
	var s := Schemas.fiche(_schema)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 14)
	_fiche.add_child(rangee)
	var nom := Style.texte(s.nom, 25)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rangee.add_child(nom)
	var refus := g.refus(_schema)
	if g.connus.has(_schema):
		rangee.add_child(Style.texte("Appris", 21, Style.VERT))
	else:
		var b := Style.bouton("Apprendre  (%d points)" % s.points if refus == "" or refus.begins_with("Il manque") else refus, apprends, 20)
		b.disabled = refus != ""
		rangee.add_child(b)
	var donne: Array = s.donne.map(func(q: String) -> String: return Pieces.nom(q) if Pieces.FICHES.has(q) else Objets.nom(q))
	var premier: String = s.donne[0]
	var ligne := Style.texte(("Donne : " + ", ".join(donne) + ".  " if donne.size() > 1 else "") + (Pieces.FICHES[premier].aide if Pieces.FICHES.has(premier) else Objets.aide(premier)), 17, Style.GRIS)
	ligne.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ligne.custom_minimum_size.x = 580
	_fiche.add_child(ligne)
	var cout := HBoxContainer.new()
	cout.add_theme_constant_override("separation", 5)
	_fiche.add_child(cout)
	Tableau.montre_un_cout(cout, Pieces.FICHES[premier].cout if Pieces.FICHES.has(premier) else Recettes.pour(premier).get("cout", {}), partie.inventaire, 24, 17)
	if g.connus.has(_schema):
		cout.add_child(bouton_epingle(premier))


func apprends() -> void:
	if partie.progres.apprends(_schema):
		Sons.joue_ici(self, "ecrit")
		_refaire = true


## La punaise : le prix reste affiché à l'écran pendant qu'on cherche les matériaux.
func bouton_epingle(quoi: String) -> Button:
	var mis := partie.inventaire.epingle == quoi
	var b := Style.bouton("", func() -> void:
		partie.inventaire.epingle = "" if mis else quoi
		_refaire = true
		Sons.joue_ici(self, "clic"), 18)
	b.icon = load("res://interface/signes/epingle.svg")
	b.expand_icon = true
	b.custom_minimum_size = Vector2(44, 40)
	for etat: String in ["normal", "hover", "pressed"]:
		var boite := Style.boite(Color(1, 1, 1, 0.05 if etat == "normal" else 0.14), 10, 7)
		b.add_theme_stylebox_override(etat, boite)
	b.modulate = Color(0.55, 0.80, 1.0) if mis else Color(1, 1, 1, 0.55)
	b.tooltip_text = "Garder le prix affiché à l'écran"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func ameliore(don: String) -> void:
	if partie.progres.depense(don):
		Sons.joue_ici(self, "ecrit")


func barre(valeur: float, maxi_: float, haut: float, couleur: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.step = 0.0
	b.max_value = maxi_
	b.value = valeur
	b.custom_minimum_size.y = haut
	b.add_theme_stylebox_override("background", Style.boite(Color(1, 1, 1, 0.07), 3))
	b.add_theme_stylebox_override("fill", Style.boite(couleur, 3))
	return b


func page_defis() -> void:
	var g := partie.progres
	var liste := defile(690.0)
	for d: Array in Progres.DEFIS:
		var fini: int = g.compte.get("defi_" + d[0], 0)
		var but: int = d[3][mini(fini, 2)]
		var fait: int = mini(int(g.compte.get(d[0], 0)), but)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Style.boite(Style.CASE, 12, 11))
		liste.add_child(p)
		var colonne := VBoxContainer.new()
		colonne.add_theme_constant_override("separation", 3)
		p.add_child(colonne)
		var tete := HBoxContainer.new()
		colonne.add_child(tete)
		var nom := Style.texte("%s %s" % [d[1], ["I", "II", "III"][mini(fini, 2)]], 22, Style.VERT if fini >= 3 else Style.BLANC)
		nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tete.add_child(nom)
		tete.add_child(Style.texte("Réussi" if fini >= 3 else "+%d" % int(Progres.PRIX[fini]), 19, Style.VERT if fini >= 3 else Style.AMBRE))
		colonne.add_child(Style.texte("%s   ·   %d / %d" % [d[2] % but, fait, but], 18, Style.GRIS))
		colonne.add_child(barre(fait, but, 5, Style.VERT if fini >= 3 else Style.AMBRE))


## Une rangée : l'image, le nom, le prix. Rend la boîte où ajouter ses boutons.
func ligne_de(liste: VBoxContainer, quoi: String, nom: String, cout: Dictionary) -> HBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.CASE, 12, 10))
	liste.add_child(p)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 9)
	p.add_child(rangee)
	rangee.add_child(Style.image(Objets.image(quoi), 62))
	var colonne := VBoxContainer.new()
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_theme_constant_override("separation", 2)
	rangee.add_child(colonne)
	colonne.add_child(Style.texte(nom, 22))
	var prix := HBoxContainer.new()
	prix.add_theme_constant_override("separation", 5)
	colonne.add_child(prix)
	Tableau.montre_un_cout(prix, cout, partie.inventaire, 25, 17)
	p.mouse_entered.connect(func() -> void:
		_aide_nom.text = Objets.nom(quoi)
		_aide.text = Objets.aide(quoi))
	return rangee


## Ce qu'on sait faire d'abord, puis ce qu'on peut apprendre ; on l'apprend ici même.
func liste_des_recettes(recettes: Array, haut: float) -> VBoxContainer:
	var g := partie.progres
	var ici := Recettes.atelier(piece.quoi) if piece else "main"
	var liste := defile(haut)
	var rang := func(r: Dictionary) -> int:
		var su := g.connait(r.quoi)
		return (0 if su and r.ou == ici else 1000 if su else 2000 if g.refus(Schemas.pour(r.quoi)) == "" else 3000) + Recettes.LISTE.find(r)
	recettes = recettes.duplicate()
	recettes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rang.call(a) < rang.call(b))
	for r: Dictionary in recettes:
		var ferme := not g.connait(r.quoi)
		var rangee := ligne_de(liste, r.quoi, Objets.nom(r.quoi) + ("  ×%d" % r.combien if r.get("combien", 1) > 1 else ""), r.cout)
		if ferme:
			var cle := Schemas.pour(r.quoi)
			var refus := g.refus(cle)
			for i in 2:
				(rangee.get_child(i) as CanvasItem).modulate = Color(1, 1, 1, 0.45 if refus != "" else 0.75)
			var s := Style.bouton("Apprendre  (%d pts)" % Schemas.fiche(cle).points if refus == "" else refus.replace("Apprends d'abord", "D'abord"), func() -> void:
				if refus == "" and partie.progres.apprends(cle):
					Sons.joue_ici(self, "ecrit")
				else:
					va_au_schema(cle), 18)
			s.modulate.a = 1.0 if refus == "" else 0.5
			s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rangee.add_child(s)
			continue
		var fois := partie.inventaire.combien_de_fois(r.cout)
		if r.ou != ici:
			var ou := Style.texte(Recettes.ATELIERS[r.ou][0], 18, Style.GRIS)
			ou.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rangee.add_child(ou)
			rangee.add_child(bouton_epingle(r.quoi))
			continue
		rangee.add_child(bouton_epingle(r.quoi))
		if not Objets.genre(r.quoi) in [Objets.Genre.OUTIL, Objets.Genre.HABIT]:
			var cinq := Style.bouton("×5", fabrique.bind(r, 5), 20)
			cinq.disabled = fois < 2
			cinq.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rangee.add_child(cinq)
		var b := Style.bouton(Recettes.ATELIERS[ici][1], fabrique.bind(r), 20)
		b.disabled = fois < 1
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rangee.add_child(b)
	return liste


func va_au_schema(cle: String) -> void:
	piece = null
	_schema = cle
	ouvre_la_page("schemas")
	await get_tree().process_frame
	montre_la_tuile(cle)


func fabrique(r: Dictionary, fois := 1) -> void:
	if r.ou in Recettes.A_FEU and not piece.foyer.brule():
		dis("Le feu est éteint : ajoute une planche.")
		return
	var n := 0
	while n < fois and partie.inventaire.fabrique(r):
		n += 1
		partie.a_fait("fabriquer_" + r.quoi)
	if n > 0:
		Sons.joue_ici(self, Recettes.bruit(r))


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
		Sons.joue(self, "cueille", piece.global_position, -3.0, 0.9)
		partie.a_fait("semer")
		if piece.culture.eau <= 0.0:
			partie.tableau.dit("La terre est sèche : arrose-la avec un seau.")
		ferme()


# ---------------------------------------------------------------- les cases
func explique(c: Case) -> void:
	var o = c.contenu()
	if o == null:
		return
	var kilos: float = Objets.poids(o.quoi) * o.combien
	_aide_nom.text = Objets.nom_entier(o) + "    %s kg" % String.num(kilos, 2 if kilos < 1.0 else 1).trim_suffix(".0")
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
	Sons.joue_ici(self, "clic")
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


## Un schéma dans la grille : gris s'il est encore trop haut, ambre s'il est à portée, vert quand il est appris.
class TuileDeSchema extends Panel:
	var fenetre: Fenetre
	var cle := ""

	func _ready() -> void:
		custom_minimum_size = Vector2(164, 66)
		var i := Style.image(Schemas.image(cle), 54)
		i.position = Vector2(4, 6)
		i.size = Vector2(54, 54)
		add_child(i)
		var l := Style.texte("", 15, Style.AMBRE)
		l.position = Vector2(62, 43)
		add_child(l)
		var n := Style.texte(Schemas.fiche(cle).nom, 15)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.add_theme_constant_override("line_spacing", -5)
		n.position = Vector2(62, 4)
		add_child(n)
		n.size = Vector2(98, 38)
		montre()

	func montre() -> void:
		var g := fenetre.partie.progres
		var su: bool = g.connus.has(cle)
		var refus := g.refus(cle)
		var choisi: bool = fenetre._schema == cle
		add_theme_stylebox_override("panel", Style.bordee(Color(0.62, 0.90, 0.48, 0.16) if su else Style.CASE_VIVE if refus == "" else Style.CASE,
			Color.WHITE if choisi else Color(0.62, 0.90, 0.48, 0.55) if su else Style.AMBRE if refus == "" else Color(1, 1, 1, 0.0), 10, 2))
		(get_child(0) as CanvasItem).modulate = Color.WHITE if su or refus == "" else Color(0.55, 0.56, 0.60, 0.65)
		(get_child(1) as Label).text = "" if su else "%d points" % Schemas.fiche(cle).points
		(get_child(2) as Label).modulate.a = 1.0 if su or refus == "" else 0.55
		(get_child(1) as Label).add_theme_color_override("font_color", Style.AMBRE if refus == "" else Style.GRIS)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var encore: bool = fenetre._schema == cle and e.double_click
			fenetre.choisit_le_schema(cle)
			if encore:
				fenetre.apprends()
