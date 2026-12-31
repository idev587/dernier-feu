class_name Inventaire
extends Node
## Ce que le joueur possède : son sac (les 9 premières cases sont la barre du bas), l'objet en main et ce qu'il fabrique.

signal change(quoi: String, de_plus: int, total: int)       # on vient de gagner ou de dépenser quelque chose
signal en_main(quoi: String)                                # l'outil tenu n'est plus le même
signal casse(quoi: String)                                  # l'outil s'est usé jusqu'au bout
signal plein
signal fabriquee(quoi: String)
signal deborde(quoi: String, combien: int)                  # pas de place pour quelque chose qu'on a payé ou récolté

const BARRE := 9
const CASES := 45

var sac := Sac.new(CASES)
var choisi := -1                        # la case de la barre qu'on tient en main (-1 : mains vides)
var file: Array = []                    # ce qui est en train d'être fabriqué : {"recette", "reste", "vers"}

var _tenu := ""


func _ready() -> void:
	sac.barre = BARRE
	sac.change.connect(verifie_la_main)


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


# ---------------------------------------------------------------- l'objet en main
func case_en_main() -> Variant:
	return sac.cases[choisi] if choisi >= 0 else null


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
	if c == null or not c.has("etat") or Objets.famille(c.quoi) == "seau":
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
	if not sac.paie(recette.cout):
		return false
	file.append({"recette": recette, "reste": recette.duree})
	return true


func _process(delta: float) -> void:
	if file.is_empty():
		return
	file[0].reste -= delta
	if file[0].reste <= 0.0:
		var r: Dictionary = file.pop_front().recette
		Sons.joue_ici(self, "fini", -10.0)
		ajoute(r.quoi, 1, true)
		fabriquee.emit(r.quoi)
