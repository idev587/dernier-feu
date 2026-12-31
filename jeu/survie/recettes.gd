class_name Recettes
## Ce qu'on peut fabriquer, avec quoi, et où.
##
## ou : "main" (partout), "feu" (devant un feu de camp) ou "compost" (devant un bac à compost).
## "baies" dans un coût : n'importe quelles baies.

const LISTE := [
	{"quoi": "pioche", "cout": {"planche": 4, "pierre": 3, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "hache", "cout": {"planche": 4, "pierre": 2, "silex": 2, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "faucille", "cout": {"planche": 3, "silex": 3, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "flambeau", "cout": {"planche": 1, "fibre": 6}, "ou": "main", "duree": 1.5},
	{"quoi": "seau", "cout": {"planche": 10, "fibre": 6}, "ou": "main", "duree": 2.5},

	{"quoi": "pain", "cout": {"ble": 3}, "ou": "feu", "duree": 6.0},
	{"quoi": "mais_grille", "cout": {"mais": 1}, "ou": "feu", "duree": 4.0},
	{"quoi": "patate_cuite", "cout": {"patate": 1}, "ou": "feu", "duree": 5.0},
	{"quoi": "soupe", "cout": {"carotte": 2, "patate": 1, "mais": 1}, "ou": "feu", "duree": 8.0},

	{"quoi": "compost", "cout": {"fibre": 6, "baies": 4}, "ou": "compost", "duree": 5.0},
]


static func de(ou: String) -> Array:
	return LISTE.filter(func(r: Dictionary) -> bool: return r.ou == ou)
