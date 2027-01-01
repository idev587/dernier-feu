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

var _surface: MeshInstance3D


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
		modele = Modeles.pose(self, nom_du_modele())
		modele.visibility_range_end = 420.0 if groupe != null else 170.0
		modele.lod_bias = 0.8
	for s: Array in Pieces.solides(nom_du_modele()):
		var n := CollisionShape3D.new()
		n.shape = s[0]
		n.transform = s[1]
		add_child(n)
	match quoi:
		"coffre", "sac", "etagere", "caisse":
			sac = Sac.new({"coffre": 36, "etagere": 18, "caisse": 12}.get(quoi, Inventaire.CASES)) if sac == null else sac
		"tonneau", "puits":
			fait_l_eau()
		"parcelle":
			culture = Culture.new()
			add_child(culture)
		"feu", "torche", "four", "marmite", "lanterne":
			foyer = Foyer.new()
			foyer.gros = {"feu": 1.0, "torche": 0.36, "four": 0.62, "marmite": 0.60, "lanterne": 0.13}[quoi]
			foyer.position = {"feu": Vector3(0, 0.06, 0), "torche": Vector3(0, 1.48, 0), "four": Vector3(0, 0.18, 0.06), "marmite": Vector3(0, 0.06, 0), "lanterne": Vector3(0.34, 1.812, 0)}[quoi]
			if quoi in ["torche", "lanterne"]:
				foyer.bois = INF
			foyer.a_l_abri = quoi in ["torche", "lanterne", "four"]
			if quoi == "lanterne":
				foyer.clarte = 0.75
			elif quoi == "four":
				foyer.devant = Vector3(0, 0.25, 0.85)          # la lumière sort par la gueule du four
			add_child(foyer)
			if quoi == "marmite":
				fait_le_bouillon()
		"lampe_etoile":
			var l := OmniLight3D.new()
			l.light_color = Color(0.55, 0.82, 1.0)
			l.light_energy = 2.4
			l.omni_range = 22.0
			l.omni_attenuation = 1.15
			l.position = Vector3(0, 1.95, 0)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 70.0
			add_child(l)
		"jeune":
			montre_l_arbre()
	set_process(quoi in ["jeune", "sac", "tonneau", "caisse", "lampe_etoile"])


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
		"porte": return "Fermer" if ouverte else "Ouvrir"
		"coffre": return "Ouvrir le coffre"
		"etagere": return "Ouvrir l'étagère"
		"caisse": return "Ouvrir le colis"
		"chaise": return "S'asseoir"
		"feu", "marmite": return "Cuisiner" if foyer.brule() else "Rallumer le feu"
		"four": return "Fondre le fer" if foyer.brule() else "Allumer le four"
		"tonneau", "puits":
			if quoi == "tonneau" and eau < 5.0:
				return "Tonneau vide" if Objets.famille(partie.inventaire.outil()) != "seau" or partie.inventaire.case_en_main().etat <= 0 else "Verser de l'eau"
			return "Remplir : %s" % Objets.nom(partie.inventaire.outil()).to_lower() if a_remplir() else "Boire"
		"lit": return "Dormir jusqu'au matin" if tard() else "Dormir ici" if partie.lit != self else "Ton lit"
		"parcelle": return culture.texte(partie)
		"compost": return "Faire du compost"
		"mortier": return "Écraser et mélanger"
		"etabli": return "Se mettre à l'établi"
		"baril": return "Allumer la mèche" if meche < 0.0 else "Cours !"
		"sac": return "Fouiller le sac"
		"jeune": return "Jeune " + Objets.ARBRES.get(espece, "arbre")
	return ""


func deuxieme_ligne() -> String:
	match quoi:
		"parcelle": return culture.etat()
		"jeune": return "%d %%  ·  encore %d min" % [int(age * 100.0), ceili((1.0 - age) * DUREE_ARBRE / 60.0)]
		"tonneau": return "%d %% plein  ·  se remplit quand il pleut" % int(eau)
		"feu", "marmite", "four": return "sous la pluie : il lui faut un toit" if foyer.noye else "encore %d s de feu" % int(foyer.bois) if foyer.brule() else "éteint"
		"lit": return "" if tard() else "on peut dormir quand le soir tombe" if partie.lit == self else "tu reviendras ici si tu meurs"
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
		"porte":
			ouvre(not ouverte)
		"tonneau", "puits":
			puise()
		"chaise":
			partie.assois(self)
		"caisse":
			partie.largage.ouvert(self)
			partie.fenetre.ouvre(self)
		"coffre", "sac", "compost", "feu", "etagere", "marmite", "four", "mortier", "etabli":
			partie.fenetre.ouvre(self)
		"baril":
			if meche < 0.0:
				partie.joueur.get_node("Vue").frappe.geste("cueille")
				allume(4.0)
				partie.tableau.dit("Cours !")
		"lit":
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


func tard() -> bool:
	return Journee.heure > 18.8 or Journee.heure < Journee.LEVER


func ouvre(oui: bool, vite := false) -> void:
	ouverte = oui
	var angle := -deg_to_rad(105.0) if oui else 0.0
	var forme: CollisionShape3D = get_child(1)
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
	var forme: CollisionShape3D = get_child(1)
	forme.transform = Transform3D(Basis(Vector3.UP, angle)) * (Pieces.solides("porte")[0][1] as Transform3D)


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
	elif quoi == "lampe_etoile":
		(get_child(get_child_count() - 1) as OmniLight3D).light_energy = lerpf(4.2, 0.7, Journee.lumieres().jour) * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.0017))
	elif quoi in ["sac", "caisse"] and sac != null and sac.est_vide() and not partie.fenetre.regarde(self):
		partie.batiments.enleve(self)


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
