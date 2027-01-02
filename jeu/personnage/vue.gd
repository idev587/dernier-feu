class_name Vue
extends Node3D
## Les yeux du joueur : la souris, le balancement des pas, le choc quand on retombe.

const YEUX := 1.66                      # hauteur des yeux
const SOURIS := 0.0021                  # vitesse de la souris
const LIMITE := deg_to_rad(86.0)
const CHAMP := 70.0
const CHAMP_COURSE := 76.0
const SUIVI := 13.0                     # à quelle allure les yeux suivent les bosses du sol (plus petit : plus doux)

var lacet := 0.0
var tangage := 0.0
var phase := 0.0                        # où on en est dans la foulée (2 pas = un tour complet)
var pas := 0.0                          # 0 immobile, 1 en marche ou en course
var course := 0.0                       # 0 en marche, 1 en pleine course
var souris := Vector2.ZERO              # vitesse récente de la souris, pour les bras
var choc := 0.0                         # enfoncement au moment où on retombe

var abaisse := 0.0                      # de combien les yeux descendent (accroupi, glissade)
var glisse := 0.0                       # 1 en pleine glissade
var recul_champ := 0.0                  # un petit coup de zoom qui se calme (choc, trouvaille)
var zoom := 0.0                         # 1 : on vise avec l'arc ou l'arbalète
var hausse := 0.0                       # de combien la monture nous élève
var longue_vue := 0.0                   # 1 : l'œil dans la longue-vue

var frappe: Frappe                      # les coups de poing

var _voile: MeshInstance3D = null       # le planeur, au-dessus de la tête
var _ouvre := 0.0
var _secousse := 0.0                    # 0 à 1 : l'image tremble, puis se calme
var _coup := Vector3.ZERO               # le corps encaisse le coup : x côté, y tangage, z avance
var _coup_vitesse := Vector3.ZERO
var _temps := 0.0
var _choc_vitesse := 0.0
var _penche := 0.0
var _yeux_y := 0.0                      # hauteur lissée du corps : le cou absorbe les petites bosses
var _yeux_vitesse := 0.0

@onready var joueur: Personnage = get_parent()
@onready var camera: Camera3D = $Camera


func _ready() -> void:
	Options.lis()
	frappe = Frappe.new()
	frappe.name = "Frappe"
	add_child(frappe)
	joueur.atterri.connect(_atterri)
	joueur.saute.connect(_saute)
	joueur.se_hisse.connect(func(duree: float) -> void:
		frappe.geste("grimpe")
		Sons.joue_ici(self, "grimpe")
		_choc_vitesse -= 0.35)
	joueur.glissade.connect(func() -> void:
		Sons.joue_ici(self, "glissade")
		_choc_vitesse -= 0.9)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## « _input » et non « _unhandled_input » : la caméra reçoit la souris avant l'interface, rien à l'écran ne peut la bloquer.
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Touches.en_jeu() and not (joueur.fige and Touches.essai):
		var vite := SOURIS * Options.souris * lerpf(1.0, 0.25, longue_vue) * lerpf(1.0, 0.68, zoom)
		lacet -= e.relative.x * vite
		tangage = clampf(tangage - e.relative.y * vite, -LIMITE, LIMITE)
		souris += e.relative


func _process(delta: float) -> void:
	joueur.orientation = lacet
	joueur.tangage = tangage
	avance_la_foulee(delta)

	# Ressort du choc : ça descend vite et ça remonte en douceur. Par petits pas : après une image très longue, il ne s'emballe pas.
	var pas_ := ceili(minf(delta, 0.25) / 0.017)
	for k in pas_:
		var d := minf(delta, 0.25) / pas_
		_choc_vitesse += (-choc * 170.0 - _choc_vitesse * 21.0) * d
		choc += _choc_vitesse * d

	# La tête monte et descend à chaque pas. En marchant, c'est rond ; en courant, on décolle un peu
	# et le bas du mouvement est plus sec : c'est le pied qui se pose.
	var s := sin(phase)
	var rond := s * s
	var bond := sqrt(s * s + 0.03) - 0.17
	var foulee := lerpf(rond, bond * 1.18, course)
	var ampleur := pas * lerpf(0.030, 0.052, course)
	var haut := (foulee - 0.5) * ampleur
	var cote := cos(phase) * pas * lerpf(0.014, 0.024, course)

	var corps := joueur.get_global_transform_interpolated().origin
	global_transform = Transform3D(Basis(Vector3.UP, lacet), corps)

	var marche_cote := joueur.velocity.dot(global_basis.x) / Personnage.COURSE
	glisse = lerpf(glisse, 1.0 if joueur.en_glissade else 0.0, 1.0 - exp(-10.0 * delta))
	abaisse = lerpf(abaisse, 0.86 if joueur.en_glissade else 0.72 if joueur.baisse else 0.0, 1.0 - exp(-13.0 * delta))
	var m := joueur.monture as Predateur
	hausse = lerpf(hausse, 1.64 * m.a.taille() + 0.86 - YEUX if m != null else 0.0, 1.0 - exp(-7.0 * delta))
	var virage := clampf(souris.x * 0.00016, -0.020, 0.020) * pas          # on se penche dans les virages
	_penche = lerpf(_penche, -marche_cote * 0.034 - virage + glisse * 0.055, 1.0 - exp(-8.0 * delta))
	var grimpe := sin(joueur.hisse * PI) if joueur.hisse < 1.0 else 0.0
	var remous := sin(Time.get_ticks_msec() * 0.0011) * 0.012 if joueur.plonge else 0.0
	recul_champ = lerpf(recul_champ, 0.0, 1.0 - exp(-11.0 * delta))

	camera.position = Vector3(cote, YEUX + plafonne(hausse) - abaisse + haut * (1.0 - glisse) + choc + suit_le_sol(corps.y, delta), 0)
	camera.rotation = Vector3(
		tangage + choc * 0.35 + (foulee - 0.5) * pas * lerpf(0.0030, 0.0075, course) - grimpe * 0.13,
		0.0,
		_penche + cos(phase) * pas * lerpf(0.0022, 0.0062, course) * (1.0 - glisse) + grimpe * 0.045 + remous)
	camera.fov = Options.champ * (lerpf(1.0, CHAMP_COURSE / CHAMP, maxf(course, glisse * 1.6)) - recul_champ) * lerpf(1.0, 0.22, longue_vue) * lerpf(1.0, 0.70, smoothstep(0.0, 1.0, zoom))
	secoue(delta)

	montre_le_planeur(delta)
	if joueur.en_glissade:
		pas = 0.0
	souris = souris.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))


## La toile se déploie d'un coup sec, puis penche dans les virages.
func montre_le_planeur(delta: float) -> void:
	_ouvre = move_toward(_ouvre, 1.0 if joueur.plane else 0.0, delta * 4.5)
	if _ouvre <= 0.0:
		if _voile != null:
			_voile.visible = false
		return
	if _voile == null:
		_voile = Modeles.pose(self, "planeur")
	_voile.visible = true
	var k := 1.0 - pow(1.0 - _ouvre, 3.0)
	var bat := sin(_temps * 5.3) * 0.010 + sin(_temps * 11.7) * 0.005
	_voile.transform = Transform3D(Basis.from_euler(Vector3(tangage * 0.35 + bat, 0.0, -_penche * 2.2)).scaled(Vector3(lerpf(0.15, 1.0, k), 1.0, 1.0)), Vector3(0, YEUX + lerpf(0.05, 0.25, k) + bat, -0.30))


## Sur une monture, sous un plafond : on baisse la tête.
func plafonne(h: float) -> float:
	if h < 0.05:
		return h
	var bas := joueur.global_position + Vector3.UP * (YEUX - 0.1)
	var q := PhysicsRayQueryParameters3D.create(bas, bas + Vector3.UP * (h + 0.35), 1, [joueur.get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return h if r.is_empty() else clampf(r.position.y - bas.y - 0.35, 0.0, h)


## Le sol est plein de petites bosses. Les jambes et le cou en absorbent une partie : les yeux glissent
## au-dessus au lieu de sauter à chacune. Rend l'écart à ajouter à la hauteur des yeux.
func suit_le_sol(corps_y: float, delta: float) -> float:
	var ecart := corps_y - _yeux_y
	if absf(ecart) > 1.0 or delta <= 0.0 or joueur.vol:   # téléporté, ou il vole : on repart de zéro
		_yeux_y = corps_y
		_yeux_vitesse = 0.0
		return 0.0

	delta = minf(delta, 0.034)
	if joueur.au_sol:
		_yeux_vitesse += ecart * SUIVI * SUIVI * delta
		_yeux_y += (_yeux_vitesse + 2.0 * SUIVI * ecart) * delta
	else:                                                 # en l'air ou à la nage : pas de bosse à absorber
		_yeux_vitesse = joueur.velocity.y
		_yeux_y = corps_y - ecart * exp(-16.0 * delta)
	_yeux_y = clampf(_yeux_y, corps_y - 0.55, corps_y + 0.45)      # une marche avalée d'un coup : les yeux montent en douceur
	return _yeux_y - corps_y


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

	# Le corps tourne avec les épaules : un peu vers l'arrière quand le poing se charge, puis il accompagne le coup.
	var corps := frappe.corps()
	var f := _secousse * _secousse * (1.0 if Options.secousses else 0.0)
	var b := Vector3(sin(_temps * 53.0) + sin(_temps * 31.0 + 1.0), sin(_temps * 47.0 + 2.0) + sin(_temps * 29.0), sin(_temps * 41.0 + 4.0)) * f
	camera.position += Vector3(-corps.x * 0.020 + b.x * 0.010, -corps.y * 0.014 + b.y * 0.012, -corps.y * 0.055)
	if frappe.bras.maniement.outil != "":              # avec un outil, la tête accompagne le geste
		camera.rotation += frappe.bras.maniement.corps * (PI / 180.0)
	camera.rotation += Vector3(_coup.y * 0.55 - corps.y * 0.012 + b.y * 0.010, _coup.x * 0.40 + corps.x * 0.021 + b.x * 0.008, -corps.x * 0.019 + b.z * 0.012)


func avance_la_foulee(delta: float) -> void:
	var v := joueur.vitesse_au_sol()
	var veut_pas := clampf(v / Personnage.MARCHE, 0.0, 1.0) if joueur.au_sol else 0.0
	var veut_course := smoothstep(Personnage.MARCHE + 0.4, Personnage.COURSE - 0.5, v) if joueur.en_course or course > 0.5 else 0.0
	pas = lerpf(pas, veut_pas, 1.0 - exp(-9.0 * delta))
	course = lerpf(course, veut_course, 1.0 - exp(-8.0 * delta))

	# Un tour de foulée = deux pas ; les pas s'allongent quand on court.
	var longueur := lerpf(3.3, 5.4, course) if joueur.monture == null else lerpf(4.2, 9.5, course)
	phase = fmod(phase + v / longueur * TAU * delta * (1.0 if joueur.au_sol else 0.25), TAU)


func _atterri(vitesse: float) -> void:
	_choc_vitesse -= clampf(vitesse * 0.16, 0.2, 1.6)


func _saute() -> void:
	_choc_vitesse += 0.35
