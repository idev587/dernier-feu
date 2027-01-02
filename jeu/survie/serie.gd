class_name Serie
extends Node3D
## Ce qui donne envie de continuer à récolter.
##
## Dès le premier coup, un point faible brille sur l'arbre ou le rocher. Viser dessus rapporte beaucoup plus, et les bons
## coups s'enchaînent : la série monte jusqu'à 8, les coups vont plus vite, la matière cède mieux, on trouve plus de choses rares.

const DUREE := 6.0                      # secondes sans bon coup avant que la série retombe
const MAXI := 8
const PRECIEUX := ["perle", "vieux_plan", "etoile"]        # les seules trouvailles qui s'annoncent à l'écran
const VISEE := 6.5                      # degrés : à quel point il faut viser juste
const TAILLE := 0.26

# Ce qu'on trouve parfois en plus : [objet, chance, minimum, maximum]
const RARES := {
	"arbre": [["resine", 0.10, 1, 3], ["champignon", 0.05, 1, 2]],
	"bois": [["champignon", 0.28, 1, 2], ["resine", 0.08, 1, 2]],
	"roc": [["cristal", 0.055, 1, 2], ["minerai", 0.05, 1, 3]],
	"gisement": [["cristal", 0.13, 1, 2]],
	"sol": [["cristal", 0.035, 1, 2], ["vieux_plan", 0.010, 1, 1], ["minerai", 0.05, 1, 3]],
	"raptor": [["vieux_plan", 0.10, 1, 1], ["griffe", 0.30, 1, 2], ["viande_noble", 0.30, 1, 1]],
	"plante": [["champignon", 0.030, 1, 2], ["vieux_plan", 0.0025, 1, 1]],
}

var partie: Partie
var combien := 0                        # bons coups d'affilée
var reste := 0.0                        # avant que la série retombe
var reussi := false                     # le dernier coup était-il sur le point faible ?

var _point: MeshInstance3D
var _sur := RID()                       # le corps qui porte le point
var _ne := 0.0
var _eclate := 1.0


func _ready() -> void:
	name = "Serie"
	_point = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * TAILLE
	_point.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://survie/point_faible.gdshader")
	m.render_priority = 6
	_point.material_override = m
	_point.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_point.visible = false
	add_child(_point)


## Un coup vient de toucher ce corps, là où on regarde. Rend de combien le butin est multiplié.
func coup(r: Dictionary, camera: Camera3D) -> float:
	reussi = false
	if _sur == r.rid and _ne > 0.35 and _eclate >= 1.0:
		var vers := (_point.global_position - camera.global_position).normalized()
		var ecart := rad_to_deg(acos(clampf(vers.dot(-camera.global_basis.z), -1.0, 1.0)))
		reussi = ecart < VISEE or _point.global_position.distance_to(r.position) < 0.13
	if reussi:
		combien = mini(combien + 1, MAXI)
		reste = DUREE
		_eclate = 0.0
		Effets.etincelles(partie.monde, _point.global_position, _point.global_basis.z, 12)
		partie.a_fait("bon_coup")
	elif _sur != r.rid or not _point.visible:
		_ne = 0.0
	Maniement.entrain = 1.0 + 0.035 * combien
	return butin()


func butin() -> float:
	return 1.55 + 0.09 * combien if reussi else 1.0


## Après le coup : le point faible apparaît, ou change de place. fini : il n'y a plus rien à frapper.
func suite(r: Dictionary, camera: Camera3D, fini := false) -> void:
	if fini:
		_sur = RID()
		if _eclate >= 1.0:
			_point.visible = false
		return
	if not reussi and _sur == r.rid and _point.visible:
		return
	_sur = r.rid
	var place := une_place(r, camera)
	if place.is_empty():
		_sur = RID()
		return
	if reussi:                              # on laisse le temps de voir l'éclat du précédent
		await get_tree().create_timer(0.16, false).timeout
		if _sur != r.rid:
			return
	var n: Vector3 = place.normal
	_point.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT), place.position + n * 0.035)
	_point.reset_physics_interpolation()
	_point.visible = true
	_ne = 0.0
	_eclate = 1.0


## Cherche un endroit du même corps, pas loin, bien en vue et à bonne hauteur.
func une_place(r: Dictionary, camera: Camera3D) -> Dictionary:
	var espace := get_world_3d().direct_space_state
	var ici := camera.global_position
	var vers: Vector3 = (r.position - ici).normalized()
	var droite := vers.cross(Vector3.UP).normalized()
	var pieds := partie.joueur.global_position.y
	for essai in 14:
		var de_cote := deg_to_rad(randf_range(5.0, 15.0) * (1.0 if randf() < 0.5 else -1.0))
		var de_haut := deg_to_rad(randf_range(-11.0, 10.0))
		var sens := vers.rotated(Vector3.UP, de_cote).rotated(droite, de_haut)
		var q := PhysicsRayQueryParameters3D.create(ici, ici + sens * 3.2, 1, [partie.joueur.get_rid()])
		var v := espace.intersect_ray(q)
		if v.is_empty() or v.rid != r.rid or v.normal.dot(-sens) < 0.22:
			continue
		var h: float = v.position.y - pieds
		if h < 0.15 or h > 2.25:
			continue
		return v
	return {}


## Tire au sort une trouvaille. fort : sur un bon coup, on a plus de chances.
func cherche_un_tresor(source: String, place: Vector3, dehors: Vector3) -> void:
	var chance := (1.6 if reussi else 1.0) * (1.0 + 0.10 * combien) * partie.progres.chance()
	for t: Array in RARES[source]:
		if randf() < t[1] * chance:
			trouve(t[0], randi_range(t[2], t[3]), place, dehors)
			return


func trouve(quoi: String, n: int, place: Vector3, dehors: Vector3) -> void:
	partie.gagne(quoi, n, place, dehors, true, true)
	if quoi in PRECIEUX:
		partie.chiffres.trouvaille(quoi)
		Effets.etincelles(partie.monde, place, dehors, 22)
	partie.a_fait("tresor")


func _process(delta: float) -> void:
	if reste > 0.0:
		reste -= delta
		if reste <= 0.0:
			combien = 0
			Maniement.entrain = 1.0
	if not _point.visible:
		return
	_ne = minf(_ne + delta * 4.5, 1.0)
	if _eclate < 1.0:
		_eclate = minf(_eclate + delta * 3.6, 1.0)
		if _eclate >= 1.0 and _sur == RID():
			_point.visible = false
	_point.set_instance_shader_parameter("ne", _ne)
	_point.set_instance_shader_parameter("eclate", _eclate if _eclate < 1.0 else 0.0)
	if _point.global_position.distance_to(partie.joueur.global_position) > 5.5:      # on est parti
		_point.visible = false
		_sur = RID()
