class_name Lointains
extends Node3D
## Les arbres vus de loin : un carré par arbre, avec sa photo prise sous le bon angle (outils/lointains.gd les photographie).

const ESPECES := ["geant", "sequoia", "jungle_1", "jungle_2", "elance", "arborescente_1", "arborescente_2", "cycas_1", "cycas_2",
	"cocotier_1", "cocotier_2", "paletuvier_1", "paletuvier_2", "chene", "hetre", "vieux", "erable", "dore", "bouleau", "saule", "aride",
	"buisson", "cycas_bas", "fougere_geante", "bananier", "paletuvier_bas", "roseaux", "hibiscus"]
const PETITS := ["buisson", "cycas_bas", "fougere_geante", "bananier", "paletuvier_bas", "roseaux", "hibiscus"]
const PARCELLE := 128.0

var _vegetation: Vegetation
var _grands: ShaderMaterial


func _init(v: Vegetation = null) -> void:
	_vegetation = v


func _ready() -> void:
	name = "Lointains"
	var formats: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://monde/carte/formats.json"))
	var liste: Array[Vector4] = []
	for e: String in ESPECES:
		liste.append(Vector4(formats[e][0], formats[e][1], formats[e][2], formats[e][3]))

	_grands = matiere(liste, Vector2(46, 54), Vector2(100000, 100001))
	var petits := matiere(liste, Vector2(48, 58), Vector2(640, 800))

	var arbres := {}                        # parcelle → liste de [espèce, transformation, plant]
	for p in _vegetation.plants:
		range_dans(arbres, p.espece, p.place, p.angle, p.taille, p)
	pose(arbres, _grands, 0.0)

	var buissons := {}
	for e: String in PETITS:
		ajoute(buissons, e)
	pose(buissons, petits, 800.0 + PARCELLE)


func matiere(formats: Array[Vector4], debut: Vector2, fin: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/lointain.gdshader")
	m.set_shader_parameter("photos_a", load("res://decor/loin_a/couleur.webp"))
	m.set_shader_parameter("photos_b", load("res://decor/loin_b/couleur.webp"))
	m.set_shader_parameter("pentes", load("res://decor/loin_a/pentes.webp"))
	m.set_shader_parameter("formats", formats)
	m.set_shader_parameter("debut", debut)
	var plus_loin: Array[float] = []
	for e: String in ESPECES:
		plus_loin.append(Vegetation.PLUS_LOIN.get(e, 1.0))
	m.set_shader_parameter("plus_loin", plus_loin)
	m.set_shader_parameter("fin", fin)
	m.set_shader_parameter("soleil", Nuages.vers_le_soleil())
	return m


func ajoute(parcelles: Dictionary, espece: String) -> void:
	var o := Carte.objets(espece)
	var combien := {}                       # le même numéro que dans Vegetation._plan_buissons
	for i in range(0, o.size(), 5):
		var place := Vector3(o[i], o[i + 1], o[i + 2])
		var c := _vegetation.case(place)
		combien[c] = combien.get(c, -1) + 1
		range_dans(parcelles, espece, place, deg_to_rad(o[i + 3]), o[i + 4], [c, espece, combien[c]])


## La photo d'un arbre planté par le joueur : un petit groupe rien que pour lui.
func ajoute_un_arbre(p: Vegetation.Plant) -> void:
	var seul := {}
	range_dans(seul, p.espece, p.place, p.angle, p.taille, p)
	pose(seul, _grands, 0.0)


func range_dans(parcelles: Dictionary, espece: String, place: Vector3, angle: float, taille: float, plant: Variant) -> void:
	var c := Vector2i(floori(place.x / PARCELLE), floori(place.z / PARCELLE))
	if not parcelles.has(c):
		parcelles[c] = []
	parcelles[c].append([ESPECES.find(espece), Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * taille), place), plant])


func pose(parcelles: Dictionary, m: ShaderMaterial, portee: float) -> void:
	var carre := QuadMesh.new()
	carre.size = Vector2(2, 2)
	for c: Vector2i in parcelles:
		var l: Array = parcelles[c]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = carre
		mm.instance_count = l.size()
		var boite := AABB(l[0][1].origin, Vector3.ZERO)
		for i in l.size():
			var t: Transform3D = l[i][1]
			mm.set_instance_transform(i, t)
			var donnees := Color(l[i][0], 1.0, fposmod(t.origin.x * 0.137 + t.origin.z * 0.291, 1.0), 0.0)
			mm.set_instance_custom_data(i, donnees)
			boite = boite.expand(t.origin)
			if l[i][2] is Vegetation.Plant:
				l[i][2].photo = mm
				l[i][2].numero = i
			else:
				_vegetation.photos_des_buissons[l[i][2]] = [mm, i, donnees]
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = m
		n.custom_aabb = AABB(boite.position - Vector3(9, 2, 9), boite.size + Vector3(18, 48, 18))
		n.visibility_range_end = portee
		add_child(n)


# ---------------------------------------------------------------- partagé avec l'outil qui prend les photos
## La direction d'où la photo (i, j) a été prise. Les 64 angles couvrent tout ce qui est au-dessus de l'horizon.
static func direction(i: int, j: int, cote: int) -> Vector3:
	var e := Vector2(i, j) / (cote - 1.0) * 2.0 - Vector2.ONE
	var p := Vector2(e.x + e.y, e.x - e.y) * 0.5
	return Vector3(p.x, 1.0 - absf(p.x) - absf(p.y), p.y).normalized()


## La droite et le haut de la photo, pour cette direction.
static func repere(d: Vector3) -> Basis:
	var x := (Vector3(0, 0, -1) if d.y > 0.999 else Vector3.UP).cross(d).normalized()
	return Basis(x, d.cross(x), d)
