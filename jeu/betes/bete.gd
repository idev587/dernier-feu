class_name Bete
extends AnimatableBody3D
## Le corps d'une bête, quand on est près d'elle : elle marche, broute, picore, se couche, dort, fuit ou nous suit.
##
## Elle réfléchit quelques fois par seconde (pense) et bouge à chaque image (_process). Elle ne passe pas par le moteur physique :
## elle regarde devant elle et contourne. Ainsi, vingt poules ne coûtent presque rien.

const REFLEXION := 0.16
const LOIN := 45.0                      # au-delà, elle bouge moins souvent

var a: Animal
var betes: Betes
var f: Dictionary
var etat := "repos"                     # repos, va, broute, occupe, couche, dort, fuit, suit, mange, boit, nid, parade, morte
var reste := 0.0                        # secondes avant de faire autre chose
var but := Vector3.INF
var allure := "marche"
var vitesse := 0.0
var cap := 0.0
var couchee := false

var modele: Node3D
var _nom_du_modele := ""
var _anim: AnimationPlayer
var _regard: Regard
var _geste := ""
var _prochain := 0.0
var _cible_cap := 0.0
var _ecart := 0.0                       # pour contourner : de combien on s'écarte du but
var _cote := 1.0
var _bloque := 0.0
var _plancher := -INF                   # une fondation sous ses pieds
var _perche := 0.0                      # une poule montée sur une mangeoire, dans un nid
var _perche_voulu := 0.0
var _arrive := Callable()
var _proche := 0.5
var _penche := Vector3.UP
var _cri := 0.0
var _alerte := 0.0                      # elle nous a vus : elle reste sur ses gardes
var _menace := Vector3.INF
var _mache := 0.0                       # sauvage : elle finit sa bouchée avant d'en reprendre
var _temps := 0.0
var _piece: Piece = null                # la mangeoire, l'abreuvoir ou le nid où elle va
var _vise := 0.0
var _visible := true
var _dt := 0.0
var _colere := 0.0                      # un taureau qu'on a frappé
var _mue := 0.0
var _nage := false
var brule := 0.0                        # secondes de flammes (flèche enflammée, Lame du Dernier Feu)
var entrave := 0.0                      # pris dans une bolas ou un piège
var _flamme: Foyer = null


static func cree(animal: Animal, betes_: Betes) -> Bete:
	var b: Bete = load("res://betes/predateur.gd").new() if animal.espece == "raptor" else Bete.new()
	b.a = animal
	b.betes = betes_
	b.f = animal.fiche()
	return b


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sync_to_physics = false
	collision_mask = 0
	collision_layer = 1 if a.espece != "poule" else Betes.CALQUE_PETITES
	cap = a.lacet
	_cible_cap = cap
	_prochain = randf() * REFLEXION
	_cri = randf_range(6.0, 40.0)
	habille()
	var oeil := VisibleOnScreenNotifier3D.new()
	oeil.aabb = AABB(Vector3(-1.2, -0.1, -2.2), Vector3(2.4, 2.2, 3.6)) if a.espece != "poule" else AABB(Vector3(-0.3, -0.05, -0.4), Vector3(0.6, 0.7, 0.8))
	oeil.screen_entered.connect(func() -> void: _visible = true)
	oeil.screen_exited.connect(func() -> void: _visible = false)
	add_child(oeil)
	global_position = a.place
	global_position.y = sol_ici()
	rotation.y = cap
	if a.endormie > 0.0:
		couchee = true
		etat = "dort"
		joue("dort", 0.0)
	else:
		joue("repos", 0.0)
		reste = randf_range(0.5, 4.0)


## Prend le corps de son âge, et sa robe à elle.
func habille() -> void:
	var nom := a.modele()
	if nom != _nom_du_modele:
		if modele:
			modele.queue_free()
			_regard = null
		_nom_du_modele = nom
		modele = Peaux.modele(nom)
		add_child(modele)
		var s: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
		_anim = AnimationPlayer.new()
		s.get_parent().add_child(_anim)
		_anim.root_node = _anim.get_path_to(s.get_parent())
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL      # une bête lointaine bouge moins souvent
		_anim.add_animation_library("", Peaux.gestes(nom))
		_regard = Regard.new()
		s.add_child(_regard)
		_regard.regle(s, {"cou1": 0.25, "cou2": 0.35, "tete": 0.40})
		_geste = ""
		Peaux.colore(modele, a)
	taille()


## Sa taille du moment, et la forme solide qui va avec.
func taille() -> void:
	var t := a.taille()
	modele.scale = Vector3.ONE * t
	if absf(t - _taille) < 0.015 and _formes_de == _nom_du_modele:
		return
	_taille = t
	_formes_de = _nom_du_modele
	for c in get_children():
		if c is CollisionShape3D:
			c.queue_free()
	for l: Array in Peaux.solides(_nom_du_modele):        # [rayon, longueur, milieu, couchée]
		var c := CollisionShape3D.new()
		var g := CapsuleShape3D.new()
		g.radius = l[0] * t
		g.height = l[1] * t
		c.shape = g
		c.position = l[2] * t
		if l[3]:
			c.rotation.x = PI / 2.0
		add_child(c)

var _taille := 0.0
var _formes_de := ""


# ---------------------------------------------------------------- les gestes
func joue(geste: String, fondu := 0.28, vite := 1.0) -> void:
	_anim.speed_scale = vite
	if geste == _geste:
		return
	_geste = geste
	_anim.play(geste, fondu)
	if _anim.get_animation(geste).loop_mode != Animation.LOOP_NONE and fondu == 0.0:
		_anim.seek(randf() * _anim.current_animation_length, true)


func duree(geste: String) -> float:
	return _anim.get_animation(geste).length


## Un geste entier, pendant lequel elle ne fait rien d'autre.
func fait(geste: String, suite := "repos") -> float:
	leve_toi()
	etat = "occupe"
	but = Vector3.INF
	reste = duree(geste)
	joue(geste, 0.22)
	_suite = suite
	return reste

var _suite := "repos"


func crie(force := 0.0) -> void:
	_cri = randf_range(25.0, 75.0) if a.espece == "vache" else randf_range(5.0, 18.0)
	var nom: String = f.sons["petit" if a.petit() and (a.espece == "vache" or a.age < 0.35) else a.sexe]
	if a.espece == "poule" and not a.petit() and a.sexe == "m" and Journee.heure > 5.0 and Journee.heure < 11.0 and randf() < 0.45 and etat in ["repos", "broute"]:
		fait("chante")
		nom = "cocorico"
	elif a.espece == "vache" and etat in ["repos", "broute"] and not couchee and _visible:
		if randf() < 0.45 and not a.petit() and a.sexe == "f":
			nom = "meuh_bas"
		else:
			fait("beugle")
	var gros := a.espece == "vache"
	get_tree().create_timer(0.35 if nom == "cocorico" or _geste == "beugle" else 0.01, false).timeout.connect(func() -> void:
		if is_inside_tree():
			Sons.joue(self, nom, global_position + Vector3.UP * (1.2 if gros else 0.3), force, lerpf(0.93, 1.07, a.genes.motif) * (lerpf(1.12, 1.0, a.age) if a.petit() else 1.0), 15.0 if gros or nom == "cocorico" else 5.0))


func couche_toi() -> void:
	if couchee:
		return
	couchee = true
	but = Vector3.INF
	joue("se_couche", 0.25)
	_apres_couchee = duree("se_couche")

var _apres_couchee := 0.0

func leve_toi() -> void:
	if not couchee:
		return
	couchee = false
	joue("se_leve", 0.2)
	_debout_dans = duree("se_leve") * 0.92

var _debout_dans := 0.0                 # elle se relève : elle ne marche pas encore


# ---------------------------------------------------------------- à chaque image
func _process(delta: float) -> void:
	_temps += delta
	_dt += delta
	var loin := betes.loin_de(global_position)
	if loin > LOIN and Engine.get_process_frames() % 3 != a.numero % 3 or not _visible and loin > 12.0 and Engine.get_process_frames() % 6 != a.numero % 6:
		return
	delta = minf(_dt, 0.25)
	_dt = 0.0
	if a.morte:
		_anim.advance(delta)
		return
	_debout_dans -= delta
	reste -= delta
	entrave = maxf(entrave - delta, 0.0)
	if brule > 0.0 or _flamme != null:
		flambe(delta)
		if a.morte:
			return
	_cri -= delta
	_mache -= delta
	_alerte -= delta
	_colere -= delta
	if _apres_couchee > 0.0:
		_apres_couchee -= delta
		if _apres_couchee <= 0.0 and couchee:
			joue("dort" if etat == "dort" else "couche", 0.3)
	_prochain -= delta
	_sonde -= delta
	if _prochain <= 0.0:
		_prochain = REFLEXION if loin < LOIN else REFLEXION * 3.0
		pense()
		if not is_inside_tree() or a.morte:
			return
		regarde_devant()
	bouge(delta)
	_mue -= delta
	if _mue <= 0.0:
		_mue = 4.0
		if a.petit() or _nom_du_modele != a.modele():
			habille()
	if _cri <= 0.0 and not etat in ["dort", "nid"] and (not couchee or a.espece == "poule"):
		crie(-3.0)


func bouge(delta: float) -> void:
	if entrave > 0.0:
		but = Vector3.INF
		vitesse = 0.0
	var voulue := 0.0
	var t := a.taille()
	if but != Vector3.INF and _debout_dans <= 0.0 and not couchee:
		var vers := but - global_position
		vers.y = 0.0
		var d := vers.length()
		if d < _proche:
			but = Vector3.INF
			if _arrive.is_valid():
				var suite := _arrive
				_arrive = Callable()
				suite.call()
				if not is_inside_tree():
					return
		else:
			voulue = f.vitesses[allure] * t * (1.0 if allure == "marche" else a.genes.vite)
			if d < 1.6 * f.devant and allure != "course":
				voulue *= clampf(d / (1.6 * f.devant), 0.45, 1.0)
			if _nage:
				voulue = minf(voulue, 1.2)
			_cible_cap = atan2(-vers.x, -vers.z) + _ecart
			voulue *= clampf(1.25 - absf(angle_difference(cap, _cible_cap)) * 0.75, 0.0 if allure == "marche" else 0.35, 1.0)
	vitesse = move_toward(vitesse, voulue, delta * (4.0 if voulue > vitesse else 6.0) * maxf(t, 0.3))
	var tourne: float = f.tourne * (1.0 if allure == "marche" else 1.7)
	var avant := cap
	if _debout_dans <= 0.0 and not couchee:
		cap = rotate_toward(cap, _cible_cap, delta * tourne * (1.0 if vitesse > 0.05 else 0.55))
	if vitesse > 0.02:
		avance(vitesse * delta, avant)
	if _sonde <= 0.0 or vitesse > 0.02 or avant != cap:
		degage_toi(delta)
	_perche = move_toward(_perche, _perche_voulu, delta * 1.6)
	var h := sol_ici()
	global_position.y = lerpf(global_position.y, h + _perche, 1.0 - exp(-16.0 * delta)) if absf(global_position.y - h - _perche) < 1.5 else h + _perche
	var n := Carte.normale(global_position.x, global_position.z) if _plancher < -999.0 and not Carte.hauteurs.is_empty() and not _nage else Vector3.UP
	_penche = _penche.lerp(Vector3.UP.lerp(n, 0.85 if a.espece != "poule" else 0.5), 1.0 - exp(-7.0 * delta)).normalized()
	var droite := Vector3(cos(cap), 0, -sin(cap))
	droite = (droite - _penche * droite.dot(_penche)).normalized()
	basis = Basis(droite, _penche, droite.cross(_penche))

	# le pas qui va avec la vitesse
	if etat != "occupe" and not couchee and _debout_dans <= 0.0:
		var tourne_sur_place := absf(angle_difference(avant, cap)) / maxf(delta, 0.001)
		if vitesse > 0.06 * t or tourne_sur_place > 0.25:
			var pas: String = f.allures["marche" if vitesse < 1.75 * f.vitesses.marche * t else "trot" if vitesse < 1.5 * f.vitesses.trot * t else "course"]
			var normale: float = _anim.get_animation(pas).get_meta("vitesse", 1.0) * t
			joue(pas, 0.22, clampf(maxf(vitesse, tourne_sur_place * 0.35 * f.devant) / normale, 0.35, 1.7))
		elif _geste in ["marche", "trot", "galop", "course"] or etat in ["mange", "boit", "broute"]:
			joue(sur_place(), 0.35)
	_regarde_la_ou_il_faut(delta)
	_anim.advance(delta)


# ---------------------------------------------------------------- ne rien traverser
var _sonde := 0.0
var _contre := 0.0                      # depuis combien de temps elle pousse contre quelque chose

## Son corps, vu du dessus : le nez, l'épaule, la croupe, de chaque côté.
func points_du_corps(ici: Vector3, angle: float) -> PackedVector3Array:
	var t := a.taille()
	var r: float = f.rayon * 0.80 * t
	var avant_ := Vector3(-sin(angle), 0, -cos(angle))
	var cote := Vector3(avant_.z, 0, -avant_.x) * r
	if a.espece == "poule":
		return [ici + avant_ * r, ici - avant_ * r, ici + cote, ici - cote]
	return [ici + avant_ * 1.25 * t, ici + avant_ * 0.75 * t + cote, ici + avant_ * 0.75 * t - cote, ici + cote, ici - cote, ici - avant_ * 0.80 * t + cote, ici - avant_ * 0.80 * t - cote]


## Combien de ces points sont dans un rocher ou un tronc.
func touche(ici: Vector3, angle: float) -> int:
	var n := 0
	for p in points_du_corps(ici, angle):
		if Carte.bouche(p.x, p.z):
			n += 1
	return n


## Un pas en avant. Si un rocher est là, elle glisse le long ; si rien ne passe, elle s'arrête.
func avance(pas: float, cap_d_avant: float) -> void:
	var gene := touche(global_position, cap)
	if gene > touche(global_position, cap_d_avant):            # en tournant, sa croupe toucherait : elle tourne moins vite
		cap = lerp_angle(cap_d_avant, cap, 0.25)
		gene = touche(global_position, cap)
	for angle: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var p := global_position + Vector3(-sin(cap + angle), 0, -cos(cap + angle)) * pas * (1.0 if angle == 0.0 else 0.6)
		if touche(p, cap) <= gene and (gene == 0 or angle != 0.0 or not Carte.bouche(p.x - sin(cap) * 0.8 * a.taille(), p.z - cos(cap) * 0.8 * a.taille())):
			global_position = p
			_contre = maxf(_contre - pas, 0.0) if angle == 0.0 else _contre
			return
	vitesse *= 0.5
	_contre += 0.05
	if _contre > 0.6:                                        # elle n'insiste pas
		_contre = 0.0
		_bloque += 2.0
		_ecart = (1.9 if randf() < 0.5 else -1.9)


## Elle s'est retrouvée contre (ou dans) un rocher : elle s'en écarte tout de suite.
func degage_toi(delta: float) -> void:
	_sonde = 0.5
	var pousse := Vector3.ZERO
	for p in points_du_corps(global_position, cap):
		if Carte.bouche(p.x, p.z):
			pousse += Vector3(global_position.x - p.x, 0, global_position.z - p.z).normalized()
			for d: Vector3 in [Vector3(0.7, 0, 0), Vector3(-0.7, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)]:
				if not Carte.bouche(p.x + d.x, p.z + d.z):
					pousse += d
	if pousse != Vector3.ZERO and not couchee:
		global_position += pousse.normalized() * minf(maxf(vitesse, 0.9) * delta, 0.12)
		_sonde = 0.0


## Elle brûle.
func flambe(delta: float) -> void:
	if _flamme == null:
		_flamme = Foyer.new()
		_flamme.gros = 0.55 if a.espece != "poule" else 0.22
		_flamme.a_l_abri = true
		_flamme.bois = INF
		_flamme.position = Vector3(0, 1.15 if a.espece != "poule" else 0.15, 0) * a.taille()
		add_child(_flamme)
	brule -= delta
	a.vie -= Armes.BRULE * delta
	if a.vie <= 0.0 and not a.morte:
		betes.meurt(a)
	if brule <= 0.0 or a.morte:
		_flamme.queue_free()
		_flamme = null
		brule = 0.0


## Le geste pour manger ce qu'on lui donne.
func mord_dedans() -> String:
	return "auge" if a.espece == "vache" else "picore"


## Ce qu'elle fait quand elle ne marche pas.
func sur_place() -> String:
	match etat:
		"mange": return "auge" if a.espece != "poule" else "picore"
		"boit": return "boit"
		"broute": return _herbe
	return "repos"

var _herbe := "broute"                  # broute, picore ou gratte


## Le sol sous ses pieds : la terre, un plancher, ou la surface de l'eau quand elle nage.
func sol_ici() -> float:
	if Carte.hauteurs.is_empty():
		return 0.0
	var h := Carte.hauteur(global_position.x, global_position.z)
	var eau := Carte.eau(global_position.x, global_position.z)
	var creux := 1.02 * a.taille() if a.espece != "poule" else 0.16 * a.taille()
	_nage = eau - h > creux
	if _nage:
		return eau - creux
	return maxf(h, _plancher)


# ---------------------------------------------------------------- réfléchir
func pense() -> void:
	sent_le_sol()
	if a.endormie > 0.0:
		if etat != "dort":
			etat = "dort"
			but = Vector3.INF
			couche_toi()
		return
	if etat == "dort" and couchee and not a.a_nous:          # elle se réveille
		etat = "occupe"
		_suite = "repos"
		leve_toi()
		reste = 1.0
		_alerte = 0.0
	if etat == "occupe":
		if reste <= 0.0:
			etat = _suite
			reste = randf_range(1.0, 3.0)
			if _debout_dans <= 0.0 and not couchee:
				joue("repos", 0.35)
		return
	if not a.a_nous and a_peur():
		return
	if a.a_nous and a.ordre == "suis" and etat != "nid":
		suis()
		return
	if etat == "fuit":
		if but == Vector3.INF or reste <= 0.0:
			etat = "repos"
			but = Vector3.INF
			reste = randf_range(1.5, 4.0)
		return
	if etat in ["mange", "boit", "nid", "parade"]:
		continue_(etat)
		return
	if etat == "va" and but != Vector3.INF and reste > 0.0:
		return
	if a.a_nous and besoins():
		return
	if reste > 0.0:
		return
	flane()


## Rien de spécial à faire.
func flane() -> void:
	but = Vector3.INF
	_perche_voulu = 0.0
	var nuit := Journee.heure > 20.6 or Journee.heure < 5.4
	if nuit:
		if not couchee:
			couche_toi()
		etat = "couche"
		reste = randf_range(20.0, 50.0)
		return
	var t := randf()
	if couchee:
		if t < 0.7:
			reste = randf_range(8.0, 20.0)
			return
		leve_toi()
		etat = "repos"
		reste = _debout_dans + 1.0
		return
	if a.espece == "vache":
		if t < 0.50:
			etat = "broute"
			_herbe = "broute"
			joue("broute", 0.55)
			reste = randf_range(8.0, 22.0)
		elif t < 0.78:
			promene(7.0)
		elif t < 0.94:
			etat = "repos"
			joue("repos", 0.4)
			reste = randf_range(4.0, 9.0)
		else:
			etat = "couche"
			couche_toi()
			reste = randf_range(20.0, 45.0)
	else:
		if t < 0.48:
			etat = "broute"
			_herbe = "picore"
			joue("picore", 0.18, randf_range(0.9, 1.15))
			reste = duree("picore") * randi_range(1, 3)
		elif t < 0.60 and a.age > 0.3:
			etat = "broute"
			_herbe = "gratte"
			joue("gratte", 0.18)
			reste = duree("gratte") * randi_range(1, 2)
		elif t < 0.88:
			promene(3.2)
		elif t < 0.97:
			etat = "repos"
			joue("repos", 0.25)
			reste = randf_range(1.5, 5.0)
		else:
			etat = "couche"
			couche_toi()
			reste = randf_range(8.0, 16.0)


func promene(loin: float) -> void:
	var p := Vector3.INF
	if a.a_nous and a.enclos != null and a.ordre != "reste":
		p = a.enclos.au_hasard()
		var d := p - global_position
		d.y = 0
		if d.length() > loin * 1.6:
			p = global_position + d.normalized() * loin * randf_range(0.6, 1.6)
	else:
		var autour := global_position
		var centre := betes.centre_de(a)
		if centre != Vector3.INF:
			var d := centre - global_position
			d.y = 0
			if d.length() > (17.0 if a.espece != "poule" else 8.0):
				autour += d.normalized() * loin
		elif a.petit() and a.mere > 0:
			var mere := betes.par_numero(a.mere)
			if mere != null and mere.bete != null:
				autour = mere.bete.global_position
		var angle := randf() * TAU
		p = autour + Vector3(cos(angle), 0, sin(angle)) * loin * randf_range(0.35, 1.0)
	if betes.praticable(p, self):
		va(p, "marche")
	else:
		reste = 0.4


func va(ou: Vector3, comment := "marche", proche := 0.0, suite := Callable()) -> void:
	leve_toi()
	etat = "va"
	but = ou
	allure = comment
	_proche = proche if proche > 0.0 else 0.45 if a.espece != "poule" else 0.14
	_arrive = suite
	_ecart = 0.0
	_bloque = 0.0
	_perche_voulu = 0.0
	reste = global_position.distance_to(ou) / (f.vitesses[comment] * a.taille()) * 1.8 + 4.0


# ---------------------------------------------------------------- sauvage
## Trop de bruit, trop près : elle s'en va. En s'approchant doucement, elle se laisse faire.
func a_peur() -> bool:
	if _colere > 0.0:
		return charge()
	var j := betes.partie.joueur
	var d := loin_du_joueur()
	var i := betes.bruit()
	var bas: float = f.peur[i] * lerpf(1.0, 0.30, a.confiance)
	if betes.immobile > 1.0:
		bas *= 0.55
	if _menace != Vector3.INF:                          # un coup, ou une autre qui détale
		fuis(_menace)
		_menace = Vector3.INF
		return true
	if a.bete_calme > 0.0 and i > 0:                    # elle vient de manger dans notre main
		bas *= 0.4
	if d < bas and absf(j.global_position.y - global_position.y) < 5.0:
		if i == 0 or d < bas * 0.72 or _alerte > 0.0 and _alerte < 1.2:
			fuis(j.global_position)
			betes.alerte(self, j.global_position)
			return true
		if _alerte <= 0.0:
			_alerte = 3.0
			etat = "repos"
			leve_toi()
			but = Vector3.INF
			if _debout_dans <= 0.0:
				joue("repos", 0.3)
			reste = 2.5
		return true
	# Accroupi sans bouger, avec ce qu'elle aime dans le sac : elle vient voir.
	if betes.immobile > 2.0 and d < 15.0 and d > f.devant + 1.1 and i == 2 and etat in ["repos", "broute"] and _mache <= 0.0 and betes.a_a_manger(a) != "":
		var vers: Vector3 = j.global_position + (global_position - j.global_position).normalized() * (f.devant + 0.75)
		va(vers, "marche", 0.5)
		reste = 12.0
		return true
	return false


func fuis(de: Vector3) -> void:
	var d := global_position - de
	d.y = 0
	d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
	var n := 0
	for angle: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var p := global_position + d.rotated(Vector3.UP, angle + randf_range(-0.2, 0.2)) * randf_range(11.0, 18.0) * (1.0 if a.espece != "poule" else 0.55)
		n += 1
		if betes.praticable(p, self) or n == 7:
			va(p, "course", 1.0)
			break
	etat = "fuit"
	reste = 7.0
	if a.espece == "poule":
		Sons.joue(self, "caquete" if a.age > 0.35 else "piou", global_position, -2.0, 1.0, 7.0)
		if randf() < 0.6 and a.age > 0.3:
			Sons.joue(self, "aile", global_position, 0.0, 1.0, 5.0)


## Le taureau qu'on a frappé fonce sur nous.
func charge() -> bool:
	var j := betes.partie.joueur
	var d := loin_du_joueur()
	if d > 30.0 or not betes.partie.vie.vivant or j.vol:
		_colere = 0.0
		return false
	if d < f.devant + 1.0:
		if etat != "occupe":
			_cible_cap = atan2(-(j.global_position.x - global_position.x), -(j.global_position.z - global_position.z))
			fait("coup")
			get_tree().create_timer(0.34, false).timeout.connect(func() -> void:
				if is_inside_tree() and loin_du_joueur() < f.devant + 1.5:
					betes.encorne(self))
			_colere -= 4.0
		return true
	but = j.global_position
	allure = "course"
	etat = "va"
	reste = 2.0
	_proche = 0.4
	leve_toi()
	return true


func loin_du_joueur() -> float:
	var p := betes.partie.joueur.global_position
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


# ---------------------------------------------------------------- apprivoisée
func suis() -> void:
	var j := betes.partie.joueur
	var d := loin_du_joueur()
	var arret: float = f.devant + (1.9 if a.espece != "poule" else 1.0) + 0.35 * betes.rang(a)
	if etat in ["mange", "boit"]:
		_perche_voulu = 0.0
	etat = "suit"
	if d > 46.0 and not _visible:
		if betes.rejoins(self):
			return
	if d < arret + (0.9 if but == Vector3.INF else 0.0):
		but = Vector3.INF
		if vitesse < 0.05 and betes.immobile > 5.0 and _geste == "repos" and reste <= 0.0:      # on s'est arrêté : elle grignote en attendant
			reste = randf_range(5.0, 9.0)
			if randf() < 0.55:
				joue("broute" if a.espece != "poule" else "picore", 0.5)
		elif reste <= 0.0 and _geste in ["broute", "picore"]:
			joue("repos", 0.5)
			reste = randf_range(2.0, 5.0)
		return
	leve_toi()
	var ou := betes.chemin_vers_le_joueur(self)
	but = ou
	_proche = 0.35
	allure = "course" if d > arret + 6.5 else "trot" if d > arret + 2.6 and j.velocity.length() > 3.0 * a.taille() else "marche"


## Faim, soif, œuf à pondre, sommeil : ce qui passe avant la promenade.
func besoins() -> bool:
	if a.ordre == "reste":
		return false
	if a.espece == "poule" and a.couve != null and is_instance_valid(a.couve):
		va_au_nid(a.couve)
		return true
	if a.espece == "poule" and a.oeuf >= 1.0 and not a.petit() and a.sexe == "f":
		var nid := betes.nid_libre(a)
		if nid != null:
			va_au_nid(nid)
			return true
		etat = "nid"                                   # pas de nid : par terre
		_piece = null
		couche_toi()
		reste = 5.0
		return true
	if a.faim < 62.0 or etat == "mange":
		var m := betes.mangeoire_de(a)
		if m != null:
			_piece = m
			va(betes.place_a_table(m, self), "marche", 0.0, func() -> void: a_table("mange"))
			return true
	if a.soif < 58.0:
		var m := betes.abreuvoir_de(a)
		if m != null:
			_piece = m
			va(betes.place_a_table(m, self), "marche", 0.0, func() -> void: a_table("boit"))
			return true
	if a.espece == "poule" and (Journee.heure > 20.1 or Journee.heure < 5.3):
		var maison := betes.poulailler_de(a)
		if maison != null:
			_piece = maison
			va(maison.global_transform * Betes.PORTE_DU_POULAILLER, "marche", 0.0, func() -> void: betes.rentre(self))
			return true
	return false


func a_table(quoi: String) -> void:
	if not is_instance_valid(_piece):
		etat = "repos"
		return
	etat = quoi
	reste = 3.0
	var vers := _piece.global_position - global_position
	_cible_cap = atan2(-vers.x, -vers.z)
	if a.espece == "poule":
		_perche_voulu = 0.27 if quoi == "mange" else 0.33
	joue(sur_place(), 0.3)


func va_au_nid(nid: Piece) -> void:
	_piece = nid
	va(nid.global_transform * Vector3(0, 0, 0.55 if nid.quoi != "poulailler" else Betes.PORTE_DU_POULAILLER.z), "marche", 0.0, func() -> void:
		if not is_instance_valid(nid):
			etat = "repos"
			return
		if nid.quoi == "poulailler":
			betes.rentre(self)
			return
		etat = "nid"
		reste = 5.0
		_perche_voulu = 0.34
		global_position = nid.global_transform * Vector3(-0.24 if a.numero % 2 == 0 else 0.24, 0, 0.04)
		_cible_cap = nid.global_rotation.y + PI
		cap = _cible_cap
		couche_toi())


func continue_(quoi: String) -> void:
	match quoi:
		"mange", "boit":
			if not is_instance_valid(_piece):
				etat = "repos"
				_perche_voulu = 0.0
				reste = 0.5
				return
			if reste > 0.0:
				return
			reste = 2.6
			var encore := betes.croque(a, _piece) if quoi == "mange" else betes.avale(a, _piece)
			if quoi == "mange" and encore:
				Sons.joue(self, "arrache" if a.espece != "poule" else "cot", global_position, -3.0, 1.0, 5.0)
			if not encore:
				etat = "repos"
				_perche_voulu = 0.0
				joue("repos", 0.4)
				reste = 1.0
				promene(3.0)
		"nid":
			if a.couve != null and is_instance_valid(a.couve):
				return
			if reste <= 0.0:
				if a.oeuf >= 1.0 and a.sexe == "f":
					betes.pond(a, _piece if is_instance_valid(_piece) else null)
					Sons.joue(self, "caquete", global_position, 0.0, 1.0, 7.0)
				leve_toi()
				_perche_voulu = 0.0
				if is_instance_valid(_piece):
					global_position = _piece.global_transform * Vector3(0, 0, 0.55)
				_piece = null
				etat = "repos"
				reste = 1.5
		"parade":
			if reste <= 0.0:
				etat = "repos"
				reste = 1.0


## On s'occupe d'elle (sa fiche est ouverte) : elle ne s'en va pas.
func attend_un_peu() -> void:
	if etat in ["va", "repos", "broute"] and a.ordre != "suis":
		if etat == "va":
			but = Vector3.INF
			_arrive = Callable()
			etat = "repos"
		reste = maxf(reste, 1.5)


func plus_rien() -> void:
	etat = "repos"
	but = Vector3.INF
	_arrive = Callable()
	_perche_voulu = 0.0
	reste = 0.3


# ---------------------------------------------------------------- regarder où on met les pieds
func sent_le_sol() -> void:
	_plancher = -INF
	if betes.pieces_pres(global_position):
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.9, global_position + Vector3.DOWN * 0.8, 1, [get_rid()])
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if not r.is_empty() and r.collider is Piece and Pieces.genre(r.collider.quoi) in [Pieces.Genre.FONDATION, Pieces.Genre.PLANCHER, Pieces.Genre.PERRON]:
			_plancher = r.position.y


## Trois regards devant elle. Si c'est bouché, elle s'écarte du côté le plus libre ; si tout est bouché, elle change d'idée.
func regarde_devant() -> void:
	if but == Vector3.INF or couchee or _debout_dans > 0.0:
		_ecart = 0.0
		return
	var t := a.taille()
	var haut := 0.62 * t if a.espece != "poule" else 0.13 * t
	var loin: float = f.devant * t + 0.35 + vitesse * 0.55
	var reste_a_faire := Vector2(but.x - global_position.x, but.z - global_position.z).length()
	var franc := atan2(-(but.x - global_position.x), -(but.z - global_position.z))
	var ici := global_position + Vector3.UP * haut
	var libre := func(angle: float, d: float) -> float:
		var vers := Vector3(-sin(angle), 0, -cos(angle))
		var q := PhysicsRayQueryParameters3D.create(ici, ici + vers * d, 1, [get_rid(), betes.partie.joueur.get_rid()])
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		var v: float = d if r.is_empty() or r.collider == _piece else ici.distance_to(r.position)
		var large_: Vector3 = Vector3(vers.z, 0, -vers.x) * f.rayon * 0.9 * t
		var s := 0.35
		while s < v:                                         # et tout ce que le moteur physique ne connaît pas encore
			var q_: Vector3 = global_position + vers * s
			if Carte.bouche(q_.x + large_.x, q_.z + large_.z) or Carte.bouche(q_.x - large_.x, q_.z - large_.z):
				v = s
				break
			s += 0.4
		var p := global_position + vers * minf(v, loin * 0.8)
		if etat != "suit" and not betes.praticable(p, self):
			v = minf(v, loin * 0.4)
		return v
	if reste_a_faire < loin * 0.7:
		_ecart = move_toward(_ecart, 0.0, 0.6)
	var devant: float = libre.call(franc, minf(loin, reste_a_faire + 0.2))
	var large: float = atan2(f.rayon * t, loin * 0.6)
	if devant >= minf(loin, reste_a_faire + 0.2) - 0.05 and libre.call(franc + large, loin * 0.75) > loin * 0.55 and libre.call(franc - large, loin * 0.75) > loin * 0.55:
		_ecart = move_toward(_ecart, 0.0, 0.5)
		_bloque = maxf(_bloque - REFLEXION, 0.0)
		return
	var meilleur := 0.0
	var note := -1.0
	for angle: float in [0.5, 0.95, 1.45, 2.0]:
		for c: float in [_cote, -_cote]:
			var v: float = libre.call(franc + angle * c, loin) - angle * 0.22 * loin + (0.1 if c == _cote else 0.0)
			if v > note:
				note = v
				meilleur = angle * c
	_bloque += REFLEXION * (1.0 if note > loin * 0.35 else 2.5)
	_cote = signf(meilleur)
	_ecart = meilleur
	if _bloque > (3.5 if etat != "suit" else 6.0):
		_bloque = 0.0
		if etat == "suit":
			if not betes.rejoins(self):
				_cote = -_cote
		else:
			var manger := _arrive.is_valid()
			but = Vector3.INF
			_arrive = Callable()
			if manger:
				betes.n_y_arrive_pas(a)
			if etat != "occupe":
				etat = "repos"
				reste = 1.0


## Elle tourne la tête vers nous quand on approche.
func _regarde_la_ou_il_faut(_delta: float) -> void:
	_vise -= _delta
	if _vise > 0.0:
		return
	_vise = 0.25
	var d := loin_du_joueur()
	if d > (11.0 if a.espece != "poule" else 4.5) or _geste in ["broute", "auge", "boit", "boit_bas", "picore", "gratte", "dort", "chante", "beugle", "meurt", "galop", "course", "ailes", "coup"]:
		_regard.force = 0.0
		return
	var yeux := (betes.partie.joueur.get_node("Vue") as Vue).camera.global_position
	var l := global_transform.affine_inverse() * yeux - Vector3(0, 1.35 if a.espece != "poule" else 0.36, -1.1 if a.espece != "poule" else -0.1) * a.taille()
	var cote := atan2(-l.x, -l.z)
	_regard.force = 1.0 if absf(cote) < 2.0 else 0.0
	_regard.vers = Vector2(clampf(cote, -1.15, 1.15), clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.5, 0.45) * (0.7 if a.espece != "poule" else 1.0))


# ---------------------------------------------------------------- mourir
func meurs() -> void:
	a.morte = true
	but = Vector3.INF
	_regard.force = 0.0
	joue("meurt", 0.12)
	collision_layer = Betes.CALQUE_PETITES
