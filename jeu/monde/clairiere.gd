class_name Clairiere
extends Node3D
## Terrain d'essai : les 8 arbres et les 8 rochers, pour les voir de près et décider quoi changer.
## Ce n'est PAS la map du jeu : elle viendra plus tard et remplacera ce fichier.

# espèce, x, z, rotation, taille.   Le joueur arrive en (0, 0) et regarde vers -z.
const DEVANT := [
	["moussu", -3.6, -5.6, 25, 1.0],
	["fleuri", 3.2, -5.0, -15, 1.0],
	["galets", 0.2, -4.4, 60, 1.0],
	["cerisier", -6.4, -8.6, 40, 1.0],
	["pommier", 6.6, -8.4, 10, 1.0],
	["arche", 1.6, -14.5, -12, 1.15],
	["dalles", 9.0, -11.0, -30, 1.0],
	["bloc", -8.4, -12.5, 20, 1.0],
	["dressee", -2.6, -16.0, 30, 1.0],
	["chene", 7.4, -19.0, 70, 1.0],
	["bouleau", -11.5, -17.5, 0, 1.0],
	["saule", 14.5, -17.0, 30, 1.0],
	["dore", -4.8, -23.0, 0, 1.0],
	["erable", -15.5, -25.0, 90, 1.0],
	["vieux", 3.0, -29.0, 200, 1.0],
	["piton", -19.0, -13.5, 40, 1.25],
	["piton", 17.5, -27.0, -60, 1.2],
]

const RAYON := 62.0                     # au-delà, plus d'arbres
const NOMBRE_ARBRES := 34
const NOMBRE_ROCHERS := 16


func _ready() -> void:
	var places: Array[Vector3] = []
	for d in DEVANT:
		var p := Vector3(d[1], 0, d[2])
		places.append(p)
		Decor.pose(self, d[0], p, d[3], d[4])
	seme(places)


## Remplit les alentours au hasard, toujours pareil d'une partie à l'autre.
func seme(places: Array[Vector3]) -> void:
	var h := RandomNumberGenerator.new()
	h.seed = 7
	var restants := {"arbres": NOMBRE_ARBRES, "rochers": NOMBRE_ROCHERS}

	for essai in 3000:
		var quoi := "arbres" if restants.arbres > 0 else "rochers"
		if restants[quoi] <= 0:
			break

		var angle := h.randf() * TAU
		var loin := lerpf(7.0, RAYON, sqrt(h.randf()))
		var p := Vector3(cos(angle), 0, sin(angle)) * loin
		var ecart := 6.2 if quoi == "arbres" else 4.4
		if devant_le_joueur(p) or trop_pres(p, places, ecart):
			continue

		var especes: Array = Decor.ARBRES if quoi == "arbres" else Decor.ROCHERS.filter(func(r): return r != "arche")
		var espece: String = especes[(restants[quoi] - 1) % especes.size()]
		Decor.pose(self, espece, p, h.randf() * 360.0, h.randf_range(0.82, 1.15))
		places.append(p)
		restants[quoi] -= 1


func trop_pres(p: Vector3, places: Array[Vector3], ecart: float) -> bool:
	for q in places:
		if p.distance_to(q) < ecart:
			return true
	return false


# On garde la vue dégagée à l'arrivée.
func devant_le_joueur(p: Vector3) -> bool:
	return p.z < 1.0 and p.z > -30.0 and absf(p.x) < 6.0 - p.z * 0.55
