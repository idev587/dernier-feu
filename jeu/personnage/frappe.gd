class_name Frappe
extends Node
## Frapper, à mains nues ou avec un outil. Clic gauche : un coup ; on garde le bouton enfoncé : les coups s'enchaînent.
##
## Le mouvement lui-même est dans coup.gd. Ici : quand frapper, avec quelle main, et ce que ça touche.

const CADENCE := 0.47                   # temps entre deux coups de poing
const CADENCES := {"hache": 0.82, "pioche": 0.84, "faucille": 0.70, "flambeau": 0.72, "seau": 0.95, "hache_fer": 0.70, "pioche_fer": 0.71, "arrosoir": 1.00}

const PORTEE := 1.75                    # distance (m) à laquelle on peut toucher
const PORTEE_OUTIL := 2.35
const BONNE_DISTANCE := 0.74            # on fait un petit pas pour se mettre à cette distance du tronc
const DISTANCE_OUTIL := 1.02

signal gagne(quoi: String, combien: int)
signal clic                             # un clic qui ne sert pas à frapper (pendant qu'on construit)

var devant := 9.0                       # distance de ce qui est devant nous (pour ne pas enfoncer les mains dedans)
var distance := BONNE_DISTANCE          # jusqu'où le poing doit aller

var cote := 0.0                         # le tronc est un peu à droite (+) ou à gauche (-) du centre

var impose := -1                        # pour les essais : toujours le même geste
var outil := ""                         # l'outil dans la main droite
var construit := false                  # en train de construire : le clic pose une pièce, il ne frappe pas

var partie: Partie                      # vide dans les essais où il n'y a que des mains et un arbre

var _depuis := {-1.0: 9.0, 1.0: 9.0}    # temps écoulé depuis le début du coup, pour chaque main (-1 gauche, 1 droite)
var _main := 1.0
var _gestes := {-1.0: null, 1.0: null}  # le geste en cours de chaque main (Coup.Geste)
var _genre := 0                         # le geste du dernier coup (Coup.Genre)
var _bas := 0.10                        # de combien sous les yeux le coup arrive
var _attente := 0.0
var _abat := 0.0                        # l'outil finit son élan et s'abat dans un instant
var _attrape := 0.0                     # la main gauche va attraper les tiges dans un instant
var _demande := 0.0
var _tenu := false
var _touche := true

@onready var vue: Vue = get_parent()
@onready var bras: Bras = vue.get_node("Camera/Bras")
@onready var joueur: Personnage = vue.get_parent()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("frapper") and Touches.en_jeu() and not joueur.fige:
		if construit:
			clic.emit()
			return
		_demande = 0.20                 # un clic un peu trop tôt compte quand même
		_tenu = true
	elif e.is_action_released("frapper"):
		_tenu = false


func _process(delta: float) -> void:
	_attente -= delta
	if _abat > 0.0:
		_abat -= delta
		if _abat <= 0.0 and outil != "" and bras.maniement.outil == outil:      # l'élan est fini : l'outil part vers la cible
			var r := vise()
			bras.maniement.vise_encore(r.is_empty(), trop_pres(r))
			Sons.joue_ici(self, "geste_%d" % randi_range(1, 3), -9.0, randf_range(0.9, 1.1) * 0.8)
	if _attrape > 0.0:
		_attrape -= delta
		if _attrape <= 0.0:
			geste("cueille")
	_demande -= delta
	for m: float in _depuis:
		_depuis[m] += delta

	var pret := Touches.en_jeu() and not joueur.fige and not construit
	if not pret:
		_tenu = false                       # en pause : le clic sur « Reprendre » ne doit pas donner un coup de poing
	if (_demande > 0.0 or _tenu) and _attente <= 0.0 and pret:
		commence()

	if not _touche and _depuis[_main] >= _gestes[_main].contact:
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


## Ce que le coup va toucher. Il n'y a pas de viseur à l'écran : si le tronc est juste à côté du centre, on le touche quand même.
func vise() -> Dictionary:
	var portee := PORTEE if outil == "" else PORTEE_OUTIL
	for angle: float in [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0, 16.0, -16.0]:
		var r := regarde(portee, angle)
		if not r.is_empty() and (angle == 0.0 or r.collider is Arbre and r.collider.coups_restants > 0 or roc_de(r) != null and roc_de(r).cassable()):
			return r
	return {}


## Le rocher ou le bois mort touché par ce rayon, ou rien.
func roc_de(r: Dictionary) -> Scans.Roc:
	return partie.vegetation.scans.roc(r.rid) if partie != null and r.collider == null else null


func commence() -> void:
	_demande = 0.0
	if outil != "" and (bras.maniement.outil != outil or bras.maniement.range_):
		_demande = 0.10                                     # l'outil n'est pas encore dans la main
		return
	if Objets.famille(outil) == "seau":                     # le seau ne frappe pas : il se remplit, il arrose, ou on y boit
		_attente = CADENCES.get(outil, CADENCES.seau)
		if partie:
			partie.sert_le_seau()
		return
	_main = -_main if outil == "" else 1.0
	var depuis: float = _depuis[_main] - _gestes[_main].contact if _gestes[_main] != null else 9.0
	_depuis[_main] = 0.0
	_attente = CADENCE
	_touche = false
	if outil == "":
		Sons.joue_ici(self, "geste_%d" % randi_range(1, 3), -9.0, randf_range(0.9, 1.1))

	var r := vise()
	var bonne := BONNE_DISTANCE if outil == "" else DISTANCE_OUTIL
	distance = BONNE_DISTANCE
	cote = 0.0
	if not r.is_empty() and outil != "faucille":
		cote = clampf(vue.camera.to_local(r.position).x, -0.24, 0.24)
		# Un petit pas vers l'arbre, pour que le poing (ou la lame) arrive vraiment dessus.
		var d := vue.camera.global_position.distance_to(r.position)
		var manque := d - bonne
		if manque > 0.02:
			var vers := -vue.camera.global_basis.z
			joueur.glisse = Vector3(vers.x, 0, vers.z).normalized() * manque
		elif outil == "":
			distance = maxf(d, 0.46)

	_bas = randf_range(0.080, 0.135)
	if outil == "":
		# Jamais deux fois le même geste de suite : coup droit, crochet ou coup plongeant.
		_genre = (_genre + randi_range(1, 2)) % 3 if impose < 0 else impose
		_gestes[_main] = Coup.Geste.new(Coup.prepare(_genre, distance, cote * _main * 0.65, (0.1075 - _bas) * 0.65), Coup.DUREE, Coup.CONTACT)
	else:
		var contact := Maniement.arrive(outil, depuis)
		_gestes[_main] = Coup.Geste.new([], contact, contact)
		_attente = contact + Maniement.degage(outil)
		bras.maniement.frappe(contact, r.is_empty(), trop_pres(r))
		_abat = maxf(contact - 0.13, 0.01)
		if outil == "faucille":                             # la main gauche attrape les tiges juste avant que la lame passe
			_attrape = contact - 0.20


## La cible est plus près que la longueur de l'outil : de combien faut-il le retenir ?
func trop_pres(r: Dictionary) -> float:
	return 0.0 if r.is_empty() else clampf(DISTANCE_OUTIL - vue.camera.global_position.distance_to(r.position), 0.0, 0.32)


## Un geste qui ne frappe pas : cueillir, boire et manger (main gauche), ou plonger, verser et boire avec le seau (main droite).
func geste(nom: String) -> void:
	if nom in ["plonge", "verse"] or nom == "boit" and Objets.famille(outil) == "seau":
		bras.maniement.fais(nom)
		return
	if not _touche and _main == -1.0:
		return                              # cette main est occupée à frapper
	_gestes[-1.0] = Coup.geste(nom)
	_depuis[-1.0] = 0.0


func touche() -> void:
	var r := vise()
	vue.recule_sous_le_coup(_main, 0.0 if r.is_empty() else 1.0)

	if outil == "faucille":
		if partie and partie.recolte.fauche() > 0:
			partie.inventaire.use()
			vue.tremble(0.10)
		return
	if r.is_empty():
		return

	# Le coup arrive un peu du côté de la main qui frappe.
	var ici: Vector3 = r.position + vue.camera.global_basis.x * _main * 0.022 + Vector3.DOWN * _bas
	var sens := -vue.camera.global_basis.z
	var roc := roc_de(r)
	if r.collider is Arbre and r.collider.coups_restants > 0:
		frappe_un_arbre(r.collider, ici, sens, r.normal)
	elif roc != null and roc.est_en_bois():
		frappe_du_bois_mort(roc, r.position, r.normal)
	elif r.collider is Gisement:
		frappe_un_gisement(r.collider, r.position, r.normal)
	elif Objets.famille(outil) == "pioche" and (roc != null or r.collider != null and r.collider.has_node("Pierre")):
		frappe_un_rocher(roc, r.position, r.normal)
	elif Objets.famille(outil) == "pioche" and not r.collider is Piece and Carte.hauteurs.size() > 0 and r.normal.y < 0.80:
		frappe_un_rocher(null, r.position, r.normal)         # une paroi de la montagne : c'est aussi de la pierre
	elif partie and Objets.famille(outil) != "pioche" and (roc != null or r.collider != null and r.collider.has_node("Pierre")):
		Sons.joue(self, "pierre_%d" % randi_range(1, 2), r.position, -8.0, 0.85)
		vue.tremble(0.14)
		partie.tableau.dit("Un rocher se casse à la pioche. À la main : E pour détacher des pierres.")
	else:
		Sons.joue(self, "coup_%d" % randi_range(1, 5), ici, -8.0, 0.8)
		vue.tremble(0.12)


func use_l_outil() -> void:
	if partie and outil != "" and outil != "flambeau":
		partie.inventaire.use()


func frappe_un_arbre(arbre: Arbre, ici: Vector3, sens: Vector3, normale: Vector3) -> void:
	var hache := Objets.famille(outil) == "hache"
	var fer := outil == "hache_fer"
	var planches := arbre.recoit_un_coup(ici, sens, Arbre.FORCE_HACHE * (2 if fer else 1) if hache else 1, Arbre.PLANCHES_HACHE * (3 if fer else 1) if hache else Arbre.PLANCHES_PAR_COUP)
	var dernier := arbre.coups_restants == 0
	vue.tremble(0.42 if dernier else 0.28 if hache else 0.24)
	use_l_outil()
	if planches > 0:
		for i in mini(planches, 4):
			PlancheVolante.lance(arbre.get_parent(), ici, normale, 0.05 * i)
		gagne.emit("planche", planches)
	if dernier:
		attend_la_chute(arbre, hache)
		if partie:
			partie.a_fait("arbre")
	if partie and not arbre.has_meta("incassable"):
		partie.tableau.montre_la_solidite(float(arbre.coups_restants) / Arbre.COUPS)
	elif partie and not hache:
		partie.tableau.dit("Un séquoia géant est trop gros pour tes poings : il faut une hache.")


## Troncs couchés, branches et souches : un peu de bois à chaque coup, jusqu'à ce qu'il n'en reste rien.
func frappe_du_bois_mort(roc: Scans.Roc, ici: Vector3, normale: Vector3) -> void:
	var planches := 10 if outil == "hache_fer" else 5 if outil == "hache" else 1
	Effets.eclats(partie.monde, ici, normale, "")
	Sons.joue(self, "coup_%d" % randi_range(1, 5), ici, -3.0, randf_range(0.86, 0.98))
	vue.tremble(0.24)
	use_l_outil()
	for i in mini(planches, 3):
		PlancheVolante.lance(partie.monde, ici, normale, 0.05 * i)
	gagne.emit("planche", planches)
	use_un_roc(roc, ici, 2 if Objets.famille(outil) == "hache" else 1)


func frappe_un_rocher(roc: Scans.Roc, ici: Vector3, normale: Vector3) -> void:
	Effets.eclats_de_pierre(partie.monde, ici, normale)
	Sons.joue(self, "pioche_%d" % randi_range(1, 3), ici, -7.0, randf_range(0.92, 1.08))
	vue.tremble(0.30)
	use_l_outil()
	for i in 2:
		PlancheVolante.lance(partie.monde, ici, normale, 0.05 * i, "pierre")
	var fer := 2 if outil == "pioche_fer" else 1
	gagne.emit("pierre", randi_range(2, 4) * fer)
	if randf() < 0.50 * fer:
		PlancheVolante.lance(partie.monde, ici, normale, 0.10, "silex")
		gagne.emit("silex", 1)
	if roc != null and roc.cassable():
		use_un_roc(roc, ici, fer)


## Un filon de fer : il faut une pioche. Il revient au bout d'un moment.
func frappe_un_gisement(g: Gisement, ici: Vector3, normale: Vector3) -> void:
	if Objets.famille(outil) != "pioche":
		Sons.joue(self, "pierre_%d" % randi_range(1, 2), ici, -8.0, 0.85)
		vue.tremble(0.14)
		partie.tableau.dit("Du minerai de fer ! Il faut une pioche.")
		return
	var fer := 2 if outil == "pioche_fer" else 1
	Effets.eclats_de_pierre(partie.monde, ici, normale)
	Sons.joue(self, "pioche_%d" % randi_range(1, 3), ici, -7.0, randf_range(1.0, 1.15))
	vue.tremble(0.30)
	use_l_outil()
	for i in 2:
		PlancheVolante.lance(partie.monde, ici, normale, 0.05 * i, "minerai")
	gagne.emit("minerai", randi_range(1, 2) * fer)
	if randf() < 0.5:
		gagne.emit("pierre", fer)
	g.recoit(fer)
	partie.tableau.montre_la_solidite(float(g.reste) / Gisement.SOLIDITE)
	if g.reste <= 0:
		Effets.nuage(partie.monde, ici, 16, 1.4, Vector2(0.4, 0.9), 1.8, Vector3.ONE * 0.5, Vector3.UP, Vector2(0.4, 1.4), Color(0.60, 0.58, 0.54, 0.22))
		Sons.joue(self, "eboule", ici, -8.0)
		partie.a_fait("roc")


func use_un_roc(roc: Scans.Roc, ici: Vector3, force: int) -> void:
	roc.coups += force
	partie.tableau.montre_la_solidite(1.0 - float(roc.coups) / roc.solidite())
	if roc.coups >= roc.solidite():
		partie.vegetation.scans.brise(roc)
		if not roc.est_en_bois():
			partie.a_fait("roc")
		var large := minf(roc.gros, 4.0)
		Effets.nuage(partie.monde, ici, 16, 1.4, Vector2(0.4, 0.9), 1.8, Vector3.ONE * large * 0.25, Vector3.UP, Vector2(0.4, 1.4), Color(0.60, 0.58, 0.54, 0.22))
		if not roc.est_en_bois():
			Effets.eclats_de_pierre(partie.monde, roc.place.origin + Vector3.UP * 0.3, Vector3.UP)
			Sons.joue(self, "eboule", ici, -8.0)
		vue.tremble(0.35)


## Quand l'arbre s'écrase, il donne ses dernières planches, et deux graines à replanter.
func attend_la_chute(arbre: Arbre, hache := false) -> void:
	if arbre.chute == null:
		return
	var espece: String = arbre.get_meta("fichier", arbre.espece())
	arbre.chute.au_sol.connect(func() -> void:
		gagne.emit("planche", Arbre.PLANCHES_DE_LA_CHUTE * (2 if hache else 1))
		espece = espece.trim_suffix("_1").trim_suffix("_2").trim_suffix("_3") if espece.begins_with("bouleau") else espece
		if Objets.ARBRES.has(espece):
			gagne.emit("arbre_" + espece, Arbre.GRAINES))


# ---------------------------------------------------------------- pour les bras
## Où en est le coup de cette main (-1 gauche, 1 droite). Rien si elle ne frappe pas.
func coup(main: float) -> Coup.Etat:
	var g: Coup.Geste = _gestes[main]
	if g == null or g.cles.is_empty() or _depuis[main] >= g.duree:
		return null
	return Coup.etat(g.cles, _depuis[main], g.duree, g.contact)


## L'autre main se met en garde pendant qu'on frappe à mains nues.
func garde() -> float:
	if outil != "" or construit:
		return 0.0
	var plus_recent := 1.0 if _depuis[1.0] < _depuis[-1.0] else -1.0
	if _gestes[plus_recent] == null or _gestes[plus_recent].contact != Coup.CONTACT:
		return 0.0
	var t: float = _depuis[plus_recent]
	return smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(Coup.DUREE * 0.8, Coup.DUREE + 0.25, t))


## Le corps pendant le coup : x = de quel côté il tourne (+ : poing droit), y = de combien il avance.
func corps() -> Vector2:
	var r := Vector2.ZERO
	for main: float in [-1.0, 1.0]:
		var e := coup(main)
		if e:
			r += Vector2(e.torse * main, e.tendu + minf(e.torse, 0.0) * 0.4) * e.poids
	return r
