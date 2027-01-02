class_name EcranDeMort
extends CanvasLayer
## « Tu es mort » : pourquoi, où est resté le sac, et un bouton pour revenir.

const CAUSES := {"noyade": "Tu t'es noyé.", "explosion": "Trop près du baril.", "taureau": "Le taureau t'a encorné.", "raptor": "Les raptors t'ont eu.", "faim": "Tu es mort de faim.", "soif": "Tu es mort de soif.", "chute": "Tu es tombé de trop haut.", "lave": "La lave t'a eu."}

var partie: Partie

var _fond: ColorRect
var _cause: Label
var _ligne: Label


func _ready() -> void:
	layer = 9
	_fond = ColorRect.new()
	_fond.color = Color(0.05, 0.01, 0.01, 0.0)
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.visible = false
	add_child(_fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.add_child(centre)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	centre.add_child(v)
	_cause = Style.texte("", 44)
	v.add_child(_cause)
	var ligne := Style.texte("Ton sac est resté là où tu es tombé.", 24, Style.GRIS)
	v.add_child(ligne)
	_ligne = ligne
	var b := Style.bouton("Revenir", revient, 28)
	b.custom_minimum_size = Vector2(320, 68)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	for l: Label in [_cause, ligne]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func montre(cause: String, totem := false) -> void:
	_ligne.text = "Ton totem te ramène, avec ton sac." if totem else "Ton sac est resté là où tu es tombé."
	_cause.text = CAUSES.get(cause, "Tu es mort.")
	_fond.visible = true
	_fond.mouse_filter = Control.MOUSE_FILTER_STOP
	_fond.modulate.a = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var t := create_tween().set_parallel()
	t.tween_property(_fond, "modulate:a", 1.0, 0.9)
	t.tween_property(_fond, "color:a", 0.88, 0.9)


func revient() -> void:
	partie.revient()
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE        # l'écran s'efface doucement, mais on peut déjà bouger
	var t := create_tween()
	t.tween_property(_fond, "modulate:a", 0.0, 0.7)
	t.tween_callback(func() -> void: _fond.visible = false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
