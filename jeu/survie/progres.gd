class_name Progres
extends Node
## Les niveaux, les points à dépenser et les défis. Tout ce que fait le joueur passe par Partie.a_fait, qui prévient ici.

const MAXI := 50

# Ce qu'on améliore avec ses points : [titre, ce que donne un point, maximum]
const DONS := {
	"sante": ["Santé", "+10 de santé", 10],
	"souffle": ["Endurance", "+10 d'endurance", 10],
	"estomac": ["Estomac", "faim et soif 6 % plus lentes", 10],
	"recolte": ["Récolte", "+10 % sur tout ce qu'on ramasse", 10],
	"vitesse": ["Vitesse", "+2 % de vitesse", 10],
}

# L'expérience que donne chaque chose. « fabriquer » et « construire » dépendent du prix.
const GAINS := {"bois": 2.0, "arbre": 10.0, "roc": 7.0, "pierre": 0.6, "silex": 0.6, "plante": 1.2, "minerai": 4.0, "manger": 1.0, "planter": 6.0, "semer": 3.0, "arroser": 1.0,
	"recolter": 12.0, "lieu": 70.0, "nuit": 30.0, "balise": 90.0, "carnet": 70.0, "lingot": 5.0, "plat": 9.0}

# clé → [nom, ce qu'il faut faire, les trois paliers]
const DEFIS := [
	["arbre", "Bûcheron", "Abattre %d arbres", [5, 30, 120]],
	["roc", "Carrier", "Casser %d rochers", [3, 25, 100]],
	["plante", "Cueilleur", "Cueillir %d plantes", [50, 400, 2000]],
	["recolter", "Fermier", "Faire %d récoltes", [3, 25, 100]],
	["construire", "Bâtisseur", "Poser %d pièces", [10, 80, 300]],
	["fabriquer", "Artisan", "Fabriquer %d objets", [5, 30, 120]],
	["lingot", "Forgeron", "Fondre %d lingots", [4, 40, 200]],
	["plat", "Cuisinier", "Cuisiner %d plats", [3, 25, 100]],
	["manger", "Gourmand", "Manger %d fois", [15, 80, 300]],
	["planter", "Forestier", "Planter %d arbres", [3, 20, 80]],
	["lieu", "Explorateur", "Découvrir %d lieux", [4, 10, 17]],
	["km", "Marcheur", "Parcourir %d km", [2, 15, 60]],
	["nuit", "Survivant", "Vivre %d nuits", [1, 7, 30]],
	["balise", "Chasseur de colis", "Ouvrir %d colis", [1, 8, 30]],
	["carnet", "Curieux", "Lire %d carnets", [2, 6, 12]],
]
const PRIX := [80.0, 300.0, 1000.0]     # l'expérience de chaque palier

signal monte(niveau: int)
signal defi(nom: String, palier: int)
signal change

var partie: Partie
var niveau := 1
var xp := 0.0                           # depuis le début du niveau
var points := 0
var dons := {}
var compte := {}                        # combien de fois chaque chose a été faite
var _avant := Vector3.INF


func _ready() -> void:
	name = "Progres"
	for d: String in DONS:
		dons[d] = dons.get(d, 0)
	applique()


## Ce qu'il faut pour passer au niveau suivant.
static func palier(n: int) -> float:
	return 40.0 + 20.0 * pow(n, 1.28)


func a_fait(quoi: String, combien := 1, prix := 0.0) -> void:
	var gain: float = GAINS.get(quoi, 0.0) * combien
	if quoi in ["fabriquer", "construire"]:
		gain = clampf(prix * 0.35, 2.0, 24.0)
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
	xp += combien * (1.5 if partie.vie.effets.has("savoir") else 1.0)
	var avant := niveau
	while xp >= palier(niveau) and niveau < MAXI:
		xp -= palier(niveau)
		niveau += 1
		points += 1
	if niveau != avant:
		monte.emit(niveau)
	change.emit()


func depense(don: String) -> bool:
	if points <= 0 or dons[don] >= DONS[don][2]:
		return false
	points -= 1
	dons[don] += 1
	applique()
	change.emit()
	return true


## Les points deviennent de vrais avantages.
func applique() -> void:
	var v := partie.vie
	var avant := v.sante_max
	v.sante_max = 100.0 + 10.0 * dons.get("sante", 0)
	v.sante += maxf(v.sante_max - avant, 0.0)
	v.endurance_max = 100.0 + 10.0 * dons.get("souffle", 0)
	v.appetit = pow(0.94, dons.get("estomac", 0))
	partie.joueur.rapide = 1.0 + 0.02 * dons.get("vitesse", 0)


## Combien on ramasse en plus (points et bons repas).
func recolte() -> float:
	return 1.0 + 0.10 * dons.get("recolte", 0) + (0.35 if partie.vie.effets.has("recolte") else 0.0)


## Arrondi au hasard : +10 % sur 2 planches donne parfois 3.
func plus(combien: float) -> int:
	var v := combien * recolte()
	return int(v) + (1 if randf() < fmod(v, 1.0) else 0)


## Ce qui se débloque à ce niveau : les noms à annoncer.
static func nouveautes(n: int) -> Array[String]:
	var l: Array[String] = []
	for r: Dictionary in Recettes.LISTE:
		if r.get("niveau", 1) == n:
			l.append(Objets.nom(r.quoi))
	for q: String in Pieces.ORDRE:
		if Pieces.FICHES[q].get("niveau", 1) == n:
			l.append(Pieces.nom(q))
	return l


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


func donnees() -> Dictionary:
	return {"niveau": niveau, "xp": xp, "points": points, "dons": dons, "compte": compte}


func reprend(d: Dictionary) -> void:
	niveau = d.niveau
	xp = d.xp
	points = d.points
	for k: String in d.dons:
		if DONS.has(k):
			dons[k] = d.dons[k]
	compte = d.compte
	applique()
	change.emit()
