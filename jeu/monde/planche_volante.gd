class_name PlancheVolante
extends MeshInstance3D
## Une petite planche (ou une pierre, des baies...) qui jaillit, reste un instant en l'air, puis file dans le sac.
## Quand elle arrive : un petit « toc », et le compte monte en bas à droite.

const JAILLIT := 0.30                   # secondes en l'air avant d'être aspirée
const ASPIRE := 0.34

signal arrivee

var elan: Vector3
var tour: Vector3
var temps := 0.0
var rang := 0                           # la énième du même coup : chaque « toc » est un peu plus haut
var son := "doux"
var _place: Vector3

static var _forme: ArrayMesh
static var en_vol := 0


static func lance(parent: Node, place: Vector3, dehors: Vector3, retard: float, objet := "planche", rang_ := 0) -> PlancheVolante:
	var p := PlancheVolante.new()
	var f := Objets.fiche(objet)
	p.mesh = Modeles.forme(f.modele, f.get("teinte", Color.WHITE)) if f.has("modele") else forme()
	p.rang = rang_
	p.son = "bois" if objet == "planche" else "pierre" if objet in ["pierre", "silex", "minerai", "cristal", "etoile", "coquille", "lingot", "charbon"] else "doux"
	var cote := dehors.cross(Vector3.UP).normalized()
	p.elan = dehors * randf_range(0.9, 1.9) + Vector3.UP * randf_range(1.5, 2.7) + cote * randf_range(-1.5, 1.5)
	p.tour = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-12, 12))
	p.temps = -retard
	p.visible = false
	p._place = place + dehors * 0.05
	parent.add_child(p)
	p.global_position = p._place
	p.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	return p


## Une planche aux arêtes légèrement rabotées.
static func forme() -> Mesh:
	if _forme == null:
		var l := Vector3(0.100, 0.0075, 0.026)         # demi-longueur, demi-épaisseur, demi-largeur
		var r := 0.0014
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_smooth_group(-1)
		for face in 3:
			for sens: float in [-1.0, 1.0]:
				var a := Vector3.ZERO
				a[face] = sens
				var u := Vector3.ZERO
				u[(face + 1) % 3] = 1.0
				var v := a.cross(u)
				carre(s, a, u, v, l, r)
		# Les douze arêtes coupées en biais.
		for face in 3:
			for i: float in [-1.0, 1.0]:
				for j: float in [-1.0, 1.0]:
					var a := Vector3.ZERO
					a[(face + 1) % 3] = i
					var b := Vector3.ZERO
					b[(face + 2) % 3] = j
					var t := Vector3.ZERO
					t[face] = l[face] - r
					var p := a * (l[(face + 1) % 3]) + b * (l[(face + 2) % 3] - r)
					var q := a * (l[(face + 1) % 3] - r) + b * (l[(face + 2) % 3])
					var quatre := [p - t, p + t, q + t, q - t]
					if (quatre[1] - quatre[0]).cross(quatre[2] - quatre[0]).dot(a + b) > 0.0:
						quatre.reverse()
					for k in [0, 1, 2, 0, 2, 3]:
						s.set_normal((a + b).normalized())
						s.add_vertex(quatre[k])
		# Et les huit coins.
		for i in 8:
			var a := Vector3(-1.0 if i & 1 else 1.0, -1.0 if i & 2 else 1.0, -1.0 if i & 4 else 1.0)
			var trois := []
			for face in 3:
				var p := l - Vector3.ONE * r
				p[face] = l[face]
				trois.append(p * a)
			if (trois[1] - trois[0]).cross(trois[2] - trois[0]).dot(a) > 0.0:
				trois.reverse()
			for p: Vector3 in trois:
				s.set_normal(a.normalized())
				s.add_vertex(p)
		var bois := ShaderMaterial.new()
		bois.shader = preload("res://monde/effets/bois.gdshader")
		_forme = s.commit()
		_forme.surface_set_material(0, bois)
	return _forme


static func carre(s: SurfaceTool, a: Vector3, u: Vector3, v: Vector3, l: Vector3, r: float) -> void:
	var bord := Vector3(l.x - r, l.y - r, l.z - r)
	var c := a * l
	var points := [c - u * bord - v * bord, c + u * bord - v * bord, c + u * bord + v * bord, c - u * bord + v * bord]
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(a) > 0.0:
		points.reverse()
	for k in [0, 1, 2, 0, 2, 3]:
		s.set_normal(a)
		s.add_vertex(points[k])


func _enter_tree() -> void:
	en_vol += 1


func _exit_tree() -> void:
	en_vol -= 1


func _process(delta: float) -> void:
	temps += delta
	if temps < 0.0:
		return
	visible = true
	elan.y -= 7.5 * delta
	elan *= 1.0 - 1.4 * delta
	_place += elan * delta
	var f := clampf((temps - JAILLIT) / ASPIRE, 0.0, 1.0)
	var camera := get_viewport().get_camera_3d()
	if f >= 1.0 or camera == null:
		Sons.joue_ici(self, "pop_%s_%d" % [son, randi_range(1, 3)], -17.0, minf(0.92 + 0.055 * rang, 1.6) * randf_range(0.98, 1.02))
		arrivee.emit()
		queue_free()
		return
	var poche := camera.global_transform * Vector3(0.10, -0.46, -0.34)
	global_position = _place.lerp(poche, f * f * (2.2 - 1.2 * f))
	rotation += tour * delta
	# elle grossit en jaillissant, et rapetisse en entrant dans le sac
	scale = Vector3.ONE * lerpf(0.45, 0.82 if son == "bois" else 1.05, smoothstep(0.0, 0.12, temps)) * lerpf(1.0, 0.42, f * f)
