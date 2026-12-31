class_name PlancheVolante
extends MeshInstance3D
## Une petite planche (ou une pierre, des baies...) qui saute et file vers le joueur : on voit ce qu'on vient de gagner.

const DUREE := 0.62

var depart: Vector3
var elan: Vector3
var tour: Vector3
var temps := 0.0

static var _forme: ArrayMesh


static func lance(parent: Node, place: Vector3, dehors: Vector3, retard: float, objet := "planche") -> void:
	var p := PlancheVolante.new()
	var f := Objets.fiche(objet)
	p.mesh = Modeles.forme(f.modele, f.get("teinte", Color.WHITE)) if f.has("modele") else forme()
	p.depart = place + dehors * 0.05
	p.elan = (dehors + Vector3.UP * randf_range(0.35, 0.80) + dehors.cross(Vector3.UP) * randf_range(-0.8, 0.8)) * randf_range(0.9, 1.3)
	p.tour = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-9, 9))
	p.temps = -retard
	p.visible = false
	parent.add_child(p)
	p.global_position = p.depart
	p.rotation = Vector3(randf() * TAU, randf() * TAU, 0)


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


func _process(delta: float) -> void:
	temps += delta
	if temps < 0.0:
		return
	visible = true
	var f := temps / DUREE
	if f >= 1.0:
		queue_free()
		return
	var camera := get_viewport().get_camera_3d()
	var poche := camera.global_transform * Vector3(0.12, -0.50, -0.30)
	var vole := depart + elan * temps + Vector3.DOWN * 2.4 * temps * temps
	global_position = vole.lerp(poche, smoothstep(0.12, 1.0, f))
	rotation += tour * delta
	scale = Vector3.ONE * lerpf(1.0, 0.50, smoothstep(0.25, 0.85, f))
