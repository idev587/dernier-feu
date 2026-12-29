class_name Personnage
extends CharacterBody3D
## Le corps du joueur : il marche, il court, il saute. Vitesses en mètres par seconde.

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
const REPIT := 0.10           # petit délai pour sauter juste après avoir quitté le sol

var en_course := false
var au_sol := true
var orientation := 0.0        # vers où le joueur regarde (donné par la vue)

var glisse := Vector3.ZERO    # petit déplacement à faire tout seul (se rapprocher d'un arbre pour frapper)

var _repit := 0.0
var _saut_demande := 0.0
var _vitesse_chute := 0.0


func _ready() -> void:
	Touches.prepare()


func _physics_process(delta: float) -> void:
	var touches := Input.get_vector("gauche", "droite", "avance", "recule")
	var avant := Basis(Vector3.UP, orientation)
	var direction := avant * Vector3(touches.x, 0, touches.y)

	# On court seulement si on avance.
	en_course = Input.is_action_pressed("courir") and touches.y < -0.3

	var vitesse := COURSE if en_course else MARCHE
	if touches.y > 0.1:
		vitesse *= RECUL

	var cible := direction * vitesse
	var plat := Vector3(velocity.x, 0, velocity.z)
	var force := ELAN_EN_L_AIR
	if au_sol:
		force = ELAN if touches.length() > 0.05 else ARRET
	plat = plat.lerp(cible, 1.0 - exp(-force * delta))

	velocity.x = plat.x
	velocity.z = plat.z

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
