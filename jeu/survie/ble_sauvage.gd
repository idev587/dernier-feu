class_name BleSauvage
extends Node3D
## Des carrés de blé sauvage dans les plaines : c'est là qu'on trouve ses premières graines.

const PLAQUES := 46                     # combien de carrés de blé sur l'île
const PAR_PLAQUE := 46
const VUE := 150.0
const REPOUSSE := 15.0 * 60.0

var places: Array[Vector3] = []
var _formes: Array[Transform3D] = []
var _coupes := {}                       # numéro → heure où il repousse
var _groupes: Array[MultiMeshInstance3D] = []
var _tour := 0.0


func _ready() -> void:
	name = "BleSauvage"
	var h := RandomNumberGenerator.new()
	h.seed = 77
	var essais := 0
	while _groupes.size() < PLAQUES and essais < 40000:
		essais += 1
		var x := h.randf_range(-1100, 1100)
		var z := h.randf_range(-1100, 1100)
		if _groupes.size() < 3:                    # quelques carrés pas trop loin de l'arrivée
			var a := h.randf() * TAU
			var d := h.randf_range(45, 190)
			x = Carte.arrivee.x + cos(a) * d
			z = Carte.arrivee.z + sin(a) * d
		if convient(x, z) and _groupes.all(func(g: Node3D) -> bool: return Vector2(g.position.x - x, g.position.z - z).length() > 60.0):
			plaque(x, z, h)


## Une plaine : à découvert, presque plate, au sec, sans neige ni rocher.
static func convient(x: float, z: float) -> bool:
	for d: Vector2 in [Vector2.ZERO, Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6)]:
		var y := Carte.hauteur(x + d.x, z + d.y)
		if y < 3.0 or Carte.eau(x + d.x, z + d.y) > y - 0.3 or Carte.normale(x + d.x, z + d.y).y < 0.965:
			return false
		if Carte.sous_bois(x + d.x, z + d.y) > 0.22 or Carte.neige(x + d.x, z + d.y) > 0.05 or Carte.lieu(x + d.x, z + d.y, 3) > 0.15:
			return false
		if Carte.sous_les_arbres(x + d.x, z + d.y) > 0.5 or Carte.sable(x + d.x, z + d.y) > 0.25:
			return false
	return true


func plaque(x: float, z: float, h: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.forme("plant_ble")
	mm.instance_count = PAR_PLAQUE
	var milieu := Vector3(x, Carte.hauteur(x, z), z)
	for i in PAR_PLAQUE:
		var a := h.randf() * TAU
		var d := sqrt(h.randf()) * 2.9
		var p := Vector3(x + cos(a) * d * 1.3, 0, z + sin(a) * d)
		p.y = Carte.hauteur(p.x, p.z) - 0.03
		var t := Transform3D(Basis(Vector3.UP, h.randf() * TAU).scaled(Vector3(1.25, 1.0, 1.25) * h.randf_range(0.78, 1.08)), p - milieu)
		mm.set_instance_transform(i, t)
		places.append(p)
		_formes.append(t)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = milieu
	n.visibility_range_end = VUE
	n.lod_bias = 1.0
	add_child(n)
	_groupes.append(n)


func devant(yeux: Vector3, sens: Vector3, portee: float, tolere := 0.12) -> Dictionary:
	var meilleur := {}
	for g in _groupes.size():
		if _groupes[g].position.distance_to(yeux) > 12.0:
			continue
		for i in range(g * PAR_PLAQUE, (g + 1) * PAR_PLAQUE):
			var vers := places[i] + Vector3.UP * 0.55 - yeux
			var loin := vers.dot(sens)
			if _coupes.has(i) or loin < 0.2 or Vector2(vers.x, vers.z).length() > portee:
				continue
			var ecart := (vers - sens * loin).length() - 0.40
			if ecart < tolere and (meilleur.is_empty() or ecart < meilleur.ecart):
				meilleur = {"espece": "ble_sauvage", "place": places[i], "numero": i, "ecart": ecart}
	return meilleur


func autour(milieu: Vector3, rayon: float) -> Array:
	var l := []
	for g in _groupes.size():
		if _groupes[g].position.distance_to(milieu) < 12.0:
			for i in range(g * PAR_PLAQUE, (g + 1) * PAR_PLAQUE):
				if not _coupes.has(i) and Vector2(places[i].x - milieu.x, places[i].z - milieu.z).length() < rayon:
					l.append(i)
	return l


func coupe(i: int) -> bool:
	if _coupes.has(i):
		return false
	_coupes[i] = Partie.temps + REPOUSSE
	montre(i)
	return true


func montre(i: int) -> void:
	var t := _formes[i]
	if _coupes.has(i):
		t.basis = Basis.from_scale(Vector3.ONE * 0.0001)
	_groupes[i / PAR_PLAQUE].multimesh.set_instance_transform(i % PAR_PLAQUE, t)


## Une construction par-dessus : ce blé ne repoussera pas.
func batit(place: Vector3, rayon: float) -> void:
	for i: int in autour(place, rayon):
		_coupes[i] = INF
		montre(i)


func suis(yeux: Vector3) -> void:
	if Partie.temps < _tour:
		return
	_tour = Partie.temps + 5.0
	for i: int in _coupes.keys():
		if _coupes[i] < Partie.temps and places[i].distance_to(yeux) > 25.0:
			_coupes.erase(i)
			montre(i)
