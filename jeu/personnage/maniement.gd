class_name Maniement
extends RefCounted
## Comment on tient chaque outil, et comment il bouge.
##
## Ici, c'est l'outil qui mène : on décide par où passe le manche, puis bras.gd pose les mains dessus, exactement.
## La hache et la pioche se tiennent à deux mains : la gauche reste au bout du manche, la droite glisse vers elle en frappant.
##
## Tout est vu par les yeux (x à droite, y en haut, -z devant), en mètres.
## Sur le modèle d'un outil, le manche monte le long de Y et la lame regarde vers -Z.

const A_DEUX_MAINS := ["hache", "pioche", "pelle", "lance", "massue", "arc", "arbalete"]
const GAUCHE := -0.145                  # où se tient la main gauche sur le manche

## La cadence d'un coup, et le moment où il touche (en secondes, pour un outil en pierre).
const CADENCE := 0.84
const TEMPS := {"hache": 0.38, "pioche": 0.39, "pelle": 0.40, "lance": 0.30, "massue": 0.40, "epee": 0.24, "bolas": 0.34, "faucille": 0.30, "flambeau": 0.33}
const CHAMPS := ["base", "manche", "lame", "mains", "corps"]
static var entrain := 1.0               # une bonne série : les coups vont un peu plus vite
const ALLONGE := 0.20                   # de combien la corde de l'arc recule
const ABATTRE := 0.11                   # du haut de l'élan jusqu'au choc
const DEGAGER := 0.21                   # du choc jusqu'au moment où on peut relancer un coup


## Où est l'outil à un moment donné.
class Pose:
	var base: Vector3                   # la main du bout du manche (ou la seule main)
	var manche: Vector3                 # du bout du manche vers la tête de l'outil
	var lame: Vector3                   # vers où regarde la lame
	var mains: Vector3                  # x : où est la main droite sur le manche, y : la gauche le tient (0 à 1), z : coudes écartés
	var corps: Vector3                  # la tête accompagne le geste, en degrés : x hoche, y tourne, z penche

	func _init(base_: Vector3, manche_: Vector3, lame_: Vector3, mains_ := Vector3.ZERO, corps_ := Vector3.ZERO) -> void:
		base = base_
		manche = manche_.normalized()
		lame = (lame_ - manche * lame_.dot(manche)).normalized()
		mains = mains_
		corps = corps_

	func melange(b: Pose, k: float) -> Pose:
		return Pose.new(base.lerp(b.base, k), manche.lerp(b.manche, k), lame.lerp(b.lame, k), mains.lerp(b.mains, k), corps.lerp(b.corps, k))

	func decale(ou: Vector3) -> Pose:
		return Pose.new(base + ou, manche, lame, mains, corps)

	## La place du modèle. appui : à quelle hauteur du manche se trouve « base ».
	func place(appui: float) -> Transform3D:
		var z := -lame
		return Transform3D(Basis(manche.cross(z), manche, z), base - manche * appui)


class Cle:
	var t: float
	var pose: Pose
	var choc: bool                      # l'outil arrive à pleine vitesse et s'arrête net

	func _init(t_: float, pose_: Pose, choc_ := false) -> void:
		t = t_
		pose = pose_
		choc = choc_


var outil := ""                         # l'outil qu'on voit ("" : aucun)
var famille := ""
var a_deux := false
var place := Transform3D.IDENTITY       # le résultat : où est le modèle
var droite := 0.0                       # où est la main droite sur le manche
var gauche := 0.0                       # 1 : la main gauche tient le manche
var coudes := 0.0
var vise := 0.0                         # clic droit : on vise, ou on se met en garde
var bande := 0.0                        # la corde de l'arc : 0 au repos, 1 tendue
var _recul := 0.0
var _revers := false                    # l'épée frappe d'un côté, puis de l'autre
var corps := Vector3.ZERO
var range_ := false                     # il est en train de disparaître sous l'écran

var _geste: Array[Cle] = []
var _t := 0.0
var _fin := 0.0                         # le geste rend la main à la pose normale à partir de là
var _duree := 0.0
var _vite := 1.0
var _choc := -1.0                       # le moment du choc dans le geste (-1 : il ne tape dans rien)
var _pose: Pose                         # la dernière pose, sans les balancements
var _d_ou: Pose                         # le coup en cours : la pose d'où il est parti, sa variante, et quand il touche
var _au_hasard := 0.0
var _contact := 0.0
var _elan := {}                         # à quelle vitesse bouge chaque partie de la pose : un geste repart sans à-coup
var _depart := {}                       # l'élan qu'on avait en commençant ce geste
var _mou := Vector3.ZERO                # l'outil est lourd : il suit le regard avec un peu de retard (ressort)
var _mou_vitesse := Vector3.ZERO
var _temps := 0.0


# ---------------------------------------------------------------- les poses de tous les jours
static func p(base: Vector3, manche: Vector3, lame: Vector3, droite_ := 0.0, corps_ := Vector3.ZERO, gauche_ := 1.0, coudes_ := 0.35) -> Pose:
	return Pose.new(base, manche, lame, Vector3(droite_, gauche_, coudes_), corps_)


## Debout, sans rien faire.
func repos() -> Pose:
	match famille:
		"hache": return p(Vector3(-0.080, -0.190, -0.435), Vector3(0.72, 0.60, -0.34), Vector3(-0.66, 0.40, -0.63), 0.085)
		"pelle": return p(Vector3(-0.100, -0.205, -0.430), Vector3(0.66, 0.55, -0.50), Vector3(-0.25, 0.10, -0.96), 0.150)
		"pioche": return p(Vector3(-0.080, -0.190, -0.435), Vector3(0.72, 0.60, -0.34), Vector3(-0.25, 0.10, -0.96), 0.085)
		"lance": return p(Vector3(0.080, -0.180, -0.580), Vector3(-0.265, 0.180, -0.947), Vector3(-0.1, 0.98, 0.16), -0.505)
		"massue": return p(Vector3(-0.080, -0.190, -0.435), Vector3(0.72, 0.62, -0.31), Vector3(-0.50, 0.40, -0.75), 0.095)
		"epee": return p(Vector3(0.205, -0.210, -0.455), Vector3(-0.34, 0.84, -0.42), Vector3(-0.62, -0.50, -0.60))
		"bolas": return p(Vector3(0.235, -0.110, -0.500), Vector3(0.0, 1.0, 0.05), Vector3(-0.2, 0.0, -0.98))
		"arc": return p(Vector3(-0.190, -0.215, -0.480), Vector3(0.66, 0.72, -0.20), Vector3(0.04, 0.24, -0.97), GAUCHE, Vector3.ZERO, 1.0, 0.20)
		"arbalete": return p(Vector3(0.120, -0.205, -0.330), Vector3(-0.12, 0.98, 0.16), Vector3(-0.22, 0.13, -0.97), 0.0, Vector3.ZERO, 1.0, 0.25)
		"faucille": return p(Vector3(0.200, -0.185, -0.440), Vector3(-0.10, 0.90, -0.42), Vector3(-0.80, -0.25, -0.55))
		"flambeau": return p(Vector3(0.262, -0.240, -0.500), Vector3(0.06, 0.96, -0.28), Vector3(-0.40, -0.10, -0.91))
		"lampe": return p(Vector3(0.235, 0.010, -0.560), Vector3(-1.0, 0.04, -0.16), Vector3(-0.16, -0.05, -0.98))
		"longue_vue": return p(Vector3(0.205, -0.200, -0.430), Vector3(-0.16, 0.80, -0.58), Vector3(-0.60, -0.40, -0.68))
		"arrosoir": return p(Vector3(0.190, -0.165, -0.400), Vector3(-0.05, 0.98, -0.18), Vector3(-0.22, -0.16, -0.96))
	return p(Vector3(0.175, -0.095, -0.500), Vector3(-1.0, 0.04, -0.16), Vector3(-0.16, -0.05, -0.98))


## Clic droit : l'œil le long de la flèche, ou l'arme en travers pour parer.
func visee() -> Pose:
	match famille:
		"arc": return p(Vector3(0.010, -0.100, -0.690), Vector3(0.35, 0.935, 0.04), Vector3(-0.17, 0.10, -0.98), GAUCHE, Vector3.ZERO, 1.0, 0.75)
		"arbalete": return p(Vector3(0.0, -0.168, -0.300), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0), 0.0, Vector3.ZERO, 1.0, 0.45)
		"lance": return p(Vector3(-0.170, -0.075, -0.470), Vector3(-0.90, 0.40, -0.15), Vector3(0.0, 0.3, -0.95), -0.505, Vector3.ZERO, 1.0, 0.7)
		"massue": return p(Vector3(-0.190, -0.120, -0.440), Vector3(0.90, 0.40, -0.14), Vector3(0.0, 0.3, -0.95), 0.120, Vector3.ZERO, 1.0, 0.7)
	return p(Vector3(0.165, -0.120, -0.430), Vector3(-0.88, 0.46, -0.12), Vector3(0.28, 0.60, -0.74), 0.0, Vector3.ZERO, 1.0, 0.7)


## Le coup de recul d'un tir.
func recule(force: float) -> void:
	_recul = force


## L'arbalète se baisse, la main gauche ramène la corde, puis elle remonte.
func recharge(duree: float) -> void:
	var r := repos()
	lance([
		Cle.new(0.00, _pose),
		Cle.new(0.24 * duree, p(r.base + Vector3(-0.030, -0.050, 0.030), Vector3(-0.30, 0.92, 0.26), Vector3(-0.30, -0.16, -0.94), 0.0, Vector3(-0.8, 0.2, 0.3), 0.0)),
		Cle.new(0.62 * duree, p(r.base + Vector3(-0.030, -0.066, 0.050), Vector3(-0.32, 0.91, 0.28), Vector3(-0.30, -0.20, -0.93), 0.0, Vector3(-1.0, 0.2, 0.4), 0.0)),
		Cle.new(0.80 * duree, p(r.base + Vector3(0.0, -0.010, 0.0), r.manche, r.lame, 0.0, Vector3(0.3, 0.0, 0.0), 0.8)),
		Cle.new(duree, r),
	], duree)


## Où la main se referme, à côté de l'axe du manche : sur la corde de l'arc, sur la poignée de devant de l'arbalète.
func ecart(main_droite: bool) -> Vector3:
	if famille == "arc" and main_droite:
		return Vector3(0.0, 0.020, 0.172 + bande * ALLONGE)
	if famille == "arbalete" and not main_droite:
		return Vector3(0.0, 0.095, -0.270)
	return Vector3.ZERO


## À quelle hauteur du manche se trouve « base » : la main gauche au bout, sauf pour l'arbalète.
func appui() -> float:
	return GAUCHE if a_deux and famille != "arbalete" else 0.0


## En courant, on porte l'outil plus bas, contre soi.
func course() -> Pose:
	if famille == "lance":
		return p(Vector3(0.060, -0.215, -0.500), Vector3(-0.30, 0.50, -0.81), Vector3(-0.1, 0.9, 0.4), -0.505)
	if famille in ["arc", "arbalete"]:
		var q := repos()
		return Pose.new(q.base + Vector3(-0.010, -0.045, 0.035), q.manche + Vector3(0.10, 0.0, 0.10), q.lame + Vector3(-0.10, -0.25, 0.0), q.mains)
	if a_deux:
		return p(Vector3(-0.150, -0.222, -0.415), Vector3(0.90, 0.40, -0.14), Vector3(-0.35, 0.55, -0.76), 0.100)
	var r := repos()
	return Pose.new(r.base + Vector3(0.030, -0.030, 0.030), r.manche + Vector3(0.06, 0.0, 0.20 if not famille in ["seau", "lampe"] else 0.0), r.lame, r.mains)


# ---------------------------------------------------------------- les gestes
## Sort un outil : il monte du bas de l'écran, et la main gauche vient l'attraper.
func prends(nom: String) -> void:
	outil = nom
	famille = nom if nom in ["arrosoir", "lampe"] else Objets.famille(nom)
	a_deux = famille in A_DEUX_MAINS
	vise = 0.0
	bande = 0.0
	range_ = false
	_vite = 1.0
	_choc = -1.0
	var r := repos()
	if famille in ["lance", "arc", "arbalete"]:
		lance([
			Cle.new(0.00, Pose.new(r.base + Vector3(0.050, -0.420, 0.120), r.manche + Vector3(0.10, -0.5, -0.5), r.lame, r.mains * Vector3(1, 0, 1))),
			Cle.new(0.24, Pose.new(r.base + Vector3(0.012, -0.060, 0.030), r.manche + Vector3(-0.04, 0.10, 0.16), r.lame, r.mains * Vector3(1, 0.4, 1), Vector3(0.5, 0.0, -0.3))),
			Cle.new(0.40, Pose.new(r.base + Vector3(-0.004, 0.012, -0.004), r.manche, r.lame, r.mains)),
			Cle.new(0.56, r),
		], 0.56)
	elif a_deux:
		lance([
			Cle.new(0.00, p(Vector3(0.120, -0.500, -0.250), Vector3(0.45, 0.20, -0.87), Vector3(-0.2, -0.95, -0.2), 0.02, Vector3.ZERO, 0.0)),
			Cle.new(0.15, p(Vector3(0.060, -0.330, -0.370), Vector3(0.16, 0.93, -0.32), Vector3(-0.2, -0.3, -0.93), 0.03, Vector3(0.5, 0.0, -0.4), 0.0)),
			Cle.new(0.29, p(Vector3(-0.045, -0.175, -0.425), Vector3(0.46, 0.88, -0.10), Vector3(-0.2, 0.0, -0.97), 0.05, Vector3(0.7, 0.0, 0.0), 0.35)),
			Cle.new(0.42, p(r.base + Vector3(-0.004, -0.022, 0.004), r.manche + Vector3(0.06, -0.07, 0.0), r.lame, 0.085, Vector3(-0.3, 0.0, 0.0), 1.0)),
			Cle.new(0.62, r),
		], 0.62)
	else:
		lance([
			Cle.new(0.00, p(r.base + Vector3(0.060, -0.330, 0.190), r.manche + Vector3(0.5, -0.6, -0.6), r.lame)),
			Cle.new(0.17, p(r.base + Vector3(0.010, -0.020, 0.030), r.manche + Vector3(-0.10, 0.10, 0.24), r.lame, 0.0, Vector3(0.4, 0.0, -0.3))),
			Cle.new(0.30, p(r.base + Vector3(-0.004, 0.012, -0.006), r.manche + Vector3(0.03, 0.0, -0.08), r.lame)),
			Cle.new(0.46, r),
		], 0.46)


## Range l'outil : il redescend sous l'écran.
func range_le() -> void:
	if range_ or outil == "":
		return
	range_ = true
	_choc = -1.0
	_vite = 1.0
	var d := _pose if _pose else repos()
	lance([
		Cle.new(0.00, d),
		Cle.new(0.15, p(d.base + Vector3(0.060, -0.340, 0.130), d.manche + Vector3(0.10, -0.5, -0.45), d.lame, d.mains.x, Vector3.ZERO, 0.0)),
	], 0.15)


func est_range() -> bool:
	return range_ and _t >= _duree


## Dans combien de temps le coup va toucher. depuis : le temps écoulé depuis que le coup d'avant a touché.
## Quand on garde le bouton enfoncé, l'outil repart dès qu'il est dégagé : il prend un long élan au lieu de revenir au repos.
static func arrive(nom: String, depuis: float) -> float:
	var k := rapidite(nom)
	var c: float = TEMPS.get(Objets.famille(nom), 0.3)
	return maxf(c * k, Frappe.CADENCES.get(nom, CADENCE) / entrain - depuis)


## Quand peut-on relancer un coup, une fois que celui-ci a touché ?
static func degage(nom: String) -> float:
	return DEGAGER * rapidite(nom)


static func rapidite(nom: String) -> float:
	return (Frappe.CADENCES.get(nom, CADENCE) / CADENCE if Objets.famille(nom) in A_DEUX_MAINS else 1.0) / entrain


## Un coup avec l'outil. contact : dans combien de temps il touche. dans_le_vide : rien devant, l'outil passe tout droit.
## pres : la cible est plus près que d'habitude.
func frappe(contact: float, dans_le_vide: bool, pres := 0.0) -> void:
	_d_ou = _pose
	_au_hasard = randf_range(-1.0, 1.0)
	_contact = contact
	prepare_le_coup(dans_le_vide, pres)


## Juste avant d'abattre l'outil : on a pu bouger pendant l'élan, la cible n'est peut-être plus la même. L'élan, lui, ne change pas.
func vise_encore(dans_le_vide: bool, pres := 0.0) -> void:
	var t := _t
	var depart := _depart
	prepare_le_coup(dans_le_vide, pres)
	_t = t
	_depart = depart


func prepare_le_coup(dans_le_vide: bool, pres: float) -> void:
	_vite = 1.0 / rapidite(outil)
	var contact := _contact
	var d := _d_ou
	var r := repos()
	var avance := Vector3(0.0, 0.0, pres)
	var au_hasard := _au_hasard
	var c: float = TEMPS.get(famille, 0.3)
	_choc = -1.0 if dans_le_vide or famille == "faucille" else contact * _vite
	match famille:
		# La pioche monte derrière l'épaule droite. Les mains repartent d'abord, la tête suit avec un temps de retard :
		# c'est ce coup de fouet qui donne la force. Puis elle mord, on fait levier, et elle ressort.
		"pioche":
			var x := au_hasard * 0.022
			var l: Array[Cle] = [
				Cle.new(0.00, d),
				Cle.new(0.12, p(Vector3(-0.030, -0.150, -0.420), Vector3(0.50, 0.85, -0.02), Vector3(-0.2, 0.05, -0.98), 0.115, Vector3(0.6, -0.4, -0.4))),
				Cle.new(0.235, p(Vector3(0.045 + x, -0.045, -0.400), Vector3(0.30 + x * 3.0, 0.66, 0.69), Vector3(-0.1, 0.72, -0.69), 0.125, Vector3(1.7, -0.8, -0.9), 1.0, 0.7)),
				Cle.new(0.28, p(Vector3(0.045 + x, -0.030, -0.435), Vector3(0.27 + x * 3.0, 0.60, 0.75), Vector3(-0.1, 0.75, -0.66), 0.100, Vector3(1.5, -0.6, -0.8), 1.0, 0.8)),
				Cle.new(0.355, p(Vector3(0.022, -0.055, -0.530), Vector3(0.10, 0.98, -0.12), Vector3(0.0, -0.10, -0.99), 0.020, Vector3(-0.2, 0.0, 0.0), 1.0, 0.7)),
			]
			if dans_le_vide:
				l.append(Cle.new(0.39, p(Vector3(0.000, -0.150, -0.560), Vector3(-0.02, 0.45, -0.89), Vector3(0.0, -0.89, -0.45), -0.045, Vector3(-1.6, 0.2, 0.3))))
				l.append(Cle.new(0.47, p(Vector3(-0.030, -0.235, -0.500), Vector3(-0.08, -0.12, -0.99), Vector3(0.0, -0.99, 0.12), -0.040, Vector3(-1.9, 0.3, 0.4))))
				l.append(Cle.new(0.60, p(Vector3(-0.060, -0.260, -0.450), Vector3(0.22, 0.30, -0.93), Vector3(0.0, -0.95, -0.3), 0.010, Vector3(-0.8, 0.1, 0.2))))
			else:
				l.append(Cle.new(0.39, p(Vector3(0.004 + x * 0.4, -0.150, -0.555) + avance, Vector3(-0.01, 0.55, -0.83), Vector3(0.0, -0.83, -0.55), -0.045, Vector3(-1.5, 0.1, 0.2)), true))
				l.append(Cle.new(0.47, p(Vector3(0.004 + x * 0.4, -0.156, -0.560) + avance, Vector3(-0.01, 0.53, -0.85), Vector3(0.0, -0.85, -0.53), -0.045, Vector3(-1.2, 0.1, 0.2))))
				l.append(Cle.new(0.57, p(Vector3(-0.005, -0.200, -0.505) + avance * 0.6, Vector3(0.04, 0.72, -0.69), Vector3(0.0, -0.69, -0.72), -0.020, Vector3(-0.5, 0.0, 0.1))))
			l.append(Cle.new(0.72, p(Vector3(-0.060, -0.222, -0.440), Vector3(0.52, 0.76, -0.38), Vector3(-0.15, -0.20, -0.96), 0.060, Vector3(0.2, 0.0, 0.0))))
			l.append(Cle.new(0.92, r))
			lance(l, 0.92)

		# La pelle prend un peu d'élan, s'enfonce devant nous, puis on fait levier et la motte se soulève.
		"pelle":
			var x := au_hasard * 0.020
			var l: Array[Cle] = [
				Cle.new(0.00, d),
				Cle.new(0.13, p(Vector3(-0.105 + x, -0.160, -0.360), Vector3(0.52, 0.34, -0.78), Vector3(-0.1, 0.90, 0.30), 0.165, Vector3(0.5, -0.2, -0.3))),
				Cle.new(0.25, p(Vector3(-0.085 + x, -0.095, -0.265), Vector3(0.42, 0.10, -0.90), Vector3(0.0, 0.99, 0.10), 0.175, Vector3(1.3, -0.5, -0.6), 1.0, 0.6)),
				Cle.new(0.29, p(Vector3(-0.085 + x, -0.085, -0.258), Vector3(0.40, 0.04, -0.91), Vector3(0.0, 0.99, 0.04), 0.175, Vector3(1.3, -0.5, -0.5), 1.0, 0.7)),
				Cle.new(0.40, p(Vector3(-0.120 + x, -0.140, -0.480), Vector3(0.33, -0.24, -0.91), Vector3(0.0, 0.96, -0.24), 0.140, Vector3(-2.0, 0.3, 0.3)), not dans_le_vide),
				Cle.new(0.48, p(Vector3(-0.120 + x, -0.148, -0.492), Vector3(0.33, -0.26, -0.91), Vector3(0.0, 0.96, -0.26), 0.140, Vector3(-1.7, 0.3, 0.3))),
				Cle.new(0.62, p(Vector3(-0.115, -0.250, -0.430), Vector3(0.38, 0.14, -0.91), Vector3(0.0, 0.99, 0.14), 0.155, Vector3(0.6, 0.0, 0.0))),
				Cle.new(0.76, p(Vector3(-0.095, -0.215, -0.430), Vector3(0.60, 0.46, -0.65), Vector3(-0.62, 0.74, 0.10), 0.160, Vector3(0.4, -0.5, -0.3))),
				Cle.new(1.00, r),
			]
			lance(l, 1.00)

		# La hache part loin à droite, puis coupe en travers du tronc, tantôt plus haut, tantôt plus à plat.
		"lance":
			var x := au_hasard * 0.018
			var l: Array[Cle] = [
				Cle.new(0.00, d),
				Cle.new(0.11, p(Vector3(0.100, -0.170, -0.480), Vector3(-0.21, 0.14, -0.97), Vector3(-0.1, 0.99, 0.1), -0.500, Vector3(0.4, -0.5, -0.3))),
				Cle.new(0.18, p(Vector3(0.115 + x, -0.158, -0.410), Vector3(-0.17, 0.11, -0.98), Vector3(-0.1, 0.99, 0.1), -0.490, Vector3(0.7, -0.8, -0.4), 1.0, 0.5)),
				Cle.new(0.20, p(Vector3(0.117 + x, -0.156, -0.400), Vector3(-0.165, 0.105, -0.98), Vector3(-0.1, 0.99, 0.1), -0.490, Vector3(0.7, -0.8, -0.4), 1.0, 0.5)),
				Cle.new(0.30, p(Vector3(0.030 + x, -0.140, -0.700) + avance, Vector3(-0.055, 0.085, -0.99), Vector3(-0.1, 0.99, 0.1), -0.440, Vector3(-1.2, 0.6, 0.3)), not dans_le_vide),
				Cle.new(0.37, p(Vector3(0.030 + x, -0.142, -0.705) + avance, Vector3(-0.055, 0.080, -0.99), Vector3(-0.1, 0.99, 0.1), -0.440, Vector3(-0.9, 0.4, 0.2))),
				Cle.new(0.50, p(Vector3(0.070, -0.178, -0.560), Vector3(-0.20, 0.15, -0.96), Vector3(-0.1, 0.99, 0.1), -0.490, Vector3(-0.1, 0.0, 0.0))),
				Cle.new(0.80, r),
			]
			lance(l, 0.80)

		"epee":
			_revers = not _revers
			if _revers:
				lance([
					Cle.new(0.00, d),
					Cle.new(0.10, p(Vector3(0.300, -0.090, -0.390), Vector3(0.42, 0.82, 0.38), Vector3(-0.55, 0.45, -0.70), 0.0, Vector3(0.5, -1.2, -0.8))),
					Cle.new(0.14, p(Vector3(0.310, -0.080, -0.380), Vector3(0.52, 0.76, 0.40), Vector3(-0.60, 0.45, -0.66), 0.0, Vector3(0.5, -1.3, -0.8))),
					Cle.new(0.24, p(Vector3(0.100, -0.165, -0.560) + avance, Vector3(-0.16, 0.34, -0.93), Vector3(-0.96, -0.24, 0.08), 0.0, Vector3(-0.9, 0.7, 0.4))),
					Cle.new(0.31, p(Vector3(-0.070, -0.225, -0.480), Vector3(-0.86, 0.02, -0.50), Vector3(-0.48, -0.20, 0.85), 0.0, Vector3(-0.7, 1.5, 0.7))),
					Cle.new(0.43, p(Vector3(-0.060, -0.215, -0.440), Vector3(-0.90, 0.28, -0.32), Vector3(-0.30, -0.10, 0.94), 0.0, Vector3(-0.2, 0.8, 0.3))),
					Cle.new(0.72, r),
				], 0.72)
			else:
				lance([
					Cle.new(0.00, d),
					Cle.new(0.10, p(Vector3(-0.040, -0.110, -0.420), Vector3(-0.78, 0.60, 0.14), Vector3(0.45, 0.35, -0.82), 0.0, Vector3(0.4, 1.0, 0.6))),
					Cle.new(0.14, p(Vector3(-0.055, -0.095, -0.410), Vector3(-0.80, 0.56, 0.22), Vector3(0.50, 0.40, -0.78), 0.0, Vector3(0.4, 1.1, 0.7))),
					Cle.new(0.24, p(Vector3(0.110, -0.150, -0.570) + avance, Vector3(0.06, 0.30, -0.95), Vector3(0.97, -0.16, 0.0), 0.0, Vector3(-0.8, -0.6, -0.3))),
					Cle.new(0.31, p(Vector3(0.290, -0.215, -0.470), Vector3(0.84, 0.05, -0.54), Vector3(0.52, -0.20, 0.82), 0.0, Vector3(-0.6, -1.3, -0.7))),
					Cle.new(0.44, p(Vector3(0.290, -0.215, -0.440), Vector3(0.62, 0.66, -0.42), Vector3(-0.10, -0.40, -0.90), 0.0, Vector3(-0.1, -0.5, -0.2))),
					Cle.new(0.72, r),
				], 0.72)

		"bolas":                            # elle tourne une fois au-dessus de l'épaule, puis elle part
			lance([
				Cle.new(0.00, d),
				Cle.new(0.12, p(Vector3(0.300, 0.020, -0.360), Vector3(-0.5, -0.5, -0.7), Vector3(0.0, 0.8, -0.6), 0.0, Vector3(0.8, -0.8, -0.6))),
				Cle.new(0.22, p(Vector3(0.290, 0.070, -0.330), Vector3(0.5, -0.6, -0.6), Vector3(0.0, 0.7, -0.7), 0.0, Vector3(1.0, -0.8, -0.6))),
				Cle.new(0.34, p(Vector3(0.140, -0.060, -0.620), Vector3(0.0, 0.3, 0.95), Vector3(0.0, 0.95, -0.3), 0.0, Vector3(-1.2, 0.6, 0.4))),
				Cle.new(0.50, p(Vector3(0.190, -0.260, -0.480), Vector3(0.0, 0.8, 0.6), Vector3(0.0, 0.6, -0.8), 0.0, Vector3(-0.3, 0.1, 0.0))),
				Cle.new(0.90, r),
			], 0.90)

		"hache", "massue":
			var h := 0.5 + 0.5 * au_hasard
			var l: Array[Cle] = [
				Cle.new(0.00, d),
				Cle.new(0.12, p(Vector3(-0.010, -0.165, -0.410), Vector3(0.78, 0.62, 0.06), Vector3(-0.3, 0.1, -0.95), 0.110, Vector3(0.3, -0.7, -0.5))),
				Cle.new(0.23, p(Vector3(0.085, -0.110, -0.370), Vector3(0.70, 0.42 + 0.28 * h, 0.56), Vector3(-0.35, 0.25, -0.90), 0.125, Vector3(0.8, -1.9, -0.9), 1.0, 0.6)),
				Cle.new(0.27, p(Vector3(0.075, -0.100, -0.410), Vector3(0.74, 0.40 + 0.28 * h, 0.52), Vector3(-0.40, 0.22, -0.89), 0.100, Vector3(0.6, -1.6, -0.8), 1.0, 0.7)),
				Cle.new(0.345, p(Vector3(-0.020, -0.110, -0.500), Vector3(0.86, 0.32 + 0.22 * h, -0.36), Vector3(-0.42, -0.12, -0.90), 0.020, Vector3(-0.2, 0.0, 0.0), 1.0, 0.6)),
			]
			if dans_le_vide:
				l.append(Cle.new(0.38, p(Vector3(-0.110, -0.150, -0.520), Vector3(0.20, 0.10, -0.97), Vector3(-0.96, -0.22, -0.20), -0.045, Vector3(-0.8, 1.6, 0.6))))
				l.append(Cle.new(0.455, p(Vector3(-0.170, -0.205, -0.440), Vector3(-0.62, -0.05, -0.78), Vector3(-0.78, -0.10, 0.62), -0.040, Vector3(-0.8, 2.2, 0.9))))
				l.append(Cle.new(0.61, p(Vector3(-0.135, -0.235, -0.420), Vector3(-0.10, 0.45, -0.89), Vector3(-0.85, -0.10, -0.10), 0.000, Vector3(-0.2, 0.8, 0.3))))
			else:
				l.append(Cle.new(0.38, p(Vector3(-0.155, -0.142 + 0.010 * h, -0.540) + avance, Vector3(0.44, 0.15 + 0.10 * h, -0.89), Vector3(-0.80, -0.27, -0.55), -0.045, Vector3(-0.7, 1.4, 0.5)), true))
				l.append(Cle.new(0.46, p(Vector3(-0.160, -0.146 + 0.010 * h, -0.545) + avance, Vector3(0.42, 0.14 + 0.10 * h, -0.90), Vector3(-0.80, -0.27, -0.55), -0.045, Vector3(-0.5, 1.1, 0.4))))
				l.append(Cle.new(0.56, p(Vector3(-0.120, -0.175, -0.485) + avance * 0.6, Vector3(0.56, 0.24, -0.79), Vector3(-0.75, -0.25, -0.55), -0.010, Vector3(0.0, 0.2, 0.1))))
			l.append(Cle.new(0.74, p(Vector3(-0.080, -0.222, -0.440), Vector3(0.70, 0.52, -0.46), Vector3(-0.45, -0.15, -0.88), 0.065, Vector3(0.1, -0.1, 0.0))))
			l.append(Cle.new(0.92, r))
			lance(l, 0.92)

		# La faucille balaie de droite à gauche au ras des tiges, pendant que la main gauche les attrape.
		"faucille":
			lance([
				Cle.new(0.00, d),
				Cle.new(0.12, p(Vector3(0.320, -0.170, -0.380), Vector3(0.52, 0.55, -0.65), Vector3(-0.70, -0.05, -0.70), 0.0, Vector3(0.2, -0.8, -0.4))),
				Cle.new(0.19, p(Vector3(0.310, -0.215, -0.440), Vector3(0.74, 0.20, -0.64), Vector3(-0.70, -0.10, -0.70), 0.0, Vector3(-0.2, -0.7, -0.3))),
				Cle.new(0.30, p(Vector3(0.155, -0.245, -0.510), Vector3(0.22, 0.12, -0.97), Vector3(-0.96, -0.05, -0.22), 0.0, Vector3(-0.8, 0.4, 0.2))),
				Cle.new(0.375, p(Vector3(0.020, -0.230, -0.470), Vector3(-0.55, 0.16, -0.82), Vector3(-0.80, -0.05, 0.55), 0.0, Vector3(-0.7, 1.0, 0.5))),
				Cle.new(0.52, p(Vector3(0.090, -0.200, -0.430), Vector3(-0.42, 0.72, -0.55), Vector3(-0.85, -0.20, 0.10), 0.0, Vector3(0.0, 0.3, 0.1))),
				Cle.new(0.74, r),
			], 0.74)

		# La torche s'abat comme un gourdin.
		_:
			lance([
				Cle.new(0.00, d),
				Cle.new(0.16, p(Vector3(0.270, -0.080, -0.360), Vector3(0.30, 0.80, 0.52), Vector3(-0.2, 0.5, -0.85), 0.0, Vector3(0.9, -0.6, -0.6))),
				Cle.new(0.22, p(Vector3(0.250, -0.070, -0.430), Vector3(0.24, 0.90, 0.36), Vector3(-0.2, 0.35, -0.90), 0.0, Vector3(0.5, -0.4, -0.4))),
				Cle.new(0.33, p(Vector3(0.130, -0.165, -0.560) + avance, Vector3(-0.12, 0.42, -0.90), Vector3(-0.1, -0.90, -0.42), 0.0, Vector3(-1.2, 0.5, 0.3)), not dans_le_vide),
				Cle.new(0.41, p(Vector3(0.125, -0.175, -0.560) + avance, Vector3(-0.13, 0.36, -0.92), Vector3(-0.1, -0.92, -0.36), 0.0, Vector3(-0.9, 0.4, 0.2))),
				Cle.new(0.56, p(Vector3(0.195, -0.200, -0.490), Vector3(-0.04, 0.88, -0.46), Vector3(-0.35, -0.45, -0.82), 0.0, Vector3(0.0, 0.0, 0.0))),
				Cle.new(0.76, r),
			], 0.76)


	# L'élan dure plus ou moins longtemps ; le coup lui-même va toujours à la même vitesse.
	# L'outil peut partir de loin (il vient de frapper) : il passe au milieu de l'élan au moment où il en a fait la moitié.
	var haut := c - ABATTRE
	if a_deux:
		var loin := []
		for i in 3:
			loin.append(_geste[i].pose.place(appui()) * Vector3(0, 0.34, 0))
		var a: float = loin[0].distance_to(loin[1])
		var b: float = loin[1].distance_to(loin[2])
		_geste[1].t = _geste[2].t * clampf(a / maxf(a + b, 0.01), 0.40, 0.72)
	var plus := contact * _vite - c
	for cle in _geste:
		cle.t = cle.t * (haut + plus) / haut if cle.t < haut else cle.t + plus
	_duree += plus
	_fin += plus


## Les autres gestes de la main droite. « plonge » : dans l'eau. « verse » : sur les cultures. « boit » : à la bouche.
func fais(nom: String) -> void:
	if outil == "" or range_ or a_deux:
		return
	_vite = 1.0
	_choc = -1.0
	var d := _pose
	var r := repos()
	var seau := famille == "seau"
	var anse := r.manche                    # seau : on le penche en tournant autour de l'anse
	match nom:
		"plonge":
			if seau:
				lance([
					Cle.new(0.00, d),
					Cle.new(0.18, p(Vector3(0.140, -0.130, -0.580), anse, Vector3(0.0, -0.70, -0.71), 0.0, Vector3(-1.0, 0.3, 0.2))),
					Cle.new(0.34, p(Vector3(0.110, -0.215, -0.610), anse, Vector3(0.0, -0.90, -0.44), 0.0, Vector3(-2.0, 0.4, 0.3))),
					Cle.new(0.50, p(Vector3(0.130, -0.185, -0.570), anse, Vector3(0.0, -0.10, -0.99), 0.0, Vector3(-1.4, 0.2, 0.2))),
					Cle.new(0.70, p(r.base + Vector3(0.004, 0.018, 0.0), anse, Vector3(0.0, 0.10, -0.99), 0.0, Vector3(0.3, 0.0, 0.0))),
					Cle.new(0.92, r),
				], 0.92)
			else:
				lance([
					Cle.new(0.00, d),
					Cle.new(0.18, p(Vector3(0.150, -0.200, -0.470), Vector3(-0.05, 0.92, -0.38), r.lame, 0.0, Vector3(-1.0, 0.3, 0.2))),
					Cle.new(0.36, p(Vector3(0.130, -0.290, -0.500), Vector3(-0.05, 0.86, -0.50), r.lame, 0.0, Vector3(-2.0, 0.4, 0.3))),
					Cle.new(0.54, p(Vector3(0.150, -0.235, -0.460), Vector3(-0.05, 0.99, -0.08), r.lame, 0.0, Vector3(-1.2, 0.2, 0.2))),
					Cle.new(0.74, p(r.base + Vector3(0.002, 0.014, 0.0), r.manche, r.lame, 0.0, Vector3(0.2, 0.0, 0.0))),
					Cle.new(0.94, r),
				], 0.94)
		"verse":
			if seau:
				lance([
					Cle.new(0.00, d),
					Cle.new(0.20, p(Vector3(0.130, -0.055, -0.560), anse, Vector3(0.0, -0.55, -0.83), 0.0, Vector3(0.2, 0.2, 0.0))),
					Cle.new(0.36, p(Vector3(0.090, -0.050, -0.590), anse, Vector3(0.0, -0.98, -0.20), 0.0, Vector3(-0.8, 0.4, 0.2))),
					Cle.new(0.58, p(Vector3(0.080, -0.060, -0.590), anse, Vector3(0.0, -0.99, -0.05), 0.0, Vector3(-0.8, 0.3, 0.2))),
					Cle.new(0.80, p(r.base + Vector3(0.0, -0.012, 0.0), anse, Vector3(0.0, 0.08, -0.99))),
					Cle.new(1.00, r),
				], 1.00)
			else:
				lance([
					Cle.new(0.00, d),
					Cle.new(0.22, p(Vector3(0.200, -0.090, -0.410), Vector3(-0.05, 0.90, -0.42), Vector3(-0.10, -0.4, -0.9), 0.0, Vector3(0.0, -0.4, 0.0))),
					Cle.new(0.42, p(Vector3(0.190, -0.055, -0.420), Vector3(0.10, 0.66, -0.74), Vector3(0.05, -0.74, -0.66), 0.0, Vector3(-0.6, -0.6, 0.0))),
					Cle.new(0.78, p(Vector3(0.080, -0.060, -0.430), Vector3(-0.22, 0.64, -0.74), Vector3(-0.35, -0.70, -0.62), 0.0, Vector3(-0.6, 0.6, 0.0))),
					Cle.new(0.98, p(Vector3(0.160, -0.140, -0.410), Vector3(-0.08, 0.96, -0.25), r.lame)),
					Cle.new(1.18, r),
				], 1.18)
		"boit":
			if seau:
				lance([
					Cle.new(0.00, d),
					Cle.new(0.24, p(Vector3(0.060, -0.050, -0.360), anse, Vector3(0.0, 0.25, -0.97), 0.0, Vector3(1.0, 0.0, 0.0))),
					Cle.new(0.42, p(Vector3(0.030, -0.020, -0.300), anse, Vector3(0.0, 0.62, -0.78), 0.0, Vector3(3.0, 0.0, 0.0))),
					Cle.new(0.66, p(Vector3(0.030, -0.012, -0.300), anse, Vector3(0.0, 0.72, -0.70), 0.0, Vector3(3.6, 0.0, 0.0))),
					Cle.new(0.90, p(r.base + Vector3(-0.02, 0.0, 0.02), anse, Vector3(0.0, 0.02, -1.0))),
					Cle.new(1.10, r),
				], 1.10)
			else:
				lance([
					Cle.new(0.00, d),
					Cle.new(0.26, p(Vector3(0.150, -0.120, -0.330), r.manche, Vector3(-0.90, 0.0, -0.40), 0.0, Vector3(1.0, 0.0, 0.0))),
					Cle.new(0.46, p(Vector3(0.140, -0.080, -0.300), Vector3(-0.35, 0.93, -0.05), Vector3(-0.98, -0.10, 0.10), 0.0, Vector3(3.0, 0.0, 0.0))),
					Cle.new(0.68, p(Vector3(0.140, -0.072, -0.300), Vector3(-0.42, 0.90, -0.05), Vector3(-0.98, -0.10, 0.10), 0.0, Vector3(3.4, 0.0, 0.0))),
					Cle.new(1.00, r),
				], 1.00)


func lance(l: Array, duree: float) -> void:
	_geste.assign(l)
	_duree = duree
	_fin = duree * 0.70
	_depart = _elan.duplicate()
	_t = 0.0


## Vrai pendant un geste (sortir l'outil, frapper, verser…).
func occupe() -> bool:
	return _t < _duree


# ---------------------------------------------------------------- à chaque image
func avance(delta: float, vue: Vue, en_l_air: float, monte: float, regard: Vector2) -> void:
	_temps += delta
	if vue.frappe.arret > 0.0:              # l'outil reste planté un instant : on sent qu'il a mordu
		delta *= 0.04
	_t += delta * _vite

	# 1. La pose normale : debout, ou en train de courir.
	var fond := repos().melange(course(), vue.course * (1.0 - vise))
	if vise > 0.0:
		fond = fond.melange(visee(), smoothstep(0.0, 1.0, vise))

	# 2. Le geste en cours. À la fin, il se fond dans la pose normale.
	var part := 0.0
	var pose := fond
	if _t < _duree or range_:
		part = 1.0 if range_ else 1.0 - smoothstep(_fin, _duree, _t)
		pose = fond.melange(calcule(minf(_t, _duree)), part)
	if _pose and delta > 0.0:
		for champ in CHAMPS:
			_elan[champ] = ((pose.get(champ) as Vector3) - (_pose.get(champ) as Vector3)) / delta
	_pose = pose

	# 3. Le corps : il respire, il marche, il court, il saute, et l'outil pèse son poids.
	var calme := (1.0 - 0.75 * part) * (1.0 - 0.80 * vise)
	var s := sin(vue.phase)
	var c := cos(vue.phase)
	var marche := vue.pas * (1.0 - vue.course) * calme
	var cours := vue.pas * vue.course * calme
	var souffle := sin(_temps * 1.45)
	var ou := Vector3.ZERO
	var tourne := Vector3.ZERO              # x : tangage, y : lacet, z : roulis
	ou += Vector3(0.0008 * sin(_temps * 0.9), 0.0036 * souffle, 0.0) * (1.0 - vue.course)
	tourne += Vector3(0.007 * sin(_temps * 1.45 - 0.7), 0.005 * sin(_temps * 0.8), 0.006 * sin(_temps * 1.1 + 1.0)) * (1.0 - vue.course)
	ou += Vector3(0.0085 * c, 0.0065 * cos(vue.phase * 2.0 - 0.5), 0.006 * s) * marche
	tourne += Vector3(0.014 * cos(vue.phase * 2.0 - 1.1), 0.016 * c, 0.016 * sin(vue.phase - 0.5)) * marche
	ou += Vector3(0.030 * c, 0.016 * cos(vue.phase * 2.0 - 0.6) - 0.008, 0.022 * s) * cours
	tourne += Vector3(0.050 * cos(vue.phase * 2.0 - 1.2), 0.075 * c, 0.070 * sin(vue.phase - 0.4)) * cours
	if famille in ["seau", "lampe"]:        # le seau et la lampe se balancent au bout de son anse
		tourne.x += (0.10 * s * marche + 0.20 * s * cours)

	var saut := Vector3(0.0, lerpf(0.030, -0.022, monte), 0.012) * en_l_air
	var veut := Vector3(regard.y * 1.25, regard.x * 1.5, 0.0) + Vector3(lerpf(0.10, -0.06, monte) * en_l_air + vue.choc * 1.1, 0.0, 0.0)
	var dt := minf(delta, 0.02)
	_mou_vitesse += ((veut - _mou) * 260.0 - _mou_vitesse * 19.0) * dt
	_mou += _mou_vitesse * dt
	ou += saut + Vector3(0.0, vue.choc * 0.40, 0.0)
	tourne += Vector3(_mou.x, _mou.y, _mou.y * 0.7) * (1.0 - 0.75 * vise)
	_recul = lerpf(_recul, 0.0, 1.0 - exp(-11.0 * delta))
	ou += Vector3(0.0, 0.010, 0.060) * _recul
	tourne.x += 0.10 * _recul
	if famille == "arc":                    # bien tendue, les bras tremblent un peu
		ou += Vector3(sin(_temps * 23.0), cos(_temps * 19.0), 0.0) * 0.0007 * bande

	# Quelque chose juste devant nous ? On ramène l'outil contre soi pour ne pas l'enfoncer dedans.
	var serre := clampf((0.95 if a_deux else 0.80) - vue.frappe.devant, 0.0, 0.45) * (1.0 - part) * (1.0 - 0.6 * vise)
	ou += Vector3(0.05, -0.16, 0.55) * serre
	tourne.x += 0.5 * serre

	place = pose.place(appui())
	var pivot := Vector3(0.10, -0.22, -0.30)
	var b := Basis.from_euler(tourne)
	place = Transform3D(b * place.basis, b * (place.origin - pivot) + pivot + ou)

	# Le choc remonte dans le manche.
	if _choc > 0.0 and _t > _choc and _t < _duree:
		var q := (_t - _choc) / _vite
		var tremble := sin(q * 150.0) * exp(-q * 21.0)
		var ici := place * Vector3(0, appui(), 0)
		var axe := place.basis.x.normalized() if famille != "hache" else place.basis.x.normalized().lerp(place.basis.z, 0.3).normalized()
		var r := Basis(axe, tremble * 0.022)
		place = Transform3D(r * place.basis, r * (place.origin - ici) + ici + Vector3(0.0, 0.0035, 0.002) * tremble)

	droite = pose.mains.x
	gauche = clampf(pose.mains.y, 0.0, 1.0) if a_deux else 0.0
	coudes = pose.mains.z
	corps = pose.corps


## La pose du geste au temps t : une courbe bien lisse qui passe par toutes les images clés.
func calcule(t: float) -> Pose:
	var l := _geste
	var i := 0
	while i < l.size() - 2 and t >= l[i + 1].t:
		i += 1
	var a := l[i]
	var b := l[i + 1]
	var duree := b.t - a.t
	var f := clampf((t - a.t) / duree, 0.0, 1.0)
	var avant := l[i - 1] if i > 0 else null
	var apres := l[i + 2] if i + 2 < l.size() else null

	var r := []
	for champ in CHAMPS:
		var pa: Vector3 = a.pose.get(champ)
		var pb: Vector3 = b.pose.get(champ)
		var va := Vector3.ZERO                          # la vitesse en partant (elle est nulle juste après un choc)
		var vb := Vector3.ZERO                          # la vitesse en arrivant
		if avant and not a.choc:
			va = (pb - (avant.pose.get(champ) as Vector3)) / (b.t - avant.t) * duree
		elif i == 0 and _depart.has(champ):
			va = ((_depart[champ] as Vector3) * duree / _vite).limit_length((pb - pa).length() * 2.0 + 0.02)
		if b.choc:
			vb = (pb - pa) * 1.3                        # il accélère jusqu'au bout
		elif apres:
			vb = ((apres.pose.get(champ) as Vector3) - pa) / (apres.t - a.t) * duree
		var f2 := f * f
		var f3 := f2 * f
		r.append(pa * (2.0 * f3 - 3.0 * f2 + 1.0) + va * (f3 - 2.0 * f2 + f) + pb * (3.0 * f2 - 2.0 * f3) + vb * (f3 - f2))
	return Pose.new(r[0], r[1], r[2], r[3], r[4])

