class_name Avis
extends CanvasLayer
## Le petit avis en bas à droite quand on ramasse quelque chose : image, « +2 », total.
## Les gains rapprochés s'additionnent sur la même ligne. L'avis s'efface tout seul.

const VISIBLE := 2.6                    # secondes
const FONDU := 0.5

var ligne: PanelContainer
var image: TextureRect
var gain: Label
var nom: Label
var total: Label

var _gain := 0
var _depuis := 99.0
var _bond := 0.0


func _ready() -> void:
	layer = 5
	dessine()
	ligne.modulate.a = 0.0


func montre(quoi: String, de_plus: int, en_tout: int) -> void:
	if de_plus <= 0:
		return
	_gain = de_plus if _depuis > VISIBLE else _gain + de_plus
	_depuis = 0.0
	_bond = 1.0
	image.texture = load("res://interface/objets/%s.png" % quoi)
	gain.text = "+%d" % _gain
	nom.text = Inventaire.NOMS.get(quoi, quoi)
	total.text = "%d en tout" % en_tout
	Sons.joue_ici(self, "planche_%d" % randi_range(1, 3), -8.0, randf_range(0.95, 1.08))


func _process(delta: float) -> void:
	_depuis += delta
	_bond = maxf(_bond - delta * 5.0, 0.0)
	var a := smoothstep(0.0, 0.12, _depuis) if _gain == 0 else 1.0
	ligne.modulate.a = a * (1.0 - smoothstep(VISIBLE, VISIBLE + FONDU, _depuis))
	gain.scale = Vector2.ONE * (1.0 + 0.22 * _bond * _bond)
	gain.pivot_offset = gain.size / 2.0


func dessine() -> void:
	ligne = PanelContainer.new()
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.03, 0.035, 0.04, 0.55)
	fond.set_corner_radius_all(18)
	fond.content_margin_left = 16
	fond.content_margin_right = 28
	fond.content_margin_top = 10
	fond.content_margin_bottom = 10
	ligne.add_theme_stylebox_override("panel", fond)
	ligne.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ligne.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ligne.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ligne.offset_right = -44
	ligne.offset_bottom = -44
	ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ligne)

	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 16)
	ligne.add_child(rangee)

	image = TextureRect.new()
	image.custom_minimum_size = Vector2(84, 84)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rangee.add_child(image)

	gain = texte(46, Color(1.0, 0.80, 0.42))
	gain.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rangee.add_child(gain)

	var colonne := VBoxContainer.new()
	colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_theme_constant_override("separation", 0)
	rangee.add_child(colonne)
	nom = texte(26, Color(0.97, 0.97, 0.95))
	colonne.add_child(nom)
	total = texte(21, Color(0.97, 0.97, 0.95, 0.66))
	colonne.add_child(total)


func texte(taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l
