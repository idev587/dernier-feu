class_name Vie
extends Node
## Le corps du joueur : santé, endurance, faim et soif. Tout va de 0 à 100.

signal blesse(combien: float, cause: String)
signal mort(cause: String)

const DUREE_FAIM := 28.0 * 60.0         # secondes pour passer de 100 à 0, en marchant
const DUREE_SOIF := 20.0 * 60.0
const COURIR_COUTE := 1.7               # en courant, on a faim et soif plus vite
const ENDURANCE_COURSE := 4.6           # par seconde
const ENDURANCE_SAUT := 5.0
const REPOS := 15.0                     # endurance retrouvée par seconde
const GUERIT := 0.55                    # santé par seconde, quand on a bien mangé et bien bu
const AFFAME := 1.1                     # santé perdue par seconde le ventre vide (pareil pour la soif)

const CHUTE_SANS_MAL := 11.5            # vitesse (m/s) à l'arrivée au sol : jusqu'à 3,7 m de haut, on n'a rien
const CHUTE_MORTELLE := 25.0            # environ 17 m

var sante := 100.0
var endurance := 100.0
var faim := 100.0
var soif := 100.0

var sante_max := 100.0
var endurance_max := 100.0
var appetit := 1.0                      # à quelle vitesse la faim et la soif viennent
var effets := {}                        # les bienfaits d'un bon repas : nom → secondes qui restent

var essouffle := false                  # endurance vidée : il faut souffler un peu avant de courir encore
var vivant := true
static var invincible := false          # pour les essais : ni fatigue ni blessure

var _attend := 0.0

@onready var joueur: Personnage = get_parent()


func _ready() -> void:
	joueur.atterri.connect(_atterri)
	joueur.saute.connect(func() -> void: depense(ENDURANCE_SAUT))


func _process(delta: float) -> void:
	if not vivant:
		return
	for e: String in effets.keys():
		effets[e] -= delta
		if effets[e] <= 0.0:
			effets.erase(e)
	var court := joueur.en_course and joueur.vitesse_au_sol() > Personnage.MARCHE
	var effort := COURIR_COUTE if court or joueur.nage else 1.0
	faim = maxf(faim - 100.0 / DUREE_FAIM * effort * appetit * delta, 0.0)
	soif = maxf(soif - 100.0 / DUREE_SOIF * effort * appetit * delta, 0.0)

	# L'endurance : on la dépense en courant, elle revient dès qu'on souffle.
	if court:
		if not effets.has("souffle"):
			depense(ENDURANCE_COURSE * delta)
	else:
		_attend -= delta
		if _attend <= 0.0:
			endurance = minf(endurance + REPOS * (0.45 if minf(faim, soif) < 12.0 else 1.0) * delta, endurance_max)
	if endurance <= 0.5:
		essouffle = true
	elif endurance > 22.0:
		essouffle = false

	# La santé remonte quand on a mangé et bu, et baisse quand un des deux est à zéro.
	if faim <= 0.0:
		perd(AFFAME * delta, "faim")
	if soif <= 0.0:
		perd(AFFAME * delta, "soif")
	if faim > 25.0 and soif > 25.0:
		sante = minf(sante + GUERIT * (5.0 if effets.has("soin") else 1.0) * delta, sante_max)


func depense(combien: float) -> void:
	if invincible:
		return
	endurance = maxf(endurance - combien, 0.0)
	_attend = 0.9


func perd(combien: float, cause: String) -> void:
	if not vivant or invincible or combien <= 0.0:
		return
	sante -= combien
	blesse.emit(combien, cause)
	if sante <= 0.0:
		sante = 0.0
		vivant = false
		mort.emit(cause)


## Mange ou boit. Rend faux si ça ne servirait à rien.
func avale(quoi: String) -> bool:
	var f := Objets.fiche(quoi)
	var utile: bool = f.get("faim", 0.0) > 0.0 and faim < 99.0 or f.get("soif", 0.0) > 0.0 and soif < 99.0 or f.get("vie", 0.0) > 0.0 and sante < sante_max - 1.0 or f.has("effet")
	if not vivant or not utile:
		return false
	faim = minf(faim + f.get("faim", 0.0), 100.0)
	soif = minf(soif + f.get("soif", 0.0), 100.0)
	sante = minf(sante + f.get("vie", 0.0), sante_max)
	if f.has("effet"):
		effets[f.effet[0]] = f.effet[1]
	return true


func boit(combien: float) -> void:
	soif = minf(soif + combien, 100.0)


## On revient à la vie, un peu affaibli.
func renait() -> void:
	sante = sante_max
	endurance = endurance_max
	effets.clear()
	faim = 60.0
	soif = 60.0
	essouffle = false
	vivant = true


func _atterri(vitesse: float) -> void:
	if joueur.profondeur > 0.8 or vitesse < CHUTE_SANS_MAL:
		return
	perd((vitesse - CHUTE_SANS_MAL) / (CHUTE_MORTELLE - CHUTE_SANS_MAL) * 100.0, "chute")


# ---------------------------------------------------------------- pour la sauvegarde
func donnees() -> Dictionary:
	return {"sante": sante, "endurance": endurance, "faim": faim, "soif": soif, "effets": effets}


func reprend(d: Dictionary) -> void:
	sante = d.sante
	endurance = d.endurance
	faim = d.faim
	soif = d.soif
	effets = d.get("effets", {})
