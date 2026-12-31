class_name Gisements
extends Node3D
## Où il y a du fer sur l'île : sur les pentes du volcan, des pics et dans les hautes terres. Toujours aux mêmes endroits.

const PAS := 34.0                       # on essaie un endroit tous les 34 m

var tous: Array[Gisement] = []
var _tour := 0.0

static var _solides := {}


static func forme_solide(nom := "gisement") -> ConvexPolygonShape3D:
	if not _solides.has(nom):
		_solides[nom] = Modeles.forme(nom).create_convex_shape(true, true) if nom == "gisement" else dome()
	return _solides[nom]


## La météorite a des éclats tout autour : sa forme solide, c'est juste la grosse pierre du milieu.
static func dome() -> ConvexPolygonShape3D:
	var p := PackedVector3Array()
	for h: Vector2 in [Vector2(-0.2, 1.0), Vector2(0.5, 0.95), Vector2(0.95, 0.62), Vector2(1.2, 0.2)]:
		for k in 9:
			p.append(Vector3(cos(k * TAU / 9.0) * h.y, h.x, sin(k * TAU / 9.0) * h.y))
	var f := ConvexPolygonShape3D.new()
	f.points = p
	return f


func _ready() -> void:
	name = "Gisements"
	var h := RandomNumberGenerator.new()
	h.seed = 4217
	for j in range(-38, 39):
		for i in range(-38, 39):
			var x := (i + h.randf_range(-0.42, 0.42)) * PAS
			var z := (j + h.randf_range(-0.42, 0.42)) * PAS
			var chance := h.randf()
			var tourne := h.randf() * TAU
			var taille := h.randf_range(0.80, 1.25)
			if chance < envie(x, z):
				pose(Vector3(x, Carte.hauteur(x, z), z), tourne, taille)


## Combien cet endroit a de chances d'avoir du fer, de 0 à 1.
func envie(x: float, z: float) -> float:
	var y := Carte.hauteur(x, z)
	var n := Carte.normale(x, z).y
	if y < 6.0 or n < 0.62 or Carte.eau(x, z) > y - 0.5:
		return 0.0
	if Carte.lieu(x, z, 3) > 0.15:                                             # pas au milieu d'un sentier
		return 0.0
	var volcan := Carte.lieu(x, z, 1)
	var rouge := Carte.lieu(x, z, 2)
	var pente := smoothstep(0.985, 0.90, n)
	return maxf(maxf(volcan, rouge) * 0.42, maxf(smoothstep(52.0, 95.0, y) * 0.30, pente * smoothstep(24.0, 40.0, y) * 0.26))


func pose(place: Vector3, tourne: float, taille: float) -> void:
	var g := Gisement.new()
	g.numero = tous.size()
	g.taille = taille
	var n := Carte.normale(place.x, place.z).lerp(Vector3.UP, 0.45).normalized()
	var x := n.cross(Vector3.BACK).normalized()
	g.transform = Transform3D(Basis(x, n, x.cross(n)) * Basis(Vector3.UP, tourne), place - n * 0.12)
	tous.append(g)
	add_child(g)


func _process(delta: float) -> void:
	_tour -= delta
	if _tour > 0.0:
		return
	_tour = 4.0
	for g in tous:
		if g.reste <= 0 and g.retour < Partie.temps:
			g.reste = Gisement.SOLIDITE
			g.montre()


func donnees() -> Array:
	return tous.filter(func(g: Gisement) -> bool: return g.reste < Gisement.SOLIDITE).map(func(g: Gisement) -> Array: return [g.numero, g.reste, g.retour])


func reprend(l: Array) -> void:
	for d: Array in l:
		if d[0] < tous.size():
			tous[d[0]].reste = d[1]
			tous[d[0]].retour = d[2]
			tous[d[0]].montre()
