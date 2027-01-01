class_name Silhouette
extends Node3D
## L'ombre du joueur par terre. On ne voit pas son corps : seulement l'ombre d'un homme qui marche, court, s'accroupit ou nage.

const CALQUE := 4                       # un calque à part : cette ombre tombe sur le monde, pas sur ses propres mains

var _joueur: Personnage
var _vue: Vue
var _os := {}                           # nom → articulation
var _lacet := 0.0


func _ready() -> void:
	name = "Silhouette"
	top_level = true
	_joueur = get_parent()
	_vue = _joueur.get_node("Vue")
	var bassin := articulation(self, "bassin", Vector3(0, 0.94, 0))
	morceau(bassin, Vector3(0, 0.02, 0), 0.155, 0.30, Vector3(1.15, 1, 0.80))
	var buste := articulation(bassin, "buste", Vector3(0, 0.12, 0))
	morceau(buste, Vector3(0, 0.22, 0), 0.175, 0.56, Vector3(1.20, 1, 0.74))
	var tete := articulation(buste, "tete", Vector3(0, 0.56, 0))
	morceau(tete, Vector3(0, -0.02, 0), 0.055, 0.14)
	morceau(tete, Vector3(0, 0.12, 0), 0.098, 0.25, Vector3(0.92, 1, 1.05))
	for c: int in [-1, 1]:
		var n := "g" if c < 0 else "d"
		var cuisse := articulation(bassin, "cuisse_" + n, Vector3(0.095 * c, -0.03, 0))
		morceau(cuisse, Vector3(0, -0.21, 0), 0.082, 0.50)
		var mollet := articulation(cuisse, "mollet_" + n, Vector3(0, -0.44, 0))
		morceau(mollet, Vector3(0, -0.20, 0), 0.058, 0.48)
		morceau(mollet, Vector3(0, -0.43, -0.07), 0.048, 0.27, Vector3.ONE, true)
		var bras := articulation(buste, "bras_" + n, Vector3(0.215 * c, 0.42, 0))
		morceau(bras, Vector3(0, -0.14, 0), 0.050, 0.36)
		var avant := articulation(bras, "avant_" + n, Vector3(0, -0.29, 0))
		morceau(avant, Vector3(0, -0.13, 0), 0.040, 0.34)


func articulation(parent: Node3D, nom: String, place: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = place
	parent.add_child(n)
	_os[nom] = n
	return n


func morceau(parent: Node3D, place: Vector3, rayon: float, long: float, forme := Vector3.ONE, couche := false) -> void:
	var c := CapsuleMesh.new()
	c.radius = rayon
	c.height = long
	c.radial_segments = 10
	c.rings = 3
	var m := MeshInstance3D.new()
	m.mesh = c
	m.position = place
	m.scale = forme
	if couche:
		m.rotation.x = PI / 2.0
	m.layers = CALQUE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(m)


func _process(delta: float) -> void:
	visible = _joueur.vie.vivant and not _joueur.assis and not _joueur.nage and not _joueur.plonge
	if not visible:
		return
	_lacet = lerp_angle(_lacet, _vue.lacet, 1.0 - exp(-12.0 * delta))
	var corps := _joueur.get_global_transform_interpolated().origin
	global_transform = Transform3D(Basis(Vector3.UP, _lacet), corps)
	var pas := _vue.pas
	var ampleur := pas * lerpf(0.42, 0.72, _vue.course)
	var s := sin(_vue.phase)
	var bas := clampf(_vue.abaisse / 0.72, 0.0, 1.0)
	var vol := 1.0 if _joueur.vol else 0.0
	(_os.bassin as Node3D).position.y = 0.94 - bas * 0.46 - absf(s) * 0.03 * pas
	(_os.buste as Node3D).rotation.x = -0.05 - bas * 0.55 - pas * lerpf(0.05, 0.20, _vue.course)
	(_os.tete as Node3D).rotation.x = clampf(_vue.tangage * 0.5, -0.5, 0.5) + bas * 0.4
	for c: int in [-1, 1]:
		var n := "g" if c < 0 else "d"
		var a := s * c * ampleur
		(_os["cuisse_" + n] as Node3D).rotation.x = a + bas * 1.55 + vol * 0.10
		(_os["mollet_" + n] as Node3D).rotation.x = -maxf(0.10 * pas + (0.5 - 0.5 * cos(_vue.phase + (0.0 if c > 0 else PI))) * ampleur * 1.5, 0.04) - bas * 2.15 - vol * 0.35
		# les poings levés devant, comme on les voit à l'écran
		(_os["bras_" + n] as Node3D).rotation = Vector3(0.62 - a * 0.35, 0, 0.16 * c)
		(_os["avant_" + n] as Node3D).rotation.x = 1.05 - a * 0.20
