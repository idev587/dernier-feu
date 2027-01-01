class_name Batir
extends Node3D
## Le mode construction (touche G) : la pièce choisie apparaît en transparence là où on regarde. Verte : on peut ; rouge : non.
## Clic : poser. R : tourner. Molette : changer de pièce. 1 à 9 : changer de rayon. X gardé enfoncé : démonter. Entrée : apprendre le schéma.

const DUREE_DEMONTER := 0.8

signal change                           # la pièce choisie, son sens ou son refus ont changé

var ouvert := false
var choisie := 0                        # dans Pieces.ORDRE
var graine := ""                        # on plante cette graine d'arbre, au lieu de construire
var tours := 0
var choix: Batiments.Choix = null
var demonte := 0.0                      # de 0 à 1 pendant qu'on garde X

var partie: Partie

var _fantome: MeshInstance3D
var _montre := ""
var _visee: Piece = null
var _molette := 0.0
var _tenu := false                      # clic gardé enfoncé : on pose à la suite
var _attente := 0.0

static var _bon: ShaderMaterial
static var _mauvais: ShaderMaterial

@onready var vue: Vue = get_parent()


func _ready() -> void:
	top_level = true
	_fantome = MeshInstance3D.new()
	_fantome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fantome.visible = false
	add_child(_fantome)
	_bon = ShaderMaterial.new()
	_bon.shader = preload("res://survie/fantome.gdshader")
	_mauvais = _bon.duplicate()
	_mauvais.set_shader_parameter("couleur", Color(1.0, 0.16, 0.08))
	vue.frappe.clic.connect(pose)


func quoi() -> String:
	return "jeune" if graine != "" else Pieces.ORDRE[choisie]


func ouvre(oui: bool, graine_ := "") -> void:
	ouvert = oui
	graine = graine_
	vue.frappe.construit = oui
	tours = 0
	_fantome.visible = false
	vise(null)
	change.emit()


func choisit(i: int) -> void:
	choisie = posmod(i, Pieces.ORDRE.size())
	_derniere[Pieces.famille(quoi_de(choisie))] = quoi_de(choisie)
	graine = ""
	tours = 0
	Sons.joue_ici(self, "clic")
	change.emit()


static func quoi_de(i: int) -> String:
	return Pieces.ORDRE[i]


## La molette tourne dans la famille ouverte.
func suivante(sens: int) -> void:
	var l: Array = Pieces.FAMILLES[Pieces.famille(quoi_de(choisie))][1]
	choisit(Pieces.ORDRE.find(l[posmod(l.find(quoi_de(choisie)) + sens, l.size())]))


## 1 à 9 : une autre famille, à la dernière pièce qu'on y avait choisie.
func ouvre_famille(f: int) -> void:
	if f < Pieces.FAMILLES.size():
		choisit(Pieces.ORDRE.find(_derniere.get(f, Pieces.FAMILLES[f][1][0])))


var _derniere := {}


func _unhandled_input(e: InputEvent) -> void:
	if partie == null or partie.joueur.fige or not Touches.en_jeu():
		return
	if e.is_action_pressed("construire"):
		ouvre(not ouvert)
	elif not ouvert:
		return
	elif e.is_action_pressed("annuler"):
		ouvre(false)
	elif e.is_action_pressed("interagir") and graine == "" and not partie.progres.connait(quoi()):
		apprends()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("tourner"):
		tours += 1
		Sons.joue_ici(self, "clic")
	elif Touches.molette(e) != 0.0 and graine == "":
		_molette += Touches.molette(e)
		if absf(_molette) >= 1.0:               # un pavé tactile envoie plein de petits crans : on les additionne
			suivante(int(signf(_molette)))
			_molette = 0.0
	else:
		for i in 9:
			if e.is_action_pressed("barre_%d" % (i + 1)):
				ouvre_famille(i)
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_0:      # le dixième rayon
			ouvre_famille(9)


func _process(delta: float) -> void:
	_attente -= delta
	if partie == null:
		return
	regarde_ce_qu_on_demonte(delta)
	if not ouvert or partie.joueur.fige:
		_fantome.visible = false
		choix = null
		return

	var yeux := vue.camera.global_position
	choix = partie.batiments.cherche(quoi(), yeux, -vue.camera.global_basis.z, tours, vue.lacet)
	if graine == "" and verrou(quoi()) != "":
		choix.refus = verrou(quoi())
	if choix.refus == "" and graine == "" and not partie.inventaire.a_tout(Pieces.FICHES[quoi()].cout):
		choix.refus = "Il manque des matériaux"
	montre()

	# Le clic gardé enfoncé pose les pièces l'une après l'autre (murs, clôtures...).
	_tenu = _tenu and Input.is_action_pressed("frapper")
	if _tenu and _attente <= 0.0 and choix.refus == "" and Pieces.FICHES[quoi()].genre in [Pieces.Genre.FONDATION, Pieces.Genre.MUR, Pieces.Genre.TOIT, Pieces.Genre.PLANCHER, Pieces.Genre.BARRIERE, Pieces.Genre.PIGNON]:
		pose()


## Ce qui empêche encore de construire cette pièce ("" : rien).
func verrou(q: String) -> String:
	if partie.progres.connait(q):
		return ""
	var s := Schemas.fiche(Schemas.pour(q))
	var non := partie.progres.refus(s.cle)
	return "E : apprendre ce schéma  (%d points, tu en as %d)" % [s.points, partie.progres.savoir] if non == "" else "Schéma pas encore appris  ·  " + non


## Apprend le schéma de la pièce choisie, sans quitter le chantier.
func apprends() -> void:
	if partie.progres.apprends(Schemas.pour(quoi())):
		Sons.joue_ici(self, "ecrit")
		change.emit()
	else:
		Sons.joue_ici(self, "non")


func montre() -> void:
	# Une pièce de maison qui n'a aucune place en vue : rien à montrer, l'aide dit quoi viser.
	if choix.groupe == null and not Pieces.genre(quoi()) in [Pieces.Genre.FONDATION, Pieces.Genre.BARRIERE] and not Pieces.est_libre(quoi()):
		_fantome.visible = false
		return
	var nom := quoi() + "_b" if choix.mirroir and quoi().begins_with("pignon") else quoi()
	if nom != _montre:
		_montre = nom
		_fantome.mesh = Pieces.forme(nom) if nom != "jeune" else pousse()
	_fantome.visible = true
	_fantome.global_transform = choix.place
	var m := _bon if choix.refus == "" else _mauvais
	for i in _fantome.mesh.get_surface_count():
		_fantome.set_surface_override_material(i, m)


## Le fantôme d'un arbre à planter : une petite tige avec trois feuilles.
static func pousse() -> Mesh:
	return Modeles.forme("plant_patate")


func pose() -> void:
	if not ouvert or choix == null or _attente > 0.0:
		return
	if choix.refus != "":
		partie.tableau.dit(choix.refus)
		Sons.joue_ici(self, "non")
		return
	_attente = 0.32
	_tenu = true
	var nom := quoi()
	var p: Piece
	if graine != "":
		p = partie.batiments.pose("jeune", choix, {"espece": graine.trim_prefix("arbre_"), "age": 0.0})
		partie.inventaire.retire(graine, 1)
		Sons.joue(self, "cueille", choix.place.origin, -2.0, 0.9)
		partie.a_fait("planter")
		if partie.inventaire.combien_de(graine) <= 0:
			ouvre(false)
	else:
		partie.inventaire.paie(Pieces.FICHES[nom].cout)
		p = partie.batiments.pose(nom, choix)
		Sons.joue(self, Pieces.bruit(nom), choix.place.origin)
		partie.a_fait(nom)
		partie.a_fait("construire", 1, Partie.prix(Pieces.FICHES[nom].cout))
	partie.monte_dessus(p)
	if not Pieces.FICHES[nom].get("mural", false):
		Effets.poussiere_de_pose(partie.monde, p.global_position + Vector3.UP * 0.1, 0.5 if Pieces.est_libre(nom) else 2.6)
	vue.frappe.geste("cueille")
	surgit(p)


## La pièce se met en place avec un tout petit rebond.
func surgit(p: Piece) -> void:
	if p.modele == null:
		return
	p.modele.scale = Vector3(1.0, 0.90, 1.0)
	p.create_tween().tween_property(p.modele, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- démonter
func regarde_ce_qu_on_demonte(delta: float) -> void:
	var appuie := Input.is_action_pressed("demonter") and not partie.joueur.fige
	var r := partie.batiments.regarde(vue.camera.global_position, -vue.camera.global_basis.z) if appuie else {}
	var p: Piece = r.collider if not r.is_empty() and r.collider is Piece and r.position.distance_to(vue.camera.global_position) < 5.0 else null
	if p != _visee:
		demonte = 0.0
	vise(p)
	if p == null:
		demonte = 0.0
		return
	demonte += delta / DUREE_DEMONTER
	if demonte >= 1.0:
		demonte = 0.0
		demolit(p)


func vise(p: Piece) -> void:
	if is_instance_valid(_visee) and _visee != p and _visee.modele:
		_visee.modele.set_instance_shader_parameter("voile", Color(0, 0, 0, 0))
	_visee = p
	if p and p.modele:
		p.modele.set_instance_shader_parameter("voile", Color(1.0, 0.18, 0.08, 0.45))


## Rend une part de ce que la pièce a coûté.
func rend(p: Piece, part: float) -> void:
	var cout: Dictionary = Pieces.FICHES[p.quoi].cout
	for m: String in cout:
		partie.inventaire.ajoute("baie_rouge" if m == "baies" else m, ceili(cout[m] * part), true)


## On récupère la moitié des matériaux, et tout ce que le coffre contenait.
func demolit(p: Piece) -> void:
	_visee = null
	var place := p.global_position
	for q in partie.batiments.enleve(p):
		rend(q, 0.5)
		if q.quoi == "jeune":
			partie.inventaire.ajoute("arbre_" + q.espece, 1)
		if q.sac:
			var reste := []                 # ce qui ne rentre pas dans notre sac reste là, par terre
			for c: Variant in q.sac.cases:
				if c != null:
					var n := partie.inventaire.sac.ajoute(c.quoi, c.combien, c.get("etat", -1), c.get("q", 0))
					if n > 0:
						c.combien = n
						reste.append(c)
			if not reste.is_empty():
				partie.pose_un_sac(reste, place)
				partie.tableau.dit("Ton sac est plein : le reste est posé par terre")
		if q.culture and q.culture.graine != "":
			partie.inventaire.ajoute(q.culture.graine, 1)
	partie.batiments.fait_tomber(place)
	Sons.joue(self, "demonte", place)
	Effets.poussiere_de_pose(partie.monde, place + Vector3.UP * 0.3, 1.5)
