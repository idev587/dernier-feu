class_name Piece
extends StaticBody3D
## Une chose construite par le joueur : un mur, une porte, un coffre, un feu, une parcelle, un jeune arbre...

var quoi := ""
var groupe: Batiments.Groupe = null     # la maison dont elle fait partie (vide pour un meuble)
var cle: Array = []                     # sa place dans la grille de la maison
var mirroir := false                    # un pignon tourné dans l'autre sens
var partie: Partie

var modele: MeshInstance3D
var sac: Sac = null                     # coffre, sac abandonné
var culture: Culture = null
var foyer: Foyer = null
var ouverte := false                    # porte
var eau := 0.0                          # tonneau : de 0 à 100
var meche := -1.0                       # baril : secondes avant que ça saute (-1 : éteint)
var espece := ""                        # jeune arbre
var age := 0.0

const DUREE_ARBRE := 25.0 * 60.0
const TONNEAU := 240.0                  # secondes de pluie pour le remplir

# Ce qui brûle : [taille de la flamme, où, craint la pluie, clarté (-1 : comme la flamme), d'où part la lumière, s'éteint un jour]
const FLAMMES := {
	"feu": [1.0, Vector3(0, 0.06, 0), true, -1.0, Vector3.ZERO, true],
	"torche": [0.36, Vector3(0, 1.48, 0), false, -1.0, Vector3.ZERO, false],
	"four": [0.62, Vector3(0, 0.18, 0.06), false, -1.0, Vector3(0, 0.25, 0.85), true],          # la lumière sort par la gueule du four
	"marmite": [0.60, Vector3(0, 0.06, 0), true, -1.0, Vector3.ZERO, true],
	"lanterne": [0.13, Vector3(0.34, 1.812, 0), false, 0.75, Vector3.ZERO, false],
	"bougie": [0.085, Vector3(0, 0.262, 0), false, 0.16, Vector3(0, 0.40, 0), false],
	"brasero": [0.95, Vector3(0, 0.52, 0), true, -1.0, Vector3(0, 0.55, 0), true],
	"forge": [0.72, Vector3(-0.42, 0.84, 0), false, -1.0, Vector3(0, 0.35, 0.45), true],
}
# Ce qui éclaire sans flamme : [où, couleur, force, portée]
const LUEURS := {
	"lampe_etoile": [Vector3(0, 1.95, 0), Color(0.55, 0.82, 1.0), 2.4, 22.0],
	"lanterne_bois": [Vector3(0, 0.30, 0), Color(1.0, 0.72, 0.42), 1.5, 11.0],
	"applique": [Vector3(0, 0.55, 0.26), Color(1.0, 0.80, 0.54), 1.9, 14.0],
}
# Comment on dit « ouvrir », pour chaque rangement.
const OUVRIR := {"coffre": "Ouvrir le coffre", "etagere": "Ouvrir l'étagère", "caisse": "Ouvrir le colis", "sac": "Fouiller le sac", "panier": "Ouvrir le panier", "fut": "Ouvrir le fût", "commode": "Ouvrir la commode",
	"bibliotheque": "Ouvrir la bibliothèque", "armoire": "Ouvrir l'armoire", "grand_coffre": "Ouvrir le grand coffre"}
# Et pour chaque atelier.
const ATELIERS := {"compost": "Faire du compost", "mortier": "Écraser et mélanger", "etabli": "Se mettre à l'établi", "rouet": "Tisser et coudre", "sechoir": "Faire sécher"}
const GOND_DU_PORTILLON := Vector3(-0.65, 0, 0)

var _surface: MeshInstance3D
var _lueur: OmniLight3D


static func cree(quoi_: String, partie_: Partie, mirroir_ := false) -> Piece:
	var p := Piece.new()
	p.quoi = quoi_
	p.partie = partie_
	p.mirroir = mirroir_
	p.name = quoi_.capitalize()
	return p


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	if quoi != "jeune":
		modele = MeshInstance3D.new()
		modele.mesh = Pieces.forme(nom_du_modele())
		add_child(modele)
		modele.visibility_range_end = 420.0 if groupe != null else 170.0
		modele.lod_bias = 0.8
	for s: Array in Pieces.solides(nom_du_modele()):
		var n := CollisionShape3D.new()
		n.shape = s[0]
		n.transform = s[1]
		add_child(n)
	match quoi:
		"portillon":                        # le battant tourne, les poteaux restent
			modele.mesh = Modeles.forme("portillon_battant")
			modele.position = GOND_DU_PORTILLON
			Modeles.pose(self, "portillon_poteaux").visibility_range_end = 170.0
		"tonneau", "puits":
			fait_l_eau()
		"parcelle":
			culture = Culture.new()
			add_child(culture)
		"marmite":
			fait_le_bouillon()
		"jeune":
			montre_l_arbre()
	if Pieces.CASES.has(quoi) or quoi == "sac":
		sac = Sac.new(Pieces.CASES.get(quoi, Inventaire.CASES)) if sac == null else sac
	if FLAMMES.has(quoi):
		var f: Array = FLAMMES[quoi]
		foyer = Foyer.new()
		foyer.gros = f[0]
		foyer.position = f[1]
		foyer.a_l_abri = not f[2]
		foyer.clarte = f[3]
		foyer.devant = f[4]
		if not f[5]:
			foyer.bois = INF
		add_child(foyer)
	if LUEURS.has(quoi):
		_lueur = OmniLight3D.new()
		_lueur.position = LUEURS[quoi][0]
		_lueur.light_color = LUEURS[quoi][1]
		_lueur.omni_range = LUEURS[quoi][3]
		_lueur.omni_attenuation = 1.15
		_lueur.distance_fade_enabled = true
		_lueur.distance_fade_begin = 60.0
		add_child(_lueur)
	if quoi == "echelle":
		Personnage.echelles.append(self)
		tree_exiting.connect(func() -> void: Personnage.echelles.erase(self))
	set_process(quoi in ["jeune", "sac", "tonneau", "caisse", "arroseur"] or _lueur != null)


func est_en_pierre() -> bool:
	return Pieces.matiere(quoi) == "pierre"


func nom_du_modele() -> String:
	return quoi + "_b" if mirroir and Pieces.genre(quoi) == Pieces.Genre.PIGNON else quoi


## La surface de l'eau dans un tonneau ou un puits.
func fait_l_eau() -> void:
	_surface = MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.height = 0.004
	d.radial_segments = 32
	d.rings = 1
	d.top_radius = 0.285 if quoi == "tonneau" else 0.62
	d.bottom_radius = d.top_radius
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.035, 0.075, 0.080)
	m.roughness = 0.06
	m.metallic_specular = 0.75
	d.material = m
	_surface.mesh = d
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_surface)
	montre_l_eau()


func montre_l_eau() -> void:
	_surface.visible = quoi == "puits" or eau > 1.0
	_surface.position.y = 0.40 if quoi == "puits" else lerpf(0.10, 0.88, eau / 100.0)


## Un bouillon brun dans la marmite.
func fait_le_bouillon() -> void:
	var b := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.height = 0.004
	d.top_radius = 0.262
	d.bottom_radius = 0.262
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.085, 0.025)
	m.roughness = 0.25
	d.material = m
	b.mesh = d
	b.position.y = 0.70
	add_child(b)


# ---------------------------------------------------------------- E
## Ce qui s'affiche quand on la regarde ("" : rien à faire).
func texte(_partie: Partie) -> String:
	match quoi:
		"porte", "porte_fer", "portillon": return "Fermer" if ouverte else "Ouvrir"
		"feu", "marmite", "brasero": return "Cuisiner" if foyer.brule() else "Rallumer le feu"
		"four": return "Cuire et fondre" if foyer.brule() else "Allumer le four"
		"forge": return "Forger" if foyer.brule() else "Allumer la forge"
		"horloge": return "Lire l'heure"
		"tonneau", "puits":
			if quoi == "tonneau" and eau < 5.0:
				return "Tonneau vide" if Objets.famille(partie.inventaire.outil()) != "seau" or partie.inventaire.case_en_main().etat <= 0 else "Verser de l'eau"
			return "Remplir : %s" % Objets.nom(partie.inventaire.outil()).to_lower() if a_remplir() else "Boire"
		"lit", "grand_lit": return "Dormir jusqu'au matin" if tard() else "Dormir ici" if partie.lit != self else "Ton lit"
		"parcelle": return culture.texte(partie)
		"baril": return "Allumer la mèche" if meche < 0.0 else "Cours !"
		"jeune": return "Jeune " + Objets.ARBRES.get(espece, "arbre")
	return "S'asseoir" if quoi in Pieces.SIEGES else OUVRIR.get(quoi, ATELIERS.get(quoi, ""))


func deuxieme_ligne() -> String:
	match quoi:
		"parcelle": return culture.etat()
		"jeune": return "%d %%  ·  encore %d min" % [int(age * 100.0), ceili((1.0 - age) * DUREE_ARBRE / 60.0)]
		"tonneau": return "%d %% plein  ·  se remplit quand il pleut" % int(eau)
		"feu", "marmite", "four", "brasero", "forge": return "sous la pluie : il lui faut un toit" if foyer.noye else "encore %d s de feu" % int(foyer.bois) if foyer.brule() else "éteint"
		"lit", "grand_lit": return ("tu te réveilleras bien reposé" if partie.confort(self) >= Partie.DOUILLET else "") if tard() else "on peut dormir quand le soir tombe" if partie.lit == self else "tu reviendras ici si tu meurs"
		"arroseur": return "arrose à 6 m autour" if _marche else "pas d'eau : il lui faut un puits, un tonneau plein ou la rivière"
	return ""


## Tient-on un seau ou un arrosoir qui n'est pas plein ?
func a_remplir() -> bool:
	var i := partie.inventaire
	return Objets.famille(i.outil()) == "seau" and int(i.case_en_main().etat) < int(Objets.fiche(i.outil()).eau)


func puise() -> void:
	var i := partie.inventaire
	var vue: Vue = partie.joueur.get_node("Vue")
	if quoi == "tonneau" and eau < 5.0:
		if Objets.famille(i.outil()) == "seau" and i.case_en_main().etat > 0:
			eau = minf(eau + 9.0 * i.case_en_main().etat, 100.0)
			i.case_en_main().etat = 0
			i.sac.change.emit()
			vue.frappe.geste("plonge")
			Sons.joue(self, "verse", global_position)
		return
	if a_remplir():
		var manque := int(Objets.fiche(i.outil()).eau) - int(i.case_en_main().etat)
		var pris := manque if quoi == "puits" else mini(manque, ceili(eau / 9.0))
		i.case_en_main().etat += pris
		i.sac.change.emit()
		if quoi == "tonneau":
			eau = maxf(eau - 9.0 * pris, 0.0)
		vue.frappe.geste("plonge")
		Sons.joue(self, "eau", global_position)
	else:
		partie.vie.boit(16.0)
		if quoi == "tonneau":
			eau = maxf(eau - 6.0, 0.0)
		vue.frappe.geste("boit")
		partie.a_fait("boire")
		Sons.joue_ici(self, "boire")
	montre_l_eau()


func agit(_partie: Partie) -> void:
	match quoi:
		"porte", "porte_fer", "portillon":
			ouvre(not ouverte)
		"horloge":
			partie.tableau.dit("Il est %d h %02d" % [int(Journee.heure), int(fmod(Journee.heure, 1.0) * 60.0)])
			Sons.joue(self, "clic", global_position)
		"tonneau", "puits":
			puise()
		"caisse":
			partie.largage.ouvert(self)
			partie.fenetre.ouvre(self)
		"baril":
			if meche < 0.0:
				partie.joueur.get_node("Vue").frappe.geste("cueille")
				allume(4.0)
				partie.tableau.dit("Cours !")
		"lit", "grand_lit":
			if tard():
				partie.a_fait("dormir")
				partie.dort(self)
				return
			partie.lit = self
			partie.tableau.dit("Si tu meurs, tu te réveilleras dans ce lit.")
			partie.a_fait("dormir")
			Sons.joue_ici(self, "pose_douce")
		"parcelle":
			if culture.mure():
				partie.joueur.get_node("Vue").frappe.geste("cueille")
				culture.recolte(partie)
				Sons.joue(self, "cueille", global_position, 2.0)
			elif culture.texte(partie) == "Arroser":
				partie.sert_le_seau()
			else:
				partie.fenetre.ouvre(self)
		_:
			if quoi in Pieces.SIEGES:
				partie.assois(self)
			elif sac != null or Recettes.atelier(quoi) != "":
				partie.fenetre.ouvre(self)


func tard() -> bool:
	return Journee.heure > 18.8 or Journee.heure < Journee.LEVER


func ouvre(oui: bool, vite := false) -> void:
	ouverte = oui
	var angle := -deg_to_rad(105.0) if oui else 0.0
	var forme: CollisionShape3D = get_child(premier_solide())
	if vite:
		tourne_la_porte(angle)
		return
	forme.disabled = true                   # pendant qu'elle tourne, elle ne pousse personne
	Sons.joue(self, "porte_ouvre" if oui else "porte_ferme", global_position)
	var t := create_tween()
	t.tween_method(tourne_la_porte, modele.rotation.y, angle, 0.42).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: forme.disabled = false)


func tourne_la_porte(angle: float) -> void:
	modele.rotation.y = angle
	var forme: CollisionShape3D = get_child(premier_solide())
	var gond := Transform3D(Basis.IDENTITY, GOND_DU_PORTILLON if quoi == "portillon" else Vector3.ZERO)
	forme.transform = gond * Transform3D(Basis(Vector3.UP, angle)) * gond.affine_inverse() * (Pieces.solides(quoi)[0][1] as Transform3D)


## Parmi les enfants, le premier solide : pour une porte, c'est le battant.
func premier_solide() -> int:
	for i in get_child_count():
		if get_child(i) is CollisionShape3D:
			return i
	return -1


# ---------------------------------------------------------------- un arbre qui grandit, un sac oublié
func _process(delta: float) -> void:
	if quoi == "jeune":
		var avant := age
		age = minf(age + delta / DUREE_ARBRE, 1.0)
		if int(avant * 120.0) != int(age * 120.0):
			montre_l_arbre()
		if age >= 1.0:
			partie.arbre_adulte(self)
	elif quoi == "tonneau":
		if Journee.pluie > 0.3 and eau < 100.0:
			_regarde -= delta
			if _regarde <= 0.0:
				_regarde = 6.0
				_dehors = not partie.batiments.a_l_abri(global_position + Vector3.UP * 1.1)
			if _dehors:
				eau = minf(eau + 100.0 / TONNEAU * Journee.pluie * delta, 100.0)
				montre_l_eau()
	elif quoi == "baril":
		meche -= delta
		if meche <= 0.0:
			set_process(false)
			partie.batiments.enleve(self)
			Explosion.saute(partie, global_position)
	elif _lueur != null:                    # fort la nuit, à peine visible en plein jour
		var t := Time.get_ticks_msec() * 0.001
		var bouge := 1.0 + 0.06 * sin(t * 1.7) if quoi == "lampe_etoile" else 1.0 + 0.04 * sin(t * 9.0) + 0.03 * sin(t * 14.3)
		_lueur.light_energy = LUEURS[quoi][2] * lerpf(1.75, 0.30, Journee.lumieres().jour) * bouge
	elif quoi == "arroseur":
		arrose(delta)
	elif quoi in ["sac", "caisse"] and sac != null and sac.est_vide() and not partie.fenetre.regarde(self):
		partie.batiments.enleve(self)


# ---------------------------------------------------------------- l'arroseur
const ARROSE := 6.0                     # jusqu'où il arrose
const TUYAU := 14.0                     # jusqu'où il va chercher l'eau
var _marche := false
var _tonneau: Piece = null              # il se vide peu à peu
var _jet := 0.0


## De temps en temps, il regarde s'il y a de l'eau et des cultures sèches autour. Il tourne seulement quand il sert à quelque chose.
func arrose(delta: float) -> void:
	_regarde -= delta
	if _regarde <= 0.0:
		_regarde = 3.0
		_tonneau = null
		_marche = false
		var ici := global_position
		for p in partie.batiments.pieces_autour(ici, TUYAU):
			if p.quoi == "puits":
				_marche = true
			elif p.quoi == "tonneau" and p.eau > 5.0 and _tonneau == null:
				_tonneau = p
		for a in 12:
			for d: float in [4.0, 9.0, TUYAU]:
				if not _marche and not Carte.hauteurs.is_empty() and Carte.eau_douce(ici.x + cos(a * TAU / 12) * d, ici.z + sin(a * TAU / 12) * d) > -50.0:
					_marche = true
		if _marche:
			_tonneau = null
		_marche = _marche or _tonneau != null
		if _marche:
			for p in partie.batiments.pieces_autour(ici, ARROSE):
				if p.culture and p.culture.eau < 45.0:
					_jet = 9.0
	if _jet <= 0.0 or not _marche:
		return
	var avant := _jet
	_jet -= delta
	modele.rotation.y += delta * 5.0
	if int(avant * 4.0) != int(_jet * 4.0):
		var angle := modele.rotation.y
		Effets.gouttes(partie.monde, global_position + Vector3(cos(angle), 0.0, -sin(angle)) * randf_range(0.6, 2.2) + Vector3.UP * 0.75, 9)
	for p in partie.batiments.pieces_autour(global_position, ARROSE):
		if p.culture:
			p.culture.eau = minf(p.culture.eau + 9.0 * delta, Culture.EAU_MAX)
	if _tonneau != null and is_instance_valid(_tonneau):
		_tonneau.eau = maxf(_tonneau.eau - 0.8 * delta, 0.0)
		_tonneau.montre_l_eau()


## La mèche du baril : des étincelles courent dessus, puis tout saute.
func allume(secondes: float) -> void:
	if meche >= 0.0:
		return
	meche = secondes
	set_process(true)
	Sons.joue(self, "meche", global_position)
	var g := Effets.grains(self, global_position + Vector3.UP * 0.99, 40, 0.5, Foyer.etincelle())
	g.finished.disconnect(g.queue_free)
	g.one_shot = false
	g.explosiveness = 0.0
	Effets.regle(g, {"boite": Vector3.ONE * 0.01, "direction": Vector3.UP, "ouverture": 0.9, "vitesse": Vector2(0.6, 2.2), "taille": Vector2(0.6, 1.6), "gravite": 4.0, "frein": 1.0, "rebond": 0.0, "epaisseur": -100.0})


var _regarde := 0.0
var _dehors := true


func montre_l_arbre() -> void:
	var arbre := get_node_or_null("Arbre") as Node3D
	if arbre == null:
		arbre = Node3D.new()
		arbre.name = "Arbre"
		add_child(arbre)
		var fichier := "bouleau_1" if espece == "bouleau" else espece
		var vrai := Decor.cree(fichier)
		for n in vrai.get_children():
			if n is MeshInstance3D and (n.name.ends_with("0") or n.name.ends_with("1")):
				var copie := n.duplicate() as MeshInstance3D
				copie.visibility_range_end = 18.0 if n.name.ends_with("0") else 90.0
				copie.visibility_range_begin = 0.0 if n.name.ends_with("0") else 18.0
				arbre.add_child(copie)
		vrai.free()
	arbre.scale = Vector3.ONE * taille_de_l_arbre()


func taille_de_l_arbre() -> float:
	return lerpf(0.07, 0.92, pow(age, 0.8))


# ---------------------------------------------------------------- pour la sauvegarde
func donnees() -> Dictionary:
	var d := {"quoi": quoi, "place": global_transform}
	if mirroir: d.mirroir = true
	if sac: d.sac = sac.donnees()
	if culture: d.culture = culture.donnees()
	if foyer and foyer.bois < INF: d.bois = foyer.bois
	if quoi == "tonneau": d.eau = eau
	if ouverte: d.ouverte = true
	if quoi == "jeune":
		d.espece = espece
		d.age = age
	if partie.lit == self: d.lit = true
	return d


func reprend(d: Dictionary) -> void:
	if d.has("sac"): sac.reprend(d.sac)
	if d.has("culture"): culture.reprend(d.culture)
	if d.has("bois") and foyer: foyer.bois = d.bois
	if d.has("eau"):
		eau = d.eau
		montre_l_eau()
	if d.has("ouverte"): ouvre(true, true)
	if d.has("lit"): partie.lit = self
