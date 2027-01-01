class_name Schemas
## Les schémas : ce qu'on apprend à fabriquer, comme dans ARK. Chaque niveau donne des points de schéma, à dépenser comme on veut.
##
## Pour en ajouter un : une ligne ici. donne : les objets et les pièces qu'il débloque. besoin : le schéma à connaître avant.

const LISTE := [
	{"cle": "pioche", "nom": "Pioche en pierre", "niveau": 1, "points": 0, "donne": ["pioche"]},
	{"cle": "flambeau", "nom": "Torche à la main", "niveau": 1, "points": 0, "donne": ["flambeau"]},
	{"cle": "hache", "nom": "Hache en pierre", "niveau": 2, "points": 3, "donne": ["hache"]},
	{"cle": "feu", "nom": "Feu de camp", "niveau": 2, "points": 3, "donne": ["feu", "pain", "mais_grille", "patate_cuite", "pomme_cuite", "soupe", "charbon"]},
	{"cle": "corde", "nom": "Corde", "niveau": 2, "points": 2, "donne": ["corde"]},
	{"cle": "fondation", "nom": "Fondation en bois", "niveau": 3, "points": 4, "donne": ["fondation", "perron"]},
	{"cle": "murs", "nom": "Murs et porte", "niveau": 3, "points": 4, "besoin": "fondation", "donne": ["mur", "mur_porte", "mur_fenetre", "porte"]},
	{"cle": "pelle", "nom": "Pelle", "niveau": 3, "points": 3, "donne": ["pelle"]},
	{"cle": "faucille", "nom": "Faucille", "niveau": 4, "points": 4, "donne": ["faucille"]},
	{"cle": "toit", "nom": "Toit en bois", "niveau": 4, "points": 4, "besoin": "murs", "donne": ["toit", "pignon"]},
	{"cle": "coffre", "nom": "Coffre", "niveau": 4, "points": 4, "donne": ["coffre"]},
	{"cle": "sieges", "nom": "Tabouret et banc", "niveau": 4, "points": 3, "donne": ["tabouret", "banc"]},
	{"cle": "salade", "nom": "Salade de fruits", "niveau": 4, "points": 2, "donne": ["salade_fruits"]},
	{"cle": "seau", "nom": "Seau", "niveau": 5, "points": 4, "donne": ["seau"]},
	{"cle": "parcelle", "nom": "Culture et clôture", "niveau": 5, "points": 5, "donne": ["parcelle", "barriere"]},
	{"cle": "rouet", "nom": "Rouet et tissu", "niveau": 5, "points": 5, "besoin": "corde", "donne": ["rouet", "tissu", "chapeau"]},
	{"cle": "panier", "nom": "Panier et fût", "niveau": 5, "points": 4, "besoin": "corde", "donne": ["panier", "fut"]},

	{"cle": "elevage", "nom": "Mangeoire et nichoir", "niveau": 5, "points": 4, "donne": ["mangeoire", "nichoir", "foin", "grain"]},
	{"cle": "cuisine_ferme", "nom": "Œufs et viandes", "niveau": 5, "points": 3, "besoin": "feu", "donne": ["oeuf_plat", "steak", "poulet_roti"]},
	{"cle": "abreuvoir", "nom": "Abreuvoir", "niveau": 6, "points": 4, "besoin": "elevage", "donne": ["abreuvoir"]},
	{"cle": "lit", "nom": "Lit de paille", "niveau": 6, "points": 5, "donne": ["lit"]},
	{"cle": "mortier", "nom": "Mortier et pilon", "niveau": 6, "points": 6, "donne": ["mortier"]},
	{"cle": "gourde", "nom": "Gourde", "niveau": 6, "points": 4, "besoin": "corde", "donne": ["gourde"]},
	{"cle": "longue_vue", "nom": "Longue-vue", "niveau": 7, "points": 4, "donne": ["longue_vue"]},
	{"cle": "baume", "nom": "Baume de soin", "niveau": 7, "points": 5, "besoin": "mortier", "donne": ["baume"]},
	{"cle": "torche", "nom": "Torche à poser", "niveau": 7, "points": 3, "donne": ["torche"]},
	{"cle": "sac_dos", "nom": "Sac à dos", "niveau": 7, "points": 6, "besoin": "rouet", "donne": ["sac_dos"]},
	{"cle": "echelle", "nom": "Échelle", "niveau": 7, "points": 4, "besoin": "corde", "donne": ["echelle"]},
	{"cle": "portillon", "nom": "Portillon", "niveau": 7, "points": 3, "besoin": "parcelle", "donne": ["portillon"]},
	{"cle": "bougie", "nom": "Bougie", "niveau": 7, "points": 3, "donne": ["bougie"]},
	{"cle": "etage", "nom": "Étage et escalier", "niveau": 8, "points": 6, "besoin": "toit", "donne": ["plancher", "escalier"]},
	{"cle": "meubles", "nom": "Table et chaise", "niveau": 8, "points": 4, "donne": ["table", "chaise"]},
	{"cle": "narcotique", "nom": "Narcotique", "niveau": 8, "points": 6, "besoin": "mortier", "donne": ["narcotique"]},
	{"cle": "gants", "nom": "Gants de travail", "niveau": 8, "points": 5, "besoin": "rouet", "donne": ["gants"]},
	{"cle": "sechoir", "nom": "Séchoir", "niveau": 8, "points": 5, "besoin": "corde", "donne": ["sechoir", "fruits_secs", "banane_seche", "champignon_sec"]},
	{"cle": "caisse", "nom": "Caisse de transport", "niveau": 8, "points": 4, "besoin": "corde", "donne": ["caisse_vide"]},
	{"cle": "laiterie", "nom": "Beurre et fromage", "niveau": 9, "points": 5, "besoin": "seau", "donne": ["beurre", "fromage"]},
	{"cle": "appat", "nom": "Appât endormant", "niveau": 9, "points": 4, "besoin": "narcotique", "donne": ["appat"]},
	{"cle": "poudre_feu", "nom": "Poudre à feu", "niveau": 9, "points": 4, "besoin": "mortier", "donne": ["poudre_feu"]},
	{"cle": "stimulant", "nom": "Stimulant", "niveau": 9, "points": 6, "besoin": "poudre_feu", "donne": ["stimulant"]},
	{"cle": "compost", "nom": "Bac à compost", "niveau": 9, "points": 4, "besoin": "parcelle", "donne": ["compost"]},
	{"cle": "farine", "nom": "Farine et jus", "niveau": 9, "points": 4, "besoin": "mortier", "donne": ["farine", "jus_baies", "jus_melon"]},
	{"cle": "tapis", "nom": "Tapis et coussins", "niveau": 9, "points": 5, "besoin": "rouet", "donne": ["tapis_rouge", "tapis_bleu", "coussins"]},
	{"cle": "drapeau", "nom": "Drapeau", "niveau": 9, "points": 3, "besoin": "rouet", "donne": ["drapeau"]},
	{"cle": "four", "nom": "Four", "niveau": 10, "points": 8, "besoin": "feu", "donne": ["four", "lingot"]},
	{"cle": "tonneau", "nom": "Tonneau", "niveau": 10, "points": 6, "besoin": "seau", "donne": ["tonneau"]},
	{"cle": "chemin", "nom": "Chemin et muret", "niveau": 10, "points": 4, "donne": ["dalles", "muret"]},
	{"cle": "bottes", "nom": "Bottes", "niveau": 10, "points": 6, "besoin": "rouet", "donne": ["bottes"]},
	{"cle": "fetes", "nom": "Feux d'artifice", "niveau": 10, "points": 5, "besoin": "poudre_feu", "donne": ["feu_artifice"]},

	{"cle": "cuir", "nom": "Cuir et plumes", "niveau": 11, "points": 5, "besoin": "rouet", "donne": ["veste_cuir", "chapeau_plume"]},
	{"cle": "table_ferme", "nom": "Omelette, crêpes, flan", "niveau": 11, "points": 5, "besoin": "laiterie", "donne": ["omelette", "crepes", "flan", "boeuf_carottes"]},
	{"cle": "epouvantail", "nom": "Épouvantail", "niveau": 11, "points": 4, "besoin": "parcelle", "donne": ["epouvantail"]},
	{"cle": "etagere", "nom": "Étagère", "niveau": 11, "points": 5, "besoin": "coffre", "donne": ["etagere"]},
	{"cle": "brique", "nom": "Briques", "niveau": 11, "points": 5, "besoin": "four", "donne": ["brique"]},
	{"cle": "verre", "nom": "Verre", "niveau": 11, "points": 6, "besoin": "four", "donne": ["verre"]},
	{"cle": "etabli", "nom": "Établi", "niveau": 12, "points": 10, "besoin": "four", "donne": ["etabli"]},
	{"cle": "boulange", "nom": "Boulangerie", "niveau": 12, "points": 7, "besoin": "farine", "donne": ["biscuit", "brioche", "croissant", "muffin"]},
	{"cle": "poterie", "nom": "Poterie", "niveau": 12, "points": 5, "besoin": "brique", "donne": ["plante_pot", "cactus", "vase", "vase_bleu", "the"]},
	{"cle": "tables", "nom": "Belles tables", "niveau": 12, "points": 5, "besoin": "meubles", "donne": ["grande_table", "table_ronde", "table_dehors"]},
	{"cle": "marmite", "nom": "Marmite", "niveau": 13, "points": 8, "besoin": "four", "donne": ["marmite", "compote", "tisane", "bouillie", "ragout", "tarte", "soupe_oignon", "confiture"]},
	{"cle": "maison_brique", "nom": "Maison en brique", "niveau": 13, "points": 10, "besoin": "brique", "donne": ["mur_brique", "fondation_brique", "mur_porte_brique", "mur_fenetre_brique"]},
	{"cle": "lanterne_bois", "nom": "Lanterne en bois", "niveau": 13, "points": 4, "besoin": "verre", "donne": ["lanterne_bois"]},
	{"cle": "pierre", "nom": "Maison en pierre", "niveau": 14, "points": 10, "besoin": "murs", "donne": ["fondation_pierre", "mur_pierre", "mur_porte_pierre", "mur_fenetre_pierre"]},
	{"cle": "tenue", "nom": "Tenue de toile", "niveau": 14, "points": 6, "besoin": "rouet", "donne": ["tenue"]},
	{"cle": "serre", "nom": "Serre", "niveau": 14, "points": 8, "besoin": "verre", "donne": ["toit_verre", "mur_vitre"]},
	{"cle": "hache_fer", "nom": "Hache en fer", "niveau": 15, "points": 10, "besoin": "etabli", "donne": ["hache_fer"]},
	{"cle": "pioche_fer", "nom": "Pioche en fer", "niveau": 15, "points": 10, "besoin": "etabli", "donne": ["pioche_fer"]},
	{"cle": "forge", "nom": "Forge", "niveau": 15, "points": 12, "besoin": "brique", "donne": ["forge", "acier", "clou"]},
	{"cle": "tuiles", "nom": "Toit de tuiles", "niveau": 15, "points": 7, "besoin": "maison_brique", "donne": ["toit_tuile", "pignon_brique"]},

	{"cle": "poulailler", "nom": "Poulailler", "niveau": 15, "points": 6, "besoin": "elevage", "donne": ["poulailler"]},
	{"cle": "cloche", "nom": "Cloche", "niveau": 15, "points": 5, "besoin": "etabli", "donne": ["cloche"]},
	{"cle": "couveuse", "nom": "Couveuse", "niveau": 16, "points": 6, "besoin": "verre", "donne": ["couveuse"]},
	{"cle": "ardoise", "nom": "Toit en ardoise", "niveau": 16, "points": 8, "besoin": "pierre", "donne": ["toit_ardoise", "pignon_pierre"]},
	{"cle": "ciment", "nom": "Ciment", "niveau": 16, "points": 6, "besoin": "mortier", "donne": ["ciment"]},
	{"cle": "plongee", "nom": "Masque et palmes", "niveau": 16, "points": 9, "besoin": "verre", "donne": ["masque", "palmes"]},
	{"cle": "rangements", "nom": "Grands rangements", "niveau": 16, "points": 8, "besoin": "forge", "donne": ["commode", "bibliotheque"]},
	{"cle": "arrosoir", "nom": "Arrosoir", "niveau": 17, "points": 8, "besoin": "etabli", "donne": ["arrosoir"]},
	{"cle": "machette", "nom": "Machette", "niveau": 17, "points": 7, "besoin": "forge", "donne": ["machette"]},
	{"cle": "pierre_haute", "nom": "Étage en pierre", "niveau": 17, "points": 7, "besoin": "pierre", "donne": ["plancher_pierre", "escalier_pierre"]},
	{"cle": "loisirs", "nom": "Jeux et livres", "niveau": 17, "points": 5, "donne": ["echecs", "livres", "cible"]},
	{"cle": "souffle", "nom": "Potion de souffle", "niveau": 18, "points": 8, "besoin": "mortier", "donne": ["potion_souffle"]},
	{"cle": "lanterne", "nom": "Lanterne", "niveau": 18, "points": 8, "besoin": "etabli", "donne": ["lanterne"]},
	{"cle": "lampe", "nom": "Lampes en verre", "niveau": 18, "points": 8, "besoin": "forge", "donne": ["lampe", "applique"]},
	{"cle": "puits", "nom": "Puits", "niveau": 19, "points": 10, "besoin": "ciment", "donne": ["puits"]},
	{"cle": "patisserie", "nom": "Pâtisserie", "niveau": 19, "points": 8, "besoin": "boulange", "donne": ["gateau", "couronne", "gratin"]},
	{"cle": "brasero", "nom": "Brasero", "niveau": 19, "points": 6, "besoin": "forge", "donne": ["brasero"]},
	{"cle": "poudre_noire", "nom": "Poudre noire", "niveau": 20, "points": 10, "besoin": "poudre_feu", "donne": ["poudre_noire"]},
	{"cle": "arroseur", "nom": "Arroseur", "niveau": 20, "points": 10, "besoin": "forge", "donne": ["arroseur"]},
	{"cle": "salon", "nom": "Coin salon", "niveau": 20, "points": 7, "besoin": "meubles", "donne": ["fauteuil", "tableau"]},

	{"cle": "porte_fer", "nom": "Porte cloutée", "niveau": 21, "points": 7, "besoin": "forge", "donne": ["porte_fer"]},
	{"cle": "voyageur", "nom": "Potions du voyageur", "niveau": 21, "points": 10, "besoin": "baume", "donne": ["potion_force", "potion_plume", "potion_chat"]},
	{"cle": "baril", "nom": "Baril de poudre", "niveau": 22, "points": 14, "besoin": "poudre_noire", "donne": ["baril"]},
	{"cle": "hache_acier", "nom": "Hache en acier", "niveau": 22, "points": 14, "besoin": "forge", "donne": ["hache_acier"]},
	{"cle": "pioche_acier", "nom": "Pioche en acier", "niveau": 22, "points": 14, "besoin": "forge", "donne": ["pioche_acier"]},
	{"cle": "grands_meubles", "nom": "Grands meubles", "niveau": 23, "points": 10, "besoin": "forge", "donne": ["grand_lit", "armoire"]},
	{"cle": "oubli", "nom": "Potion d'oubli", "niveau": 24, "points": 10, "besoin": "narcotique", "donne": ["potion_oubli"]},
	{"cle": "objets_d_art", "nom": "Objets d'art", "niveau": 24, "points": 8, "donne": ["elephant", "cheval", "coquillage", "bouclier"]},
	{"cle": "renforce", "nom": "Habits renforcés", "niveau": 25, "points": 14, "besoin": "forge", "donne": ["tenue_renforcee", "gants_renforces"]},
	{"cle": "grand_coffre", "nom": "Grand coffre", "niveau": 25, "points": 10, "besoin": "forge", "donne": ["grand_coffre"]},

	{"cle": "elixir", "nom": "Élixir du bûcheron", "niveau": 26, "points": 12, "besoin": "baume", "donne": ["elixir"]},
	{"cle": "horloger", "nom": "Horloge et miroir", "niveau": 26, "points": 10, "besoin": "verre", "donne": ["horloge", "miroir"]},
	{"cle": "grand_sac", "nom": "Grand sac d'aventure", "niveau": 27, "points": 14, "besoin": "sac_dos", "donne": ["grand_sac"]},
	{"cle": "detresse", "nom": "Fusée de détresse", "niveau": 28, "points": 12, "besoin": "poudre_noire", "donne": ["fusee_detresse"]},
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
	return 10 if n < 10 else 15 if n < 20 else 20 if n < 30 else 24
