class_name Vue
extends Node3D
## Les yeux du joueur : la souris, le balancement des pas, le choc quand on retombe.

const YEUX := 1.66                      # hauteur des yeux
const SOURIS := 0.0021                  # vitesse de la souris
const LIMITE := deg_to_rad(86.0)
const CHAMP := 70.0
const CHAMP_COURSE := 79.0

var lacet := 0.0
var tangage := 0.0
var phase := 0.0                        # où on en est dans la foulée (2 pas = un tour complet)
var pas := 0.0                          # 0 immobile, 1 en marche ou en course
var course := 0.0                       # 0 en marche, 1 en pleine course
var souris := Vector2.ZERO              # vitesse récente de la souris, pour les bras
var choc := 0.0                         # enfoncement au moment où on retombe

var frappe: Frappe                      # les coups de poing

var _secousse := 0.0                    # 0 à 1 : l'image tremble, puis se calme
var _coup := Vector3.ZERO               # le corps encaisse le coup : x côté, y tangage, z avance
var _coup_vitesse := Vector3.ZERO
var _temps := 0.0
var _choc_vitesse := 0.0
var _penche := 0.0

@onready var joueur: Personnage = get_parent()
@onready var camera: Camera3D = $Camera


func _ready() -> void:
	frappe = Frappe.new()
	frappe.name = "Frappe"
	add_child(frappe)
	joueur.atterri.connect(_atterri)
	joueur.saute.connect(_saute)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		lacet -= e.relative.x * SOURIS
		tangage = clampf(tangage - e.relative.y * SOURIS, -LIMITE, LIMITE)
		souris += e.relative


func _process(delta: float) -> void:
	joueur.orientation = lacet
	avance_la_foulee(delta)

	# Ressort du choc : ça descend vite et ça remonte en douceur.
	_choc_vitesse += (-choc * 170.0 - _choc_vitesse * 21.0) * delta
	choc += _choc_vitesse * delta

	var ampleur := pas * lerpf(0.016, 0.034, course)
	var haut := -absf(sin(phase)) * ampleur + ampleur * 0.6
	var cote := cos(phase) * pas * lerpf(0.009, 0.017, course)

	var corps := joueur.get_global_transform_interpolated().origin
	global_transform = Transform3D(Basis(Vector3.UP, lacet), corps)

	var marche_cote := joueur.velocity.dot(global_basis.x) / Personnage.COURSE
	_penche = lerpf(_penche, -marche_cote * 0.022, 1.0 - exp(-7.0 * delta))

	camera.position = Vector3(cote, YEUX + haut + choc, 0)
	camera.rotation = Vector3(
		tangage + choc * 0.35 + sin(phase * 2.0) * pas * lerpf(0.0010, 0.0028, course),
		0.0,
		_penche + cos(phase) * pas * lerpf(0.0012, 0.0045, course))
	camera.fov = lerpf(CHAMP, CHAMP_COURSE, course)
	secoue(delta)

	souris = souris.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))


# ---------------------------------------------------------------- secousses
## Fait trembler l'image (0 : rien, 1 : très fort).
func tremble(force: float) -> void:
	_secousse = minf(_secousse + force, 1.0)


## Le corps suit le poing : il avance, se tourne un peu, puis s'arrête net si le poing touche.
func recule_sous_le_coup(main: float, touche: float) -> void:
	_coup_vitesse += Vector3(-main * 0.30, 0.55 * touche, 0.0)


func secoue(delta: float) -> void:
	_temps += delta
	_secousse = maxf(_secousse - delta * 1.7, 0.0)
	_coup_vitesse += (-_coup * 210.0 - _coup_vitesse * 17.0) * minf(delta, 0.02)
	_coup += _coup_vitesse * minf(delta, 0.02)

	var tendu := frappe.geste(1.0) - frappe.geste(-1.0)          # droite moins gauche
	var avance := frappe.geste(1.0).y + frappe.geste(-1.0).y - 0.35 * (frappe.geste(1.0).x + frappe.geste(-1.0).x)
	var f := _secousse * _secousse
	var b := Vector3(sin(_temps * 53.0) + sin(_temps * 31.0 + 1.0), sin(_temps * 47.0 + 2.0) + sin(_temps * 29.0), sin(_temps * 41.0 + 4.0)) * f
	camera.position += Vector3(-tendu.y * 0.018 + b.x * 0.010, -avance * 0.012 + b.y * 0.012, -avance * 0.055)
	camera.rotation += Vector3(_coup.y * 0.55 - avance * 0.010 + b.y * 0.010, _coup.x * 0.40 + tendu.y * 0.016 + b.x * 0.008, -tendu.y * 0.020 + b.z * 0.012)


func avance_la_foulee(delta: float) -> void:
	var v := joueur.vitesse_au_sol()
	var veut_pas := clampf(v / Personnage.MARCHE, 0.0, 1.0) if joueur.au_sol else 0.0
	var veut_course := smoothstep(Personnage.MARCHE + 0.4, Personnage.COURSE - 0.5, v) if joueur.en_course or course > 0.5 else 0.0
	pas = lerpf(pas, veut_pas, 1.0 - exp(-9.0 * delta))
	course = lerpf(course, veut_course, 1.0 - exp(-8.0 * delta))

	# Un tour de foulée = deux pas ; les pas s'allongent quand on court.
	var longueur := lerpf(2.5, 4.2, course)
	phase = fmod(phase + v / longueur * TAU * delta * (1.0 if joueur.au_sol else 0.25), TAU)


func _atterri(vitesse: float) -> void:
	_choc_vitesse -= clampf(vitesse * 0.16, 0.2, 1.6)


func _saute() -> void:
	_choc_vitesse += 0.35
