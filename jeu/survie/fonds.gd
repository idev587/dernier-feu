class_name Fonds
extends Node3D
## Ce qui attend au fond de l'eau : des huîtres (coquilles et perles) et quelques coffres engloutis. Toujours aux mêmes endroits.

const PAS := 26.0
const HUITRES := 240
const COFFRES := 9
const RETOUR := 20.0 * 60.0
const RETOUR_COFFRE := 60.0 * 60.0

# Ce qu'il y a dans un coffre englouti : [objet, minimum, maximum, chance]
const TRESOR := [["cristal", 3, 6, 1.0], ["perle", 1, 3, 0.8], ["lingot", 4, 9, 0.8], ["vieux_plan", 1, 1, 0.75], ["resine", 3, 6, 0.6], ["silex", 10, 20, 0.6]]


## Une huître ou un coffre, posé au fond.
class Trouvable extends StaticBody3D:
	var coffre := false
	var numero := 0
	var retour := 0.0                   # à quelle heure de jeu il est de nouveau plein
	var modele: MeshInstance3D

	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		modele = Modeles.pose(self, "coffre" if coffre else "huitre")
		modele.visibility_range_end = 75.0
		if coffre:
			modele.set_instance_shader_parameter("mouille", 0.8)
		var f := CollisionShape3D.new()
		if coffre:
			f.shape = Pieces.solides("coffre")[0][0]
			f.transform = Pieces.solides("coffre")[0][1]
		else:
			var b := BoxShape3D.new()
			b.size = Vector3(0.95, 0.34, 0.80)
			f.shape = b
			f.position.y = 0.16
		add_child(f)
		montre()

	func plein() -> bool:
		return retour <= Partie.temps

	func montre() -> void:
		if not coffre:
			modele.scale = Vector3(1, 1 if plein() else 0.42, 1)      # vide, elle est refermée

	func texte() -> String:
		if not plein():
			return "Déjà ouvert" if coffre else ""
		return "Ouvrir le coffre englouti" if coffre else "Ouvrir l'huître"


var partie: Partie
var tous: Array[Trouvable] = []
var _tour := 0.0


func _ready() -> void:
	name = "Fonds"
	var h := RandomNumberGenerator.new()
	h.seed = 90210
	var places := []
	var creux := []
	for j in range(-50, 51):
		for i in range(-50, 51):
			var x := (i + h.randf_range(-0.4, 0.4)) * PAS
			var z := (j + h.randf_range(-0.4, 0.4)) * PAS
			var y := Carte.hauteur(x, z)
			var fond := Carte.eau(x, z) - y
			if fond > 1.9 and fond < 7.5 and Carte.normale(x, z).y > 0.80 and Carte.lieu(x, z, 0) < 0.3:
				places.append(Vector3(x, y, z))
			if fond > 4.0 and fond < 11.0 and Carte.normale(x, z).y > 0.86:
				creux.append(Vector3(x, y, z))
	# les huîtres d'abord dans l'eau douce, puis le long des côtes, de façon régulière
	var saut := maxf(float(places.size()) / HUITRES, 1.0)
	var k := 0.0
	while int(k) < places.size():
		pose(places[int(k)], h.randf() * TAU, false)
		k += saut
	saut = maxf(float(creux.size()) / COFFRES, 1.0)
	k = saut * 0.5
	while int(k) < creux.size():
		pose(creux[int(k)], h.randf() * TAU, true)
		k += saut


func pose(place: Vector3, tourne: float, coffre: bool) -> void:
	var t := Trouvable.new()
	t.coffre = coffre
	t.numero = tous.size()
	var n := Carte.normale(place.x, place.z)
	var x := n.cross(Vector3.BACK).normalized()
	t.transform = Transform3D(Basis(x, n, x.cross(n)) * Basis(Vector3.UP, tourne), place - n * (0.14 if coffre else 0.04))
	tous.append(t)
	add_child(t)


func ouvre(t: Trouvable) -> void:
	if not t.plein():
		return
	t.retour = Partie.temps + (RETOUR_COFFRE if t.coffre else RETOUR)
	t.montre()
	var place := t.global_position + t.global_basis.y * 0.35
	Sons.joue(self, "coquille" if not t.coffre else "ouvre", place, -6.0, randf_range(0.92, 1.06))
	bulles(place)
	if t.coffre:
		for l: Array in TRESOR:
			if randf() < l[3]:
				partie.gagne(l[0], randi_range(l[1], l[2]), place, Vector3.UP, true, true)
		partie.a_fait("tresor", 3)
		partie.tableau.annonce("Coffre englouti", "Il était là depuis longtemps")
		Sons.joue_ici(self, "trouvaille", -9.0)
		return
	partie.gagne("coquille", randi_range(2, 4), place, Vector3.UP)
	if randf() < 0.30 * partie.progres.chance():
		partie.gagne("perle", 1, place, Vector3.UP, true, true)
		partie.chiffres.trouvaille("perle")
		Sons.joue_ici(self, "trouvaille", -10.0)
	partie.a_fait("coquillage")


## Une grappe de bulles qui montent.
func bulles(place: Vector3, combien := 26) -> void:
	var g := Effets.grains(partie.monde, place, combien, 2.2, bulle())
	Effets.regle(g, {"boite": Vector3(0.12, 0.05, 0.12), "direction": Vector3.UP, "ouverture": 0.35, "vitesse": Vector2(0.4, 1.4), "taille": Vector2(0.4, 1.5), "gravite": -1.4, "frein": 1.2, "rebond": 0.0, "epaisseur": -100.0})


static var _bulle: SphereMesh

static func bulle() -> Mesh:
	if _bulle == null:
		_bulle = SphereMesh.new()
		_bulle.radius = 0.0075
		_bulle.height = 0.015
		_bulle.radial_segments = 14
		_bulle.rings = 7
		var m := ShaderMaterial.new()
		m.shader = preload("res://survie/bulle.gdshader")
		_bulle.material = m
	return _bulle


func _process(delta: float) -> void:
	_tour -= delta
	if _tour > 0.0:
		return
	_tour = 5.0
	for t in tous:
		if t.retour > 0.0 and t.plein():
			t.retour = 0.0
			t.montre()


func donnees() -> Array:
	return tous.filter(func(t: Trouvable) -> bool: return not t.plein()).map(func(t: Trouvable) -> Array: return [t.numero, t.retour])


func reprend(l: Array) -> void:
	for d: Array in l:
		if d[0] < tous.size():
			tous[d[0]].retour = d[1]
			tous[d[0]].montre()
