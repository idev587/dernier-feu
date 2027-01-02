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
	"lampadaire": [Vector3(0, 2.55, 0), Color(1.0, 0.76, 0.46), 3.2, 20.0],
	"portail": [Vector3(0, 1.55, 0), Color(0.45, 0.80, 1.0), 1.6, 11.0],
	"totem": [Vector3(0, 2.35, 0), Color(0.35, 0.90, 1.0), 0.9, 7.0],
	"lanterne_bois": [Vector3(0, 0.30, 0), Color(1.0, 0.72, 0.42), 1.5, 11.0],
	"applique": [Vector3(0, 0.55, 0.26), Color(1.0, 0.80, 0.54), 1.9, 14.0],
	"couveuse": [Vector3(0, 0.52, 0.10), Color(1.0, 0.62, 0.28), 0.8, 4.0],
}
# Comment on dit « ouvrir », pour chaque rangement.
const OUVRIR := {"coffre": "Ouvrir le coffre", "etagere": "Ouvrir l'étagère", "caisse": "Ouvrir le colis", "sac": "Fouiller le sac", "panier": "Ouvrir le panier", "fut": "Ouvrir le fût", "commode": "Ouvrir la commode",
	"bibliotheque": "Ouvrir la bibliothèque", "armoire": "Ouvrir l'armoire", "grand_coffre": "Ouvrir le grand coffre", "coffre_fort": "Ouvrir le coffre-fort", "mangeoire": "Remplir la mangeoire", "nichoir": "Ramasser les œufs", "poulailler": "Ramasser les œufs", "couveuse": "Ouvrir la couveuse"}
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
		modele.mesh = Pieces.forme(nom_du_modele()) if not est_un_oeuf() else Modeles.forme("ob_oeuf_seul")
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
		"abreuvoir":
			fait_l_eau()
		"mangeoire":
			_contenu = Modeles.pose(self, "mangeoire_pleine")
			_contenu.visibility_range_end = 90.0
		"parcelle":
			culture = Culture.new()
			add_child(culture)
		"marmite":
			fait_le_bouillon()
		"jeune":
			montre_l_arbre()
	if Pieces.CASES.has(quoi) or quoi == "sac":
		sac = Sac.new(Pieces.CASES.get(quoi, Inventaire.CASES)) if sac == null else sac
		if quoi == "mangeoire":
			sac.change.connect(montre_la_mangeoire)
			montre_la_mangeoire()
		elif quoi in ["nichoir", "couveuse"]:
			sac.change.connect(montre_les_oeufs)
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
	if quoi == "portail":
		fait_le_passage()
	set_process(quoi in ["piege", "pieux", "totem", "portail", "jeune", "sac", "tonneau", "caisse", "arroseur", "abreuvoir"] or _lueur != null)


## Un œuf pondu par terre : c'est un « sac » où il n'y a que lui.
func est_un_oeuf() -> bool:
	return quoi == "sac" and sac != null and not sac.est_vide() and sac.cases.all(func(c: Variant) -> bool: return c == null or c.quoi in ["oeuf", "oeuf_feconde"])


func est_en_pierre() -> bool:
	return Pieces.matiere(quoi) == "pierre"


func nom_du_modele() -> String:
	return quoi + "_b" if mirroir and Pieces.genre(quoi) == Pieces.Genre.PIGNON else quoi


## La surface de l'eau dans un tonneau ou un puits.
func fait_l_eau() -> void:
	_surface = MeshInstance3D.new()
	if quoi == "abreuvoir":
		_surface.mesh = PlaneMesh.new()
		_surface.mesh.size = Vector2(1.74, 0.50)
		_surface.mesh.material = eau_sombre()
		_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_surface)
		montre_l_eau()
		return
	var d := CylinderMesh.new()
	d.height = 0.004
	d.radial_segments = 32
	d.rings = 1
	d.top_radius = 0.285 if quoi == "tonneau" else 0.62
	d.bottom_radius = d.top_radius
	d.material = eau_sombre()
	_surface.mesh = d
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_surface)
	montre_l_eau()


static func eau_sombre() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.035, 0.075, 0.080)
	m.roughness = 0.06
	m.metallic_specular = 0.75
	return m


## La mangeoire a l'air pleine ou vide ; les œufs se voient dans le nid.
var _contenu: MeshInstance3D
var _oeufs: Array[MeshInstance3D] = []

func montre_la_mangeoire() -> void:
	if _contenu == null or sac == null:
		return
	var n := 0
	for c in sac.cases:
		if c != null:
			n += c.combien
	_contenu.visible = n > 0
	_contenu.position.y = lerpf(-0.10, 0.02, smoothstep(0.0, 40.0, n))


func montre_les_oeufs() -> void:
	for m in _oeufs:
		m.queue_free()
	_oeufs.clear()
	if sac == null or quoi == "poulailler":
		return
	var i := 0
	for c in sac.cases:
		if c == null or not c.quoi in ["oeuf", "oeuf_feconde"]:
			continue
		for k in mini(c.combien, 6):
			if i >= 8:
				return
			var x := (-0.24 if i % 2 == 0 else 0.24) + 0.055 * cos(i * 2.1) if quoi == "nichoir" else -0.21 + 0.14 * (i % 4)
			var t := Transform3D(Basis(Vector3.UP, i * 1.9), Vector3(x, 0.335 if quoi == "nichoir" else 0.262, 0.05 * sin(i * 2.1) + 0.02))
			_oeufs.append(Modeles.pose(self, "ob_oeuf_seul", t, Color(1.18, 1.25, 1.4) if c.quoi == "oeuf_feconde" else Color.WHITE))
			_oeufs[-1].visibility_range_end = 25.0
			i += 1


func montre_l_eau() -> void:
	if quoi == "abreuvoir":
		_surface.visible = eau > 1.0
		_surface.position.y = lerpf(0.14, 0.43, eau / 100.0)
		return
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
	if est_un_oeuf():
		return "Ramasser l'œuf"
	match quoi:
		"portail": return "Portail : va l'autre côté" if autre_portail() != null else "Il faut un deuxième portail quelque part"
		"totem": return "Totem : prêt" if charge >= 1.0 else "Totem : se recharge, %d %%" % int(charge * 100.0)
		"piege": return "Réarmer le piège" if not arme else ""
		"porte", "porte_fer", "porte_acier", "portillon": return "Fermer" if ouverte else "Ouvrir"
		"feu", "marmite", "brasero": return "Cuisiner" if foyer.brule() else "Rallumer le feu"
		"four": return "Cuire et fondre" if foyer.brule() else "Allumer le four"
		"forge": return "Forger" if foyer.brule() else "Allumer la forge"
		"horloge": return "Lire l'heure"
		"abreuvoir":
			if Objets.famille(partie.inventaire.outil()) != "seau":
				return "Abreuvoir vide : il faut un seau d'eau" if eau < 2.0 else ""
			return "Verser de l'eau" if partie.inventaire.case_en_main().etat > 0 and eau < 99.0 else ""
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
		"abreuvoir": return "%d %% plein%s" % [int(eau), "  ·  l'eau arrive toute seule" if _source else ""]
		"mangeoire": return contenu_en_mots()
		"nichoir", "poulailler", "couveuse": return partie.betes.nid_en_mots(self)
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
	if est_un_oeuf():
		for c in sac.cases:
			if c != null:
				if c.quoi == "oeuf":
					partie.gagne("oeuf", c.combien, global_position + Vector3.UP * 0.1, Vector3.UP, false, true)
				elif partie.inventaire.sac.ajoute(c.quoi, 1, c.get("etat", -1)) > 0:
					partie.tableau.dit("Ton sac est plein")
					return
				partie.a_fait("ramasser_oeuf", c.combien)
		sac.cases.fill(null)
		partie.joueur.get_node("Vue").frappe.geste("cueille")
		Sons.joue(self, "oeuf", global_position)
		return
	match quoi:
		"portail":
			if autre_portail() != null:
				traverse()
		"totem":
			partie.tableau.dit("Si tu meurs, tu reviens ici avec ton sac" if charge >= 1.0 else "Il se recharge encore")
		"piege":
			if not arme:
				arme = true
				montre_le_piege()
				partie.joueur.get_node("Vue").frappe.geste("cueille")
				Sons.joue(self, "recharge", global_position)
		"porte", "porte_fer", "porte_acier", "portillon":
			ouvre(not ouverte)
		"horloge":
			partie.tableau.dit("Il est %d h %02d" % [int(Journee.heure), int(fmod(Journee.heure, 1.0) * 60.0)])
			Sons.joue(self, "clic", global_position)
		"tonneau", "puits":
			puise()
		"abreuvoir":
			if Objets.famille(partie.inventaire.outil()) == "seau" and partie.inventaire.case_en_main().etat > 0 and eau < 99.0:
				var seau: Dictionary = partie.inventaire.case_en_main()
				var n := mini(seau.etat, ceili((100.0 - eau) / 14.0))
				seau.etat -= n
				partie.inventaire.sac.change.emit()
				eau = minf(eau + 14.0 * n, 100.0)
				montre_l_eau()
				partie.joueur.get_node("Vue").frappe.geste("verse")
				Sons.joue(self, "verse", global_position)
				Effets.gouttes(partie.monde, global_position + Vector3.UP * 0.5, 16)
		"nichoir", "poulailler":
			if not partie.betes.ramasse_les_oeufs(self):
				partie.fenetre.ouvre(self)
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
# ---------------------------------------------------------------- le champ de défense, le totem et les portails
var arme := true                        # le piège : ses mâchoires sont ouvertes
var charge := 1.0                       # le totem : à 1, il peut nous ramener
var _veille := 0.0
var _voile: MeshInstance3D
static var _passage := 0.0              # on vient de passer un portail : il nous laisse sortir

func montre_le_piege() -> void:
	modele.scale = Vector3.ONE if arme else Vector3(0.72, 2.3, 0.30)


## Les bêtes sauvages dangereuses autour de la pièce.
func garde(delta: float) -> void:
	_veille -= delta
	if _veille > 0.0:
		return
	_veille = 0.15 if quoi == "piege" else 0.5
	if quoi == "piege" and not arme:
		return
	var ici := global_transform.affine_inverse()
	for a in partie.betes.animaux:
		if a.bete == null or a.a_nous or a.morte or a.espece != "raptor":
			continue
		var p := ici * a.bete.global_position
		if quoi == "piege" and p.length() < 1.15:
			arme = false
			montre_le_piege()
			a.bete.entrave = 25.0
			Sons.joue(self, "piege_claque", global_position, 2.0)
			partie.betes.touche(a.bete, global_position + Vector3.UP * 0.4, Vector3.UP, 16.0)
			return
		if quoi == "pieux" and absf(p.x) < 2.0 and absf(p.z) < 1.9 and a.bete.etat in ["chasse", "occupe"]:
			partie.betes.touche(a.bete, global_position + Vector3.UP * 0.8, global_basis.z, 15.0)
			a.bete.vitesse = 0.0


func fait_le_passage() -> void:
	_voile = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.40
	_voile.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://survie/portail.gdshader")
	_voile.material_override = m
	_voile.position = Vector3(0, 1.55, 0)
	_voile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_voile.visibility_range_end = 170.0
	_voile.visible = false
	add_child(_voile)


## Le portail suivant, dans l'ordre où on les a posés (null : il n'y en a qu'un).
func autre_portail() -> Piece:
	var l := partie.batiments.libres.filter(func(p: Piece) -> bool: return p.quoi == "portail")
	return l[(l.find(self) + 1) % l.size()] if l.size() > 1 else null


func traverse() -> void:
	var p := autre_portail()
	var j := partie.joueur
	if p == null or not partie.vie.vivant:
		return
	_passage = 1.6
	var cote := 1.0 if (global_transform.affine_inverse() * j.global_position).z <= 0.0 else -1.0
	var vers := p.global_transform * Vector3(0, 0.35, 1.5 * cote)
	Sons.joue_ici(self, "portail")
	partie.va(vers, true)
	var vue: Vue = j.get_node("Vue")
	vue.lacet = p.global_rotation.y + (PI if cote > 0.0 else 0.0)
	vue.tangage = 0.0
	vue.recul_champ = -0.22
	Effets.etincelles(partie.monde, vers + Vector3.UP * 1.2, Vector3.UP, 20, Color(0.45, 0.80, 1.0))
	partie.a_fait("portail")


func veille_au_portail(delta: float) -> void:
	_passage -= delta * 0.5                                # deux portails comptent chacun la moitié
	_veille -= delta
	if _veille <= 0.0:
		_veille = 1.0
		_voile.visible = autre_portail() != null
	if _voile.visible and _passage <= 0.0:
		var p := global_transform.affine_inverse() * partie.joueur.global_position
		if absf(p.z) < 0.30 and absf(p.x) < 1.0 and p.y > -0.3 and p.y < 2.2:
			traverse()


func _process(delta: float) -> void:
	if quoi in ["piege", "pieux"]:
		garde(delta)
		return
	if quoi == "totem":
		charge = minf(charge + delta / (20.0 * 60.0), 1.0)
	elif quoi == "portail":
		veille_au_portail(delta)
	if quoi == "jeune":
		var avant := age
		age = minf(age + delta / DUREE_ARBRE, 1.0)
		if int(avant * 120.0) != int(age * 120.0):
			montre_l_arbre()
		if age >= 1.0:
			partie.arbre_adulte(self)
	elif quoi == "abreuvoir":
		_regarde -= delta
		if _regarde > 0.0:
			return
		_regarde = 5.0
		_source = de_l_eau_pres()
		if _source or Journee.pluie > 0.3 and not partie.batiments.a_l_abri(global_position + Vector3.UP * 1.1):
			eau = minf(eau + (12.0 if _source else 5.0 * Journee.pluie), 100.0)
			montre_l_eau()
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


var _source := false

## Un puits tout près, ou la rivière : l'abreuvoir se remplit tout seul.
func de_l_eau_pres() -> bool:
	var ici := global_position
	for p in partie.batiments.pieces_autour(ici, TUYAU):
		if p.quoi == "puits":
			return true
	for a in 12:
		for d: float in [4.0, 9.0]:
			if not Carte.hauteurs.is_empty() and Carte.eau_douce(ici.x + cos(a * TAU / 12) * d, ici.z + sin(a * TAU / 12) * d) > -50.0:
				return true
	return false


func contenu_en_mots() -> String:
	var l := {}
	for c in sac.cases:
		if c != null:
			l[c.quoi] = l.get(c.quoi, 0) + c.combien
	var mots: Array[String] = []
	for q: String in l:
		mots.append("%s ×%d" % [Objets.nom(q), l[q]])
	return ", ".join(mots.slice(0, 3)) if not mots.is_empty() else "vide : foin et blé pour les vaches, grain et maïs pour les poules"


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
	if quoi in ["tonneau", "abreuvoir"]: d.eau = eau
	if ouverte: d.ouverte = true
	if quoi == "jeune":
		d.espece = espece
		d.age = age
	if partie.lit == self: d.lit = true
	if quoi == "totem" and charge < 1.0: d.charge = charge
	if not arme: d.ferme = true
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
	charge = d.get("charge", 1.0)
	if d.has("ferme"):
		arme = false
		montre_le_piege()
