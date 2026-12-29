class_name Inventaire
extends Node
## Ce que le joueur possède. Les objets pareils s'accumulent.

signal change(quoi: String, de_plus: int, total: int)

const NOMS := {"planche": "Planches de bois"}

var contenu := {}


func ajoute(quoi: String, combien: int) -> void:
	contenu[quoi] = combien_de(quoi) + combien
	change.emit(quoi, combien, contenu[quoi])


func combien_de(quoi: String) -> int:
	return contenu.get(quoi, 0)


## Dépense des objets (pour construire, plus tard). Renvoie faux s'il n'y en a pas assez.
func retire(quoi: String, combien: int) -> bool:
	if combien_de(quoi) < combien:
		return false
	contenu[quoi] -= combien
	change.emit(quoi, -combien, contenu[quoi])
	return true
