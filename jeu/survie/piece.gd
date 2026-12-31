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
var espece := ""                        # jeune arbre
var age := 0.0

const DUREE_ARBRE := 25.0 * 60.0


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
		"coffre", "sac":
			sac = Sac.new(36 if quoi == "coffre" else Inventaire.CASES) if sac == null else sac
		"parcelle":
			culture = Culture.new()
			add_child(culture)
		"feu", "torche":
			foyer = Foyer.new()
			foyer.gros = 1.0 if quoi == "feu" else 0.36
			foyer.position = Vector3(0, 0.06, 0) if quoi == "feu" else Vector3(0, 1.48, 0)
			if quoi == "torche":
				foyer.bois = INF
			add_child(foyer)
			foyer.a_l_abri = quoi == "torche"
		"jeune":
			montre_l_arbre()
	set_process(quoi in ["jeune", "sac"])


func nom_du_modele() -> String:
	return "pignon_b" if quoi == "pignon" and mirroir else quoi


# ---------------------------------------------------------------- E
## Ce qui s'affiche quand on la regarde ("" : rien à faire).
func texte(_partie: Partie) -> String:
	match quoi:
		"porte": return "Fermer" if ouverte else "Ouvrir"
		"coffre": return "Ouvrir le coffre"
		"feu": return "Cuisiner" if foyer.brule() else "Rallumer le feu"
		"lit": return "Dormir jusqu'au matin" if tard() else "Dormir ici" if partie.lit != self else "Ton lit"
		"parcelle": return culture.texte(partie)
		"compost": return "Faire du compost"
		"sac": return "Fouiller le sac"
		"jeune": return "Jeune " + Objets.ARBRES.get(espece, "arbre")
	return ""


func deuxieme_ligne() -> String:
	match quoi:
		"parcelle": return culture.etat()
		"jeune": return "%d %%  ·  encore %d min" % [int(age * 100.0), ceili((1.0 - age) * DUREE_ARBRE / 60.0)]
		"feu": return "sous la pluie : il lui faut un toit" if foyer.noye else "encore %d s de feu" % int(foyer.bois) if foyer.brule() else "éteint"
		"lit": return "" if tard() else "on peut dormir quand le soir tombe" if partie.lit == self else "tu reviendras ici si tu meurs"
	return ""


func agit(_partie: Partie) -> void:
	match quoi:
		"porte":
			ouvre(not ouverte)
		"coffre", "sac", "compost", "feu":
			partie.fenetre.ouvre(self)
		"lit":
			if tard():
				partie.a_fait("dormir")
				partie.dort(self)
				return
			partie.lit = self
			partie.tableau.dit("Si tu meurs, tu te réveilleras dans ce lit.")
			partie.a_fait("dormir")
			Sons.joue_ici(self, "cueille_1", -12.0, 0.7)
		"parcelle":
			if culture.mure():
				partie.joueur.get_node("Vue").frappe.geste("cueille")
				culture.recolte(partie)
				Sons.joue(self, "cueille_2", global_position, -10.0)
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
	Sons.joue(self, "porte", global_position, -10.0, 1.0 if oui else 0.88)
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
	elif quoi == "sac" and sac != null and sac.est_vide() and not partie.fenetre.regarde(self):
		partie.batiments.enleve(self)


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
	if quoi == "feu": d.bois = foyer.bois
	if ouverte: d.ouverte = true
	if quoi == "jeune":
		d.espece = espece
		d.age = age
	if partie.lit == self: d.lit = true
	return d


func reprend(d: Dictionary) -> void:
	if d.has("sac"): sac.reprend(d.sac)
	if d.has("culture"): culture.reprend(d.culture)
	if d.has("bois"): foyer.bois = d.bois
	if d.has("ouverte"): ouvre(true, true)
	if d.has("lit"): partie.lit = self
