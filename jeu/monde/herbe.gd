class_name Herbe
extends Node3D
## L'herbe : seulement quelques plaques dans les plaines, comme dans ARK. Autour du joueur, posée sur le relief (c'est la carte graphique qui lit la hauteur du sol). Le pré est découpé en carreaux ; ceux qu'on laisse derrière passent devant.
## Trois couches : une herbe fine et serrée tout près, une herbe plus large et clairsemée plus loin, et de grosses touffes au loin.

const CARREAU := 7.0

var _couches: Array[Dictionary] = []


func _ready() -> void:
	#            portée, début, touffes au m², brins, segments, largeur, hauteur
	couche(13.0, -10.0, 26.0, 6, 3, 0.0110, 0.310)
	couche(46.0, 7.0, 7.0, 6, 2, 0.0230, 0.330)
	couche(124.0, 37.0, 1.7, 7, 1, 0.0600, 0.360, 16.0)


func suis(yeux: Vector3) -> void:
	for c in _couches:
		var rayon: int = c.rayon
		var cote := rayon * 2 + 1
		var l: float = c.cote
		var cx := floori(yeux.x / l)
		var cz := floori(yeux.z / l)
		if c.centre == Vector2i(cx, cz):
			continue
		c.centre = Vector2i(cx, cz)
		for i in c.carreaux.size():
			# Chaque carreau garde toujours la même place « modulo » la taille du damier.
			var x := cx - rayon + posmod(i % cote - (cx - rayon), cote)
			var z := cz - rayon + posmod(i / cote - (cz - rayon), cote)
			var quart := posmod(x * 7 + z * 13, 4)
			var place := Vector3((x + 0.5) * l, 0, (z + 0.5) * l)
			place.y = Carte.hauteur(place.x, place.z)
			c.carreaux[i].transform = Transform3D(Basis(Vector3.UP, quart * PI / 2.0), place)
			RenderingServer.instance_teleport(c.carreaux[i].get_instance())
			c.carreaux[i].visible = Carte.herbe_ici(place.x, place.z, int(l / 2))


func couche(portee: float, debut: float, au_m2: float, brins: int, segments: int, largeur: float, hauteur: float, carreau := CARREAU) -> void:
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://monde/herbe.gdshader")
	matiere.set_shader_parameter("portee", portee)
	matiere.set_shader_parameter("debut", debut)

	var h := RandomNumberGenerator.new()
	h.seed = 5
	var touffes := MultiMesh.new()
	touffes.transform_format = MultiMesh.TRANSFORM_3D
	touffes.mesh = touffe(h, brins, segments, largeur, hauteur)
	touffes.instance_count = int(au_m2 * carreau * carreau)
	for i in touffes.instance_count:
		var place := Vector3(h.randf_range(-0.5, 0.5), 0, h.randf_range(-0.5, 0.5)) * carreau
		var base := Basis(Vector3.UP, h.randf() * TAU).scaled(Vector3.ONE * h.randf_range(0.6, 1.35))
		touffes.set_instance_transform(i, Transform3D(base, place))

	var rayon := ceili(portee / carreau)
	var carreaux: Array[MultiMeshInstance3D] = []
	for i in (rayon * 2 + 1) ** 2:
		var c := MultiMeshInstance3D.new()
		c.multimesh = touffes
		c.material_override = matiere
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.custom_aabb = AABB(Vector3(-carreau, -9 - carreau / 2, -carreau), Vector3(carreau * 2, 18 + carreau, carreau * 2))      # il peut y avoir une pente
		c.visibility_range_end = portee + carreau * 1.5
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(c)
		carreaux.append(c)
	_couches.append({"rayon": rayon, "centre": Vector2i(99999, 0), "carreaux": carreaux, "cote": carreau})


## Une touffe : quelques brins qui partent du même endroit et se courbent.
func touffe(h: RandomNumberGenerator, brins: int, segments: int, largeur: float, hauteur: float) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in brins:
		var angle := h.randf() * TAU
		var pied := Vector3(cos(angle), 0, sin(angle)) * h.randf_range(0.0, 0.10)
		var haut := hauteur * h.randf_range(0.5, 1.15)
		var courbe := Vector3(cos(angle + h.randf_range(-1, 1)), 0, sin(angle)) * haut * h.randf_range(0.2, 0.7)
		var cote := Vector3(-courbe.z, 0, courbe.x).normalized() * largeur * h.randf_range(0.8, 1.25)
		var hasard := h.randf()

		var gauche: Array[Vector3] = []
		var droite: Array[Vector3] = []
		for k in segments + 1:
			var f := float(k) / segments
			var p := pied + Vector3.UP * haut * f * (1.0 - 0.15 * f) + courbe * f * f
			gauche.append(p - cote * (1.0 - f))
			droite.append(p + cote * (1.0 - f))

		for k in segments:
			var bas := Color(float(k) / segments, hasard, 0)
			var dessus := Color(float(k + 1) / segments, hasard, 0)
			point(s, gauche[k], bas)
			point(s, droite[k], bas)
			point(s, droite[k + 1], dessus)
			if k < segments - 1:               # la pointe n'a qu'un triangle
				point(s, gauche[k], bas)
				point(s, droite[k + 1], dessus)
				point(s, gauche[k + 1], dessus)
	return s.commit()


func point(s: SurfaceTool, p: Vector3, c: Color) -> void:
	s.set_color(c)
	s.set_normal(Vector3.UP)
	s.add_vertex(p)
