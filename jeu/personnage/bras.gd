class_name Bras
extends Node3D
## Les deux bras qu'on voit à l'écran.
##
## Chaque attitude (repos, course, saut…) dit où va le poignet, vers où pointe la main
## et combien les doigts sont pliés. On mélange les attitudes, puis on calcule l'épaule,
## le coude et chaque doigt pour que le bras suive.


class Attitude:
	var poignet: Vector3        # position devant les yeux, en mètres (bras droit)
	var pointe: Vector3         # vers où pointent les doigts
	var dos: Vector3            # vers où regarde le dos de la main
	var plis: PackedFloat32Array   # index, majeur, annulaire, auriculaire, pouce
	var ecart: float            # doigts serrés (0) ou écartés

	func _init(p: Vector3, d: Vector3, z: Vector3, l: Array, e: float) -> void:
		poignet = p
		pointe = d
		dos = z
		plis = PackedFloat32Array(l)
		ecart = e

	func melange(autre: Attitude, k: float) -> Attitude:
		var l := []
		for i in 5:
			l.append(lerpf(plis[i], autre.plis[i], k))
		return Attitude.new(poignet.lerp(autre.poignet, k), pointe.lerp(autre.pointe, k),
				dos.lerp(autre.dos, k), l, lerpf(ecart, autre.ecart, k))


class Cote:
	var signe: float            # -1 à gauche, 1 à droite
	var os := {}                # numéro de chaque os
	var repos := {}             # rotation de départ de chaque doigt
	var l1: float               # longueur du bras
	var l2: float               # longueur de l'avant-bras
	var torsion: float          # angle de départ entre le coude et le poignet
	var place: Vector3          # position actuelle du poignet (suit avec un ressort)
	var elan := Vector3.ZERO
	var pointe: Vector3
	var dos: Vector3


const POUCE := 0.42
const EPAULE := Vector3(0.185, -0.235, 0.055)

var repos := Attitude.new(Vector3(0.196, -0.262, -0.335), Vector3(-0.01, 0.42, -0.90), Vector3(0.10, 0.88, 0.44), [0.14, 0.22, 0.29, 0.38, 0.16], 0.03)
var course_devant := Attitude.new(Vector3(0.128, -0.170, -0.355), Vector3(-0.34, 0.66, -0.70), Vector3(0.50, 0.72, 0.42), [1.52, 1.54, 1.54, 1.54, 0.40], 0.0)
var course_derriere := Attitude.new(Vector3(0.262, -0.330, -0.120), Vector3(-0.22, 0.10, -1.0), Vector3(0.66, 0.66, 0.20), [1.52, 1.54, 1.54, 1.54, 0.40], 0.0)
var montee := Attitude.new(Vector3(0.232, -0.205, -0.345), Vector3(0.05, 0.62, -0.78), Vector3(0.24, 0.76, 0.60), [0.10, 0.13, 0.17, 0.24, 0.05], 0.11)
var chute := Attitude.new(Vector3(0.262, -0.222, -0.335), Vector3(0.16, 0.36, -0.93), Vector3(0.10, 0.90, 0.38), [0.06, 0.09, 0.13, 0.18, 0.0], 0.15)

var temps := 0.0
var en_l_air := 0.0
var monte := 0.0
var regard := Vector2.ZERO

var cotes: Array[Cote] = []
var squelette: Skeleton3D

@onready var vue: Vue = get_parent().get_parent()


func _ready() -> void:
	var modele: Node3D = preload("res://personnage/bras.glb").instantiate()
	add_child(modele)
	squelette = modele.find_children("*", "Skeleton3D", true, false)[0]
	habille(modele)
	cotes = [prepare("G", -1.0), prepare("D", 1.0)]


func habille(modele: Node) -> void:
	for m: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		var nom := "tissu" if m.name.begins_with("manche") else "peau"
		m.material_override = load("res://personnage/%s.tres" % nom)
		m.extra_cull_margin = 2.0
		m.layers = 2                    # éclairé par « SoleilDesBras »
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func prepare(lettre: String, signe: float) -> Cote:
	var c := Cote.new()
	c.signe = signe
	for nom in ["epaule", "bras", "avant", "avant2", "main"]:
		c.os[nom] = squelette.find_bone("%s_%s" % [nom, lettre])
	for d in range(1, 6):
		for q in range(1, 4):
			var i := squelette.find_bone("d%d%d_%s" % [d, q, lettre])
			c.os["d%d%d" % [d, q]] = i
			c.repos["d%d%d" % [d, q]] = squelette.get_bone_rest(i).basis.get_rotation_quaternion()

	var e := squelette.get_bone_global_rest(c.os["bras"])
	var k := squelette.get_bone_global_rest(c.os["avant"])
	var p := squelette.get_bone_global_rest(c.os["main"])
	c.l1 = e.origin.distance_to(k.origin)
	c.l2 = k.origin.distance_to(p.origin)
	var charniere := (k.origin - e.origin).cross(p.origin - k.origin).normalized()
	c.torsion = k.basis.y.cross(charniere).signed_angle_to(k.basis.z, k.basis.y)

	c.place = repos.poignet * Vector3(signe, 1, 1)
	c.pointe = repos.pointe * Vector3(signe, 1, 1)
	c.dos = repos.dos * Vector3(signe, 1, 1)
	return c


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	temps += delta
	var j := vue.joueur
	en_l_air = lerpf(en_l_air, 0.0 if j.au_sol else 1.0, 1.0 - exp(-(9.0 if j.au_sol else 12.0) * delta))
	monte = lerpf(monte, smoothstep(-2.5, 2.5, j.velocity.y), 1.0 - exp(-10.0 * delta))
	regard = regard.lerp((vue.souris * 0.00042).limit_length(0.05), 1.0 - exp(-11.0 * delta))

	for c in cotes:
		place_le_bras(c, attitude(c), delta)


func attitude(c: Cote) -> Attitude:
	# Le bras droit part devant quand la jambe gauche avance, et l'inverse.
	var balance := sin(vue.phase) * c.signe
	var marche := vue.pas * (1.0 - vue.course)
	var souffle := sin(temps * 1.45 + c.signe * 0.25)

	var a := repos.melange(repos, 0.0)
	a.poignet += Vector3(0.002 * balance, -0.010 * marche, -0.026 * balance) * marche
	a.poignet.y += 0.010 * absf(balance) * marche + 0.0032 * souffle * (1.0 - vue.course)
	a.pointe += Vector3(0.0, 0.10 * balance * marche + 0.012 * souffle, 0.0)
	for i in 5:
		a.plis[i] += 0.035 * sin(temps * 0.9 + i * 1.1 + c.signe * 2.0) + 0.06 * marche

	if vue.course > 0.001:
		var t := 0.5 + 0.5 * balance
		var foulee := course_derriere.melange(course_devant, t)
		foulee.poignet += Vector3(0.012, -0.030, -0.030) * sin(t * PI)       # le poignet décrit un arc
		a = a.melange(foulee, vue.course)

	if en_l_air > 0.001:
		a = a.melange(chute.melange(montee, monte), en_l_air)

	return a


func place_le_bras(c: Cote, a: Attitude, delta: float) -> void:
	var miroir := Vector3(c.signe, 1, 1)
	var vise := a.poignet * miroir
	vise += Vector3(-regard.x, regard.y, 0.0) * 0.55
	vise.y += vue.choc * 0.55

	# Ressort : le poignet rattrape sa place avec un léger retard, comme un vrai bras.
	var pas_ := minf(delta, 0.033)
	c.elan += ((vise - c.place) * 420.0 - c.elan * 34.0) * pas_
	c.place += c.elan * pas_
	var suit := 1.0 - exp(-15.0 * delta)
	c.pointe = c.pointe.lerp(a.pointe.normalized() * miroir + Vector3(-regard.x, regard.y, 0) * 2.2, suit)
	c.dos = c.dos.lerp(a.dos.normalized() * miroir + Vector3(regard.x * 2.0, 0, 0), suit)

	# Épaule, coude, poignet : un triangle dont on connaît les trois côtés.
	var epaule := EPAULE * miroir
	var vers := c.place - epaule
	var d := clampf(vers.length(), 0.12, (c.l1 + c.l2) * 0.995)
	var axe := vers.normalized()
	var poignet := epaule + axe * d
	var long := (c.l1 * c.l1 - c.l2 * c.l2 + d * d) / (2.0 * d)
	var haut := sqrt(maxf(c.l1 * c.l1 - long * long, 0.0001))
	var bas := Vector3(0.62 * c.signe, -1.0, 0.18)
	bas = (bas - axe * bas.dot(axe)).normalized()
	var coude := epaule + axe * long + bas * haut

	var y1 := (coude - epaule).normalized()
	var y2 := (poignet - coude).normalized()
	var charniere := y1.cross(y2).normalized()

	var b1 := repere(y1, y1.cross(charniere))
	squelette.set_bone_global_pose(c.os["epaule"], Transform3D(b1, epaule))
	squelette.set_bone_global_pose(c.os["bras"], Transform3D(b1, epaule))

	# L'avant-bras tourne petit à petit, du coude jusqu'au poignet.
	var neutre := y2.cross(charniere).rotated(y2, c.torsion)
	var dos := (c.dos - y2 * c.dos.dot(y2)).normalized()
	var angle := neutre.signed_angle_to(dos, y2)
	squelette.set_bone_global_pose(c.os["avant"], Transform3D(repere(y2, neutre.rotated(y2, angle * 0.28)), coude))
	squelette.set_bone_global_pose(c.os["avant2"], Transform3D(repere(y2, neutre.rotated(y2, angle * 0.78)), coude.lerp(poignet, 0.5)))
	squelette.set_bone_global_pose(c.os["main"], Transform3D(repere(c.pointe.normalized(), c.dos), poignet))

	plie_les_doigts(c, a)


func plie_les_doigts(c: Cote, a: Attitude) -> void:
	for doigt in range(1, 6):
		var pli := a.plis[4] if doigt == 1 else a.plis[doigt - 2]
		var parts := [0.55, 0.75, 0.6] if doigt == 1 else [0.80, 1.0, 0.62]
		var cote := 0.0 if doigt == 1 else a.ecart * (3.4 - doigt) * 0.75 * -c.signe
		for q in range(1, 4):
			var nom := "d%d%d" % [doigt, q]
			var r := Quaternion(Vector3.RIGHT, -pli * parts[q - 1])
			if q == 1 and cote != 0.0:
				r = Quaternion(Vector3.BACK, cote) * r
			r = c.repos[nom] * r
			if doigt == 1 and q == 1:
				r = Quaternion(Vector3.BACK, -(POUCE - 0.26 + pli * 1.7) * c.signe) * r        # ramène le pouce près de l'index
			squelette.set_bone_pose_rotation(c.os[nom], r)


## Un repère : Y le long de l'os, Z vers le dos de la main.
static func repere(y: Vector3, z: Vector3) -> Basis:
	var x := y.cross(z).normalized()
	return Basis(x, y, x.cross(y))
