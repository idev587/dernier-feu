class_name Sac
extends RefCounted
## Des cases où ranger des objets : le sac du joueur, un coffre, ou ce qui reste après une mort.
##
## Une case vide vaut null. Sinon : {"quoi": "planche", "combien": 12}, et pour un outil "etat" (coups qui restent, ou gorgées d'eau)
## et parfois "q" (sa qualité, voir Objets.QUALITES).

signal change

var cases: Array = []
var barre := 0                          # les premières cases sont une barre d'outils : le reste va d'abord derrière


func _init(combien := 45) -> void:
	cases.resize(combien)


## Range des objets. Rend ce qui n'a pas trouvé de place.
func ajoute(quoi: String, combien: int, etat := -1, q := 0) -> int:
	var pile := Objets.pile(quoi)

	# D'abord compléter les piles déjà commencées.
	if pile > 1:
		for c in cases:
			if c != null and c.quoi == quoi and combien > 0:
				var place := mini(pile - c.combien, combien)
				if place > 0:
					c.combien += place
					combien -= place

	# Ensuite remplir des cases vides. Les outils vont dans la barre, les matériaux et la nourriture dans le sac.
	var ordre := range(cases.size())
	if Objets.genre(quoi) != Objets.Genre.OUTIL:
		ordre = range(barre, cases.size()) + range(barre)
	for i: int in ordre:
		if combien <= 0:
			break
		if cases[i] == null:
			var ici := mini(pile, combien)
			cases[i] = {"quoi": quoi, "combien": ici}
			if Objets.genre(quoi) == Objets.Genre.OUTIL:
				cases[i].etat = etat if etat >= 0 else int(Objets.fiche(quoi).get("usure", 0) * Objets.QUALITES[q][1])
				if q > 0:
					cases[i].q = q
			elif etat >= 0:                                # une caisse avec sa bête, un œuf fécondé : lequel est-ce ?
				cases[i].etat = etat
			combien -= ici
	change.emit()
	return combien


func combien_de(quoi: String) -> int:
	var n := 0
	for c in cases:
		if c != null and est(c.quoi, quoi):
			n += c.combien
	return n


func poids() -> float:
	var n := 0.0
	for c in cases:
		if c != null:
			n += Objets.poids(c.quoi) * c.combien
	return n


## « baies » veut dire : n'importe lesquelles.
static func est(objet: String, voulu: String) -> bool:
	return objet == voulu or voulu == "baies" and objet.begins_with("baie_") or voulu == "moisi" and objet in ["viande_avariee", "champignon"]


func a_tout(cout: Dictionary) -> bool:
	for quoi: String in cout:
		if combien_de(quoi) < cout[quoi]:
			return false
	return true


## Retire des objets, en commençant par la fin du sac. Faux s'il n'y en a pas assez (rien n'est alors retiré).
func retire(quoi: String, combien: int) -> bool:
	if combien_de(quoi) < combien:
		return false
	for i in range(cases.size() - 1, -1, -1):
		var c = cases[i]
		if c == null or not est(c.quoi, quoi) or combien <= 0:
			continue
		var ici := mini(c.combien, combien)
		c.combien -= ici
		combien -= ici
		if c.combien <= 0:
			cases[i] = null
	change.emit()
	return true


func paie(cout: Dictionary) -> bool:
	if not a_tout(cout):
		return false
	for quoi: String in cout:
		retire(quoi, cout[quoi])
	return true


## Reste-t-il de la place pour au moins un de ces objets ?
func a_de_la_place(quoi: String) -> bool:
	for c in cases:
		if c == null or c.quoi == quoi and c.combien < Objets.pile(quoi):
			return true
	return false


func est_vide() -> bool:
	return cases.all(func(c: Variant) -> bool: return c == null)


## Range tout : les mêmes objets ensemble, dans l'ordre du catalogue. debut : on ne touche pas aux cases d'avant (la barre).
func trie(debut := 0) -> void:
	var l := cases.slice(debut).filter(func(c: Variant) -> bool: return c != null)
	var ordre := Objets.FICHES.keys()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var i: int = ordre.find(a.quoi) if a.quoi in ordre else 999
		var j: int = ordre.find(b.quoi) if b.quoi in ordre else 999
		return a.quoi < b.quoi if i == j and a.quoi != b.quoi else i < j)
	for i in range(debut, cases.size()):
		cases[i] = null
	var barre_ := barre
	for c: Dictionary in l:
		if Objets.pile(c.quoi) == 1:                    # un outil garde son usure
			cases[cases.find(null, debut)] = c
			continue
		barre = debut
		var reste: int = c.combien
		for i in range(debut, cases.size()):
			if reste > 0 and cases[i] != null and cases[i].quoi == c.quoi:
				var n := mini(Objets.pile(c.quoi) - cases[i].combien, reste)
				cases[i].combien += n
				reste -= n
		if reste > 0:
			cases[cases.find(null, debut)] = {"quoi": c.quoi, "combien": reste}
	barre = barre_
	change.emit()


func enleve_de(i: int, combien := 1) -> void:
	if cases[i] == null:
		return
	cases[i].combien -= combien
	if cases[i].combien <= 0:
		cases[i] = null
	change.emit()


## Glisse une case sur une autre : les piles pareilles s'additionnent, les autres s'échangent. moitie : on n'en prend que la moitié.
func deplace(i: int, vers: Sac, j: int, moitie := false) -> void:
	var a = cases[i]
	var b = vers.cases[j]
	if a == null or vers == self and i == j:
		return
	if b != null and b.quoi == a.quoi and Objets.pile(a.quoi) > 1:
		var n := mini(Objets.pile(a.quoi) - b.combien, ceili(a.combien / 2.0) if moitie else a.combien)
		b.combien += n
		a.combien -= n
		if a.combien <= 0:
			cases[i] = null
	elif b == null and moitie and a.combien > 1:
		var n: int = a.combien / 2
		vers.cases[j] = {"quoi": a.quoi, "combien": n}
		a.combien -= n
	else:
		cases[i] = b
		vers.cases[j] = a
	change.emit()
	if vers != self:
		vers.change.emit()


## Envoie toute une case dans un autre sac (Maj + clic).
func envoie(i: int, vers: Sac) -> void:
	var a = cases[i]
	if a == null:
		return
	var reste := vers.ajoute(a.quoi, a.combien, a.get("etat", -1), a.get("q", 0))
	if reste <= 0:
		cases[i] = null
	else:
		a.combien = reste
	change.emit()


# ---------------------------------------------------------------- pour la sauvegarde
func donnees() -> Array:
	return cases.duplicate(true)


func reprend(d: Array) -> void:
	for i in cases.size():
		cases[i] = d[i].duplicate() if i < d.size() and d[i] != null else null
	change.emit()
