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

var _choc_vitesse := 0.0
var _penche := 0.0

@onready var joueur: Personnage = get_parent()
@onready var camera: Camera3D = $Camera


func _ready() -> void:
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

	souris = souris.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))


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
