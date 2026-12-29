extends SceneTree
## Fabrique les scènes des arbres et des rochers à partir des modèles de sources/.
## gdl /jeu -s res://outils/assemble.gd      (après atelier/outils/vers_jeu.py et --import)
##
## Un arbre = un corps solide (tronc) + trois versions du bois et des feuilles : de près, à moyenne distance, au loin.

const MATIERES := "res://monde/matieres/"
const ARBRES := "res://decor/arbres/"
const ROCHERS := "res://decor/rochers/"

# e : écorce · r : relief de l'écorce · m, h : force et hauteur de la mousse · t2 : deuxième teinte des feuilles
# tr : lumière qui traverse les feuilles · so : souplesse
const REGLAGES_ARBRES := {
	"chene": {"e": "chene", "r": "crevasses", "m": 0.52, "h": 2.2, "t2": Color(1.0, 0.98, 0.84)},
	"erable": {"e": "erable", "r": "crevasses", "m": 0.34, "h": 0.9, "t2": Color(1.0, 0.97, 0.82)},
	"bouleau": {"e": "bouleau", "r": "lisse", "m": 0.30, "h": 0.5, "t2": Color(1.0, 0.96, 0.78)},
	"saule": {"e": "saule", "r": "ecailles", "m": 0.42, "h": 1.4, "t2": Color(1.0, 0.97, 0.80), "so": 0.11},
	"cerisier": {"e": "cerisier", "r": "lisse", "m": 0.28, "h": 0.6, "t2": Color(1.0, 0.90, 0.95), "tr": 0.55},
	"pommier": {"e": "pommier", "r": "ecailles", "m": 0.32, "h": 0.6, "t2": Color(1.0, 0.98, 0.84)},
	"vieux": {"e": "chene", "r": "crevasses", "m": 0.66, "h": 3.4, "t2": Color(1.0, 0.97, 0.82)},
	"dore": {"e": "erable", "r": "crevasses", "m": 0.34, "h": 0.9, "t2": Color(1.0, 0.88, 0.80), "tr": 0.60},
}

# t, t2 : teintes · s : 0 granit, 1 pierre en couches · l : lichen · v : chaque caillou sa couleur · ec : taille du grain
const REGLAGES_ROCHERS := {
	"moussu": {"t": Color(0.60, 0.60, 0.58), "t2": Color(0.70, 0.66, 0.58), "l": 0.45},
	"bloc": {"t": Color(0.54, 0.56, 0.58), "t2": Color(0.64, 0.62, 0.58), "l": 0.30},
	"dalles": {"t": Color(0.80, 0.68, 0.50), "t2": Color(0.70, 0.56, 0.42), "s": 0.80, "l": 0.20},
	"dressee": {"t": Color(0.50, 0.54, 0.58), "t2": Color(0.60, 0.60, 0.58), "s": 0.25, "l": 0.85},
	"galets": {"v": 1.0, "l": 0.10, "ec": 0.55},
	"fleuri": {"t": Color(0.66, 0.62, 0.56), "t2": Color(0.74, 0.66, 0.54), "l": 0.40},
	"arche": {"t": Color(0.84, 0.70, 0.52), "t2": Color(0.74, 0.60, 0.46), "s": 0.55, "l": 0.25, "ec": 1.2},
	"piton": {"t": Color(0.62, 0.62, 0.62), "t2": Color(0.72, 0.67, 0.60), "s": 0.45, "l": 0.40, "ec": 1.2},
}

# Distances (en mètres) où l'on passe d'une version à la suivante.
const FONDU_1 := [16.0, 22.0]
const FONDU_2 := [42.0, 52.0]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(MATIERES)
	for nom: String in REGLAGES_ARBRES:
		arbre(nom, REGLAGES_ARBRES[nom])
	for nom: String in REGLAGES_ROCHERS:
		rocher(nom, REGLAGES_ROCHERS[nom])
	quit()


# ---------------------------------------------------------------- arbres
func arbre(nom: String, r: Dictionary) -> void:
	var modele: Node = load("res://sources/arbre_%s.glb" % nom).instantiate()
	var racine := StaticBody3D.new()
	racine.name = nom.capitalize()
	racine.add_to_group("arbres", true)
	racine.set_meta("espece", nom)

	var bois := ecorce(nom, r)
	var fruits := pomme()
	for v in 3:
		var debut: float = [0.0, FONDU_1[0], FONDU_2[0]][v]
		var fin: float = [FONDU_1[1], FONDU_2[1], 0.0][v]
		var milieu := [0.0, (FONDU_1[0] + FONDU_1[1]) / 2, (FONDU_2[0] + FONDU_2[1]) / 2, 0.0]
		ajoute(racine, modele, "bois_%d" % v, {"bois": bois}, milieu[v], milieu[v + 1] if v == 0 else 0.0)
		ajoute(racine, modele, "fruits_%d" % v, {"fruits": fruits}, milieu[v], milieu[v + 1])
		var f := ajoute(racine, modele, "feuilles_%d" % v, {
			"feuilles": feuillage(nom, nom, v, r, ARBRES),
			"mort": feuillage("mort", "mort", v, {"t2": Color(0.75, 0.72, 0.68), "t": Color(0.95, 0.92, 0.86), "tr": 0.0, "seuil": 0.25}, ARBRES),
		}, maxf(debut - 3.0, 0.0), fin + 3.0 if fin > 0.0 else 0.0)
		f.lod_bias = 100.0                 # les cartes de feuilles ne se simplifient pas toutes seules

	# Le tronc est solide : une suite de capsules le long de son axe.
	var axe: Array = JSON.parse_string(FileAccess.get_file_as_string("res://sources/arbre_%s.json" % nom)).axe
	for i in axe.size() - 1:
		var a := Vector3(axe[i][0], axe[i][1], axe[i][2])
		var b := Vector3(axe[i + 1][0], axe[i + 1][1], axe[i + 1][2])
		if b.y <= a.y or a.y > 3.2 or a.distance_to(b) > 1.2:
			continue                       # tronc suivant (les bouleaux en ont trois)
		var c := CapsuleShape3D.new()
		c.radius = (axe[i][3] + axe[i + 1][3]) / 2.0
		c.height = a.distance_to(b) + c.radius * 2.0
		var forme := CollisionShape3D.new()
		forme.name = "Tronc%d" % i
		forme.shape = c
		forme.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0)
		racine.add_child(forme)
	range_la_scene(racine, ARBRES + nom + ".scn")
	modele.free()


func ecorce(nom: String, r: Dictionary) -> ShaderMaterial:
	var m := matiere("ecorce")
	m.set_shader_parameter("couleur", load(ARBRES + "ecorce_%s.webp" % r.e))
	m.set_shader_parameter("relief", load(ARBRES + "ecorce_%s_relief.png" % r.r))
	m.set_shader_parameter("orm", load(ARBRES + "ecorce_%s_orm.webp" % r.r))
	m.set_shader_parameter("mousse", load("res://monde/mousse_couleur.png"))
	m.set_shader_parameter("force_mousse", r.m)
	m.set_shader_parameter("haut_mousse", r.h)
	return garde(m, "ecorce_" + nom)


func feuillage(nom: String, image: String, version: int, r: Dictionary, ou: String) -> ShaderMaterial:
	var m := matiere("feuillage")
	m.set_shader_parameter("couleur", load(ou + image + "_couleur.webp"))
	m.set_shader_parameter("relief", load(ou + image + "_relief.png"))
	m.set_shader_parameter("teinte", r.get("t", Color.WHITE))
	m.set_shader_parameter("teinte2", r.t2)
	m.set_shader_parameter("traverse", r.get("tr", 0.62))
	m.set_shader_parameter("souple", r.get("so", 0.0))
	m.set_shader_parameter("seuil", r.get("seuil", 0.40))
	m.set_shader_parameter("attache", 0.0 if version < 0 else 1.0)
	m.set_shader_parameter("distances", [
		Vector4(-2, -1, FONDU_1[0], FONDU_1[1]),
		Vector4(FONDU_1[0], FONDU_1[1], FONDU_2[0], FONDU_2[1]),
		Vector4(FONDU_2[0], FONDU_2[1], 1000, 1001),
		Vector4(-2, -1, 26, 38),           # petites plantes
	][version])
	return garde(m, "feuilles_%s_%d" % [nom, version] if version >= 0 else "plante_" + nom)


func pomme() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.50, 0.035, 0.028)
	m.roughness = 0.32
	return garde(m, "pomme")


# ---------------------------------------------------------------- rochers
func rocher(nom: String, r: Dictionary) -> void:
	var modele: Node = load("res://sources/rocher_%s.glb" % nom).instantiate()
	var racine := StaticBody3D.new()
	racine.name = nom.capitalize()
	racine.add_to_group("rochers", true)
	racine.set_meta("espece", nom)

	var m := matiere("rocher")
	m.set_shader_parameter("relief", load(ROCHERS + nom + "_relief.png"))
	m.set_shader_parameter("masques", load(ROCHERS + nom + "_masques.webp"))
	for k in ["pierre_a", "pierre_b"]:
		m.set_shader_parameter(k, load(ROCHERS + k + "_couleur.webp"))
		m.set_shader_parameter(k + "_n", load(ROCHERS + k + "_relief.png"))
	m.set_shader_parameter("mousse", load("res://monde/mousse_couleur.png"))
	m.set_shader_parameter("mousse_n", load("res://monde/mousse_relief.png"))
	if r.has("t"):
		m.set_shader_parameter("teinte", r.t)
		m.set_shader_parameter("teinte2", r.t2)
	m.set_shader_parameter("strates", r.get("s", 0.0))
	m.set_shader_parameter("lichen", r.l)
	m.set_shader_parameter("varie", r.get("v", 0.0))
	m.set_shader_parameter("echelle", r.get("ec", 0.85))
	ajoute(racine, modele, "version_0", {"pierre": garde(m, "rocher_" + nom)}, 0.0, 0.0).name = "Pierre"

	var plantes := {}
	for p in ["fougere", "fleurs", "herbes"]:
		plantes[p] = feuillage(p, p, -1, {"t2": Color(1.0, 0.97, 0.85), "tr": 0.30}, ROCHERS)
	var n := ajoute(racine, modele, "plantes", plantes, 0.0, 40.0)
	n.name = "Plantes"
	n.lod_bias = 100.0

	var forme := CollisionShape3D.new()
	forme.name = "Solide"
	forme.shape = (modele.get_node("solide") as MeshInstance3D).mesh.create_trimesh_shape()
	racine.add_child(forme)
	range_la_scene(racine, ROCHERS + nom + ".scn")
	modele.free()


# ---------------------------------------------------------------- outils
func matiere(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://monde/%s.gdshader" % shader)
	return m


func garde(m: Material, nom: String) -> Material:
	var c := MATIERES + nom + ".tres"
	if ResourceSaver.save(m, c) != OK:
		printerr("matière non enregistrée : ", c)
	return load(c)


func ajoute(racine: Node3D, modele: Node, quoi: String, matieres: Dictionary, debut: float, fin: float) -> MeshInstance3D:
	if not modele.has_node(quoi):
		return null
	var source := (modele.get_node(quoi) as MeshInstance3D).mesh as ArrayMesh
	var mesh: ArrayMesh = source.duplicate(true)
	mesh.resource_path = ""
	if mesh.shadow_mesh:
		mesh.shadow_mesh = mesh.shadow_mesh.duplicate(true)
		mesh.shadow_mesh.resource_path = ""
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, matieres[source.surface_get_material(i).resource_name])
	var n := MeshInstance3D.new()
	n.name = quoi.capitalize().replace(" ", "")
	n.mesh = mesh
	n.extra_cull_margin = 0.5              # le vent déplace un peu les branches
	n.visibility_range_begin = debut
	n.visibility_range_end = fin
	racine.add_child(n)
	return n


func range_la_scene(racine: Node3D, chemin: String) -> void:
	for n in racine.get_children():
		n.owner = racine
	var p := PackedScene.new()
	p.pack(racine)
	var e := ResourceSaver.save(p, chemin, ResourceSaver.FLAG_COMPRESS)
	print(chemin, " ", "ok" if e == OK else "ERREUR %d" % e, " ", FileAccess.get_file_as_bytes(chemin).size() / 1024, " Ko")
	racine.free()
