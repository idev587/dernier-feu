class_name Terrain
extends Node3D
## Le sol de l'île : une grille unique qui suit le joueur (fine près de lui, large au loin), et des carreaux solides autour de lui.

const ANNEAUX := 6                      # 1 m, 2 m, 4 m, 8 m, 16 m, 32 m par maille
const DEMI := 96                        # demi-largeur d'un anneau, en mailles
const PAS := 32.0                       # la grille se déplace par bonds de 32 m : aucun point ne « nage »
const CARREAU := 64                     # taille d'un carreau solide, en mètres

var grille: MeshInstance3D
var _solides := {}                      # carreau (Vector2i) → CollisionShape3D
var _corps: StaticBody3D


func _ready() -> void:
	grille = MeshInstance3D.new()
	grille.name = "Grille"
	grille.mesh = fabrique()
	grille.material_override = matiere()
	grille.custom_aabb = AABB(Vector3(-4200, -40, -4200), Vector3(8400, 520, 8400))
	grille.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grille.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(grille)
	_corps = StaticBody3D.new()
	_corps.name = "SolSolide"
	add_child(_corps)


static func matiere() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/terrain.gdshader")
	m.set_shader_parameter("couleurs", load("res://sols/sols_couleur.webp"))
	m.set_shader_parameter("reliefs", load("res://sols/sols_relief.webp"))
	m.set_shader_parameter("ecume", preload("res://monde/carte/ecume.png"))
	return m


func suis(yeux: Vector3) -> void:
	var place := Vector3(roundf(yeux.x / PAS) * PAS, 0, roundf(yeux.z / PAS) * PAS)
	if grille.global_position != place:
		grille.global_position = place
		RenderingServer.instance_teleport(grille.get_instance())      # la grille saute, mais le sol n'a pas bougé (voir FSR 2)
	pose_les_solides(yeux)


## Des anneaux carrés emboîtés, chacun deux fois plus large que le précédent.
func fabrique() -> ArrayMesh:
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var suite := PackedInt32Array()
	for a in ANNEAUX:
		var s := float(1 << a)
		var trou := DEMI / 2 if a > 0 else 0
		var debut := points.size()
		var n := DEMI * 2 + 1
		for j in n:
			for i in n:
				points.append(Vector3((i - DEMI) * s, 0, (j - DEMI) * s))
				uv.append(Vector2(s, 0))
		for j in DEMI * 2:
			for i in DEMI * 2:
				if trou > 0 and i >= trou and i < DEMI * 2 - trou and j >= trou and j < DEMI * 2 - trou:
					continue
				var k := debut + j * n + i
				if (i + j) % 2 == 0:            # diagonales alternées : les pentes sont plus régulières
					suite.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
				else:
					suite.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = points
	l[Mesh.ARRAY_TEX_UV] = uv
	l[Mesh.ARRAY_INDEX] = suite
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	return m


# ---------------------------------------------------------------- le sol solide
func pose_les_solides(yeux: Vector3) -> void:
	var cx := floori(yeux.x / CARREAU)
	var cz := floori(yeux.z / CARREAU)
	for j in range(-1, 2):
		for i in range(-1, 2):
			var c := Vector2i(cx + i, cz + j)
			if not _solides.has(c):
				_solides[c] = carreau(c)
	for c: Vector2i in _solides.keys():
		if absi(c.x - cx) > 2 or absi(c.y - cz) > 2:
			_solides[c].queue_free()
			_solides.erase(c)


func carreau(c: Vector2i) -> CollisionShape3D:
	var n := CARREAU + 1
	var h := PackedFloat32Array()
	h.resize(n * n)
	for j in n:
		var z := clampi(c.y * CARREAU + j + Carte.MOITIE, 0, Carte.COTE - 1)
		for i in n:
			h[j * n + i] = Carte.hauteurs[z * Carte.COTE + clampi(c.x * CARREAU + i + Carte.MOITIE, 0, Carte.COTE - 1)]
	var f := HeightMapShape3D.new()
	f.map_width = n
	f.map_depth = n
	f.map_data = h
	var forme := CollisionShape3D.new()
	forme.shape = f
	forme.position = Vector3((c.x + 0.5) * CARREAU, 0, (c.y + 0.5) * CARREAU)
	_corps.add_child(forme)
	return forme
