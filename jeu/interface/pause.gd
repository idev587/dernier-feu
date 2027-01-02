class_name Pause
extends CanvasLayer
## Échap : le jeu s'arrête et la souris revient. Reprendre, recommencer, quitter, et la liste des touches.

const FOND := Color(0.02, 0.025, 0.03, 0.62)

const TOUCHES := [["B", "ton sac, la fabrication, les schémas et tes compétences"], ["G", "construire"], ["E", "ramasser, boire, utiliser"], ["F", "ouvrir ce que tu regardes, sinon manger"], ["1 à 9", "prendre un objet de la barre"], ["Molette", "changer d'objet"], ["Q", "ranger ce que tu tiens"], ["Clic", "frapper, tirer"], ["Clic droit", "viser, parer"], ["R", "changer de flèche, tourner une pièce"], ["C", "s'accroupir, glisser, plonger"], ["Espace", "sauter, grimper"], ["X", "garder enfoncé pour démonter"], ["T · Y", "la bête regardée : suis-moi · reste là"], ["J · U", "toutes tes bêtes : suivez-moi · restez là"], ["O", "dans le sac : jeter"], ["M", "la carte"], ["H", "garder enfoncé : toutes les touches"], ["P", "voler"]]

var fond: ColorRect
var partie: Partie

var _nouvelle: Button
var _menu: VBoxContainer
var _reglages: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	Touches.prepare()

	fond = ColorRect.new()
	fond.color = FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.visible = false
	add_child(fond)

	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.add_child(centre)

	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 14)
	centre.add_child(liste)
	_menu = liste
	_reglages = page_des_reglages()
	_reglages.visible = false
	centre.add_child(_reglages)
	liste.add_child(bouton("Reprendre", reprend))
	liste.add_child(bouton("Réglages", func() -> void: change_de_page(true)))
	_nouvelle = bouton("Nouvelle partie", recommence)
	liste.add_child(_nouvelle)
	liste.add_child(bouton("Quitter", quitte))

	var aide := GridContainer.new()
	aide.columns = 2
	aide.add_theme_constant_override("h_separation", 16)
	aide.add_theme_constant_override("v_separation", 9)
	for t: Array in TOUCHES:
		var touche := Style.touche(t[0], 18)
		touche.size_flags_horizontal = Control.SIZE_SHRINK_END
		aide.add_child(touche)
		aide.add_child(Style.texte(t[1], 20, Style.GRIS))
	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_top", 26)
	marge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	marge.add_child(aide)
	liste.add_child(marge)

	var version := Label.new()
	version.text = "Version %s" % ProjectSettings.get_setting("application/config/version")
	version.modulate = Color(1, 1, 1, 0.55)
	version.add_theme_font_size_override("font_size", 20)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fond.add_child(version)


# ---------------------------------------------------------------- les réglages
func page_des_reglages() -> VBoxContainer:
	Options.lis()
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 20)
	p.custom_minimum_size.x = 720
	p.add_child(Style.texte("Réglages", 34))
	curseur(p, "Vitesse de la souris", 0.2, 3.0, Options.souris, func(v: float) -> String:
		Options.souris = v
		return "%d %%" % roundi(v * 100.0))
	curseur(p, "Largeur de la vue", 60.0, 95.0, Options.champ, func(v: float) -> String:
		Options.champ = v
		return "%d°" % roundi(v))
	curseur(p, "Volume", 0.0, 1.0, Options.volume, func(v: float) -> String:
		Options.volume = v
		Options.applique()
		return "%d %%" % roundi(v * 100.0))
	curseur(p, "Bruits de la nature", 0.0, 2.0, Options.nature, func(v: float) -> String:
		Options.nature = v
		Options.applique()
		return "%d %%" % roundi(v * 100.0))
	choix(p, "Qualité de l'image", ["Automatique", "Très belle", "Belle", "Légère", "Très légère"], Options.qualite + 1, func(i: int) -> void:
		Options.qualite = i - 1
		var f := get_parent().get_node_or_null("Fluidite") as Fluidite
		if f:
			f.niveau = maxi(Options.qualite, 0)
			f.applique())
	choix(p, "Raptors", ["Ils attaquent", "Ils me laissent tranquille"], 0 if Options.dangers else 1, func(i: int) -> void: Options.dangers = i == 0)
	choix(p, "Secousses de la caméra", ["Oui", "Non"], 0 if Options.secousses else 1, func(i: int) -> void: Options.secousses = i == 0)
	choix(p, "Images par seconde", ["Cachées", "Affichées"], 1 if Options.compteur else 0, func(i: int) -> void: Options.compteur = i == 1)
	p.add_child(bouton("Retour", func() -> void: change_de_page(false)))
	var merci := Style.texte("Bruit des vagues : Luftrum (freesound.org, CC BY), retouché par Porrumentzio   ·   Titre : police Cinzel (OFL)", 15, Color(1, 1, 1, 0.38))
	merci.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(merci)
	return p


func change_de_page(oui: bool) -> void:
	_reglages.visible = oui
	_menu.visible = not oui
	if not oui:
		Options.garde()
		if _apres.is_valid():                 # ouverts depuis l'écran titre : on y retourne
			fond.visible = false
			layer = 10
			_apres.call()
			_apres = Callable()


var _apres := Callable()

## Seulement les réglages, par-dessus l'écran titre.
func reglages_seuls(apres: Callable) -> void:
	_apres = apres
	layer = 80
	fond.visible = true
	_reglages.visible = true
	_menu.visible = false


func curseur(ou: Container, nom: String, bas: float, haut: float, valeur: float, action: Callable) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 20)
	ou.add_child(r)
	var l := Style.texte(nom, 23)
	l.custom_minimum_size.x = 300
	r.add_child(l)
	var s := HSlider.new()
	s.min_value = bas
	s.max_value = haut
	s.step = (haut - bas) / 100.0
	s.value = valeur
	s.custom_minimum_size = Vector2(300, 34)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	s.add_theme_stylebox_override("slider", Style.boite(Color(1, 1, 1, 0.16), 4, 4))
	s.add_theme_stylebox_override("grabber_area", Style.boite(Style.AMBRE, 4, 4))
	s.add_theme_stylebox_override("grabber_area_highlight", Style.boite(Style.AMBRE, 4, 4))
	r.add_child(s)
	var n := Style.texte(action.call(valeur), 21, Style.GRIS)
	r.add_child(n)
	s.value_changed.connect(func(v: float) -> void: n.text = action.call(v))


func choix(ou: Container, nom: String, liste: Array, ici: int, action: Callable) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 20)
	ou.add_child(r)
	var l := Style.texte(nom, 23)
	l.custom_minimum_size.x = 300
	r.add_child(l)
	var ou_on_est := [ici]
	var b := Style.bouton(liste[ici], func() -> void: pass, 21)
	b.custom_minimum_size.x = 300
	b.pressed.connect(func() -> void:
		ou_on_est[0] = (ou_on_est[0] + 1) % liste.size()
		b.text = liste[ou_on_est[0]]
		action.call(ou_on_est[0]))
	r.add_child(b)


func bouton(texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(340, 72)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", Color(0.93, 0.94, 0.95))
	b.add_theme_stylebox_override("normal", boite(Color(1, 1, 1, 0.08)))
	b.add_theme_stylebox_override("hover", boite(Color(1, 1, 1, 0.20)))
	b.add_theme_stylebox_override("pressed", boite(Color(1, 1, 1, 0.30)))
	b.pressed.connect(action)
	return b


func boite(couleur: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(14)
	return s


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if fond.visible and _reglages.visible:
			change_de_page(false)
		elif Accueil.ouvert:
			pass
		elif fond.visible:
			reprend()
		elif partie and partie.fenetre.ouverte:         # Échap ferme d'abord ce qui est ouvert
			partie.fenetre.ferme()
		elif partie and partie.plan.ouvert:
			partie.plan.ferme()
		elif partie and partie.batir.ouvert:
			partie.batir.ouvre(false)
		else:
			arrete()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("plein_ecran"):
		var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _notification(quoi: int) -> void:
	# On sort du jeu (Alt+Tab, touche Windows) : pause automatique.
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT and fond != null and not fond.visible and not Accueil.ouvert:
		arrete()


func arrete() -> void:
	fond.visible = true
	change_de_page(false)
	_nouvelle.text = "Nouvelle partie"
	if partie:
		partie.enregistre()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func reprend() -> void:
	fond.visible = false
	get_tree().paused = false
	if partie == null or partie.vie.vivant and not partie.fenetre.ouverte and not partie.plan.ouvert:      # une fenêtre ouverte garde la souris
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Deux clics pour tout effacer : on ne perd pas sa maison par erreur.
func recommence() -> void:
	if _nouvelle.text == "Nouvelle partie":
		_nouvelle.text = "Tout effacer ?"
	else:
		partie.nouvelle_partie()


func quitte() -> void:
	if partie:
		partie.enregistre()
	get_tree().quit()
