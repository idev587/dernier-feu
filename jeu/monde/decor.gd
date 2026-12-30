class_name Decor
## Donne un arbre ou un rocher prêt à poser. Les modèles sont dans decor/ (fabriqués par outils/assemble.gd).

const ARBRES := ["chene", "erable", "bouleau", "saule", "cerisier", "pommier", "vieux", "dore"]
const NATURE := ["hetre", "jacaranda", "acacia", "palmier_1", "palmier_2", "aride", "cactus"]
const PREHISTO := ["geant", "sequoia", "jungle_1", "jungle_2", "elance", "arborescente_1", "arborescente_2", "cycas_1", "cycas_2", "cocotier_1", "cocotier_2", "paletuvier_1", "paletuvier_2"]
const ROCHERS := ["moussu", "bloc", "dalles", "dressee", "galets", "fleuri", "arche", "piton"]

# Les bouleaux poussent par trois : trois arbres séparés, qu'on abat un par un.
const TOUFFE_DE_BOULEAUX := {"bouleau_1": Vector3.ZERO, "bouleau_2": Vector3(0.50, 0, 0.25), "bouleau_3": Vector3(-0.30, 0, 0.46)}

static var _scenes := {}                # déjà chargées : on ne les relit pas sur le disque


## Les fichiers à charger pour une liste d'espèces.
static func fichiers(especes: Array) -> Array:
	var l := []
	for e: String in especes:
		if e == "bouleau":
			l.append_array(TOUFFE_DE_BOULEAUX.keys())
		else:
			l.append(e)
	return l


static func chemin(espece: String) -> String:
	if espece in ARBRES or espece in TOUFFE_DE_BOULEAUX:
		return "res://decor/arbres/%s.scn" % espece
	if espece in NATURE:
		return "res://decor/nature/%s.scn" % espece
	if espece in PREHISTO:
		return "res://decor/prehisto/%s.scn" % espece
	return "res://decor/rochers/%s.scn" % espece


static func garde(espece: String, scene: PackedScene) -> void:
	_scenes[espece] = scene


static func cree(espece: String) -> StaticBody3D:
	if not _scenes.has(espece):
		_scenes[espece] = load(chemin(espece))
	return _scenes[espece].instantiate()


## Pose un arbre ou un rocher dans le monde. tourne : en degrés.
static func pose(parent: Node3D, espece: String, place: Vector3, tourne := 0.0, taille := 1.0) -> void:
	if espece == "bouleau":
		for b: String in TOUFFE_DE_BOULEAUX:
			var ecart: Vector3 = TOUFFE_DE_BOULEAUX[b] * taille
			pose(parent, b, place + ecart.rotated(Vector3.UP, deg_to_rad(tourne)), tourne, taille)
		return

	var objet := cree(espece)
	objet.position = place
	objet.rotation.y = deg_to_rad(tourne)
	objet.scale = Vector3.ONE * taille
	parent.add_child(objet)

	# Une « graine » par arbre : ses propres teintes, et il ne bouge pas en même temps que son voisin.
	var graine := fposmod(place.x * 0.137 + place.z * 0.291, 1.0)
	for n in objet.get_children():
		if n is MeshInstance3D:
			n.set_instance_shader_parameter("graine", graine)
