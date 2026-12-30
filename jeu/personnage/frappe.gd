class_name Frappe
extends Node
## Frapper à mains nues. Clic gauche : un coup ; on garde le bouton enfoncé : les coups s'enchaînent, une main après l'autre.
##
## Le mouvement lui-même est dans coup.gd. Ici : quand frapper, avec quelle main, et ce que ça touche.

const CADENCE := 0.47                   # temps entre deux coups

const PORTEE := 1.75                    # distance (m) à laquelle on peut toucher
const BONNE_DISTANCE := 0.74            # on fait un petit pas pour se mettre à cette distance du tronc

signal gagne(quoi: String, combien: int)

var devant := 9.0                       # distance de ce qui est devant nous (pour ne pas enfoncer les mains dedans)
var distance := BONNE_DISTANCE          # jusqu'où le poing doit aller

var cote := 0.0                         # le tronc est un peu à droite (+) ou à gauche (-) du centre

var impose := -1                        # pour les essais : toujours le même geste

var _depuis := {-1.0: 9.0, 1.0: 9.0}    # temps écoulé depuis le début du coup, pour chaque main (-1 gauche, 1 droite)
var _main := 1.0
var _cles := {-1.0: [] as Array[Coup.Cle], 1.0: [] as Array[Coup.Cle]}
var _genre := 0                         # le geste du dernier coup (Coup.Genre)
var _bas := 0.10                        # de combien sous les yeux le coup arrive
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

	if not _touche and _depuis[_main] >= Coup.CONTACT:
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

	# Jamais deux fois le même geste de suite : coup droit, crochet ou coup plongeant.
	_genre = (_genre + randi_range(1, 2)) % 3 if impose < 0 else impose
	_bas = randf_range(0.080, 0.135)
	_cles[_main] = Coup.prepare(_genre, distance, cote * _main * 0.65, (0.1075 - _bas) * 0.65)


func touche() -> void:
	var r := vise()
	vue.recule_sous_le_coup(_main, 0.0 if r.is_empty() else 1.0)
	if r.is_empty():
		return

	# Le coup arrive un peu du côté de la main qui frappe.
	var ici: Vector3 = r.position + vue.camera.global_basis.x * _main * 0.022 + Vector3.DOWN * _bas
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
## Où en est le coup de cette main (-1 gauche, 1 droite). Rien si elle ne frappe pas.
func coup(main: float) -> Coup.Etat:
	if _depuis[main] >= Coup.DUREE or _cles[main].is_empty():
		return null
	return Coup.etat(_cles[main], _depuis[main])


## L'autre main se met en garde pendant qu'on frappe.
func garde() -> float:
	var t: float = minf(_depuis[1.0], _depuis[-1.0])
	return smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(Coup.DUREE * 0.8, Coup.DUREE + 0.25, t))


## Le corps pendant le coup : x = de quel côté il tourne (+ : poing droit), y = de combien il avance.
func corps() -> Vector2:
	var r := Vector2.ZERO
	for main: float in [-1.0, 1.0]:
		var e := coup(main)
		if e:
			r += Vector2(e.torse * main, e.tendu + minf(e.torse, 0.0) * 0.4) * e.poids
	return r
