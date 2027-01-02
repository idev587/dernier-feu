class_name Personnage
extends CharacterBody3D
## Le corps du joueur : il marche, il court, il saute, il glisse, il grimpe, il nage et il plonge. Vitesses en mètres par seconde.

signal atterri(vitesse: float)
signal saute
signal decolle(vole: bool)
signal plonge_dans(vitesse: float)      # il entre dans l'eau
signal se_hisse(duree: float)           # il attrape un rebord et monte dessus
signal glissade
signal barreau                          # une main de plus sur l'échelle
signal descend_de_monture

# Les mêmes vitesses que dans ARK (marche 4,93, sprint 8,92, nage 3,0).
const MARCHE := 4.93
const COURSE := 8.92
const RECUL := 0.8            # à reculons, on va un peu moins vite
const ELAN := 30.0            # vitesse gagnée par seconde jusqu'à la marche : il répond tout de suite
const ELAN_SPRINT := 15.0     # ensuite, on monte en sprint un peu plus doucement
const TOURNE := 12.0          # en changeant de direction, l'ancien élan s'efface à cette allure
const FREIN := 14.0           # pour s'arrêter : un freinage constant...
const FROTTE := 6.0           # ... plus un autre, d'autant plus fort qu'on va vite
const ELAN_EN_L_AIR := 10.0
const GRAVITE := 18.0
const SAUT := 5.9             # environ 95 cm de haut
const NAGE := 3.0             # vitesse dans l'eau profonde
const FLOTTE := 1.30          # quand il nage, ses pieds sont à cette profondeur : la tête reste dehors
const BORD_DU_MONDE := 1345.0 # au large, on ne va pas plus loin
const VOL := 14.0             # en volant : on va où on regarde
const VOL_VITE := 48.0        # avec Maj : la map d'un bout à l'autre en une minute
const PLAFOND := 520.0        # plus haut que le plus haut des pics
const CHUTE_DOUCE := 26.0     # quand on arrête de voler, on ne tombe pas plus vite que ça
const REPIT := 0.12           # petit délai pour sauter juste après avoir quitté le sol
const MARCHE_HAUTE := 0.48    # un caillou, une racine, une marche : on passe par-dessus sans s'arrêter
const DEBOUT := 1.78          # la taille du corps
const BAISSE := 1.02          # accroupi, ou en glissade
const ACCROUPI := 2.6         # vitesse accroupi
const ELAN_GLISSADE := 11.2   # au début d'une glissade
const NAGE_SOUS_L_EAU := 3.6
const GRIMPE := 2.9           # sur une échelle
const MONTURE := 5.2          # sur le dos d'un raptor : au pas, au galop, et son saut
const MONTURE_VITE := 13.2
const MONTURE_SAUT := 8.4
const FILIN := 15.0           # tiré par le grappin
const PLANE := 9.0            # suspendu au planeur : vers l'avant, et vers le bas
const PLANE_CHUTE := 2.1

var en_course := false
var au_sol := true
var profondeur := 0.0         # hauteur d'eau au-dessus des pieds, en mètres
var nage := false
var orientation := 0.0        # vers où le joueur regarde (donné par la vue)
var fige := false             # une fenêtre est ouverte, ou il est mort : il ne bouge plus tout seul
var vie: Vie
var rapide := 1.0              # les points de compétence, et les bottes
var palmes := 1.0              # à la nage
var vol := false              # touche P : il vole
var tangage := 0.0            # regarde-t-il en haut ou en bas (donné par la vue)
var assis := false            # sur une chaise : il ne bouge plus
var en_douceur := false       # la prochaine chute ne fait pas mal (il volait juste avant)

var glisse := Vector3.ZERO    # petit déplacement à faire tout seul (se rapprocher d'un arbre pour frapper)

var monture: Node3D = null    # le raptor qu'il chevauche (Predateur)
var allonge := 1.0            # la vitesse de cette monture
var crochet := Vector3.INF    # là où le grappin est planté
var planeur := false          # il en porte un
var plane := false            # la toile est ouverte

var _apres_fil := 0.0
var _fil_sens := Vector3.FORWARD
var _fil := 0.0               # depuis combien de temps le filin le tire
var _repit := 0.0
var _saut_demande := 0.0
var _vitesse_chute := 0.0
var baisse := false           # accroupi (C)
var en_glissade := false      # il court et appuie sur C : il glisse
var plonge := false           # il nage sous l'eau
var charge := 0.0             # le poids du sac : 0 vide, 1 plein ; au-delà, il est trop chargé
var hisse := 1.0              # il monte sur un rebord : de 0 à 1 (1 : c'est fini)

var _de := Vector3.ZERO       # le rebord : d'où il part, où il arrive
var _vers := Vector3.ZERO
var _duree_hisse := 0.4
var _souffle_glissade := 0.0  # pas deux glissades collées
var _dans_l_eau := false
var _dernier_sol := 0.0       # la hauteur du dernier sol touché : on ne se hisse pas plus haut que 2,40 m au-dessus
static var echelles: Array[Node3D] = []      # toutes celles du monde
var echelle: Node3D = null     # celle où il est
var _lache := 0.0             # il vient de sauter de l'échelle
var _barreau := 0.0
var _chemin := 0.0            # il marche sur un chemin de pierres : il va plus vite
var _coince := 0.0            # depuis combien de temps il est coincé entre deux rochers, les pieds dans le vide


func _ready() -> void:
	Touches.prepare()
	floor_snap_length = 0.35      # en descendant une pente, on reste collé au sol
	floor_max_angle = deg_to_rad(50.0)
	vie = Vie.new()
	vie.name = "Vie"
	add_child(vie)
	$Forme.shape = $Forme.shape.duplicate()
	add_child(Silhouette.new())


func _physics_process(delta: float) -> void:
	var touches := Vector2.ZERO if fige else Input.get_vector("gauche", "droite", "avance", "recule")
	if Input.is_action_just_pressed("voler") and not fige and vie.vivant:
		vole(not vol)
	if assis:
		au_sol = true
		en_course = false
		return
	if hisse < 1.0:
		monte_sur_le_rebord(delta)
		return
	if vol:
		avance_en_volant(touches, delta)
		return
	if crochet != Vector3.INF:
		suis_le_filin(delta)
		return

	var avant := Basis(Vector3.UP, orientation)
	var direction := avant * Vector3(touches.x, 0, touches.y)

	regarde_l_eau()

	# On court seulement si on avance, et si on a encore du souffle.
	en_course = Input.is_action_pressed("courir") and touches.y < -0.3 and (not vie.essouffle or monture != null) and not baisse and (charge <= 1.0 or monture != null)
	se_baisse(delta, direction)
	if plonge:
		nage_sous_l_eau(touches, delta)
		return

	var vitesse := (COURSE if en_course else ACCROUPI if baisse else MARCHE) * rapide * (1.12 if vie.effets.has("vitesse") else 1.0)
	if monture != null:
		vitesse = (MONTURE_VITE if en_course else MONTURE) * allonge
	_chemin -= delta
	if _chemin > 0.0:
		vitesse *= 1.15
	vitesse *= lerpf(1.0, 0.42 if monture == null else 0.8, smoothstep(1.0, 1.35, charge))           # trop chargé : on se traîne
	if touches.y > 0.1:
		vitesse *= RECUL
	# L'eau freine de plus en plus, jusqu'à ce qu'on nage.
	vitesse = lerpf(vitesse, NAGE * palmes * (1.35 if en_course else 1.0), smoothstep(0.25, 1.15, profondeur))

	var plat := Vector3(velocity.x, 0, velocity.z)
	plat = glisse_au_sol(plat, direction, delta) if en_glissade else prend_de_l_elan(plat, direction, vitesse, delta)
	velocity.x = plat.x
	velocity.z = plat.z

	if nage:
		flotte(delta)
	elif not monte_a_l_echelle(touches, delta):
		gere_le_saut(delta)
		ouvre_le_planeur(direction, delta)
	if en_douceur:
		velocity.y = maxf(velocity.y, -CHUTE_DOUCE)
	_vitesse_chute = velocity.y

	var pas := glisse * (1.0 - exp(-13.0 * delta))
	glisse = Vector3.ZERO if glisse.length() < 0.01 or touches.y > 0.1 else glisse - pas
	velocity += pas / delta
	var avant_de_bouger := global_position
	if direction.length() > 0.1 and pas.length() < 0.004:          # le petit pas d'un coup de pioche ne nous fait pas grimper sur le rocher
		passe_par_dessus(delta)
	move_and_slide()
	velocity -= pas / delta
	for i in get_slide_collision_count():
		var sous := get_slide_collision(i).get_collider() as Piece
		if sous != null and sous.quoi == "dalles":
			_chemin = 0.7

	# Coincé entre deux rochers : il ne touche pas vraiment le sol, mais il a de quoi prendre appui. Il peut donc sauter pour sortir.
	if is_on_floor() or nage or echelle != null or global_position.distance_to(avant_de_bouger) > 0.5 * delta:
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
	if touche or nage:
		_dernier_sol = global_position.y
	# Filet de sécurité : jamais sous la terre, quoi qu'il arrive (une construction posée sur nous peut nous y pousser).
	if not Carte.hauteurs.is_empty():
		var terre := Carte.hauteur(global_position.x, global_position.z)
		if global_position.y < terre - 0.9:
			global_position.y = terre + 0.05
			velocity = Vector3.ZERO
			reset_physics_interpolation()


# ---------------------------------------------------------------- passer, grimper, glisser
## Un petit obstacle devant les pieds (caillou, racine, marche) : on monte dessus au lieu de buter.
func passe_par_dessus(delta: float) -> void:
	var plat := Vector3(velocity.x, 0, velocity.z)
	if not au_sol or nage or velocity.y > 0.5 or plat.length() < 0.8:
		return
	var vers := plat * delta
	if vers.length() < 0.05:
		vers = plat.normalized() * 0.05
	var marche := MARCHE_HAUTE if monture == null else 0.85
	if not test_move(global_transform, vers) or test_move(global_transform, Vector3.UP * marche):
		return
	var haut := global_transform.translated(Vector3.UP * marche)
	vers += plat.normalized() * 0.10
	if test_move(haut, vers):
		return
	var c := KinematicCollision3D.new()
	if not test_move(haut.translated(vers), Vector3.DOWN * marche, c) or c.get_normal().y < 0.62:
		return
	var monte := marche + c.get_travel().y
	if monte > 0.03:
		global_position.y += monte + 0.004


## Un rebord devant nous, trop haut pour sauter dessus : on l'attrape. Rend vrai si on grimpe.
func attrape_un_rebord(plus_bas := 0.80) -> bool:
	var devant := Basis(Vector3.UP, orientation) * Vector3.FORWARD
	var espace := get_world_3d().direct_space_state
	var pieds := global_position
	var loin := 0.0
	for h: float in [0.55, 1.0, 1.45]:                     # y a-t-il quelque chose devant le corps ?
		var q := PhysicsRayQueryParameters3D.create(pieds + Vector3.UP * h, pieds + Vector3.UP * h + devant * 0.95, 1, [get_rid()])
		var v := espace.intersect_ray(q)
		if not v.is_empty():
			if v.collider is Arbre:
				return false
			loin = maxf(loin, pieds.distance_to(Vector3(v.position.x, pieds.y, v.position.z)))
	if loin == 0.0:
		return false
	for plus: float in [0.30, 0.55]:
		var ici := pieds + devant * (loin + plus)
		var q := PhysicsRayQueryParameters3D.create(ici + Vector3.UP * 2.35, ici + Vector3.UP * (plus_bas - 0.05), 1, [get_rid()])
		var v := espace.intersect_ray(q)
		if v.is_empty() or v.normal.y < 0.66 or v.position.y - pieds.y > 2.15 or v.position.y - _dernier_sol > 2.40:
			continue
		var place := Transform3D(global_basis, v.position + Vector3.UP * 0.03)
		if test_move(place, Vector3.UP * 0.01) or test_move(global_transform, Vector3.UP * (v.position.y - pieds.y + 0.03)):
			continue                                        # pas la place de se tenir debout là-haut
		_de = pieds
		_vers = place.origin
		_duree_hisse = lerpf(0.30, 0.52, clampf((v.position.y - pieds.y - 0.7) / 1.4, 0.0, 1.0))
		hisse = 0.0
		plonge = false
		en_glissade = false
		velocity = Vector3.ZERO
		glisse = Vector3.ZERO
		vie.depense(4.0)
		se_hisse.emit(_duree_hisse)
		return true
	return false


## Sur une échelle : avancer fait monter (ou descendre, si on regarde vers le bas), reculer fait descendre, Espace lâche.
func monte_a_l_echelle(touches: Vector2, delta: float) -> bool:
	_lache -= delta
	echelle = null
	if _lache > 0.0 or echelles.is_empty() or monture != null:
		return false
	for e in echelles:
		var p := e.global_transform.affine_inverse() * global_position
		if absf(p.x) < 0.50 and p.z > -0.15 and p.z < 0.72 and p.y > -0.5 and p.y < 3.20:
			echelle = e
			break
	if echelle == null:
		return false
	var vers := -echelle.global_basis.z
	var face := (Basis(Vector3.UP, orientation) * Vector3.FORWARD).dot(vers)
	var monte := 0.0
	if face > 0.35:
		monte = touches.y if tangage < -0.80 and not au_sol else -touches.y
	elif au_sol:                                            # il passe devant, sans la regarder
		echelle = null
		return false
	if au_sol and monte <= 0.05:
		echelle = null
		return false
	if Input.is_action_just_pressed("sauter") and not fige:
		_lache = 0.45
		echelle = null
		velocity = -vers * 2.6 + Vector3.UP * SAUT * 0.65
		saute.emit()
		return true
	if face > 0.35:
		velocity.y = monte * GRIMPE
		velocity.x *= 0.45
		velocity.z *= 0.45
	else:                                                   # le dos tourné : il se laisse glisser
		velocity.y = maxf(velocity.y - GRAVITE * delta, -3.0)
	en_douceur = true
	_barreau += absf(velocity.y) * delta
	if _barreau > 0.50:
		_barreau = 0.0
		barreau.emit()
	return true


## D'abord vers le haut, puis vers l'avant, d'un seul mouvement.
func monte_sur_le_rebord(delta: float) -> void:
	hisse = minf(hisse + delta / _duree_hisse, 1.0)
	var haut := sin(minf(hisse * 1.35, 1.0) * PI / 2.0)
	var loin := smoothstep(0.35, 1.0, hisse)
	global_position = Vector3(lerpf(_de.x, _vers.x, loin), lerpf(_de.y, _vers.y, haut), lerpf(_de.z, _vers.z, loin))
	en_course = false
	au_sol = true
	nage = false
	profondeur = 0.0
	if hisse >= 1.0:
		velocity = Basis(Vector3.UP, orientation) * Vector3.FORWARD * 2.2          # il garde un peu d'élan
		_repit = REPIT


## C : s'accroupir. En pleine course : une glissade.
func se_baisse(delta: float, direction: Vector3) -> void:
	_souffle_glissade -= delta
	var appuie := Input.is_action_pressed("descendre") and not fige and not nage and monture == null
	var allure := vitesse_au_sol()
	if not en_glissade and appuie and not baisse and au_sol and allure > MARCHE + 1.2 and _souffle_glissade <= 0.0 and direction.length() > 0.1:
		en_glissade = true
		_souffle_glissade = 0.9
		var vers := Vector3(velocity.x, 0, velocity.z).normalized()
		velocity.x = vers.x * maxf(allure, ELAN_GLISSADE * minf(rapide, 1.2))
		velocity.z = vers.z * maxf(allure, ELAN_GLISSADE * minf(rapide, 1.2))
		vie.depense(5.0)
		glissade.emit()
	if en_glissade and (not appuie or allure < 2.8 or nage):
		en_glissade = false
	var veut := appuie or en_glissade
	if baisse and not veut and test_move(global_transform, Vector3.UP * (DEBOUT - BAISSE)):
		veut = true                                         # quelque chose au-dessus de la tête : il reste baissé
	if veut != baisse:
		baisse = veut
		var h := BAISSE if baisse else DEBOUT
		($Forme.shape as CapsuleShape3D).height = h
		$Forme.position.y = h / 2.0


## Il glisse sur ses pieds : la pente l'entraîne, l'herbe le freine.
func glisse_au_sol(plat: Vector3, direction: Vector3, delta: float) -> Vector3:
	if au_sol:
		var n := get_floor_normal()
		plat += Vector3(n.x, 0, n.z) * GRAVITE * 1.05 * delta
		plat = plat.move_toward(Vector3.ZERO, 5.2 * delta)
	if direction.length() > 0.1:                            # on peut tourner un peu
		plat += (direction.normalized() * plat.length() - plat) * minf(1.8 * delta, 1.0)
	return plat.limit_length(17.0)


# ---------------------------------------------------------------- voler
func vole(oui: bool) -> void:
	if vol == oui:
		return
	if oui and monture != null:
		descend_de_monture.emit()
	crochet = Vector3.INF
	plane = false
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
		if plane:
			return plat
		return (plat + direction * ELAN_EN_L_AIR * delta).limit_length(maxf(allure, vitesse * 0.6))

	# On tourne : la vitesse déjà prise se remet peu à peu dans la nouvelle direction.
	plat += (direction.normalized() * allure - plat) * minf(TOURNE * delta, 1.0)

	# On accélère franchement jusqu'à la marche, puis plus doucement jusqu'au sprint.
	var gain := ELAN if allure < MARCHE else ELAN_SPRINT if monture == null else 11.0
	var voulue := vitesse * force
	if allure > voulue:
		return plat.move_toward(plat.normalized() * voulue, (FREIN + FROTTE * (allure - voulue)) * delta)
	return (plat + direction.normalized() * gain * delta).limit_length(voulue)


# ---------------------------------------------------------------- dans l'eau
func regarde_l_eau() -> void:
	var p := global_position
	profondeur = 0.0 if Carte.hauteurs.is_empty() else maxf(Carte.eau(p.x, p.z) - p.y, 0.0)
	nage = profondeur > FLOTTE - 0.04
	if nage != _dans_l_eau:
		_dans_l_eau = nage
		if nage:
			plonge_dans.emit(-velocity.y)
			if velocity.y < -7.0 and monture == null:        # il saute de haut : il s'enfonce
				plonge = true
	if not nage:
		plonge = false
	elif not plonge and not fige and monture == null and Input.is_action_pressed("descendre"):
		plonge = true
		velocity.y = minf(velocity.y, -1.6)
	if absf(p.x) > BORD_DU_MONDE or absf(p.z) > BORD_DU_MONDE:
		global_position = Vector3(clampf(p.x, -BORD_DU_MONDE, BORD_DU_MONDE), p.y, clampf(p.z, -BORD_DU_MONDE, BORD_DU_MONDE))


## L'eau le porte : il remonte doucement jusqu'à avoir la tête dehors, puis se balance un peu.
func flotte(delta: float) -> void:
	var vague := sin(Time.get_ticks_msec() * 0.0016) * 0.035
	var manque := profondeur - FLOTTE + vague
	velocity.y = lerpf(velocity.y, clampf(manque * 3.2, -1.5, 2.4), 1.0 - exp(-6.0 * delta))
	_repit = 0.0
	if Input.is_action_pressed("sauter") and manque < 0.25 and not fige:           # grimper sur la rive, ou un petit élan
		if not attrape_un_rebord(0.9) and Input.is_action_just_pressed("sauter"):
			velocity.y = 2.6


## Sous l'eau : on va où on regarde. Espace remonte, C descend. Sans rien faire, on remonte doucement.
func nage_sous_l_eau(touches: Vector2, delta: float) -> void:
	var regard := Basis(Vector3.UP, orientation) * Basis(Vector3.RIGHT, tangage)
	var sens := regard * Vector3(touches.x, 0, touches.y)
	if not fige:
		sens.y += Input.get_axis("descendre", "sauter") * 0.9
	var vite := NAGE_SOUS_L_EAU * rapide * palmes * (1.30 if Input.is_action_pressed("courir") and not vie.essouffle else 1.0)
	var voulue := sens.limit_length(1.0) * vite
	if sens.length() < 0.1:
		voulue.y = 0.55
	velocity = velocity.lerp(voulue, 1.0 - exp(-3.4 * delta))
	if profondeur < FLOTTE + 0.30 and velocity.y > -0.2 and not Input.is_action_pressed("descendre"):
		plonge = false                                       # la tête sort de l'eau
	au_sol = false
	en_course = false
	_repit = 0.0
	move_and_slide()


func gere_le_saut(delta: float) -> void:
	_repit = REPIT if is_on_floor() else _repit - delta
	_saut_demande -= delta
	if Input.is_action_just_pressed("sauter") and not fige:
		_saut_demande = 0.12

	if not is_on_floor() and not plane:
		velocity.y -= GRAVITE * delta

	_apres_fil -= delta
	if _apres_fil > 0.0 and velocity.y < 4.0 and attrape_un_rebord(0.10):          # le filin l'a hissé jusqu'au bord
		_apres_fil = 0.0
		return
	# Un rebord devant nous : on l'attrape, du sol ou en plein saut (Espace gardé enfoncé).
	if not fige and monture == null and not plane and Input.is_action_pressed("avance") and (_saut_demande > 0.0 or not au_sol and velocity.y < 2.5 and Input.is_action_pressed("sauter")):
		if attrape_un_rebord(0.95 if au_sol else 0.55):
			_saut_demande = 0.0
			return

	if _saut_demande > 0.0 and _repit > 0.0:
		en_glissade = false
		velocity.y = SAUT if monture == null else MONTURE_SAUT
		_saut_demande = 0.0
		_repit = 0.0
		saute.emit()


func vitesse_au_sol() -> float:
	return Vector2(velocity.x, velocity.z).length()


# ---------------------------------------------------------------- le grappin et le planeur
## Le carreau à grappin est planté : le filin nous tire jusqu'à lui.
func accroche(point: Vector3, fleche: Node3D) -> void:
	if vol or assis or monture != null or not vie.vivant:
		return
	crochet = point
	_fil = 0.0
	_fil_sens = Vector3(point.x - global_position.x, 0, point.z - global_position.z).normalized()
	plane = false
	en_glissade = false
	velocity.y = maxf(velocity.y, 3.0)
	Filin.tend(self, fleche.global_position)


func suis_le_filin(delta: float) -> void:
	_fil += delta
	var vers := crochet - (global_position + Vector3.UP * 1.1)
	var avant := global_position
	if vers.length() > 1.3:
		velocity = velocity.lerp(vers.normalized() * FILIN, 1.0 - exp(-7.0 * delta))
		move_and_slide()
	au_sol = false
	en_course = false
	regarde_l_eau()
	en_douceur = true                                       # on ne se fait pas mal en lâchant
	var coince := _fil > 0.45 and global_position.distance_to(avant) < 1.5 * delta
	if vers.length() <= 1.5 or coince or _fil > 5.0 or not fige and Input.is_action_just_pressed("sauter"):
		var la := crochet
		crochet = Vector3.INF
		_dernier_sol = global_position.y
		if not (vers.length() <= 2.5 and monte_tout_en_haut(la)) and not attrape_un_rebord(0.10):
			velocity = velocity.limit_length(3.0) + Vector3.UP * 6.5
			_dernier_sol = global_position.y + 2.0
			_apres_fil = 1.1


## Le crochet est planté près du bord : on finit de grimper jusqu'en haut (4 m au plus).
func monte_tout_en_haut(la: Vector3) -> bool:
	for loin: float in [1.0, 1.6]:
		var ici := la + _fil_sens * loin
		var q := PhysicsRayQueryParameters3D.create(ici + Vector3.UP * 4.2, ici + Vector3.DOWN * 0.3, 1, [get_rid()])
		var v := get_world_3d().direct_space_state.intersect_ray(q)
		if v.is_empty() or v.normal.y < 0.62:
			continue
		if test_move(Transform3D(global_basis, v.position + Vector3.UP * 0.05), Vector3.UP * 0.01) or test_move(global_transform, Vector3.UP * (v.position.y - global_position.y + 0.05)):
			continue
		_de = global_position
		_vers = v.position + Vector3.UP * 0.05
		_duree_hisse = 0.35 + 0.10 * absf(_vers.y - _de.y)
		hisse = 0.0
		velocity = Vector3.ZERO
		se_hisse.emit(_duree_hisse)
		return true
	return false


## Espace en plein saut : la toile s'ouvre. Encore Espace : elle se ferme. On regarde vers le bas pour piquer.
func ouvre_le_planeur(direction: Vector3, delta: float) -> void:
	if is_on_floor() or nage or echelle != null or monture != null or not planeur:
		plane = false
		return
	if not fige and Input.is_action_just_pressed("sauter") and _repit <= 0.0:
		var p := global_position
		if plane:
			plane = false
		elif Carte.hauteurs.is_empty() or p.y - maxf(Carte.hauteur(p.x, p.z), Carte.eau(p.x, p.z)) > 2.2:
			plane = true
			Sons.joue_ici(self, "aile", 4.0, 0.55)
	if not plane:
		return
	en_douceur = true
	var pique := clampf(-tangage, -0.35, 0.95)               # regarder en bas : plus vite, et on descend plus
	var devant := Basis(Vector3.UP, orientation) * Vector3.FORWARD
	var voulue := devant * (PLANE + maxf(pique, 0.0) * 13.0 + minf(pique, 0.0) * 6.0) + direction * 1.5
	var k := 1.0 - exp(-1.7 * delta)
	velocity.x = lerpf(velocity.x, voulue.x, k)
	velocity.z = lerpf(velocity.z, voulue.z, k)
	var chute := -PLANE_CHUTE - maxf(pique, 0.0) * 9.0
	velocity.y = lerpf(velocity.y, chute, 1.0 - exp(-3.2 * delta))
