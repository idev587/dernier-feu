class_name Scans
extends Node3D
## Les falaises, rochers, troncs et souches scannés : environ dix mille objets sur toute l'île.
##
## On les confie directement au moteur de rendu (pas un nœud chacun, ce serait lourd), et ils ne deviennent solides
## que près du joueur.

const NOMS := ["mousse_a", "mousse_b", "paroi_a", "paroi_b", "paroi_c", "falaise_ocre", "bloc_ocre", "bloc_ocre_b", "tronc_mort", "branche", "souche_a", "souche_b",
	"rond_a", "rond_b", "rond_c", "rond_d", "amas",
	"arche_geante", "surplomb", "croupe", "aiguille"]
const GEANTS := ["arche_geante", "surplomb", "croupe", "aiguille"]
const ROCS := ["rond_a", "rond_b", "rond_c", "rond_d", "amas"]
const CASE := 32

var formes := {}                        # nom → mesh
var _solides := {}                      # nom → forme solide
var _instances: Array[RID] = []
var _cases := {}                        # case → liste de [nom, transformation]
var _corps := {}                        # case → corps solides présents
var _derniere := Vector2i(99999, 0)


## Les modèles à charger d'avance.
static func fichiers() -> Array[String]:
	var l: Array[String] = []
	for nom: String in NOMS:
		var k := 0
		var dossier := "rocs" if nom in ROCS else "geants" if nom in GEANTS else "falaises"
		while ResourceLoader.exists("res://decor/%s/%s_%d.scn" % [dossier, nom, k]):
			l.append("res://decor/%s/%s_%d.scn" % [dossier, nom, k])
			k += 1
	return l


func _ready() -> void:
	name = "Scans"
	var pierre: ShaderMaterial = load("res://monde/matieres/pierre_geante.tres")
	pierre.set_shader_parameter("couleurs", load("res://sols/sols_couleur.webp"))
	pierre.set_shader_parameter("reliefs", load("res://sols/sols_relief.webp"))
	var monde := get_world_3d().scenario
	for c in fichiers():
		var nom := c.get_file().get_basename()
		var modele: Node = (load(c) as PackedScene).instantiate()
		var forme: Mesh = (modele.get_node("Pierre") as MeshInstance3D).mesh
		formes[nom] = forme
		_solides[nom] = (modele.get_node("Solide") as CollisionShape3D).shape
		modele.free()
		var grand := forme.get_aabb().size.length()
		var rideau: ArrayMesh = load("res://decor/flore/rideau_%s.res" % nom) if ResourceLoader.exists("res://decor/flore/rideau_%s.res" % nom) else null
		if rideau:
			_rideaux.append(rideau)
			rideau.surface_set_material(0, lianes())
		var o := Carte.objets(nom)
		for i in range(0, o.size(), 5):
			var taille := o[i + 4]
			var t := Transform3D(Basis(Vector3.UP, deg_to_rad(o[i + 3])).scaled(Vector3.ONE * taille), Vector3(o[i], o[i + 1], o[i + 2]))
			var r := RenderingServer.instance_create2(forme.get_rid(), monde)
			RenderingServer.instance_set_transform(r, t)
			RenderingServer.instance_geometry_set_visibility_range(r, 0.0, clampf(grand * taille * 150.0, 120.0, 4000.0), 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
			RenderingServer.instance_geometry_set_lod_bias(r, 0.5)
			_instances.append(r)
			if rideau and pousse_ici(nom, t.origin):
				var l := RenderingServer.instance_create2(rideau.get_rid(), monde)
				RenderingServer.instance_set_transform(l, t)
				RenderingServer.instance_geometry_set_visibility_range(l, 0.0, 290.0, 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
				_instances.append(l)
			var k := Vector2i(floori(t.origin.x / CASE), floori(t.origin.z / CASE))
			if not _cases.has(k):
				_cases[k] = []
			_cases[k].append([nom, t])


## Des lianes pendent des pierres dans la jungle et au bord de l'eau ; ailleurs c'est plus rare, et jamais dans le froid.
func pousse_ici(nom: String, p: Vector3) -> bool:
	var humide := maxf(Carte.sous_bois(p.x, p.z), maxf(Carte.sous_bois(p.x + 14, p.z), Carte.sous_bois(p.x - 14, p.z)))
	var chance := lerpf(0.16, 0.75, humide) * (1.0 - Carte.neige(p.x, p.z) * 1.6) * (1.0 - smoothstep(70.0, 120.0, p.y))
	if nom.begins_with("arche"):
		chance = 1.0 if Carte.neige(p.x, p.z) < 0.3 else 0.0
	return fposmod(p.x * 0.7137 + p.z * 0.3391, 1.0) < chance


static var _rideaux: Array[Mesh] = []
static var _lianes: ShaderMaterial

static func lianes() -> ShaderMaterial:
	if _lianes == null:
		_lianes = load("res://monde/matieres/feuilles_lianes_1.tres").duplicate()
		_lianes.set_shader_parameter("attache", 0.0)
		_lianes.set_shader_parameter("distances", Vector4(-2, -1, 210, 285))
	return _lianes


func suis(yeux: Vector3) -> void:
	var ici := Vector2i(floori(yeux.x / CASE), floori(yeux.z / CASE))
	if ici == _derniere:
		return
	_derniere = ici
	for c: Vector2i in _corps.keys():
		if absi(c.x - ici.x) > 2 or absi(c.y - ici.y) > 2:
			for b: RID in _corps[c]:
				PhysicsServer3D.free_rid(b)
			_corps.erase(c)
	for j in range(-2, 3):
		for i in range(-2, 3):
			var c := ici + Vector2i(i, j)
			if _corps.has(c) or not _cases.has(c):
				continue
			var l: Array[RID] = []
			for q: Array in _cases[c]:
				l.append(solide(q[0], q[1]))
			_corps[c] = l


func solide(nom: String, t: Transform3D) -> RID:
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_space(b, get_world_3d().space)
	PhysicsServer3D.body_set_collision_layer(b, 1)
	PhysicsServer3D.body_add_shape(b, _solides[nom].get_rid(), Transform3D(t.basis, Vector3.ZERO))
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, t.origin))
	return b


func _exit_tree() -> void:
	for r in _instances:
		RenderingServer.free_rid(r)
	for l: Array in _corps.values():
		for b: RID in l:
			PhysicsServer3D.free_rid(b)
	_instances.clear()
	_corps.clear()
