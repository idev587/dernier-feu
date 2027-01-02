class_name Peaux
## Les matières des bêtes, et leurs modèles prêts à poser.

const DOSSIER := "res://decor/betes/"
const CORPS := ["vache", "taureau", "veau", "poule", "coq", "poussin", "raptor"]
const VOLAILLES := ["poule", "coq", "poussin"]
static var _matieres := {}


static func matiere(bete: String, nom: String) -> Material:
	var cle := bete + "/" + nom
	if _matieres.has(cle):
		return _matieres[cle]
	var m := ShaderMaterial.new()
	match nom:
		"peau" when bete in VOLAILLES:
			m.shader = preload("res://betes/volaille.gdshader")
			m.set_shader_parameter("peau", load(DOSSIER + bete + "_peau.png"))
			m.set_shader_parameter("relief", load(DOSSIER + bete + "_relief.webp"))
			m.set_shader_parameter("petit", 1.0 if bete == "poussin" else 0.0)
		"peau" when bete == "raptor":
			m.shader = preload("res://betes/ecailles.gdshader")
			m.set_shader_parameter("relief", load(DOSSIER + "raptor_relief.webp"))
			m.set_shader_parameter("peau", load(DOSSIER + "raptor_peau.webp"))
			m.set_shader_parameter("dessin", load(DOSSIER + "raptor_dessin.webp"))
		"dent":
			m.shader = preload("res://betes/dent.gdshader")
		"plumes":
			m.shader = preload("res://betes/plume.gdshader")
			m.set_shader_parameter("plumes", load(DOSSIER + "plumes.png"))
			m.set_shader_parameter("relief", load(DOSSIER + "plumes_relief.png"))
			m.set_shader_parameter("petit", 1.0 if bete == "poussin" else 0.0)
		"peau":
			m.shader = preload("res://betes/pelage.gdshader")
			m.set_shader_parameter("relief", load(DOSSIER + bete + "_relief.webp"))
			m.set_shader_parameter("poil", load(DOSSIER + bete + "_poil.webp"))
			m.set_shader_parameter("taches", load(DOSSIER + bete + "_taches.png"))
		"crin":
			m.shader = preload("res://betes/crin.gdshader")
			m.set_shader_parameter("meche", load(DOSSIER + "crin.png"))
		"oeil":
			m.shader = preload("res://betes/oeil.gdshader")
			if bete == "raptor":                 # un œil jaune, la pupille fendue
				m.set_shader_parameter("iris", Color(0.72, 0.40, 0.04))
				m.set_shader_parameter("blanc", Color(0.16, 0.11, 0.06))
				m.set_shader_parameter("pupille", Vector2(0.055, 0.25))
				m.set_shader_parameter("rayon", 0.42)
			if bete in VOLAILLES:
				m.set_shader_parameter("iris", Color(0.45, 0.16, 0.03) if bete != "poussin" else Color(0.02, 0.012, 0.01))
				m.set_shader_parameter("blanc", Color(0.20, 0.07, 0.03) if bete != "poussin" else Color(0.02, 0.012, 0.01))
				m.set_shader_parameter("pupille", Vector2(0.15, 0.15))
				m.set_shader_parameter("rayon", 0.38)
	m.resource_name = nom
	_matieres[cle] = m
	return m


static var _scenes := {}
static var _gestes := {}


## Le modèle d'une bête, avec son squelette et ses matières.
static func modele(bete: String) -> Node3D:
	if not _scenes.has(bete):
		_scenes[bete] = load(DOSSIER + bete + ".glb")
	var n: Node3D = _scenes[bete].instantiate()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, matiere(bete, m.mesh.surface_get_material(i).resource_name))
		match m.name:
			"Plumes":                       # de près seulement : au-delà, le dessin du corps suffit
				m.visibility_range_end = 75.0 if bete == "raptor" else 19.0 if bete != "poussin" else 11.0
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"Yeux":
				m.visibility_range_end = 26.0 if bete in VOLAILLES else 60.0
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"Dents":
				m.visibility_range_end = 40.0
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"Crins":
				m.visibility_range_end = 45.0
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.extra_cull_margin = 0.4 if bete in VOLAILLES else 1.2
	return n


static func gestes(bete: String) -> AnimationLibrary:
	if not _gestes.has(bete):
		_gestes[bete] = load(DOSSIER + bete + "_gestes.res")
	return _gestes[bete]


## Ses formes solides, à sa taille normale : [rayon, longueur, milieu, couchée].
static func solides(bete: String) -> Array:
	match bete:
		"raptor":
			return [[0.25, 1.55, Vector3(0, 1.36, -0.15), true], [0.15, 0.85, Vector3(0, 1.88, -1.20), true], [0.13, 1.5, Vector3(0, 1.46, 1.25), true], [0.24, 1.15, Vector3(0, 0.58, 0), false]]
		"vache", "taureau", "veau":
			return [[0.37 if bete != "veau" else 0.27, 1.95, Vector3(0, 1.00, 0.12), true], [0.19, 0.95, Vector3(0, 1.22, -1.15), true], [0.26, 1.0, Vector3(0, 0.50, -0.45), false], [0.26, 1.0, Vector3(0, 0.50, 0.60), false]]
		"coq":
			return [[0.15, 0.56, Vector3(0, 0.28, 0), false]]
		"poussin":
			return [[0.055, 0.11, Vector3(0, 0.055, 0), false]]
	return [[0.14, 0.42, Vector3(0, 0.21, 0), false]]


static func reglage(modele_: Node3D, nom: String, valeur: Variant, seulement := "") -> void:
	for m: MeshInstance3D in modele_.find_children("*", "MeshInstance3D", true, false):
		if m.name != "Yeux" and (seulement == "" or m.name == seulement):
			m.set_instance_shader_parameter(nom, valeur)


## La robe ou le plumage de cette bête-là.
static func colore(modele_: Node3D, a: Animal) -> void:
	var g := a.genes
	if a.espece == "vache":
		var robe: Color = Especes.OR if g.or else g.robe
		var fond: Color = Especes.OR_CLAIR if g.or else g.fond
		reglage(modele_, "robe", robe, "Peau")
		reglage(modele_, "fond", fond, "Peau")
		reglage(modele_, "motif", Vector4(g.part, g.blanc, g.motif, 1.0 if g.or else 0.0), "Peau")
		reglage(modele_, "nu_", Color(0.72, 0.52, 0.46, 0.0 if g.or else g.mufle), "Peau")
		reglage(modele_, "robe", fond if g.part < 0.62 else robe, "Crins")
		reglage(modele_, "fond", fond if g.blanc > 0.6 else robe, "Crins")
		return
	if a.espece == "raptor":
		var q: Array = Especes.ROBES[g.race]
		var l := []
		for i in 5:
			var k: Color = q[i] if not g.or else [Especes.OR, Especes.OR_CLAIR, Color("7a5214"), Color("5a3d12"), Color("f4cf62")][i]
			l.append(Color(clampf(k.r * g.nuance, 0, 1), clampf(k.g * g.nuance, 0, 1), clampf(k.b * g.nuance, 0, 1)))
		reglage(modele_, "robe", l[0], "Peau")
		reglage(modele_, "fond", l[1], "Peau")
		reglage(modele_, "raie", l[2], "Peau")
		reglage(modele_, "motif", Vector4(lerpf(0.65, 1.0, g.motif), 1.0 if g.or else 0.0, g.motif, 0.0), "Peau")
		reglage(modele_, "robe", l[3], "Plumes")
		reglage(modele_, "fond", l[4], "Plumes")
		reglage(modele_, "queue", l[3].lerp(l[4], 0.25), "Plumes")
		reglage(modele_, "motif", Vector4(0, 0, g.motif, 0.6), "Plumes")
		return
	var p: Array = Especes.PLUMAGES[g.race]
	var c: Array = [p[3], p[4], p[5]] if a.sexe == "m" else [p[0], p[1], p[2]]
	var dessin := Vector4(p[6], p[7], g.motif, maxf(p[8], 1.0 if a.sexe == "m" and p[6] < 0.5 and g.race != "Blanche" else 0.0))
	if a.age < 0.35:                        # un poussin est jaune, ou brun quand il sera noir
		var sombre: bool = g.race in ["Noire", "Coucou", "Cou doré"]
		c = [Color("3a2f27"), Color("4b3c2e"), Color("2b2420")] if sombre else [Color("e6c67c"), Color("edd48f"), Color("dcb768")]
		dessin = Vector4(0, 0, g.motif, 0)
	if g.or:
		c = [Especes.OR, Color("f0c760"), Color("b87a1e")]
		dessin = Vector4(0, 0, g.motif, 0)
	for i in 3:
		c[i] = Color(clampf(c[i].r * g.nuance, 0, 1), clampf(c[i].g * g.nuance, 0, 1), clampf(c[i].b * g.nuance, 0, 1))
	reglage(modele_, "robe", c[0])
	reglage(modele_, "fond", c[1])
	reglage(modele_, "queue", c[2])
	reglage(modele_, "motif", dessin)
	reglage(modele_, "etat", Vector4(0, 0, 0, 1.0 if g.or else 0.0))


static func fichiers() -> Array[String]:
	var l: Array[String] = []
	for f in ResourceLoader.list_directory(DOSSIER):
		l.append(DOSSIER + f)
	return l
