extends SceneTree
## Des rideaux de lianes qui pendent des falaises et des arches. Chaque liane part d'un rebord de la pierre et tombe en suivant
## sa forme : elle s'appuie sur ce qui dépasse, et pend dans le vide sous un surplomb.
##   gd -s res://outils/rideaux.gd   → decor/flore/rideau_<rocher>.res (posés par monde/carte/scans.gd)

#              lianes par mètre, longueur (m), deux faces ?
const PIERRES := {"paroi_a_0": [2.6, Vector2(1.2, 2.8), false], "paroi_c_0": [2.4, Vector2(2.0, 6.5), false], "falaise_ocre_0": [1.6, Vector2(2.0, 5.0), false],
	"arche_geante_0": [1.7, Vector2(2.5, 9.0), true], "arche_geante_1": [1.7, Vector2(2.5, 9.0), true], "arche_geante_2": [1.7, Vector2(2.5, 9.0), true],
	"surplomb_0": [1.3, Vector2(2.0, 6.0), true], "surplomb_1": [1.3, Vector2(2.0, 6.0), true], "surplomb_2": [1.3, Vector2(2.0, 6.0), true]}
const M := 0.25                          # finesse du relevé de la pierre

var h := RandomNumberGenerator.new()


func _initialize() -> void:
	fais()


func fais() -> void:
	await process_frame
	for nom: String in PIERRES:
		var chemin := ""
		for d in ["falaises", "geants", "rocs"]:
			if ResourceLoader.exists("res://decor/%s/%s.scn" % [d, nom]):
				chemin = "res://decor/%s/%s.scn" % [d, nom]
		var modele: Node = load(chemin).instantiate()
		var forme: Mesh = modele.get_node("Pierre").mesh
		h.seed = hash(nom)
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r: Array = PIERRES[nom]
		var n := 0
		for face in ([1.0, -1.0] if r[2] else [1.0]):
			n += rideau(s, releve(forme, face), forme.get_aabb(), face, r[0], r[1])
		s.generate_tangents()
		var m := s.commit()
		print(nom, "  ", n, " lianes, ", m.surface_get_array_len(0) / 3, " triangles  ", ResourceSaver.save(m, "res://decor/flore/rideau_%s.res" % nom, ResourceSaver.FLAG_COMPRESS))
		modele.free()
	quit()


## Pour chaque petite case (x, y) : jusqu'où la pierre avance de ce côté.
func releve(forme: Mesh, face: float) -> Dictionary:
	var d := {}
	for q in forme.get_surface_count():
		var t := forme.surface_get_arrays(q)
		var v: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = t[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			var a := v[idx[i]]
			var b := v[idx[i + 1]]
			var c := v[idx[i + 2]]
			var pas := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / M * 1.4), 1, 24)
			for j in pas + 1:
				for k in pas + 1 - j:
					var p := a + (b - a) * (float(j) / pas) + (c - a) * (float(k) / pas)
					var cle := Vector2i(roundi(p.x / M), roundi(p.y / M))
					d[cle] = maxf(d.get(cle, -1e6), p.z * face)
	return d


func rideau(s: SurfaceTool, d: Dictionary, boite: AABB, face: float, au_metre: float, long: Vector2) -> int:
	var n := 0
	# elles poussent par paquets, avec de la pierre nue entre les paquets
	var paquets: Array[float] = []
	for i in maxi(2, roundi(boite.size.x / 6.5)):
		paquets.append(boite.position.x + boite.size.x * h.randf_range(0.12, 0.88))
	for i in int(boite.size.x * au_metre):
		var x := paquets[h.randi() % paquets.size()] + h.randfn(0.0, 1.05)
		var cx := roundi(x / M)
		var haut := -1000
		for y in range(floori(boite.end.y / M), 0, -1):
			if d.has(Vector2i(cx, y)):
				haut = y
				break
		if haut * M < 1.6:
			continue
		# on part du rebord : le premier endroit, en descendant, où la pierre devient raide
		var y0 := haut
		while y0 > 6 and d.get(Vector2i(cx, y0 - 2), -1e6) - d.get(Vector2i(cx, y0), -1e6) > M * 1.3:
			y0 -= 1
		if h.randf() < 0.35:
			y0 -= h.randi_range(0, int(haut * 0.35))          # d'autres sortent d'une fissure plus bas
		var y := y0 * M
		var l := lerpf(long.x, long.y, pow(h.randf(), 1.6))
		l = minf(l, y - 0.35)
		if l < 1.0:
			continue
		var z: float = d.get(Vector2i(cx, y0), -1e6)
		if z < -1e5:
			continue
		z += 0.05
		var points: Array[Vector3] = [Vector3(x, y + 0.12, z - 0.22), Vector3(x, y, z)]
		var pas := 5 if l > 3.0 else 4
		for k in range(1, pas + 1):
			var yk := y - l * k / pas
			for e in range(-3, 1):                                   # tout ce qui dépasse entre ce point et le précédent repousse la liane
				z = maxf(z, d.get(Vector2i(cx, roundi(yk / M) - e), -1e6) + 0.07)
			points.append(Vector3(x + h.randfn(0.0, 0.03), yk, z))
		liane(s, points, clampf(l * 0.34, 0.55, 1.5), face)
		n += 1
	return n


## Un ruban de feuilles qui suit les points. L'attache est en bas de l'image.
func liane(s: SurfaceTool, points: Array[Vector3], large: float, face: float) -> void:
	var u := float(h.randi() % 4) * 0.25
	var sens := h.randf() < 0.5
	var tourne := h.randf_range(-0.6, 0.6)
	var cote := Vector3(cos(tourne), 0, sin(tourne)) * large * 0.5
	var vers := Vector3(-sin(tourne), 0.25, cos(tourne)).normalized()
	var hasard := h.randf()
	var n := points.size() - 1
	for k in n:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var f := (k + c.y) / n
			var p := points[k + int(c.y)] + cote * (c.x * 2.0 - 1.0)
			var bord := c.x if sens else 1.0 - c.x
			s.set_uv(Vector2(u + 0.005 + bord * 0.24, 1.0 - f * 0.99))
			s.set_color(Color(lerpf(0.62, 1.0, f), hasard, f * 0.5))
			s.set_normal(Vector3(vers.x, vers.y, vers.z * face))
			s.add_vertex(Vector3(p.x, p.y, p.z * face))
