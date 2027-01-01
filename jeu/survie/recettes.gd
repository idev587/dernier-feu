class_name Recettes
## Ce qu'on peut fabriquer, avec quoi, et où.
##
## ou : "main" (partout), "feu", "marmite", "four", "compost", "mortier" ou "etabli". combien : ce qu'on obtient d'un coup (1 si rien).
## "baies" dans un coût : n'importe quelles baies. Ce qui se débloque, et quand : voir schemas.gd.

const LISTE := [
	{"quoi": "pioche", "cout": {"planche": 3, "pierre": 3, "fibre": 6}, "ou": "main", "duree": 1.5},
	{"quoi": "hache", "cout": {"planche": 3, "silex": 2, "fibre": 6}, "ou": "main", "duree": 1.5},
	{"quoi": "faucille", "cout": {"planche": 3, "silex": 3, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "flambeau", "cout": {"planche": 1, "fibre": 6}, "ou": "main", "duree": 1.5},
	{"quoi": "seau", "cout": {"planche": 10, "fibre": 6}, "ou": "main", "duree": 2.5},
	{"quoi": "longue_vue", "cout": {"planche": 6, "cristal": 1, "fibre": 6}, "ou": "main", "duree": 3.0},

	{"quoi": "hache_fer", "cout": {"planche": 4, "lingot": 4, "fibre": 6}, "ou": "etabli", "duree": 4.0},
	{"quoi": "pioche_fer", "cout": {"planche": 4, "lingot": 5, "fibre": 6}, "ou": "etabli", "duree": 4.0},
	{"quoi": "arrosoir", "cout": {"lingot": 4}, "ou": "etabli", "duree": 4.0},
	{"quoi": "hache_etoile", "cout": {"etoile": 10, "lingot": 6, "planche": 6, "resine": 5}, "ou": "etabli", "duree": 8.0},
	{"quoi": "pioche_etoile", "cout": {"etoile": 12, "lingot": 6, "planche": 6, "resine": 5}, "ou": "etabli", "duree": 8.0},

	{"quoi": "baume", "cout": {"baie_violette": 4, "fibre": 10, "resine": 1}, "ou": "mortier", "duree": 3.0},
	{"quoi": "narcotique", "cout": {"baie_noire": 5, "champignon": 1}, "ou": "mortier", "duree": 2.5},
	{"quoi": "poudre_feu", "cout": {"silex": 2, "pierre": 1}, "combien": 2, "ou": "mortier", "duree": 1.5},
	{"quoi": "stimulant", "cout": {"baie_blanche": 5, "poudre_feu": 2}, "ou": "mortier", "duree": 2.5},
	{"quoi": "ciment", "cout": {"coquille": 4, "pierre": 8}, "combien": 2, "ou": "mortier", "duree": 2.0},
	{"quoi": "potion_souffle", "cout": {"baie_bleue": 8, "coquille": 2, "resine": 1}, "ou": "mortier", "duree": 4.0},
	{"quoi": "poudre_noire", "cout": {"poudre_feu": 2, "charbon": 2}, "combien": 2, "ou": "mortier", "duree": 2.0},
	{"quoi": "elixir", "cout": {"baie_rouge": 10, "resine": 3, "cristal": 1}, "ou": "mortier", "duree": 5.0},
	{"quoi": "potion_oubli", "cout": {"narcotique": 2, "stimulant": 2, "perle": 2}, "ou": "mortier", "duree": 8.0},

	{"quoi": "pain", "cout": {"ble": 3}, "ou": "feu", "duree": 6.0},
	{"quoi": "mais_grille", "cout": {"mais": 1}, "ou": "feu", "duree": 4.0},
	{"quoi": "patate_cuite", "cout": {"patate": 1}, "ou": "feu", "duree": 5.0},
	{"quoi": "soupe", "cout": {"carotte": 2, "patate": 1, "mais": 1}, "ou": "feu", "duree": 8.0},

	{"quoi": "compote", "cout": {"baies": 14}, "ou": "marmite", "duree": 7.0},
	{"quoi": "tisane", "cout": {"baie_violette": 8, "fibre": 4}, "ou": "marmite", "duree": 5.0},
	{"quoi": "bouillie", "cout": {"ble": 4, "banane": 2}, "ou": "marmite", "duree": 8.0},
	{"quoi": "ragout", "cout": {"carotte": 3, "patate": 3, "mais": 2}, "ou": "marmite", "duree": 10.0},
	{"quoi": "tarte", "cout": {"ble": 5, "baies": 10}, "ou": "marmite", "duree": 10.0},

	{"quoi": "lingot", "cout": {"minerai": 2}, "ou": "four", "duree": 4.0},
	{"quoi": "charbon", "cout": {"planche": 2}, "ou": "feu", "duree": 3.0},

	{"quoi": "compost", "cout": {"fibre": 6, "baies": 4}, "ou": "compost", "duree": 5.0},
]
const REMEDES := ["baume", "narcotique", "stimulant", "potion_souffle", "elixir", "potion_oubli"]


## Ce qu'on entend en le fabriquant : le travail de la matière.
static func bruit(r: Dictionary) -> String:
	if r.ou in ["mortier", "feu", "marmite", "four", "compost"]:
		return {"mortier": "pilon", "feu": "fabrique_cuisine", "marmite": "fabrique_cuisine", "four": "fabrique_metal", "compost": "cueille"}[r.ou]
	if r.cout.has("lingot"):
		return "fabrique_metal"
	var lourd: int = r.cout.get("planche", 0) + r.cout.get("pierre", 0) * 2 + r.cout.get("silex", 0)
	if r.cout.get("fibre", 0) > lourd * 2:
		return "fabrique_tissu"
	return "fabrique_pierre" if r.cout.get("pierre", 0) * 2 + r.cout.get("silex", 0) > r.cout.get("planche", 0) else "fabrique_bois"


static func de(ou: String) -> Array:
	return LISTE.filter(func(r: Dictionary) -> bool: return r.ou == ou)


static func pour(quoi: String) -> Dictionary:
	for r: Dictionary in LISTE:
		if r.quoi == quoi:
			return r
	return {}
