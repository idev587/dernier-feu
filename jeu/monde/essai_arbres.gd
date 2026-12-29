class_name EssaiArbres
extends Node3D
## Terrain d'essai de la version 6 : un pré et des arbres à abattre, rien d'autre.
## La belle clairière avec les rochers est gardée en réserve dans clairiere.gd, pour les futurs biomes.

# espèce, x, z, rotation.   Le joueur arrive en (0, 0) et regarde vers -z.
const ARBRES := [
	["chene", 0.0, -4.6, 0],
	["cerisier", -7.0, -6.6, 40],
	["erable", 7.2, -6.8, 90],
	["bouleau", -3.4, -13.0, 0],
	["dore", 4.6, -13.6, 0],
	["saule", -12.6, -13.4, 30],
	["pommier", 12.4, -11.4, 10],
	["vieux", 0.8, -21.0, 200],
	["erable", -8.6, 3.4, 200],
	["pommier", -3.2, 9.0, 120],
	["dore", 9.6, 2.2, 140],
	["cerisier", 5.4, 9.6, 250],
	["bouleau", -12.0, 11.6, 70],
	["chene", 13.4, 10.4, 160],
	["saule", 1.2, 18.0, 300],
	["vieux", -18.6, -2.4, 60],
]


func _ready() -> void:
	for a in ARBRES:
		Decor.pose(self, a[0], Vector3(a[1], 0, a[2]), a[3])
