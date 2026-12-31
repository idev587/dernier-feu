class_name Objets
## Le catalogue : tout ce qu'on peut avoir dans son sac.
##
## Pour ajouter un objet : une ligne ici, son modèle dans atelier/outils/objets.py, puis « gd /jeu -s res://essai/icone.gd ».

enum Genre { MATIERE, NOURRITURE, GRAINE, ARBRE, OUTIL }

const ROUGE := Color(0.62, 0.035, 0.045)
const BLEU := Color(0.055, 0.085, 0.42)
const JAUNE := Color(0.85, 0.50, 0.035)
const VIOLET := Color(0.24, 0.035, 0.34)

# nom : ce qui s'affiche. pile : combien au maximum dans une case. modele : fichier de decor/objets/.
# Nourriture : faim, soif et vie rendues. Outil : usure = nombre de coups avant qu'il casse.
const FICHES := {
	"planche": {"nom": "Planches de bois", "genre": Genre.MATIERE, "pile": 200},
	"fibre": {"nom": "Fibres", "genre": Genre.MATIERE, "pile": 300, "modele": "ob_fibre"},
	"pierre": {"nom": "Pierres", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_pierre"},
	"silex": {"nom": "Silex", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_silex"},
	"ble": {"nom": "Blé", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_ble"},
	"minerai": {"nom": "Minerai de fer", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_minerai"},
	"lingot": {"nom": "Lingots de fer", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_lingot"},
	"compost": {"nom": "Compost", "genre": Genre.MATIERE, "pile": 50, "modele": "ob_compost"},

	"baie_rouge": {"nom": "Baies rouges", "genre": Genre.NOURRITURE, "pile": 100, "faim": 2.5, "soif": 2.0, "modele": "ob_baie", "teinte": ROUGE},
	"baie_bleue": {"nom": "Baies bleues", "genre": Genre.NOURRITURE, "pile": 100, "faim": 2.0, "soif": 3.0, "modele": "ob_baie", "teinte": BLEU},
	"baie_jaune": {"nom": "Baies jaunes", "genre": Genre.NOURRITURE, "pile": 100, "faim": 3.0, "soif": 1.5, "modele": "ob_baie", "teinte": JAUNE},
	"baie_violette": {"nom": "Baies violettes", "genre": Genre.NOURRITURE, "pile": 100, "faim": 2.0, "soif": 2.0, "vie": 1.0, "modele": "ob_baie", "teinte": VIOLET},
	"banane": {"nom": "Bananes", "genre": Genre.NOURRITURE, "pile": 50, "faim": 9.0, "soif": 3.0, "modele": "ob_banane"},
	"carotte": {"nom": "Carottes", "genre": Genre.NOURRITURE, "pile": 50, "faim": 8.0, "soif": 3.0, "modele": "ob_carotte"},
	"mais": {"nom": "Maïs", "genre": Genre.NOURRITURE, "pile": 50, "faim": 7.0, "soif": 1.0, "modele": "ob_mais"},
	"patate": {"nom": "Patates douces", "genre": Genre.NOURRITURE, "pile": 50, "faim": 5.0, "modele": "ob_patate"},
	"mais_grille": {"nom": "Maïs grillé", "genre": Genre.NOURRITURE, "pile": 50, "faim": 20.0, "vie": 4.0, "modele": "ob_mais", "teinte": Color(0.78, 0.50, 0.30)},
	"patate_cuite": {"nom": "Patate braisée", "genre": Genre.NOURRITURE, "pile": 50, "faim": 24.0, "vie": 5.0, "modele": "ob_patate", "teinte": Color(0.62, 0.46, 0.36)},
	"pain": {"nom": "Pain", "genre": Genre.NOURRITURE, "pile": 50, "faim": 34.0, "vie": 6.0, "modele": "ob_pain"},
	"soupe": {"nom": "Soupe de légumes", "genre": Genre.NOURRITURE, "pile": 20, "faim": 48.0, "soif": 34.0, "vie": 25.0, "modele": "ob_soupe"},
	"ragout": {"nom": "Ragoût du fermier", "genre": Genre.NOURRITURE, "pile": 20, "faim": 62.0, "soif": 18.0, "vie": 20.0, "effet": ["recolte", 420.0], "modele": "ob_soupe", "teinte": Color(0.60, 0.50, 0.50)},
	"compote": {"nom": "Compote de baies", "genre": Genre.NOURRITURE, "pile": 20, "faim": 24.0, "soif": 26.0, "effet": ["vitesse", 360.0], "modele": "ob_soupe", "teinte": Color(0.55, 0.07, 0.45)},
	"tisane": {"nom": "Tisane violette", "genre": Genre.NOURRITURE, "pile": 20, "soif": 45.0, "vie": 10.0, "effet": ["soin", 240.0], "modele": "ob_soupe", "teinte": Color(0.24, 0.13, 1.4)},
	"bouillie": {"nom": "Bouillie à la banane", "genre": Genre.NOURRITURE, "pile": 20, "faim": 46.0, "soif": 8.0, "effet": ["souffle", 300.0], "modele": "ob_soupe", "teinte": Color(1.0, 1.45, 2.2)},
	"tarte": {"nom": "Tarte aux baies", "genre": Genre.NOURRITURE, "pile": 20, "faim": 55.0, "vie": 10.0, "effet": ["savoir", 480.0], "modele": "ob_tarte"},

	"graine_ble": {"nom": "Graines de blé", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_ble"},
	"graine_mais": {"nom": "Graines de maïs", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_mais"},
	"graine_carotte": {"nom": "Graines de carotte", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_carotte"},
	"graine_patate": {"nom": "Germes de patate", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_patate"},
	"graine_rouge": {"nom": "Graines de baies rouges", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.50, 0.16, 0.10)},
	"graine_bleue": {"nom": "Graines de baies bleues", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.16, 0.18, 0.36)},
	"graine_jaune": {"nom": "Graines de baies jaunes", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.66, 0.44, 0.12)},
	"graine_violette": {"nom": "Graines de baies violettes", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.27, 0.13, 0.30)},

	"hache": {"nom": "Hache en pierre", "genre": Genre.OUTIL, "pile": 1, "usure": 160, "modele": "hache", "aide": "Abat un arbre en 5 coups et donne bien plus de bois."},
	"pioche": {"nom": "Pioche en pierre", "genre": Genre.OUTIL, "pile": 1, "usure": 160, "modele": "pioche", "aide": "Casse les rochers : pierres et silex."},
	"hache_fer": {"nom": "Hache en fer", "genre": Genre.OUTIL, "pile": 1, "usure": 700, "modele": "hache_fer", "aide": "Abat un arbre en 3 coups, avec deux fois plus de bois."},
	"pioche_fer": {"nom": "Pioche en fer", "genre": Genre.OUTIL, "pile": 1, "usure": 700, "modele": "pioche_fer", "aide": "Casse les rochers et le minerai deux fois plus vite."},
	"arrosoir": {"nom": "Arrosoir", "genre": Genre.OUTIL, "pile": 1, "eau": 15, "modele": "arrosoir", "aide": "Trois fois plus d'eau qu'un seau, et il arrose toutes les parcelles autour."},
	"faucille": {"nom": "Faucille", "genre": Genre.OUTIL, "pile": 1, "usure": 200, "modele": "faucille", "aide": "Coupe toutes les plantes devant toi d'un seul geste."},
	"flambeau": {"nom": "Torche", "genre": Genre.OUTIL, "pile": 1, "usure": 900, "modele": "flambeau", "aide": "Éclaire autour de toi. Elle brûle 15 minutes quand tu la tiens."},
	"seau": {"nom": "Seau", "genre": Genre.OUTIL, "pile": 1, "eau": 5, "modele": "seau", "aide": "Se remplit dans l'eau douce. Pour boire et arroser."},
}

# Les graines d'arbre : une par espèce, « arbre_chene », « arbre_bouleau »...
const ARBRES := {
	"chene": "chêne", "hetre": "hêtre", "vieux": "vieil arbre", "erable": "érable", "dore": "érable doré", "bouleau": "bouleau", "saule": "saule",
	"aride": "arbre sec", "elance": "grand arbre", "jungle_1": "arbre de jungle", "jungle_2": "arbre à lianes", "arborescente_1": "fougère arborescente",
	"arborescente_2": "fougère arborescente", "cycas_1": "cycas", "cycas_2": "cycas", "cocotier_1": "cocotier", "cocotier_2": "cocotier",
	"paletuvier_1": "palétuvier", "paletuvier_2": "palétuvier",
}

# Un outil en fer se tient et s'utilise comme son petit frère.
const FAMILLES := {"hache_fer": "hache", "pioche_fer": "pioche", "arrosoir": "seau"}
const EFFETS := {"recolte": "Récolte +35 %", "vitesse": "Vitesse +12 %", "soin": "Guérison rapide", "souffle": "Endurance sans fin", "savoir": "Expérience +50 %"}

static var _images := {}


static func famille(outil: String) -> String:
	return FAMILLES.get(outil, outil)


static func fiche(quoi: String) -> Dictionary:
	if quoi.begins_with("arbre_"):
		var espece: String = ARBRES.get(quoi.trim_prefix("arbre_"), "arbre")
		var de := "d'" if espece[0] in "aeéêiouh" and espece != "hêtre" else "de "
		return {"nom": "Graine " + de + espece, "genre": Genre.ARBRE, "pile": 50, "image": "gland", "aide": "À planter dans la terre. L'arbre met 25 minutes à grandir."}
	return FICHES.get(quoi, {"nom": quoi, "genre": Genre.MATIERE, "pile": 1})


static func nom(quoi: String) -> String:
	return fiche(quoi).nom


static func genre(quoi: String) -> Genre:
	return fiche(quoi).genre


static func pile(quoi: String) -> int:
	return fiche(quoi).pile


static func image(quoi: String) -> Texture2D:
	var fichier: String = fiche(quoi).get("image", quoi)
	if not _images.has(fichier):
		_images[fichier] = load("res://interface/objets/%s.png" % fichier)
	return _images[fichier]


## Ce que ça fait, en quelques mots.
static func aide(quoi: String) -> String:
	var f := fiche(quoi)
	if f.has("aide"):
		return f.aide
	match f.genre:
		Genre.NOURRITURE:
			var l: Array[String] = []
			for effet: Array in [["faim", "faim"], ["soif", "soif"], ["vie", "santé"]]:
				if f.has(effet[0]):
					l.append("+%s %s" % [String.num(f[effet[0]], 1).trim_suffix(".0"), effet[1]])
			if f.has("effet"):
				l.append("%s pendant %d min" % [EFFETS[f.effet[0]], int(f.effet[1] / 60.0)])
			return ", ".join(l)
		Genre.GRAINE:
			return "À semer dans une parcelle de culture."
	return {"planche": "Pour construire et fabriquer.", "fibre": "Pour attacher et tresser.", "pierre": "Pour les outils et le feu.", "silex": "Pour les lames.",
		"ble": "Trois gerbes font un pain, au feu de camp.", "minerai": "Se fond dans un four. On en trouve dans les montagnes, à la pioche.", "lingot": "Pour les outils solides, la marmite, les lanternes.", "compost": "Une parcelle pousse deux fois plus vite avec."}.get(quoi, "")
