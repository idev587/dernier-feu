class_name Personnage
extends CharacterBody3D
## Le corps du joueur : il marche, il court, il saute, il nage. Vitesses en mètres par seconde.

signal atterri(vitesse: float)
signal saute

const MARCHE := 3.6
const COURSE := 7.0
const RECUL := 0.8            # à reculons, on va un peu moins vite
const ELAN := 11.0            # plus c'est grand, plus on atteint vite sa vitesse
const ARRET := 13.0
const ELAN_EN_L_AIR := 2.2
const GRAVITE := 18.0
const SAUT := 5.9             # environ 95 cm de haut
const NAGE := 2.6             # vitesse dans l'eau profonde
const FLOTTE := 1.30          # quand il nage, ses pieds sont à cette profondeur : la tête reste dehors
const BORD_DU_MONDE := 1345.0 # au large, on ne va pas plus loin
const REPIT := 0.10           # petit délai pour sauter juste après avoir quitté le sol

var en_course := false
var au_sol := true
var profondeur := 0.0         # hauteur d'eau au-dessus des pieds, en mètres
var nage := false
var orientation := 0.0        # vers où le joueur regarde (donné par la vue)

var glisse := Vector3.ZERO    # petit déplacement à faire tout seul (se rapprocher d'un arbre pour frapper)

var _repit := 0.0
var _saut_demande := 0.0
var _vitesse_chute := 0.0


func _ready() -> void:
	Touches.prepare()
	floor_snap_length = 0.35      # en descendant une pente, on reste collé au sol
	floor_max_angle = deg_to_rad(50.0)


func _physics_process(delta: float) -> void:
	var touches := Input.get_vector("gauche", "droite", "avance", "recule")
	var avant := Basis(Vector3.UP, orientation)
	var direction := avant * Vector3(touches.x, 0, touches.y)

	regarde_l_eau()

	# On court seulement si on avance.
	en_course = Input.is_action_pressed("courir") and touches.y < -0.3

	var vitesse := COURSE if en_course else MARCHE
	if touches.y > 0.1:
		vitesse *= RECUL
	# L'eau freine de plus en plus, jusqu'à ce qu'on nage.
	vitesse = lerpf(vitesse, NAGE * (1.35 if en_course else 1.0), smoothstep(0.25, 1.15, profondeur))

	var cible := direction * vitesse
	var plat := Vector3(velocity.x, 0, velocity.z)
	var force := ELAN_EN_L_AIR
	if au_sol:
		force = ELAN if touches.length() > 0.05 else ARRET
	plat = plat.lerp(cible, 1.0 - exp(-force * delta))

	velocity.x = plat.x
	velocity.z = plat.z

	if nage:
		flotte(delta)
	else:
		gere_le_saut(delta)
	_vitesse_chute = velocity.y

	var pas := glisse * (1.0 - exp(-13.0 * delta))
	glisse = Vector3.ZERO if glisse.length() < 0.01 or touches.y > 0.1 else glisse - pas
	velocity += pas / delta
	move_and_slide()
	velocity -= pas / delta

	var touche := is_on_floor()
	if touche and not au_sol and _vitesse_chute < -1.0:
		atterri.emit(-_vitesse_chute)
	au_sol = touche


# ---------------------------------------------------------------- dans l'eau
func regarde_l_eau() -> void:
	var p := global_position
	profondeur = 0.0 if Carte.hauteurs.is_empty() else maxf(Carte.eau(p.x, p.z) - p.y, 0.0)
	nage = profondeur > FLOTTE - 0.04
	if absf(p.x) > BORD_DU_MONDE or absf(p.z) > BORD_DU_MONDE:
		global_position = Vector3(clampf(p.x, -BORD_DU_MONDE, BORD_DU_MONDE), p.y, clampf(p.z, -BORD_DU_MONDE, BORD_DU_MONDE))


## L'eau le porte : il remonte doucement jusqu'à avoir la tête dehors, puis se balance un peu.
func flotte(delta: float) -> void:
	var vague := sin(Time.get_ticks_msec() * 0.0016) * 0.035
	var manque := profondeur - FLOTTE + vague
	velocity.y = lerpf(velocity.y, clampf(manque * 3.2, -1.5, 2.4), 1.0 - exp(-6.0 * delta))
	_repit = 0.0
	if Input.is_action_just_pressed("sauter") and manque < 0.25:      # un petit élan pour grimper sur la rive
		velocity.y = 2.6


func gere_le_saut(delta: float) -> void:
	_repit = REPIT if is_on_floor() else _repit - delta
	_saut_demande -= delta
	if Input.is_action_just_pressed("sauter"):
		_saut_demande = 0.12

	if not is_on_floor():
		velocity.y -= GRAVITE * delta

	if _saut_demande > 0.0 and _repit > 0.0:
		velocity.y = SAUT
		_saut_demande = 0.0
		_repit = 0.0
		saute.emit()


func vitesse_au_sol() -> float:
	return Vector2(velocity.x, velocity.z).length()
