class_name Coup
## Le mouvement d'un coup de poing, image clé par image clé.
##
## Comme un vrai coup : l'épaule recule et le poing se charge près des côtes, le corps tourne, le bras se déplie
## pendant que le poing pivote, il s'écrase dans le bois, reste collé un instant, rebondit, puis revient par en bas.
## Tout est écrit pour la main droite, vu par les yeux (x à droite, y en haut, -z devant). La gauche est son miroir.

enum Genre { DROIT, CROCHET, PLONGEANT }

const CONTACT := 0.240                  # le poing touche
const DUREE := 0.585


class Cle:
	var t: float
	var main: Tenues.Attitude
	var epaule: Vector3                 # de combien l'épaule bouge
	var coude: float                    # 0 : coude vers le bas, 1 : coude écarté
	var torse: float                    # -1 : le corps est armé, 1 : il a tourné avec le poing
	var tendu: float                    # 1 : bras complètement parti

	func _init(t_: float, main_: Tenues.Attitude, epaule_: Vector3, coude_: float, torse_: float, tendu_: float) -> void:
		t = t_
		main = main_
		epaule = epaule_
		coude = coude_
		torse = torse_
		tendu = tendu_


## Ce que le bras et la caméra doivent faire à un moment donné.
class Etat:
	var main: Tenues.Attitude
	var epaule := Vector3.ZERO
	var coude := 0.0
	var torse := 0.0
	var tendu := 0.0
	var poids := 0.0                    # 0 : la pose normale, 1 : entièrement le coup de poing


## Prépare un coup. distance : jusqu'où aller. cote : la cible est un peu à droite (+). haut : hauteur du point visé.
static func prepare(genre: int, distance: float, cote: float, haut: float) -> Array[Cle]:
	var ferme := [1.56, 1.60, 1.62, 1.62, 0.56]
	var serre := [1.62, 1.66, 1.68, 1.68, 0.62]
	var souple := [1.42, 1.46, 1.48, 1.50, 0.44]
	var x := 0.060 + cote
	var y := -0.098 + haut
	var z := -distance + 0.165

	var l: Array[Cle] = [
		cle(0.000, Vector3(0.215, -0.200, -0.405), Vector3(-0.36, 0.70, -0.62), Vector3(0.34, 0.66, 0.66), souple, Vector3.ZERO, 0.0, 0.0, 0.0),
		cle(0.075, Vector3(0.258, -0.186, -0.335), Vector3(-0.22, 0.45, -0.86), Vector3(0.58, 0.72, 0.38), ferme, Vector3(0.010, -0.010, 0.030), 0.15, -0.45, 0.0),
		cle(0.145, Vector3(0.276, -0.172, -0.262), Vector3(-0.10, 0.24, -0.97), Vector3(0.80, 0.56, 0.20), ferme, Vector3(0.015, -0.010, 0.055), 0.25, -0.75, 0.0),
		cle(0.180, Vector3(0.236, -0.158, -0.345), Vector3(-0.12, 0.22, -0.97), Vector3(0.68, 0.70, 0.20), serre, Vector3(0.025, 0.000, 0.000), 0.45, -0.10, 0.15),
		cle(0.210, Vector3(x + 0.080, y - 0.036, z + 0.125), Vector3(-0.16, 0.26, -1.0), Vector3(0.56, 0.80, 0.22), serre, Vector3(0.040, 0.020, -0.090), 0.60, 0.60, 0.60),
		cle(CONTACT, Vector3(x, y, z), Vector3(-0.20, 0.32, -1.0), Vector3(0.42, 0.87, 0.28), serre, Vector3(0.050, 0.030, -0.150), 0.50, 1.00, 1.00),
		cle(0.262, Vector3(x - 0.010, y - 0.004, z - 0.022), Vector3(-0.26, 0.24, -1.0), Vector3(0.36, 0.90, 0.22), serre, Vector3(0.045, 0.030, -0.170), 0.45, 1.06, 1.00),
		cle(0.315, Vector3(x + 0.004, y - 0.020, z - 0.004), Vector3(-0.22, 0.34, -1.0), Vector3(0.42, 0.86, 0.32), ferme, Vector3(0.045, 0.015, -0.150), 0.40, 0.92, 0.95),
		cle(0.365, Vector3(x + 0.055, y + 0.006, z + 0.105), Vector3(-0.24, 0.46, -0.88), Vector3(0.50, 0.80, 0.40), souple, Vector3(0.040, 0.000, -0.100), 0.30, 0.50, 0.70),
		cle(0.450, Vector3(0.205, -0.222, -0.425), Vector3(-0.34, 0.62, -0.70), Vector3(0.40, 0.68, 0.62), souple, Vector3(0.010, -0.010, -0.030), 0.10, 0.10, 0.20),
		cle(DUREE, Vector3(0.210, -0.205, -0.410), Vector3(-0.36, 0.70, -0.62), Vector3(0.34, 0.66, 0.66), souple, Vector3.ZERO, 0.0, 0.0, 0.0),
	]

	match genre:
		Genre.CROCHET:                      # il arrive par le côté, coude levé
			l[2].main.poignet += Vector3(0.040, -0.005, 0.010)
			l[3].main.poignet += Vector3(0.080, 0.015, 0.000)
			l[4].main.poignet += Vector3(0.085, 0.012, 0.010)
			for i in [3, 4, 5, 6, 7]:
				l[i].coude += 0.55
				l[i].main.pointe = (l[i].main.pointe + Vector3(-0.30, -0.02, 0.0)).normalized()
				l[i].torse *= 1.25
			for i in [5, 6, 7]:
				l[i].main.poignet += Vector3(0.040, 0.004, 0.014)
		Genre.PLONGEANT:                    # il part de plus haut et retombe sur le bois
			l[1].main.poignet += Vector3(0.0, 0.040, 0.0)
			l[2].main.poignet += Vector3(-0.010, 0.050, -0.010)
			l[3].main.poignet += Vector3(-0.010, 0.078, -0.010)
			l[4].main.poignet += Vector3(-0.010, 0.072, 0.0)
			for i in [4, 5, 6, 7]:
				l[i].main.pointe = (l[i].main.pointe + Vector3(-0.04, -0.10, 0.0)).normalized()
				l[i].coude += 0.35
				l[i].main.dos = (l[i].main.dos + Vector3(0.0, 0.05, -0.08)).normalized()
			l[5].main.poignet.y += 0.034
			l[6].main.poignet.y += 0.016
			l[7].main.poignet.y -= 0.010
	return l


# ---------------------------------------------------------------- avec un outil, et les petits gestes
## Un geste : ses images clés, sa durée, et le moment où il touche.
class Geste:
	var cles: Array[Cle]
	var duree: float
	var contact: float

	func _init(cles_: Array[Cle], duree_: float, contact_: float) -> void:
		cles = cles_
		duree = duree_
		contact = contact_


## Les coups d'outil et les gestes de tous les jours. haut : à quelle hauteur est la cible.
static func geste(nom: String, haut := 0.0) -> Geste:
	match nom:
		# La hache monte à droite de la tête, puis s'abat en travers du tronc.
		"hache": return Geste.new([
			tenu(0.000, Vector3(0.205, -0.205, -0.410), Vector3(-0.30, 0.84, -0.46), Vector3(-0.40, -0.30, -0.86), 0.0, 0.0),
			tenu(0.130, Vector3(0.290, -0.120, -0.330), Vector3(0.16, 0.95, 0.05), Vector3(-0.45, 0.05, -0.88), -0.45, 0.0),
			tenu(0.235, Vector3(0.330, -0.035, -0.265), Vector3(0.52, 0.76, 0.36), Vector3(-0.62, 0.05, -0.78), -0.85, 0.0),
			tenu(0.300, Vector3(0.290, -0.050, -0.360), Vector3(0.40, 0.80, -0.42), Vector3(-0.80, 0.05, -0.55), -0.20, 0.3),
			tenu(0.350, Vector3(0.190, -0.130 + haut, -0.500), Vector3(0.02, 0.46, -0.89), Vector3(-0.90, -0.36, -0.20), 0.80, 0.9),
			tenu(0.380, Vector3(0.170, -0.140 + haut, -0.515), Vector3(-0.06, 0.40, -0.91), Vector3(-0.92, -0.34, -0.10), 1.00, 1.0),
			tenu(0.450, Vector3(0.174, -0.142 + haut, -0.508), Vector3(-0.04, 0.42, -0.90), Vector3(-0.92, -0.34, -0.12), 0.95, 1.0),
			tenu(0.560, Vector3(0.235, -0.170, -0.420), Vector3(0.02, 0.74, -0.66), Vector3(-0.72, -0.30, -0.60), 0.35, 0.4),
			tenu(0.760, Vector3(0.205, -0.205, -0.410), Vector3(-0.30, 0.84, -0.46), Vector3(-0.40, -0.30, -0.86), 0.0, 0.0),
		], 0.76, 0.365)
		# La pioche passe au-dessus de l'épaule et retombe droit devant, la pointe en premier.
		"pioche": return Geste.new([
			tenu(0.000, Vector3(0.205, -0.205, -0.410), Vector3(-0.30, 0.84, -0.46), Vector3(-0.40, -0.30, -0.86), 0.0, 0.0),
			tenu(0.140, Vector3(0.235, -0.110, -0.360), Vector3(-0.10, 0.98, 0.05), Vector3(-0.20, 0.05, -0.97), -0.40, 0.0),
			tenu(0.260, Vector3(0.235, 0.010, -0.300), Vector3(0.04, 0.80, 0.60), Vector3(-0.14, 0.60, -0.79), -0.75, 0.0),
			tenu(0.330, Vector3(0.205, 0.000, -0.400), Vector3(-0.02, 0.98, -0.20), Vector3(-0.14, -0.20, -0.97), -0.10, 0.4),
			tenu(0.385, Vector3(0.150, -0.110 + haut, -0.500), Vector3(-0.10, 0.52, -0.85), Vector3(-0.14, -0.84, -0.52), 0.85, 0.9),
			tenu(0.410, Vector3(0.140, -0.135 + haut, -0.510), Vector3(-0.12, 0.40, -0.91), Vector3(-0.14, -0.90, -0.40), 1.00, 1.0),
			tenu(0.480, Vector3(0.144, -0.130 + haut, -0.505), Vector3(-0.12, 0.43, -0.90), Vector3(-0.14, -0.89, -0.42), 0.95, 1.0),
			tenu(0.590, Vector3(0.190, -0.170, -0.430), Vector3(-0.20, 0.76, -0.62), Vector3(-0.26, -0.55, -0.79), 0.30, 0.4),
			tenu(0.800, Vector3(0.205, -0.205, -0.410), Vector3(-0.30, 0.84, -0.46), Vector3(-0.40, -0.30, -0.86), 0.0, 0.0),
		], 0.80, 0.395)
		# La faucille balaie de droite à gauche, au ras des plantes.
		"faucille": return Geste.new([
			tenu(0.000, Vector3(0.215, -0.200, -0.420), Vector3(-0.28, 0.80, -0.52), Vector3(-0.55, -0.35, -0.76), 0.0, 0.0),
			tenu(0.130, Vector3(0.335, -0.155, -0.330), Vector3(0.72, 0.42, -0.55), Vector3(-0.45, -0.10, -0.89), -0.70, 0.0),
			tenu(0.220, Vector3(0.300, -0.190, -0.450), Vector3(0.50, 0.12, -0.86), Vector3(-0.86, -0.06, -0.50), 0.20, 0.5),
			tenu(0.290, Vector3(0.130, -0.225, -0.540), Vector3(-0.10, 0.05, -0.99), Vector3(-0.99, -0.06, 0.10), 0.90, 1.0),
			tenu(0.360, Vector3(-0.050, -0.215, -0.480), Vector3(-0.72, 0.10, -0.69), Vector3(-0.68, -0.04, 0.73), 1.10, 0.8),
			tenu(0.480, Vector3(0.090, -0.215, -0.420), Vector3(-0.55, 0.62, -0.56), Vector3(-0.70, -0.30, -0.64), 0.35, 0.3),
			tenu(0.660, Vector3(0.215, -0.200, -0.420), Vector3(-0.28, 0.80, -0.52), Vector3(-0.55, -0.35, -0.76), 0.0, 0.0),
		], 0.66, 0.27)
		# Le seau plonge devant soi, puis remonte. Le même geste sert à arroser.
		"seau": return Geste.new([
			tenu(0.000, Vector3(0.270, -0.060, -0.520), Vector3(-1.0, 0.05, -0.12), Vector3(-0.10, -0.12, -0.99), 0.0, 0.0),
			tenu(0.180, Vector3(0.200, -0.070, -0.580), Vector3(-0.96, 0.05, -0.26), Vector3(-0.20, -0.55, -0.81), 0.30, 0.6),
			tenu(0.330, Vector3(0.150, -0.130, -0.610), Vector3(-0.94, 0.02, -0.33), Vector3(-0.25, -0.80, -0.55), 0.55, 0.9),
			tenu(0.480, Vector3(0.200, -0.080, -0.570), Vector3(-0.96, 0.05, -0.25), Vector3(-0.18, -0.50, -0.85), 0.30, 0.5),
			tenu(0.720, Vector3(0.270, -0.060, -0.520), Vector3(-1.0, 0.05, -0.12), Vector3(-0.10, -0.12, -0.99), 0.0, 0.0),
		], 0.72, 0.30)
		# La main gauche va chercher quelque chose devant, se referme dessus, et revient.
		"cueille": return Geste.new([
			libre(0.000, Vector3(0.266, -0.199, -0.430), Vector3(-0.42, 0.63, -0.65), Vector3(0.19, 0.72, 0.67), [1.02, 1.14, 1.22, 1.28, 0.37], 0.0),
			libre(0.090, Vector3(0.170, -0.185, -0.560), Vector3(-0.25, 0.10, -0.96), Vector3(0.25, 0.90, 0.30), [0.35, 0.42, 0.50, 0.58, 0.10], 0.35),
			libre(0.170, Vector3(0.095, -0.215, -0.640), Vector3(-0.16, -0.32, -0.93), Vector3(0.30, 0.86, -0.20), [0.55, 0.60, 0.66, 0.72, 0.25], 0.60),
			libre(0.230, Vector3(0.095, -0.205, -0.620), Vector3(-0.18, -0.20, -0.96), Vector3(0.30, 0.88, -0.10), [1.25, 1.30, 1.34, 1.38, 0.50], 0.55),
			libre(0.310, Vector3(0.190, -0.250, -0.450), Vector3(-0.35, 0.30, -0.88), Vector3(0.25, 0.86, 0.40), [1.30, 1.34, 1.38, 1.42, 0.50], 0.15),
			libre(0.420, Vector3(0.266, -0.199, -0.430), Vector3(-0.42, 0.63, -0.65), Vector3(0.19, 0.72, 0.67), [1.02, 1.14, 1.22, 1.28, 0.37], 0.0),
		], 0.42, 0.17)
	# Porter à la bouche (manger, boire dans le creux de la main).
	return Geste.new([
		libre(0.000, Vector3(0.266, -0.199, -0.430), Vector3(-0.42, 0.63, -0.65), Vector3(0.19, 0.72, 0.67), [1.02, 1.14, 1.22, 1.28, 0.37], 0.0),
		libre(0.130, Vector3(0.130, -0.250, -0.480), Vector3(-0.60, 0.20, -0.77), Vector3(0.40, -0.30, 0.30), [0.85, 0.90, 0.95, 1.00, 0.45], 0.20),
		libre(0.260, Vector3(0.060, -0.165, -0.300), Vector3(-0.75, 0.62, -0.10), Vector3(0.45, 0.10, -0.86), [0.95, 1.00, 1.05, 1.10, 0.50], 0.10),
		libre(0.390, Vector3(0.060, -0.160, -0.285), Vector3(-0.75, 0.64, -0.05), Vector3(0.45, 0.10, -0.86), [0.95, 1.00, 1.05, 1.10, 0.50], 0.10),
		libre(0.560, Vector3(0.266, -0.199, -0.430), Vector3(-0.42, 0.63, -0.65), Vector3(0.19, 0.72, 0.67), [1.02, 1.14, 1.22, 1.28, 0.37], 0.0),
	], 0.56, 0.28)


## Une image clé, la main refermée sur un manche.
static func tenu(t: float, poignet: Vector3, manche: Vector3, pointe: Vector3, torse: float, tendu: float) -> Cle:
	return Cle.new(t, Tenues.tient(poignet, manche, pointe), Vector3(0.020, 0.010, -0.060) * maxf(torse, 0.0), 0.35 * absf(torse), torse, tendu)


## Une image clé, la main libre.
static func libre(t: float, poignet: Vector3, pointe: Vector3, dos: Vector3, plis: Array, tendu: float) -> Cle:
	return Cle.new(t, Tenues.Attitude.new(poignet, pointe, dos, plis, -0.10), Vector3(0.0, 0.0, -0.10) * tendu, 0.2 * tendu, tendu * 0.25, tendu)


static func cle(t: float, poignet: Vector3, pointe: Vector3, dos: Vector3, plis: Array, epaule: Vector3, coude: float, torse: float, tendu: float) -> Cle:
	var main := Tenues.Attitude.new(poignet, pointe, dos, plis, -0.20)
	main.pouce = smoothstep(1.44, 1.56, plis[0])            # poing serré : le pouce se referme dessus
	return Cle.new(t, main, epaule, coude, torse, tendu)


## La pose au temps t : on passe par toutes les images clés, avec une courbe bien lisse.
static func etat(l: Array[Cle], t: float, total := DUREE, contact := CONTACT) -> Etat:
	var i := 0
	while i < l.size() - 2 and t >= l[i + 1].t:
		i += 1
	var a := l[i]
	var b := l[i + 1]
	var avant := l[maxi(i - 1, 0)]
	var apres := l[mini(i + 2, l.size() - 1)]
	var duree := b.t - a.t
	var f := clampf((t - a.t) / duree, 0.0, 1.0)
	var ka := duree / maxf(b.t - avant.t, 0.001)
	var kb := duree / maxf(apres.t - a.t, 0.001)

	var e := Etat.new()
	e.main = a.main.melange(b.main, f)
	e.main.poignet = courbe(avant.main.poignet, a.main.poignet, b.main.poignet, apres.main.poignet, f, ka, kb)
	e.main.pointe = courbe(avant.main.pointe, a.main.pointe, b.main.pointe, apres.main.pointe, f, ka, kb).normalized()
	e.main.dos = courbe(avant.main.dos, a.main.dos, b.main.dos, apres.main.dos, f, ka, kb).normalized()
	e.epaule = courbe(avant.epaule, a.epaule, b.epaule, apres.epaule, f, ka, kb)
	var n := courbe(Vector3(avant.coude, avant.torse, avant.tendu), Vector3(a.coude, a.torse, a.tendu),
			Vector3(b.coude, b.torse, b.tendu), Vector3(apres.coude, apres.torse, apres.tendu), f, ka, kb)
	e.coude = n.x
	e.torse = n.y
	e.tendu = clampf(n.z, 0.0, 1.0)
	e.poids = smoothstep(0.0, 0.065, t) * (1.0 - smoothstep(total * 0.718, total, t))

	# Le choc fait vibrer l'avant-bras un court instant.
	if t > contact:
		var s := t - contact
		var tremble := sin(s * 165.0) * exp(-s * 24.0)
		e.main.poignet += Vector3(0.0012, 0.0052, 0.0) * tremble
		e.main.dos = (e.main.dos + Vector3(0.05, 0.0, 0.0) * tremble).normalized()
	return e


static func courbe(avant: Vector3, a: Vector3, b: Vector3, apres: Vector3, f: float, ka: float, kb: float) -> Vector3:
	var va := (b - avant) * ka
	var vb := (apres - a) * kb
	var f2 := f * f
	var f3 := f2 * f
	return a * (2.0 * f3 - 3.0 * f2 + 1.0) + va * (f3 - 2.0 * f2 + f) + b * (3.0 * f2 - 2.0 * f3) + vb * (f3 - f2)
