class_name Tenues
## Les poses des mains.
##
## Une « tenue » dit comment se placent les deux mains selon ce qu'on porte :
## mains vides pour l'instant, puis une hache, un fusil, une lampe…
## Pour ajouter un outil : écrire une nouvelle tenue ici, puis appeler bras.change_tenue().


## Une position de main. Tout est écrit pour la main droite ; la gauche est son miroir.
class Attitude:
	var poignet: Vector3           # position devant les yeux, en mètres
	var pointe: Vector3            # vers où pointent les doigts
	var dos: Vector3               # vers où regarde le dos de la main
	var plis: PackedFloat32Array   # index, majeur, annulaire, auriculaire, pouce
	var ecart: float               # doigts serrés (0) ou écartés

	func _init(p: Vector3, d: Vector3, z: Vector3, l: Array, e := 0.0) -> void:
		poignet = p
		pointe = d.normalized()
		dos = z.normalized()
		plis = PackedFloat32Array(l)
		ecart = e

	func melange(autre: Attitude, k: float) -> Attitude:
		var l := []
		for i in 5:
			l.append(lerpf(plis[i], autre.plis[i], k))
		return Attitude.new(poignet.lerp(autre.poignet, k), pointe.lerp(autre.pointe, k),
				dos.lerp(autre.dos, k), l, lerpf(ecart, autre.ecart, k))


## Tout ce que fait une main avec une tenue.
class Main:
	var repos: Attitude
	var devant: Attitude           # en course, bras devant
	var derriere: Attitude         # en course, bras derrière
	var montee: Attitude           # en sautant
	var chute: Attitude            # en retombant


class Tenue:
	var droite: Main
	var gauche: Main


## Mains vides : au repos et en marchant, on ne voit que la main droite.
## La gauche attend sous l'écran ; elle arrive pour courir, sauter, et plus tard pour tenir un fusil ou une lampe.
static func mains_vides() -> Tenue:
	var t := Tenue.new()
	t.droite = libre()
	t.droite.repos = Attitude.new(Vector3(0.268, -0.196, -0.445), Vector3(-0.44, 0.66, -0.61), Vector3(0.18, 0.70, 0.69), [1.06, 1.17, 1.24, 1.30, 0.39], -0.18)
	t.gauche = libre()
	t.gauche.repos = cachee()
	return t


## Les deux mains toujours visibles. La gauche est un peu en retrait et plus ouverte.
static func deux_mains() -> Tenue:
	var t := Tenue.new()
	t.droite = libre()
	t.droite.repos = Attitude.new(Vector3(0.184, -0.186, -0.425), Vector3(-0.33, 0.69, -0.64), Vector3(0.31, 0.61, 0.73), [0.98, 1.10, 1.18, 1.25, 0.36], -0.15)
	t.gauche = libre()
	t.gauche.repos = Attitude.new(Vector3(0.206, -0.202, -0.400), Vector3(-0.30, 0.65, -0.70), Vector3(0.30, 0.64, 0.71), [0.86, 1.02, 1.13, 1.22, 0.33], -0.15)
	return t


## Rien à l'écran au repos : les mains n'apparaissent que pour courir et sauter.
static func mains_baissees() -> Tenue:
	var t := Tenue.new()
	t.droite = libre()
	t.droite.repos = cachee()
	t.gauche = libre()
	t.gauche.repos = cachee()
	return t


## Une main sous le bord de l'écran, prête à remonter.
static func cachee() -> Attitude:
	return Attitude.new(Vector3(0.270, -0.460, -0.260), Vector3(-0.20, 0.30, -0.93), Vector3(0.40, 0.80, 0.40), [1.0, 1.1, 1.2, 1.25, 0.36], -0.15)


## Une main qui ne tient rien : ses gestes pour courir et sauter.
static func libre() -> Main:
	var m := Main.new()
	m.devant = Attitude.new(Vector3(0.150, -0.150, -0.410), Vector3(-0.34, 0.70, -0.63), Vector3(0.40, 0.66, 0.62), [1.42, 1.46, 1.48, 1.50, 0.40], -0.15)
	m.derriere = Attitude.new(Vector3(0.275, -0.330, -0.170), Vector3(-0.24, 0.22, -0.95), Vector3(0.56, 0.72, 0.30), [1.42, 1.46, 1.48, 1.50, 0.40], -0.15)
	m.montee = Attitude.new(Vector3(0.232, -0.150, -0.420), Vector3(-0.10, 0.74, -0.66), Vector3(0.28, 0.64, 0.70), [0.30, 0.40, 0.50, 0.58, 0.14], 0.03)
	m.chute = Attitude.new(Vector3(0.268, -0.165, -0.410), Vector3(0.02, 0.50, -0.86), Vector3(0.20, 0.82, 0.52), [0.16, 0.22, 0.28, 0.34, 0.06], 0.10)
	return m


## Une main refermée sur un manche. « manche » : la direction du manche, du petit doigt vers le pouce.
static func tient(poignet: Vector3, manche: Vector3, pointe: Vector3, serre := 1.0) -> Attitude:
	manche = manche.normalized()
	var y := (pointe - manche * pointe.dot(manche)).normalized()
	return Attitude.new(poignet, y, (-manche).cross(y), [1.22 * serre, 1.26 * serre, 1.30 * serre, 1.34 * serre, 0.62], -0.15)
