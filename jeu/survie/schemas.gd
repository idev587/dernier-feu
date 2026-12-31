class_name Schemas
## Les schémas : ce qu'on apprend à fabriquer, comme dans ARK. Chaque niveau donne des points de schéma, à dépenser comme on veut.
##
## Pour en ajouter un : une ligne ici. donne : les objets et les pièces qu'il débloque. besoin : le schéma à connaître avant.

const LISTE := [
	{"cle": "pioche", "nom": "Pioche en pierre", "niveau": 1, "points": 0, "donne": ["pioche"]},
	{"cle": "flambeau", "nom": "Torche à la main", "niveau": 1, "points": 0, "donne": ["flambeau"]},

	{"cle": "hache", "nom": "Hache en pierre", "niveau": 2, "points": 3, "donne": ["hache"]},
	{"cle": "feu", "nom": "Feu de camp", "niveau": 2, "points": 3, "donne": ["feu", "pain", "mais_grille", "patate_cuite", "soupe", "charbon"]},
	{"cle": "fondation", "nom": "Fondation en bois", "niveau": 3, "points": 4, "donne": ["fondation", "perron"]},
	{"cle": "murs", "nom": "Murs et porte", "niveau": 3, "points": 4, "besoin": "fondation", "donne": ["mur", "mur_porte", "mur_fenetre", "porte"]},
	{"cle": "faucille", "nom": "Faucille", "niveau": 4, "points": 4, "donne": ["faucille"]},
	{"cle": "toit", "nom": "Toit en bois", "niveau": 4, "points": 4, "besoin": "murs", "donne": ["toit", "pignon"]},
	{"cle": "coffre", "nom": "Coffre", "niveau": 4, "points": 4, "donne": ["coffre"]},
	{"cle": "seau", "nom": "Seau", "niveau": 5, "points": 4, "donne": ["seau"]},
	{"cle": "parcelle", "nom": "Culture et clôture", "niveau": 5, "points": 5, "donne": ["parcelle", "barriere"]},
	{"cle": "lit", "nom": "Lit de paille", "niveau": 6, "points": 5, "donne": ["lit"]},
	{"cle": "mortier", "nom": "Mortier et pilon", "niveau": 6, "points": 6, "donne": ["mortier"]},
	{"cle": "longue_vue", "nom": "Longue-vue", "niveau": 7, "points": 4, "donne": ["longue_vue"]},
	{"cle": "baume", "nom": "Baume de soin", "niveau": 7, "points": 5, "besoin": "mortier", "donne": ["baume"]},
	{"cle": "torche", "nom": "Torche à poser", "niveau": 7, "points": 3, "donne": ["torche"]},
	{"cle": "etage", "nom": "Étage et escalier", "niveau": 8, "points": 6, "besoin": "toit", "donne": ["plancher", "escalier"]},
	{"cle": "meubles", "nom": "Table et chaise", "niveau": 8, "points": 4, "donne": ["table", "chaise"]},
	{"cle": "narcotique", "nom": "Narcotique", "niveau": 8, "points": 6, "besoin": "mortier", "donne": ["narcotique"]},
	{"cle": "poudre_feu", "nom": "Poudre à feu", "niveau": 9, "points": 4, "besoin": "mortier", "donne": ["poudre_feu"]},
	{"cle": "stimulant", "nom": "Stimulant", "niveau": 9, "points": 6, "besoin": "poudre_feu", "donne": ["stimulant"]},
	{"cle": "compost", "nom": "Bac à compost", "niveau": 9, "points": 4, "besoin": "parcelle", "donne": ["compost"]},
	{"cle": "four", "nom": "Four", "niveau": 10, "points": 8, "besoin": "feu", "donne": ["four", "lingot"]},
	{"cle": "tonneau", "nom": "Tonneau", "niveau": 10, "points": 6, "besoin": "seau", "donne": ["tonneau"]},
	{"cle": "epouvantail", "nom": "Épouvantail", "niveau": 11, "points": 4, "besoin": "parcelle", "donne": ["epouvantail"]},
	{"cle": "etagere", "nom": "Étagère", "niveau": 11, "points": 5, "besoin": "coffre", "donne": ["etagere"]},
	{"cle": "etabli", "nom": "Établi", "niveau": 12, "points": 10, "besoin": "four", "donne": ["etabli"]},
	{"cle": "marmite", "nom": "Marmite", "niveau": 13, "points": 8, "besoin": "four", "donne": ["marmite", "compote", "tisane", "bouillie", "ragout", "tarte"]},
	{"cle": "pierre", "nom": "Maison en pierre", "niveau": 14, "points": 10, "besoin": "murs", "donne": ["fondation_pierre", "mur_pierre", "mur_porte_pierre", "mur_fenetre_pierre"]},
	{"cle": "hache_fer", "nom": "Hache en fer", "niveau": 15, "points": 10, "besoin": "etabli", "donne": ["hache_fer"]},
	{"cle": "pioche_fer", "nom": "Pioche en fer", "niveau": 15, "points": 10, "besoin": "etabli", "donne": ["pioche_fer"]},
	{"cle": "ardoise", "nom": "Toit en ardoise", "niveau": 16, "points": 8, "besoin": "pierre", "donne": ["toit_ardoise", "pignon_pierre"]},
	{"cle": "ciment", "nom": "Ciment", "niveau": 16, "points": 6, "besoin": "mortier", "donne": ["ciment"]},
	{"cle": "arrosoir", "nom": "Arrosoir", "niveau": 17, "points": 8, "besoin": "etabli", "donne": ["arrosoir"]},
	{"cle": "souffle", "nom": "Potion de souffle", "niveau": 18, "points": 8, "besoin": "mortier", "donne": ["potion_souffle"]},
	{"cle": "lanterne", "nom": "Lanterne", "niveau": 18, "points": 8, "besoin": "etabli", "donne": ["lanterne"]},
	{"cle": "puits", "nom": "Puits", "niveau": 19, "points": 10, "besoin": "ciment", "donne": ["puits"]},
	{"cle": "poudre_noire", "nom": "Poudre noire", "niveau": 20, "points": 10, "besoin": "poudre_feu", "donne": ["poudre_noire"]},
	{"cle": "baril", "nom": "Baril de poudre", "niveau": 22, "points": 14, "besoin": "poudre_noire", "donne": ["baril"]},
	{"cle": "oubli", "nom": "Potion d'oubli", "niveau": 24, "points": 10, "besoin": "narcotique", "donne": ["potion_oubli"]},
	{"cle": "elixir", "nom": "Élixir du bûcheron", "niveau": 26, "points": 12, "besoin": "baume", "donne": ["elixir"]},
	{"cle": "etoile", "nom": "Outils d'étoile", "niveau": 30, "points": 24, "besoin": "hache_fer", "donne": ["hache_etoile", "pioche_etoile"]},
	{"cle": "lampe_etoile", "nom": "Lampe d'étoile", "niveau": 34, "points": 16, "besoin": "lanterne", "donne": ["lampe_etoile"]},
]

static var _de := {}                    # objet ou pièce → la clé de son schéma


## Le schéma qui donne cet objet ("" : pas besoin de schéma).
static func pour(quoi: String) -> String:
	if _de.is_empty():
		for s: Dictionary in LISTE:
			for q: String in s.donne:
				_de[q] = s.cle
	return _de.get(quoi, "")


static func fiche(cle: String) -> Dictionary:
	for s: Dictionary in LISTE:
		if s.cle == cle:
			return s
	return {}


## L'image d'un schéma : celle de la première chose qu'il donne.
static func image(cle: String) -> Texture2D:
	var q: String = fiche(cle).donne[0]
	return Pieces.image(q) if Pieces.FICHES.has(q) else Objets.image(q)


## Les points de schéma qu'on gagne en arrivant à ce niveau.
static func points_du_niveau(n: int) -> int:
	return 8 if n < 10 else 12 if n < 20 else 16 if n < 30 else 20
