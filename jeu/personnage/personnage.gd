class_name Personnage
extends CharacterBody3D
## Le corps du joueur : il marche, il court, il saute, il nage. Vitesses en mètres par seconde.

signal atterri(vitesse: float)
signal saute
signal decolle(vole: bool)

# Les mêmes vitesses que dans ARK (marche 4,93, sprint 8,92, nage 3,0).
const MARCHE := 4.93
const COURSE := 8.92
const RECUL := 0.8            # à reculons, on va un peu moins vite
const ELAN := 17.0            # vitesse gagnée par seconde jusqu'à la marche : le corps a du poids
const ELAN_SPRINT := 8.5      # ensuite, on monte en sprint plus doucement
const TOURNE := 7.0           # en changeant de direction, l'ancien élan s'efface à cette allure
const FREIN := 9.0            # pour s'arrêter : un freinage constant...
const FROTTE := 4.5           # ... plus un autre, d'autant plus fort qu'on va vite
const ELAN_EN_L_AIR := 5.0
const GRAVITE := 18.0
const SAUT := 5.9             # environ 95 cm de haut
const NAGE := 3.0             # vitesse dans l'eau profonde
const FLOTTE := 1.30          # quand il nage, ses pieds sont à cette profondeur : la tête reste dehors
const BORD_DU_MONDE := 1345.0 # au large, on ne va pas plus loin
const VOL := 14.0             # en volant : on va où on regarde
const VOL_VITE := 48.0        # avec Maj : la map d'un bout à l'autre en une minute
const PLAFOND := 520.0        # plus haut que le plus haut des pics
const CHUTE_DOUCE := 26.0     # quand on arrête de voler, on ne tombe pas plus vite que ça
const REPIT := 0.10           # petit délai pour sauter juste après avoir quitté le sol

var en_course := false
var au_sol := true
var profondeur := 0.0         # hauteur d'eau au-dessus des pieds, en mètres
var nage := false
var orientation := 0.0        # vers où le joueur regarde (donné par la vue)
var fige := false             # une fenêtre est ouverte, ou il est mort : il ne bouge plus tout seul
var vie: Vie
var rapide := 1.0              # les points de compétence
var vol := false              # touche P : il vole
var tangage := 0.0            # regarde-t-il en haut ou en bas (donné par la vue)
var assis := false            # sur une chaise : il ne bouge plus
var en_douceur := false       # la prochaine chute ne fait pas mal (il volait juste avant)

var glisse := Vector3.ZERO    # petit déplacement à faire tout seul (se rapprocher d'un arbre pour frapper)

var _repit := 0.0
var _saut_demande := 0.0
var _vitesse_chute := 0.0
var _coince := 0.0            # depuis combien de temps il est coincé entre deux rochers, les pieds dans le vide


func _ready() -> void:
	Touches.prepare()
	floor_snap_length = 0.35      # en descendant une pente, on reste collé au sol
	floor_max_angle = deg_to_rad(50.0)
	vie = Vie.new()
	vie.name = "Vie"
	add_child(vie)


func _physics_process(delta: float) -> void:
	var touches := Vector2.ZERO if fige else Input.get_vector("gauche", "droite", "avance", "recule")
	if Input.is_action_just_pressed("voler") and not fige and vie.vivant:
		vole(not vol)
	if assis:
		au_sol = true
		en_course = false
		return
	if vol:
		avance_en_volant(touches, delta)
		return

	var avant := Basis(Vector3.UP, orientation)
	var direction := avant * Vector3(touches.x, 0, touches.y)

	regarde_l_eau()

	# On court seulement si on avance, et si on a encore du souffle.
	en_course = Input.is_action_pressed("courir") and touches.y < -0.3 and not vie.essouffle

	var vitesse := (COURSE if en_course else MARCHE) * rapide * (1.12 if vie.effets.has("vitesse") else 1.0)
	if touches.y > 0.1:
		vitesse *= RECUL
	# L'eau freine de plus en plus, jusqu'à ce qu'on nage.
	vitesse = lerpf(vitesse, NAGE * (1.35 if en_course else 1.0), smoothstep(0.25, 1.15, profondeur))

	var plat := prend_de_l_elan(Vector3(velocity.x, 0, velocity.z), direction, vitesse, delta)
	velocity.x = plat.x
	velocity.z = plat.z

	if nage:
		flotte(delta)
	else:
		gere_le_saut(delta)
	if en_douceur:
		velocity.y = maxf(velocity.y, -CHUTE_DOUCE)
	_vitesse_chute = velocity.y

	var pas := glisse * (1.0 - exp(-13.0 * delta))
	glisse = Vector3.ZERO if glisse.length() < 0.01 or touches.y > 0.1 else glisse - pas
	velocity += pas / delta
	var avant_de_bouger := global_position
	move_and_slide()
	velocity -= pas / delta

	# Coincé entre deux rochers : il ne touche pas vraiment le sol, mais il a de quoi prendre appui. Il peut donc sauter pour sortir.
	if is_on_floor() or nage or global_position.distance_to(avant_de_bouger) > 0.5 * delta:
		_coince = 0.0
	else:
		_coince += delta
	if _coince > 0.15:
		_repit = REPIT
		velocity.y = 0.0

	var touche := is_on_floor() or _coince > 0.15
	if touche and not au_sol and _vitesse_chute < -1.0:
		atterri.emit(minf(-_vitesse_chute, 6.0) if en_douceur else -_vitesse_chute)
	if touche or nage:
		en_douceur = false
	au_sol = touche


# ---------------------------------------------------------------- voler
func vole(oui: bool) -> void:
	if vol == oui:
		return
	vol = oui
	en_douceur = not oui
	_coince = 0.0
	_saut_demande = 0.0
	if oui:
		velocity.y = maxf(velocity.y, 3.0)       # un petit élan pour quitter le sol
	decolle.emit(oui)


## On avance dans la direction du regard ; Espace monte, Ctrl descend. Les rochers et les murs arrêtent toujours.
func avance_en_volant(touches: Vector2, delta: float) -> void:
	var regard := Basis(Vector3.UP, orientation) * Basis(Vector3.RIGHT, tangage)
	var sens := regard * Vector3(touches.x, 0, touches.y)
	if not fige:
		sens.y += Input.get_axis("descendre", "sauter")
	var voulue := sens.limit_length(1.0) * (VOL_VITE if Input.is_action_pressed("courir") else VOL)
	velocity = velocity.lerp(voulue, 1.0 - exp(-(5.0 if voulue.length() > 0.1 else 8.0) * delta))
	glisse = Vector3.ZERO
	move_and_slide()

	regarde_l_eau()
	nage = false
	en_course = false
	au_sol = false
	var p := global_position
	var bas := maxf(Carte.hauteur(p.x, p.z), Carte.eau(p.x, p.z) - 0.9)      # ni sous la terre, ni la tête sous l'eau
	if p.y < bas or p.y > PLAFOND:
		global_position.y = clampf(p.y, bas, PLAFOND)
		velocity.y = 0.0


## Le corps a un poids : il prend de la vitesse, tourne et freine en un court instant, jamais d'un coup.
func prend_de_l_elan(plat: Vector3, direction: Vector3, vitesse: float, delta: float) -> Vector3:
	var force := direction.length()
	var allure := plat.length()

	# Aucune touche : on freine. En l'air, on garde son élan.
	if force < 0.05:
		if not au_sol and not nage:
			return plat
		return plat.move_toward(Vector3.ZERO, (FREIN + FROTTE * allure) * delta)

	if not au_sol and not nage:
		return (plat + direction * ELAN_EN_L_AIR * delta).limit_length(maxf(allure, vitesse * 0.6))

	# On tourne : la vitesse déjà prise se remet peu à peu dans la nouvelle direction.
	plat += (direction.normalized() * allure - plat) * minf(TOURNE * delta, 1.0)

	# On accélère franchement jusqu'à la marche, puis plus doucement jusqu'au sprint.
	var gain := ELAN if allure < MARCHE else ELAN_SPRINT
	var voulue := vitesse * force
	if allure > voulue:
		return plat.move_toward(plat.normalized() * voulue, (FREIN + FROTTE * (allure - voulue)) * delta)
	return (plat + direction.normalized() * gain * delta).limit_length(voulue)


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
	if Input.is_action_just_pressed("sauter") and manque < 0.25 and not fige:      # un petit élan pour grimper sur la rive
		velocity.y = 2.6


func gere_le_saut(delta: float) -> void:
	_repit = REPIT if is_on_floor() else _repit - delta
	_saut_demande -= delta
	if Input.is_action_just_pressed("sauter") and not fige:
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
