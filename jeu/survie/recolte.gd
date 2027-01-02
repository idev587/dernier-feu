class_name Recolte
extends Node
## Ce qu'on fait avec la touche E : cueillir, ramasser, boire, ouvrir. Et ce que donne chaque chose.
##
## Plusieurs fois par seconde, on cherche ce que le joueur regarde (cible) ; l'écran affiche alors « E  Cueillir des baies ».

const PORTEE := 2.6
const PORTEE_EAU := 3.0
const CADENCE := 0.36                   # en gardant E enfoncé, on ramasse à cette allure
const CADENCE_VITE := 0.17              # et de plus en plus vite, tant qu'on ne s'arrête pas
const CADENCE_PIERRE := 0.75            # détacher des pierres à la main, c'est plus long
const CONTINUE := ["plante", "buisson", "ble", "eau", "roc"]

# Ce que donne chaque plante : [objet, minimum, maximum, chance]. « baie » et « graine_baie » : la couleur dépend de l'endroit.
const GAINS := {
	# petites plantes
	"fougere": [["fibre", 3, 5, 1.0]],
	"ortie": [["fibre", 3, 5, 1.0], ["graine_mais", 1, 1, 0.10], ["graine_oignon", 1, 2, 0.12]],
	"oseille": [["fibre", 2, 3, 1.0], ["graine_carotte", 1, 2, 0.16]],
	"pervenche": [["fibre", 2, 3, 1.0], ["baie", 1, 2, 0.20]],
	"pissenlit": [["fibre", 1, 2, 1.0], ["graine_carotte", 1, 2, 0.22], ["graine_oignon", 1, 2, 0.16]],
	"ficaire": [["fibre", 1, 2, 1.0], ["graine_patate", 1, 1, 0.12]],
	"arbuste": [["fibre", 3, 5, 1.0], ["baie", 1, 3, 0.55], ["graine_baie", 1, 2, 0.35]],
	"buisson_gris": [["fibre", 3, 6, 1.0], ["baie", 1, 3, 0.55], ["graine_baie", 1, 2, 0.35]],
	"herbe_haute": [["fibre", 3, 5, 1.0], ["graine_ble", 1, 2, 0.30]],
	"herbe_seche": [["fibre", 2, 4, 1.0], ["graine_ble", 1, 3, 0.35], ["graine_mais", 1, 1, 0.12]],
	"marguerite": [["fibre", 1, 2, 1.0], ["graine_baie", 1, 1, 0.20]],
	"jonquille": [["fibre", 1, 2, 1.0], ["graine_patate", 1, 1, 0.20]],
	"grande_feuille": [["fibre", 4, 7, 1.0], ["graine_patate", 1, 2, 0.18], ["graine_melon", 1, 1, 0.12]],
	"calathea": [["fibre", 2, 4, 1.0], ["graine_mais", 1, 2, 0.14], ["graine_melon", 1, 1, 0.14]],
	# posés par terre
	"cailloux": [["pierre", 1, 3, 1.0], ["silex", 1, 1, 0.40]],
	"branches": [["branchage", 2, 4, 1.0], ["planche", 1, 2, 0.7]],
	"ecorces": [["fibre", 1, 3, 1.0]],
	# buissons
	"buisson": [["fibre", 5, 9, 1.0], ["baie", 2, 4, 0.75], ["graine_baie", 1, 2, 0.45]],
	"hibiscus": [["fibre", 5, 8, 1.0], ["baie", 1, 3, 0.65], ["graine_baie", 1, 2, 0.45]],
	"bananier": [["banane", 2, 4, 1.0], ["fibre", 3, 6, 1.0], ["graine_melon", 1, 2, 0.25]],
	"cycas_bas": [["fibre", 6, 11, 1.0], ["graine_mais", 1, 2, 0.20]],
	"fougere_geante": [["fibre", 7, 12, 1.0], ["graine_patate", 1, 2, 0.18]],
	"roseaux": [["fibre", 4, 8, 1.0], ["graine_oignon", 1, 2, 0.20], ["graine_ble", 1, 2, 0.25]],
	"paletuvier_bas": [["branchage", 3, 6, 1.0], ["planche", 1, 2, 0.6], ["fibre", 2, 4, 1.0]],
	# blé sauvage
	"ble_sauvage": [["ble", 1, 2, 1.0], ["graine_ble", 1, 2, 0.50]],
}

const NOMS := {"cailloux": "Ramasser des pierres", "branches": "Ramasser des branchages", "ecorces": "Ramasser de l'écorce", "ble_sauvage": "Couper du blé sauvage",
	"bananier": "Cueillir des bananes", "roseaux": "Arracher des roseaux", "paletuvier_bas": "Ramasser des branchages"}
const A_BAIES := ["buisson", "hibiscus", "arbuste", "buisson_gris"]
const COULEURS := ["rouge", "bleue", "jaune", "violette"]
const NOIRES := 0.32                    # la chance qu'un buisson porte aussi des baies noires
const BLANCHES := 0.24
const REPOUSSE_DU_BUISSON := 16.0 * 60.0

var cible := {}                         # ce qu'on regarde : {"quoi", "texte", ...} ; vide si rien
var actif := true

var _prochain := 0.0
var _repete := 0.0
var _suite := 0                         # plantes cueillies d'affilée : la main s'emballe
var _pause := 0.0
var _panier = null                      # la faucille : on compte tout, et ça part en une seule gerbe

var partie: Partie

var _repere: MeshInstance3D            # un cercle clair autour de la plante visée
var _visible := 0.0

@onready var vue: Vue = get_parent()


func _ready() -> void:
	_repere = MeshInstance3D.new()
	_repere.name = "Repere"
	_repere.mesh = PlaneMesh.new()
	_repere.mesh.size = Vector2.ONE * 2.0
	_repere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://survie/repere.gdshader")
	_repere.material_override = m
	_repere.top_level = true
	_repere.visible = false
	add_child(_repere)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interagir") and partie != null and partie.joueur.monture != null and not partie.joueur.fige and Touches.en_jeu():
		partie.betes.descends()
		_repete = 0.5
		return
	if e.is_action_pressed("interagir") and libre():
		cherche()
		agit()


func libre() -> bool:
	return actif and partie != null and not partie.joueur.fige and partie.joueur.monture == null and not partie.batir.ouvert and Touches.en_jeu()


func _process(delta: float) -> void:
	_prochain -= delta
	_repete -= delta
	_pause += delta
	if _pause > 1.4:
		_suite = 0
	montre_le_repere(delta)
	if not libre():
		cible = {}
		return
	if _prochain <= 0.0:
		_prochain = 0.09
		cherche()
	# E gardé enfoncé : on continue à cueillir ou à boire, sans avoir à marteler la touche ni à viser juste.
	if Input.is_action_pressed("interagir") and _repete <= 0.0:
		cherche(0.80)
		if cible.get("quoi", "") in CONTINUE:
			agit()
		else:
			_repete = 0.15


# ---------------------------------------------------------------- qu'est-ce qu'on regarde ?
## tolere : jusqu'à quelle distance (m) du regard une plante compte encore.
func cherche(tolere := 0.12) -> void:
	cible = {}
	var yeux := vue.camera.global_position
	var sens := -vue.camera.global_basis.z
	var r := vue.frappe.regarde(3.4)
	var loin: float = 99.0 if r.is_empty() else yeux.distance_to(r.position)

	# D'abord ce qu'on a construit : porte, coffre, feu, parcelle...
	if not r.is_empty() and r.collider is Piece:
		var texte: String = r.collider.texte(partie)
		if texte != "":
			cible = {"quoi": "piece", "piece": r.collider, "texte": texte}
			return
	var bete := bete_devant(yeux, sens, r)
	if bete != null:
		var mots := partie.betes.texte(bete)
		cible = {"quoi": "bete", "bete": bete, "texte": mots[0], "ligne": mots[1]}
		return
	if not r.is_empty() and r.collider is DernierFeu:
		cible = {"quoi": "dernier_feu", "texte": r.collider.texte(), "ligne": r.collider.ligne()}
		return
	if not r.is_empty() and r.collider is Carnet:
		cible = {"quoi": "carnet", "carnet": r.collider, "texte": "Lire le carnet" if not partie.carnets.lus.has(r.collider.numero) else "Relire le carnet"}
		return
	if not r.is_empty() and r.collider is Sites.Coffre:
		var mots_ := partie.sites.texte(r.collider)
		cible = {"quoi": "site", "coffre": r.collider, "texte": mots_[0], "ligne": mots_[1]}
		return
	if not r.is_empty() and r.collider is Fonds.Trouvable:
		cible = {"quoi": "fond", "trouve": r.collider, "texte": r.collider.texte()}
		return
	if not r.is_empty() and r.collider is Gisement and r.collider.etoile:
		cible = {"quoi": "gisement", "texte": "" if Objets.famille(partie.inventaire.outil()) == "pioche" and partie.inventaire.outil() != "pioche" else "Météorite : il faut une pioche en fer"}
		return
	if not r.is_empty() and r.collider is Gisement:
		cible = {"quoi": "gisement", "texte": "" if Objets.famille(partie.inventaire.outil()) == "pioche" else "Minerai de fer : il faut une pioche"}
		return

	var portee := minf(PORTEE, loin + 0.45)
	var vegetation: Vegetation = partie.vegetation
	var plante := vegetation.flore.devant(yeux, sens, portee, tolere)
	var buisson := vegetation.buisson_devant(yeux, sens, portee, tolere)
	var ble := partie.ble.devant(yeux, sens, portee, tolere)
	var choix := {}
	for essai: Array in [["plante", plante], ["buisson", buisson], ["ble", ble]]:
		if not essai[1].is_empty() and (choix.is_empty() or essai[1].ecart < choix.ecart):
			choix = essai[1]
			choix.quoi = essai[0]
	# L'eau passe avant une plante qui est juste à côté du regard, et avant tout quand on tient le seau.
	var eau := eau_devant(yeux, sens, minf(PORTEE_EAU, loin + 0.3))
	if not eau.is_empty() and (choix.is_empty() or choix.ecart > -0.06 or Objets.famille(partie.inventaire.outil()) == "seau"):
		cible = eau
		return
	if not choix.is_empty():
		choix.texte = NOMS.get(choix.espece, "Arracher des fibres et des baies" if choix.espece in A_BAIES else "Arracher des fibres")
		cible = choix
		return

	# Un rocher ou du bois mort : à la main, on en tire un peu, sans aucun outil.
	if not r.is_empty() and loin < PORTEE:
		var roc := vue.frappe.roc_de(r)
		if roc != null and roc.est_en_bois():
			cible = {"quoi": "roc", "roc": roc, "place": r.position, "normale": r.normal, "texte": "Ramasser du bois"}
		elif roc != null or r.collider != null and r.collider.has_node("Pierre"):
			cible = {"quoi": "roc", "roc": roc, "place": r.position, "normale": r.normal, "texte": "Détacher des pierres"}
	if cible.is_empty() and partie.inventaire.outil() == "pelle":
		var s := vue.frappe.sous_la_pelle()
		if not s.is_empty():
			cible = {"quoi": "sol", "texte": {"argile": "Clic : creuser de l'argile", "sable": "Clic : creuser du sable", "gele": "Le sol est gelé ici"}.get(s[0], "Clic : creuser la terre")}


## La bête qu'on regarde. Une poule est petite et bouge tout le temps : on n'a pas à viser juste.
func bete_devant(yeux: Vector3, sens: Vector3, r: Dictionary) -> Bete:
	if not r.is_empty() and r.collider is Bete:
		return r.collider
	var mieux: Bete = null
	var ecart := 0.34
	for a in partie.betes.animaux:
		if a.bete == null or a.espece != "poule":
			continue
		var vers := a.bete.global_position + Vector3.UP * 0.20 * a.taille() - yeux
		var d := vers.dot(sens)
		if d < 0.3 or d > 3.3 or not r.is_empty() and d > yeux.distance_to(r.position) + 0.5:
			continue
		var e := (vers - sens * d).length()
		if e < ecart:
			ecart = e
			mieux = a.bete
	return mieux


## Le cercle suit la plante visée, posé sur la pente ; il apparaît et disparaît en douceur.
func montre_le_repere(delta: float) -> void:
	var montre: bool = libre() and cible.get("quoi", "") in ["plante", "buisson", "ble"]
	_visible = move_toward(_visible, 1.0 if montre else 0.0, delta * (9.0 if montre else 6.0))
	_repere.visible = _visible > 0.01
	if montre:
		var n := Carte.normale(cible.place.x, cible.place.z)
		var x := n.cross(Vector3.BACK).normalized()
		var rayon := 0.85 if cible.quoi == "buisson" else 0.45 if cible.quoi == "ble" else clampf(0.22 * float(cible.taille), 0.24, 0.60)
		_repere.global_transform = Transform3D(Basis(x, n, x.cross(n)) * rayon, Vector3(cible.place.x, Carte.hauteur(cible.place.x, cible.place.z), cible.place.z) + n * 0.05)
	(_repere.material_override as ShaderMaterial).set_shader_parameter("force", _visible)


## On suit le regard jusqu'à la surface de l'eau.
func eau_devant(yeux: Vector3, sens: Vector3, portee: float) -> Dictionary:
	var pas := 0.12
	while pas < portee:
		var p := yeux + sens * pas
		var h := Carte.eau_douce(p.x, p.z)
		if h > p.y:
			var outil := partie.inventaire.outil()
			var seau := Objets.famille(outil) == "seau" and int(partie.inventaire.case_en_main().etat) < int(Objets.fiche(outil).eau)
			return {"quoi": "eau", "place": Vector3(p.x, h, p.z), "texte": {"arrosoir": "Remplir l'arrosoir", "gourde": "Remplir la gourde"}.get(outil, "Remplir le seau") if seau else "Boire"}
		if p.y < 0.2 and Carte.eau(p.x, p.z) > p.y:
			return {"quoi": "mer", "place": p, "texte": ""}
		pas += 0.12
	return {}


# ---------------------------------------------------------------- E
func agit() -> void:
	if cible.is_empty() or _repete > 0.0:
		return
	_repete = CADENCE
	match cible.quoi:
		"piece":
			cible.piece.agit(partie)
		"bete":
			if is_instance_valid(cible.bete):
				partie.betes.agit(cible.bete)
		"dernier_feu":
			partie.dernier_feu.agit()
		"carnet":
			partie.carnets.lis(cible.carnet.numero)
		"plante", "buisson", "ble":
			# Plus on en cueille d'affilée, plus les mains vont vite, l'une après l'autre.
			_suite = mini(_suite + 1, 12)
			_pause = 0.0
			var vite := smoothstep(1.0, 9.0, _suite)
			_repete = lerpf(CADENCE, CADENCE_VITE, vite)
			vue.frappe._allure = lerpf(1.0, 1.75, vite)
			vue.frappe.geste("arrache" if cible.quoi == "buisson" or cible.espece in ["cycas_bas", "fougere_geante", "roseaux", "grande_feuille"] else "cueille")
			# La main arrive sur la plante un court instant après l'appui.
			var c := cible
			get_tree().create_timer(lerpf(0.16, 0.09, vite), false).timeout.connect(func() -> void: prend(c))
		"site":
			vue.frappe.geste("arrache")
			var coffre: Sites.Coffre = cible.coffre
			get_tree().create_timer(0.2, false).timeout.connect(func() -> void:
				if is_instance_valid(coffre):
					partie.sites.fouille(coffre))
		"fond":
			vue.frappe.geste("arrache")
			var t: Fonds.Trouvable = cible.trouve
			get_tree().create_timer(0.16, false).timeout.connect(func() -> void: partie.fonds.ouvre(t))
		"eau":
			if cible.texte == "Boire":
				vue.frappe.geste("boit")
				partie.vie.boit(13.0)
				partie.a_fait("boire")
				Sons.joue_ici(self, "boire")
			else:
				partie.inventaire.case_en_main().etat = Objets.fiche(partie.inventaire.outil()).eau
				partie.inventaire.sac.change.emit()
				vue.frappe.geste("plonge")
				Sons.joue_ici(self, "eau")
			Effets.gouttes(partie.monde, cible.place, 10)
		"roc":
			_repete = CADENCE_PIERRE
			vue.frappe.geste("cueille")
			var c := cible
			get_tree().create_timer(0.16, false).timeout.connect(func() -> void: detache(c))
	_prochain = 0.0


## À mains nues : une pierre à la fois, parfois un silex. La pioche fait ça trois fois plus vite.
func detache(c: Dictionary) -> void:
	var en_bois: bool = c.roc != null and c.roc.est_en_bois()
	if c.roc != null and c.roc.casse:
		return
	if en_bois:
		partie.gagne("planche", 2, c.place, c.normale)
		Sons.joue(self, "planche", c.place)
		vue.frappe.use_un_roc(c.roc, c.place, 1)
		return
	partie.gagne("pierre", 1, c.place, c.normale)
	if randf() < 0.35:
		partie.gagne("silex", 1, c.place, c.normale)
	Effets.eclats_de_pierre(partie.monde, c.place, c.normale)
	Sons.joue(self, "pierre", c.place)


## Une plante entière va dans le sac.
func prend(c: Dictionary, facteur := 1.0) -> void:
	match c.quoi:
		"plante":
			if not partie.vegetation.flore.pousse_encore(c.place.x, c.place.z):
				return
			partie.vegetation.flore.cueille([c.place])
		"buisson":
			if partie.vegetation._nus.has(c.cle):
				return
			partie.vegetation.cueille_un_buisson(c.cle, REPOUSSE_DU_BUISSON)
		"ble":
			if not partie.ble.coupe(c.numero):
				return
	# De temps en temps, une belle touffe : trois fois plus.
	var belle: bool = _panier == null and randf() < 0.075 * partie.progres.chance()
	donne(c.espece, c.place, facteur * (3.0 if belle else 1.0), belle)
	if belle:
		Effets.etincelles(partie.monde, c.place + Vector3.UP * 0.3, Vector3.UP, 10)
	if _panier == null and c.quoi != "ble" and c.espece not in ["cailloux", "branches"]:
		partie.serie.reussi = false
		partie.serie.cherche_un_tresor("plante", c.place + Vector3.UP * 0.3, Vector3.UP)
	if c.espece == "cailloux":
		Sons.joue(self, "pierre", c.place, -2.0)
	else:
		Sons.joue(self, "cueille", c.place, 0.0, randf_range(0.92, 1.06))
		var gros := 0.45 if c.quoi == "buisson" else 0.25
		Effets.feuilles(partie.monde, c.place + Vector3.UP * gros, Vector3(gros, gros * 0.6, gros), "hetre" if c.quoi != "ble" else "saule", 14 if c.quoi == "buisson" else 7, 1.7)


## Donne ce que rapporte cette espèce. facteur : la faucille rapporte plus.
func donne(espece: String, place: Vector3, facteur := 1.0, belle := false) -> void:
	var couleur: String = COULEURS[posmod(hash(Vector2i(roundi(place.x * 0.05), roundi(place.z * 0.05))), 4)]
	if randf() < 0.30:
		couleur = COULEURS[randi() % 4]
	partie.a_fait("plante")
	var gains: Array = GAINS.get(espece, []).duplicate()
	if espece in A_BAIES:
		gains.append(["baie_noire", 1, 4, NOIRES])
		gains.append(["baie_blanche", 1, 3, BLANCHES])
	for g: Array in gains:
		if randf() > g[3] * lerpf(1.0, facteur, 0.5):
			continue
		var quoi: String = g[0]
		if quoi == "baie":
			quoi = "baie_" + couleur
		elif quoi == "graine_baie":
			quoi = "graine_" + couleur
		var n := randi_range(g[1], g[2]) * facteur
		if _panier != null:
			_panier[quoi] = _panier.get(quoi, 0.0) + n
		else:
			partie.gagne(quoi, n, place + Vector3.UP * 0.22, Vector3.UP, belle)


## Un coup de faucille : tout ce qui est devant est coupé d'un coup.
func fauche() -> int:
	var yeux := vue.camera.global_position
	var sens := -vue.camera.global_basis.z
	var plat := Vector3(sens.x, 0, sens.z).normalized()
	var milieu := yeux + plat * 1.25
	var n := 0
	var large := 1.45 if partie.inventaire.outil() == "machette" else 1.0
	var places := []
	_panier = {}
	for p: Dictionary in partie.vegetation.flore.autour(milieu, 1.15 * large):
		places.append(p.place)
		donne(p.espece, p.place, 1.4)
		n += 1
	if not places.is_empty():
		partie.vegetation.flore.cueille(places)
	for b: Dictionary in partie.vegetation.buissons_autour(milieu, 1.3 * large):
		if b.espece != "bananier":
			b.quoi = "buisson"
			prend(b, 1.5)
			n += 1
	for i: int in partie.ble.autour(milieu, 1.2 * large):
		var place: Vector3 = partie.ble.places[i]
		if partie.ble.coupe(i):
			donne("ble_sauvage", place, 1.2)
			n += 1
	# Et le blé mûr de nos parcelles.
	for p: Piece in partie.batiments.pieces_autour(milieu, 1.9 * large):
		if p.culture and p.culture.mure():
			p.culture.recolte(partie, 1.5)
			n += 1
	var gerbe: Dictionary = _panier
	_panier = null
	for quoi: String in gerbe:
		partie.gagne(quoi, gerbe[quoi] * partie.inventaire.rendement() * (1.35 if large > 1.0 else 1.0), milieu + Vector3(randf_range(-0.5, 0.5), -1.0, randf_range(-0.5, 0.5)), Vector3.UP)
	if n > 0:
		Sons.joue(self, "cueille", milieu, 4.0, 0.88)
		Effets.feuilles(partie.monde, milieu + Vector3.DOWN * 1.2, Vector3(0.7, 0.2, 0.7), "saule", 12, 1.4)
	return n
