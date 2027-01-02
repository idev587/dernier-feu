class_name Corde
extends Node3D
## La corde d'un arc ou d'une arbalète, et la flèche posée dessus. Elle se tend avec Maniement.bande.

var bouts: Array[Vector3] = []          # où elle est attachée
var repos := Vector3.ZERO               # son milieu quand elle est détendue, puis tendue
var tendue := Vector3.ZERO
var taille_fleche := 1.0

var _brins: Array[MeshInstance3D] = []
var _fleches := {}
var _tremble := 0.0
var _avant := 0.0


static func pour(famille: String) -> Corde:
	var c := Corde.new()
	if famille == "arc":
		c.bouts = [Vector3(0, 0.488, 0.172), Vector3(0, -0.778, 0.172)]
		c.repos = Vector3(0, -0.125, 0.172)
		c.tendue = Vector3(0, -0.125, 0.172 + Maniement.ALLONGE)
	else:
		c.bouts = [Vector3(0.325, 0.080, -0.252), Vector3(-0.325, 0.080, -0.252)]
		c.repos = Vector3(0, 0.092, -0.252)
		c.tendue = Vector3(0, 0.094, -0.020)
		c.taille_fleche = 0.56
	return c


func _ready() -> void:
	var m := Modeles.matiere("corde").duplicate() as ShaderMaterial      # comme l'arme : vue avec le même objectif que les bras
	m.set_shader_parameter("champ", Bras.CHAMP_DES_BRAS)
	for i in 2:
		var b := MeshInstance3D.new()
		var g := BoxMesh.new()
		g.size = Vector3(0.0042, 0.0042, 1.0)
		g.material = m
		b.mesh = g
		b.layers = 2
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_brins.append(b)


func suis(bande: float, quoi: String, visible_: bool, delta: float) -> void:
	if bande < _avant - 0.25:                            # elle vient d'être lâchée : elle vibre
		_tremble = 1.0
	_avant = bande
	_tremble = maxf(_tremble - delta * 3.5, 0.0)
	var milieu := repos.lerp(tendue, bande) + Vector3(0, 0, sin(_tremble * 60.0) * 0.014 * _tremble)
	for i in 2:
		var a := bouts[i]
		var d := milieu - a
		var z := d.normalized()
		var x := z.cross(Vector3.RIGHT if absf(z.x) < 0.7 else Vector3.UP).normalized()
		_brins[i].transform = Transform3D(Basis(x, z.cross(x), z * d.length()), (a + milieu) / 2.0)
	if quoi != "" and not _fleches.has(quoi):
		var f := Modeles.en_main(quoi)
		add_child(f)
		_fleches[quoi] = f
	for q: String in _fleches:
		_fleches[q].visible = q == quoi and visible_
		_fleches[q].transform = Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, taille_fleche) * (1.0 if taille_fleche == 1.0 else 1.0)), milieu + Vector3(0, 0.004, 0))
