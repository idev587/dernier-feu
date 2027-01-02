class_name Progres
extends Node
## Les niveaux, comme dans ARK : chaque niveau donne un point de compétence et des points de schéma. Et les défis.
## Tout ce que fait le joueur passe par Partie.a_fait, qui prévient ici.

const MAXI := 100

# Les compétences : [nom, ce que donne un point, maximum, signe]
const DONS := {
	"sante": ["Santé", "+10 points de vie", 40, "coeur"],
	"endurance": ["Endurance", "+10 pour courir, sauter et glisser", 40, "souffle"],
	"oxygene": ["Oxygène", "+20 : rester plus longtemps sous l'eau", 20, "oxygene"],
	"nourriture": ["Nourriture", "+10 dans l'estomac", 40, "faim"],
	"eau": ["Eau", "+10 avant d'avoir soif", 40, "soif"],
	"poids": ["Poids", "+10 kg à porter", 60, "poids"],
	"force": ["Force", "+5 % de butin, et +5 % à chaque coup", 40, "force"],
	"vitesse": ["Vitesse", "+2 % à pied et à la nage", 25, "vitesse"],
	"resistance": ["Résistance", "-4 % de mal : chutes, noyade, torpeur", 15, "resistance"],
	"artisanat": ["Artisanat", "fabrique 10 % plus vite, et de meilleurs outils", 20, "artisanat"],
}

# L'expérience que donne chaque chose. « fabriquer » et « construire » dépendent du prix.
const GAINS := {"coup": 1.0, "bon_coup": 0.6, "arbre": 10.0, "roc": 7.0, "plante": 1.3, "tresor": 12.0, "manger": 0.6, "planter": 6.0, "semer": 3.0, "arroser": 1.0,
	"recolter": 12.0, "lieu": 60.0, "nuit": 30.0, "balise": 80.0, "carnet": 60.0, "lingot": 5.0, "plat": 9.0, "remede": 7.0, "coquillage": 9.0, "meteorite": 150.0,
	"apprivoiser": 90.0, "naissance": 70.0, "traire": 8.0, "ramasser_oeuf": 4.0, "caresse": 2.0, "endormir": 10.0, "chasse": 12.0,
	"chasse_raptor": 55.0, "bonne_fleche": 4.0, "fouille": 45.0, "monter": 2.0}

# clé → [nom, ce qu'il faut faire, les trois paliers]
const DEFIS := [
	["arbre", "Bûcheron", "Abattre %d arbres", [5, 30, 120]],
	["roc", "Carrier", "Casser %d rochers", [3, 25, 100]],
	["plante", "Cueilleur", "Cueillir %d plantes", [50, 400, 2000]],
	["bon_coup", "Œil de lynx", "Toucher %d points faibles", [20, 150, 700]],
	["tresor", "Chanceux", "Faire %d trouvailles", [3, 25, 100]],
	["recolter", "Fermier", "Faire %d récoltes", [3, 25, 100]],
	["construire", "Bâtisseur", "Poser %d pièces", [10, 80, 300]],
	["fabriquer", "Artisan", "Fabriquer %d objets", [5, 30, 120]],
	["lingot", "Forgeron", "Fondre %d lingots", [4, 40, 200]],
	["plat", "Cuisinier", "Cuisiner %d plats", [3, 25, 100]],
	["remede", "Apothicaire", "Préparer %d remèdes", [3, 20, 80]],
	["manger", "Gourmand", "Manger %d fois", [15, 80, 300]],
	["planter", "Forestier", "Planter %d arbres", [3, 20, 80]],
	["coquillage", "Plongeur", "Ouvrir %d huîtres", [5, 30, 100]],
	["meteorite", "Chasseur d'étoiles", "Trouver %d météorites", [1, 5, 15]],
	["apprivoiser", "Ami des bêtes", "Apprivoiser %d bêtes", [1, 6, 20]],
	["chasse_raptor", "Chasseur de raptors", "Abattre %d raptors", [1, 12, 60]],
	["bonne_fleche", "Archer", "Toucher %d fois à l'arc ou à l'arbalète", [10, 100, 500]],
	["naissance", "Éleveur", "Voir naître %d petits", [1, 8, 30]],
	["traire", "Laitier", "Traire %d fois", [3, 25, 100]],
	["ramasser_oeuf", "Gardien du poulailler", "Ramasser %d œufs", [5, 50, 250]],
	["lieu", "Explorateur", "Découvrir %d lieux", [4, 14, 32]],
	["km", "Marcheur", "Parcourir %d km", [2, 15, 60]],
	["nuit", "Survivant", "Vivre %d nuits", [1, 7, 30]],
	["balise", "Chasseur de colis", "Ouvrir %d colis", [1, 8, 30]],
	["carnet", "Curieux", "Lire %d carnets", [2, 6, 12]],
]
const PRIX := [60.0, 260.0, 900.0]      # l'expérience de chaque palier

signal monte(niveau: int)
signal defi(nom: String, palier: int)
signal apprend(cle: String)
signal gagne_xp(combien: float)
signal change

var partie: Partie
var niveau := 1
var xp := 0.0                           # depuis le début du niveau
var points := 0                         # pour les compétences
var savoir := 0                         # pour les schémas
var dons := {}
var connus := {}                        # les schémas appris
var compte := {}                        # combien de fois chaque chose a été faite
var _avant := Vector3.INF


func _ready() -> void:
	name = "Progres"
	for d: String in DONS:
		dons[d] = dons.get(d, 0)
	apprends_le_debut()
	applique()


## Ce qu'on sait faire dès le départ.
func apprends_le_debut() -> void:
	for s: Dictionary in Schemas.LISTE:
		if s.points == 0:
			connus[s.cle] = true


## Ce qu'il faut pour passer au niveau suivant : les premiers niveaux viennent très vite.
static func palier(n: int) -> float:
	return 18.0 + 9.0 * pow(n - 1.0, 1.43) if n < 40 else 18.0 + 9.0 * pow(39.0, 1.43) + 42.0 * (n - 40.0)


func a_fait(quoi: String, combien := 1, prix := 0.0) -> void:
	var gain: float = GAINS.get(quoi, 0.0) * combien
	if quoi in ["fabriquer", "construire"]:
		gain = clampf(prix * 0.35, 2.0, 30.0)
	compte[quoi] = compte.get(quoi, 0) + combien
	verifie(quoi)
	if gain > 0.0:
		gagne(gain)


func verifie(quoi: String) -> void:
	for d: Array in DEFIS:
		if d[0] != quoi:
			continue
		var cle: String = "defi_" + quoi
		var fini: int = compte.get(cle, 0)
		while fini < 3 and compte.get(quoi, 0) >= d[3][fini]:
			fini += 1
			compte[cle] = fini
			defi.emit(d[1], fini)
			gagne(PRIX[fini - 1])


func gagne(combien: float) -> void:
	if niveau >= MAXI:
		return
	combien *= (1.5 if partie.vie.effets.has("savoir") or partie.vie.effets.has("maitre") else 1.0) * (1.2 if partie.vie.effets.has("repose") else 1.0)
	xp += combien
	gagne_xp.emit(combien)
	var avant := niveau
	while xp >= palier(niveau) and niveau < MAXI:
		xp -= palier(niveau)
		niveau += 1
		points += 1
		savoir += Schemas.points_du_niveau(niveau)
	if niveau != avant:
		monte.emit(niveau)
	change.emit()


# ---------------------------------------------------------------- les compétences
func depense(don: String) -> bool:
	if points <= 0 or not DONS.has(don) or dons[don] >= DONS[don][2]:
		return false
	points -= 1
	dons[don] += 1
	applique()
	partie.a_fait("competence")
	change.emit()
	return true


## Les points deviennent de vrais avantages. Ce qu'on vient de gagner est tout de suite rempli.
func applique() -> void:
	var v := partie.vie
	for l: Array in [["sante", "sante", 10.0], ["endurance", "endurance", 10.0], ["oxygene", "oxygene", 20.0], ["faim", "nourriture", 10.0], ["soif", "eau", 10.0]]:
		var avant: float = v.get(l[0] + "_max")
		var neuf: float = 100.0 + l[2] * dons.get(l[1], 0)
		v.set(l[0] + "_max", neuf)
		v.set(l[0], clampf(v.get(l[0]) + maxf(neuf - avant, 0.0), 0.0, neuf))
	var i := partie.inventaire
	v.resistance = (1.0 - 0.04 * dons.get("resistance", 0)) * (1.0 - i.habit("mal"))
	v.appetit = 1.0 - i.habit("faim")
	v.gorge = 1.0 - i.habit("soif")
	v.poumons = 1.0 / (1.0 + i.habit("oxygene"))
	v.chutes = 1.0 - i.habit("chute")
	partie.joueur.rapide = (1.0 + 0.02 * dons.get("vitesse", 0)) * (1.0 + i.habit("vitesse"))
	partie.joueur.planeur = i.habit("plane") > 0.0
	partie.joueur.palmes = 1.0 + i.habit("nage")
	partie.inventaire.poids_max = 120.0 + 10.0 * dons.get("poids", 0) + i.habit("poids") + (80.0 if v.effets.has("porteur") else 0.0)
	partie.inventaire.adresse = 1.0 + 0.10 * dons.get("artisanat", 0)


## La valeur de chaque compétence, telle qu'on la lit : « 110 », « +15 % »…
func valeur(don: String, de_plus := 0) -> String:
	var n: int = dons.get(don, 0) + de_plus
	match don:
		"sante", "endurance", "nourriture", "eau": return "%d" % (100 + 10 * n)
		"oxygene": return "%d" % (100 + 20 * n)
		"poids": return "%d kg" % (120 + 10 * n + int(partie.inventaire.habit("poids")))
		"force": return "%d %%" % (100 + 5 * n + roundi(100.0 * partie.inventaire.habit("recolte")))
		"vitesse": return "%d %%" % roundi((100 + 2 * n) * (1.0 + partie.inventaire.habit("vitesse")))
		"resistance": return "%d %%" % (4 * n)
	return "%d %%" % (100 + 10 * n)


## On oublie tout : les points reviennent, on les replace comme on veut.
func oublie() -> void:
	for d: String in dons:
		points += dons[d]
		dons[d] = 0
	for cle: String in connus.keys():
		savoir += Schemas.fiche(cle).points
	connus.clear()
	apprends_le_debut()
	applique()
	change.emit()


# ---------------------------------------------------------------- les schémas
## Sait-on fabriquer ou construire cette chose ?
func connait(quoi: String) -> bool:
	var cle := Schemas.pour(quoi)
	return cle == "" or connus.has(cle)


## Pourquoi on ne peut pas encore apprendre ce schéma ("" : on peut).
func refus(cle: String) -> String:
	var s := Schemas.fiche(cle)
	if connus.has(cle):
		return "Déjà appris"
	if niveau < s.niveau:
		return "Niveau %d" % s.niveau
	if s.has("besoin") and not connus.has(s.besoin):
		return "Apprends d'abord : %s" % Schemas.fiche(s.besoin).nom
	if savoir < s.points:
		return "Il manque %d point%s" % [s.points - savoir, "s" if s.points - savoir > 1 else ""]
	return ""


## Y a-t-il un schéma qu'on pourrait apprendre tout de suite ?
func a_apprendre() -> bool:
	return Schemas.LISTE.any(func(s: Dictionary) -> bool: return refus(s.cle) == "")


func apprends(cle: String, gratuit := false) -> bool:
	if not gratuit and refus(cle) != "":
		return false
	if not gratuit:
		savoir -= Schemas.fiche(cle).points
	connus[cle] = true
	apprend.emit(cle)
	change.emit()
	return true


## Un schéma au hasard parmi ceux qu'on ne connaît pas encore (vieux plan trouvé). "" : on sait déjà tout.
func au_hasard() -> String:
	var l := Schemas.LISTE.filter(func(s: Dictionary) -> bool: return not connus.has(s.cle) and (not s.has("besoin") or connus.has(s.besoin)))
	var proches := l.filter(func(s: Dictionary) -> bool: return s.niveau <= niveau + 8)
	if not proches.is_empty():
		l = proches
	return l.pick_random().cle if not l.is_empty() else ""


## Ce qu'on peut apprendre à partir de ce niveau : les noms à annoncer.
static func nouveautes(n: int) -> Array[String]:
	var l: Array[String] = []
	for s: Dictionary in Schemas.LISTE:
		if s.niveau == n:
			l.append(s.nom)
	return l


# ---------------------------------------------------------------- ce que ça change en récoltant
## Combien on ramasse en plus (points et bons repas).
func recolte() -> float:
	return 1.0 + 0.05 * dons.get("force", 0) + (0.5 if partie.vie.effets.has("maitre") else 0.0) + partie.inventaire.habit("recolte") + (0.35 if partie.vie.effets.has("recolte") else 0.0) + (0.50 if partie.vie.effets.has("elixir") else 0.0)


## La chance de tomber sur quelque chose de rare.
func chance() -> float:
	return 1.0 + 0.01 * niveau


## Arrondi au hasard : +10 % sur 2 planches donne parfois 3.
func plus(combien: float) -> int:
	var v := combien * recolte()
	return int(v) + (1 if randf() < fmod(v, 1.0) else 0)


func _process(_delta: float) -> void:
	# les kilomètres à pied ou à la nage
	var p := partie.joueur.global_position
	if _avant != Vector3.INF and not partie.joueur.vol:
		var d := Vector2(p.x - _avant.x, p.z - _avant.z).length()
		if d < 1.0:
			var total: float = compte.get("metres", 0.0) + d
			compte.metres = total
			if int(total / 1000.0) > compte.get("km", 0):
				a_fait("km")
	_avant = p


# ---------------------------------------------------------------- la sauvegarde
func donnees() -> Dictionary:
	return {"niveau": niveau, "xp": xp, "points": points, "savoir": savoir, "dons": dons, "connus": connus.keys(), "compte": compte}


func reprend(d: Dictionary) -> void:
	compte = d.compte
	if d.has("connus"):
		niveau = d.niveau
		xp = d.xp
		points = d.points
		savoir = d.savoir
		for k: String in d.connus:
			if not Schemas.fiche(k).is_empty():
				connus[k] = true
		for k: String in d.dons:
			if DONS.has(k):
				dons[k] = d.dons[k]
		# Un niveau rapporte plus de points de schéma qu'avant : la différence est rendue.
		var total := 0
		for n in range(2, niveau + 1):
			total += Schemas.points_du_niveau(n)
		for k: String in connus:
			total -= Schemas.fiche(k).points
		savoir = maxi(savoir, total)
	else:
		reprend_l_ancien(d)
	applique()
	change.emit()


## Une partie d'avant la version 14 : l'expérience est gardée, les points sont à replacer dans les nouvelles compétences.
func reprend_l_ancien(d: Dictionary) -> void:
	var total: float = d.xp
	for n in range(1, int(d.niveau)):
		total += 40.0 + 20.0 * pow(n, 1.28)
	niveau = 1
	xp = total
	points = 0
	savoir = 0
	while xp >= palier(niveau) and niveau < MAXI:
		xp -= palier(niveau)
		niveau += 1
		points += 1
		savoir += Schemas.points_du_niveau(niveau)


## Ce qui est déjà fabriqué ou construit reste connu, sans rien payer.
func connait_deja(choses: Array) -> void:
	for q: String in choses:
		var cle := Schemas.pour(q)
		while cle != "" and not connus.has(cle):
			connus[cle] = true
			cle = Schemas.fiche(cle).get("besoin", "")
