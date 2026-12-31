class_name Recettes
## Ce qu'on peut fabriquer, avec quoi, et où.
##
## ou : "main" (partout), "feu" (devant un feu de camp), "marmite", "four" ou "compost". niveau : à partir de quand.
## "baies" dans un coût : n'importe quelles baies.

const LISTE := [
	{"quoi": "pioche", "cout": {"planche": 4, "pierre": 3, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "hache", "cout": {"planche": 4, "pierre": 2, "silex": 2, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "faucille", "cout": {"planche": 3, "silex": 3, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "flambeau", "cout": {"planche": 1, "fibre": 6}, "ou": "main", "duree": 1.5},
	{"quoi": "seau", "cout": {"planche": 10, "fibre": 6}, "ou": "main", "duree": 2.5},
	{"quoi": "hache_fer", "cout": {"planche": 4, "lingot": 3, "fibre": 6}, "ou": "main", "duree": 4.0, "niveau": 8},
	{"quoi": "pioche_fer", "cout": {"planche": 4, "lingot": 4, "fibre": 6}, "ou": "main", "duree": 4.0, "niveau": 8},
	{"quoi": "arrosoir", "cout": {"lingot": 4}, "ou": "main", "duree": 4.0, "niveau": 10},

	{"quoi": "pain", "cout": {"ble": 3}, "ou": "feu", "duree": 6.0},
	{"quoi": "mais_grille", "cout": {"mais": 1}, "ou": "feu", "duree": 4.0},
	{"quoi": "patate_cuite", "cout": {"patate": 1}, "ou": "feu", "duree": 5.0},
	{"quoi": "soupe", "cout": {"carotte": 2, "patate": 1, "mais": 1}, "ou": "feu", "duree": 8.0},

	{"quoi": "compote", "cout": {"baies": 14}, "ou": "marmite", "duree": 7.0},
	{"quoi": "tisane", "cout": {"baie_violette": 8, "fibre": 4}, "ou": "marmite", "duree": 5.0},
	{"quoi": "bouillie", "cout": {"ble": 4, "banane": 2}, "ou": "marmite", "duree": 8.0},
	{"quoi": "ragout", "cout": {"carotte": 3, "patate": 3, "mais": 2}, "ou": "marmite", "duree": 10.0},
	{"quoi": "tarte", "cout": {"ble": 5, "baies": 10}, "ou": "marmite", "duree": 10.0, "niveau": 11},

	{"quoi": "lingot", "cout": {"minerai": 2}, "ou": "four", "duree": 5.0},

	{"quoi": "compost", "cout": {"fibre": 6, "baies": 4}, "ou": "compost", "duree": 5.0},
]


static func de(ou: String) -> Array:
	return LISTE.filter(func(r: Dictionary) -> bool: return r.ou == ou)
