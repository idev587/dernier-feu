class_name Frappe
extends Node
## Frapper, à mains nues ou avec un outil. Clic gauche : un coup ; on garde le bouton enfoncé : les coups s'enchaînent.
##
## Le mouvement lui-même est dans coup.gd. Ici : quand frapper, avec quelle main, et ce que ça touche.

const CADENCE := 0.47                   # temps entre deux coups de poing
const CADENCES := {"hache": 0.82, "pioche": 0.84, "faucille": 0.70, "flambeau": 0.72, "seau": 0.95, "hache_fer": 0.70, "pioche_fer": 0.71, "lance": 0.88, "lance_fer": 0.84, "massue": 0.98, "epee": 0.62, "epee_acier": 0.60, "epee_etoile": 0.56, "epee_feu": 0.52, "bolas": 1.00, "hache_parfaite": 0.60, "pioche_parfaite": 0.61, "arrosoir": 1.00, "hache_acier": 0.66, "pioche_acier": 0.67, "pelle": 0.92, "machette": 0.62, "gourde": 0.95}
const PORTEE_PELLE := 3.0                # on creuse à ses pieds

const PORTEE := 1.75                    # distance (m) à laquelle on peut toucher
const PORTEE_OUTIL := 2.35
const BONNE_DISTANCE := 0.74            # on fait un petit pas pour se mettre à cette distance du tronc
const DISTANCE_OUTIL := 1.02

signal gagne(quoi: String, combien: int)      # seulement quand il n'y a pas de partie (essais)
signal clic                             # un clic qui ne sert pas à frapper (pendant qu'on construit)

var devant := 9.0                       # distance de ce qui est devant nous (pour ne pas enfoncer les mains dedans)
var distance := BONNE_DISTANCE          # jusqu'où le poing doit aller

var cote := 0.0                         # le tronc est un peu à droite (+) ou à gauche (-) du centre

var impose := -1                        # pour les essais : toujours le même geste
var outil := ""                         # l'outil dans la main droite
var construit := false                  # en train de construire : le clic pose une pièce, il ne frappe pas

var tir: Tir                            # l'arc, l'arbalète et la parade

var partie: Partie                      # vide dans les essais où il n'y a que des mains et un arbre

var arret := 0.0                        # un bon coup : tout s'arrête un très court instant
var _part := 1.0                        # le butin de ce coup est multiplié par ça (point faible)
var _allure := 1.0                      # les gestes de cueillette vont plus vite quand on enchaîne
var _cueille_a_droite := false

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


func _ready() -> void:
	tir = Tir.new()
	tir.name = "Tir"
	add_child(tir)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("frapper") and Touches.en_jeu() and not joueur.fige:
		if construit:
			clic.emit()
			return
		if joueur.monture != null:
			(joueur.monture as Predateur).mords_pour_nous()
			return
		_demande = 0.20                 # un clic un peu trop tôt compte quand même
		_tenu = true
	elif e.is_action_released("frapper"):
		_tenu = false


func _process(delta: float) -> void:
	delta = minf(delta, 0.045)              # comme les bras : après une saccade, le coup reste en accord avec le geste
	if arret > 0.0:
		arret -= delta
		delta *= 0.04
	_attente -= delta
	if _abat > 0.0:
		_abat -= delta
		if _abat <= 0.0 and outil != "" and bras.maniement.outil == outil:      # l'élan est fini : l'outil part vers la cible
			var r := vise()
			bras.maniement.vise_encore(r.is_empty(), trop_pres(r))
			Sons.joue_ici(self, "epee_fend" if Objets.famille(outil) == "epee" else "geste", 2.0, 0.84 if Objets.famille(outil) != "epee" else 1.0)
	if _attrape > 0.0:
		_attrape -= delta
		if _attrape <= 0.0:
			geste("cueille")
	_demande -= delta
	for m: float in _depuis:
		_depuis[m] += delta * (_allure if _gestes[m] != null and _gestes[m].contact != Coup.CONTACT and not _gestes[m].cles.is_empty() else 1.0)

	var pret := Touches.en_jeu() and not joueur.fige and not construit
	if not pret:
		_tenu = false                       # en pause : le clic sur « Reprendre » ne doit pas donner un coup de poing
	vue.longue_vue = move_toward(vue.longue_vue, 1.0 if _tenu and pret and outil == "longue_vue" else 0.0, delta * 5.5)
	bras.visible = vue.longue_vue < 0.5 and joueur.monture == null and not joueur.plane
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
	var q := PhysicsRayQueryParameters3D.create(c.global_position, c.global_position + sens * loin, 1 | Betes.CALQUE_PETITES, [joueur.get_rid()])
	return vue.get_world_3d().direct_space_state.intersect_ray(q)


## Ce que le coup va toucher. Il n'y a pas de viseur à l'écran : si le tronc est juste à côté du centre, on le touche quand même.
func vise() -> Dictionary:
	var portee: float = Armes.coup(outil)[2]
	for angle: float in [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0, 16.0, -16.0]:
		var r := regarde(portee, angle)
		if not r.is_empty() and (angle == 0.0 or r.collider is Bete or r.collider is Arbre and r.collider.coups_restants > 0 or roc_de(r) != null and roc_de(r).cassable()):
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
	if Armes.tire(outil):                                   # voir tir.gd
		return
	if outil in ["longue_vue", "lampe"]:                    # on éclaire, ou on regarde dedans tant que le bouton est enfoncé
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
		Sons.joue_ici(self, "geste")

	var r := vise()
	var bonne := BONNE_DISTANCE if outil == "" else 1.9 if Objets.famille(outil) == "lance" else DISTANCE_OUTIL
	distance = BONNE_DISTANCE
	cote = 0.0
	if not r.is_empty() and not Objets.famille(outil) in ["faucille", "pelle"]:
		cote = clampf(vue.camera.to_local(r.position).x, -0.24, 0.24)
		# Un petit pas vers l'arbre, pour que le poing (ou la lame) arrive vraiment dessus.
		var d := vue.camera.global_position.distance_to(r.position)
		var manque := d - bonne
		if r.collider is Bete and manque > 0.02:            # on ne se jette pas dans la gueule d'une bête
			manque = minf(manque, 0.25)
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
		if Objets.famille(outil) == "faucille":             # la main gauche attrape les tiges juste avant que la lame passe
			_attrape = contact - 0.20


## La cible est plus près que la longueur de l'outil : de combien faut-il le retenir ?
func trop_pres(r: Dictionary) -> float:
	return 0.0 if r.is_empty() or Objets.famille(outil) == "lance" else clampf(DISTANCE_OUTIL - vue.camera.global_position.distance_to(r.position), 0.0, 0.32)


## Un geste qui ne frappe pas : cueillir, boire et manger (main gauche), ou plonger, verser et boire avec le seau (main droite).
func geste(nom: String) -> void:
	if nom in ["plonge", "verse"] or nom == "boit" and Objets.famille(outil) == "seau":
		bras.maniement.fais(nom)
		return
	if nom == "grimpe" and outil == "":     # les deux mains sur le rebord
		for m: float in _gestes:
			_gestes[m] = Coup.geste(nom)
			_depuis[m] = 0.0
		return
	var main := -1.0
	if nom in ["cueille", "arrache"] and outil == "" and not construit:      # mains libres : une main après l'autre
		_cueille_a_droite = not _cueille_a_droite
		main = 1.0 if _cueille_a_droite else -1.0
	if not _touche and _main == main:
		return                              # cette main est occupée à frapper
	if nom != "cueille" and nom != "arrache":
		_allure = 1.0
	_gestes[main] = Coup.geste(nom)
	_depuis[main] = 0.0


func touche() -> void:
	var r := vise()
	vue.recule_sous_le_coup(_main, 0.0 if r.is_empty() else 1.0)

	if Objets.famille(outil) == "faucille":
		if partie and partie.recolte.fauche() > 0:
			partie.inventaire.use()
			vue.tremble(0.10)
		return
	if outil == "pelle" and partie and creuse_le_sol():
		return
	if outil == "bolas" and partie:
		jette_la_bolas()
		return
	if r.is_empty():
		return

	# Le coup arrive un peu du côté de la main qui frappe.
	var ici: Vector3 = r.position + vue.camera.global_basis.x * _main * 0.022 + Vector3.DOWN * _bas
	var sens := -vue.camera.global_basis.z
	var roc := roc_de(r)
	_part = 1.0
	if r.collider is Bete:
		vue.tremble(0.16)
		arret = 0.05
		partie.betes.frappe(r.collider, r.position, sens)
		use_l_outil()
		return
	var recolte := partie != null and se_recolte(r, roc)
	if recolte:
		_part = partie.serie.coup(r, vue.camera)
		if partie.serie.reussi:                              # en plein dessus
			arret = 0.055
			vue.recul_champ = 0.050
			vue.tremble(0.12)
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
		Sons.joue(self, "pierre", r.position, 3.0, 0.85)
		vue.tremble(0.14)
		partie.tableau.dit("Un rocher se casse à la pioche. À la main : E pour détacher des pierres.")
	else:
		Sons.joue(self, "coup", ici, -3.0, 0.9)
		vue.tremble(0.12)
	if recolte:
		partie.a_fait("coup")
		if puissance() > 1:                                  # un meilleur outil apprend plus vite
			partie.progres.gagne(0.8 * (puissance() - 1))
		partie.serie.suite(r, vue.camera, not encore_la(r, roc))


# ---------------------------------------------------------------- creuser
## Ce qu'on tire du sol ici : « argile » près de l'eau douce, « sable » sur les plages et les berges, « pierre » ailleurs. "" : on ne peut pas creuser.
func sous_la_pelle() -> Array:
	var r := regarde(PORTEE_PELLE)
	if r.is_empty() or r.collider is Piece or r.collider is Arbre or roc_de(r) != null or Carte.hauteurs.is_empty():
		return []
	var p: Vector3 = r.position
	if absf(p.y - Carte.hauteur(p.x, p.z)) > 0.35 or r.normal.y < 0.75:
		return []
	if Carte.neige(p.x, p.z) > 0.6:
		return ["gele", p]
	if Carte.sable(p.x, p.z) > 0.5 and p.y < 6.0:
		return ["sable", p]
	for a in 12:
		for d: float in [1.5, 3.0, 4.5, 6.0, 8.0, 10.0]:
			if Carte.eau_douce(p.x + cos(a * TAU / 12) * d, p.z + sin(a * TAU / 12) * d) > -50.0:
				return ["argile", p]
	return ["sable", p] if Carte.sable(p.x, p.z) > 0.5 else ["pierre", p]


func creuse_le_sol() -> bool:
	var s := sous_la_pelle()
	if s.is_empty():
		return false
	var quoi: String = s[0]
	var ici: Vector3 = s[1]
	if quoi == "gele":
		Sons.joue(self, "pierre", ici, 0.0, 0.8)
		vue.tremble(0.16)
		partie.tableau.dit("Le sol est gelé : creuse plus bas, hors de la neige")
		return true
	_part = 1.0
	partie.serie.reussi = false
	var couleur: Color = {"argile": Color(0.42, 0.24, 0.15, 0.42), "sable": Color(0.78, 0.66, 0.46, 0.42)}.get(quoi, Color(0.30, 0.22, 0.15, 0.42))
	Effets.nuage(partie.monde, ici + Vector3.UP * 0.1, 12, 0.9, Vector2(0.10, 0.26), 1.5, Vector3(0.18, 0.05, 0.18), Vector3.UP, Vector2(0.6, 1.8), couleur)
	Effets.mottes(partie.monde, ici, couleur)
	Sons.joue(self, "pelle", ici)
	vue.tremble(0.20)
	use_l_outil()
	donne(quoi, randi_range(4, 6) if quoi != "pierre" else randi_range(2, 3), ici, Vector3.UP)
	if quoi == "pierre" and randf() < 0.30:
		donne("silex", 1, ici, Vector3.UP)
	elif quoi == "sable" and randf() < 0.05:
		donne("coquille", 1, ici, Vector3.UP)
	tresor("sol", ici, Vector3.UP)
	partie.a_fait("coup")
	return true


## Ce qu'on frappe donne-t-il quelque chose avec cet outil ?
func se_recolte(r: Dictionary, roc: Scans.Roc) -> bool:
	if r.collider is Arbre:
		return r.collider.coups_restants > 0
	if roc != null and roc.est_en_bois():
		return true
	if Objets.famille(outil) != "pioche":
		return false
	return r.collider is Gisement or roc != null or r.collider != null and r.collider.has_node("Pierre") or not r.collider is Piece and Carte.hauteurs.size() > 0 and r.normal.y < 0.80


## Elle part en tournoyant ; celle-ci est perdue, sauf si on la ramasse.
func jette_la_bolas() -> void:
	var c := vue.camera
	partie.inventaire.retire("bolas", 1)
	Fleche.lance(partie, "bolas", c.global_position - c.global_basis.z * 0.5, -c.global_basis.z * 21.0 + Vector3.UP * 1.6, 1.0)


func encore_la(r: Dictionary, roc: Scans.Roc) -> bool:
	if r.collider is Arbre:
		return r.collider.coups_restants > 0
	if r.collider is Gisement:
		return r.collider.reste > 0
	return roc == null or not roc.casse


## Un gain : il jaillit de l'endroit du coup et file dans le sac.
func donne(quoi: String, combien: float, ici: Vector3, normale: Vector3) -> void:
	if partie == null:
		gagne.emit(quoi, int(combien))
		for i in mini(int(combien), 4):
			PlancheVolante.lance(get_viewport(), ici, normale, 0.05 * i, quoi)
		return
	partie.gagne(quoi, combien * _part * partie.inventaire.rendement(), ici, normale, partie.serie.reussi)


func tresor(source: String, ici: Vector3, normale: Vector3) -> void:
	if partie:
		partie.serie.cherche_un_tresor(source, ici, normale)


func use_l_outil() -> void:
	if partie and outil != "" and not outil in ["flambeau", "lampe"]:
		partie.inventaire.use()


func frappe_un_arbre(arbre: Arbre, ici: Vector3, sens: Vector3, normale: Vector3) -> void:
	var hache := Objets.famille(outil) == "hache"
	var pioche := Objets.famille(outil) == "pioche"
	var force := (Arbre.FORCE_HACHE * puissance() if hache else 2 * puissance() if pioche else 1) + (1 if partie and partie.serie.reussi else 0)
	# Comme dans ARK : la hache donne surtout du bois, la pioche surtout des branchages.
	var bois := Arbre.PLANCHES_HACHE * puissance() if hache else 2 * puissance() if pioche else 1
	var planches := arbre.recoit_un_coup(ici, sens, force, bois, bruit_du_bois(hache or pioche))
	var dernier := arbre.coups_restants == 0
	vue.tremble(0.42 if dernier else 0.28 if hache else 0.24)
	use_l_outil()
	if planches > 0:
		donne("planche", planches, ici, normale)
		if partie:
			donne("branchage", 8 * puissance() if pioche else 2 * puissance() if hache else 2, ici, normale)
		tresor("arbre", ici, normale)
	if dernier:
		attend_la_chute(arbre, hache, pioche)
		if partie:
			partie.a_fait("arbre")
	if partie and not arbre.has_meta("incassable"):
		partie.tableau.montre_la_solidite(float(arbre.coups_restants) / Arbre.COUPS)
	elif partie and not hache:
		partie.tableau.dit("Un séquoia géant est trop gros pour tes poings : il faut une hache.")


## Sur le point faible, la lame entre vraiment : on entend les fibres céder.
func bruit_du_bois(hache: bool) -> String:
	return "coup" if not hache else "entaille" if partie and partie.serie.reussi else "hache"


## Troncs couchés, branches et souches : un peu de bois à chaque coup, jusqu'à ce qu'il n'en reste rien.
func frappe_du_bois_mort(roc: Scans.Roc, ici: Vector3, normale: Vector3) -> void:
	var hache := Objets.famille(outil) == "hache"
	Effets.eclats(partie.monde, ici, normale, "")
	Sons.joue(self, bruit_du_bois(hache), ici)
	vue.tremble(0.24)
	use_l_outil()
	var pioche := Objets.famille(outil) == "pioche"
	donne("planche", 5 * puissance() if hache else puissance(), ici, normale)
	donne("branchage", 5 * puissance() if pioche else puissance(), ici, normale)
	tresor("bois", ici, normale)
	use_un_roc(roc, ici, 1 + puissance() if hache or pioche else 1)


func frappe_un_rocher(roc: Scans.Roc, ici: Vector3, normale: Vector3) -> void:
	Effets.eclats_de_pierre(partie.monde, ici, normale)
	Sons.joue(self, "pic", ici, 1.5 if partie.serie.reussi else 0.0)
	vue.tremble(0.30)
	use_l_outil()
	donne("pierre", randi_range(3, 5) * puissance(), ici, normale)
	if randf() < 0.50 * puissance():
		donne("silex", 1 + puissance() / 2, ici, normale)
	tresor("roc", ici, normale)
	if roc != null and roc.cassable():
		use_un_roc(roc, ici, puissance() + (1 if partie.serie.reussi else 0))


## Un filon de fer : il faut une pioche. Il revient au bout d'un moment.
func frappe_un_gisement(g: Gisement, ici: Vector3, normale: Vector3) -> void:
	if Objets.famille(outil) != "pioche":
		Sons.joue(self, "pierre", ici, 3.0, 0.85)
		vue.tremble(0.14)
		partie.tableau.dit("Du minerai de fer ! Il faut une pioche.")
		return
	if g.etoile and outil in ["pioche"]:
		Sons.joue(self, "pic", ici, -3.0, 1.2)
		vue.tremble(0.16)
		partie.tableau.dit("Trop dur pour la pierre : il faut une pioche en fer.")
		return
	Effets.eclats_de_pierre(partie.monde, ici, normale)
	Sons.joue(self, "pic", ici, 0.0, 1.10)
	vue.tremble(0.30)
	use_l_outil()
	if g.etoile:
		Effets.etincelles(partie.monde, ici, normale, 16, Color(0.45, 0.75, 1.0))
		donne("etoile", randi_range(1, 2), ici, normale)
	else:
		donne("minerai", randi_range(2, 3) * puissance(), ici, normale)
		tresor("gisement", ici, normale)
	if randf() < 0.5:
		donne("pierre", puissance(), ici, normale)
	g.recoit(puissance() + (1 if partie.serie.reussi else 0))
	partie.tableau.montre_la_solidite(float(g.reste) / g.solide)
	if g.reste <= 0:
		Effets.nuage(partie.monde, ici, 16, 1.4, Vector2(0.4, 0.9), 1.8, Vector3.ONE * 0.5, Vector3.UP, Vector2(0.4, 1.4), Color(0.60, 0.58, 0.54, 0.22))
		Sons.joue(self, "eboule", ici)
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
			Sons.joue(self, "eboule", ici)
		vue.tremble(0.35)


## La force de l'outil tenu : 1 en pierre, 2 en fer, 3 en acier, 4 en métal d'étoile.
func puissance() -> int:
	return 6 if outil.ends_with("_parfaite") else 4 if outil.ends_with("_etoile") else 3 if outil.ends_with("_acier") else 2 if outil.ends_with("_fer") else 1


## Quand l'arbre s'écrase, c'est le gros lot : les planches jaillissent tout le long du tronc, avec deux graines à replanter.
func attend_la_chute(arbre: Arbre, hache := false, pioche := false) -> void:
	if arbre.chute == null:
		return
	var espece: String = arbre.get_meta("fichier", arbre.espece())
	var chute := arbre.chute
	var part := _part
	arbre.chute.au_sol.connect(func() -> void:
		espece = espece.trim_suffix("_1").trim_suffix("_2").trim_suffix("_3") if espece.begins_with("bouleau") else espece
		if partie == null:
			gagne.emit("planche", Arbre.PLANCHES_DE_LA_CHUTE)
			return
		partie.gagne("branchage", 8 * (2 + puissance() if pioche else 1) * part * partie.inventaire.rendement(), chute.milieu_du_tronc(), Vector3.UP)
		var n: int = partie.gagne("planche", Arbre.PLANCHES_DE_LA_CHUTE * (2 + puissance() if hache else 1) * part * partie.inventaire.rendement(), chute.milieu_du_tronc(), Vector3.UP, true)
		if Objets.ARBRES.has(espece):
			partie.gagne("arbre_" + espece, Arbre.GRAINES, chute.milieu_du_tronc(), Vector3.UP)
		if espece in A_POMMES and randf() < 0.55:
			partie.gagne("pomme", randi_range(2, 4), chute.milieu_du_tronc(), Vector3.UP)
		elif espece.begins_with("cocotier"):
			partie.gagne("coco", randi_range(2, 3), chute.milieu_du_tronc(), Vector3.UP)
		partie.tableau.bilan("Arbre abattu", n))


const A_POMMES := ["chene", "hetre", "erable", "dore", "vieux"]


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
