class_name Especes
## Tout ce qu'il y a à savoir sur chaque bête : sa taille, ses allures, ce qu'elle mange, ce qu'elle donne, et les couleurs de sa race.
##
## Les durées sont en secondes de jeu. Les distances sont en mètres.

const FICHES := {
	"vache": {
		"noms": {"f": "Vache", "m": "Taureau", "petit": "Veau"},
		"modeles": {"f": "vache", "m": "taureau", "petit": "veau"},
		"sons": {"f": "meuh", "m": "taureau", "petit": "veau"},
		"vie": {"f": 150.0, "m": 230.0, "petit": 60.0},
		"vitesses": {"marche": 1.10, "trot": 2.6, "course": 5.6}, "allures": {"marche": "marche", "trot": "trot", "course": "galop"},
		"tourne": 1.5, "rayon": 0.62, "devant": 1.45, "vue": 170.0,
		"peur": [10.0, 5.5, 2.6],                       # fuit un joueur qui court, qui marche, accroupi
		"place": 12.0,                                  # la place qu'il lui faut dans un enclos (m²)
		"grandit": 20.0 * 60.0, "porte": 12.0 * 60.0, "repos": 9.0 * 60.0,
		"faim": 42.0 * 60.0, "soif": 34.0 * 60.0,
		"broute": true,
		"mange": {"foin": [45.0, 0.20], "ble": [16.0, 0.13], "mais": [20.0, 0.17], "carotte": [18.0, 0.17], "pomme": [16.0, 0.17], "patate": [16.0, 0.12], "melon": [26.0, 0.20], "fibre": [3.0, 0.02], "lait": [40.0, 0.25]},
		"prefere": "du blé, du maïs, des carottes ou des pommes",
		"lait": 11.0 * 60.0,                            # le temps de refaire son lait
		"butin": [["viande", 8, 12], ["viande_noble", 1, 2], ["cuir", 4, 7]],
		"petits_noms": {"f": ["Marguerite", "Noisette", "Caramel", "Pâquerette", "Clochette", "Rosalie", "Violette", "Praline", "Bella", "Roussette", "Blanchette", "Duchesse", "Capucine", "Vanille", "Cannelle", "Tulipe", "Mirabelle", "Framboise"],
			"m": ["Hector", "Gaspard", "Ferdinand", "Titan", "Brutus", "Oscar", "Rocky", "Samson", "Ulysse", "Maurice"]},
	},
	"poule": {
		"noms": {"f": "Poule", "m": "Coq", "petit": "Poussin"},
		"modeles": {"f": "poule", "m": "coq", "petit": "poussin"},
		"sons": {"f": "cot", "m": "cot", "petit": "piou"},
		"vie": {"f": 24.0, "m": 34.0, "petit": 8.0},
		"vitesses": {"marche": 0.48, "trot": 1.1, "course": 2.5}, "allures": {"marche": "marche", "trot": "course", "course": "course"},
		"tourne": 5.0, "rayon": 0.20, "devant": 0.16, "vue": 62.0,
		"peur": [6.5, 3.6, 1.7],
		"place": 2.5,
		"grandit": 12.0 * 60.0, "porte": 5.0 * 60.0, "repos": 4.0 * 60.0,
		"faim": 36.0 * 60.0, "soif": 34.0 * 60.0,
		"broute": true,
		"mange": {"grain": [42.0, 0.34], "mais": [30.0, 0.24], "ble": [26.0, 0.22], "graine_ble": [12.0, 0.16], "graine_mais": [14.0, 0.18], "graine_carotte": [10.0, 0.14], "graine_patate": [10.0, 0.14], "graine_oignon": [10.0, 0.14], "graine_melon": [12.0, 0.16],
			"baie_rouge": [8.0, 0.09], "baie_bleue": [8.0, 0.09], "baie_jaune": [8.0, 0.09], "baie_violette": [8.0, 0.09], "pain": [30.0, 0.22]},
		"prefere": "des graines, du blé, du maïs ou des baies",
		"ponte": 5.5 * 60.0,
		"butin": [["volaille", 1, 2], ["plume", 4, 8]],
		"petits_noms": {"f": ["Cocotte", "Plume", "Biscotte", "Roussette", "Galinette", "Pépette", "Nougat", "Brioche", "Câline", "Pistache", "Omelette", "Poulette", "Noisette", "Fanfreluche", "Gertrude", "Joséphine", "Cacahuète", "Mimosa"],
			"m": ["Gaston", "César", "Napoléon", "Maurice", "Chantecler", "Réveil", "Gustave", "Elvis", "Kiki", "Chef"]},
	},
	"raptor": {
		"noms": {"f": "Raptor", "m": "Raptor", "petit": "Raptor"},
		"modeles": {"f": "raptor", "m": "raptor", "petit": "raptor"},
		"sons": {"f": "raptor_cri", "m": "raptor_cri", "petit": "raptor_cri"},
		"vie": {"f": 125.0, "m": 150.0, "petit": 60.0},
		"vitesses": {"marche": 1.55, "trot": 4.3, "course": 9.6}, "allures": {"marche": "marche", "trot": "trot", "course": "course"},
		"tourne": 2.8, "rayon": 0.42, "devant": 1.30, "vue": 150.0,
		"peur": [0.0, 0.0, 0.0],
		"place": 14.0,
		"grandit": 20.0 * 60.0, "porte": 20.0 * 60.0, "repos": 9.0 * 60.0,
		"faim": 40.0 * 60.0, "soif": 40.0 * 60.0,
		"broute": false,
		"mange": {"croquette": [60.0, 0.27], "viande_noble": [60.0, 0.15], "volaille": [34.0, 0.075], "viande": [30.0, 0.065], "steak": [34.0, 0.055], "viande_sechee": [20.0, 0.035]},
		"prefere": "la viande, et surtout la viande noble",
		"torpeur": 150.0, "mord": 13.0,
		"butin": [["viande", 4, 7], ["viande_noble", 1, 1], ["cuir", 3, 5], ["plume", 5, 9], ["griffe", 1, 2]],
		"petits_noms": {"f": ["Griffe", "Ombre", "Foudre", "Tempête", "Furie", "Saphir", "Comète", "Braise", "Vipère", "Flèche", "Nuit", "Écaille", "Jade", "Rafale"],
			"m": ["Rex", "Croc", "Shadow", "Diablo", "Thor", "Sabre", "Kaiser", "Éclair", "Apollo", "Ragnar", "Blaze", "Onyx", "Spike", "Zeus"]},
	},
}

# Les couleurs des raptors : dos, ventre, raies, plumes, crête ; combien on en voit
const ROBES := {
	"Vert des bois": [Color("5a6142"), Color("b8a987"), Color("262b1e"), Color("2c2b23"), Color("9a4023"), 4.0],
	"Fauve": [Color("8a6845"), Color("cdb592"), Color("3c2b1f"), Color("33271d"), Color("b9642d"), 4.0],
	"Gris": [Color("5d5f5e"), Color("aaa498"), Color("2b2d31"), Color("27292d"), Color("4a7896"), 3.0],
	"Roux": [Color("7d4833"), Color("c0a083"), Color("35221b"), Color("2e201a"), Color("d6a33c"), 2.5],
	"Noir": [Color("343335"), Color("76716a"), Color("161618"), Color("1a1a1c"), Color("b03a24"), 1.2],
	"Turquoise": [Color("3f605e"), Color("b3ae92"), Color("1e3033"), Color("20292a"), Color("45a89d"), 0.8],
}

# Les races de vaches : couleur, blanc, part de couleur, blanc des pattes et de la tête, mufle (0 rose, 1 sombre), combien on en voit
const RACES := {
	"Pie noire": [Color("2b2723"), Color("e2ddd5"), 0.50, 0.90, 0.35, 5.0],
	"Pie rouge": [Color("6f4f3d"), Color("e5dfd3"), 0.60, 0.85, 0.05, 3.0],
	"Fauve": [Color("96765d"), Color("d2b99d"), 1.30, 0.25, 1.0, 3.0],
	"Brune": [Color("524237"), Color("b39e87"), 1.30, 0.22, 1.0, 2.0],
	"Noire": [Color("2a2522"), Color("c9c1b6"), 1.45, 0.15, 1.0, 1.5],
	"Blanche": [Color("d2cabc"), Color("e8e3da"), 0.30, 0.90, 0.0, 1.5],
	"Tête blanche": [Color("624135"), Color("e5dfd3"), 1.10, 1.25, 0.0, 2.0],
}
# Les races de poules : corps, camail (cou), queue de la poule ; puis les mêmes pour le coq ; puis barres, liseré, reflets ; combien on en voit
const PLUMAGES := {
	"Rousse": [Color("8f5c41"), Color("a97451"), Color("533428"), Color("703f2f"), Color("c7955d"), Color("131312"), 0.0, 0.0, 0.0, 5.0],
	"Blanche": [Color("e5e2db"), Color("ebe8e1"), Color("dfdbd2"), Color("e5e2db"), Color("ede9e2"), Color("dfdbd2"), 0.0, 0.0, 0.0, 3.0],
	"Noire": [Color("191716"), Color("1b1817"), Color("161514"), Color("191716"), Color("1c1a19"), Color("141413"), 0.0, 0.0, 1.0, 2.5],
	"Coucou": [Color("868481"), Color("868481"), Color("73716d"), Color("8a8885"), Color("959491"), Color("73716d"), 1.0, 0.0, 0.0, 2.5],
	"Sable": [Color("be905f"), Color("cc9f6b"), Color("483326"), Color("b27e4e"), Color("d9ab68"), Color("1b1917"), 0.0, 0.0, 0.0, 2.5],
	"Cou doré": [Color("231d1a"), Color("b27f42"), Color("131312"), Color("1c1917"), Color("ca9249"), Color("131312"), 0.0, 0.0, 1.0, 2.0],
	"Dentelle": [Color("d2b387"), Color("c39e6c"), Color("2b211c"), Color("d2b387"), Color("d5bb91"), Color("161412"), 0.0, 1.0, 0.5, 1.2],
}
const OR := Color("dba63a")
const OR_CLAIR := Color("fff0c8")
const CHANCE_D_OR := 0.012              # une bête sauvage dorée, c'est rare
const MUTATION := 0.05                  # un petit doré de parents ordinaires

# Ce qui se transmet : chaque qualité va de 0,7 à 1,6 (1 : ordinaire)
const DONS := {"prod": ["Lait", "Ponte", "Descendance"], "force": "Vigueur", "vite": "Vitesse"}


static func fiche(espece: String) -> Dictionary:
	return FICHES[espece]


static func au_hasard(table: Dictionary, poids: int, h: RandomNumberGenerator) -> String:
	var total := 0.0
	for n: String in table:
		total += table[n][poids]
	var t := h.randf() * total
	for n: String in table:
		t -= table[n][poids]
		if t <= 0.0:
			return n
	return table.keys()[0]


## Les gènes d'une bête sauvage. race vide : au hasard.
static func genes(espece: String, h: RandomNumberGenerator, race := "") -> Dictionary:
	var g := {"taille": h.randf_range(0.94, 1.06), "prod": h.randf_range(0.80, 1.15), "force": h.randf_range(0.80, 1.15), "vite": h.randf_range(0.90, 1.10), "or": h.randf() < CHANCE_D_OR}
	if espece == "vache":
		g.race = race if race != "" else au_hasard(RACES, 5, h)
		var r: Array = RACES[g.race]
		g.robe = nuance(r[0], h, 0.16)
		g.fond = nuance(r[1], h, 0.05)
		g.part = r[2] + h.randf_range(-0.13, 0.15)
		g.blanc = r[3] * h.randf_range(0.88, 1.12)
		g.mufle = clampf(r[4] + h.randf_range(-0.2, 0.2), 0.0, 1.0)
	elif espece == "raptor":
		g.race = race if race != "" else au_hasard(ROBES, 5, h)
		g.nuance = h.randf_range(0.86, 1.14)
	else:
		g.race = race if race != "" else au_hasard(PLUMAGES, 9, h)
		g.nuance = h.randf_range(0.84, 1.16)
	g.motif = h.randf()
	return g


static func nuance(c: Color, h: RandomNumberGenerator, combien: float) -> Color:
	var k := h.randf_range(1.0 - combien, 1.0 + combien)
	return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1))


## Le petit tient de sa mère et de son père ; de temps en temps, il fait mieux qu'eux.
static func melange(espece: String, a: Dictionary, b: Dictionary, h: RandomNumberGenerator) -> Dictionary:
	var g := {}
	for d: String in ["prod", "force", "vite"]:
		var haut := maxf(a[d], b[d])
		var bas := minf(a[d], b[d])
		g[d] = clampf((haut if h.randf() < 0.60 else bas) + h.randf_range(-0.04, 0.06) + (0.12 if h.randf() < 0.10 else 0.0), 0.7, 1.6)
	g.taille = clampf(lerpf(a.taille, b.taille, h.randf()) + h.randf_range(-0.02, 0.02), 0.90, 1.12)
	g.or = h.randf() < (0.80 if a.or and b.or else 0.42 if a.or or b.or else MUTATION)
	g.motif = h.randf() if h.randf() < 0.6 else fposmod((a if h.randf() < 0.5 else b).motif + h.randf_range(-0.05, 0.05), 1.0)
	if espece == "vache":
		var t := h.randf() if h.randf() < 0.35 else float(h.randf() < 0.5)
		g.race = a.race if t < 0.5 else b.race
		g.robe = (a.robe as Color).lerp(b.robe, t)
		g.fond = (a.fond as Color).lerp(b.fond, h.randf())
		g.part = lerpf(a.part, b.part, h.randf()) + h.randf_range(-0.08, 0.08)
		g.blanc = lerpf(a.blanc, b.blanc, h.randf())
		g.mufle = lerpf(a.mufle, b.mufle, h.randf())
		if a.race != b.race and absf(t - 0.5) < 0.3:
			g.race = "Croisée"
	else:
		g.race = a.race if h.randf() < 0.5 else b.race
		g.nuance = clampf(lerpf(a.nuance, b.nuance, h.randf()) + h.randf_range(-0.05, 0.05), 0.75, 1.25)
	return g


## De 1 à 5 étoiles.
static func etoiles(valeur: float) -> int:
	return clampi(roundi(remap(valeur, 0.78, 1.45, 1.0, 5.0)), 1, 5)
