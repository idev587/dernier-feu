class_name Predateur
extends Bete
## Le raptor. Sauvage, il chasse : il guette, il fonce, il mord, il bondit. Il craint le feu et les murs.
## On l'assomme (massue, flèches au narcotique), on le nourrit de viande pendant qu'il dort, et il est à nous : il nous défend, et il se monte.

const MORD := 1.05                      # à quelle distance du museau il mord
const LAISSE := 125.0                   # il ne s'éloigne pas plus de son territoire
const PEUR_DU_FEU := 7.5

var cible: Node3D = null                # le joueur, ou une autre bête
var monte := false                      # on est sur son dos
var selle: Node3D = null

var _attaque := 0.0                     # avant de pouvoir mordre encore
var _bond := 0.0                        # secondes de saut qui restent
var _bond_duree := 0.5
var _touche := false
var _furtif := 0.0                      # il s'approche sans bruit
var _calme := 0.0                       # il a laissé tomber : il nous oublie un moment
var _rage := 0.0                        # il vient d'être blessé : le feu ne l'arrête plus
var _cherche := 0.0
var _murs := 0.0
var _tour := 1.0
var _mange_encore := 0.0
var _repas: Bete = null


func _ready() -> void:
	super._ready()
	_attaque = randf_range(0.4, 1.0)
	_tour = 1.0 if randf() < 0.5 else -1.0
	met_la_selle()
	if a.endormie > 0.0:
		joue("assomme", 0.0)


func sur_place() -> String:
	return "mange" if etat in ["mange", "broute"] else "repos"


func mord_dedans() -> String:
	return "mange"


# ---------------------------------------------------------------- la voix
func crie(force := 0.0) -> void:
	_cri = randf_range(12.0, 40.0)
	if a.endormie > 0.0 or monte:
		return
	if etat in ["repos", "broute"] and not couchee and _visible and randf() < 0.5:
		fait("appelle")
	voix("raptor_cri", force)


func voix(nom: String, force := 0.0) -> void:
	Sons.joue(self, nom, global_position + Vector3.UP * 1.7, force, lerpf(0.90, 1.12, a.genes.motif), 16.0)


# ---------------------------------------------------------------- dormir assommé
func couche_toi() -> void:
	if a.endormie <= 0.0:
		super.couche_toi()
		return
	if couchee:
		return
	couchee = true
	but = Vector3.INF
	_bond = 0.0
	_perche = 0.0
	joue("tombe", 0.10)
	Sons.joue(self, "retombe", global_position, 2.0, 0.8, 9.0)
	get_tree().create_timer(duree("tombe"), false).timeout.connect(func() -> void:
		if is_inside_tree() and not a.morte and couchee and a.endormie > 0.0:
			joue("assomme", 0.2))


func leve_toi() -> void:
	if couchee and _geste in ["assomme", "tombe"]:
		couchee = false
		joue("se_releve", 0.15)
		_debout_dans = duree("se_releve") * 0.95
		return
	super.leve_toi()


# ---------------------------------------------------------------- réfléchir
func pense() -> void:
	if monte:
		return
	if a.endormie > 0.0 or couchee and _geste in ["assomme", "tombe"]:
		cible = null
		super.pense()
		return
	if etat == "occupe" or _debout_dans > 0.0:
		super.pense()
		return
	if entrave > 0.0:                                    # pris dans une bolas ou un piège : il mord ce qui passe à portée
		but = Vector3.INF
		etat = "repos"
		if cible == null and not a.a_nous and loin_du_joueur() < 5.0:
			cible = betes.partie.joueur
		if bonne_cible() and distance_de(cible) < f.devant * a.taille() + MORD and _attaque <= 0.0:
			mords()
		return
	sent_le_sol()
	_cherche -= REFLEXION
	if _cherche <= 0.0:
		_cherche = 0.45
		cherche()
	if bonne_cible():
		if _menace != Vector3.INF:
			_menace = Vector3.INF
		chasse()
		return
	cible = null
	_furtif = 0.0
	if etat in ["chasse", "guette"]:
		etat = "repos"
		but = Vector3.INF
		reste = randf_range(0.6, 2.0)
	if _repas != null:
		if not is_instance_valid(_repas) or _mange_encore <= 0.0:
			_repas = null
			etat = "repos"
		elif distance_de(_repas) > f.devant + 0.9:
			if etat != "va":
				va(_repas.global_position, "trot", f.devant + 0.5)
			return
		else:
			etat = "mange"
			but = Vector3.INF
			_cible_cap = vers_lui(_repas)
			joue("mange", 0.35)
			return
	_menace = Vector3.INF if _menace == Vector3.INF or a.a_nous else _menace
	if _menace != Vector3.INF:                           # on lui a tiré dessus de loin : il vient voir
		va(_menace, "course", 3.0)
		_menace = Vector3.INF
		return
	super.pense()


func a_peur() -> bool:
	return false


func flane() -> void:
	but = Vector3.INF
	var t := randf()
	if couchee:
		if t < 0.6:
			reste = randf_range(8.0, 16.0)
			return
		leve_toi()
		etat = "repos"
		reste = _debout_dans + 1.0
		return
	if t < 0.56:
		promene(26.0 if not a.a_nous else 8.0)
	elif t < 0.90 or Journee.heure > 20.0 or Journee.heure < 5.0:
		etat = "repos"
		joue("repos", 0.4)
		reste = randf_range(3.0, 8.0)
	else:
		etat = "couche"
		couche_toi()
		reste = randf_range(15.0, 30.0)


# ---------------------------------------------------------------- choisir sa proie
func bonne_cible() -> bool:
	if cible == null or not is_instance_valid(cible):
		return false
	if cible is Bete:
		return not cible.a.morte and not cible.a.en_caisse and distance_de(cible) < 55.0
	var p := betes.partie
	return p.vie.vivant and not p.joueur.vol and (Options.dangers or _rage > 0.0) and not (p.joueur.nage and p.joueur.profondeur > 1.2)


func cherche() -> void:
	if a.a_nous:
		if a.ordre != "reste":
			cible = betes.ennemi_pour(self)
		elif not bonne_cible():
			cible = betes.ennemi_pour(self, 9.0)
		return
	if _calme > 0.0 and _rage <= 0.0:
		return
	if bonne_cible():
		return
	var j := betes.partie.joueur
	var d := loin_du_joueur()
	var i := betes.bruit()
	var vue_: float = [44.0, 28.0, 11.0][i] * (1.25 if Journee.lumieres().jour < 0.4 else 1.0)
	if d < vue_ and Options.dangers and not j.vol and betes.partie.vie.vivant and (d < 7.0 or le_voit(j)):
		remarque(j)
		return
	if randf() < 0.05:                                   # une autre proie : une vache, une poule
		var p := betes.proie_pour(self)
		if p != null:
			cible = p
			etat = "chasse"


func le_voit(n: Node3D) -> bool:
	var de := global_position + Vector3.UP * 1.9 * a.taille()
	var vers := n.global_position + Vector3.UP * 1.2
	var q := PhysicsRayQueryParameters3D.create(de, vers, 1, [get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.is_empty() or r.collider == n or r.position.distance_to(vers) < 1.2


## Il nous a vus : il crie, et toute la bande vient.
func remarque(j: Node3D) -> void:
	cible = j
	leve_toi()
	_furtif = randf_range(2.0, 5.0) if distance_de(j) > 20.0 and betes.bruit() > 0 else 0.0
	if _furtif <= 0.0:
		rugis()
	for b in betes.bande(self):
		if b.cible == null and b.a.endormie <= 0.0:
			b.cible = j
			b.leve_toi()
			b._attaque = randf_range(0.5, 2.0)


func rugis() -> void:
	_cible_cap = vers_lui(cible)
	fait("rugit", "chasse")
	get_tree().create_timer(0.30, false).timeout.connect(func() -> void:
		if is_inside_tree() and not a.morte:
			voix("raptor_rugit")
			if loin_du_joueur() < 14.0:
				(betes.partie.joueur.get_node("Vue") as Vue).tremble(0.30))


func distance_de(n: Node3D) -> float:
	return Vector2(n.global_position.x - global_position.x, n.global_position.z - global_position.z).length()


func vers_lui(n: Node3D) -> float:
	return atan2(-(n.global_position.x - global_position.x), -(n.global_position.z - global_position.z))


# ---------------------------------------------------------------- chasser
func chasse() -> void:
	var d := distance_de(cible)
	var t := a.taille()
	var j := betes.partie.joueur
	var chez_lui := betes.centre_de(a)
	if d > 62.0 or chez_lui != Vector3.INF and _rage <= 0.0 and Vector2(global_position.x - chez_lui.x, global_position.z - chez_lui.z).length() > LAISSE or _murs > 7.0:
		abandonne()
		return
	leve_toi()
	etat = "chasse"
	# Le feu : il tourne autour, sans oser.
	if not a.a_nous and _rage <= 0.0 and betes.feu_pres(cible.global_position if cible == j else global_position, j):
		if d < PEUR_DU_FEU + 1.0:
			recule_de(cible, PEUR_DU_FEU + 2.5)
			return
		tourne_autour(PEUR_DU_FEU + 2.5)
		if randf() < 0.02:
			voix("raptor_souffle")
		return
	if _furtif > 0.0:                                    # à pas de loup
		etat = "guette"
		_furtif -= REFLEXION
		if _furtif <= 0.0 or d < 13.0:
			_furtif = 0.0
			rugis()
			return
		but = cible.global_position
		_proche = 2.0
		allure = "marche"
		return
	var portee: float = f.devant * t + MORD
	if cible is Bete:
		portee += cible.f.rayon * 0.8
	if d < portee:
		but = Vector3.INF
		_cible_cap = vers_lui(cible)
		if _attaque <= 0.0 and absf(angle_difference(cap, _cible_cap)) < 0.7:
			mords()
		elif _attaque > 0.5:
			tourne_autour(portee + 1.2)
		return
	if d > 4.2 and d < 8.5 and _attaque <= 0.0 and randf() < 0.22 and absf(angle_difference(cap, vers_lui(cible))) < 0.35 and le_voit(cible):
		bondis(d)
		return
	var ou := cible.global_position
	var v: Vector3 = (cible as CharacterBody3D).velocity if cible is CharacterBody3D else Vector3.ZERO
	ou += Vector3(v.x, 0, v.z) * clampf(d / 12.0, 0.0, 0.8)
	# à plusieurs, ils arrivent de chaque côté
	if d > 7.0:
		var cote := (cible.global_position - global_position).cross(Vector3.UP).normalized()
		ou += cote * _tour * minf(d * 0.22, 4.0)
	but = ou
	_proche = 0.4
	allure = "course" if d > 5.5 else "trot"
	reste = 2.0
	_murs = _murs + REFLEXION if vitesse < 0.5 and d > portee + 0.6 else maxf(_murs - REFLEXION * 2.0, 0.0)


func abandonne() -> void:
	cible = null
	_murs = 0.0
	_calme = randf_range(12.0, 22.0)
	_furtif = 0.0
	var c := betes.centre_de(a)
	if c != Vector3.INF and global_position.distance_to(c) > 20.0:
		va(c, "trot", 6.0)
		reste = 30.0
	else:
		promene(18.0)


func recule_de(n: Node3D, loin: float) -> void:
	var d := (global_position - n.global_position)
	d.y = 0
	var p := n.global_position + d.normalized() * loin
	but = p if betes.praticable(p, self) else global_position - d.rotated(Vector3.UP, 1.2)
	allure = "trot"
	_proche = 0.6


func tourne_autour(loin: float) -> void:
	var d := global_position - cible.global_position
	d.y = 0
	var p := cible.global_position + d.normalized().rotated(Vector3.UP, 0.55 * _tour) * loin
	if not betes.praticable(p, self):
		_tour = -_tour
		p = cible.global_position + d.normalized().rotated(Vector3.UP, 0.55 * _tour) * loin
	but = p
	allure = "trot" if d.length() > loin + 3.0 else "marche"
	_proche = 0.5


func mords() -> void:
	_cible_cap = vers_lui(cible)
	var c := cible
	fait("mord", "chasse")
	_attaque = randf_range(1.15, 2.10) * (0.8 if a.a_nous else 1.0)
	if randf() < 0.4:
		_tour = -_tour
	get_tree().create_timer(0.33, false).timeout.connect(func() -> void:
		if is_inside_tree() and not a.morte and a.endormie <= 0.0 and is_instance_valid(c) and distance_de(c) < f.devant * a.taille() + MORD + 0.55 + (c.f.rayon if c is Bete else 0.0) and absf(angle_difference(cap, vers_lui(c))) < 1.0:
			voix("raptor_mord")
			betes.morsure(self, c, 1.0))


## Il bondit, les griffes en avant.
func bondis(d: float) -> void:
	_cible_cap = vers_lui(cible)
	cap = _cible_cap
	fait("saute", "chasse")
	voix("raptor_cri", 1.0)
	_bond_duree = 0.50
	_bond = 0.20 + _bond_duree
	_touche = false
	vitesse = 0.0
	_attaque = randf_range(1.8, 2.8)
	set_meta("bond", clampf(d - 1.0, 2.5, 7.5) / _bond_duree)


func bouge(delta: float) -> void:
	if entrave > 0.0 and not couchee:
		but = Vector3.INF
		vitesse = 0.0
	if _bond > 0.0:
		_bond -= delta
		if _bond < _bond_duree:
			var k := 1.0 - maxf(_bond, 0.0) / _bond_duree
			avance(get_meta("bond", 8.0) * delta, cap)
			_perche = sin(k * PI) * 1.05
			_perche_voulu = _perche
			if not _touche and k > 0.55 and bonne_cible() and distance_de(cible) < 1.9:
				_touche = true
				voix("raptor_mord")
				betes.morsure(self, cible, 1.45)
		if _bond <= 0.0:
			_perche_voulu = 0.0
			Sons.joue(self, "retombe", global_position, -4.0, 1.1, 7.0)
	super.bouge(delta)
	if etat == "guette" and vitesse > 0.1:
		joue("guette", 0.30, clampf(vitesse / 1.15, 0.5, 1.5))


func _process(delta: float) -> void:
	if monte and not a.morte:
		sous_le_cavalier(delta)
		return
	_attaque -= delta
	_calme -= delta
	_rage -= delta
	_mange_encore -= delta
	super._process(delta)


## Une proie est morte sous ses dents : il se régale.
func se_regale(b: Bete) -> void:
	cible = null
	_repas = b
	_mange_encore = 14.0
	a.faim = minf(a.faim + 40.0, 100.0)


func blesse(de: Node3D) -> void:
	_rage = 14.0
	_calme = 0.0
	_furtif = 0.0
	if de != null and (cible == null or cible != de and randf() < 0.35):
		cible = de
	for b in betes.bande(self):
		if b.cible == null and b.a.endormie <= 0.0 and de != null:
			b.cible = de
			b._calme = 0.0
	if etat != "occupe" and randf() < 0.45 and not couchee:
		fait("touche", "chasse")


func meurs() -> void:
	super.meurs()
	voix("raptor_meurt")
	_perche_voulu = 0.0
	_perche = 0.0


# ---------------------------------------------------------------- avec un cavalier
func met_la_selle() -> void:
	if selle != null:
		selle.queue_free()
		selle = null
	if a.selle == "" or modele == null:
		return
	var s: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var attache := BoneAttachment3D.new()
	attache.bone_name = "tronc"
	s.add_child(attache)
	var m := Modeles.pose(attache, a.selle)
	m.position = -s.get_bone_global_rest(s.find_bone("tronc")).origin
	m.visibility_range_end = 140.0
	selle = attache


func habille() -> void:
	super.habille()
	if is_inside_tree() and selle == null:
		met_la_selle()


func prends_le_cavalier(oui: bool) -> void:
	monte = oui
	leve_toi()
	plus_rien()
	_debout_dans = 0.0
	couchee = false
	cible = null
	collision_layer = 0 if oui else 1
	_regard.force = 0.0


## Le joueur le dirige : le corps suit ses pieds, la tête regarde où il regarde.
func sous_le_cavalier(delta: float) -> void:
	_attaque -= delta
	var j := betes.partie.joueur
	var t := a.taille()
	var v := j.vitesse_au_sol()
	var veut := j.orientation
	if v > 1.0:
		var sens := atan2(-j.velocity.x, -j.velocity.z)
		if absf(angle_difference(sens, veut)) < 1.9:     # en reculant, il garde le nez devant
			veut = sens
	cap = lerp_angle(cap, veut, 1.0 - exp(-(7.0 if v < 1.0 else 11.0) * delta))
	var pieds := j.get_global_transform_interpolated().origin
	var n := Carte.normale(pieds.x, pieds.z) if j.au_sol and not Carte.hauteurs.is_empty() and absf(pieds.y - Carte.hauteur(pieds.x, pieds.z)) < 0.4 else Vector3.UP
	_penche = _penche.lerp(Vector3.UP.lerp(n, 0.7), 1.0 - exp(-7.0 * delta)).normalized()
	var droite_ := Vector3(cos(cap), 0, -sin(cap))
	droite_ = (droite_ - _penche * droite_.dot(_penche)).normalized()
	basis = Basis(droite_, _penche, droite_.cross(_penche))
	global_position = pieds - basis * Vector3(0, 0, -0.16) * t
	vitesse = v
	if etat == "occupe":
		reste -= delta
		if reste <= 0.0:
			etat = "repos"
	elif not j.au_sol and not j.nage:
		joue("course", 0.30, 0.35)
	elif v > 0.25:
		var pas := "marche" if v < 2.9 * t else "trot" if v < 6.6 * t else "course"
		joue(pas, 0.22, clampf(v / (_anim.get_animation(pas).get_meta("vitesse", 1.0) * t), 0.5, 1.6))
	else:
		joue("repos", 0.35)
	_anim.advance(delta)


## Clic gauche quand on est dessus : il mord ce qui est devant.
func mords_pour_nous() -> void:
	if _attaque > 0.0 or etat == "occupe":
		return
	_attaque = 0.85
	etat = "occupe"
	reste = duree("mord")
	joue("mord", 0.10)
	get_tree().create_timer(0.33, false).timeout.connect(func() -> void:
		if not is_inside_tree() or a.morte:
			return
		voix("raptor_mord")
		var mieux: Bete = null
		var d: float = f.devant * a.taille() + 2.1
		for b in betes.animaux:
			if b.bete != null and b != a and not b.a_nous and not b.morte:
				var e := distance_de(b.bete)
				if e < d + b.bete.f.rayon and absf(angle_difference(cap, vers_lui(b.bete))) < 0.9:
					d = e
					mieux = b.bete
		if mieux != null:
			betes.morsure(self, mieux, 1.6))
