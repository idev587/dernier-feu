class_name Recettes
## Ce qu'on peut fabriquer, avec quoi, et où.
##
## ou : "main" (partout), "feu", "marmite", "four", "compost", "mortier", "etabli", "rouet", "sechoir" ou "forge". combien : ce qu'on obtient d'un coup (1 si rien).
## "baies" dans un coût : n'importe quelles baies. Ce qui se débloque, et quand : voir schemas.gd.

const LISTE := [
	{"quoi": "pioche", "cout": {"planche": 3, "pierre": 3, "fibre": 6}, "ou": "main", "duree": 1.5},
	{"quoi": "hache", "cout": {"planche": 3, "silex": 2, "fibre": 6}, "ou": "main", "duree": 1.5},
	{"quoi": "faucille", "cout": {"planche": 3, "silex": 3, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "flambeau", "cout": {"planche": 1, "fibre": 6}, "ou": "main", "duree": 1.5},
	{"quoi": "seau", "cout": {"planche": 10, "fibre": 6}, "ou": "main", "duree": 2.5},
	{"quoi": "longue_vue", "cout": {"planche": 6, "cristal": 1, "fibre": 6}, "ou": "main", "duree": 3.0},

	{"quoi": "corde", "cout": {"fibre": 12}, "ou": "main", "duree": 1.5},
	{"quoi": "pelle", "cout": {"planche": 4, "pierre": 5, "fibre": 8}, "ou": "main", "duree": 2.0},
	{"quoi": "gourde", "cout": {"planche": 5, "corde": 1, "resine": 1}, "ou": "main", "duree": 2.5},
	{"quoi": "salade_fruits", "cout": {"pomme": 2, "banane": 2, "melon": 1}, "combien": 2, "ou": "main", "duree": 3.0},

	{"quoi": "foin", "cout": {"fibre": 8, "ble": 1}, "combien": 2, "ou": "main", "duree": 1.0},
	{"quoi": "grain", "cout": {"ble": 1, "graine_ble": 1}, "combien": 3, "ou": "main", "duree": 1.0},
	{"quoi": "caisse_vide", "cout": {"planche": 16, "corde": 2}, "ou": "main", "duree": 3.0},

	{"quoi": "tissu", "cout": {"fibre": 20}, "ou": "rouet", "duree": 2.5},
	{"quoi": "chapeau", "cout": {"tissu": 3, "corde": 1}, "ou": "rouet", "duree": 4.0},
	{"quoi": "gants", "cout": {"tissu": 4, "corde": 1}, "ou": "rouet", "duree": 4.0},
	{"quoi": "sac_dos", "cout": {"tissu": 6, "corde": 3}, "ou": "rouet", "duree": 5.0},
	{"quoi": "bottes", "cout": {"tissu": 4, "resine": 3, "corde": 2}, "ou": "rouet", "duree": 5.0},
	{"quoi": "tenue", "cout": {"tissu": 10, "corde": 2}, "ou": "rouet", "duree": 6.0},
	{"quoi": "palmes", "cout": {"tissu": 3, "resine": 5, "planche": 3}, "ou": "rouet", "duree": 5.0},
	{"quoi": "masque", "cout": {"verre": 2, "resine": 4, "tissu": 1, "lingot": 1}, "ou": "rouet", "duree": 5.0},
	{"quoi": "gants_renforces", "cout": {"tissu": 6, "acier": 2, "resine": 3}, "ou": "rouet", "duree": 7.0},
	{"quoi": "tenue_renforcee", "cout": {"tissu": 14, "acier": 5, "corde": 4}, "ou": "rouet", "duree": 9.0},
	{"quoi": "grand_sac", "cout": {"tissu": 16, "corde": 8, "acier": 2, "resine": 4}, "ou": "rouet", "duree": 9.0},

	{"quoi": "clou", "cout": {"lingot": 1}, "combien": 10, "ou": "forge", "duree": 2.0},
	{"quoi": "acier", "cout": {"lingot": 2, "charbon": 3}, "ou": "forge", "duree": 4.0},
	{"quoi": "machette", "cout": {"lingot": 3, "planche": 3, "corde": 1}, "ou": "forge", "duree": 5.0},
	{"quoi": "lampe", "cout": {"lingot": 2, "verre": 2, "corde": 1}, "ou": "forge", "duree": 5.0},
	{"quoi": "hache_acier", "cout": {"acier": 5, "planche": 5, "corde": 2}, "ou": "forge", "duree": 7.0},
	{"quoi": "pioche_acier", "cout": {"acier": 6, "planche": 5, "corde": 2}, "ou": "forge", "duree": 7.0},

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

	{"quoi": "farine", "cout": {"ble": 2}, "combien": 2, "ou": "mortier", "duree": 2.0},
	{"quoi": "jus_baies", "cout": {"baies": 12}, "ou": "mortier", "duree": 2.5},
	{"quoi": "jus_melon", "cout": {"melon": 1}, "ou": "mortier", "duree": 2.5},
	{"quoi": "feu_artifice", "cout": {"poudre_feu": 3, "charbon": 2, "fibre": 6}, "combien": 2, "ou": "mortier", "duree": 3.0},
	{"quoi": "fusee_detresse", "cout": {"poudre_noire": 4, "tissu": 1, "cristal": 1}, "ou": "mortier", "duree": 5.0},
	{"quoi": "potion_force", "cout": {"baie_rouge": 8, "oignon": 2, "resine": 1}, "ou": "mortier", "duree": 4.0},
	{"quoi": "potion_plume", "cout": {"baie_bleue": 8, "coco": 1, "fibre": 10}, "ou": "mortier", "duree": 4.0},
	{"quoi": "potion_chat", "cout": {"carotte": 5, "baie_noire": 3, "cristal": 1}, "ou": "mortier", "duree": 4.0},

	{"quoi": "pain", "cout": {"ble": 3}, "ou": "feu", "duree": 6.0},
	{"quoi": "mais_grille", "cout": {"mais": 1}, "ou": "feu", "duree": 4.0},
	{"quoi": "patate_cuite", "cout": {"patate": 1}, "ou": "feu", "duree": 5.0},
	{"quoi": "pomme_cuite", "cout": {"pomme": 1}, "ou": "feu", "duree": 3.0},
	{"quoi": "soupe", "cout": {"carotte": 2, "patate": 1, "mais": 1}, "ou": "feu", "duree": 8.0},

	{"quoi": "compote", "cout": {"baies": 14}, "ou": "marmite", "duree": 7.0},
	{"quoi": "tisane", "cout": {"baie_violette": 8, "fibre": 4}, "ou": "marmite", "duree": 5.0},
	{"quoi": "bouillie", "cout": {"ble": 4, "banane": 2}, "ou": "marmite", "duree": 8.0},
	{"quoi": "ragout", "cout": {"carotte": 3, "patate": 3, "mais": 2}, "ou": "marmite", "duree": 10.0},
	{"quoi": "tarte", "cout": {"ble": 5, "baies": 10}, "ou": "marmite", "duree": 10.0},

	{"quoi": "soupe_oignon", "cout": {"oignon": 3, "pain": 1, "champignon": 1}, "ou": "marmite", "duree": 9.0},
	{"quoi": "confiture", "cout": {"baies": 20, "pomme": 1}, "combien": 2, "ou": "marmite", "duree": 8.0},

	{"quoi": "fruits_secs", "cout": {"baies": 8}, "combien": 5, "ou": "sechoir", "duree": 6.0},
	{"quoi": "banane_seche", "cout": {"banane": 3}, "combien": 4, "ou": "sechoir", "duree": 6.0},
	{"quoi": "champignon_sec", "cout": {"champignon": 3}, "combien": 3, "ou": "sechoir", "duree": 6.0},

	{"quoi": "lingot", "cout": {"minerai": 2}, "ou": "four", "duree": 4.0},
	{"quoi": "brique", "cout": {"argile": 2}, "combien": 2, "ou": "four", "duree": 2.5},
	{"quoi": "verre", "cout": {"sable": 3}, "ou": "four", "duree": 3.0},
	{"quoi": "biscuit", "cout": {"farine": 2, "baies": 4}, "combien": 3, "ou": "four", "duree": 5.0},
	{"quoi": "brioche", "cout": {"farine": 4, "pomme": 1}, "ou": "four", "duree": 7.0},
	{"quoi": "croissant", "cout": {"farine": 3, "coco": 1}, "combien": 3, "ou": "four", "duree": 7.0},
	{"quoi": "muffin", "cout": {"farine": 3, "baies": 8}, "combien": 2, "ou": "four", "duree": 7.0},
	{"quoi": "couronne", "cout": {"farine": 6, "pomme": 4}, "ou": "four", "duree": 9.0},
	{"quoi": "gateau", "cout": {"farine": 8, "carotte": 5, "coco": 1, "baies": 6}, "ou": "four", "duree": 12.0},
	{"quoi": "gratin", "cout": {"patate": 4, "oignon": 2, "farine": 1}, "ou": "four", "duree": 9.0},
	{"quoi": "charbon", "cout": {"planche": 2}, "ou": "feu", "duree": 3.0},

	{"quoi": "compost", "cout": {"fibre": 6, "baies": 4}, "ou": "compost", "duree": 5.0},

	# la ferme
	{"quoi": "appat", "cout": {"narcotique": 1, "ble": 2, "baies": 3}, "ou": "mortier", "duree": 2.5},
	{"quoi": "cloche", "cout": {"lingot": 2, "corde": 1}, "ou": "etabli", "duree": 4.0},
	{"quoi": "oeuf_plat", "cout": {"oeuf": 1}, "ou": "feu", "duree": 2.0},
	{"quoi": "steak", "cout": {"viande": 1}, "ou": "feu", "duree": 3.0},
	{"quoi": "poulet_roti", "cout": {"volaille": 1}, "ou": "feu", "duree": 4.0},
	{"quoi": "beurre", "cout": {"lait": 2}, "ou": "mortier", "duree": 2.5},
	{"quoi": "fromage", "cout": {"lait": 3}, "ou": "sechoir", "duree": 6.0},
	{"quoi": "omelette", "cout": {"oeuf": 3, "oignon": 1, "beurre": 1}, "ou": "feu", "duree": 4.0},
	{"quoi": "crepes", "cout": {"oeuf": 2, "lait": 1, "farine": 2, "beurre": 1}, "combien": 2, "ou": "feu", "duree": 4.0},
	{"quoi": "flan", "cout": {"oeuf": 2, "lait": 2, "baies": 3}, "ou": "four", "duree": 5.0},
	{"quoi": "boeuf_carottes", "cout": {"viande": 2, "carotte": 3, "oignon": 1}, "ou": "marmite", "duree": 7.0},
	{"quoi": "veste_cuir", "cout": {"cuir": 8, "corde": 3, "tissu": 2}, "ou": "rouet", "duree": 6.0},
	{"quoi": "chapeau_plume", "cout": {"tissu": 3, "plume": 6, "cuir": 1}, "ou": "rouet", "duree": 4.0},
]
const REMEDES := ["potion_force", "potion_plume", "potion_chat", "baume", "narcotique", "stimulant", "potion_souffle", "elixir", "potion_oubli"]


const BRUITS := {"mortier": "pilon", "feu": "fabrique_cuisine", "marmite": "fabrique_cuisine", "compost": "cueille", "sechoir": "fabrique_tissu", "rouet": "fabrique_tissu", "forge": "fabrique_metal"}

# Les ateliers : comment on dit « là-bas », et ce qui est écrit sur le bouton. Certains meubles servent d'atelier (le brasero cuit comme un feu).
const ATELIERS := {"feu": ["au feu", "Cuire"], "marmite": ["à la marmite", "Cuisiner"], "four": ["au four", "Cuire"], "mortier": ["au mortier", "Écraser"], "etabli": ["à l'établi", "Fabriquer"], "forge": ["à la forge", "Forger"],
	"rouet": ["au rouet", "Tisser"], "sechoir": ["au séchoir", "Sécher"], "compost": ["au compost", "Mélanger"], "main": ["à la main", "Fabriquer"]}
const OFFRE := {"brasero": "feu"}
const A_FEU := ["feu", "marmite", "four", "forge"]           # il faut que ça brûle

# Les rayons de la page « Fabriquer ».
const RAYONS := [["À la main", ""], ["Outils", "outils"], ["Matières", "materiaux"], ["Habits", "habits"], ["Cuisine", "cuisine"], ["Remèdes", "remedes"]]


## Quel atelier est-ce ? (« feu » pour un feu de camp ou un brasero, "" si ce n'en est pas un)
static func atelier(piece: String) -> String:
	return OFFRE.get(piece, piece if ATELIERS.has(piece) else "")


static func rayon(quoi: String) -> String:
	if quoi in REMEDES:
		return "remedes"
	match Objets.genre(quoi):
		Objets.Genre.NOURRITURE: return "cuisine"
		Objets.Genre.OUTIL, Objets.Genre.FETE: return "outils"
		Objets.Genre.HABIT: return "habits"
	return "materiaux"


## Ce qu'on entend en le fabriquant : le travail de la matière.
static func bruit(r: Dictionary) -> String:
	if r.ou == "four":
		return "fabrique_cuisine" if Objets.genre(r.quoi) == Objets.Genre.NOURRITURE else "fabrique_pierre"
	if BRUITS.has(r.ou):
		return BRUITS[r.ou]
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
