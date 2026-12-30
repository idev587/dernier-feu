extends SceneTree
## Fabrique les plantes, rochers, falaises et bois mort scannés à partir de sources/scans/ (atelier/outils/scans.py).
##   gdl /jeu -s res://outils/assemble_scans.gd
const S := "res://sources/scans/"

# teinte, mousse sur le dessus
const PIERRES := {
	"mousse_a": [Color(0.88, 0.87, 0.84), 0.35], "mousse_b": [Color(0.88, 0.87, 0.84), 0.35], "paroi_a": [Color(0.86, 0.83, 0.78), 0.45], "paroi_b": [Color(0.86, 0.83, 0.78), 0.45],
	"paroi_c": [Color(0.86, 0.83, 0.78), 0.30], "falaise_ocre": [Color(0.95, 0.88, 0.82), 0.0], "bloc_ocre": [Color(0.9, 0.86, 0.82), 0.0], "bloc_ocre_b": [Color(1, 1, 1), 0.0],
	"rond_a": [Color(0.8, 0.785, 0.75), 0.10], "rond_b": [Color(0.8, 0.785, 0.75), 0.10], "rond_c": [Color(0.8, 0.785, 0.75), 0.10], "rond_d": [Color(0.8, 0.785, 0.75), 0.10], "amas": [Color(0.76, 0.745, 0.71), 0.20],
	"arche_geante": [Color(1, 1, 1), 0.0], "surplomb": [Color(1, 1, 1), 0.0], "croupe": [Color(1, 1, 1), 0.0], "aiguille": [Color(1, 1, 1), 0.0],
	"tronc_mort": [Color(1.05, 1.0, 0.95), 0.45], "branche": [Color(1.0, 1.0, 1.0), 0.2], "souche_a": [Color(1, 1, 1), 0.5], "souche_b": [Color(1, 1, 1), 0.5],
}


func _initialize() -> void:
	var infos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(S + "infos.json"))
	DirAccess.make_dir_recursive_absolute("res://monde/matieres")
	DirAccess.make_dir_recursive_absolute("res://decor/geants")
	var seulement := OS.get_cmdline_user_args()
	for nom: String in infos:
		if not seulement.is_empty() and not nom in seulement:
			continue
		var i: Dictionary = infos[nom]
		for k in int(i.variantes):
			var forme := lis("%s_%d" % [nom, k])
			if i.groupe == "flore" or not PIERRES.has(nom):
				print(nom, " ", k, " ", ResourceSaver.save(forme, "res://decor/%s/%s_%d.res" % [i.groupe, nom, k], ResourceSaver.FLAG_COMPRESS))
				continue
			forme.surface_set_material(0, geante() if i.groupe == "geants" else pierre(nom, i.groupe))
			var racine := StaticBody3D.new()
			racine.name = nom.capitalize().replace(" ", "")
			racine.set_meta("espece", nom)
			racine.add_to_group("rochers", true)
			var n := MeshInstance3D.new()
			n.name = "Pierre"
			n.mesh = forme
			racine.add_child(n)
			n.owner = racine
			var c := CollisionShape3D.new()
			c.name = "Solide"
			c.shape = lis("%s_%d_solide" % [nom, k], false).create_trimesh_shape()
			(c.shape as ConcavePolygonShape3D).backface_collision = true
			racine.add_child(c)
			c.owner = racine
			var p := PackedScene.new()
			p.pack(racine)
			print(nom, " ", k, " ", ResourceSaver.save(p, "res://decor/%s/%s_%d.scn" % [i.groupe, nom, k], ResourceSaver.FLAG_COMPRESS))
			racine.free()
	quit()


## Les pierres géantes sont habillées par les mêmes photos que les falaises de l'île (données au démarrage, voir scans.gd).
func geante() -> ShaderMaterial:
	var c := "res://monde/matieres/pierre_geante.tres"
	if not ResourceLoader.exists(c):
		var m := ShaderMaterial.new()
		m.shader = load("res://monde/carte/geant.gdshader")
		ResourceSaver.save(m, c)
	return load(c)


func pierre(nom: String, groupe: String) -> ShaderMaterial:
	var c := "res://monde/matieres/scan_%s.tres" % nom
	var m := ShaderMaterial.new()
	m.shader = load("res://monde/scan.gdshader")
	m.set_shader_parameter("couleur", load("res://decor/%s/%s_couleur.webp" % [groupe, nom]))
	m.set_shader_parameter("relief", load("res://decor/%s/%s_relief.webp" % [groupe, nom]))
	m.set_shader_parameter("teinte", PIERRES[nom][0])
	m.set_shader_parameter("mousse", PIERRES[nom][1])
	m.set_shader_parameter("coulures", 1.0 if groupe == "rocs" else 0.0)
	ResourceSaver.save(m, c)
	return load(c)


## Un fichier : nombre de points, nombre d'indices, puis x y z, normale, u v pour chaque point, puis les triangles.
func lis(nom: String, versions := true) -> ArrayMesh:
	var f := FileAccess.open(S + nom + ".bin", FileAccess.READ)
	var nv := f.get_32()
	var ni := f.get_32()
	var v := f.get_buffer(nv * 32).to_float32_array()
	var t := f.get_buffer(ni * 4).to_int32_array()
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in nv:
		points.append(Vector3(v[i * 8], v[i * 8 + 1], v[i * 8 + 2]))
		normales.append(Vector3(v[i * 8 + 3], v[i * 8 + 4], v[i * 8 + 5]).normalized())
		uv.append(Vector2(v[i * 8 + 6], v[i * 8 + 7]))
	for i in range(0, ni, 3):                      # Godot tourne dans l'autre sens
		var a := t[i + 1]
		t[i + 1] = t[i + 2]
		t[i + 2] = a
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = points
	l[Mesh.ARRAY_NORMAL] = normales
	l[Mesh.ARRAY_TEX_UV] = uv
	l[Mesh.ARRAY_INDEX] = t
	var s := SurfaceTool.new()
	s.create_from_arrays(l)
	s.generate_tangents()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, s.commit_to_arrays())
	if versions:
		im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
