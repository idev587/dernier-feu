class_name Pieces
## Le catalogue de ce qu'on peut construire : prix, forme solide, et comment ça s'accroche au reste.

enum Genre { FONDATION, PLANCHER, MUR, PORTE, TOIT, PIGNON, ESCALIER, PERRON, BARRIERE, LIBRE }

const L := 3.0                          # une pièce de maison fait 3 m sur 3 m
const PENTE := 2.0                      # un toit monte de 2 m

# Les familles de la barre de construction (touches 1 à 5), et leurs pièces dans l'ordre.
const FAMILLES := [
	["Chaume et bois", ["fondation_chaume", "mur_chaume", "mur_porte_chaume", "toit_chaume", "pignon_chaume", "fondation", "perron", "mur", "mur_porte", "porte", "mur_fenetre", "toit", "pignon", "plancher", "escalier", "echelle", "barriere", "portillon"]],
	["Pierre", ["fondation_pierre", "mur_pierre", "mur_porte_pierre", "mur_fenetre_pierre", "toit_ardoise", "pignon_pierre", "plancher_pierre", "escalier_pierre", "muret", "dalles"]],
	["Brique, verre, acier", ["fondation_brique", "mur_brique", "mur_porte_brique", "mur_fenetre_brique", "toit_tuile", "pignon_brique", "porte_fer", "mur_vitre", "toit_verre", "fondation_acier", "mur_acier", "mur_porte_acier", "porte_acier", "toit_acier", "pignon_acier"]],
	["Ranger", ["coffre", "panier", "etagere", "fut", "commode", "bibliotheque", "armoire", "grand_coffre", "coffre_fort"]],
	["Meubles", ["lit", "grand_lit", "table", "grande_table", "table_ronde", "table_dehors", "chaise", "tabouret", "banc", "fauteuil"]],
	["Lumières", ["torche", "bougie", "lanterne_bois", "lanterne", "applique", "brasero", "lampadaire", "lampe_etoile"]],
	["Décorer", ["tapis_rouge", "tapis_bleu", "coussins", "plante_pot", "cactus", "vase", "vase_bleu", "tableau", "miroir", "horloge", "livres", "the", "echecs", "cible", "bouclier", "elephant", "cheval", "coquillage", "drapeau", "trone", "statue_raptor"]],
	["Ateliers", ["mortier", "feu", "four", "rouet", "sechoir", "etabli", "marmite", "forge", "compost", "baril", "totem", "portail"]],
	["Champ et défense", ["parcelle", "epouvantail", "arroseur", "tonneau", "puits", "pieux", "piege"]],
	["Élevage", ["mangeoire", "abreuvoir", "nichoir", "poulailler", "couveuse", "barriere", "portillon"]],
]
static var ORDRE: Array = FAMILLES.reduce(func(l: Array, f: Array) -> Array: return l + f[1], [])

# Combien de cases a chaque rangement.
const CASES := {"coffre": 36, "etagere": 18, "caisse": 12, "panier": 12, "fut": 24, "commode": 24, "bibliotheque": 24, "armoire": 48, "grand_coffre": 72, "coffre_fort": 150, "mangeoire": 12, "nichoir": 6, "poulailler": 12, "couveuse": 4}
const SIEGES := ["trone", "chaise", "tabouret", "banc", "fauteuil"]
const LITS := ["lit", "grand_lit"]
const CLOTURES := ["barriere", "portillon", "muret"]

# Ce qui rend une maison agréable. Chaque sorte ne compte qu'une fois ; plus il y en a autour du lit, plus on se réveille reposé.
const CONFORT := {"lit": 1, "grand_lit": 3, "table": 1, "grande_table": 2, "table_ronde": 2, "chaise": 1, "tabouret": 1, "banc": 1, "fauteuil": 3, "etagere": 1, "commode": 1, "bibliotheque": 2, "armoire": 2,
	"bougie": 1, "lanterne_bois": 1, "lanterne": 1, "applique": 1, "brasero": 1, "lampe_etoile": 3, "feu": 1, "marmite": 1, "tapis_rouge": 2, "tapis_bleu": 2, "coussins": 1, "plante_pot": 1, "cactus": 1, "vase": 1, "vase_bleu": 1, "tableau": 2, "miroir": 2,
	"horloge": 3, "livres": 1, "the": 1, "echecs": 2, "cible": 1, "bouclier": 1, "elephant": 1, "cheval": 1, "coquillage": 1, "trone": 5, "lampadaire": 2, "statue_raptor": 4}

# Ce qui se débloque, et quand : voir schemas.gd. large : la place qu'elle prend. nu : le rayon où plus rien ne pousse.
const FICHES := {
	"fondation": {"nom": "Fondation", "genre": Genre.FONDATION, "cout": {"planche": 16}, "aide": "Le plancher de départ. Les suivantes se collent aux premières."},
	"perron": {"nom": "Marches d'entrée", "genre": Genre.PERRON, "cout": {"planche": 6}, "aide": "Contre le bord d'une fondation, pour monter."},
	"mur": {"nom": "Mur", "genre": Genre.MUR, "cout": {"planche": 10}, "aide": "Sur le bord d'une fondation, ou au-dessus d'un autre mur."},
	"mur_porte": {"nom": "Mur avec entrée", "genre": Genre.MUR, "cout": {"planche": 9}, "aide": "Un mur avec la place pour une porte."},
	"porte": {"nom": "Porte", "genre": Genre.PORTE, "cout": {"planche": 6, "fibre": 4}, "aide": "Dans un mur avec entrée. E pour l'ouvrir."},
	"mur_fenetre": {"nom": "Mur avec fenêtre", "genre": Genre.MUR, "cout": {"planche": 10}, "aide": "Laisse entrer la lumière."},
	"toit": {"nom": "Toit", "genre": Genre.TOIT, "cout": {"planche": 12}, "aide": "Sur les murs. R : dans quel sens il penche."},
	"pignon": {"nom": "Pignon", "genre": Genre.PIGNON, "cout": {"planche": 5}, "aide": "Le triangle qui ferme le côté du toit."},
	"plancher": {"nom": "Étage", "genre": Genre.PLANCHER, "cout": {"planche": 12}, "aide": "Un plancher posé sur les murs. Sert aussi de toit plat."},
	"escalier": {"nom": "Escalier", "genre": Genre.ESCALIER, "cout": {"planche": 12}, "aide": "Monte à l'étage. R pour le tourner."},
	"barriere": {"nom": "Barrière", "genre": Genre.BARRIERE, "cout": {"planche": 4, "fibre": 2}, "aide": "Autour d'un champ, ou au bord d'un étage."},
	"feu": {"nom": "Feu de camp", "genre": Genre.LIBRE, "cout": {"planche": 6, "pierre": 6}, "aide": "Pour cuire à manger."},
	"coffre": {"nom": "Coffre", "genre": Genre.LIBRE, "cout": {"planche": 14, "fibre": 6}, "aide": "36 cases pour ranger."},
	"lit": {"nom": "Lit de paille", "genre": Genre.LIBRE, "cout": {"planche": 10, "fibre": 40}, "aide": "Si tu meurs, tu te réveilles ici."},
	"torche": {"nom": "Torche", "genre": Genre.LIBRE, "cout": {"planche": 2, "fibre": 6}, "aide": "Un peu de lumière."},
	"parcelle": {"nom": "Parcelle de culture", "genre": Genre.LIBRE, "cout": {"planche": 10, "fibre": 6}, "aide": "Pour semer blé, maïs, légumes et baies."},
	"compost": {"nom": "Bac à compost", "genre": Genre.LIBRE, "cout": {"planche": 12, "fibre": 6}, "aide": "Transforme fibres et baies en compost."},

	"fondation_pierre": {"nom": "Fondation en pierre", "genre": Genre.FONDATION, "cout": {"pierre": 24, "planche": 4}, "aide": "Un sol dallé, sur un vrai mur de pierre."},
	"mur_pierre": {"nom": "Mur en pierre", "genre": Genre.MUR, "cout": {"pierre": 16}, "aide": "Se mélange avec les murs en bois."},
	"mur_porte_pierre": {"nom": "Mur en pierre avec entrée", "genre": Genre.MUR, "cout": {"pierre": 14, "planche": 4}, "aide": "On y met une porte en bois."},
	"mur_fenetre_pierre": {"nom": "Mur en pierre avec fenêtre", "genre": Genre.MUR, "cout": {"pierre": 14, "planche": 4}, "aide": "Laisse entrer la lumière."},
	"toit_ardoise": {"nom": "Toit en ardoise", "genre": Genre.TOIT, "cout": {"pierre": 14, "planche": 6}, "aide": "Sur les murs. R : dans quel sens il penche."},
	"pignon_pierre": {"nom": "Pignon en pierre", "genre": Genre.PIGNON, "cout": {"pierre": 9}, "aide": "Le triangle qui ferme le côté du toit."},

	"fondation_chaume": {"nom": "Fondation en chaume", "genre": Genre.FONDATION, "cout": {"branchage": 20, "planche": 4, "fibre": 10}, "aide": "La première maison, presque gratuite. Frappe les arbres à la pioche pour les branchages."},
	"mur_chaume": {"nom": "Mur en chaume", "genre": Genre.MUR, "cout": {"branchage": 14, "planche": 2, "fibre": 6}, "aide": "Se mélange avec tous les autres murs."},
	"mur_porte_chaume": {"nom": "Mur en chaume avec entrée", "genre": Genre.MUR, "cout": {"branchage": 12, "planche": 2, "fibre": 6}, "aide": "On y met n'importe quelle porte."},
	"toit_chaume": {"nom": "Toit de chaume", "genre": Genre.TOIT, "cout": {"branchage": 16, "planche": 3, "fibre": 8}, "aide": "Sur les murs. R : dans quel sens il penche."},
	"pignon_chaume": {"nom": "Pignon en chaume", "genre": Genre.PIGNON, "cout": {"branchage": 8, "planche": 1, "fibre": 4}, "aide": "Le triangle qui ferme le côté du toit."},
	"fondation_acier": {"nom": "Fondation en acier", "genre": Genre.FONDATION, "cout": {"acier": 6, "ciment": 4, "pierre": 10}, "aide": "Indestructible, et toute plate."},
	"mur_acier": {"nom": "Mur en acier", "genre": Genre.MUR, "cout": {"acier": 5, "clou": 10}, "aide": "Le mur le plus solide du jeu."},
	"mur_porte_acier": {"nom": "Mur en acier avec entrée", "genre": Genre.MUR, "cout": {"acier": 5, "clou": 8}, "aide": "On y met n'importe quelle porte."},
	"porte_acier": {"nom": "Porte blindée", "genre": Genre.PORTE, "cout": {"acier": 6, "clou": 12}, "aide": "Une porte de coffre-fort. E pour l'ouvrir."},
	"toit_acier": {"nom": "Toit en tôle", "genre": Genre.TOIT, "cout": {"acier": 5, "clou": 10}, "aide": "Sur les murs. R : dans quel sens il penche."},
	"pignon_acier": {"nom": "Pignon en acier", "genre": Genre.PIGNON, "cout": {"acier": 3, "clou": 6}, "aide": "Le triangle qui ferme le côté du toit."},
	"pieux": {"nom": "Pieux", "genre": Genre.LIBRE, "cout": {"planche": 12, "branchage": 12, "corde": 1}, "large": Vector3(2.9, 1.0, 0.9), "milieu": Vector3(0, 0, -0.05), "nu": 1.5, "aide": "Un raptor qui s'y frotte se blesse. Mets les pointes vers l'extérieur."},
	"piege": {"nom": "Piège à mâchoires", "genre": Genre.LIBRE, "cout": {"lingot": 5, "corde": 1}, "large": Vector3(0.7, 0.06, 0.7), "nu": 0.5, "aide": "Le premier raptor qui marche dessus reste coincé 25 secondes. E pour le réarmer."},
	"coffre_fort": {"nom": "Coffre-fort", "genre": Genre.LIBRE, "cout": {"acier": 16, "clou": 30, "cristal": 4}, "large": Vector3(1.1, 1.2, 0.8), "nu": 0.8, "aide": "150 cases : tout ce que tu as dans un seul meuble."},
	"lampadaire": {"nom": "Lampadaire", "genre": Genre.LIBRE, "cout": {"lingot": 8, "verre": 4, "resine": 4}, "large": Vector3(0.4, 2.6, 0.4), "nu": 0.5, "aide": "Éclaire toute une cour, toute la nuit."},
	"totem": {"nom": "Totem", "genre": Genre.LIBRE, "cout": {"planche": 60, "cristal": 8, "griffe": 4, "perle": 2}, "large": Vector3(0.6, 2.4, 0.6), "nu": 0.9, "aide": "Si tu meurs, tu reviens ici avec tout ton sac. Il lui faut ensuite un jour pour se recharger."},
	"portail": {"nom": "Portail d'étoile", "genre": Genre.LIBRE, "cout": {"etoile": 25, "pierre": 80, "cristal": 12, "perle": 4}, "large": Vector3(2.9, 3.0, 1.2), "nu": 2.0, "aide": "Poses-en deux, où tu veux sur l'île : traverse l'un, tu sors par l'autre."},
	"statue_raptor": {"nom": "Statue de raptor", "genre": Genre.LIBRE, "cout": {"pierre": 80, "ciment": 10, "griffe": 4}, "large": Vector3(0.84, 1.8, 1.4), "nu": 1.2, "aide": "Pour que tout le monde sache qui commande ici."},
	"trone": {"nom": "Trône", "genre": Genre.LIBRE, "cout": {"planche": 40, "tissu": 14, "cuir": 8, "lingot": 6, "plume": 20}, "large": Vector3(1.0, 1.7, 0.95), "nu": 0.8, "aide": "E pour s'asseoir. Le confort d'un roi."},

	"etagere": {"nom": "Étagère", "genre": Genre.LIBRE, "cout": {"planche": 14}, "large": Vector3(1.15, 1.6, 0.30), "aide": "18 cases pour ranger, contre un mur."},
	"table": {"nom": "Table", "genre": Genre.LIBRE, "cout": {"planche": 10}, "large": Vector3(1.5, 0.6, 0.8), "aide": "Pour se sentir chez soi."},
	"chaise": {"nom": "Chaise", "genre": Genre.LIBRE, "cout": {"planche": 6}, "large": Vector3(0.4, 0.8, 0.4), "aide": "E pour s'asseoir : on récupère plus vite."},
	"lanterne": {"nom": "Lanterne", "genre": Genre.LIBRE, "cout": {"planche": 4, "lingot": 1, "fibre": 4}, "large": Vector3(0.12, 1.6, 0.12), "aide": "Une belle lumière qui ne s'éteint jamais."},
	"marmite": {"nom": "Marmite", "genre": Genre.LIBRE, "cout": {"lingot": 4, "pierre": 8, "planche": 6}, "large": Vector3(0.9, 1.0, 0.9), "nu": 0.8, "aide": "Pour de vrais plats, qui donnent des bonus."},
	"four": {"nom": "Four", "genre": Genre.LIBRE, "cout": {"pierre": 40, "silex": 6, "planche": 10}, "large": Vector3(1.2, 1.4, 1.2), "nu": 1.0, "aide": "Fond le minerai des montagnes en fer."},
	"tonneau": {"nom": "Tonneau", "genre": Genre.LIBRE, "cout": {"planche": 14, "fibre": 8}, "large": Vector3(0.62, 0.8, 0.62), "nu": 0.45, "aide": "Se remplit quand il pleut. On y boit et on y puise."},
	"mortier": {"nom": "Mortier et pilon", "genre": Genre.LIBRE, "nu": 0.55, "cout": {"pierre": 35, "planche": 6, "fibre": 8}, "large": Vector3(0.6, 0.7, 0.6), "aide": "Écrase baies, silex et charbon : remèdes, narcotique, poudres."},
	"etabli": {"nom": "Établi", "genre": Genre.LIBRE, "nu": 1.2, "cout": {"planche": 40, "pierre": 20, "lingot": 5, "fibre": 20}, "large": Vector3(1.7, 1.2, 0.8), "aide": "Pour fabriquer les outils en fer, et mieux encore."},
	"baril": {"nom": "Baril de poudre", "genre": Genre.LIBRE, "nu": 0.55, "cout": {"planche": 10, "poudre_noire": 12, "fibre": 6}, "large": Vector3(0.6, 0.8, 0.6), "aide": "E pour allumer la mèche, puis cours ! Casse arbres, rochers et filons à 7 m, pas tes murs."},
	"lampe_etoile": {"nom": "Lampe d'étoile", "genre": Genre.LIBRE, "nu": 0.5, "cout": {"etoile": 5, "cristal": 4, "perle": 2, "lingot": 4}, "large": Vector3(0.5, 1.6, 0.5), "aide": "Une lumière bleue qui éclaire tout autour de la maison."},
	"puits": {"nom": "Puits", "genre": Genre.LIBRE, "cout": {"pierre": 40, "planche": 16, "ciment": 8}, "large": Vector3(1.6, 1.6, 1.6), "nu": 1.1, "aide": "De l'eau douce partout, sans fin."},
	"epouvantail": {"nom": "Épouvantail", "genre": Genre.LIBRE, "cout": {"planche": 5, "fibre": 30}, "large": Vector3(0.4, 1.4, 0.3), "nu": 0.3, "aide": "Les cultures à moins de 10 m poussent un quart plus vite."},

	"mangeoire": {"nom": "Mangeoire", "genre": Genre.LIBRE, "cout": {"planche": 14, "fibre": 6}, "large": Vector3(1.86, 0.48, 0.64), "nu": 1.0, "aide": "Mets-y du foin, du blé, du grain : tes bêtes se servent toutes seules."},
	"abreuvoir": {"nom": "Abreuvoir", "genre": Genre.LIBRE, "cout": {"planche": 16, "pierre": 8, "fibre": 4}, "large": Vector3(1.9, 0.5, 0.64), "nu": 1.0, "aide": "Se remplit au seau, avec la pluie, ou tout seul près d'un puits ou de la rivière."},
	"nichoir": {"nom": "Nichoir", "genre": Genre.LIBRE, "cout": {"planche": 12, "fibre": 20}, "large": Vector3(1.0, 0.95, 0.56), "nu": 0.7, "aide": "Deux nids de paille. Les poules y pondent, et couvent les œufs fécondés."},
	"poulailler": {"nom": "Poulailler", "genre": Genre.LIBRE, "cout": {"planche": 46, "fibre": 30, "clou": 10}, "large": Vector3(1.9, 1.9, 1.3), "nu": 1.5, "aide": "12 poules y dorment la nuit et y pondent. Leurs œufs restent au sec."},
	"couveuse": {"nom": "Couveuse", "genre": Genre.LIBRE, "cout": {"planche": 20, "verre": 4, "lingot": 3, "tissu": 2}, "large": Vector3(0.8, 0.74, 0.56), "nu": 0.5, "aide": "Fait éclore 4 œufs fécondés, sans poule, et un tiers plus vite."},
	"portillon": {"nom": "Portillon", "genre": Genre.BARRIERE, "cout": {"planche": 8, "fibre": 4}, "aide": "Une barrière qui s'ouvre. Se colle aux clôtures. E pour l'ouvrir."},
	"echelle": {"nom": "Échelle", "genre": Genre.LIBRE, "cout": {"planche": 8, "corde": 2}, "large": Vector3(0.5, 3.0, 0.1), "aide": "Vise un mur ou une paroi. Avance contre elle pour monter."},
	"plancher_pierre": {"nom": "Étage en pierre", "genre": Genre.PLANCHER, "cout": {"pierre": 18, "planche": 6}, "aide": "Un sol dallé, posé sur les murs."},
	"escalier_pierre": {"nom": "Escalier en pierre", "genre": Genre.ESCALIER, "cout": {"pierre": 20}, "aide": "Monte à l'étage. R pour le tourner."},
	"muret": {"nom": "Muret de pierre", "genre": Genre.BARRIERE, "cout": {"pierre": 12}, "aide": "Une belle clôture. Se colle aux barrières."},
	"dalles": {"nom": "Chemin de pierres", "genre": Genre.LIBRE, "cout": {"pierre": 5}, "large": Vector3(1.2, 0.05, 1.5), "nu": 0.75, "aide": "Cinq pierres plates. On marche 15 % plus vite dessus."},
	"fondation_brique": {"nom": "Fondation en brique", "genre": Genre.FONDATION, "cout": {"brique": 20, "pierre": 8}, "aide": "Un sol dallé, sur un socle de brique."},
	"mur_brique": {"nom": "Mur en brique", "genre": Genre.MUR, "cout": {"brique": 16}, "aide": "Se mélange avec le bois et la pierre."},
	"mur_porte_brique": {"nom": "Mur en brique avec entrée", "genre": Genre.MUR, "cout": {"brique": 14, "planche": 4}, "aide": "On y met n'importe quelle porte."},
	"mur_fenetre_brique": {"nom": "Mur en brique avec fenêtre", "genre": Genre.MUR, "cout": {"brique": 12, "verre": 2, "planche": 4}, "aide": "Une vraie fenêtre, avec ses carreaux."},
	"toit_tuile": {"nom": "Toit de tuiles", "genre": Genre.TOIT, "cout": {"brique": 14, "planche": 6}, "aide": "Sur les murs. R : dans quel sens il penche."},
	"pignon_brique": {"nom": "Pignon en brique", "genre": Genre.PIGNON, "cout": {"brique": 9}, "aide": "Le triangle qui ferme le côté du toit."},
	"porte_fer": {"nom": "Porte cloutée", "genre": Genre.PORTE, "cout": {"planche": 8, "acier": 2, "clou": 10}, "aide": "Une lourde porte bardée de fer. E pour l'ouvrir."},
	"mur_vitre": {"nom": "Baie vitrée", "genre": Genre.MUR, "cout": {"planche": 8, "verre": 6}, "aide": "Un mur tout en verre : toute la lumière entre."},
	"toit_verre": {"nom": "Toit de serre", "genre": Genre.TOIT, "cout": {"planche": 8, "verre": 8}, "aide": "Dessous, les cultures poussent moitié plus vite."},

	"panier": {"nom": "Panier", "genre": Genre.LIBRE, "cout": {"fibre": 30, "corde": 1}, "large": Vector3(0.55, 0.3, 0.4), "aide": "12 cases. Léger et pas cher."},
	"fut": {"nom": "Fût", "genre": Genre.LIBRE, "cout": {"planche": 18, "corde": 2}, "large": Vector3(0.66, 0.84, 0.66), "nu": 0.45, "aide": "24 cases, au sec."},
	"commode": {"nom": "Commode", "genre": Genre.LIBRE, "cout": {"planche": 26, "clou": 8}, "large": Vector3(1.25, 0.8, 0.65), "aide": "24 cases, et de la place dessus pour décorer."},
	"bibliotheque": {"nom": "Bibliothèque", "genre": Genre.LIBRE, "cout": {"planche": 30, "clou": 8}, "large": Vector3(1.25, 2.0, 0.38), "aide": "24 cases, contre un mur."},
	"armoire": {"nom": "Armoire", "genre": Genre.LIBRE, "cout": {"planche": 50, "clou": 20, "verre": 2}, "large": Vector3(1.7, 1.95, 0.58), "aide": "48 cases : la plus belle pièce de la maison."},
	"grand_coffre": {"nom": "Grand coffre", "genre": Genre.LIBRE, "cout": {"planche": 40, "acier": 4, "clou": 20}, "large": Vector3(1.15, 0.75, 0.5), "nu": 0.6, "aide": "72 cases : de quoi tout garder."},

	"grand_lit": {"nom": "Grand lit", "genre": Genre.LIBRE, "cout": {"planche": 40, "tissu": 12, "clou": 12}, "large": Vector3(1.4, 0.7, 1.95), "aide": "On y dort, et on s'y réveille bien reposé."},
	"grande_table": {"nom": "Grande table", "genre": Genre.LIBRE, "cout": {"planche": 20}, "large": Vector3(1.8, 0.6, 0.85), "aide": "On peut poser des choses dessus."},
	"table_ronde": {"nom": "Table ronde", "genre": Genre.LIBRE, "cout": {"planche": 22, "resine": 2}, "large": Vector3(1.1, 0.6, 1.1), "aide": "On peut poser des choses dessus."},
	"table_dehors": {"nom": "Table de pique-nique", "genre": Genre.LIBRE, "cout": {"planche": 30}, "large": Vector3(1.9, 0.6, 2.2), "nu": 1.1, "aide": "Avec ses deux bancs, pour manger dehors."},
	"tabouret": {"nom": "Tabouret", "genre": Genre.LIBRE, "cout": {"planche": 5}, "large": Vector3(0.55, 0.42, 0.40), "aide": "E pour s'asseoir : on récupère plus vite."},
	"banc": {"nom": "Banc", "genre": Genre.LIBRE, "cout": {"planche": 14}, "large": Vector3(1.4, 0.8, 0.45), "aide": "E pour s'asseoir : on récupère plus vite."},
	"fauteuil": {"nom": "Fauteuil à bascule", "genre": Genre.LIBRE, "cout": {"planche": 20, "corde": 2, "resine": 2}, "large": Vector3(0.6, 0.9, 0.7), "aide": "E pour s'asseoir. Le meilleur siège de l'île."},

	"bougie": {"nom": "Bougie", "genre": Genre.LIBRE, "cout": {"planche": 2, "resine": 2, "fibre": 2}, "large": Vector3(0.1, 0.25, 0.1), "aide": "Une petite flamme, à poser sur une table."},
	"lanterne_bois": {"nom": "Lanterne en bois", "genre": Genre.LIBRE, "cout": {"planche": 6, "verre": 2, "resine": 2}, "large": Vector3(0.2, 0.5, 0.2), "aide": "Se pose partout, et ne s'éteint jamais."},
	"applique": {"nom": "Lampe murale", "genre": Genre.LIBRE, "cout": {"lingot": 3, "verre": 2}, "large": Vector3(0.2, 0.86, 0.41), "mural": true, "aide": "S'accroche à un mur, dedans ou dehors."},
	"brasero": {"nom": "Brasero", "genre": Genre.LIBRE, "cout": {"acier": 3, "pierre": 6}, "large": Vector3(0.55, 0.8, 0.55), "nu": 0.5, "aide": "Un grand feu dans un fût : il éclaire, et on y cuisine."},

	"tapis_rouge": {"modele": "tapis", "teinte": Color(0.50, 0.125, 0.10), "nom": "Tapis rouge", "genre": Genre.LIBRE, "cout": {"tissu": 5, "baie_rouge": 10}, "large": Vector3(2.2, 0.03, 1.5), "aide": "Réchauffe une pièce d'un coup."},
	"tapis_bleu": {"modele": "tapis", "teinte": Color(0.17, 0.30, 0.50), "nom": "Tapis bleu", "genre": Genre.LIBRE, "cout": {"tissu": 5, "baie_bleue": 10}, "large": Vector3(2.2, 0.03, 1.5), "aide": "Réchauffe une pièce d'un coup."},
	"coussins": {"nom": "Coussins", "genre": Genre.LIBRE, "cout": {"tissu": 4, "fibre": 20}, "large": Vector3(0.7, 0.3, 0.34), "aide": "Par terre, sur un banc ou sur un lit."},
	"plante_pot": {"nom": "Plante en pot", "genre": Genre.LIBRE, "cout": {"brique": 3, "fibre": 15}, "large": Vector3(0.4, 0.6, 0.4), "aide": "Un peu de vert dans la maison."},
	"cactus": {"nom": "Petite plante grasse", "genre": Genre.LIBRE, "cout": {"brique": 2, "fibre": 8}, "large": Vector3(0.2, 0.3, 0.2), "aide": "Parfaite sur un meuble."},
	"vase": {"nom": "Vase blanc", "genre": Genre.LIBRE, "cout": {"brique": 3}, "large": Vector3(0.22, 0.3, 0.22), "aide": "À poser sur un meuble."},
	"vase_bleu": {"nom": "Grand vase peint", "genre": Genre.LIBRE, "cout": {"brique": 4, "baie_bleue": 6}, "large": Vector3(0.25, 0.44, 0.25), "aide": "Peint à la main, avec des baies."},
	"tableau": {"nom": "Tableau", "genre": Genre.LIBRE, "cout": {"planche": 5, "tissu": 2, "baies": 12}, "large": Vector3(1.05, 0.81, 0.03), "mural": true, "aide": "S'accroche à un mur."},
	"miroir": {"nom": "Miroir", "genre": Genre.LIBRE, "cout": {"verre": 3, "lingot": 2}, "large": Vector3(0.69, 1.05, 0.04), "mural": true, "aide": "S'accroche à un mur."},
	"horloge": {"nom": "Horloge", "genre": Genre.LIBRE, "cout": {"planche": 30, "lingot": 4, "verre": 2, "clou": 10}, "large": Vector3(0.55, 2.05, 0.38), "aide": "E pour lire l'heure."},
	"livres": {"nom": "Livres", "genre": Genre.LIBRE, "cout": {"fibre": 30, "tissu": 1}, "large": Vector3(0.5, 0.22, 0.14), "aide": "À poser sur une table ou une commode."},
	"the": {"nom": "Service à thé", "genre": Genre.LIBRE, "cout": {"brique": 5}, "large": Vector3(0.8, 0.14, 0.4), "aide": "À poser sur une table."},
	"echecs": {"nom": "Jeu d'échecs", "genre": Genre.LIBRE, "cout": {"planche": 8, "pierre": 6, "charbon": 2}, "large": Vector3(0.52, 0.1, 0.52), "aide": "Blancs contre noirs. À poser sur une table."},
	"cible": {"nom": "Cible", "genre": Genre.LIBRE, "cout": {"planche": 6, "fibre": 20}, "large": Vector3(0.52, 0.52, 0.05), "mural": true, "aide": "S'accroche à un mur."},
	"bouclier": {"nom": "Bouclier ancien", "genre": Genre.LIBRE, "cout": {"planche": 8, "lingot": 3}, "large": Vector3(0.38, 0.98, 0.09), "mural": true, "aide": "S'accroche à un mur."},
	"elephant": {"nom": "Éléphant sculpté", "genre": Genre.LIBRE, "cout": {"planche": 15, "resine": 2}, "large": Vector3(0.34, 0.3, 0.17), "aide": "Taillé dans une seule bûche."},
	"cheval": {"nom": "Statue de cheval", "genre": Genre.LIBRE, "cout": {"brique": 6, "pierre": 8}, "large": Vector3(0.3, 0.44, 0.2), "aide": "Cabré, sur son socle."},
	"coquillage": {"nom": "Grand coquillage", "genre": Genre.LIBRE, "cout": {"coquille": 8}, "large": Vector3(0.32, 0.1, 0.16), "aide": "Un souvenir de la mer."},
	"drapeau": {"nom": "Drapeau", "genre": Genre.LIBRE, "cout": {"planche": 6, "tissu": 3, "corde": 1}, "large": Vector3(0.1, 2.5, 0.1), "nu": 0.3, "aide": "Se voit de loin, et reste marqué sur ta boussole."},

	"rouet": {"nom": "Rouet", "genre": Genre.LIBRE, "cout": {"planche": 20, "fibre": 20, "corde": 2}, "large": Vector3(0.45, 0.9, 0.95), "nu": 0.7, "aide": "Transforme les fibres en tissu : habits, sacs, tapis."},
	"sechoir": {"nom": "Séchoir", "genre": Genre.LIBRE, "cout": {"planche": 16, "corde": 2}, "large": Vector3(1.4, 1.3, 0.8), "nu": 0.9, "aide": "Fruits et champignons secs : ils ne pèsent presque rien."},
	"forge": {"nom": "Forge", "genre": Genre.LIBRE, "cout": {"brique": 30, "lingot": 8, "planche": 15, "tissu": 2}, "large": Vector3(2.3, 1.2, 0.85), "milieu": Vector3(-0.35, 0, 0), "nu": 1.5, "aide": "L'acier, les clous, et les meilleurs outils."},
	"arroseur": {"nom": "Arroseur", "genre": Genre.LIBRE, "cout": {"lingot": 5, "corde": 2}, "large": Vector3(0.2, 0.7, 0.2), "nu": 0.3, "aide": "Arrose tout seul à 6 m. Il lui faut un puits, un tonneau ou de l'eau à moins de 14 m."},

	# pas dans la barre
	"caisse": {"nom": "Colis", "genre": Genre.LIBRE, "cout": {}},
	"sac": {"nom": "Sac abandonné", "genre": Genre.LIBRE, "cout": {}},
	"jeune": {"nom": "Jeune arbre", "genre": Genre.LIBRE, "cout": {}},
}


static func nom(quoi: String) -> String:
	return FICHES[quoi].nom


static func genre(quoi: String) -> Genre:
	return FICHES[quoi].genre


## Une pièce de maison (accrochée à la grille), ou un objet posé où on veut ?
static func est_libre(quoi: String) -> bool:
	return genre(quoi) == Genre.LIBRE


## « bois » ou « pierre » : ce qui compte le plus dans son prix. Sert aux bruits (la poser, marcher dessus).
static func matiere(quoi: String) -> String:
	var c: Dictionary = FICHES[quoi].cout
	return "pierre" if c.get("pierre", 0) + c.get("brique", 0) > c.get("planche", 0) else "bois"


static func bruit(quoi: String) -> String:
	return "pose_douce" if quoi in ["lit", "torche", "epouvantail", "tapis_rouge", "tapis_bleu", "coussins", "panier", "plante_pot", "cactus", "livres", "drapeau", "nichoir"] else "pose_pierre" if matiere(quoi) == "pierre" else "pose"


static func famille(quoi: String) -> int:
	for i in FAMILLES.size():
		if quoi in FAMILLES[i][1]:
			return i
	return 0


## Le modèle. Un pignon retourné s'appelle « pignon_b » ; deux tapis partagent la même forme.
static func forme(quoi: String) -> Mesh:
	var f: Dictionary = FICHES.get(quoi, {})
	return Modeles.forme(f.get("modele", quoi), f.get("teinte", Color.WHITE))


static func image(quoi: String) -> Texture2D:
	return Objets.image("piece_" + quoi)


# ---------------------------------------------------------------- les formes solides
static var _solides := {}


## Liste de [forme, place]. Les escaliers sont des pentes lisses : on les monte sans sauter.
static func solides(quoi: String) -> Array:
	if not _solides.has(quoi):
		_solides[quoi] = fabrique(quoi)
	return _solides[quoi]


static func boite(taille: Vector3, milieu: Vector3) -> Array:
	var b := BoxShape3D.new()
	b.size = taille
	return [b, Transform3D(Basis.IDENTITY, milieu)]


static func cylindre(rayon: float, haut: float) -> Array:
	var c := CylinderShape3D.new()
	c.radius = rayon
	c.height = haut
	return [c, Transform3D(Basis.IDENTITY, Vector3.UP * haut / 2.0)]


static func bloc(points: Array) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(points)
	return [c, Transform3D.IDENTITY]


static func fabrique(quoi: String) -> Array:
	match quoi:
		"fondation":
			# Les bords descendent en pente douce : on monte dessus en marchant quand elle est presque au ras du sol.
			var h := 1.5
			var b := 1.95
			return [bloc([Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, h),
				Vector3(-b, -0.42, -b), Vector3(b, -0.42, -b), Vector3(b, -0.42, b), Vector3(-b, -0.42, b)])]
		"plancher":
			return [boite(Vector3(3, 0.22, 3), Vector3(0, -0.11, 0))]
		"fondation_pierre", "fondation_brique", "fondation_chaume", "fondation_acier":
			return fabrique("fondation")
		"toit_ardoise", "toit_tuile", "toit_verre", "toit_chaume", "toit_acier":
			return fabrique("toit")
		"plancher_pierre":
			return fabrique("plancher")
		"escalier_pierre":
			return fabrique("escalier")
		"mur_chaume", "mur_acier":
			return fabrique("mur_pierre")
		"mur_porte_chaume", "mur_porte_acier":
			return fabrique("mur_porte_pierre")
		"pignon_chaume", "pignon_chaume_b", "pignon_acier", "pignon_acier_b":
			return fabrique(quoi.replace("_chaume", "").replace("_acier", ""))
		"porte_acier":
			return fabrique("porte")
		"pieux":
			return [boite(Vector3(2.9, 0.9, 0.55), Vector3(0, 0.45, 0))]
		"piege":
			return [boite(Vector3(0.62, 0.05, 0.62), Vector3(0, 0.02, 0))]
		"lampadaire":
			return [cylindre(0.07, 2.7)]
		"totem":
			return [cylindre(0.20, 2.2)]
		"portail":
			return [boite(Vector3(2.6, 0.58, 1.6), Vector3(0, -0.21, 0)), boite(Vector3(0.34, 2.3, 0.4), Vector3(-1.34, 1.5, 0)), boite(Vector3(0.34, 2.3, 0.4), Vector3(1.34, 1.5, 0)), boite(Vector3(2.2, 0.34, 0.4), Vector3(0, 2.90, 0))]
		"statue_raptor":
			return [boite(Vector3(0.84, 0.55, 1.5), Vector3(0, 0.27, 0.05)), boite(Vector3(0.4, 1.2, 1.3), Vector3(0, 1.1, 0))]
		"trone":
			return [boite(Vector3(1.0, 0.56, 0.9), Vector3(0, 0.28, 0)), boite(Vector3(1.0, 1.5, 0.14), Vector3(0, 1.1, 0.42)), boite(Vector3(0.14, 0.4, 0.9), Vector3(-0.46, 0.7, 0)), boite(Vector3(0.14, 0.4, 0.9), Vector3(0.46, 0.7, 0))]
		"mur_brique":
			return fabrique("mur_pierre")
		"mur_porte_brique":
			return fabrique("mur_porte_pierre")
		"mur_fenetre_brique", "mur_vitre":
			return fabrique("mur_pierre" if quoi == "mur_fenetre_brique" else "mur")
		"pignon_brique", "pignon_brique_b":
			return fabrique(quoi.replace("_brique", ""))
		"porte_fer":
			return fabrique("porte")
		"portillon":                         # le battant d'abord : c'est lui qui tourne
			return [boite(Vector3(1.30, 1.6, 0.08), Vector3(0, 0.30, 0)), boite(Vector3(0.80, 1.7, 0.14), Vector3(-1.10, 0.30, 0)), boite(Vector3(0.80, 1.7, 0.14), Vector3(1.10, 0.30, 0))]
		"muret":
			return [boite(Vector3(3, 1.70, 0.40), Vector3(0, 0.14, 0))]
		"dalles":
			return [boite(Vector3(1.3, 0.06, 1.65), Vector3(0, 0.005, 0))]
		"echelle":
			return [boite(Vector3(0.56, 3.3, 0.09), Vector3(0, 1.65, 0))]
		"grande_table":
			return [boite(Vector3(1.86, 0.08, 0.90), Vector3(0, 0.74, 0)), boite(Vector3(0.10, 0.70, 0.74), Vector3(-0.78, 0.35, 0)), boite(Vector3(0.10, 0.70, 0.74), Vector3(0.78, 0.35, 0))]
		"table_ronde":
			return [cylindre(0.14, 0.74), [cylindre(0.64, 0.06)[0], Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0))]]
		"table_dehors":
			return [boite(Vector3(2.0, 0.10, 0.85), Vector3(0, 0.68, 0)), boite(Vector3(0.12, 0.64, 1.6), Vector3(-0.75, 0.32, 0)), boite(Vector3(0.12, 0.64, 1.6), Vector3(0.75, 0.32, 0)), boite(Vector3(2.0, 0.08, 0.30), Vector3(0, 0.42, -1.0)), boite(Vector3(2.0, 0.08, 0.30), Vector3(0, 0.42, 1.0))]
		"banc":
			return [boite(Vector3(1.45, 0.46, 0.46), Vector3(0, 0.23, 0)), boite(Vector3(1.45, 0.45, 0.07), Vector3(0, 0.66, -0.21))]
		"fauteuil":
			return [boite(Vector3(0.62, 0.44, 0.62), Vector3(0, 0.22, 0.02)), boite(Vector3(0.60, 0.60, 0.10), Vector3(0, 0.70, -0.26))]
		"grand_lit":
			return [boite(Vector3(1.46, 0.56, 1.98), Vector3(0, 0.28, 0)), boite(Vector3(1.46, 1.45, 0.10), Vector3(0, 0.72, -0.97))]
		"forge":
			return [boite(Vector3(1.05, 0.86, 0.84), Vector3(-0.42, 0.43, 0)), boite(Vector3(0.5, 1.2, 0.30), Vector3(-0.42, 1.5, -0.28)), boite(Vector3(0.44, 0.76, 0.40), Vector3(0.58, 0.38, 0.05)), boite(Vector3(0.62, 0.72, 0.30), Vector3(-1.27, 0.36, 0))]
		"drapeau":
			return [cylindre(0.06, 3.5)]
		"mur_pierre":
			return [boite(Vector3(3, 3, 0.26), Vector3(0, 1.5, 0))]
		"mur_porte_pierre":
			return [boite(Vector3(0.88, 3, 0.26), Vector3(-1.06, 1.5, 0)), boite(Vector3(0.88, 3, 0.26), Vector3(1.06, 1.5, 0)), boite(Vector3(1.24, 0.74, 0.26), Vector3(0, 2.63, 0))]
		"mur_fenetre_pierre":
			return [boite(Vector3(3, 1.17, 0.26), Vector3(0, 0.585, 0)), boite(Vector3(3, 0.86, 0.26), Vector3(0, 2.57, 0)),
				boite(Vector3(0.92, 0.96, 0.26), Vector3(-1.04, 1.66, 0)), boite(Vector3(0.92, 0.96, 0.26), Vector3(1.04, 1.66, 0))]
		"pignon_pierre", "pignon_pierre_b":
			return fabrique(quoi.replace("_pierre", ""))
		"etagere":
			return [boite(Vector3(1.25, 1.78, 0.38), Vector3(0, 0.89, 0))]
		"table":
			return [boite(Vector3(1.6, 0.10, 0.9), Vector3(0, 0.74, 0)), boite(Vector3(0.10, 0.70, 0.70), Vector3(-0.62, 0.35, 0)), boite(Vector3(0.10, 0.70, 0.70), Vector3(0.62, 0.35, 0))]
		"chaise":
			return [boite(Vector3(0.45, 0.46, 0.45), Vector3(0, 0.23, 0)), boite(Vector3(0.45, 0.58, 0.07), Vector3(0, 0.73, -0.22))]
		"lanterne":
			return [cylindre(0.06, 2.3)]
		"marmite":
			return [cylindre(0.42, 0.82)]
		"four":
			return [cylindre(0.64, 1.15), [cylindre(0.24, 1.0)[0], Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0))]]
		"tonneau":
			return [cylindre(0.34, 0.95)]
		"puits":
			return [cylindre(0.84, 0.83), boite(Vector3(0.14, 1.6, 0.14), Vector3(-0.70, 1.4, 0)), boite(Vector3(0.14, 1.6, 0.14), Vector3(0.70, 1.4, 0)), boite(Vector3(2.0, 0.4, 1.3), Vector3(0, 2.24, 0))]
		"epouvantail":
			return [cylindre(0.10, 1.7)]
		"mortier":
			return [cylindre(0.30, 0.62)]
		"etabli":
			return [boite(Vector3(1.8, 0.92, 0.78), Vector3(0, 0.46, 0)), boite(Vector3(1.8, 0.7, 0.10), Vector3(0, 1.25, -0.34))]
		"baril":
			return [cylindre(0.31, 0.88)]
		"lampe_etoile":
			return [cylindre(0.20, 0.5), [cylindre(0.05, 1.7)[0], Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))]]
		"mangeoire", "abreuvoir":
			return [boite(Vector3(1.86, 0.46, 0.62), Vector3(0, 0.23, 0))]
		"poulailler":
			return [boite(Vector3(1.90, 1.0, 1.30), Vector3(0, 1.0, 0)), boite(Vector3(0.10, 0.52, 1.24), Vector3(-0.86, 0.26, 0)), boite(Vector3(0.10, 0.52, 1.24), Vector3(0.86, 0.26, 0)), boite(Vector3(2.1, 0.45, 1.5), Vector3(0, 1.65, 0))]
		"caisse":
			return [boite(Vector3(0.9, 0.88, 0.9), Vector3(0, 0.44, 0))]
		"mur":
			return [boite(Vector3(3, 3, 0.16), Vector3(0, 1.5, 0))]
		"mur_porte":
			return [boite(Vector3(0.88, 3, 0.16), Vector3(-1.06, 1.5, 0)), boite(Vector3(0.88, 3, 0.16), Vector3(1.06, 1.5, 0)), boite(Vector3(1.24, 0.74, 0.16), Vector3(0, 2.63, 0))]
		"mur_fenetre":
			return [boite(Vector3(3, 1.18, 0.16), Vector3(0, 0.59, 0)), boite(Vector3(3, 0.86, 0.16), Vector3(0, 2.57, 0)),
				boite(Vector3(0.95, 0.96, 0.16), Vector3(-1.025, 1.66, 0)), boite(Vector3(0.95, 0.96, 0.16), Vector3(1.025, 1.66, 0))]
		"porte":
			return [boite(Vector3(1.08, 2.22, 0.08), Vector3(0.55, 1.12, 0))]
		"toit":
			var p := Vector3(0, PENTE, -L).normalized()
			var n := Vector3(0, L, PENTE).normalized()
			var b := BoxShape3D.new()
			b.size = Vector3(3.0, 0.16, Vector2(L, PENTE).length() + 0.36)
			return [[b, Transform3D(Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n)), Vector3(0, PENTE / 2.0, 0) - p * 0.20 + n * 0.08)]]
		"pignon", "pignon_b":
			var s := 1.0 if quoi == "pignon" else -1.0
			return [bloc([Vector3(-1.5 * s, 0, -0.08), Vector3(1.5 * s, 0, -0.08), Vector3(1.5 * s, 2, -0.08), Vector3(-1.5 * s, 0, 0.08), Vector3(1.5 * s, 0, 0.08), Vector3(1.5 * s, 2, 0.08)])]
		"escalier":
			# Le haut dépasse un tout petit peu : sinon on buterait sur l'épaisseur du mur ou de l'étage.
			return [bloc([Vector3(-0.77, 3.03, -1.5), Vector3(0.77, 3.03, -1.5), Vector3(-0.77, 3.03, -1.30), Vector3(0.77, 3.03, -1.30), Vector3(-0.77, 0, 1.5), Vector3(0.77, 0, 1.5),
				Vector3(-0.77, 2.6, -1.5), Vector3(0.77, 2.6, -1.5), Vector3(-0.77, -0.3, 1.4), Vector3(0.77, -0.3, 1.4)])]
		"perron":
			return [bloc([Vector3(-0.72, 0, 0), Vector3(0.72, 0, 0), Vector3(-0.72, -2.1, 2.8), Vector3(0.72, -2.1, 2.8),
				Vector3(-0.72, -0.5, 0), Vector3(0.72, -0.5, 0), Vector3(-0.72, -2.6, 2.7), Vector3(0.72, -2.6, 2.7)])]
		"barriere":
			return [boite(Vector3(3, 1.7, 0.14), Vector3(0, 0.30, 0.02))]
		"feu":
			return [cylindre(0.52, 0.22)]
		"coffre":
			return [boite(Vector3(1.05, 0.44, 0.52), Vector3(0, 0.22, 0))]
		"lit":
			return [boite(Vector3(1.05, 0.50, 2.1), Vector3(0, 0.25, 0))]
		"torche":
			return [cylindre(0.05, 1.6)]
		"parcelle":
			return [boite(Vector3(2.0, 0.85, 2.0), Vector3(0, -0.17, 0))]
		"compost":
			return [boite(Vector3(1.25, 1.35, 1.25), Vector3(0, 0.32, 0))]
		"sac":
			return [cylindre(0.24, 0.42)]
		"jeune":
			return [cylindre(0.06, 1.2)]
	if FICHES.has(quoi) and FICHES[quoi].has("large"):      # les autres meubles : une boîte à leur taille
		var t: Vector3 = FICHES[quoi].large
		return [boite(t, Vector3(0, t.y / 2.0, 0))]
	return []
