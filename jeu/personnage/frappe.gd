class_name Frappe
extends Node
## Frapper à mains nues. Clic gauche : un coup ; on garde le bouton enfoncé : les coups s'enchaînent, une main après l'autre.
##
## Un coup : le poing s'arme, part d'un trait, touche, reste collé un instant, puis revient.

const ARME := 0.15                      # le bras recule
const PART := 0.09                      # le poing file
const COLLE := 0.075                    # il s'écrase sur le bois
const REVIENT := 0.27
const CONTACT := ARME + PART
const DUREE := CONTACT + COLLE + REVIENT
const CADENCE := 0.47                   # temps entre deux coups

const PORTEE := 1.75                    # distance (m) à laquelle on peut toucher
const BONNE_DISTANCE := 0.74            # on fait un petit pas pour se mettre à cette distance du tronc

signal gagne(quoi: String, combien: int)

var devant := 9.0                       # distance de ce qui est devant nous (pour ne pas enfoncer les mains dedans)
var distance := BONNE_DISTANCE          # jusqu'où le poing doit aller

var cote := 0.0                         # le tronc est un peu à droite (+) ou à gauche (-) du centre

var _depuis := {-1.0: 9.0, 1.0: 9.0}    # temps écoulé depuis le début du coup, pour chaque main (-1 gauche, 1 droite)
var _main := 1.0
var _attente := 0.0
var _demande := 0.0
var _tenu := false
var _touche := true

@onready var vue: Vue = get_parent()
@onready var joueur: Personnage = vue.get_parent()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("frapper") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_demande = 0.20                 # un clic un peu trop tôt compte quand même
		_tenu = true
	elif e.is_action_released("frapper"):
		_tenu = false


func _process(delta: float) -> void:
	_attente -= delta
	_demande -= delta
	for m: float in _depuis:
		_depuis[m] += delta

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_tenu = false                       # en pause : le clic sur « Reprendre » ne doit pas donner un coup de poing
	if (_demande > 0.0 or _tenu) and _attente <= 0.0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		commence()

	if not _touche and _depuis[_main] >= CONTACT:
		_touche = true
		touche()


func _physics_process(_delta: float) -> void:
	var r := regarde(1.2)
	devant = 9.0 if r.is_empty() else vue.camera.global_position.distance_to(r.position)


func regarde(loin: float, angle := 0.0) -> Dictionary:
	var c := vue.camera
	var sens := (-c.global_basis.z).rotated(Vector3.UP, deg_to_rad(angle))
	var q := PhysicsRayQueryParameters3D.create(c.global_position, c.global_position + sens * loin, 1, [joueur.get_rid()])
	return vue.get_world_3d().direct_space_state.intersect_ray(q)


## Ce que le poing va toucher. Il n'y a pas de viseur à l'écran : si le tronc est juste à côté du centre, on le touche quand même.
func vise() -> Dictionary:
	for angle: float in [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0, 16.0, -16.0]:
		var r := regarde(PORTEE, angle)
		if not r.is_empty() and (angle == 0.0 or r.collider is Arbre and r.collider.coups_restants > 0):
			return r
	return {}


func commence() -> void:
	_main = -_main
	_depuis[_main] = 0.0
	_attente = CADENCE
	_demande = 0.0
	_touche = false
	Sons.joue_ici(self, "geste_%d" % randi_range(1, 3), -9.0, randf_range(0.9, 1.1))

	var r := vise()
	distance = BONNE_DISTANCE
	cote = 0.0
	if not r.is_empty():
		cote = clampf(vue.camera.to_local(r.position).x, -0.24, 0.24)
		# Un petit pas vers l'arbre, pour que le poing arrive vraiment sur l'écorce.
		var d := vue.camera.global_position.distance_to(r.position)
		var manque := d - BONNE_DISTANCE
		if manque > 0.02:
			var vers := -vue.camera.global_basis.z
			joueur.glisse = Vector3(vers.x, 0, vers.z).normalized() * manque
		else:
			distance = maxf(d, 0.46)


func touche() -> void:
	var r := vise()
	vue.recule_sous_le_coup(_main, 0.0 if r.is_empty() else 1.0)
	if r.is_empty():
		return

	# Le coup arrive un peu du côté de la main qui frappe.
	var ici: Vector3 = r.position + vue.camera.global_basis.x * _main * 0.022 + Vector3.UP * randf_range(-0.135, -0.080)
	var sens := -vue.camera.global_basis.z
	if r.collider is Arbre and r.collider.coups_restants > 0:
		var arbre: Arbre = r.collider
		var dernier := arbre.coups_restants == 1
		var planches := arbre.recoit_un_coup(ici, sens)
		vue.tremble(0.42 if dernier else 0.24)
		if planches > 0:
			for i in planches:
				PlancheVolante.lance(arbre.get_parent(), ici, r.normal, 0.05 * i)
			gagne.emit("planche", planches)
		if dernier:
			attend_la_chute(arbre)
	else:
		Sons.joue(self, "coup_%d" % randi_range(1, 5), ici, -8.0, 0.8)
		vue.tremble(0.12)


## Quand l'arbre s'écrase, il donne ses dernières planches.
func attend_la_chute(arbre: Arbre) -> void:
	if arbre.chute != null:
		arbre.chute.au_sol.connect(func() -> void: gagne.emit("planche", Arbre.PLANCHES_DE_LA_CHUTE))


# ---------------------------------------------------------------- pour les bras
## Où en est la main : x = bras armé (0 à 1), y = bras tendu (0 à 1).
func geste(main: float) -> Vector2:
	var t: float = _depuis[main]
	if t >= DUREE:
		return Vector2.ZERO
	if t < ARME:
		return Vector2(smoothstep(0.0, 1.0, t / ARME), 0.0)
	if t < CONTACT:
		var f := pow((t - ARME) / PART, 1.7)
		return Vector2(1.0 - f, f)
	if t < CONTACT + COLLE:
		var f := (t - CONTACT) / COLLE
		return Vector2(0.0, 1.0 - 0.045 * sin(f * PI) - 0.02 * f)
	var f := (t - CONTACT - COLLE) / REVIENT
	return Vector2(0.0, 0.98 * (1.0 - smoothstep(0.0, 1.0, f)))


## L'autre main se met en garde pendant qu'on frappe.
func garde() -> float:
	var t: float = minf(_depuis[1.0], _depuis[-1.0])
	return smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(DUREE * 0.8, DUREE + 0.25, t)) if t < DUREE + 0.25 else 0.0
