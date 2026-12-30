class_name Eau
extends Node3D
## La mer, le lac, les étangs et la rivière.

var mer: MeshInstance3D
var matieres: Array[ShaderMaterial] = []


func _ready() -> void:
	mer = pose("Mer", grande_nappe(), 0)
	mer.custom_aabb = AABB(Vector3(-5000, -2, -5000), Vector3(10000, 4, 10000))
	mer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pose("Lac", nappe(Carte.infos.lac), 1)
	for e: Dictionary in Carte.infos.etangs:
		pose("Etang", nappe(e), 1)
	var i := 0
	for brin: Array in Carte.infos.riviere:
		pose("Riviere%d" % i, ruban(brin), 2)
		i += 1


func suis(yeux: Vector3) -> void:
	mer.global_position = Vector3(snappedf(yeux.x, 4.0), 0, snappedf(yeux.z, 4.0))


func pose(nom: String, forme: Mesh, genre: int) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/eau.gdshader")
	m.set_shader_parameter("genre", genre)
	m.set_shader_parameter("vagues", preload("res://monde/carte/vagues.png"))
	m.set_shader_parameter("ecume", preload("res://monde/carte/ecume.png"))
	m.set_shader_parameter("soleil", Nuages.vers_le_soleil())
	var cartes := Nuages.installe(get_tree()).textures()
	for i in 3:
		m.set_shader_parameter("carte_%d" % i, cartes[i])
	m.render_priority = genre
	matieres.append(m)
	var n := MeshInstance3D.new()
	n.name = nom
	n.mesh = forme
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Des cercles de plus en plus larges : fins près du joueur (la houle), immenses à l'horizon.
func grande_nappe() -> ArrayMesh:
	const TOURS := 96
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rayons := [0.0]
	var pas := 1.2
	while rayons[-1] < 4600.0:
		rayons.append(rayons[-1] + pas)
		pas *= 1.075
	for r: float in rayons:
		for k in TOURS:
			s.add_vertex(Vector3(cos(TAU * k / TOURS), 0, sin(TAU * k / TOURS)) * r)
	for a in rayons.size() - 1:
		for k in TOURS:
			var i := a * TOURS + k
			var j := a * TOURS + (k + 1) % TOURS
			for x in [i, i + TOURS, j, j, i + TOURS, j + TOURS]:
				s.add_index(x)
	return s.commit()


## Un lac ou un étang : son centre, son niveau et le tour de sa rive.
func nappe(lac: Dictionary) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_normal(Vector3.UP)
	s.add_vertex(Vector3(lac.centre[0], lac.niveau, lac.centre[1]))
	for p: Array in lac.rive:
		s.set_normal(Vector3.UP)
		s.add_vertex(Vector3(p[0], lac.niveau, p[1]))
	var n: int = lac.rive.size()
	for i in n:
		for x in [0, 1 + i, 1 + (i + 1) % n]:
			s.add_index(x)
	return s.commit()


## La rivière : un ruban qui suit le lit. Chaque point : x, z, niveau, largeur.
func ruban(points: Array) -> ArrayMesh:
	const TRAVERS := 7
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parcouru := 0.0
	var n := points.size()
	for i in n:
		var a: Array = points[maxi(i - 1, 0)]
		var b: Array = points[mini(i + 1, n - 1)]
		var sens := Vector2(b[0] - a[0], b[1] - a[1])
		var pente: float = (a[2] - b[2]) / maxf(sens.length(), 0.1)
		sens = sens.normalized()
		var cote := Vector2(-sens.y, sens.x)
		var p: Array = points[i]
		if i > 0:
			parcouru += Vector2(p[0] - points[i - 1][0], p[1] - points[i - 1][1]).length()
		var demi: float = p[3] / 2.0 + 2.4             # elle passe un peu sous les berges
		for k in TRAVERS:
			var u := lerpf(-demi, demi, float(k) / (TRAVERS - 1))
			s.set_normal(Vector3(sens.x, 0, sens.y))
			s.set_uv(Vector2(u, parcouru))
			s.set_color(Color(smoothstep(0.035, 0.16, pente), 0, 0))
			s.add_vertex(Vector3(p[0] + cote.x * u, p[2] - 0.012, p[1] + cote.y * u))
	for i in n - 1:
		for k in TRAVERS - 1:
			var q := i * TRAVERS + k
			for x in [q, q + 1, q + TRAVERS, q + 1, q + TRAVERS + 1, q + TRAVERS]:
				s.add_index(x)
	return s.commit()
