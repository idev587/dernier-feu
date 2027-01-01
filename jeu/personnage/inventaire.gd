class_name Inventaire
extends Node
## Ce que le joueur possède : son sac (les 9 premières cases sont la barre du bas), l'objet en main et ce qu'il fabrique.

signal change(quoi: String, de_plus: int, total: int)       # on vient de gagner ou de dépenser quelque chose
signal en_main(quoi: String)                                # l'outil tenu n'est plus le même
signal casse(quoi: String)                                  # l'outil s'est usé jusqu'au bout
signal plein
signal fabriquee(quoi: String, qualite: int)
signal habille                          # on a mis ou enlevé un habit
signal deborde(quoi: String, combien: int)                  # pas de place pour quelque chose qu'on a payé ou récolté

const BARRE := 9
const CASES := 45

var sac := Sac.new(CASES)
var choisi := -1                        # la case de la barre qu'on tient en main (-1 : mains vides)
var file: Array = []                    # ce qui est en train d'être fabriqué : {"recette", "reste"}
var coffres: Array[Sac] = []            # les coffres tout près : on peut se servir dedans pour fabriquer et construire
var poids := 0.0
var poids_max := 120.0
var adresse := 1.0                      # artisanat : on fabrique plus vite
var epingle := ""                       # ce qu'on veut fabriquer ou construire : son prix reste affiché à l'écran

var habits := {}                        # ce qu'on porte : endroit → l'habit (voir Objets.HABITS)

var _tenu := ""


func _ready() -> void:
	sac.barre = BARRE
	sac.change.connect(verifie_la_main)
	sac.change.connect(func() -> void: poids = sac.poids())


# ---------------------------------------------------------------- gagner et dépenser
## garde : ce qui ne rentre pas n'est pas perdu, on le pose par terre.
func ajoute(quoi: String, combien: int, garde := false) -> void:
	var reste := sac.ajoute(quoi, combien)
	if reste < combien:
		change.emit(quoi, combien - reste, combien_de(quoi))
	if reste > 0:
		plein.emit()
		if garde:
			deborde.emit(quoi, reste)


func combien_de(quoi: String) -> int:
	return sac.combien_de(quoi)


## Dépense des objets. Renvoie faux s'il n'y en a pas assez.
func retire(quoi: String, combien: int) -> bool:
	if not sac.retire(quoi, combien):
		return false
	change.emit(quoi, -combien, combien_de(quoi))
	return true


# ---------------------------------------------------------------- les habits
## Met l'habit de cette case ; celui qu'on portait au même endroit prend sa place dans le sac.
func porte(i: int) -> void:
	var quoi: String = sac.cases[i].quoi
	var ou: String = Objets.HABITS[quoi][0]
	sac.cases[i] = {"quoi": habits[ou], "combien": 1} if habits.has(ou) else null
	habits[ou] = quoi
	habille.emit()
	sac.change.emit()


## Enlève un habit : il retourne dans le sac.
func enleve(ou: String) -> void:
	if not habits.has(ou):
		return
	if not sac.a_de_la_place(habits[ou]):
		plein.emit()
		return
	var quoi: String = habits[ou]
	habits.erase(ou)
	sac.ajoute(quoi, 1)
	habille.emit()


## La somme de ce que donnent nos habits pour cette chose (« poids », « nage »…).
func habit(don: String) -> float:
	var n := 0.0
	for ou: String in habits:
		n += Objets.HABITS[habits[ou]][1].get(don, 0.0)
	return n


# ---------------------------------------------------------------- avec les coffres d'à côté
## Dans le sac et dans les coffres tout près.
func combien_en_tout(quoi: String) -> int:
	var n := sac.combien_de(quoi)
	for c in coffres:
		n += c.combien_de(quoi)
	return n


func a_tout(cout: Dictionary) -> bool:
	for quoi: String in cout:
		if combien_en_tout(quoi) < cout[quoi]:
			return false
	return true


## Combien de fois peut-on payer ce prix ?
func combien_de_fois(cout: Dictionary) -> int:
	var n := 999
	for quoi: String in cout:
		n = mini(n, combien_en_tout(quoi) / int(cout[quoi]))
	return n


## Paie avec le sac d'abord, puis avec les coffres.
func paie(cout: Dictionary) -> bool:
	if not a_tout(cout):
		return false
	for quoi: String in cout:
		var reste: int = cout[quoi]
		for s: Sac in [sac] + coffres:
			var n := mini(s.combien_de(quoi), reste)
			if n > 0:
				s.retire(quoi, n)
				reste -= n
	return true


# ---------------------------------------------------------------- l'objet en main
func case_en_main() -> Variant:
	return sac.cases[choisi] if choisi >= 0 else null


## Un outil de meilleure qualité rapporte plus.
func rendement() -> float:
	var c = case_en_main()
	return Objets.QUALITES[c.get("q", 0)][1] if c != null else 1.0


## L'outil tenu, ou "" si les mains sont vides.
func outil() -> String:
	var c = case_en_main()
	return c.quoi if c != null and Objets.genre(c.quoi) == Objets.Genre.OUTIL else ""


func choisit(i: int) -> void:
	choisi = -1 if i == choisi else i
	verifie_la_main()
	sac.change.emit()


func verifie_la_main() -> void:
	var o := outil()
	if o != _tenu:
		_tenu = o
		en_main.emit(o)


## Un coup de plus : l'outil s'use, et finit par casser.
func use() -> void:
	var c = case_en_main()
	if c == null or not c.has("etat") or not Objets.fiche(c.quoi).has("usure"):
		return
	c.etat -= 1
	if c.etat <= 0:
		var quoi: String = c.quoi
		sac.cases[choisi] = null
		casse.emit(quoi)
	sac.change.emit()


# ---------------------------------------------------------------- fabriquer
## Paie les matériaux et met l'objet en fabrication.
func fabrique(recette: Dictionary) -> bool:
	if not paie(recette.cout):
		return false
	file.append({"recette": recette, "reste": recette.duree / adresse})
	return true


func _process(delta: float) -> void:
	if file.is_empty():
		return
	file[0].reste -= delta
	if file[0].reste <= 0.0:
		var r: Dictionary = file.pop_front().recette
		Sons.joue_ici(self, "pop_" + Objets.matiere(r.quoi), 5.0)
		var n: int = r.get("combien", 1)
		var q := 0
		if Objets.fiche(r.quoi).has("usure") and r.quoi != "flambeau":
			q = Objets.tire_une_qualite(roundi((adresse - 1.0) * 10.0))
			var reste := sac.ajoute(r.quoi, 1, -1, q)
			if reste > 0:
				plein.emit()
				deborde.emit(r.quoi, 1)
			else:
				change.emit(r.quoi, 1, combien_de(r.quoi))
		else:
			ajoute(r.quoi, n, true)
		fabriquee.emit(r.quoi, q)
