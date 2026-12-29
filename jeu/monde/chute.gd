class_name Chute
extends RigidBody3D
## Le haut d'un arbre qui tombe.
##
## 1. Il craque et commence à pencher, retenu par les dernières fibres.
## 2. Il bascule autour de la cassure, de plus en plus vite.
## 3. À mi-chemin, la physique du moteur prend le relais : il s'écrase, rebondit, s'appuie sur ce qu'il trouve.
## 4. Couché, il perd ses feuilles, puis le tronc s'enfonce et disparaît. La souche reste.

signal au_sol

enum Etape { CRAQUE, BASCULE, TOMBE, COUCHE, PART }

const DUREE_CRAQUE := 1.15              # secondes avant que ça parte vraiment
const ANGLE_CRAQUE := 0.060             # de combien il penche pendant qu'il craque
const FORCE := 3.1                      # plus c'est grand, plus il bascule vite
const ANGLE_LIBRE := 0.80               # à partir d'ici, vraie physique
const REPOS := 3.4                      # temps couché avant de disparaître
const DUREE_DEPART := 3.2
const GROS := 0.24                      # ce qui reste de l'épaisseur du feuillage une fois écrasé
const DENTS := 0.15                     # longueur des éclats de la cassure

static var _cassure: ShaderMaterial

var etape := Etape.CRAQUE
var temps := 0.0
var angle := 0.0
var vitesse := 0.0

var vers: Vector3                       # direction de la chute, à plat
var charniere: Vector3                  # l'arbre tourne autour de ce point
var depart: Transform3D
var axe: Vector3
var hauteur: float                      # hauteur de la cassure sur le tronc
var longueur := 6.0
var espece := "chene"

var _pousse := Vector3.ZERO
var _elan := Vector3.ZERO
var _avant := Vector3.ZERO
var _touche := false
var _houppier := Vector3.ZERO           # centre du feuillage, dans le repère de l'arbre
var _rayon_houppier := 1.5


func commence(arbre: Arbre, h: float, direction: Vector3) -> void:
	hauteur = h
	vers = direction
	espece = arbre.espece()
	depart = arbre.global_transform
	axe = Vector3.UP.cross(vers).normalized()

	# Tant qu'il est accroché, on le déplace nous-mêmes.
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 1
	mass = 300.0
	gravity_scale = 1.25
	angular_damp = 0.7
	linear_damp = 0.05
	contact_monitor = true
	max_contacts_reported = 6
	var matiere := PhysicsMaterial.new()
	matiere.friction = 0.9
	matiere.bounce = 0.05
	physics_material_override = matiere
	global_transform = depart

	coupe_en_deux(arbre)
	donne_une_forme(arbre)

	var c := arbre.centre(h)
	var bord := arbre.rayon_vers(h, angle_local(arbre, vers))
	charniere = arbre.to_global(Vector3(c.x, h, c.z)) + vers * bord * 0.7
	Sons.joue(self, "craque", charniere, 0.0, randf_range(0.92, 1.05), 30.0)


func angle_local(arbre: Arbre, direction: Vector3) -> float:
	var d := arbre.global_basis.inverse() * direction
	return atan2(d.z, d.x)


# ---------------------------------------------------------------- la coupure
func coupe_en_deux(arbre: Arbre) -> void:
	var c := arbre.centre(hauteur)
	var dents := clampf(c.w * 0.75, 0.05, DENTS)
	var bout := disque(arbre)

	# La souche : une copie du tronc, dont on ne garde que le bas.
	var souche := arbre.get_node("Bois0").duplicate() as MeshInstance3D
	souche.name = "Souche"
	souche.visibility_range_end = 0.0
	arbre.add_child(souche)
	recopie(arbre.get_node("Bois0"), souche, arbre)
	souche.set_instance_shader_parameter("coupe", Vector4(hauteur, -1.0, dents, 0))
	pose_le_bout(arbre, souche, bout, arbre, -1.0, dents)

	# Le reste s'en va avec l'arbre qui tombe.
	for n in arbre.get_children():
		if n is MeshInstance3D and n != souche and n.name != "BoutCasse":
			n.reparent(self)
			if n.name.begins_with("Bois"):
				n.set_instance_shader_parameter("coupe", Vector4(hauteur, 1.0, dents, 0))
			if n.name == "Feuilles0":
				var b: AABB = n.mesh.get_aabb()
				_houppier = b.get_center()
				_rayon_houppier = minf(b.size.x, b.size.z) * 0.5
				longueur = b.end.y
	pose_le_bout(self, get_node("Bois0"), bout, arbre, 1.0, dents)


func recopie(modele: MeshInstance3D, copie: MeshInstance3D, arbre: Arbre) -> void:
	copie.set_instance_shader_parameter("graine", modele.get_instance_shader_parameter("graine"))
	for i in arbre.creux.size():
		copie.set_instance_shader_parameter("coup_%d" % (i + 1), arbre.creux[i])


func pose_le_bout(parent: Node3D, modele: MeshInstance3D, forme: ArrayMesh, arbre: Arbre, sens: float, dents: float) -> void:
	var n := MeshInstance3D.new()
	n.name = "BoutCasse"
	n.mesh = forme
	n.extra_cull_margin = 0.5
	parent.add_child(n)
	recopie(modele, n, arbre)
	n.set_instance_shader_parameter("coupe", Vector4(hauteur, sens, dents, 0))


## Un disque finement découpé, de la forme exacte du tronc à cette hauteur.
func disque(arbre: Arbre) -> ArrayMesh:
	const TOURS := 22
	const COTES := 72
	var c := arbre.centre(hauteur)
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	var suite := PackedInt32Array()
	for t in TOURS + 1:
		var f := float(t) / TOURS
		for k in COTES + 1:
			var a := TAU * k / COTES
			var d := Vector3(cos(a), 0, sin(a))
			points.append(Vector3(c.x, hauteur, c.z) + d * arbre.rayon_vers(hauteur, a) * f * 0.985)
			normales.append(d)
			uv.append(Vector2(f, float(k) / COTES))
			if t < TOURS and k < COTES:
				var i := t * (COTES + 1) + k
				suite.append_array([i, i + 1, i + COTES + 2, i, i + COTES + 2, i + COTES + 1])
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = points
	l[Mesh.ARRAY_NORMAL] = normales
	l[Mesh.ARRAY_TEX_UV] = uv
	l[Mesh.ARRAY_INDEX] = suite
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	m.surface_set_material(0, matiere_de_la_cassure())
	return m


static func matiere_de_la_cassure() -> ShaderMaterial:
	if _cassure == null:
		_cassure = ShaderMaterial.new()
		_cassure.shader = preload("res://monde/cassure.gdshader")
	return _cassure


## Les formes solides : le tronc qui tombe, deux boules souples pour le feuillage, et ce qui reste de la souche.
func donne_une_forme(arbre: Arbre) -> void:
	for n in arbre.get_children():
		if n is CollisionShape3D:
			n.queue_free()
	var pied := arbre.centre(0.0)
	var haut := arbre.centre(hauteur)
	arbre.add_child(capsule(Vector3(pied.x, -0.2, pied.z), Vector3(haut.x, hauteur - haut.w, haut.z), haut.w))

	var points: Array = arbre.get_meta("axe")
	var bas := Vector3(haut.x, hauteur + haut.w, haut.z)
	for p in points:
		if p[1] > hauteur + 0.5:
			var suivant := Vector3(p[0], p[1], p[2])
			add_child(capsule(bas, suivant, p[3] * 0.95))
			bas = suivant
	add_child(capsule(bas, _houppier + Vector3.UP * _rayon_houppier * 0.6, 0.09))

	# Les branches s'écrasent : les boules sont bien plus petites que le feuillage.
	var coeur := Vector3(lerpf(haut.x, _houppier.x, 0.5), _houppier.y, lerpf(haut.z, _houppier.z, 0.5))
	boule(coeur - Vector3.UP * _rayon_houppier * 0.25, _rayon_houppier * GROS)
	boule(coeur + Vector3.UP * _rayon_houppier * 0.45, _rayon_houppier * GROS * 0.85)

	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(haut.x, hauteur, haut.z).lerp(coeur, 0.40)
	var l2 := longueur * longueur
	inertia = Vector3(mass * l2 / 11.0, mass * 0.9, mass * l2 / 11.0)


func capsule(a: Vector3, b: Vector3, rayon: float) -> CollisionShape3D:
	var c := CapsuleShape3D.new()
	c.radius = maxf(rayon, 0.03)
	c.height = a.distance_to(b) + c.radius * 2.0
	var n := CollisionShape3D.new()
	n.shape = c
	n.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0)
	return n


func boule(place: Vector3, rayon: float) -> void:
	var s := SphereShape3D.new()
	s.radius = rayon
	var n := CollisionShape3D.new()
	n.shape = s
	n.position = place
	add_child(n)


# ---------------------------------------------------------------- le mouvement
func _physics_process(delta: float) -> void:
	temps += delta
	match etape:
		Etape.CRAQUE:
			# Il penche par à-coups : chaque fibre qui lâche le fait avancer un peu.
			var f := temps / DUREE_CRAQUE
			var marches := (floorf(f * 5.0) + smoothstep(0.0, 0.35, fposmod(f * 5.0, 1.0))) / 5.0
			angle = ANGLE_CRAQUE * lerpf(f * f, marches, 0.55)
			tourne()
			if temps >= DUREE_CRAQUE:
				vitesse = 0.13
				passe_a(Etape.BASCULE)
				Sons.joue(self, "chute", charniere + Vector3.UP * 3.0, -2.0, randf_range(0.92, 1.05), 26.0)
				Effets.feuilles_qui_suivent(self, _houppier, _rayon_houppier, espece)
		Etape.BASCULE:
			vitesse += FORCE * sin(angle) * delta
			angle += vitesse * delta
			tourne()
			if angle >= ANGLE_LIBRE:
				libere()
		Etape.TOMBE:
			retient(delta)
			if not _touche and temps > 0.10 and (linear_velocity - _avant).length() > 1.1:
				touche_le_sol()
			_avant = linear_velocity
			if _touche and temps > 1.0 and (linear_velocity.length() < 0.10 and angular_velocity.length() < 0.06 or temps > 4.0):
				passe_a(Etape.COUCHE)
				freeze = true
				collision_layer = 1             # maintenant qu'il ne bouge plus, on peut marcher dessus
		Etape.COUCHE:
			if temps > REPOS:
				passe_a(Etape.PART)
				collision_layer = 0
				Effets.feuilles(get_parent(), to_global(_houppier), Vector3.ONE * _rayon_houppier * 0.7, espece, 70, 0.4)
		Etape.PART:
			var f := temps / DUREE_DEPART
			for n in get_children():
				if n is MeshInstance3D:
					if n.name.begins_with("Fruits"):
						n.visible = n.visible and f < 0.2
					elif n.name.begins_with("Bois") or n.name == "BoutCasse":
						n.set_instance_shader_parameter("reste", 1.0 - smoothstep(0.22, 1.0, f))
					else:
						n.set_instance_shader_parameter("reste", 1.0 - smoothstep(0.0, 0.45, f))
			if f > 0.55:
				global_position.y -= delta * 0.10
			if f >= 1.0:
				queue_free()
	balance(delta)


## Il tombe droit devant : les branches s'accrochent au sol et l'empêchent de rouler ou de rebondir comme une balle.
func retient(delta: float) -> void:
	var w := angular_velocity
	var droit := axe * w.dot(axe)
	var travers := w - droit
	angular_velocity = droit * exp(-delta * (1.6 if _touche else 0.0)) + travers * exp(-delta * (14.0 if _touche else 5.0))
	if _touche:
		var v := linear_velocity
		var plat := exp(-delta * 3.2)
		linear_velocity = Vector3(v.x * plat, v.y * (exp(-delta * 7.0) if v.y > 0.0 else 1.0), v.z * plat)


func passe_a(suite: Etape) -> void:
	etape = suite
	temps = 0.0


func tourne() -> void:
	var r := Basis(axe, angle)
	global_transform = Transform3D(r, charniere) * Transform3D(Basis.IDENTITY, -charniere) * depart


func libere() -> void:
	passe_a(Etape.TOMBE)
	freeze = false
	angular_velocity = axe * vitesse
	linear_velocity = angular_velocity.cross(to_global(center_of_mass) - charniere)
	_avant = linear_velocity


func touche_le_sol() -> void:
	_touche = true
	var ici := to_global(_houppier)
	ici.y = 0.0
	var pied := to_global(Vector3(center_of_mass.x, hauteur, center_of_mass.z))
	Sons.joue(self, "impact", ici, 2.0, randf_range(0.93, 1.05), 45.0)
	Effets.poussiere_de_chute(get_parent(), pied, ici, _rayon_houppier)
	Effets.feuilles(get_parent(), to_global(_houppier), Vector3(_rayon_houppier, _rayon_houppier * 0.5, _rayon_houppier) * 0.8, espece, 130, 2.6)
	_elan += global_basis.inverse() * Vector3.DOWN * 9.0
	au_sol.emit()
	var camera := get_viewport().get_camera_3d()
	if camera and camera.get_parent() is Vue:
		var loin := camera.global_position.distance_to(ici)
		camera.get_parent().tremble(clampf(9.0 / maxf(loin, 4.0), 0.0, 1.0) * 0.85)


## Les branches traînent derrière pendant la chute, puis fouettent au moment du choc.
func balance(delta: float) -> void:
	var tire := Vector3.ZERO
	if etape == Etape.BASCULE:
		tire = global_basis.inverse() * (-vers + Vector3.UP * 0.6) * vitesse * 0.42
	elif etape == Etape.TOMBE and not _touche:
		tire = global_basis.inverse() * (-linear_velocity.limit_length(9.0) * 0.075)
	elif etape != Etape.CRAQUE:
		tire = global_basis.inverse() * Vector3.DOWN * (1.5 if espece == "saule" else 0.40)      # couché, les branches retombent
	_elan += ((tire - _pousse) * 190.0 - _elan * 7.5) * delta
	_pousse += _elan * delta
	for n in get_children():
		if n is MeshInstance3D:
			n.set_instance_shader_parameter("pousse", _pousse)
