extends SceneTree
## Fabrique les scènes des arbres et des rochers à partir des modèles de sources/.
## gdl /jeu -s res://outils/assemble.gd                (après atelier/outils/vers_jeu.py et --import)
## gdl /jeu -s res://outils/assemble.gd -- nature      seulement les espèces des biomes (vers_jeu_nature.py) :
##                                                     les anciens fichiers ne bougent pas, Ilyass ne les retélécharge pas
## gdl /jeu -s res://outils/assemble.gd -- prehisto    seulement les espèces façon ARK (vers_jeu_prehisto.py)
##
## Un arbre = un corps solide (tronc) + trois versions du bois et des feuilles : de près, à moyenne distance, au loin.

const MATIERES := "res://monde/matieres/"
const ARBRES := "res://decor/arbres/"
const ROCHERS := "res://decor/rochers/"
const NATURE := "res://decor/nature/"
const PREHISTO := "res://decor/prehisto/"

# e : écorce · r : relief de l'écorce · m, h : force et hauteur de la mousse · t2 : deuxième teinte des feuilles
# tr : lumière qui traverse les feuilles · so : souplesse
const REGLAGES_ARBRES := {
	"chene": {"e": "chene", "r": "crevasses", "m": 0.52, "h": 2.2, "t2": Color(1.0, 0.98, 0.84)},
	"erable": {"e": "erable", "r": "crevasses", "m": 0.34, "h": 0.9, "t2": Color(1.0, 0.97, 0.82)},
	"bouleau_1": {"e": "bouleau", "r": "lisse", "m": 0.30, "h": 0.5, "t2": Color(1.0, 0.96, 0.78)},
	"bouleau_2": {"e": "bouleau", "r": "lisse", "m": 0.30, "h": 0.5, "t2": Color(1.0, 0.96, 0.78)},
	"bouleau_3": {"e": "bouleau", "r": "lisse", "m": 0.30, "h": 0.5, "t2": Color(1.0, 0.96, 0.78)},
	"saule": {"e": "saule", "r": "ecailles", "m": 0.42, "h": 1.4, "t2": Color(1.0, 0.97, 0.80), "so": 0.11},
	"cerisier": {"e": "cerisier", "r": "lisse", "m": 0.28, "h": 0.6, "t2": Color(1.0, 0.90, 0.95), "tr": 0.55},
	"pommier": {"e": "pommier", "r": "ecailles", "m": 0.32, "h": 0.6, "t2": Color(1.0, 0.98, 0.84)},
	"vieux": {"e": "chene", "r": "crevasses", "m": 0.66, "h": 3.4, "t2": Color(1.0, 0.97, 0.82)},
	"dore": {"e": "erable", "r": "crevasses", "m": 0.34, "h": 0.9, "t2": Color(1.0, 0.88, 0.80), "tr": 0.60},
}

# Les espèces des biomes, dans decor/nature/. f : image du feuillage · ou, rou : dossier de l'écorce et de son relief
const REGLAGES_NATURE := {
	"hetre": {"e": "hetre", "r": "lisse", "rou": ARBRES, "f": "hetre", "m": 0.40, "h": 1.6, "t2": Color(1.0, 0.97, 0.82)},
	"jacaranda": {"e": "jacaranda", "r": "ecailles", "rou": ARBRES, "f": "jacaranda", "m": 0.20, "h": 0.5, "t2": Color(0.92, 0.90, 1.0), "tr": 0.55},
	"acacia": {"e": "acacia", "r": "crevasses", "rou": ARBRES, "f": "acacia", "m": 0.0, "h": 0.4, "t2": Color(1.0, 0.95, 0.74)},
	"palmier_1": {"e": "palmier", "r": "anneaux", "f": "palme", "m": 0.0, "h": 0.1, "t2": Color(1.0, 0.97, 0.80), "so": 0.05, "fruit": "noix"},
	"palmier_2": {"e": "palmier", "r": "anneaux", "f": "palme", "m": 0.0, "h": 0.1, "t2": Color(1.0, 0.97, 0.80), "so": 0.05, "fruit": "noix"},
	"aride": {"e": "mort", "r": "ecailles", "rou": ARBRES, "f": "mort", "fou": ARBRES, "m": 0.0, "h": 0.1, "t2": Color(1, 1, 1)},
}
# Plantes sans tronc à abattre : une seule matière, trois versions, posées par centaines (MultiMesh).
const REGLAGES_PLANTES := {
	"buisson": {"f": "hetre", "t": Color(0.84, 0.92, 0.84), "t2": Color(1.0, 0.97, 0.80)},
	"hibiscus": {"f": "hibiscus", "t2": Color(1.0, 0.97, 0.86)},
	"roseaux": {"f": "roseau", "t2": Color(1.0, 0.96, 0.76), "so": 0.10},
	"fougeres": {"f": "fougere", "fou": ROCHERS, "t2": Color(1.0, 0.97, 0.85), "tr": 0.40},
	"fleurs": {"f": "fleurs", "fou": ROCHERS, "t2": Color(1.0, 0.97, 0.90), "tr": 0.40, "so": 0.05},
	"hautes": {"f": "herbes", "fou": ROCHERS, "t": Color(1.55, 1.15, 0.80), "t2": Color(1.0, 0.92, 0.74), "tr": 0.50, "so": 0.08},
}

# Les espèces préhistoriques, dans decor/prehisto/. incassable : trop gros pour être abattu à mains nues.
const REGLAGES_PREHISTO := {
	"geant": {"e": "sequoia", "r": "sequoia", "f": "sequoia", "m": 0.24, "h": 2.2, "t2": Color(1.0, 0.96, 0.78), "tr": 0.45, "incassable": true},
	"sequoia": {"e": "sequoia", "r": "sequoia", "f": "sequoia", "m": 0.16, "h": 1.0, "t2": Color(1.0, 0.96, 0.78), "tr": 0.45},
	"jungle_1": {"e": "jungle", "r": "jungle", "f": "jungle", "m": 0.50, "h": 3.2, "t": Color(1.30, 1.27, 1.12), "t2": Color(1.26, 1.18, 0.86)},
	"jungle_2": {"e": "jungle", "r": "jungle", "f": "jungle", "m": 0.50, "h": 3.2, "t": Color(1.30, 1.27, 1.12), "t2": Color(1.26, 1.18, 0.86)},
	"paletuvier_1": {"e": "jungle", "r": "jungle", "f": "jungle", "m": 0.45, "h": 1.2, "t": Color(1.10, 1.10, 0.86), "t2": Color(1.0, 0.98, 0.74)},
	"paletuvier_2": {"e": "jungle", "r": "jungle", "f": "jungle", "m": 0.45, "h": 1.2, "t": Color(1.10, 1.10, 0.86), "t2": Color(1.0, 0.98, 0.74)},
	"elance": {"e": "elance", "r": "elance", "f": "elance", "m": 0.30, "h": 1.0, "t2": Color(1.0, 0.96, 0.76)},
	"arborescente_1": {"e": "fibre", "r": "fibre", "f": "fronde", "m": 0.20, "h": 1.0, "t2": Color(1.0, 0.96, 0.78), "so": 0.06},
	"arborescente_2": {"e": "fibre", "r": "fibre", "f": "fronde", "m": 0.20, "h": 1.0, "t2": Color(1.0, 0.96, 0.78), "so": 0.06},
	"cocotier_1": {"e": "palmier", "r": "palmier", "f": "palme", "m": 0.0, "h": 0.1, "t2": Color(1.0, 0.97, 0.80), "so": 0.05, "fruit": "noix"},
	"cocotier_2": {"e": "palmier", "r": "palmier", "f": "palme", "m": 0.0, "h": 0.1, "t2": Color(1.0, 0.97, 0.80), "so": 0.05, "fruit": "noix"},
	"cycas_1": {"e": "fibre", "r": "fibre", "f": "cycas", "m": 0.0, "h": 0.1, "t2": Color(1.0, 0.96, 0.78), "tr": 0.45, "so": 0.03},
	"cycas_2": {"e": "fibre", "r": "fibre", "f": "cycas", "m": 0.0, "h": 0.1, "t2": Color(1.0, 0.96, 0.78), "tr": 0.45, "so": 0.03},
}
const PLANTES_PREHISTO := {
	"cycas_bas": {"f": "cycas", "fou": PREHISTO, "t2": Color(1.0, 0.96, 0.78), "tr": 0.45, "so": 0.03},
	"fougere_geante": {"f": "fronde", "fou": PREHISTO, "t2": Color(1.0, 0.96, 0.78), "so": 0.06},
	"paletuvier_bas": {"f": "jungle", "fou": PREHISTO, "t": Color(1.42, 1.40, 0.90), "t2": Color(1.20, 1.24, 0.72), "tr": 0.70, "so": 0.05},
	"bananier": {"f": "banane", "fou": PREHISTO, "t2": Color(1.0, 0.96, 0.78), "tr": 0.70, "so": 0.05},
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
	if "nature" in OS.get_cmdline_user_args():
		for nom: String in REGLAGES_NATURE:
			arbre(nom, REGLAGES_NATURE[nom], NATURE, "nature")
		for nom: String in REGLAGES_PLANTES:
			plante(nom, REGLAGES_PLANTES[nom])
		cactus()
		quit()
		return
	if "prehisto" in OS.get_cmdline_user_args():
		for nom: String in REGLAGES_PREHISTO:
			arbre(nom, REGLAGES_PREHISTO[nom], PREHISTO, "prehisto")
		for nom: String in PLANTES_PREHISTO:
			plante(nom, PLANTES_PREHISTO[nom], PREHISTO, "prehisto")
		quit()
		return
	for nom: String in REGLAGES_ARBRES:
		arbre(nom, REGLAGES_ARBRES[nom])
	for nom: String in REGLAGES_ROCHERS:
		rocher(nom, REGLAGES_ROCHERS[nom])
	quit()


# ---------------------------------------------------------------- arbres
func arbre(nom: String, r: Dictionary, ou := ARBRES, debut_du_nom := "arbre") -> void:
	var modele: Node = load("res://sources/%s_%s.glb" % [debut_du_nom, nom]).instantiate()
	var racine := StaticBody3D.new()
	racine.name = nom.capitalize()
	racine.add_to_group("arbres", true)
	var espece := nom.get_slice("_", 0)        # bouleau_2 → bouleau
	racine.set_meta("espece", espece)
	if r.has("incassable"):
		racine.set_meta("incassable", true)

	var image: String = r.get("f", espece)
	var bois := ecorce(espece, r, ou)
	var fruits := noix() if r.has("fruit") else pomme()
	for v in 3:
		var debut: float = [0.0, FONDU_1[0], FONDU_2[0]][v]
		var fin: float = [FONDU_1[1], FONDU_2[1], 0.0][v]
		var milieu := [0.0, (FONDU_1[0] + FONDU_1[1]) / 2, (FONDU_2[0] + FONDU_2[1]) / 2, 0.0]
		ajoute(racine, modele, "bois_%d" % v, {"bois": bois}, milieu[v], milieu[v + 1] if v == 0 else 0.0)
		ajoute(racine, modele, "fruits_%d" % v, {"fruits": fruits}, milieu[v], milieu[v + 1])
		var f := ajoute(racine, modele, "feuilles_%d" % v, {
			"feuilles": feuillage(espece, image, v, r, r.get("fou", ou)),
			"mort": feuillage("mort", "mort", v, {"t2": Color(0.75, 0.72, 0.68), "t": Color(0.95, 0.92, 0.86), "tr": 0.0, "seuil": 0.25}, ARBRES),
			"lianes": feuillage("lianes", "liane", v, {"t2": Color(1.0, 0.96, 0.80), "tr": 0.5, "so": 0.10}, PREHISTO) if ou == PREHISTO else null,
			"seches": feuillage("seches", image, v, {"t": Color(0.98, 0.84, 0.62), "t2": Color(0.90, 0.84, 0.70), "tr": 0.08}, PREHISTO) if ou == PREHISTO else null,
		}, maxf(debut - 3.0, 0.0), fin + 3.0 if fin > 0.0 else 0.0)
		f.lod_bias = 100.0                 # les cartes de feuilles ne se simplifient pas toutes seules

	# Le tronc est solide : une suite de capsules le long de son axe.
	var axe: Array = JSON.parse_string(FileAccess.get_file_as_string("res://sources/%s_%s.json" % [debut_du_nom, nom])).axe
	for i in axe.size() - 1:
		var a := Vector3(axe[i][0], axe[i][1], axe[i][2])
		var b := Vector3(axe[i + 1][0], axe[i + 1][1], axe[i + 1][2])
		if b.y <= a.y or a.y > 3.2 or a.distance_to(b) > 1.2:
			continue
		var c := CapsuleShape3D.new()
		c.radius = (axe[i][3] + axe[i + 1][3]) / 2.0
		c.height = a.distance_to(b) + c.radius * 2.0
		var forme := CollisionShape3D.new()
		forme.name = "Tronc%d" % i
		forme.shape = c
		forme.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0)
		racine.add_child(forme)
	racine.set_meta("axe", axe)
	racine.set_meta("contour", contour(modele, axe))
	racine.set_script(load("res://monde/arbre.gd"))
	range_la_scene(racine, ou + nom + ".scn")
	modele.free()


## Le vrai tour du tronc, tous les 10 cm de haut et dans 32 directions : sert à placer les creux et la cassure.
func contour(modele: Node, axe: Array) -> PackedFloat32Array:
	var points: PackedVector3Array = (modele.get_node("bois_0") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var rayons := PackedFloat32Array()
	for etage in 22:
		var y := 0.2 + etage * 0.1
		var centre := milieu_du_tronc(axe, y)
		var somme := PackedFloat32Array()
		var combien := PackedFloat32Array()
		somme.resize(32)
		combien.resize(32)
		for p in points:
			if absf(p.y - y) < 0.07:
				var d := Vector2(p.x - centre.x, p.z - centre.z)
				if d.length() < centre.w * 1.55 and d.length() > centre.w * 0.45:
					var k := posmod(roundi(d.angle() / TAU * 32.0), 32)
					somme[k] += d.length()
					combien[k] += 1.0
		for k in 32:
			rayons.append(somme[k] / combien[k] if combien[k] > 0.0 else centre.w)
	return rayons


func milieu_du_tronc(axe: Array, y: float) -> Vector4:
	for i in axe.size() - 1:
		if axe[i + 1][1] >= y and axe[i][1] <= y:
			var f: float = (y - axe[i][1]) / maxf(axe[i + 1][1] - axe[i][1], 0.001)
			return Vector4(lerpf(axe[i][0], axe[i + 1][0], f), y, lerpf(axe[i][2], axe[i + 1][2], f), lerpf(axe[i][3], axe[i + 1][3], f))
	var b: Array = axe[axe.size() - 1]
	return Vector4(b[0], y, b[2], b[3])


func ecorce(nom: String, r: Dictionary, ou := ARBRES) -> ShaderMaterial:
	var m := matiere("ecorce")
	var rou: String = r.get("rou", ou)
	m.set_shader_parameter("couleur", load(ou + "ecorce_%s.webp" % r.e))
	m.set_shader_parameter("relief", load(rou + "ecorce_%s_relief.png" % r.r))
	m.set_shader_parameter("orm", load(rou + "ecorce_%s_orm.webp" % r.r))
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


func noix() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.155, 0.07)
	m.roughness = 0.75
	return garde(m, "noix")


# ---------------------------------------------------------------- plantes des biomes
## Trois formes seules (près, moyen, loin), sans corps solide : le jeu en pose des milliers d'un coup.
func plante(nom: String, r: Dictionary, ou := NATURE, debut_du_nom := "nature") -> void:
	var modele: Node = load("res://sources/%s_%s.glb" % [debut_du_nom, nom]).instantiate()
	for v in 3:
		var source := (modele.get_node("feuilles_%d" % v) as MeshInstance3D).mesh as ArrayMesh
		var forme := ArrayMesh.new()
		var m := feuillage("des_pres_" + nom, r.f, -1, r, r.get("fou", NATURE))      # « plante_fleurs » est déjà la matière des fleurs des rochers
		for i in source.get_surface_count():
			forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(i))
			forme.surface_set_material(forme.get_surface_count() - 1, m)
		if v == 0 and modele.has_node("bois_0"):
			var bois := (modele.get_node("bois_0") as MeshInstance3D).mesh
			forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bois.surface_get_arrays(0))
			forme.surface_set_material(forme.get_surface_count() - 1, load(MATIERES + ("ecorce_hetre.tres" if ou == NATURE else "ecorce_cycas.tres" if nom != "bananier" else "ecorce_jungle.tres")))
		var c := ou + "%s_%d.res" % [nom, v]
		print(c, " ", ResourceSaver.save(forme, c, ResourceSaver.FLAG_COMPRESS), " ", forme.surface_get_array_index_len(0) / 3, " triangles")
	modele.free()


## Le cactus est solide, mais on ne l'abat pas : il ne donne pas de planches.
func cactus() -> void:
	var modele: Node = load("res://sources/nature_cactus.glb").instantiate()
	var racine := StaticBody3D.new()
	racine.name = "Cactus"
	racine.set_meta("espece", "cactus")
	ajoute(racine, modele, "bois_0", {"bois": ecorce("cactus", {"e": "cactus", "r": "cotes", "m": 0.0, "h": 0.1}, NATURE)}, 0.0, 0.0).name = "Cactus"
	for f: Array in [[0.0, 2.9, 0.0, 0.18], [0.46, 2.6, 0.15, 0.12], [-0.42, 2.5, -0.06, 0.12]]:
		var c := CapsuleShape3D.new()
		c.radius = f[3]
		c.height = f[1] if f[0] == 0.0 else 1.5
		var n := CollisionShape3D.new()
		n.name = "Solide%d" % racine.get_child_count()
		n.shape = c
		n.position = Vector3(f[0], f[1] - c.height / 2.0, f[2])
		racine.add_child(n)
	range_la_scene(racine, NATURE + "cactus.scn")
	modele.free()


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
