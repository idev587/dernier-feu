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


static func cle(t: float, poignet: Vector3, pointe: Vector3, dos: Vector3, plis: Array, epaule: Vector3, coude: float, torse: float, tendu: float) -> Cle:
	var main := Tenues.Attitude.new(poignet, pointe, dos, plis, -0.20)
	main.pouce = smoothstep(1.44, 1.56, plis[0])            # poing serré : le pouce se referme dessus
	return Cle.new(t, main, epaule, coude, torse, tendu)


## La pose au temps t : on passe par toutes les images clés, avec une courbe bien lisse.
static func etat(l: Array[Cle], t: float) -> Etat:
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
	e.poids = smoothstep(0.0, 0.065, t) * (1.0 - smoothstep(0.42, DUREE, t))

	# Le choc fait vibrer l'avant-bras un court instant.
	if t > CONTACT:
		var s := t - CONTACT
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
