class_name Enclos
extends RefCounted
## Un enclos : toute la place entourée de clôtures, de murs, d'eau profonde ou de falaises. On le trouve en « versant de l'eau » :
## on part d'une bête et on s'étend de case en case, sans traverser une clôture. Si ça s'étend trop loin, ce n'est pas fermé.

const PAS := 0.5                        # une case fait 50 cm
const MAXI := 7200                      # 1800 m² au plus

var cases := {}                         # Vector2i → true
var mangeoires: Array[Piece] = []
var abreuvoirs: Array[Piece] = []
var nids: Array[Piece] = []
var betes: Array[Animal] = []
var serre := false                      # trop de bêtes pour la place
var _liste: Array = []


func aire() -> float:
	return cases.size() * PAS * PAS


static func case_de(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / PAS), floori(p.z / PAS))


func contient(p: Vector3) -> bool:
	return cases.has(case_de(p))


## Un endroit au hasard dedans, pas collé à la clôture.
func au_hasard() -> Vector3:
	if _liste.is_empty():
		_liste = cases.keys()
	for i in 12:
		var c: Vector2i = _liste.pick_random()
		if cases.has(c + Vector2i(2, 0)) and cases.has(c + Vector2i(-2, 0)) and cases.has(c + Vector2i(0, 2)) and cases.has(c + Vector2i(0, -2)) or i == 11:
			return Vector3((c.x + 0.5) * PAS, 0, (c.y + 0.5) * PAS)
	return Vector3.INF


## Place qu'il faudrait pour toutes ces bêtes.
func besoin() -> float:
	var n := 0.0
	for a in betes:
		n += a.fiche().place * (0.5 if a.petit() else 1.0)
	return n


## La recherche, un peu à chaque image : elle ne fait jamais saccader le jeu.
class Recherche:
	var murs := {}
	var vus := {}
	var file: Array[Vector2i] = []
	var fini := false
	var ferme := true
	var i := 0

	func _init(depart: Vector3, batiments: Batiments) -> void:
		for p in batiments.libres:
			if p.quoi in Pieces.CLOTURES and p.global_position.distance_squared_to(depart) < 8100.0:
				trait_(p.global_transform, -1.5, 1.5)
		for g in batiments.groupes:
			for cle: Array in g.cases:
				if cle[3] != 0 or cle[0] != "mur":
					continue
				var p: Piece = g.cases[cle]
				if p.global_position.distance_squared_to(depart) > 8100.0:
					continue
				if p.quoi.begins_with("mur_porte") and not g.cases.has(["porte"] + cle.slice(1)):       # une entrée sans porte : on passe
					trait_(p.global_transform, -1.5, -0.62)
					trait_(p.global_transform, 0.62, 1.5)
				else:
					trait_(p.global_transform, -1.5, 1.5)
		var c := Enclos.case_de(depart)
		if murs.has(c):                     # elle est juste contre la clôture : on part de la case d'à côté
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
				if not murs.has(c + d):
					c += d
					break
		vus[c] = true
		file.append(c)
		if murs.is_empty():
			fini = true
			ferme = false

	func trait_(t: Transform3D, a: float, b: float) -> void:
		var n := ceili((b - a) / 0.18)
		for k in n + 1:
			murs[Enclos.case_de(t * Vector3(lerpf(a, b, float(k) / n), 0, 0))] = true

	func avance(combien: int) -> void:
		while combien > 0 and not fini:
			if i >= file.size():
				fini = true
				return
			var c := file[i]
			i += 1
			combien -= 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var v := c + d
				if vus.has(v) or murs.has(v):
					continue
				if not Carte.hauteurs.is_empty():
					var x := (v.x + 0.5) * PAS
					var z := (v.y + 0.5) * PAS
					var h := Carte.hauteur(x, z)
					if Carte.eau(x, z) > h + 0.7 or absf(h - Carte.hauteur((c.x + 0.5) * PAS, (c.y + 0.5) * PAS)) > 0.62:
						continue
				vus[v] = true
				file.append(v)
			if vus.size() > MAXI:
				fini = true
				ferme = false
