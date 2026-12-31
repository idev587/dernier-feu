class_name Style
## L'allure de toutes les fenêtres du jeu : fond sombre transparent, coins ronds, touches de couleur ambre.

const FOND := Color(0.030, 0.035, 0.040, 0.62)
const FENETRE := Color(0.045, 0.050, 0.055, 0.93)
const CASE := Color(1, 1, 1, 0.055)
const CASE_VIVE := Color(1, 1, 1, 0.13)
const AMBRE := Color(1.0, 0.80, 0.42)
const BLANC := Color(0.96, 0.96, 0.94)
const GRIS := Color(0.96, 0.96, 0.94, 0.58)
const ROUGE := Color(1.0, 0.42, 0.34)
const VERT := Color(0.62, 0.90, 0.48)


static func boite(couleur: Color, coins := 12, marge := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(coins)
	s.set_content_margin_all(marge)
	return s


static func bordee(couleur: Color, trait_: Color, coins := 12, epais := 2) -> StyleBoxFlat:
	var s := boite(couleur, coins)
	s.border_color = trait_
	s.set_border_width_all(epais)
	return s


static func texte(contenu: String, taille := 22, couleur := BLANC) -> Label:
	var l := Label.new()
	l.text = contenu
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Le même texte, lisible par-dessus le paysage.
static func ombre(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 6)
	return l


static func image(t: Texture2D, cote: float) -> TextureRect:
	var i := TextureRect.new()
	i.texture = t
	i.custom_minimum_size = Vector2.ONE * cote
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


static func bouton(contenu: String, action: Callable, taille := 21) -> Button:
	var b := Button.new()
	b.text = contenu
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", taille)
	b.add_theme_color_override("font_color", BLANC)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.30))
	for etat: Array in [["normal", Color(1.0, 0.80, 0.42, 0.20)], ["hover", Color(1.0, 0.80, 0.42, 0.38)], ["pressed", Color(1.0, 0.80, 0.42, 0.52)], ["disabled", Color(1, 1, 1, 0.05)]]:
		var s := boite(etat[1], 10)
		s.content_margin_left = 16
		s.content_margin_right = 16
		s.content_margin_top = 8
		s.content_margin_bottom = 8
		b.add_theme_stylebox_override(etat[0], s)
	b.pressed.connect(action)
	return b


## Le dessin d'une touche du clavier.
static func touche(nom: String, taille := 20) -> PanelContainer:
	var p := PanelContainer.new()
	var s := bordee(Color(0.05, 0.05, 0.06, 0.75), Color(1, 1, 1, 0.75), 7, 2)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 1
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := texte(nom, taille)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p
