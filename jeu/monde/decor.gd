class_name Decor
## Donne un arbre ou un rocher prêt à poser. Les modèles sont dans decor/ (fabriqués par outils/assemble.gd).

const ARBRES := ["chene", "erable", "bouleau", "saule", "cerisier", "pommier", "vieux", "dore"]
const ROCHERS := ["moussu", "bloc", "dalles", "dressee", "galets", "fleuri", "arche", "piton"]

static var _scenes := {}                # déjà chargées : on ne les relit pas sur le disque


static func tous() -> Array:
	return ARBRES + ROCHERS


static func chemin(espece: String) -> String:
	if espece in ARBRES:
		return "res://decor/arbres/%s.scn" % espece
	return "res://decor/rochers/%s.scn" % espece


static func garde(espece: String, scene: PackedScene) -> void:
	_scenes[espece] = scene


static func cree(espece: String) -> StaticBody3D:
	if not _scenes.has(espece):
		_scenes[espece] = load(chemin(espece))
	return _scenes[espece].instantiate()


## Pose un arbre ou un rocher dans le monde. tourne : en degrés.
static func pose(parent: Node3D, espece: String, place: Vector3, tourne := 0.0, taille := 1.0) -> StaticBody3D:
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
	return objet
