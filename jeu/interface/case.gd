class_name Case
extends Panel
## Une case de sac à l'écran : l'image, le nombre, l'usure. On glisse son contenu vers une autre case.
## Clic droit : utiliser. Maj + clic : envoyer de l'autre côté.

signal utilise(case: Case)
signal envoie(case: Case)
signal survole(case: Case)

var sac: Sac
var numero := 0
var cote := 76.0
var fixe := false                       # dans la barre du bas, on ne touche à rien

var _image: TextureRect
var _nombre: Label
var _usure: ColorRect
var _repere: Label
var _style: StyleBoxFlat


func _init(sac_: Sac, numero_: int, cote_ := 76.0, repere := "") -> void:
	sac = sac_
	numero = numero_
	cote = cote_
	custom_minimum_size = Vector2.ONE * cote
	_style = Style.bordee(Style.CASE, Color(1, 1, 1, 0.0), 10, 2)
	add_theme_stylebox_override("panel", _style)

	_image = Style.image(null, cote - 14)
	_image.position = Vector2(7, 7)
	_image.size = Vector2.ONE * (cote - 14)
	add_child(_image)

	_nombre = Style.ombre(Style.texte("", int(cote * 0.25)))
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_nombre.size = Vector2(cote - 9, cote * 0.34)
	_nombre.position = Vector2(2, cote * 0.64)
	add_child(_nombre)

	_usure = ColorRect.new()
	_usure.position = Vector2(9, cote - 9)
	_usure.size = Vector2(cote - 18, 4)
	_usure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_usure)

	if repere != "":
		_repere = Style.texte(repere, 15, Style.GRIS)
		_repere.position = Vector2(8, 3)
		add_child(_repere)
	mouse_entered.connect(func() -> void:
		_style.bg_color = Style.CASE_VIVE
		survole.emit(self))
	mouse_exited.connect(func() -> void: _style.bg_color = Style.CASE)


func contenu() -> Variant:
	return sac.cases[numero]


func montre(choisie := false) -> void:
	var c = contenu()
	var q: int = c.get("q", 0) if c != null else 0
	_style.border_color = Style.AMBRE if choisie else Color(Objets.QUALITES[q][2], 0.75) if q > 0 else Color(1, 1, 1, 0.0)
	_image.texture = Objets.image(c.quoi) if c != null else null
	_nombre.text = str(c.combien) if c != null and c.combien > 1 else ""
	_usure.visible = c != null and c.has("etat") and (Objets.fiche(c.quoi).has("usure") or Objets.fiche(c.quoi).has("eau"))
	if _usure.visible:
		var f := Objets.fiche(c.quoi)
		var part: float = float(c.etat) / (float(f.get("usure", f.get("eau", 1))) * (Objets.QUALITES[q][1] if f.has("usure") else 1.0))
		_usure.size.x = (cote - 18) * clampf(part, 0.0, 1.0)
		_usure.color = Color(0.36, 0.66, 1.0) if f.has("eau") else Color(0.55, 0.85, 0.40).lerp(Color(0.95, 0.35, 0.25), 1.0 - part)


func _gui_input(e: InputEvent) -> void:
	if fixe or not e is InputEventMouseButton or not e.pressed or contenu() == null:
		return
	if e.button_index == MOUSE_BUTTON_RIGHT:
		utilise.emit(self)
	elif e.button_index == MOUSE_BUTTON_LEFT and e.shift_pressed:
		envoie.emit(self)
		accept_event()


func _get_drag_data(_ou: Vector2) -> Variant:
	if fixe or contenu() == null or Input.is_key_pressed(KEY_SHIFT):
		return null
	var i := Style.image(Objets.image(contenu().quoi), cote - 6)
	i.size = Vector2.ONE * (cote - 6)
	i.position = -i.size / 2.0
	var porteur := Control.new()
	porteur.add_child(i)
	porteur.z_index = 50
	set_drag_preview(porteur)
	return self


func _can_drop_data(_ou: Vector2, d: Variant) -> bool:
	return not fixe and d is Case


func _drop_data(_ou: Vector2, d: Variant) -> void:
	d.sac.deplace(d.numero, sac, numero, Input.is_key_pressed(KEY_CTRL))
	Sons.joue_ici(self, "clic")
