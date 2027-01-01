class_name Litiere
extends Node3D
## Les feuilles mortes par terre : de vraies feuilles photographiées, un peu recroquevillées, posées une à une sur le sol.
## Il y en a sous les arbres et dans la jungle, presque pas ailleurs. C'est ce qui empêche le sol d'avoir l'air peint.
##
## Comme l'herbe : des carreaux qui suivent le joueur, et la carte graphique décide quelles feuilles se voient.

const CARREAU := 8.0
const PORTEE := 24.0
const FEUILLES := 620                   # par carreau

var _carreaux: Array[MeshInstance3D] = []
var _centre := Vector2i(99999, 0)
var _rayon := ceili(PORTEE / CARREAU)


func _ready() -> void:
	name = "Litiere"
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://monde/carte/litiere.gdshader")
	matiere.set_shader_parameter("couleur", preload("res://monde/carte/feuilles_mortes.webp"))
	matiere.set_shader_parameter("portee", PORTEE)
	var formes: Array[ArrayMesh] = [tapis(1), tapis(2), tapis(3)]
	var cote := _rayon * 2 + 1
	for i in cote * cote:
		var c := MeshInstance3D.new()
		c.mesh = formes[(i * 7 + i / cote) % 3]
		c.material_override = matiere
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.custom_aabb = AABB(Vector3(-CARREAU, -12, -CARREAU) * 0.55, Vector3(CARREAU, 24, CARREAU) * 1.1)
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(c)
		_carreaux.append(c)


func suis(yeux: Vector3) -> void:
	var ici := Vector2i(floori(yeux.x / CARREAU), floori(yeux.z / CARREAU))
	if ici == _centre:
		return
	_centre = ici
	var cote := _rayon * 2 + 1
	for i in _carreaux.size():
		# chaque carreau garde la même place « modulo » la taille du damier
		var x := ici.x - _rayon + posmod(i % cote - (ici.x - _rayon), cote)
		var z := ici.y - _rayon + posmod(i / cote - (ici.y - _rayon), cote)
		var place := Vector3((x + 0.5) * CARREAU, 0, (z + 0.5) * CARREAU)
		place.y = Carte.hauteur(place.x, place.z)
		_carreaux[i].transform = Transform3D(Basis(Vector3.UP, posmod(x * 5 + z * 3, 4) * PI / 2.0), place)
		RenderingServer.instance_teleport(_carreaux[i].get_instance())
		_carreaux[i].visible = place.y > -0.5


## Un carreau de feuilles. UV2 : où la feuille est posée dans le carreau. COLOR : hasard, hasard, hauteur du bord.
func tapis(graine: int) -> ArrayMesh:
	var h := RandomNumberGenerator.new()
	h.seed = graine
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var couleurs := PackedColorArray()
	var suite := PackedInt32Array()
	# les feuilles s'accumulent par petits tas
	var tas: Array[Vector2] = []
	for i in 26:
		tas.append(Vector2(h.randf_range(-0.5, 0.5), h.randf_range(-0.5, 0.5)) * CARREAU)
	for i in FEUILLES:
		var place := Vector2(h.randf_range(-0.5, 0.5), h.randf_range(-0.5, 0.5)) * CARREAU
		if h.randf() < 0.55:
			place = tas[h.randi() % tas.size()] + Vector2.from_angle(h.randf() * TAU) * 0.75 * sqrt(h.randf()) * h.randf_range(0.4, 1.3)
			place = place.clamp(Vector2.ONE * -CARREAU * 0.5, Vector2.ONE * CARREAU * 0.5)
		var image := h.randi() % 16 if h.randf() < 0.35 else h.randi() % 10       # surtout des brunes
		var longueur := h.randf_range(0.075, 0.135)
		var base := Basis(Vector3.UP, h.randf() * TAU) * Basis(Vector3.RIGHT, h.randf_range(-0.28, 0.28)) * Basis(Vector3.BACK, h.randf_range(-0.30, 0.30))
		var plie := h.randf_range(0.10, 0.42)                 # les bords remontent
		var courbe := h.randf_range(-0.10, 0.34)              # la pointe aussi
		var hasard := Color(h.randf(), h.randf(), 0, 1)
		var debut := points.size()
		for k in 3:                                            # trois rangs : tige, milieu, pointe
			for m in 3:                                        # trois colonnes : bord, nervure, bord
				var x := (m - 1) * 0.5
				var y := k * 0.5 - 0.5
				var haut := absf(x) * plie + (k * 0.5) ** 2 * courbe
				var p := base * (Vector3(x, haut, y) * longueur)
				points.append(Vector3(place.x, 0, place.y) + p + Vector3.UP * (0.006 + 0.012 * hasard.r))
				normales.append((base * Vector3(-signf(x) * plie, 1.0, -courbe * k * 0.5)).normalized())
				uv.append((Vector2(image % 4, image / 4) + Vector2(0.5 + x * 0.98, 0.5 - y * 0.98)) / 4.0)
				uv2.append(place)
				couleurs.append(hasard)
		for k in 2:
			for m in 2:
				var a := debut + k * 3 + m
				suite.append_array([a, a + 1, a + 4, a, a + 4, a + 3])
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = points
	l[Mesh.ARRAY_NORMAL] = normales
	l[Mesh.ARRAY_TEX_UV] = uv
	l[Mesh.ARRAY_TEX_UV2] = uv2
	l[Mesh.ARRAY_COLOR] = couleurs
	l[Mesh.ARRAY_INDEX] = suite
	var m_ := ArrayMesh.new()
	m_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	return m_
