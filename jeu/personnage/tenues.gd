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
	var pouce := 0.0               # 1 : le pouce se referme sur l'index et le majeur (vrai poing)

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
		var m := Attitude.new(poignet.lerp(autre.poignet, k), pointe.lerp(autre.pointe, k),
				dos.lerp(autre.dos, k), l, lerpf(ecart, autre.ecart, k))
		m.pouce = lerpf(pouce, autre.pouce, k)
		return m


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


## Mains vides : les deux poings relâchés, avant-bras qui partent des coins, manches visibles.
## Les mains sont bien écartées pour laisser le milieu de l'écran libre.
static func mains_vides() -> Tenue:
	var t := Tenue.new()

	# La main droite est la main forte : un peu plus haute et plus fermée.
	t.droite = libre()
	t.droite.repos = Attitude.new(Vector3(0.255, -0.186, -0.442), Vector3(-0.42, 0.66, -0.62), Vector3(0.18, 0.70, 0.69), [1.10, 1.20, 1.26, 1.32, 0.39], -0.18)

	# La gauche reste légèrement en retrait : deux mains pareilles, ça fait mannequin.
	t.gauche = libre()
	t.gauche.repos = Attitude.new(Vector3(0.266, -0.199, -0.430), Vector3(-0.42, 0.63, -0.65), Vector3(0.19, 0.72, 0.67), [1.02, 1.14, 1.22, 1.28, 0.37], -0.18)
	return t


# ---------------------------------------------------------------- coup de poing
## La main qui ne frappe pas remonte un peu, poing fermé.
static func garde() -> Attitude:
	return Attitude.new(Vector3(0.232, -0.172, -0.392), Vector3(-0.38, 0.72, -0.58), Vector3(0.24, 0.66, 0.70), [1.42, 1.46, 1.48, 1.50, 0.44], -0.18)


## Une main sous le bord de l'écran, prête à remonter (pour les outils à une main).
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


# ---------------------------------------------------------------- les outils
## Un outil dans la main droite ; la gauche reste libre.
static func avec(outil: String) -> Tenue:
	var t := mains_vides()
	match outil:
		"hache", "pioche":
			t.droite = porte(Vector3(0.205, -0.205, -0.410), Vector3(-0.30, 0.84, -0.46), Vector3(-0.40, -0.30, -0.86))
		"flambeau":
			t.droite = porte(Vector3(0.262, -0.262, -0.470), Vector3(0.06, 0.92, -0.40), Vector3(-0.40, -0.10, -0.91), 0.6)
		"faucille":
			t.droite = porte(Vector3(0.215, -0.200, -0.420), Vector3(-0.28, 0.80, -0.52), Vector3(-0.55, -0.35, -0.76))
		"seau":
			t.droite = porte(Vector3(0.270, -0.060, -0.520), Vector3(-1.0, 0.05, -0.12), Vector3(-0.10, -0.12, -0.99), 0.25)
	return t


## Une main qui porte quelque chose : elle garde le manche dans la même direction en courant et en sautant.
static func porte(poignet: Vector3, manche: Vector3, pointe: Vector3, balance := 1.0) -> Main:
	var m := Main.new()
	m.repos = tient(poignet, manche, pointe)
	m.devant = tient(poignet + Vector3(-0.035, 0.020, -0.030), manche + Vector3(0.05, 0.05, 0.12) * balance, pointe)
	m.derriere = tient(poignet + Vector3(0.030, -0.075, 0.110), manche + Vector3(0.10, 0.10, 0.35) * balance, pointe)
	m.montee = tient(poignet + Vector3(0.0, 0.030, 0.010), manche, pointe)
	m.chute = tient(poignet + Vector3(0.015, 0.045, 0.010), manche + Vector3(0.10, 0.0, 0.10) * balance, pointe)
	return m
