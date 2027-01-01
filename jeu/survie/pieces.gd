class_name Pieces
## Le catalogue de ce qu'on peut construire : prix, forme solide, et comment ça s'accroche au reste.

enum Genre { FONDATION, PLANCHER, MUR, PORTE, TOIT, PIGNON, ESCALIER, PERRON, BARRIERE, LIBRE }

const L := 3.0                          # une pièce de maison fait 3 m sur 3 m
const PENTE := 2.0                      # un toit monte de 2 m

# Les familles de la barre de construction (touches 1 à 5), et leurs pièces dans l'ordre.
const FAMILLES := [
	["Bois", ["fondation", "perron", "mur", "mur_porte", "porte", "mur_fenetre", "toit", "pignon", "plancher", "escalier", "barriere"]],
	["Pierre", ["fondation_pierre", "mur_pierre", "mur_porte_pierre", "mur_fenetre_pierre", "toit_ardoise", "pignon_pierre"]],
	["Meubles", ["coffre", "lit", "etagere", "table", "chaise", "torche", "lanterne", "lampe_etoile"]],
	["Ateliers", ["mortier", "feu", "four", "etabli", "marmite", "compost", "baril"]],
	["Eau et champ", ["parcelle", "tonneau", "puits", "epouvantail"]],
]
const ORDRE := ["fondation", "perron", "mur", "mur_porte", "porte", "mur_fenetre", "toit", "pignon", "plancher", "escalier", "barriere",
	"fondation_pierre", "mur_pierre", "mur_porte_pierre", "mur_fenetre_pierre", "toit_ardoise", "pignon_pierre",
	"coffre", "lit", "etagere", "table", "chaise", "torche", "lanterne", "lampe_etoile",
	"mortier", "feu", "four", "etabli", "marmite", "compost", "baril", "parcelle", "tonneau", "puits", "epouvantail"]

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
	return "pose_douce" if quoi in ["lit", "torche", "epouvantail"] else "pose_pierre" if matiere(quoi) == "pierre" else "pose"


static func famille(quoi: String) -> int:
	for i in FAMILLES.size():
		if quoi in FAMILLES[i][1]:
			return i
	return 0


static func forme(quoi: String) -> Mesh:
	return Modeles.forme(quoi)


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
		"fondation_pierre":
			return fabrique("fondation")
		"toit_ardoise":
			return fabrique("toit")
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
	return []
