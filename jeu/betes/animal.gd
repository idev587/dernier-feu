class_name Animal
extends RefCounted
## Une bête, même quand on ne la voit pas : qui elle est, comment elle va, à qui elle est. C'est ce qui va dans la sauvegarde.

var numero := 0
var espece := "vache"
var sexe := "f"
var genes := {}
var nom := ""                           # vide : sauvage
var age := 1.0                          # 0 : il vient de naître, 1 : adulte
var place := Vector3.ZERO
var lacet := 0.0
var vie := 100.0
var faim := 80.0
var soif := 80.0
var joie := 0.6
var confiance := 0.0                    # sauvage : à 1, elle est apprivoisée
var a_nous := false
var ordre := "libre"                    # libre, suis, reste
var peut_reproduire := true
var lait := 0.5                         # 0 à 1 (vache)
var oeuf := 0.3                         # 0 à 1 : à 1, elle pond (poule)
var porte := -1.0                       # secondes avant la naissance (-1 : elle n'attend pas de petit)
var pere := {}                          # les gènes du père du petit qu'elle porte
var repos := 0.0                        # avant de pouvoir refaire un petit
var mere := 0                           # le numéro de la mère
var attache := 0.0                      # 0 à 1 : combien on s'en est occupé quand il était petit
var calin := 0.0                        # avant qu'un câlin refasse du bien
var bete_calme := 0.0                   # elle vient de manger dans notre main : elle a moins peur, encore ce nombre de secondes
var selle := ""                         # « selle » ou « selle_acier » : on peut monter dessus
var torpeur := 0.0                      # à fiche.torpeur, il s'endort
var endormie := 0.0                     # secondes de sommeil (narcotique)
var vele := 0.0                         # elle vient de faire un petit : plus de lait, encore ce nombre de secondes
var troupeau := -1                      # sauvage : son groupe
var en_caisse := false
var morte := false

var bete: Bete = null                   # son corps, quand on est près
var enclos: Enclos = null
var couve: Piece = null                 # le nid où elle couve


func fiche() -> Dictionary:
	return Especes.FICHES[espece]


func petit() -> bool:
	return age < 1.0


## Le corps qu'elle a : « vache », « veau », « coq »…
func modele() -> String:
	if espece == "poule":
		return "poussin" if age < 0.35 else "coq" if sexe == "m" else "poule"
	return fiche().modeles["petit" if petit() else sexe]


## « Vache », « Coq », « Veau »…
func genre() -> String:
	return fiche().noms["petit" if petit() else sexe]


func s_appelle() -> String:
	return nom if nom != "" else genre() + (" dorée" if genes.or and sexe == "f" and not petit() else " doré" if genes.or else "") if not a_nous else genre()


func taille() -> float:
	if espece == "poule":
		return genes.taille * (lerpf(1.0, 2.1, age / 0.35) if age < 0.35 else lerpf(0.56, 1.0, (age - 0.35) / 0.65))
	if espece == "raptor" and petit():
		return genes.taille * lerpf(0.30, 0.92, age)
	return genes.taille * (lerpf(0.60, 0.90, age) if petit() else 1.0)


func vie_max() -> float:
	return fiche().vie["petit" if petit() else sexe] * genes.force * (1.0 + 0.25 * attache)


func production() -> float:
	return genes.prod * (1.0 + 0.25 * attache) * (1.5 if genes.or else 1.0)


## Se porte-t-elle assez bien pour donner quelque chose ?
func va_bien() -> bool:
	return faim > 12.0 and soif > 12.0 and joie > 0.30


func humeur() -> String:
	return "Très heureuse" if joie > 0.80 else "Contente" if joie > 0.58 else "Ça va" if joie > 0.38 else "Pas contente" if joie > 0.2 else "Malheureuse"


## Ce qu'il lui manque, en une phrase ("" : rien).
func plainte() -> String:
	if faim < 25.0:
		return "Elle a faim" if sexe == "f" else "Il a faim"
	if soif < 25.0:
		return "Elle a soif" if sexe == "f" else "Il a soif"
	if enclos != null and enclos.serre:
		return "L'enclos est trop petit pour tout le monde"
	return ""


func donnees() -> Dictionary:
	var d := {"n": numero, "e": espece, "x": sexe, "g": genes, "p": place, "l": lacet, "v": vie, "a": age}
	if a_nous:
		d.merge({"nom": nom, "faim": faim, "soif": soif, "joie": joie, "ordre": ordre, "repro": peut_reproduire, "lait": lait, "oeuf": oeuf, "porte": porte, "pere": pere, "repos": repos, "mere": mere, "attache": attache, "vele": vele})
		if selle != "":
			d.selle = selle
		if en_caisse:
			d.caisse = true
	else:
		d.t = troupeau
		if confiance > 0.0:
			d.c = confiance
	if endormie > 0.0:
		d.dort = endormie
	return d


static func de(d: Dictionary) -> Animal:
	var a := Animal.new()
	a.numero = d.n
	a.espece = d.e
	a.sexe = d.x
	a.genes = d.g
	a.place = d.p
	a.lacet = d.l
	a.vie = d.v
	a.age = d.a
	a.troupeau = d.get("t", -1)
	a.confiance = d.get("c", 0.0)
	a.endormie = d.get("dort", 0.0)
	if d.has("nom"):
		a.a_nous = true
		a.confiance = 1.0
		for k: Array in [["nom", "nom"], ["faim", "faim"], ["soif", "soif"], ["joie", "joie"], ["ordre", "ordre"], ["repro", "peut_reproduire"], ["lait", "lait"], ["oeuf", "oeuf"], ["porte", "porte"], ["pere", "pere"], ["repos", "repos"], ["mere", "mere"], ["attache", "attache"], ["vele", "vele"]]:
			a.set(k[1], d.get(k[0], a.get(k[1])))
		a.en_caisse = d.get("caisse", false)
		a.selle = d.get("selle", "")
	return a
