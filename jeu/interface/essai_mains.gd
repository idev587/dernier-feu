class_name EssaiMains
extends CanvasLayer
## PROVISOIRE : la touche H fait défiler trois placements de mains, pour choisir en jouant.
## Une fois le choix fait, supprimer ce fichier, la touche « change_mains » et la ligne dans monde.gd.

const NOMS := ["Main droite seule", "Deux mains", "Mains baissées"]

var choix := 0
var texte := Label.new()
var reste := 0.0


func _ready() -> void:
	texte.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	texte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	texte.position.y -= 70
	texte.add_theme_font_size_override("font_size", 26)
	texte.add_theme_constant_override("outline_size", 8)
	texte.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	texte.modulate.a = 0.0
	add_child(texte)


func _process(delta: float) -> void:
	reste -= delta
	texte.modulate.a = clampf(reste, 0.0, 1.0)


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_action_pressed("change_mains"):
		return
	choix = (choix + 1) % 3
	var bras: Bras = get_parent().get_node("Personnage/Vue/Camera/Bras")
	match choix:
		0: bras.change_tenue(Tenues.mains_vides())
		1: bras.change_tenue(Tenues.deux_mains())
		2: bras.change_tenue(Tenues.mains_baissees())
	texte.text = "%d / 3   %s" % [choix + 1, NOMS[choix]]
	reste = 3.0
