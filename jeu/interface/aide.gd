class_name Aide
extends CanvasLayer
## H gardé enfoncé : toutes les touches, par-dessus le jeu qui continue.

var _fond: PanelContainer
var _force := 0.0


func _ready() -> void:
	layer = 6
	_fond = PanelContainer.new()
	_fond.add_theme_stylebox_override("panel", Style.boite(Color(0.03, 0.04, 0.05, 0.86), 10, 26))
	_fond.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_fond.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fond.grow_vertical = Control.GROW_DIRECTION_BOTH
	var grille := GridContainer.new()
	grille.columns = 4
	grille.add_theme_constant_override("h_separation", 18)
	grille.add_theme_constant_override("v_separation", 9)
	var moitie := ceili(Pause.TOUCHES.size() / 2.0)
	for i in moitie:
		for k in [i, i + moitie]:
			var t: Array = Pause.TOUCHES[k] if k < Pause.TOUCHES.size() else ["", ""]
			var touche := Style.texte(t[0], 21, Style.AMBRE)
			touche.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			touche.custom_minimum_size.x = 92
			grille.add_child(touche)
			var mot := Style.texte(t[1], 20)
			mot.custom_minimum_size.x = 430
			grille.add_child(mot)
	_fond.add_child(grille)
	_fond.visible = false
	add_child(_fond)
	Touches.laisse_passer(_fond)


func _process(delta: float) -> void:
	_force = move_toward(_force, 1.0 if Input.is_action_pressed("infos") and Touches.en_jeu() else 0.0, delta * 9.0)
	_fond.visible = _force > 0.01
	_fond.modulate.a = _force
