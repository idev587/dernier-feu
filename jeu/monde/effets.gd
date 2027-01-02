class_name Effets
## Tout ce qui vole quand on frappe ou qu'un arbre tombe : éclats de bois, feuilles, poussière, planches.

const FEUILLES := ["chene", "erable", "bouleau", "saule", "cerisier", "pommier", "vieux", "dore"]   # ordre de l'image feuilles.png
# Les espèces des biomes reprennent une de ces images : laquelle, sa teinte, sa largeur en mètres.
const AUTRES_FEUILLES := {
	"hetre": [2, Color(1.0, 1.0, 1.0), 0.085],
	"jacaranda": [4, Color(0.62, 0.52, 1.0), 0.050],
	"acacia": [3, Color(1.0, 0.95, 0.80), 0.060],
	"palmier": [3, Color(0.90, 1.0, 0.70), 0.260],
	"jungle": [2, Color(0.80, 0.92, 0.72), 0.110],
	"elance": [2, Color(0.92, 0.96, 0.74), 0.070],
	"sequoia": [3, Color(0.80, 0.86, 0.62), 0.060],
	"geant": [3, Color(0.80, 0.86, 0.62), 0.060],
	"arborescente": [3, Color(0.84, 0.96, 0.66), 0.200],
	"cocotier": [3, Color(0.90, 1.0, 0.70), 0.260],
	"cycas": [3, Color(0.78, 0.92, 0.62), 0.180],
	"paletuvier": [2, Color(0.90, 0.98, 0.70), 0.080],
	"aride": [5, Color(1.0, 0.62, 0.42), 0.055],
}

static var _matieres := {}


## Montre une fois chaque effet, minuscule et sous le sol : la carte graphique les prépare pendant le chargement,
## et le premier coup de poing ne saccade pas.
static func prepare(parent: Node, place: Vector3) -> void:
	var formes: Array[Mesh] = [eclat(0.052), eclat(0.017), une_feuille("chene"), PlancheVolante.forme(), caillou(0.022), goutte()]
	etincelles(parent, place, Vector3.UP, 1)
	mottes(parent, place, Color(0.30, 0.22, 0.15, 0.42))
	for f in formes:
		var g := grains(parent, place, 1, 0.5, f)
		regle(g, {"taille": Vector2(0.01, 0.01), "epaisseur": -100.0, "gravite": 0.0})
	for c: Color in [Color(0.72, 0.60, 0.44, 0.15), Color(0.60, 0.58, 0.54, 0.22), Color(0.62, 0.55, 0.42, 0.20)]:
		nuage(parent, place, 1, 0.5, Vector2(0.01, 0.01), 0.0, Vector3.ZERO, Vector3.UP, Vector2.ZERO, c)
	var dedans := ShaderMaterial.new()
	dedans.shader = Chute.DEDANS
	var toutes: Array[Material] = [PlancheVolante.forme().surface_get_material(0), Chute.matiere_de_la_cassure(), dedans]
	for c: Color in Artifice.COULEURS:
		toutes.append((Artifice.grain(c, 0.55) as QuadMesh).material)
	for f: String in ["ob_fibre", "ob_baie", "ob_pierre", "ob_fiole", "ob_etoile", "ob_charbon", "ob_verre", "plante_pot"]:       # ce qui vole vers le sac
		var forme := Modeles.forme(f)
		for i in forme.get_surface_count():
			toutes.append(forme.surface_get_material(i))
	for s: Shader in [preload("res://survie/point_faible.gdshader"), preload("res://survie/eclair.gdshader"), preload("res://survie/bulle.gdshader")]:
		var neuf := ShaderMaterial.new()
		neuf.shader = s
		toutes.append(neuf)
	for matiere in toutes:
		var n := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3.ONE * 0.01
		b.material = matiere
		n.mesh = b
		parent.add_child(n)
		n.global_position = place
		parent.get_tree().create_timer(1.0).timeout.connect(n.queue_free)


# ---------------------------------------------------------------- frapper
## Éclats, sciure et petite poussière à l'endroit du coup. dehors : direction qui sort du tronc.
static func eclats(parent: Node, place: Vector3, dehors: Vector3, _espece: String) -> void:
	var vers := (dehors + Vector3.UP * 0.55).normalized()

	var gros := grains(parent, place, 11, 2.6, eclat(0.052))
	regle(gros, {"boite": Vector3.ONE * 0.03, "direction": vers, "ouverture": 0.46, "vitesse": Vector2(1.2, 3.6),
		"taille": Vector2(0.5, 1.4), "tourne": 26.0, "frein": 0.5, "rebond": 0.32})

	var fins := grains(parent, place, 26, 1.5, eclat(0.017))
	regle(fins, {"boite": Vector3.ONE * 0.04, "direction": vers, "ouverture": 0.62, "vitesse": Vector2(0.8, 4.2),
		"taille": Vector2(0.5, 1.3), "tourne": 30.0, "frein": 1.6, "epaisseur": 0.005})

	nuage(parent, place + dehors * 0.06, 5, 0.6, Vector2(0.07, 0.14), 1.8, Vector3.ONE * 0.03, vers, Vector2(0.6, 1.5), Color(0.72, 0.60, 0.44, 0.15))


## Quelques feuilles se détachent quand l'arbre tremble.
static func feuilles_du_houppier(arbre: Arbre, combien: int) -> void:
	var f := arbre.get_node("Feuilles0") as MeshInstance3D
	var b := f.mesh.get_aabb()
	feuilles(arbre.get_parent(), arbre.to_global(b.get_center() - Vector3.UP * b.size.y * 0.12), Vector3(b.size.x, b.size.y * 0.5, b.size.z) * 0.36, arbre.espece(), combien, 0.3)


## Une gerbe de petites étincelles dorées : un bon coup, une trouvaille.
static func etincelles(parent: Node, place: Vector3, dehors: Vector3, combien: int, couleur := Color(1.0, 0.72, 0.30)) -> void:
	var cle := "etincelle_" + couleur.to_html(false)
	if not _matieres.has(cle):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = couleur * 1.35
		m.disable_fog = true
		var b := SphereMesh.new()
		b.radius = 0.0034
		b.height = 0.022
		b.radial_segments = 5
		b.rings = 2
		b.material = m
		_matieres[cle] = b
	var g := grains(parent, place, combien, 0.75, _matieres[cle])
	regle(g, {"boite": Vector3.ONE * 0.02, "direction": (dehors + Vector3.UP * 0.3).normalized(), "ouverture": 0.85, "vitesse": Vector2(1.0, 4.4), "taille": Vector2(0.5, 1.6), "tourne": 12.0, "frein": 2.2, "rebond": 0.2})


# ---------------------------------------------------------------- feuilles
static func feuilles(parent: Node, place: Vector3, zone: Vector3, espece: String, combien: int, elan: float) -> void:
	var g := grains(parent, place, combien, 7.0, une_feuille(espece))
	regle(g, reglages_feuilles(zone, elan))


## Des feuilles qui restent en arrière pendant que l'arbre tombe.
static func feuilles_qui_suivent(corps: Node3D, centre: Vector3, rayon: float, espece: String) -> void:
	var g := grains(corps, corps.to_global(centre), 70, 6.0, une_feuille(espece))
	g.explosiveness = 0.0
	g.lifetime = 5.0
	regle(g, reglages_feuilles(Vector3.ONE * rayon * 0.7, 0.4))
	# On arrête d'en lâcher une fois l'arbre au sol.
	corps.get_tree().create_timer(2.2).timeout.connect(func() -> void:
		if is_instance_valid(g):
			g.emitting = false)


static func reglages_feuilles(zone: Vector3, elan: float) -> Dictionary:
	return {"boite": zone, "direction": Vector3.UP, "ouverture": 0.85, "vitesse": Vector2(elan * 0.3, elan), "taille": Vector2(0.7, 1.25),
		"gravite": 2.1, "frein": 1.35, "flotte": 2.2, "tourne": 7.0, "rebond": 0.0, "fondu": 0.88}


static func une_feuille(espece: String) -> Mesh:
	var cle := "feuille_" + espece
	if not _matieres.has(cle):
		var m := ShaderMaterial.new()
		m.shader = preload("res://monde/effets/feuille.gdshader")
		m.set_shader_parameter("images", preload("res://monde/effets/feuilles.png"))
		var autre: Array = AUTRES_FEUILLES.get(espece, [])
		m.set_shader_parameter("espece", FEUILLES.find(espece) if autre.is_empty() else autre[0])
		m.set_shader_parameter("teinte", Color.WHITE if autre.is_empty() else autre[1])
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * (autre[2] if not autre.is_empty() else 0.045 if espece == "cerisier" else 0.105)
		q.subdivide_width = 2
		q.material = m
		_matieres[cle] = q
	return _matieres[cle]


# ---------------------------------------------------------------- poussière
## Un long nuage au ras du sol, là où le tronc s'écrase.
static func poussiere_de_chute(parent: Node, pied: Vector3, tete: Vector3, rayon: float) -> void:
	var milieu := (pied + tete) / 2.0
	milieu.y = Chute.sol_a(milieu) + 0.15
	var long := Vector2(tete.x - pied.x, tete.z - pied.z).length() / 2.0
	var g := nuage(parent, milieu, 26, 2.8, Vector2(0.6, 1.3), 1.7, Vector3(0.3, 0.08, long), Vector3.UP, Vector2(0.4, 1.5), Color(0.62, 0.56, 0.42, 0.30))
	g.look_at_from_position(milieu, Vector3(tete.x, Chute.sol_a(tete) + 0.15, tete.z), Vector3.UP)
	nuage(parent, Vector3(tete.x, Chute.sol_a(tete) + 0.25, tete.z), 20, 3.2, Vector2(0.8, 1.6), 1.8, Vector3(rayon, 0.1, rayon) * 0.6, Vector3.UP, Vector2(0.5, 2.0), Color(0.62, 0.58, 0.44, 0.26))


static func nuage(parent: Node, place: Vector3, combien: int, duree: float, taille: Vector2, grossit: float, boite: Vector3, vers: Vector3, vitesse: Vector2, couleur: Color) -> GPUParticles3D:
	var cle := "nuage_%s" % couleur.to_html()
	if not _matieres.has(cle):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = preload("res://monde/effets/poussiere.png")
		m.albedo_color = couleur
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.25
		Journee.suit(m)
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.material = m
		_matieres[cle] = q
	var g := grains(parent, place, combien, duree, _matieres[cle])
	regle(g, {"nuage": true, "boite": boite, "direction": vers, "ouverture": 0.55, "vitesse": vitesse, "taille": taille, "gravite": -0.10, "frein": 2.4, "grossit": grossit})
	return g


# ---------------------------------------------------------------- pierre, eau, terre
## Éclats de roche sous la pioche.
static func eclats_de_pierre(parent: Node, place: Vector3, dehors: Vector3) -> void:
	var vers := (dehors + Vector3.UP * 0.45).normalized()
	var gros := grains(parent, place, 12, 2.2, caillou(0.022))
	regle(gros, {"boite": Vector3.ONE * 0.03, "direction": vers, "ouverture": 0.55, "vitesse": Vector2(1.2, 3.8), "taille": Vector2(0.4, 1.5), "tourne": 20.0, "frein": 0.4, "rebond": 0.30})
	nuage(parent, place + dehors * 0.05, 7, 0.7, Vector2(0.08, 0.18), 1.9, Vector3.ONE * 0.04, vers, Vector2(0.5, 1.5), Color(0.60, 0.58, 0.54, 0.22))


## Un coup qui porte sur une bête : quelques gouttes sombres et un peu de poussière.
static func sang(parent: Node, place: Vector3, dehors: Vector3, combien: int) -> void:
	if not _matieres.has("sang"):
		var b := caillou(0.011).duplicate() as Mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.20, 0.012, 0.010)
		m.roughness = 0.25
		b.surface_set_material(0, m)
		_matieres["sang"] = b
	var g := grains(parent, place, combien, 0.9, _matieres["sang"])
	regle(g, {"boite": Vector3.ONE * 0.03, "direction": (dehors + Vector3.UP * 0.5).normalized(), "ouverture": 0.50, "vitesse": Vector2(0.9, 3.0), "taille": Vector2(0.4, 1.3), "frein": 0.5, "rebond": 0.0})
	nuage(parent, place, 4, 0.45, Vector2(0.06, 0.13), 1.9, Vector3.ONE * 0.03, dehors, Vector2(0.3, 0.9), Color(0.30, 0.10, 0.08, 0.16))


## Quelques gouttes qui sautent (boire, remplir, arroser).
## Les mottes de terre que soulève une pelle.
static func mottes(parent: Node, place: Vector3, couleur: Color) -> void:
	var cle := "motte_%s" % couleur
	if not _matieres.has(cle):
		var b := caillou(0.030).duplicate() as Mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(couleur.r * 0.55, couleur.g * 0.55, couleur.b * 0.55)
		m.roughness = 1.0
		b.surface_set_material(0, m)
		_matieres[cle] = b
	var g := grains(parent, place + Vector3.UP * 0.05, 18, 1.3, _matieres[cle])
	regle(g, {"boite": Vector3(0.14, 0.02, 0.14), "direction": Vector3.UP, "ouverture": 0.45, "vitesse": Vector2(1.4, 3.6), "taille": Vector2(0.5, 1.9), "frein": 0.3, "rebond": 0.12})


static func gouttes(parent: Node, place: Vector3, combien: int) -> void:
	var g := grains(parent, place, combien, 0.8, goutte())
	regle(g, {"boite": Vector3(0.10, 0.02, 0.10), "direction": Vector3.UP, "ouverture": 0.55, "vitesse": Vector2(0.8, 2.2), "taille": Vector2(0.4, 1.2), "frein": 0.3, "rebond": 0.0})


## La poussière d'une pièce qu'on vient de poser.
static func poussiere_de_pose(parent: Node, place: Vector3, large: float) -> void:
	nuage(parent, place, 12, 1.1, Vector2(0.25, 0.55), 1.7, Vector3(large, 0.05, large) * 0.5, Vector3.UP, Vector2(0.3, 1.0), Color(0.62, 0.55, 0.42, 0.20))


static func caillou(taille: float) -> Mesh:
	var cle := "caillou_%f" % taille
	if not _matieres.has(cle):
		var b := SphereMesh.new()
		b.radius = taille * 0.5
		b.height = taille * 0.8
		b.radial_segments = 5
		b.rings = 2
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.42, 0.40, 0.37)
		b.material = m
		_matieres[cle] = b
	return _matieres[cle]


static func goutte() -> Mesh:
	if not _matieres.has("goutte"):
		var b := SphereMesh.new()
		b.radius = 0.009
		b.height = 0.022
		b.radial_segments = 6
		b.rings = 3
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.75, 0.86, 0.95, 0.65)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		b.material = m
		_matieres["goutte"] = b
	return _matieres["goutte"]


# ---------------------------------------------------------------- outils
static func grains(parent: Node, place: Vector3, combien: int, duree: float, forme: Mesh) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = combien
	g.lifetime = duree
	g.one_shot = true
	g.explosiveness = 1.0
	g.local_coords = false
	g.fixed_fps = 60
	g.draw_pass_1 = forme
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-9, -6, -9), Vector3(18, 14, 18))
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/effets/particules.gdshader")
	g.process_material = m
	parent.add_child(g)
	g.global_position = place
	g.finished.connect(g.queue_free)
	g.emitting = true
	return g


static func regle(g: GPUParticles3D, reglages: Dictionary) -> void:
	for nom: String in reglages:
		g.process_material.set_shader_parameter(nom, reglages[nom])


## Un éclat de bois : long, mince, pointu d'un côté.
static func eclat(longueur: float) -> Mesh:
	var cle := "eclat_%f" % longueur
	if not _matieres.has(cle):
		var l := longueur
		var a := Vector3(-l * 0.5, 0, -l * 0.13)
		var b := Vector3(-l * 0.42, l * 0.07, l * 0.12)
		var c := Vector3(-l * 0.46, -l * 0.05, l * 0.02)
		var d := Vector3(l * 0.5, l * 0.02, 0)
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_smooth_group(-1)
		for t in [[a, b, d], [b, c, d], [c, a, d], [a, c, b]]:
			for p in t:
				s.add_vertex(p)
		s.generate_normals()
		var m := ShaderMaterial.new()
		m.shader = preload("res://monde/effets/bois.gdshader")
		m.set_shader_parameter("clair", 1.15)
		m.set_shader_parameter("evite_les_yeux", true)
		var forme := s.commit()
		forme.surface_set_material(0, m)
		_matieres[cle] = forme
	return _matieres[cle]
