class_name Touffes
extends Node3D
## Fleurs et hautes herbes autour du joueur. Même principe que l'herbe : des carreaux qui passent devant quand on avance.

const CARREAU := 12.0

var _rayon := 0
var _centre := Vector2i(99999, 0)
var _carreaux: Array[MultiMeshInstance3D] = []


static func toutes() -> Array[Touffes]:
	#               genre, modèle, image, portée, au m², tailles
	return [
		Touffes.new(0, "fleurs", "fleurs", 46.0, 0.75, Vector2(0.75, 1.30)),
		Touffes.new(1, "hautes", "herbes", 58.0, 1.10, Vector2(0.80, 1.55)),
	]


func _init(genre: int, modele: String, image: String, portee: float, au_m2: float, tailles: Vector2) -> void:
	name = modele.capitalize()
	var forme: ArrayMesh = load("res://decor/nature/%s_1.res" % modele)
	var source := forme.surface_get_material(0) as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/touffes.gdshader")
	m.set_shader_parameter("genre", genre)
	m.set_shader_parameter("portee", portee)
	m.set_shader_parameter("couleur", load("res://decor/rochers/%s_couleur.webp" % image))
	m.set_shader_parameter("relief", load("res://decor/rochers/%s_relief.png" % image))
	m.set_shader_parameter("teinte", source.get_shader_parameter("teinte"))
	m.set_shader_parameter("teinte2", source.get_shader_parameter("teinte2"))

	var h := RandomNumberGenerator.new()
	h.seed = 11 + genre
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = forme
	mm.instance_count = int(au_m2 * CARREAU * CARREAU)
	for i in mm.instance_count:
		var place := Vector3(h.randf_range(-0.5, 0.5), 0, h.randf_range(-0.5, 0.5)) * CARREAU
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, h.randf() * TAU).scaled(Vector3.ONE * h.randf_range(tailles.x, tailles.y)), place))

	_rayon = ceili(portee / CARREAU)
	for i in (_rayon * 2 + 1) ** 2:
		var c := MultiMeshInstance3D.new()
		c.multimesh = mm
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.custom_aabb = AABB(Vector3(-CARREAU, -14, -CARREAU), Vector3(CARREAU * 2, 28, CARREAU * 2))
		c.visibility_range_end = portee + CARREAU
		add_child(c)
		_carreaux.append(c)


func suis(yeux: Vector3) -> void:
	var ici := Vector2i(floori(yeux.x / CARREAU), floori(yeux.z / CARREAU))
	if ici == _centre:
		return
	_centre = ici
	var cote := _rayon * 2 + 1
	for i in _carreaux.size():
		var x := ici.x - _rayon + posmod(i % cote - (ici.x - _rayon), cote)
		var z := ici.y - _rayon + posmod(i / cote - (ici.y - _rayon), cote)
		var place := Vector3((x + 0.5) * CARREAU, 0, (z + 0.5) * CARREAU)
		place.y = Carte.hauteur(place.x, place.z)
		_carreaux[i].transform = Transform3D(Basis(Vector3.UP, posmod(x * 7 + z * 13, 4) * PI / 2.0), place)
		_carreaux[i].visible = Carte.herbe_ici(place.x, place.z)
