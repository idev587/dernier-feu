class_name Vie
extends Node
## Le corps du joueur : santé, endurance, faim, soif, oxygène et torpeur. Tout part sur 100, les compétences montent le maximum.

signal blesse(combien: float, cause: String)
signal mort(cause: String)
signal s_endort
signal effets_changes                   # un bienfait commence ou s'arrête

const DUREE_FAIM := 19.0 * 60.0         # secondes pour passer de 100 à 0, en marchant
const DUREE_SOIF := 16.0 * 60.0
const COURIR_COUTE := 1.7               # en courant, on a faim et soif plus vite
const ENDURANCE_COURSE := 4.6           # par seconde
const ENDURANCE_SAUT := 5.0
const REPOS := 15.0                     # endurance retrouvée par seconde
const GUERIT := 0.55                    # santé par seconde, quand on a bien mangé et bien bu
const AFFAME := 1.1                     # santé perdue par seconde le ventre vide (pareil pour la soif)

const SOUFFLE := 2.4                    # oxygène perdu par seconde sous l'eau (100 : une quarantaine de secondes)
const NOYADE := 9.0                     # santé perdue par seconde quand il n'y en a plus
const REVEIL := 0.55                    # torpeur qui s'en va par seconde

const CHUTE_SANS_MAL := 11.5            # vitesse (m/s) à l'arrivée au sol : jusqu'à 3,7 m de haut, on n'a rien
const CHUTE_MORTELLE := 25.0            # environ 17 m

var sante := 100.0
var endurance := 100.0
var faim := 100.0
var soif := 100.0

var oxygene := 100.0
var torpeur := 0.0                      # à 100, on s'endort

var sante_max := 100.0
var endurance_max := 100.0
var oxygene_max := 100.0
var faim_max := 100.0
var soif_max := 100.0
var resistance := 1.0                   # les chutes, la noyade et la torpeur font moins mal
var appetit := 1.0                      # ce qu'on porte : on a faim et soif moins vite, l'air dure plus longtemps, on tombe mieux
var gorge := 1.0
var poumons := 1.0
var chutes := 1.0
var sous_l_eau := false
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
			effets_changes.emit()
	var court := joueur.en_course and joueur.monture == null and joueur.vitesse_au_sol() > Personnage.MARCHE
	var effort := COURIR_COUTE if court or joueur.nage else 1.0
	faim = maxf(faim - 100.0 / DUREE_FAIM * effort * appetit * delta, 0.0)
	soif = maxf(soif - 100.0 / DUREE_SOIF * effort * gorge * delta, 0.0)

	# Sous l'eau, on retient son souffle ; à l'air, il revient vite.
	sous_l_eau = joueur.profondeur > Vue.YEUX + 0.06 and joueur.nage
	if sous_l_eau:
		oxygene = maxf(oxygene - SOUFFLE * poumons * (0.25 if effets.has("poumons") else 1.0) * delta, 0.0)
		if oxygene <= 0.0:
			perd(NOYADE * resistance * delta, "noyade")
	else:
		oxygene = minf(oxygene + 45.0 * delta, oxygene_max)

	torpeur = maxf(torpeur - REVEIL * delta, 0.0)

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
	var utile: bool = f.get("faim", 0.0) > 0.0 and faim < faim_max - 1.0 or f.get("soif", 0.0) > 0.0 and soif < soif_max - 1.0 or f.get("vie", 0.0) > 0.0 and sante < sante_max - 1.0 or f.has("effet") or f.has("torpeur")
	if not vivant or not utile:
		return false
	faim = clampf(faim + f.get("faim", 0.0), 0.0, faim_max)
	soif = clampf(soif + f.get("soif", 0.0), 0.0, soif_max)
	sante = minf(sante + f.get("vie", 0.0), sante_max)
	if f.has("effet"):
		effets[f.effet[0]] = f.effet[1]
		effets_changes.emit()
	if f.has("torpeur"):
		engourdit(f.torpeur)
	if f.has("endurance"):
		endurance = minf(endurance + f.endurance, endurance_max)
	return true


## La torpeur monte (narcotique, baies noires) ou descend (stimulant). À 100, on s'endort sur place.
func engourdit(combien: float) -> void:
	torpeur = clampf(torpeur + combien * (resistance if combien > 0.0 else 1.0), 0.0, 100.0)
	if torpeur >= 100.0:
		torpeur = 0.0
		s_endort.emit()


func boit(combien: float) -> void:
	soif = minf(soif + combien, soif_max)


## On revient à la vie, un peu affaibli.
func renait() -> void:
	sante = sante_max
	endurance = endurance_max
	effets.clear()
	effets_changes.emit()
	oxygene = oxygene_max
	torpeur = 0.0
	faim = faim_max * 0.6
	soif = soif_max * 0.6
	essouffle = false
	vivant = true


func _atterri(vitesse: float) -> void:
	if joueur.profondeur > 0.8 or vitesse < CHUTE_SANS_MAL or effets.has("plume"):
		return
	if joueur.monture != null:
		vitesse = lerpf(CHUTE_SANS_MAL, vitesse, 0.5)
	perd((vitesse - CHUTE_SANS_MAL) / (CHUTE_MORTELLE - CHUTE_SANS_MAL) * 100.0 * resistance * chutes, "chute")


# ---------------------------------------------------------------- pour la sauvegarde
func donnees() -> Dictionary:
	return {"sante": sante, "endurance": endurance, "faim": faim, "soif": soif, "oxygene": oxygene, "torpeur": torpeur, "effets": effets}


func reprend(d: Dictionary) -> void:
	sante = d.sante
	endurance = d.endurance
	faim = d.faim
	soif = d.soif
	oxygene = d.get("oxygene", oxygene_max)
	torpeur = d.get("torpeur", 0.0)
	effets = d.get("effets", {})
