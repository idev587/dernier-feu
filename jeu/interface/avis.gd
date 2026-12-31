class_name Avis
extends CanvasLayer
## Les gains, en bas à droite : une ligne par objet, avec son image, « +2 » et le total.
## Les gains rapprochés du même objet s'additionnent sur la même ligne. Chaque ligne s'efface toute seule.

const VISIBLE := 2.8                    # secondes
const FONDU := 0.5
const LIGNES := 6

var _colonne: VBoxContainer
var _lignes := {}                       # objet → {"noeud", "gain", "total", "combien", "depuis", "bond"}


func _ready() -> void:
	layer = 5
	_colonne = VBoxContainer.new()
	_colonne.alignment = BoxContainer.ALIGNMENT_END
	_colonne.add_theme_constant_override("separation", 8)
	_colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_colonne.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_colonne.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_colonne.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_colonne.offset_right = -36
	_colonne.offset_bottom = -36
	add_child(_colonne)


## Pendant qu'on construit, la barre des pièces prend toute la largeur : les gains se mettent au-dessus.
func remonte(oui: bool) -> void:
	_colonne.offset_bottom = -176 if oui else -36


func montre(quoi: String, de_plus: int, en_tout: int, bruit := true) -> void:
	if de_plus <= 0:
		if _lignes.has(quoi):
			_lignes[quoi].total.text = "%d" % en_tout
		return
	if not _lignes.has(quoi):
		if _lignes.size() >= LIGNES:
			enleve(_lignes.keys()[0])
		_lignes[quoi] = ligne(quoi)
	var l: Dictionary = _lignes[quoi]
	l.combien += de_plus
	l.depuis = 0.0
	l.bond = 1.0
	l.gain.text = "+%d" % l.combien
	l.total.text = "%d" % en_tout
	if bruit:
		Sons.joue_ici(self, "planche_%d" % randi_range(1, 3), -14.0, randf_range(0.95, 1.08))


## Une ligne sans gain : « Baies rouges, mangé ».
func dit(quoi: String, mot: String) -> void:
	if not _lignes.has(quoi):
		_lignes[quoi] = ligne(quoi)
	_lignes[quoi].combien = 0
	_lignes[quoi].depuis = 0.0
	_lignes[quoi].gain.text = "-1"
	_lignes[quoi].total.text = mot


func ligne(quoi: String) -> Dictionary:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	var fond := Style.boite(Style.FOND, 14)
	fond.content_margin_left = 10
	fond.content_margin_right = 20
	fond.content_margin_top = 5
	fond.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", fond)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 12)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(rangee)
	rangee.add_child(Style.image(Objets.image(quoi), 52))
	var gain := Style.texte("", 30, Style.AMBRE)
	rangee.add_child(gain)
	rangee.add_child(Style.texte(Objets.nom(quoi), 22))
	var total := Style.texte("", 20, Style.GRIS)
	rangee.add_child(total)
	Touches.laisse_passer(p)
	_colonne.add_child(p)
	return {"noeud": p, "gain": gain, "total": total, "combien": 0, "depuis": 0.0, "bond": 0.0}


func enleve(quoi: String) -> void:
	_lignes[quoi].noeud.queue_free()
	_lignes.erase(quoi)


func _process(delta: float) -> void:
	for quoi: String in _lignes.keys():
		var l: Dictionary = _lignes[quoi]
		l.depuis += delta
		l.bond = maxf(l.bond - delta * 5.0, 0.0)
		l.noeud.modulate.a = 1.0 - smoothstep(VISIBLE, VISIBLE + FONDU, l.depuis)
		l.gain.scale = Vector2.ONE * (1.0 + 0.22 * l.bond * l.bond)
		l.gain.pivot_offset = l.gain.size / 2.0
		if l.depuis > VISIBLE + FONDU:
			enleve(quoi)
